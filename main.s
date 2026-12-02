	AREA    bchcode, CODE, READONLY
    THUMB
    PRESERVE8

    IMPORT  readChar
    IMPORT  printMsg
    IMPORT  sendChar
    IMPORT  apply_test_message

    IMPORT  gf_init
    IMPORT  calculate_syndromes
    IMPORT  berlekamp_massey
    IMPORT  chien_search

    IMPORT  copy_words
    IMPORT  zero_words
    IMPORT  print_bit_array

    IMPORT  g1
    IMPORT  g2

    IMPORT  k_val
    IMPORT  r_val
    IMPORT  max_err_val
    IMPORT  nsym_val
    IMPORT  num_err_val
    IMPORT  message
    IMPORT  codeword
    IMPORT  received
    IMPORT  corrected
    IMPORT  generator
    IMPORT  temp_buf
    IMPORT  err_inject_pos
    IMPORT  syndrome
    IMPORT  C_poly
    IMPORT  error_pos

    EXPORT  main

main    PROC
        PUSH    {R4-R10, LR}        ; Save LR and active loop/state registers across BL calls

        BL      gf_init             ; Build GF(16) lookup tables once

        MOVS    R0, #'C'            ; Prompt 'C' to select BCH(15,7)='2' or BCH(15,5)='3'
        BL      sendChar
        BL      readChar

        CMP     R0, #'2'
        BEQ     cfg2
        CMP     R0, #'3'
        BEQ     cfg3

        LDR     R0, =0xDEAD         ; Invalid decoder selection
        BL      printMsg
        B       out_done

cfg2                                ; Configure BCH (15,7,2): k=7, r=8, t=2, nsym=4
        LDR     R4, =k_val
        MOVS    R0, #7
        STR     R0, [R4]
        LDR     R4, =r_val
        MOVS    R0, #8
        STR     R0, [R4]
        LDR     R4, =max_err_val
        MOVS    R0, #2
        STR     R0, [R4]
        LDR     R4, =nsym_val
        MOVS    R0, #4
        STR     R0, [R4]

        LDR     R0, =g1             ; Copy g1 into generator buffer
        LDR     R1, =generator
        MOVS    R2, #9
        BL      copy_words

        LDR     R0, =message        ; Clear message and load current testbench message
        MOVS    R1, #7
        BL      zero_words
        BL      apply_test_message
        B       get_err_count

cfg3                                ; Configure BCH (15,5,3): k=5, r=10, t=3, nsym=6
        LDR     R4, =k_val
        MOVS    R0, #5
        STR     R0, [R4]
        LDR     R4, =r_val
        MOVS    R0, #10
        STR     R0, [R4]
        LDR     R4, =max_err_val
        MOVS    R0, #3
        STR     R0, [R4]
        LDR     R4, =nsym_val
        MOVS    R0, #6
        STR     R0, [R4]

        LDR     R0, =g2             ; Copy g2 into generator buffer
        LDR     R1, =generator
        MOVS    R2, #11
        BL      copy_words

        LDR     R0, =message        ; Clear message and load current testbench message
        MOVS    R1, #5
        BL      zero_words
        BL      apply_test_message

get_err_count
        MOVS    R0, #'E'            ; Prompt 'E' for number of errors ('0'..'5')
        BL      sendChar
        BL      readChar
        SUBS    R0, R0, #'0'        ; Convert ASCII digit to integer

        LDR     R4, =num_err_val
        STR     R0, [R4]

        LDR     R5, =max_err_val
        LDR     R5, [R5]
        CMP     R0, R5              ; Reject if error count > max allowed
        BGT.W   not_possible

        CMP     R0, #0              ; Skip position prompts when 0 errors requested
        BEQ     enc_dec

        MOV     R6, R0              ; R6 = number of error positions to read
        MOVS    R7, #0              ; R7 = position index
        LDR     R8, =err_inject_pos

read_pos_l
        CMP     R7, R6
        BGE     enc_dec

        MOVS    R0, #'P'            ; Prompt 'P' for error position ('1'..'9' or 'A'..'F')
        BL      sendChar
        BL      readChar

        CMP     R0, #'1'
        BLT     bad_pos
        CMP     R0, #'9'
        BGT     chk_hex_pos
        SUBS    R0, R0, #'0'        ; '1'..'9' -> 1..9
        B       store_pos

chk_hex_pos
        CMP     R0, #'A'
        BLT     bad_pos
        CMP     R0, #'F'
        BGT     bad_pos
        SUBS    R0, R0, #'A'        ; 'A'..'F' -> 10..15
        ADDS    R0, R0, #10

store_pos
        STR     R0, [R8, R7, LSL #2]
        ADDS    R7, R7, #1
        B       read_pos_l

bad_pos
        LDR     R0, =0xBAD          ; Invalid position character
        BL      printMsg
        B       out_done

enc_dec
        LDR     R0, =temp_buf       ; Clear 15-word division workspace
        MOVS    R1, #15
        BL      zero_words

        LDR     R0, =k_val          ; Copy k message bits into front of temp_buf
        LDR     R2, [R0]
        LDR     R0, =message
        LDR     R1, =temp_buf
        BL      copy_words

        ; Systematic encoding via polynomial XOR division over GF(2)
        LDR     R0, =k_val
        LDR     R4, [R0]            ; R4 = k
        LDR     R0, =r_val
        LDR     R5, [R0]            ; R5 = r (generator degree)
        LDR     R6, =temp_buf
        LDR     R7, =generator
        MOVS    R8, #0              ; R8 = outer shift index (0..k-1)

div_o
        CMP     R8, R4
        BGE     div_done
        LDR     R0, [R6, R8, LSL #2]
        CMP     R0, #1              ; Only XOR generator when leading bit is 1
        BNE     div_no
        MOVS    R9, #0              ; R9 = inner index (0..r)
div_i
        CMP     R9, R5
        BGT     div_no
        ADD     R10, R8, R9
        LDR     R0, [R6, R10, LSL #2]
        LDR     R1, [R7, R9, LSL #2]
        EOR     R0, R0, R1
        STR     R0, [R6, R10, LSL #2]
        ADDS    R9, R9, #1
        B       div_i
div_no
        ADDS    R8, R8, #1
        B       div_o

div_done
        LDR     R0, =message        ; Build 15-bit codeword: [message (k bits) | remainder (r bits)]
        LDR     R1, =codeword
        MOV     R2, R4
        BL      copy_words

        MOV     R8, R4
        LDR     R0, =temp_buf
        LDR     R1, =codeword
par_l
        CMP     R8, #15
        BGE     par_done
        LDR     R2, [R0, R8, LSL #2]
        STR     R2, [R1, R8, LSL #2]
        ADDS    R8, R8, #1
        B       par_l

par_done
        LDR     R0, =codeword       ; Copy codeword into received buffer
        LDR     R1, =received
        MOVS    R2, #15
        BL      copy_words

        ; Flip bits in received at requested positions (pos 1 = index 14 .. pos 15 = index 0)
        LDR     R0, =num_err_val
        LDR     R4, [R0]
        LDR     R5, =err_inject_pos
        LDR     R6, =received
        MOVS    R7, #0
inj_l
        CMP     R7, R4
        BGE     inj_done
        LDR     R0, [R5, R7, LSL #2]
        RSB     R1, R0, #15         ; Convert position 1..15 to array index 14..0
        LDR     R2, [R6, R1, LSL #2]
        EOR     R2, R2, #1          ; Flip bit
        STR     R2, [R6, R1, LSL #2]
        ADDS    R7, R7, #1
        B       inj_l

inj_done
        LDR     R0, =received       ; Calculate syndromes from received word
        LDR     R1, =nsym_val
        LDR     R1, [R1]
        LDR     R2, =syndrome
        BL      calculate_syndromes

        LDR     R0, =received       ; Start corrected word as a copy of received
        LDR     R1, =corrected
        MOVS    R2, #15
        BL      copy_words

        LDR     R0, =syndrome       ; Run Berlekamp-Massey -> R8 = estimated error count L
        LDR     R1, =nsym_val
        LDR     R1, [R1]
        LDR     R2, =C_poly
        BL      berlekamp_massey
        MOV     R8, R0

        CMP     R8, #0              ; No errors found if L <= 0
        BLE     print_res

        LDR     R0, =C_poly         ; Locate error indices via Chien search -> R10 = count
        MOV     R1, R8
        LDR     R2, =error_pos
        BL      chien_search
        MOV     R10, R0

        LDR     R0, =error_pos      ; Flip identified error bits in corrected buffer
        LDR     R1, =corrected
        MOVS    R2, #0
fix_l
        CMP     R2, R10
        BGE     print_res
        LDR     R3, [R0, R2, LSL #2]
        LDR     R5, [R1, R3, LSL #2]
        EOR     R5, R5, #1
        STR     R5, [R1, R3, LSL #2]
        ADDS    R2, R2, #1
        B       fix_l

print_res
        MOVS    R0, #'M'            ; Print original message bits
        BL      sendChar
        MOVS    R0, #':'
        BL      sendChar
        LDR     R0, =message
        LDR     R1, =k_val
        LDR     R1, [R1]
        BL      print_bit_array

        MOVS    R0, #'R'            ; Print received 15-bit codeword (after error injection)
        BL      sendChar
        MOVS    R0, #':'
        BL      sendChar
        LDR     R0, =received
        MOVS    R1, #15
        BL      print_bit_array

        MOVS    R0, #'D'            ; Print decoded k-bit message after correction
        BL      sendChar
        MOVS    R0, #':'
        BL      sendChar
        LDR     R0, =corrected
        LDR     R1, =k_val
        LDR     R1, [R1]
        BL      print_bit_array
        B       out_done

not_possible
        LDR     R4, =np_str         ; Print "NOT POSSIBLE\n" when error count > max_err_val
np_loop
        LDRB    R0, [R4], #1
        CMP     R0, #0
        BEQ     out_done
        BL      sendChar
        B       np_loop

out_done
        POP     {R4-R10, PC}
        ENDP

np_str  DCB     "NOT POSSIBLE\n", 0

        END