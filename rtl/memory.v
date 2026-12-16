`timescale 1ns / 1ps
// ============================================================
// Memory: Instruction ROM + Data RAM
// ROM_FILE задаётся при компиляции через -Pmemory.ROM_FILE
// или меняется вручную перед сборкой.
// ============================================================
module memory #(
    parameter ROM_FILE = "build/snake.hex"
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [7:0]  rom_addr,
    output wire [15:0] rom_data,
    input  wire [7:0]  ram_addr,
    input  wire [15:0] ram_wdata,
    input  wire        ram_we,
    output wire [15:0] ram_rdata
);

    // Instruction ROM: 256 x 16 bit
    reg [15:0] rom [0:255];
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1) rom[i] = 16'h0000;
        $readmemh(ROM_FILE, rom);
    end
    assign rom_data = rom[rom_addr];

    // Data RAM: 256 x 16 bit
    reg [15:0] ram [0:255];
    initial begin
        for (i = 0; i < 256; i = i + 1) ram[i] = 16'h0000;
    end
    always @(posedge clk) begin
        if (ram_we) ram[ram_addr] <= ram_wdata;
    end
    assign ram_rdata = ram[ram_addr];
endmodule