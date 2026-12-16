`timescale 1ns / 1ps
// ============================================================
// ALU: арифметико-логическое устройство + LFSR для RAND_GEN
// ============================================================
module alu (
    input  wire [15:0] a,
    input  wire [15:0] b,
    input  wire [4:0]  op,
    input  wire        clk,
    input  wire        rst,
    output reg  [15:0] out,
    output wire        zero
);

    localparam OP_LDI  = 5'h01;
    localparam OP_ADD  = 5'h06;
    localparam OP_SUB  = 5'h07;
    localparam OP_AND  = 5'h08;
    localparam OP_OR   = 5'h09;
    localparam OP_XOR  = 5'h0A;
    localparam OP_NOT  = 5'h0B;
    localparam OP_SHL  = 5'h0C;
    localparam OP_SHR  = 5'h0D;
    localparam OP_RAND = 5'h11;

    // LFSR (hardware acceleration для RAND_GEN)
    reg [15:0] lfsr;
    initial lfsr = 16'hACE1;
    always @(posedge clk) begin
        if (rst) lfsr <= 16'hACE1;
        else     lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};
    end

    always @(*) begin
        case (op)
            OP_LDI:  out = b;
            OP_ADD:  out = a + b;
            OP_SUB:  out = a - b;
            OP_AND:  out = a & b;
            OP_OR:   out = a | b;
            OP_XOR:  out = a ^ b;
            OP_NOT:  out = ~a;
            OP_SHL:  out = a << b[3:0];   // ИСПРАВЛЕНО
            OP_SHR:  out = a >> b[3:0];   // ИСПРАВЛЕНО
            OP_RAND: out = lfsr;
            default: out = 16'h0000;
        endcase
    end

    assign zero = (out == 16'h0000);
endmodule