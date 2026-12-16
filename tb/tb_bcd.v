`timescale 1ns / 1ps
module tb_bcd;
    reg clk, rst;
    reg [7:0] key_code  = 8'h00;
    reg key_ready = 1'b0;
    wire [7:0] vid_addr, vid_data;
    wire vid_we;

    soc_top #(
        .ROM_FILE("build/bcd.hex"),
        .MMIO_ENABLE(0)           // <-- Отключаем видеопамять для теста
    ) u_soc (
        .clk(clk), .rst(rst),
        .key_code(key_code), .key_ready(key_ready),
        .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we)
    );

    initial begin clk = 0; forever #5 clk = ~clk; end

    reg [7:0] screen [0:63];
    integer k;
    initial for (k = 0; k < 64; k = k + 1) screen[k] = 8'h20;

    always @(posedge clk) begin
        if (vid_we) screen[vid_addr[5:0]] <= vid_data;
    end

    task automatic render_screen;
        integer j;
        begin
            $write("\n=== SCREEN ===\n");
            for (j = 0; j < 16; j = j + 1) begin
                $write("%c", screen[j]);
                if (j % 8 == 7) $write("\n");
            end
            $fflush();
        end
    endtask

    task automatic press_key(input [7:0] code);
        begin
            key_code = code; 
            key_ready = 1; 
            #10; 
            key_ready = 0; 
            #2000; 
        end
    endtask

    initial begin
        $display("--- BCD COUNTER TEST ---");
        rst = 1; #100; rst = 0; #1000; 
        render_screen();
        
        $display("\n---> Press 'w' (plus) 3 times");
        press_key(8'h77); render_screen();
        press_key(8'h77); render_screen();
        press_key(8'h77); render_screen();
        
        $display("\n---> Press 's' (minus) once");
        press_key(8'h73); render_screen();
        
        $display("\n--- END OF TEST ---");
        $finish;
    end
endmodule