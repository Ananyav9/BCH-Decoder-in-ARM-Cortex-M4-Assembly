	AREA    bchcode, CODE, READONLY
    THUMB
    PRESERVE8

    IMPORT  gf_mul
    IMPORT  gf_div
    IMPORT  copy_words
    IMPORT  zero_words
    EXPORT  berlekamp_massey

; Finds error locator polynomial C(x) and degree L from syndromes
; Inputs: R0 = syndrome array, R1 = nsym, R2 = C_poly output array -> Returns R0 = L
berlekamp_massey PROC
        PUSH    {R4-R11, LR}        ; Save LR and loop/state variables R4-R11 across BL calls
        MOV     R4, R0              ; R4 = syndrome pointer
        MOV     R5, R1              ; R5 = nsym
        MOV     R6, R2              ; R6 = C(x) pointer

        MOV     R0, R6              ; Clear C(x) (7 words)
        MOVS    R1, #7
        BL      zero_words

        LDR     R7, =B_poly         ; R7 = B(x) pointer, clear 7 words
        MOV     R0, R7
        MOVS    R1, #7
        BL      zero_words

        MOVS    R0, #1              ; Initialize C(0) = 1 and B(0) = 1
        STR     R0, [R6]
        STR     R0, [R7]

        MOVS    R8, #0              ; R8 = L (current error count / poly degree)
        MOVS    R9, #1              ; R9 = m (shift since last update)
        MOVS    R10, #1             ; R10 = b (previous discrepancy)
        MOVS    R11, #0             ; R11 = n (step index 0..nsym-1)

bm_n
        CMP     R11, R5             ; Processed all syndromes?
        BGE     bm_end

        ; Compute discrepancy d = S[n] + sum_{i=1..L} C[i] * S[n - i]
        LDR     R0, [R4, R11, LSL #2] ; R0 = d = S[n]
        MOVS    R1, #1              ; R1 = i
bm_d1
        CMP     R1, R8
        BGT     bm_d1_ok
        LDR     R2, [R6, R1, LSL #2] ; R2 = C[i]
        SUBS    R3, R11, R1         ; R3 = n - i
        LDR     R3, [R4, R3, LSL #2] ; R3 = S[n - i]
        PUSH    {R0, R1}            ; Preserve running d and index i across gf_mul
        MOV     R0, R2
        MOV     R1, R3
        BL      gf_mul
        MOV     R2, R0
        POP     {R0, R1}
        EOR     R0, R0, R2          ; d ^= C[i] * S[n - i]
        ADDS    R1, R1, #1
        B       bm_d1

bm_d1_ok
        CMP     R0, #0              ; If discrepancy is 0, no polynomial update needed
        BNE     bm_nz
        ADDS    R9, R9, #1          ; m++
        B       bm_next

bm_nz
        PUSH    {R0}                ; Save discrepancy d across copy_words
        LDR     R1, =T_poly         ; Backup current C(x) into T_poly
        MOV     R0, R6
        MOVS    R2, #7
        BL      copy_words
        POP     {R0}

        PUSH    {R0}                ; Compute scale factor R12 = d / b
        MOV     R1, R10
        BL      gf_div
        MOV     R12, R0
        POP     {R0}

        ; Update C(x + x^m) = C(x) + (d / b) * x^m * B(x)
        MOVS    R1, #0              ; R1 = i
bm_upd
        ADD     R2, R1, R9          ; R2 = i + m
        CMP     R2, R5
        BGT     bm_upd_ok
        LDR     R0, [R7, R1, LSL #2] ; R0 = B[i]
        PUSH    {R1, R2}            ; Preserve loop index i and target index i+m
        MOV     R1, R12             ; R1 = d / b
        BL      gf_mul              ; R0 = (d / b) * B[i]
        POP     {R1, R2}
        LDR     R3, [R6, R2, LSL #2] ; R3 = C[i + m]
        EOR     R3, R3, R0          ; C[i + m] ^= (d / b) * B[i]
        STR     R3, [R6, R2, LSL #2]
        ADDS    R1, R1, #1
        B       bm_upd

bm_upd_ok
        ; Recompute discrepancy d with updated C(x)
        LDR     R0, [R4, R11, LSL #2]
        MOVS    R1, #1
bm_d2
        CMP     R1, R8
        BGT     bm_d2_ok
        LDR     R2, [R6, R1, LSL #2]
        SUBS    R3, R11, R1
        LDR     R3, [R4, R3, LSL #2]
        PUSH    {R0, R1}
        MOV     R0, R2
        MOV     R1, R3
        BL      gf_mul
        MOV     R2, R0
        POP     {R0, R1}
        EOR     R0, R0, R2
        ADDS    R1, R1, #1
        B       bm_d2

bm_d2_ok
        LSLS    R1, R8, #1          ; Compare 2*L with n
        CMP     R1, R11
        BGT     bm_inc_m

        MOV     R10, R0             ; Update b = d
        RSB     R8, R8, R11         ; Update L = n - L + 1
        ADDS    R8, R8, #1

        LDR     R0, =T_poly         ; Copy saved T_poly into B_poly
        MOV     R1, R7
        MOVS    R2, #7
        BL      copy_words
        MOVS    R9, #1              ; Reset shift m = 1
        B       bm_next

bm_inc_m
        ADDS    R9, R9, #1          ; m++
bm_next
        ADDS    R11, R11, #1        ; n++
        B       bm_n

bm_end
        MOV     R0, R8              ; Return L in R0
        POP     {R4-R11, PC}
        ENDP

        AREA    bchdata, DATA, READWRITE
        ALIGN   4
B_poly  SPACE   28                  ; 7 words * 4 bytes
T_poly  SPACE   28                  ; 7 words * 4 bytes
        END