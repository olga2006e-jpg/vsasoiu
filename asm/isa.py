# # ============================================================
# # ISA: определение опкодов и кодирование инструкций
# # Формат R: [15:11] op | [10:8] rd | [7:5] rs | [4:0] rt
# # Формат I: [15:11] op | [10:8] rd | [7:0] imm8
# # ============================================================
# OPCODES = {
#     "NOP":      0x00,
#     "LDI":      0x01,
#     "LOAD":     0x02,
#     "STORE":    0x03,
#     "LOAD_IND": 0x04,
#     "STORE_IND":0x05,
#     "ADD":      0x06,
#     "SUB":      0x07,
#     "AND":      0x08,
#     "OR":       0x09,
#     "XOR":      0x0A,
#     "NOT":      0x0B,
#     "SHL":      0x0C,
#     "SHR":      0x0D,
#     "JMP":      0x0E,
#     "BEQ":      0x0F,
#     "BNE":      0x10,
#     "RAND_GEN": 0x11,
#     "HALT":     0x1F,
# }

# def encode_r(op, rd, rs, rt=0):
#     return ((op & 0x1F) << 11) | ((rd & 7) << 8) | ((rs & 7) << 5) | (rt & 7)

# def encode_i(op, rd, imm8):
#     return ((op & 0x1F) << 11) | ((rd & 7) << 8) | (imm8 & 0xFF)




# ============================================================
# ISA: определение опкодов и кодирование инструкций
# Формат R: [15:11] op | [10:8] rd | [7:5] rs | [4:0] rt
# Формат I: [15:11] op | [10:8] rd | [7:0] imm8
# ============================================================
OPCODES = {
    "NOP":      0x00,
    "LDI":      0x01,
    "LOAD":     0x02,
    "STORE":    0x03,
    "LOAD_IND": 0x04,
    "STORE_IND":0x05,
    "ADD":      0x06,
    "SUB":      0x07,
    "AND":      0x08,
    "OR":       0x09,
    "XOR":      0x0A,
    "NOT":      0x0B,
    "SHL":      0x0C,
    "SHR":      0x0D,
    "JMP":      0x0E,
    "BEQ":      0x0F,
    "BNE":      0x10,
    "RAND_GEN": 0x11,
    "HALT":     0x1F,
}

def encode_r(op, rd, rs, rt=0):
    return ((op & 0x1F) << 11) | ((rd & 7) << 8) | ((rs & 7) << 5) | (rt & 7)

def encode_i(op, rd, imm8):
    return ((op & 0x1F) << 11) | ((rd & 7) << 8) | (imm8 & 0xFF)