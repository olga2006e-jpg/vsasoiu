`timescale 1ns / 1ps
// ============================================================
// Register File: 8 x 16-bit, R0 всегда 0
// ============================================================
module reg_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        we,
    input  wire [2:0]  rd_addr,
    input  wire [2:0]  rs1_addr,
    input  wire [2:0]  rs2_addr,
    input  wire [15:0] wdata,
    output wire [15:0] rs1_data,
    output wire [15:0] rs2_data
);

    reg [15:0] regs [0:7];
    integer i;
    initial begin
        for (i = 0; i < 8; i = i + 1) regs[i] = 16'h0000;
    end

    assign rs1_data = (rs1_addr == 3'd0) ? 16'h0000 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == 3'd0) ? 16'h0000 : regs[rs2_addr];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 8; i = i + 1) regs[i] <= 16'h0000;
        end else if (we && rd_addr != 3'd0) begin
            regs[rd_addr] <= wdata;
        end
    end
endmodule