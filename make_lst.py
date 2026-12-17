# make_lst.py — генерация листинга для Приложений отчёта
import re

def generate_listing(asm_path, hex_path, lst_path):
    with open(asm_path, 'r', encoding='utf-8') as f:
        asm_lines = f.readlines()
    with open(hex_path, 'r', encoding='utf-8') as f:
        hex_words = [line.strip() for line in f if line.strip()]

    pc = 0
    out = ["Адрес | Маш. код | Исходный код на ассемблере", "-" * 55]

    for raw in asm_lines:
        # Убираем комментарий для проверки, генерирует ли строка инструкцию
        code_part = raw.split(';')[0].strip()
        clean_raw = raw.rstrip('\n')

        if not code_part:
            # Пустая строка или только комментарий
            out.append(f"      |          | {clean_raw}")
        elif code_part.endswith(':'):
            # Метка (не занимает отдельного слова в ROM)
            out.append(f"{pc:04X}  |          | {clean_raw}")
        else:
            # Реальная инструкция
            word = hex_words[pc] if pc < len(hex_words) else "F800"
            out.append(f"{pc:04X}  |   {word}   | {clean_raw}")
            pc += 1

    with open(lst_path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))
    print(f"Готово: {lst_path} (инструкций: {pc})")

# Генерация листингов для всех трёх заданий
generate_listing("asm/shift.asm", "build/shift.hex", "build/shift.lst")
generate_listing("asm/reaction.asm", "build/reaction.hex", "build/reaction.lst")
generate_listing("asm/snake.asm", "build/snake.hex", "build/snake.lst")
generate_listing("asm/expressions_demo.asm", "build/expressions_demo.hex", "build/expressions_demo.lst")
