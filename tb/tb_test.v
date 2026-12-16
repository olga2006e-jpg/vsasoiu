`timescale 1ns / 1ps
// ============================================================
// Testbench для оценки 3: проверка LDI + SHL
// Программа: R1 = 3; R1 = R1 << 3; HALT  -> R1 = 0x18
// ============================================================
module tb_test;
    reg clk, rst;
    wire [7:0] vid_addr, vid_data;
    wire vid_we;

    soc_top #(
        .ROM_FILE("build/test.hex"),
        .MMIO_ENABLE(0)           // <-- Отключаем видеопамять для теста
    ) u_soc (
        .clk(clk), .rst(rst),
        .key_code(8'h00), .key_ready(1'b0),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we)
    );

    initial begin clk = 0; forever #5 clk = ~clk; end

    always @(posedge clk) begin
        if (!rst) begin
            $display("PC=%h | Instr=%h | Opcode=%h | ALU_op=%h | Reg_WE=%b | ALU_out=%h",
                u_soc.pc, u_soc.instr, u_soc.instr[15:11],
                u_soc.alu_op, u_soc.reg_we, u_soc.alu_out);
        end
    end

    initial begin
        rst = 1; #50; rst = 0;
        #200;
        $display("\n--- Result ---");
        $display("R1 = 0x%h (waited 0x0018)", u_soc.u_regs.regs[1]);
        if (u_soc.u_regs.regs[1] == 16'h0018) $display("PASS");
        else                                    $display("FAIL");
        $finish;
    end
endmodule