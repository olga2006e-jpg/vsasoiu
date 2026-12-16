`timescale 1ns / 1ps
module pc_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] next_pc,
    output reg  [15:0] pc
);
always @(posedge clk) begin
    if (rst)
        pc <= 16'h0000;
    else
        pc <= next_pc;
end
endmodule