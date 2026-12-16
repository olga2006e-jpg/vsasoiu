start:
LDI R1, 0
LDI R2, 0
loop:
LOAD R3, 0xF1
BEQ R3, R0, render      ; ← Исправлено
LOAD R3, 0xF0
LDI R4, 0x77
SUB R5, R3, R4
BEQ R5, R0, inc         ; ← Исправлено
LDI R4, 0x73
SUB R5, R3, R4
BEQ R5, R0, dec         ; ← Исправлено
JMP render
inc:
LDI R4, 1
ADD R2, R2, R4
LDI R4, 10
SUB R5, R2, R4
BEQ R5, R0, inc_tens    ; ← Исправлено
JMP render
inc_tens:
LDI R2, 0
LDI R4, 1
ADD R1, R1, R4
LDI R4, 10
SUB R5, R1, R4
BEQ R5, R0, inc_tens_reset  ; ← Исправлено
JMP render
inc_tens_reset:
LDI R1, 0
JMP render
dec:
LDI R4, 1
SUB R2, R2, R4
LDI R4, 1
ADD R6, R2, R4
BEQ R6, R0, dec_wrap    ; ← Исправлено
JMP render
dec_wrap:
LDI R2, 9
LDI R4, 1
SUB R1, R1, R4
LDI R4, 1
ADD R6, R1, R4
BEQ R6, R0, dec_tens_wrap  ; ← Исправлено
JMP render
dec_tens_wrap:
LDI R1, 9
JMP render
render:
LDI R4, 0x30
ADD R4, R4, R1
STORE R4, 0x00
LDI R4, 0x30
ADD R4, R4, R2
STORE R4, 0x01
JMP loop