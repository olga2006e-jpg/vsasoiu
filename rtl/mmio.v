`timescale 1ns / 1ps
// ============================================================
// MMIO: клавиши (0x00F0..0x00F2) и видеопамять.
// Видеопамять — банк 0x0100..0x01FF (256 клеток, поле 16x16):
// процессор может и писать, и читать клетку.
// ============================================================
module mmio (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] addr,
    input  wire        we,
    input  wire [15:0] wdata,
    output reg  [15:0] rdata,
    input  wire [7:0]  key_code,
    input  wire        key_ready,
    output reg  [7:0]  vid_addr,
    output reg  [7:0]  vid_data,
    output reg         vid_we,
    output reg         halt_out
);

    reg [7:0] latched_key_code;
    reg       latched_key_ready;
    reg       halt_flag;

    reg [7:0] vram [0:255];
    integer i;
    initial for (i = 0; i < 256; i = i + 1) vram[i] = 8'h20;

    wire is_video = (addr[15:8] == 8'h01);

    always @(posedge clk) begin
        if (rst) begin
            latched_key_code  <= 8'h00;
            latched_key_ready <= 1'b0;
            halt_flag         <= 1'b0;
            halt_out          <= 1'b0;
            vid_we            <= 1'b0;
        end else begin
            if (key_ready) begin
                latched_key_code  <= key_code;
                latched_key_ready <= 1'b1;
            end
            if (!we && (addr == 16'h00F0)) begin
                latched_key_ready <= 1'b0;
            end
            
            vid_we <= 1'b0;
            if (we && is_video) begin
                vram[addr[7:0]] <= wdata[7:0];
                vid_addr <= addr[7:0];
                vid_data <= wdata[7:0];
                vid_we   <= 1'b1;
            end
            if (we && (addr == 16'h00F2)) begin
                halt_flag <= wdata[0];
                halt_out  <= wdata[0];
            end
        end
    end

    always @(*) begin
        if (is_video)
            rdata = {8'h00, vram[addr[7:0]]};
        else case (addr)
            16'h00F0: rdata = {8'h00, latched_key_code};
            16'h00F1: rdata = {15'h0000, latched_key_ready};
            16'h00F2: rdata = {15'h0000, halt_flag};
            default:  rdata = 16'h0000;
        endcase
    end
endmodule
