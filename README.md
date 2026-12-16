# Курсовая: SoC + змейка

Процессор из `rtl/` выполняет программы на ассемблере из `asm/`, тестбенчи из `tb/`
запускают их в Icarus Verilog и печатают результат в консоль.
Змейку можно смотреть в графическом окне (cocotb + pygame) или в консоли.

## Что должно быть установлено

- Icarus Verilog (`iverilog`, `vvp`) — https://bleyer.org/icarus/
- Python 3 — для ассемблера и запуска

Проверка: `iverilog -V` и `python --version`.
Если `python` не найден, попробуй `py -3`.

Для графического окна змейки ещё нужны две библиотеки:

```
pip install cocotb pygame
```

### Если пишет, что `iverilog` или `vvp` не найдены

Значит, Icarus Verilog не установлен или при установке не прописан в PATH.

1. Скачай установщик с https://bleyer.org/icarus/ (подойдёт `iverilog-v12-20220611-x64_setup.exe`
   или более новый).
2. При установке укажи путь без пробелов и кириллицы, например `C:\iverilog`.
3. На шаге с галочками включи `Add executable folder(s) to the user PATH`.
4. После установки закрой PowerShell и открой заново — PATH обновляется только в новых окнах.
5. Проверь: `iverilog -V` должно вывести версию.

Если Icarus уже стоит, а PATH не прописан, добавь папку `C:\iverilog\bin`
(Пуск → «Переменные среды» → Path → Изменить → Создать) и перезапусти PowerShell.

## Общая сборка

Каждая часть — это программа `asm\<имя>.asm` → `build\<имя>.hex` и тестбенч `tb\tb_<имя>.v`.
RTL для всех частей один и тот же, поэтому список файлов в команде `iverilog` одинаковый
(перечислен явно: в Windows звёздочки `rtl\*.v` не раскрываются).

Папка `build` создаётся сама при сборке прошивки, отдельно её делать не надо.
Каждую команду вставляй в консоль целиком, одной строкой.

```
cd soc_game
```

## Часть 3 (оценка 3) — проверка LDI + SHL

```
python asm\assembler.py asm\test.asm build\test.hex
iverilog -o build\sim_test.vvp -s tb_test rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_test.v
vvp build\sim_test.vvp
```

Ожидаемо: `R1 = 0x0018` и `PASS ✅`.

## Часть 4 (оценка 4) — Reaction Timer

```
python asm\assembler.py asm\reaction.asm build\reaction.hex
iverilog -o build\sim_reaction.vvp -s tb_reaction rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_reaction.v
vvp build\sim_reaction.vvp
```

Нажатие `w` тестбенч имитирует сам, вводить ничего не надо.
Ожидаемо: время реакции в `RAM[0x01]` и `PASS ✅`.

## Часть 5 (оценка 5) — змейка

Поле 16x16. На экране: `@` — голова, `o` — тело, `*` — яблоко, `Score` — счёт.
Управление: `w` `a` `s` `d` или стрелки — вверх / влево / вниз / вправо, `q` или `Esc` — выход.

### В графическом окне (cocotb + pygame)

```
python run_gui.py
```

Скрипт сам соберёт прошивку, поднимет симуляцию процессора через cocotb и откроет окно.
Клавиши уходят в MMIO-входы процессора, окно рисует его видеопамять.
Скорость — константа `TICK` в `snake_gui.py` (по умолчанию шаг каждые 0.15 с).

### В консоли, без cocotb и pygame

```
python play.py
```

Клавиши вводятся без Enter, змейка ползёт сама (шаг каждые 0.25 с, константа `TICK` в `play.py`).

Вручную, по шагам (клавиша + Enter, кадры печатаются друг под другом):

```
python asm\assembler.py asm\snake.asm build\snake.hex
iverilog -o build\sim_game.vvp -s tb_game rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_game.v
vvp build\sim_game.vvp
```

Чтобы экран очищался, запускай через `play.py`: она передаёт `vvp` ключ `+ansi`
и включает обработку ESC-последовательностей в консоли Windows.

## Как устроена змейка

- Процессор выполняет `asm/snake.asm`: ждёт флаг готовности клавиши (`0x00F1`),
  читает код клавиши (`0x00F0`) и делает один шаг — проверяет стены и собственное тело,
  двигает голову, стирает хвост, а если съел яблоко — увеличивает счёт и ставит новое
  яблоко на свободную клетку.
- Видеопамять — банк `0x0100..0x01FF` (256 клеток), процессор может её и писать, и читать.
  Обычная RAM — `0x0000..0x00EF`: кольцевой буфер пути змейки (до 200 клеток),
  индексы головы и хвоста, счёт.
- В графическом режиме `snake_gui.py` (cocotb) гоняет такты, читает видеопамять
  и рисует клетки в окне pygame; нажатия клавиш подаёт на входы `key_code` / `key_ready`.
- В консольном режиме то же самое делает `tb/tb_game.v`: он читает stdin, одна строка — один тик
  (`w`/`a`/`s`/`d` — сменить направление, пустая строка — шаг в текущем направлении, `q` — выход).

Раньше ввод шёл через VPI-модуль `vpi/kb_input.c` (termios — только Linux и macOS).
Он удалён: ввод через stdin работает и на Windows, и без компилятора C.


## Часть 3 (оценка 3) — Алгоритм №20: циклический сдвиг массива

python asm\assembler.py asm\shift.asm build\shift.hex
iverilog -o build\sim_shift.vvp -s tb_shift rtl\alu.v rtl\control_unit.v rtl\memory.v rtl\mmio.v rtl\pc_reg.v rtl\reg_file.v rtl\soc_top.v tb\tb_shift.v
vvp build\sim_shift.vvp

Ожидаемо: RAM[0..4] = 4 5 1 2 3 и PASS ✅ (данные [1,2,3,4,5], K=2 загружаются через $readmemb).
