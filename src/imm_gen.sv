module imm_gen (
    input [31:0] instr,
    input [6:0] opcode,
    output reg [31:0] imm
);
    always @(*) begin
        case (opcode[6:2])
            5'b00000: imm = {{20{instr[31]}}, instr[31:20]};  // I-type
            5'b01000: imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};  // S-type
            5'b11000: imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};  // B-type
            default: imm = 0;
        endcase
    end
endmodule
