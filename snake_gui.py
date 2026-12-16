# -*- coding: utf-8 -*-
"""Змейка в графическом окне: cocotb + pygame.

Тестбенч на Python: гоняет процессор из rtl/, читает его видеопамять
и рисует поле 16x16 в окне pygame. Клавиши уходят в MMIO-входы процессора.

Запуск:  python run_gui.py
"""
import time

import cocotb
import pygame
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

WIDTH = HEIGHT = 16          # поле 16x16 клеток
CELL = 32                    # пикселей на клетку
TICK = 0.15                  # секунд на один шаг змейки
CYCLES_PER_TICK = 800        # тактов процессору на ход и отрисовку
SCORE_ADDR = 0xE2            # RAM: счёт

CH_EMPTY, CH_HEAD, CH_BODY, CH_APPLE = 0x20, 0x40, 0x6F, 0x2A

COLOR_BG = (18, 20, 24)
COLOR_HEAD = (120, 255, 120)
COLOR_BODY = (40, 170, 70)
COLOR_APPLE = (230, 60, 60)
COLOR_TEXT = (230, 230, 230)
CELL_COLORS = {CH_HEAD: COLOR_HEAD, CH_BODY: COLOR_BODY, CH_APPLE: COLOR_APPLE}

KEYS = {
    pygame.K_w: "w", pygame.K_UP: "w",
    pygame.K_s: "s", pygame.K_DOWN: "s",
    pygame.K_a: "a", pygame.K_LEFT: "a",
    pygame.K_d: "d", pygame.K_RIGHT: "d",
}
QUIT_KEYS = (pygame.K_q, pygame.K_ESCAPE)


def make_clock(dut):
    """Clock с периодом 10 нс — в cocotb 2.x аргумент unit, в 1.x — units."""
    try:
        return Clock(dut.clk, 10, unit="ns")
    except TypeError:
        return Clock(dut.clk, 10, units="ns")


def make_keyboard_input():
    """Отдаёт клавишу, нажатую до конца тика: "" — ничего, None — выход."""

    def next_key(deadline):
        pressed = ""
        while True:
            for event in pygame.event.get():
                if event.type == pygame.QUIT:
                    return None
                if event.type == pygame.KEYDOWN:
                    if event.key in QUIT_KEYS:
                        return None
                    key = KEYS.get(event.key)
                    if key is not None:
                        pressed = key
            if time.monotonic() >= deadline:
                return pressed
            time.sleep(0.005)

    return next_key


def read_cells(dut):
    """Видеопамять процессора: 256 клеток, символы как в snake.asm."""
    vram = dut.u_mmio.vram
    return [int(vram[i].value) for i in range(WIDTH * HEIGHT)]


def read_score(dut):
    return int(dut.u_mem.ram[SCORE_ADDR].value)


def draw(window, font, dut):
    window.fill(COLOR_BG)
    for i, ch in enumerate(read_cells(dut)):
        color = CELL_COLORS.get(ch)
        if color is None:
            continue
        y, x = divmod(i, WIDTH)
        pygame.draw.rect(
            window, color,
            (x * CELL + 3, y * CELL + 3, CELL - 6, CELL - 6),
            border_radius=6,
        )
    window.blit(
        font.render(f"Score: {read_score(dut)}", True, COLOR_TEXT),
        (10, HEIGHT * CELL + 8),
    )
    pygame.display.flip()


def show_game_over(window, font, dut):
    text = font.render(f"GAME OVER   Score: {read_score(dut)}", True, COLOR_APPLE)
    window.blit(text, text.get_rect(center=window.get_rect().center))
    pygame.display.flip()
    end = time.monotonic() + 3
    while time.monotonic() < end:
        for event in pygame.event.get():
            if event.type == pygame.QUIT:
                return
        time.sleep(0.02)


async def run_game(dut, next_key):
    """Игра: next_key(deadline) отдаёт клавишу на каждый тик (см. make_keyboard_input)."""
    cocotb.start_soon(make_clock(dut).start())

    dut.key_code.value = 0
    dut.key_ready.value = 0
    dut.rst.value = 1
    for _ in range(20):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    for _ in range(6000):              # очистка экрана и первая отрисовка
        await RisingEdge(dut.clk)

    pygame.init()
    window = pygame.display.set_mode((WIDTH * CELL, HEIGHT * CELL + 40))
    pygame.display.set_caption("SNAKE (SoC)")
    font = pygame.font.SysFont(None, 28)

    direction = "d"
    while True:
        start = time.monotonic()
        key = next_key(start + TICK)   # ждём клавишу до конца тика
        if key is None:                # окно закрыто или нажата q
            break
        if key:
            direction = key

        dut.key_code.value = ord(direction)
        dut.key_ready.value = 1
        await RisingEdge(dut.clk)
        await RisingEdge(dut.clk)
        dut.key_ready.value = 0
        for i in range(CYCLES_PER_TICK):
            await RisingEdge(dut.clk)
            if i % 10 == 0 and int(dut.halt_out.value):
                break                   # игра окончена — экран и счёт читаем сразу

        draw(window, font, dut)
        if int(dut.halt_out.value):
            show_game_over(window, font, dut)
            break

    pygame.quit()


@cocotb.test()
async def play_snake(dut):
    await run_game(dut, make_keyboard_input())
