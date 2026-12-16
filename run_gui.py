#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Запуск змейки в графическом окне: python run_gui.py

Собирает прошивку, поднимает симуляцию soc_top через cocotb и открывает окно pygame
(см. snake_gui.py). Нужны: Icarus Verilog, cocotb, pygame.

    pip install cocotb pygame
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RTL = ["rtl/alu.v", "rtl/control_unit.v", "rtl/memory.v", "rtl/mmio.v",
       "rtl/pc_reg.v", "rtl/reg_file.v", "rtl/soc_top.v"]


def main():
    os.makedirs(os.path.join(HERE, "build"), exist_ok=True)
    subprocess.check_call(
        [sys.executable, "asm/assembler.py", "asm/snake.asm", "build/snake.hex"], cwd=HERE
    )

    try:
        from cocotb_tools.runner import get_runner      # cocotb 2.x
    except ImportError:
        from cocotb.runner import get_runner            # cocotb 1.x

    sys.path.insert(0, HERE)                            # чтобы cocotb нашёл snake_gui
    rom = os.path.join(HERE, "build", "snake.hex").replace("\\", "/")
    build_dir = os.path.join(HERE, "build", "cocotb")

    runner = get_runner("icarus")
    runner.build(
        sources=[os.path.join(HERE, path) for path in RTL],
        hdl_toplevel="soc_top",
        build_dir=build_dir,
        parameters={"ROM_FILE": f'"{rom}"', "MMIO_ENABLE": 1},
        always=True,
    )
    runner.test(
        hdl_toplevel="soc_top",
        test_module="snake_gui",
        build_dir=build_dir,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
