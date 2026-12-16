; ============================================================
; SNAKE GAME (вариант 2, оценка 5)
; Поле 16x16: клетки 0..255, coord = y*16 + x
; Видеопамять: 0x0100..0x01FF (банк 0x01); RAM: 0x0000..0x00EF
; R1 = голова (клетка), R2 = яблоко (клетка), R7 = клетка, где голова была до хода
; На экране: '@' — голова, 'o' — тело, '*' — яблоко
; RAM 0x0000..0x00C7 — кольцевой буфер пути (тело змейки, до 200 клеток)
; RAM 0x00E0 — индекс головы в буфере, 0x00E1 — индекс хвоста
; RAM 0x00E2 — счёт, 0x00E3 — база видеопамяти (0x0100)
; MMIO: 0x00F0 клавиша, 0x00F1 ready, 0x00F2 HALT
;
; Ход игры: тестбенч раз в тик отдаёт клавишу (w/a/s/d) в 0x00F0.
; Процессор ждёт флаг 0x00F1, читает клавишу и делает один шаг.
; ============================================================
start:
    LDI R1, 0x88          ; голова в центре поля (y=8, x=8)
    LDI R2, 0x00          ; первое яблоко
    LDI R3, 1
    SHL R3, 8
    STORE R3, 0xE3        ; база видеопамяти = 0x0100
    ; очистка экрана: 256 клеток с 0x0100 до 0x01FF
    LDI R3, 1
    SHL R3, 8             ; R3 = 0x0100
    LDI R6, 2
    SHL R6, 8             ; R6 = 0x0200
clear_loop:
    LDI R5, 0x20
    STORE_IND R3, R5
    LDI R5, 1
    ADD R3, R3, R5
    SUB R5, R3, R6
    BEQ R5, R0, clear_done
    JMP clear_loop
clear_done:
    STORE R1, 0x00        ; буфер пути: первая клетка — голова
    LDI R3, 1
    STORE R3, 0xE0        ; индекс головы
    LDI R3, 0
    STORE R3, 0xE1        ; индекс хвоста
    STORE R3, 0xE2        ; счёт = 0

draw:
    LOAD R4, 0xE3         ; R4 = 0x0100
    ADD R5, R1, R4
    LDI R6, 0x40
    STORE_IND R5, R6      ; '@' — голова
    LOAD R4, 0xE3
    ADD R5, R2, R4
    LDI R6, 0x2A
    STORE_IND R5, R6      ; '*' — яблоко

game_loop:
    LOAD R3, 0xF1         ; ждём тик от тестбенча
    BEQ R3, R0, game_loop
    LOAD R3, 0xF0         ; клавиша (чтение сбрасывает флаг)
    ADD R7, R1, R0        ; R7 = клетка, где голова была до хода
    LDI R4, 0x77          ; 'w'
    SUB R5, R3, R4
    BEQ R5, R0, move_up
    LDI R4, 0x73          ; 's'
    SUB R5, R3, R4
    BEQ R5, R0, move_down
    LDI R4, 0x61          ; 'a'
    SUB R5, R3, R4
    BEQ R5, R0, move_left
    LDI R4, 0x64          ; 'd'
    SUB R5, R3, R4
    BEQ R5, R0, move_right
    JMP game_loop         ; неизвестная клавиша — стоим на месте

move_up:
    LDI R4, 16
    SUB R1, R1, R4
    ADD R5, R1, R0
    SHR R5, 8             ; вышли за верхнее поле?
    BNE R5, R0, game_over
    JMP check_self

move_down:
    LDI R4, 16
    ADD R1, R1, R4
    ADD R5, R1, R0
    SHR R5, 8             ; вышли за нижнее поле?
    BNE R5, R0, game_over
    JMP check_self

move_left:
    LDI R4, 1
    SUB R1, R1, R4
    LDI R4, 15
    AND R5, R1, R4
    LDI R4, 15
    SUB R6, R5, R4        ; перескочили на предыдущую строку?
    BEQ R6, R0, game_over
    JMP check_self

move_right:
    LDI R4, 1
    ADD R1, R1, R4
    LDI R4, 15
    AND R5, R1, R4        ; перескочили на следующую строку?
    BEQ R5, R0, game_over

check_self:
    LOAD R4, 0xE3         ; R4 = 0x0100
    ADD R5, R7, R4
    LDI R6, 0x6F
    STORE_IND R5, R6      ; 'o' — клетка, где была голова, стала телом
    LOAD R4, 0xE3
    ADD R5, R1, R4
    LOAD_IND R5, R5       ; что лежит в клетке, куда ползём
    LDI R4, 0x6F
    SUB R6, R5, R4
    BNE R6, R0, push      ; не тело — едем дальше
    ; тело: можно заехать только в клетку хвоста (она сейчас очистится)
    LOAD R3, 0xE1
    LOAD_IND R3, R6       ; R6 = клетка хвоста
    SUB R5, R1, R6
    BEQ R5, R0, push
    JMP game_over

push:
    ; запоминаем новую голову в кольцевом буфере
    LOAD R3, 0xE0
    STORE_IND R3, R1
    LDI R4, 1
    ADD R3, R3, R4
    LDI R4, 200
    SUB R5, R3, R4
    BNE R5, R0, store_head
    LDI R3, 0
store_head:
    STORE R3, 0xE0
    ; яблоко?
    SUB R5, R1, R2
    BEQ R5, R0, eat_apple
    ; ход без еды: стираем хвост
erase_tail:
    LOAD R3, 0xE1
    LOAD_IND R3, R6       ; R6 = клетка хвоста
    LOAD R4, 0xE3         ; R4 = 0x0100
    ADD R5, R6, R4
    LDI R6, 0x20
    STORE_IND R5, R6      ; стираем хвост
    LDI R4, 1
    ADD R3, R3, R4
    LDI R4, 200
    SUB R5, R3, R4
    BNE R5, R0, store_tail
    LDI R3, 0
store_tail:
    STORE R3, 0xE1
    JMP draw

eat_apple:
    ; хвост не трогаем — змейка выросла на клетку
    LOAD R6, 0xE2
    LDI R4, 1
    ADD R6, R6, R4
    STORE R6, 0xE2
new_apple:
    RAND_GEN R2
    LDI R4, 0xFF
    AND R2, R2, R4        ; случайная клетка поля
    LOAD R4, 0xE3
    ADD R5, R2, R4
    LOAD_IND R5, R5       ; что лежит в клетке
    LDI R4, 0x20
    SUB R6, R5, R4
    BNE R6, R0, new_apple ; клетка занята — ищем другую
    LOAD R6, 0xE2
    LDI R4, 199
    SUB R5, R6, R4
    BNE R5, R0, draw      ; ещё можно расти
    JMP erase_tail        ; длина максимальная — хвост стираем как обычно

game_over:
    LDI R6, 1
    STORE R6, 0xF2
    HALT
