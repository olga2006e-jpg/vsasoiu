`timescale 1ns / 1ps
// ============================================================
// Тестбенч змейки. Ввод идёт через stdin, одна строка = один тик:
//   "w\n", "a\n", "s\n", "d\n" — сменить направление и шагнуть
//   "\n"                        — шагнуть в текущем направлении
//   "q\n"                       — выход
// Клавиши без Enter и движение по таймеру даёт play.py:
//   python play.py
// Вручную (клавиша + Enter):
//   vvp build/sim_game.vvp
// ============================================================
module tb_game;

reg clk, rst;
reg [7:0] key_code  = 8'h00;
reg key_ready = 1'b0;

wire [7:0] vid_addr, vid_data;
wire vid_we;
wire halt_out;

soc_top #(
    .ROM_FILE("build/snake.hex"),
    .MMIO_ENABLE(1)               // <-- Включаем видеопамять для игры
) u_soc (
    .clk(clk), .rst(rst),
    .key_code(key_code), .key_ready(key_ready),
    .vid_addr(vid_addr), .vid_data(vid_data), .vid_we(vid_we),
    .halt_out(halt_out)
);

initial begin clk = 0; forever #5 clk = ~clk; end

reg [7:0] screen [0:255];
integer k;
initial for (k = 0; k < 256; k = k + 1) screen[k] = 8'h20;

always @(posedge clk) begin
    if (vid_we) screen[vid_addr] <= vid_data;
end

// Очистка экрана ESC-последовательностью включается ключом +ansi (его даёт play.py).
// Без ключа кадры просто печатаются друг под другом — так работает любая консоль.
reg use_ansi;
initial use_ansi = $test$plusargs("ansi");

task automatic clear_screen;
    begin
        if (use_ansi) $write("\033[2J\033[H");
        else          $write("\n");
    end
endtask

task automatic render_screen;
    integer j;
    begin
        clear_screen();
        $write("=== SNAKE ===   w/a/s/d - ход, q - выход\n");
        for (j = 0; j < 256; j = j + 1) begin
            $write("%c", screen[j]);
            if (j % 16 == 15) $write("\n");
        end
        $write("Score: %0d\n", u_soc.u_mem.ram[226]);
        $fflush();
    end
endtask

// Конец игры: процессор записал 1 в 0x00F2
initial begin
    wait (halt_out === 1'b1);
    #50;
    clear_screen();
    $write("=================================\n");
    $write("          GAME OVER!\n");
    $write("=================================\n");
    for (k = 0; k < 256; k = k + 1) begin
        $write("%c", screen[k]);
        if (k % 16 == 15) $write("\n");
    end
    $display("Final Score: %0d", u_soc.u_mem.ram[226]);
    $write("=================================\n");
    $fflush();
    #100;
    $finish;
end

// Один тик: отдаём процессору клавишу и ждём, пока он сделает ход
task automatic send_key(input [7:0] code);
    begin
        key_code  = code;
        key_ready = 1'b1;
        #20;
        key_ready = 1'b0;
        #20000;              // 2000 тактов на ход и отрисовку
    end
endtask

integer fd;
integer c, first;
reg [7:0] cur_key;

initial begin
    $dumpfile("build/game.vcd");     // ← ВСТАВИТЬ
    $dumpvars(0, tb_game);           // ← ВСТАВИТЬ
    fd = 32'h8000_0000;      // stdin
    cur_key = 8'h64;         // 'd' — начальное направление (вправо)
    rst = 1; #200; rst = 0;
    #60000;                  // очистка экрана (256 клеток) и первая отрисовка
    render_screen();

    forever begin
        // читаем строку; клавиша — первый символ, остальное до конца строки игнорируем
        first = -1;
        c = $fgetc(fd);
        while (c >= 0 && c != 10 && c != 13) begin
            if (first < 0) first = c;
            c = $fgetc(fd);
        end
        if (c < 0 && first < 0) begin
            $display("\nInput ended (EOF) — exit");
            $finish;
        end

        if (first == "q" || first == "Q") begin
            $display("\nExit by pressing 'q'");
            $finish;
        end
        if (first == "w" || first == "a" || first == "s" || first == "d")
            cur_key = first[7:0];

        send_key(cur_key);
        render_screen();
    end
end

endmodule
