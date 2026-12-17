; ============================================================
; Задание на 4 (Вариант 5, задача 19): Reaction Timer
; ============================================================
start:
    ; --- Случайная задержка (0..31 + 1 = 1..32 такта) ---
    RAND_GEN R1
    LDI R2, 0x1F          ; было 0x7F, стало 0x1F (меньше задержка)
    AND R1, R1, R2
    LDI R2, 1
    ADD R1, R1, R2

delay:
    BEQ R1, R0, flash
    LDI R2, 1
    SUB R1, R1, R2
    JMP delay

flash:
    LDI R2, 0x21
    STORE R2, 0x00        ; LED on
    LDI R3, 0

wait_press:
    LOAD R4, 0xF1
    BEQ R4, R0, tick
    LOAD R4, 0xF0
    LDI R5, 0x77
    SUB R6, R4, R5
    BEQ R6, R0, result

tick:
    LDI R2, 1
    ADD R3, R3, R2
    LDI R2, 0xFF
    SUB R6, R3, R2
    BEQ R6, R0, timeout
    JMP wait_press

result:
    LDI R4, 0xFF
    AND R5, R3, R4
    STORE R5, 0x01
    SHR R3, 8
    LDI R4, 0xFF
    AND R5, R3, R4
    STORE R5, 0x02
    LDI R2, 0x20
    STORE R2, 0x00        ; LED off
    HALT

timeout:
    LDI R2, 0x20
    STORE R2, 0x00        ; LED off (даже при таймауте)
    LDI R2, 0xEE
    STORE R2, 0x01        ; маркер ошибки
    HALT