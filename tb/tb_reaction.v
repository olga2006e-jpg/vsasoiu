`timescale 1ns / 1ps
module tb_reaction;
    reg clk, rst;
    reg [7:0] key_code  = 8'h00;
    reg key_ready = 1'b0;
    wire [7:0] vid_addr, vid_data;
    wire vid_we;

    soc_top #(
        .ROM_FILE("build/reaction.hex"),
        .MMIO_ENABLE(0)           // <-- Отключаем видеопамять для теста
    ) u_soc (
        .clk(clk), .rst(rst),
        .key_code(key_code), .key_ready(key_ready),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we),
        .halt_out()
    );

    initial begin clk = 0; forever #5 clk = ~clk; end

    // Через 500 нс после старта имитируем нажатие 'w'
    initial begin
        $dumpfile("build/reaction.vcd");   // ← ДОБАВИТЬ
        $dumpvars(0, tb_reaction);         // ← ДОБАВИТЬ
        rst = 1; #50; rst = 0;
        #500;
        key_code  = 8'h77;
        key_ready = 1;
        #10;
        key_ready = 0;
        #100000;
        $display("\n--- RESULT REACTION TIMER ---");
        $display("LED (RAM[0x00]) = 0x%02h (must be 0x20 - off)", u_soc.u_mem.ram[0]);
        $display("Reaction time: RAM[0x01] = %0d, RAM[0x02] = %0d",
                 u_soc.u_mem.ram[1], u_soc.u_mem.ram[2]);
        if (u_soc.u_mem.ram[1] != 0 || u_soc.u_mem.ram[2] != 0)
            $display("PASS (the reaction time counter was triggered)");
        else
            $display("FAIL (the counter did not increase)");
                // --- пост-проверка LED: ещё тактов + повторное чтение ---
        repeat (20) @(posedge clk);
        $display("--- POST-PASS LED RECHECK ---");
        $display("RAM[0x00] = 0x%02h  (0x20=off, 0x21=on)", u_soc.u_mem.ram[0]);
        $display("RAM[0x01] = 0x%02h (hex!) = %0d (dec)",
                 u_soc.u_mem.ram[1], u_soc.u_mem.ram[1]);
        if (u_soc.u_mem.ram[0] === 16'h0020)
            $display("LED OFF CONFIRMED");
        else
            $display("LED STILL ON");

        $finish;    
    end
endmodule