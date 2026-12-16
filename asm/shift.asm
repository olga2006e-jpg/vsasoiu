; Cyclic right shift of array by K positions (task 20)
; Source array and K are loaded into RAM first, then shifted by loops

start:
    ; --- init source array [1,2,3,4,5] into RAM[0..4] ---
    LDI   R1, 1
    STORE R1, 0x00
    LDI   R1, 2
    STORE R1, 0x01
    LDI   R1, 3
    STORE R1, 0x02
    LDI   R1, 4
    STORE R1, 0x03
    LDI   R1, 5
    STORE R1, 0x04
    ; --- init K = 2 ---
    LDI   R1, 2
    STORE R1, 0x0F

    ; --- load K and run the shift ---
    LOAD  R1, 0x0F        ; R1 = K
    LDI   R7, 0x04        ; R7 = last index (N-1)
    LDI   R4, 1           ; R4 = const 1

outer:
    BEQ   R1, R0, done    ; K == 0 -> finish
    ADD   R5, R0, R7      ; R5 = last
    LOAD_IND R5, R3       ; R3 = RAM[last]  (tmp)
    ADD   R2, R0, R7      ; R2 = i = last

inner:
    BEQ   R2, R0, place   ; i == 0 -> write tmp to RAM[0]
    SUB   R5, R2, R4      ; R5 = i-1
    LOAD_IND R5, R6       ; R6 = RAM[i-1]
    ADD   R5, R0, R2      ; R5 = i
    STORE_IND R5, R6      ; RAM[i] = RAM[i-1]
    SUB   R2, R2, R4      ; i = i - 1
    JMP   inner

place:
    LDI   R5, 0
    STORE_IND R5, R3      ; RAM[0] = tmp
    SUB   R1, R1, R4      ; K = K - 1
    JMP   outer

done:
    HALT