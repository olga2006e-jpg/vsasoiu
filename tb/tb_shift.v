`timescale 1ns / 1ps
module tb_shift;
    reg clk, rst;
    wire [7:0] vid_addr, vid_data;
    wire vid_we;

    soc_top #(
        .ROM_FILE("build/shift.hex"),
        .MMIO_ENABLE(0)           // <-- Отключаем видеопамять для теста
    ) u_soc (
        .clk(clk), .rst(rst),
        .key_code(8'h00), .key_ready(1'b0),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we),
        .halt_out()
    );

    initial begin clk = 0; forever #5 clk = ~clk; end

    initial begin
        rst = 1; #50; rst = 0;
        #5000;   // даём процессору время выполнить программу
        $display("\n--- RESULT OF A CYCLIC SHIFT ---");
        $display("Original array: 1 2 3 4 5, shift by K=2 to the right");
        $display("RAM[0..4] = %0d %0d %0d %0d %0d",
            u_soc.u_mem.ram[0], u_soc.u_mem.ram[1], u_soc.u_mem.ram[2],
            u_soc.u_mem.ram[3], u_soc.u_mem.ram[4]);
        if (u_soc.u_mem.ram[0] == 4 && u_soc.u_mem.ram[1] == 5 &&
            u_soc.u_mem.ram[2] == 1 && u_soc.u_mem.ram[3] == 2 &&
            u_soc.u_mem.ram[4] == 3)
            $display("PASS (waited 4 5 1 2 3)");
        else
            $display("FAIL (waited 4 5 1 2 3)");
        $finish;
    end
endmodule