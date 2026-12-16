`timescale 1ns / 1ps
// ============================================================
// Testbench for assembler expression support demo
// Verifies that arithmetic expressions are evaluated correctly
// ============================================================
module tb_expressions;
    reg clk, rst;
    wire [7:0] vid_addr, vid_data;
    wire vid_we;

    soc_top #(
        .ROM_FILE("build/expressions_demo.hex"),
        .MMIO_ENABLE(0)
    ) u_soc (
        .clk(clk), .rst(rst),
        .key_code(8'h00), .key_ready(1'b0),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we),
        .halt_out()
    );

    initial begin clk = 0; forever #5 clk = ~clk; end

    initial begin
        $dumpfile("build/expressions_demo.vcd");
        $dumpvars(0, tb_expressions);

        rst = 1;
        #50;
        rst = 0;
        #1000;

        $display("\n--- EXPRESSIONS DEMO ---");
        $display("Checking arithmetic expression evaluation by the assembler:");
        $display("RAM[0] = %0d (expected 15, expression: 3*4+3)",      u_soc.u_mem.ram[0]);
        $display("RAM[1] = %0d (expected 15, expression: 8+7)",        u_soc.u_mem.ram[1]);
        $display("RAM[2] = %0d (expected 15, expression: 0x10-1)",     u_soc.u_mem.ram[2]);
        $display("RAM[3] = %0d (expected 15, expression: (2+3)*3)",    u_soc.u_mem.ram[3]);
        $display("RAM[4] = %0d (expected 15, direct value 0x0F)",      u_soc.u_mem.ram[4]);
        $display("RAM[5] = %0d (expected 17, expression: 100/6+1)",    u_soc.u_mem.ram[5]);
        $display("RAM[6] = %0d (expected 15, expression: 0x0A+0x05)",  u_soc.u_mem.ram[6]);

        if (u_soc.u_mem.ram[0] == 15 &&
            u_soc.u_mem.ram[1] == 15 &&
            u_soc.u_mem.ram[2] == 15 &&
            u_soc.u_mem.ram[3] == 15 &&
            u_soc.u_mem.ram[4] == 15 &&
            u_soc.u_mem.ram[5] == 17 &&
            u_soc.u_mem.ram[6] == 15)
            $display("\nPASS: all expressions evaluated correctly!");
        else
            $display("\nFAIL: expression evaluation error");

        $finish;
    end
endmodule