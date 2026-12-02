	AREA    bchcode, CODE, READONLY
    THUMB
    PRESERVE8

    EXPORT  gf_init
    EXPORT  gf_mul
    EXPORT  gf_div
    EXPORT  alpha_pow
; Builds gf_exp and gf_log lookup tables for GF(2^4) using primitive polynomial x^4 + x + 1 (0x13)
gf_init PROC
        LDR     R0, =gf_exp
        LDR     R1, =gf_log
        MOVS    R2, #0 ;exponent i (0..14)
        MOVS    R3, #1 ;current field value (starts at alpha^0 = 1)

gfi_l1
        CMP     R2, #15 ; Fill first 15 powers (alpha^0 .. alpha^14)
        BGE     gfi_l2
        STR     R3, [R0, R2, LSL #2] ; gf_exp[i] = R3
        STR     R2, [R1, R3, LSL #2] ; gf_log[R3] = i
        LSLS    R3, R3, #1 ; Multiply by alpha (shift left by 1)
        TST     R3, #16 ; Check if bit 4 overflowed (value >= 16)
        BEQ     gfi_n1
        EORS    R3, R3, #0x13 ; Reduce modulo x^4 + x + 1 (0x13)
gfi_n1
        ADDS    R2, R2, #1 ;Increase counter
        B       gfi_l1

gfi_l2
        MOVS    R2, #15 ; Mirror gf_exp[0..14] into gf_exp[15..29] to avoid mod 15 on multiply
gfi_l3
        CMP     R2, #30
        BGE     gfi_end
        SUBS    R4, R2, #15 ; R4 = R2 - 15
        LDR     R5, [R0, R4, LSL #2]
        STR     R5, [R0, R2, LSL #2]
        ADDS    R2, R2, #1 ;Increase counter
        B       gfi_l3

gfi_end
        BX      LR
        ENDP
; Multiplies two GF(16) elements: R0 = gf_mul(R0, R1)
gf_mul  PROC
        CMP     R0, #0 ; Anything times 0 is 0
        BEQ     gfm_z
        CMP     R1, #0
        BEQ     gfm_z
        LDR     R2, =gf_log
        LDR     R3, =gf_exp
        LDR     R0, [R2, R0, LSL #2] ; R0 = log(a)
        LDR     R1, [R2, R1, LSL #2] ; R1 = log(b)
        ADDS    R0, R0, R1 ; Add exponents (mirrored table handles >= 15)
        LDR     R0, [R3, R0, LSL #2]; Lookup alpha^(log(a)+log(b))
        BX      LR
gfm_z
        MOVS    R0, #0
        BX      LR
        ENDP
; Divides two GF(16) elements: R0 = gf_div(R0, R1) (returns 0 if R0 == 0)
gf_div  PROC
        CMP     R0, #0
        BEQ     gfd_z
        CMP     R1, #0
        BEQ     gfd_z
        LDR     R2, =gf_log
        LDR     R3, =gf_exp
        LDR     R0, [R2, R0, LSL #2] ; R0 = log(a)
        LDR     R1, [R2, R1, LSL #2] ; R1 = log(b)
        SUBS    R0, R0, R1          ; R0 = log(a) - log(b)
        BGE     gfd_p               ; Wrap negative exponent into 0..14
        ADDS    R0, R0, #15
gfd_p
        LDR     R0, [R3, R0, LSL #2] ; Lookup element
        BX      LR
gfd_z
        MOVS    R0, #0
        BX      LR
        ENDP

; Computes alpha^(R0 mod 15) in GF(16): R0 = alpha_pow(R0)
alpha_pow PROC
        MOVS    R1, #15
        SDIV    R2, R0, R1          ; R2 = R0 / 15
        MLS     R0, R2, R1, R0      ; R0 = R0 mod 15 (can be negative if R0 < 0)
        CMP     R0, #0
        BGE     ap_p
        ADDS    R0, R0, #15         ; Make remainder positive in 0..14
ap_p
        LDR     R1, =gf_exp
        LDR     R0, [R1, R0, LSL #2]
        BX      LR
        ENDP

        AREA    bchdata, DATA, READWRITE
        ALIGN   4
gf_exp  SPACE   120                 ; 30 words * 4 bytes
gf_log  SPACE   64                  ; 16 words * 4 bytes
        END