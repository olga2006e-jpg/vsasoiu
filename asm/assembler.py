# ============================================================
# Assembler: .asm -> .hex
# ИСПРАВЛЕНО: BEQ/BNE кодируются в I-формате (rs в [10:8],
# imm в [7:0]) и поддерживают ТОЛЬКО сравнение с R0.
# Раньше rs и imm пересекались в битах [7:5].
# ============================================================
import os, re, sys
from isa import OPCODES, encode_r, encode_i

R_OPS   = {"ADD", "SUB", "AND", "OR", "XOR", "NOT", "RAND_GEN"}
I_OPS   = {"LDI", "LOAD", "STORE", "SHL", "SHR"}
J_OPS   = {"JMP"}
B_OPS   = {"BEQ", "BNE"}

def parse_reg(tok):
    m = re.fullmatch(r"[Rr]([0-7])", tok.strip())
    if not m:
        raise ValueError(f"Ожидался регистр, получено: {tok}")
    return int(m.group(1))

# def parse_val(tok, labels):
#     tok = tok.strip()
#     if tok in labels:
#         return labels[tok]
#     return int(tok, 0) & 0xFF


def parse_val(tok, labels):
    tok = tok.strip()
    if tok in labels:
        return labels[tok]
    # Поддержка арифметических выражений: 3*4+1, 0x0F+5, BASE+4 и т.д.
    try:
        # Заменяем ^ на ** для Python (битовый XOR не нужен в константах)
        expr = tok.replace('^', '**')
        # Разрешаем только цифры, операторы, 0x-префикс и пробелы
        if not re.fullmatch(r'[0-9a-fA-FxX+\-*/().\s]+', expr):
            raise ValueError(f"Недопустимые символы в выражении: {tok}")
        val = eval(expr)
        return int(val) & 0xFF
    except Exception as e:
        raise ValueError(f"Не удалось вычислить выражение '{tok}': {e}")

def assemble(src: str):
    # 1. Очистка от комментариев и пустых строк
    clean_lines = []
    for raw in src.splitlines():
        line = raw.split(";", 1)[0].strip()
        if line:
            clean_lines.append(line)

    # 2. Первый проход: сбор меток
    labels = {}
    pc = 0
    for line in clean_lines:
        if line.endswith(":"):
            labels[line[:-1].strip()] = pc
        else:
            pc += 1

    # 3. Второй проход: генерация кода
    out = []
    for line in clean_lines:
        if line.endswith(":"):
            continue

        p = re.split(r"[,\s]+", line)
        mn = p[0].upper()

        try:
            if mn == "NOP":
                out.append(OPCODES["NOP"] << 11)
            elif mn == "HALT":
                out.append(OPCODES["HALT"] << 11)
            elif mn in R_OPS:
                rd = parse_reg(p[1]) if len(p) > 1 else 0
                rs = parse_reg(p[2]) if len(p) > 2 else 0
                rt = parse_reg(p[3]) if len(p) > 3 else 0
                out.append(encode_r(OPCODES[mn], rd, rs, rt))
            elif mn == "LOAD_IND":
                rs = parse_reg(p[1])
                rd = parse_reg(p[2])
                out.append(encode_r(OPCODES[mn], rd, rs, 0))
            elif mn == "STORE_IND":
                rs = parse_reg(p[1])
                rt = parse_reg(p[2])
                out.append(encode_r(OPCODES[mn], 0, rs, rt))
            # elif mn in I_OPS:
            #     rd  = parse_reg(p[1])
            #     imm = parse_val(p[2], labels)
            #     out.append(encode_i(OPCODES[mn], rd, imm))
            elif mn in I_OPS:
                rd  = parse_reg(p[1])
                # Собираем всё после rd как одно выражение (поддержка пробелов в выражениях)
                imm_str = ''.join(p[2:])
                imm = parse_val(imm_str, labels)
                out.append(encode_i(OPCODES[mn], rd, imm))
            elif mn in J_OPS:
                imm = parse_val(p[1], labels)
                out.append(encode_i(OPCODES[mn], 0, imm))
            elif mn in B_OPS:
                # BEQ/BNE: только сравнение с R0!
                rs = parse_reg(p[1])
                rt = parse_reg(p[2])
                if rt != 0:
                    raise ValueError(
                        f"{mn}: поддерживается только сравнение с R0, "
                        f"получено R{rt}. Используй SUB + BEQ с R0."
                    )
                imm = parse_val(p[3], labels)
                out.append(encode_i(OPCODES[mn], rs, imm))
            else:
                raise ValueError(f"Неизвестная команда: {mn}")
        except IndexError:
            raise ValueError(f"В строке '{line}' не хватает аргументов!")

    return out

# def to_hex(words):
#     return "\n".join(f"{w:04x}" for w in words) + "\n"

# if __name__ == "__main__":
#     if len(sys.argv) < 3:
#         print("Usage: python assembler.py <input.asm> <output.hex>")
#         sys.exit(1)
#     with open(sys.argv[1]) as f:
#         words = assemble(f.read())
#     with open(sys.argv[2], "w") as f:
#         f.write(to_hex(words))
#     print(f"OK: {len(words)} слов -> {sys.argv[2]}")


def to_hex(words):
    # Допаковка до 256 слов (0x1F - это HALT, если хотим, чтобы процессор останавливался)
    # Или используем 0x0000 (NOP) — но лучше HALT, чтобы не крутился вхолостую.
    PADDING_OPCODE = 0x1F << 11 # HALT
    padded_words = words + [PADDING_OPCODE] * (256 - len(words))
    if len(padded_words) > 256:
        padded_words = padded_words[:256] # Обрезаем, если программа больше 256 слов
    return "\n".join(f"{w:04x}" for w in padded_words) + "\n"

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python assembler.py <input.asm> <output.hex>")
        sys.exit(1)
    with open(sys.argv[1]) as f:
        words = assemble(f.read())
    out_dir = os.path.dirname(sys.argv[2])
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)   # папка build создаётся сама
    with open(sys.argv[2], "w") as f:
        f.write(to_hex(words))
    print(f"OK: {len(words)} слов (дополнено до 256) -> {sys.argv[2]}")