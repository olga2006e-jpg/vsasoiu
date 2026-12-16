#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Запуск змейки: python play.py

Собирает прошивку и симуляцию, запускает vvp и передаёт ему клавиши без Enter.
Змейка ползёт сама: каждые TICK секунд один шаг в текущем направлении.
Управление: w/a/s/d, выход — q.

Без play.py игра тоже работает, но по шагам:
    vvp build/sim_game.vvp      и вводить w/a/s/d + Enter
"""
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
SIM = "build/sim_game.vvp"
TICK = 0.25                      # секунд на один шаг змейки
KEYS = "wasd"

RTL = ["rtl/alu.v", "rtl/control_unit.v", "rtl/memory.v", "rtl/mmio.v",
       "rtl/pc_reg.v", "rtl/reg_file.v", "rtl/soc_top.v"]


def build():
    """Собирает build/snake.hex и build/sim_game.vvp."""
    os.makedirs(os.path.join(HERE, "build"), exist_ok=True)
    subprocess.check_call([sys.executable, "asm/assembler.py", "asm/snake.asm", "build/snake.hex"],
                          cwd=HERE)
    subprocess.check_call(["iverilog", "-o", SIM, "-s", "tb_game"] + RTL + ["tb/tb_game.v"], cwd=HERE)


def enable_ansi():
    """Разрешаем ESC-последовательности (очистку экрана) в консоли Windows."""
    if os.name != "nt":
        return
    try:
        import ctypes
        kernel32 = ctypes.windll.kernel32
        handle = kernel32.GetStdHandle(-11)                    # STD_OUTPUT_HANDLE
        mode = ctypes.c_uint32()
        if kernel32.GetConsoleMode(handle, ctypes.byref(mode)):
            kernel32.SetConsoleMode(handle, mode.value | 0x0004)  # VIRTUAL_TERMINAL_PROCESSING
    except Exception:
        pass


if os.name == "nt":
    import msvcrt

    def setup_terminal():
        pass

    def restore_terminal():
        pass

    def poll_key(timeout):
        """Нажатая клавиша или None; ждём не дольше timeout секунд."""
        end = time.monotonic() + timeout
        while True:
            if msvcrt.kbhit():
                return msvcrt.getwch()
            left = end - time.monotonic()
            if left <= 0:
                return None
            time.sleep(min(0.01, left))
else:
    import select
    import termios
    import tty

    _saved = None

    def setup_terminal():
        global _saved
        if not sys.stdin.isatty():
            print("Внимание: ввод не с терминала — клавиши придётся подтверждать Enter.")
            return
        _saved = termios.tcgetattr(sys.stdin.fileno())
        tty.setcbreak(sys.stdin.fileno())

    def restore_terminal():
        if _saved is not None:
            termios.tcsetattr(sys.stdin.fileno(), termios.TCSADRAIN, _saved)

    def poll_key(timeout):
        r, _, _ = select.select([sys.stdin], [], [], timeout)
        if r:
            ch = sys.stdin.read(1)
            if ch:
                return ch
            time.sleep(timeout)      # stdin закрыт (EOF) — не крутимся вхолостую
        return None


def main():
    try:
        build()
    except FileNotFoundError as e:
        print("Не найден файл или программа:", e)
        print("Нужны Python 3 и Icarus Verilog (iverilog, vvp) в PATH.")
        return 1
    except subprocess.CalledProcessError as e:
        print("Сборка не удалась:", e)
        return 1

    enable_ansi()
    setup_terminal()
    proc = subprocess.Popen(["vvp", SIM, "+ansi"], stdin=subprocess.PIPE, cwd=HERE)

    def send(text):
        try:
            proc.stdin.write(text.encode())
            proc.stdin.flush()
            return True
        except (BrokenPipeError, OSError):
            return False

    try:
        time.sleep(0.3)                 # чтобы подсказка не стёрлась первым кадром
        print("Нажми w/a/s/d, чтобы начать (q — выход)")
        while proc.poll() is None:
            ch = poll_key(0.05)
            if ch is None:
                continue
            ch = ch.lower()
            if ch == "q":
                send("q\n")
                return 0
            if ch in KEYS:
                send(ch + "\n")
                break

        next_tick = time.monotonic() + TICK
        while proc.poll() is None:
            ch = poll_key(0.01)
            if ch is not None:
                ch = ch.lower()
                if ch == "q":
                    send("q\n")
                    break
                if ch in KEYS:
                    send(ch + "\n")
                    next_tick = time.monotonic() + TICK
            now = time.monotonic()
            if now >= next_tick:
                if not send("\n"):      # симуляция уже завершилась
                    break
                next_tick = now + TICK
    except KeyboardInterrupt:
        pass
    finally:
        restore_terminal()
        if proc.poll() is None:
            proc.kill()
        proc.wait()
    return 0


if __name__ == "__main__":
    sys.exit(main())
