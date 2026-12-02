	AREA    bchcode, CODE, READONLY
    THUMB
    PRESERVE8

    IMPORT  sendChar
    EXPORT  copy_words
    EXPORT  zero_words
    EXPORT  print_bit_array

    EXPORT  g1
    EXPORT  g2

    EXPORT  k_val
    EXPORT  r_val
    EXPORT  max_err_val
    EXPORT  nsym_val
    EXPORT  num_err_val
    EXPORT  message
    EXPORT  codeword
    EXPORT  received
    EXPORT  corrected
    EXPORT  generator
    EXPORT  temp_buf
    EXPORT  err_inject_pos
    EXPORT  syndrome
    EXPORT  C_poly
    EXPORT  error_pos

; Prints R1 word entries (0 or 1) as ASCII '0'/'1' followed by '\n'
; Inputs: R0 = word array pointer, R1 = element count
print_bit_array PROC
        PUSH    {R4-R6, LR}         ; Save LR for BL sendChar and R4-R6 across calls
        MOV     R4, R0              ; R4 = array pointer
        MOV     R5, R1              ; R5 = length
        MOVS    R6, #0              ; R6 = index
pba_l
        CMP     R6, R5
        BGE     pba_end
        LDR     R0, [R4, R6, LSL #2]
        CMP     R0, #0
        BEQ     pba_0
        MOVS    R0, #'1'
        B       pba_tx
pba_0
        MOVS    R0, #'0'
pba_tx
        BL      sendChar
        ADDS    R6, R6, #1
        B       pba_l
pba_end
        MOVS    R0, #'\n'
        BL      sendChar
        POP     {R4-R6, PC}
        ENDP

; Copies R2 32-bit words from R0 (source) to R1 (destination)
copy_words PROC
        MOVS    R3, #0              ; Leaf routine: uses only R0-R3, R12
cw_l
        CMP     R3, R2
        BGE     cw_end
        LDR     R12, [R0, R3, LSL #2]
        STR     R12, [R1, R3, LSL #2]
        ADDS    R3, R3, #1
        B       cw_l
cw_end
        BX      LR
        ENDP

; Sets R1 32-bit words starting at R0 to 0
zero_words PROC
        MOVS    R2, #0              ; Leaf routine: uses only R0-R3
        MOVS    R3, #0
zw_l
        CMP     R3, R1
        BGE     zw_end
        STR     R2, [R0, R3, LSL #2]
        ADDS    R3, R3, #1
        B       zw_l
zw_end
        BX      LR
        ENDP

; Generator polynomials (MSB to LSB)
g1              DCD     1, 1, 1, 0, 1, 0, 0, 0, 1          ; BCH (15,7), degree 8 (9 coeffs)
g2              DCD     1, 0, 1, 0, 0, 1, 1, 0, 1, 1, 1    ; BCH (15,5), degree 10 (11 coeffs)

        AREA    bchdata, DATA, READWRITE
        ALIGN   4

k_val           SPACE   4           ; Message bit length k (7 or 5)
r_val           SPACE   4           ; Parity bit length n - k (8 or 10)
max_err_val     SPACE   4           ; Max correctable errors t (2 or 3)
nsym_val        SPACE   4           ; Number of syndromes 2*t (4 or 6)
num_err_val     SPACE   4           ; User/testbench-supplied error count

message         SPACE   28          ; Up to 7 words
codeword        SPACE   60          ; 15 words
received        SPACE   60          ; 15 words
corrected       SPACE   60          ; 15 words
generator       SPACE   44          ; Up to 11 words
temp_buf        SPACE   60          ; 15 words for polynomial division
err_inject_pos  SPACE   12          ; Up to 3 error positions

syndrome        SPACE   24          ; Up to 6 syndromes
C_poly          SPACE   28          ; Error locator polynomial coefficients
error_pos       SPACE   24          ; Detected error bit indices
        END