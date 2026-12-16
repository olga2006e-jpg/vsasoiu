; test.asm — Проверка LDI + SHL
; Ожидаемый результат: R1 = 0x18
start:
    LDI R1, 3
    SHL R1, 3
    HALT