`timescale 1ns / 1ps
module tb_reaction;
    reg clk, rst;
    reg [7:0] key_code  = 8'h00;
    reg key_ready = 1'b0;
    wire [7:0] vid_addr, vid_data;
    wire vid_we;

    integer reaction_lo, reaction_hi, reaction;

    soc_top #(
        .ROM_FILE("build/reaction.hex"),
        .MMIO_ENABLE(0)
    ) u_soc (
        .clk(clk), .rst(rst),
        .key_code(key_code), .key_ready(key_ready),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we),
        .halt_out()
    );

    initial begin clk = 0; forever #5 clk = ~clk; end

    initial begin
        $dumpfile("build/reaction.vcd");
        $dumpvars(0, tb_reaction);

        rst = 1; #50; rst = 0;

        // Ждём, пока программа отсчитает случайную задержку и зажжёт LED.
        wait (u_soc.u_mem.ram[0] === 16'h0021);
        $display("LED ON at %0t", $time);

        // Пользователь реагирует через 20 тактов после зажигания LED.
        repeat (20) @(posedge clk);
        @(negedge clk);
        key_code  = 8'h77;   // 'w'
        key_ready = 1'b1;
        @(negedge clk);
        key_ready = 1'b0;
        key_code  = 8'h00;

        // Ждём завершения: LED гаснет после записи результата (или таймаута).
        wait (u_soc.u_mem.ram[0] === 16'h0020);
        repeat (20) @(posedge clk);

        reaction_lo = u_soc.u_mem.ram[1];
        reaction_hi = u_soc.u_mem.ram[2];
        reaction    = (reaction_hi << 8) | reaction_lo;

        $display("\n--- RESULT REACTION TIMER ---");
        $display("LED (RAM[0x00]) = 0x%02h (must be 0x20 - off)",
                 u_soc.u_mem.ram[0]);
        $display("Reaction time: RAM[0x01] = %0d, RAM[0x02] = %0d (total = %0d)",
                 reaction_lo, reaction_hi, reaction);

        if (u_soc.u_mem.ram[0] === 16'h0020 &&
            reaction_lo !== 0 && reaction_lo !== 8'hFF)
            $display("PASS (the reaction time counter was triggered)");
        else
            $display("FAIL (timeout or counter did not increase)");

        $finish;
    end
endmodule
