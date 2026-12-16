`timescale 1ns / 1ps
module soc_top #(
    parameter ROM_FILE = "build/snake.hex",
    parameter MMIO_ENABLE = 1
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [7:0]  key_code,
    input  wire        key_ready,
    output wire [7:0]  vid_addr,
    output wire [7:0]  vid_data,
    output wire        vid_we,
    output wire        halt_out
);

    wire [15:0] pc, next_pc, instr;
    wire [15:0] rs1_data, rs2_data, alu_out, wdata, ram_rdata, mmio_rdata;
    wire [4:0]  alu_op;
    wire reg_we, mem_we, alu_src_imm, mem_to_reg, is_halt, is_branch, is_jump;

    wire [15:0] imm_ext = {8'h00, instr[7:0]};
    wire [15:0] alu_b   = alu_src_imm ? imm_ext : rs2_data;
    wire        zero    = (alu_out == 16'h0000);

    wire is_beq = (instr[15:11] == 5'h0F) &&  zero;
    wire is_bne = (instr[15:11] == 5'h10) && !zero;
    wire branch_taken = is_beq || is_bne;

    assign next_pc = (branch_taken || is_jump) ? {8'h00, instr[7:0]} : (pc + 16'd1);

    wire [15:0] mem_addr = ((instr[15:11] == 5'h04) || (instr[15:11] == 5'h05))
        ? rs1_data
        : ((instr[15:11] == 5'h03) || (instr[15:11] == 5'h02))
        ? {8'h00, instr[7:0]}
        : alu_out;

    wire is_mmio;
    generate
        if (MMIO_ENABLE) begin
            // Режим для Игры: Видеопамять (банк 0x0100..0x01FF, поле 16x16) + Кнопки (0x00F0..0x00FF)
            assign is_mmio = (mem_addr[15:8] == 8'h01) ||
                             ((mem_addr[15:8] == 8'h00) && (mem_addr[7:0] >= 8'hF0));
        end else begin
            // Режим для Тестов: Только Кнопки (0x00F0..0x00FF), всё остальное - RAM
            assign is_mmio = (mem_addr[15:8] == 8'h00) && (mem_addr[7:0] >= 8'hF0);
        end
    endgenerate


    wire [2:0] rs1_addr_sel = ((instr[15:11] == 5'h0C) || (instr[15:11] == 5'h0D) ||
                               (instr[15:11] == 5'h0F) || (instr[15:11] == 5'h10) ||
                               (instr[15:11] == 5'h03))
        ? instr[10:8]
        : instr[7:5];

    wire [2:0] rs2_addr_sel = ((instr[15:11] == 5'h0F) || (instr[15:11] == 5'h10))
        ? 3'd0
        : instr[4:0];

    wire [15:0] data_to_write = (instr[15:11] == 5'h03) ? rs1_data : rs2_data;

    pc_reg u_pc (.clk(clk), .rst(rst), .next_pc(next_pc), .pc(pc));

    memory #(.ROM_FILE(ROM_FILE)) u_mem (
        .clk(clk), .rst(rst),
        .rom_addr(pc[7:0]), .rom_data(instr),
        .ram_addr(mem_addr[7:0]), .ram_wdata(data_to_write),
        .ram_we(mem_we && !is_mmio), .ram_rdata(ram_rdata)
    );

    control_unit u_cu (
        .instr(instr),
        .reg_we(reg_we), .mem_we(mem_we), .alu_op(alu_op),
        .alu_src_imm(alu_src_imm), .mem_to_reg(mem_to_reg),
        .is_halt(is_halt), .is_branch(is_branch), .is_jump(is_jump)
    );

    reg_file u_regs (
        .clk(clk), .rst(rst), .we(reg_we),
        .rd_addr(instr[10:8]), .rs1_addr(rs1_addr_sel), .rs2_addr(rs2_addr_sel),
        .wdata(wdata), .rs1_data(rs1_data), .rs2_data(rs2_data)
    );

    alu u_alu (
        .clk(clk), .rst(rst),
        .a(rs1_data), .b(alu_b), .op(alu_op),
        .out(alu_out), .zero()
    );

    mmio u_mmio (
        .clk(clk), .rst(rst), .addr(mem_addr), .we(mem_we && is_mmio),
        .wdata(data_to_write), .rdata(mmio_rdata),
        .key_code(key_code), .key_ready(key_ready),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we),
        .halt_out(halt_out)
    );

    assign wdata = mem_to_reg ? (is_mmio ? mmio_rdata : ram_rdata) : alu_out;

endmodule