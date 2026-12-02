	AREA    bchcode, CODE, READONLY
    THUMB
    PRESERVE8

    IMPORT  alpha_pow
    IMPORT  gf_mul
    EXPORT  chien_search

; Evaluates C(alpha^-p) for p = 0..14 to find error bit indices
; Inputs: R0 = C_poly, R1 = L (degree), R2 = error_pos output array -> Returns R0 = error count
chien_search PROC
        PUSH    {R4-R11, LR}        ; Save LR and loop/state variables R4-R11 across BL calls
        MOV     R4, R0              ; R4 = C(x) pointer
        MOV     R5, R1              ; R5 = L
        MOV     R6, R2              ; R6 = error_pos array pointer
        MOVS    R7, #0              ; R7 = number of roots (errors) found
        MOVS    R8, #0              ; R8 = p (0..14)

cs_p
        CMP     R8, #15             ; Tested all 15 codeword positions?
        BGE     cs_end

        RSB     R0, R8, #15         ; alpha^(15 - p) == alpha^(-p) in GF(16)
        BL      alpha_pow
        MOV     R9, R0              ; R9 = z = alpha^(-p)

        MOVS    R10, #0             ; R10 = polynomial evaluation sum
        MOVS    R11, #1             ; R11 = z^i (starts at z^0 = 1)
        MOVS    R12, #0             ; R12 = term index i (0..L)

cs_i
        CMP     R12, R5             ; Evaluated all terms 0..L?
        BGT     cs_root
        LDR     R0, [R4, R12, LSL #2] ; R0 = C[i]
        MOV     R1, R11             ; R1 = z^i
        BL      gf_mul              ; R0 = C[i] * z^i
        EOR     R10, R10, R0        ; Accumulate into polynomial value

        MOV     R0, R11             ; Advance power: z^(i+1) = z^i * z
        MOV     R1, R9
        BL      gf_mul
        MOV     R11, R0

        ADD     R12, R12, #1        ; i++
        B       cs_i

cs_root
        CMP     R10, #0             ; C(alpha^-p) == 0 means error at bit index 14 - p
        BNE     cs_next
        RSB     R0, R8, #14         ; Array index (0 = leftmost bit, 14 = rightmost bit)
        STR     R0, [R6, R7, LSL #2]
        ADDS    R7, R7, #1          ; Increment found error count

cs_next
        ADDS    R8, R8, #1          ; p++
        B       cs_p

cs_end
        MOV     R0, R7              ; Return count of found errors in R0
        POP     {R4-R11, PC}
        ENDP
        END
