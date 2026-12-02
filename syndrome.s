	AREA    bchcode, CODE, READONLY
    THUMB
    PRESERVE8

    IMPORT  alpha_pow
    EXPORT  calculate_syndromes

; Computes S_j = r(alpha^j) for j = 1..nsym over 15-bit received word
; Inputs: R0 = received word array, R1 = nsym (4 or 6), R2 = syndrome output array
calculate_syndromes PROC
        PUSH    {R4-R9, LR}         ; Save LR for BL alpha_pow and R4-R9 across loop calls
        MOV     R4, R0              ; R4 = received word pointer
        MOV     R5, R1              ; R5 = number of syndromes (nsym)
        MOV     R6, R2              ; R6 = syndrome array pointer
        MOVS    R7, #1              ; R7 = j (syndrome index 1..nsym)

cs_j
        CMP     R7, R5              ; Done all syndromes?
        BGT     cs_end
        MOVS    R8, #0              ; R8 = running XOR sum S_j
        MOVS    R9, #0              ; R9 = bit index i (0..14, MSB to LSB)

cs_i
        CMP     R9, #15             ; Checked all 15 bits?
        BGE     cs_save
        LDR     R0, [R4, R9, LSL #2] ; Load bit i of received word
        CMP     R0, #1              ; Only bits equal to 1 contribute to XOR sum
        BNE     cs_next
        RSB     R0, R9, #14         ; Power position = 14 - i
        MULS    R0, R7, R0          ; Exponent = j * (14 - i)
        MOVS    R1, #15             ; Reduce exponent modulo 15
        SDIV    R2, R0, R1
        MLS     R0, R2, R1, R0
        BL      alpha_pow           ; R0 = alpha^(exponent mod 15)
        EOR     R8, R8, R0          ; XOR into running syndrome sum (addition in GF(16))
cs_next
        ADDS    R9, R9, #1          ; i++
        B       cs_i

cs_save
        SUBS    R0, R7, #1          ; Store at index j - 1 (0-based)
        STR     R8, [R6, R0, LSL #2]
        ADDS    R7, R7, #1          ; j++
        B       cs_j

cs_end
        POP     {R4-R9, PC}
        ENDP
        END