; ============================================================
; Задание на 4 (Вариант 5, задача 19): Reaction Timer
; 1. Случайная задержка (RAND_GEN)
; 2. Зажигаем LED (пишем '!' в 0x00)
; 3. Считаем циклы до нажатия 'w' (0x77)
; 4. Выводим результат в RAM 0x01 (младший байт) и 0x02 (старший)
; ============================================================
start:
    ; --- Случайная задержка ---
    RAND_GEN R1
    LDI R2, 0x7F
    AND R1, R1, R2         ; R1 = случайное число 0..127
    LDI R2, 1
    ADD R1, R1, R2         ; Гарантируем, что R1 >= 1

delay:
    BEQ R1, R0, flash
    LDI R2, 1
    SUB R1, R1, R2
    JMP delay

flash:
    ; --- Сбрасываем нажатия, случившиеся до зажигания LED ---
    LOAD R4, 0xF0
    ; --- Зажигаем LED: пишем '!' в 0x00 ---
    LDI R2, 0x21
    STORE R2, 0x00
    ; --- Счетчик циклов ожидания ---
    LDI R3, 0

wait_press:
    LOAD R4, 0xF1          ; флаг готовности клавиши
    BEQ R4, R0, tick
    ; Клавиша нажата — проверяем, что это 'w'
    LOAD R4, 0xF0
    LDI R5, 0x77
    SUB R6, R4, R5
    BEQ R6, R0, result
    ; Нажата не та клавиша — продолжаем
tick:
    LDI R2, 1
    ADD R3, R3, R2
    ; Ограничитель переполнения (0xFF = 255)
    LDI R2, 0xFF
    SUB R6, R3, R2
    BEQ R6, R0, timeout
    JMP wait_press

result:
    ; --- Выводим R3 в RAM 0x01 (младший байт) и 0x02 (старший) ---
    LDI R4, 0xFF
    AND R5, R3, R4         ; R5 = младшие 8 бит
    STORE R5, 0x01
    SHR R3, 8
    LDI R4, 0xFF
    AND R5, R3, R4         ; R5 = старшие 8 бит
    STORE R5, 0x02
    ; --- Гасим LED ---
    LDI R2, 0x20
    STORE R2, 0x00
    JMP done

timeout:
    ; --- Гасим LED и сообщаем о таймауте ---
    LDI R2, 0x20
    STORE R2, 0x00
    LDI R2, 0xFF
    STORE R2, 0x01
    LDI R2, 0
    STORE R2, 0x02
    JMP done

; HALT в этом процессоре не останавливает PC, поэтому крутимся на месте
done:
    JMP done
