module control (
    input [6:0] opcode,
    input [2:0] funct3,
    input [6:0] funct7,
    output reg [3:0] alu_ctrl,
    output reg reg_write, mem_read, mem_write, branch, alu_src, mem_to_reg
);
    always @(*) begin
        // Defaults
        reg_write = 0; mem_read = 0; mem_write = 0; branch = 0; 
        alu_src = 0; mem_to_reg = 0; alu_ctrl = 0;
        
        case (opcode)
            7'b0110011: begin  // R-type (add/sub/and/or)
                reg_write = 1;
                case (funct3)
                    3'b000: alu_ctrl = funct7[5] ? 4'b0001 : 4'b0000;  // SUB vs ADD
                    3'b001: alu_ctrl = 4'b0100;  // SLT
                    3'b110: alu_ctrl = 4'b0010;  // OR
                    3'b111: alu_ctrl = 4'b0011;  // AND
                endcase
            end
            7'b0000011: begin  // Load (lw)
                reg_write = 1; mem_read = 1; alu_src = 1; mem_to_reg = 1; alu_ctrl = 4'b0000;
            end
            7'b0100011: begin  // Store (sw)
                mem_write = 1; alu_src = 1; alu_ctrl = 4'b0000;
            end
            7'b1100011: begin  // Branch (beq)
                branch = 1; alu_ctrl = 4'b0001;  // SUB for zero check
            end
        endcase
    end
endmodule
