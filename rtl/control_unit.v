`timescale 1ns / 1ps
module control_unit (
    input  wire [15:0] instr,
    output reg         reg_we,
    output reg         mem_we,
    output reg  [4:0]  alu_op,
    output reg         alu_src_imm,
    output reg         mem_to_reg,
    output reg         is_halt,
    output reg         is_branch,
    output reg         is_jump
);

    wire [4:0] opcode = instr[15:11];

    always @(*) begin
        reg_we      = 0;
        mem_we      = 0;
        alu_op      = 0;
        alu_src_imm = 0;
        mem_to_reg  = 0;
        is_halt     = 0;
        is_branch   = 0;
        is_jump     = 0;

        case (opcode)
            5'h01: begin reg_we = 1; alu_op = opcode; alu_src_imm = 1; end // LDI
            5'h02: begin reg_we = 1; mem_to_reg = 1; alu_src_imm = 1; end // LOAD
            5'h03: begin mem_we = 1; alu_src_imm = 1; end                  // STORE
            5'h04: begin reg_we = 1; mem_to_reg = 1; end                   // LOAD_IND
            5'h05: begin mem_we = 1; end                                   // STORE_IND
            5'h06, 5'h07, 5'h08, 5'h09, 5'h0A, 5'h0B, 5'h11:
                   begin reg_we = 1; alu_op = opcode; end                  // ALU + RAND
            5'h0C, 5'h0D:
                   begin reg_we = 1; alu_op = opcode; alu_src_imm = 1; end // SHL, SHR
            5'h0E: begin is_jump = 1; alu_src_imm = 1; end                 // JMP
            
            // ИСПРАВЛЕНО: BEQ/BNE используют SUB для сравнения
            5'h0F, 5'h10:
                   begin is_branch = 1; alu_op = 5'h07; alu_src_imm = 0; end 
                   
            5'h1F: is_halt = 1;                                            // HALT
        endcase
    end
endmodule