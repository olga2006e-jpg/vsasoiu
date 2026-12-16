# Курсовая работа: SoC + Змейка

**Дисциплина:** Вычислительные средства АСОИУ  
**Группа:** ИУ5-51Б  
**Вариант:** 5  

| Уровень | Задание | Файлы |
|---------|---------|-------|
| **3** | Алгоритм №20: циклический сдвиг массива на K вправо | `asm/shift.asm`, `tb/tb_shift.v`, `asm/shift_data.bin` |
| **4** | Утилита №19: Reaction Timer + ассемблер | `asm/reaction.asm`, `tb/tb_reaction.v`, `asm/assembler.py` |
| **5** | Игра №2: Snake + Hardware Acceleration (LFSR) | `asm/snake.asm`, `tb/tb_game.v`, `rtl/alu.v` |

---

## Архитектура процессора (ISA)

### Формат команд

**R-формат:** `[15:11] opcode | [10:8] rd | [7:5] rs | [4:0] rt`  
**I-формат:** `[15:11] opcode | [10:8] rd | [7:0] imm8`

### Набор команд

| Мнемоника | OpCode | Формат | Описание |
|-----------|--------|--------|----------|
| NOP | 0x00 | — | Нет операции |
| LDI | 0x01 | I | Загрузка константы: `rd = imm8` |
| LOAD | 0x02 | I | Загрузка из памяти: `rd = RAM[imm8]` |
| STORE | 0x03 | I | Запись в память: `RAM[imm8] = rd` |
| LOAD_IND | 0x04 | R | Косвенная загрузка: `rd = RAM[rs]` |
| STORE_IND | 0x05 | R | Косвенная запись: `RAM[rs] = rt` |
| ADD | 0x06 | R | Сложение: `rd = rs + rt` |
| SUB | 0x07 | R | Вычитание: `rd = rs - rt` |
| AND | 0x08 | R | Побитовое И |
| OR | 0x09 | R | Побитовое ИЛИ |
| XOR | 0x0A | R | Побитовое исключающее ИЛИ |
| NOT | 0x0B | R | Побитовое отрицание |
| SHL | 0x0C | I | Сдвиг влево: `rd = rd << imm8` |
| SHR | 0x0D | I | Сдвиг вправо: `rd = rd >> imm8` |
| JMP | 0x0E | I | Безусловный переход |
| BEQ | 0x0F | I | Переход если rs == 0 |
| BNE | 0x10 | I | Переход если rs != 0 |
| RAND_GEN | 0x11 | R | Аппаратный ГПСЧ (LFSR): `rd = lfsr` |
| HALT | 0x1F | — | Остановка процессора |

### Регистры

- 8 регистров общего назначения R0–R7 (16 бит)
- R0 аппаратно зафиксирован в 0
- Флаг zero формируется АЛУ для ветвления

### Адресное пространство

| Диапазон | Назначение |
|----------|------------|
| 0x0000–0x00EF | Data RAM (256 байт) |
| 0x00F0 | MMIO: код клавиши |
| 0x00F1 | MMIO: флаг готовности клавиши |
| 0x00F2 | MMIO: HALT-сигнал |
| 0x0100–0x01FF | Видеопамять (16×16) |

---

## Структура проекта



vsasoiu/
├── rtl/ # Исходники процессора (Verilog)
│ ├── alu.v # АЛУ + LFSR для RAND_GEN
│ ├── control_unit.v
│ ├── memory.v # ROM + RAM
│ ├── mmio.v
│ ├── pc_reg.v
│ ├── reg_file.v
│ └── soc_top.v # Топ-уровень SoC
├── asm/ # Программы на ассемблере + ассемблер
│ ├── assembler.py
│ ├── isa.py
│ ├── shift.asm # Оценка 3: циклический сдвиг
│ ├── shift_data.bin # Исходные данные для shift
│ ├── reaction.asm # Оценка 4: Reaction Timer
│ ├── snake.asm # Оценка 5: Змейка
│ ├── test.asm # Smoke-тест ISA
│ └── bcd_counter.asm
├── tb/ # Тестбенчи (Verilog)
│ ├── tb_shift.v
│ ├── tb_reaction.v
│ ├── tb_game.v
│ ├── tb_test.v
│ └── tb_bcd.v
├── build/ # Артефакты сборки (hex, vvp, vcd) — в .gitignore
└── README.md





---

## Установка

### Обязательное

- **Icarus Verilog** (`iverilog`, `vvp`) — https://bleyer.org/icarus/
- **Python 3.8+** — для ассемблера

Проверка:

iverilog -V
python --version


Для графического режима змейки (оценка 5)
pip install cocotb pygame



### Оценка 3 — Алгоритм №20: циклический сдвиг массива

Сдвигает массив `[1,2,3,4,5]` на K=2 позиции вправо → `[4,5,1,2,3]`.
Исходные данные загружаются через `$readmemb` из `asm/shift_data.bin`.


python asm\assembler.py asm\shift.asm build\shift.hex
iverilog -o build\sim_shift.vvp -s tb_shift rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_shift.v
vvp build\sim_shift.vvp


--- RESULT OF A CYCLIC SHIFT ---
Original array: 1 2 3 4 5, shift by K=2 to the right
RAM[0..4] = 4 5 1 2 3
PASS (got 4 5 1 2 3)



Оценка 4 — Утилита №19: Reaction Timer
Программа ждёт случайное время, зажигает LED, считает циклы до нажатия w.
python asm\assembler.py asm\reaction.asm build\reaction.hex
iverilog -o build\sim_reaction.vvp -s tb_reaction rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_reaction.v
vvp build\sim_reaction.vvp

--- RESULT REACTION TIMER ---
LED (RAM[0x00]) = 0x20 (off)
Reaction time: RAM[0x01] = 238, RAM[0x02] = 0
PASS (the reaction time counter was triggered)

Оценка 5 — Игра №2: Snake + Hardware Acceleration
Консольный режим (без cocotb)
python asm\assembler.py asm\snake.asm build\snake.hex
iverilog -o build\sim_game.vvp -s tb_game rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_game.v
vvp build\sim_game.vvp


Управление: w/a/s/d + Enter на каждый тик, q — выход.
Графический режим (cocotb + pygame)
python run_gui.py


Управление: w/a/s/d или стрелки, q/Esc — выход.
Hardware Acceleration: кастомная инструкция RAND_GEN (OpCode 0x11) — аппаратный LFSR-генератор псевдослучайных чисел в alu.v. Используется для размещения яблока за 1 такт.
