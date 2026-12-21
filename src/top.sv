module rv32i_core (
    input clk, rst,
    output [31:0] debug_pc
);
    // Wires
    wire [31:0] pc, pc_next, pc_plus4, instr, rs1_data, rs2_data, alu_in2, alu_out, imm, mem_data;
    wire [4:0] rs1, rs2, rd;
    wire [6:0] opcode, funct7;
    wire [2:0] funct3;
    wire reg_write, mem_read, mem_write, branch, alu_src, mem_to_reg, zero;
    wire [3:0] alu_ctrl;
    
    // Instantiate modules
    pc u_pc(.clk(clk), .rst(rst), .pc_next(pc_next), .pc(pc));
    assign pc_plus4 = pc + 4;
    
    imem u_imem(.addr(pc), .instr(instr));  // You'll implement this
    
    assign rs1 = instr[19:15]; rs2 = instr[24:20]; rd = instr[11:7];
    assign opcode = instr[6:0]; funct3 = instr[14:12]; funct7 = instr[31:25];
    
    regfile u_rf(.clk(clk), .rs1_addr(rs1), .rs2_addr(rs2), .rd_addr(rd), 
                 .rd_data(mem_to_reg ? mem_data : alu_out), .we(reg_write));
    
    imm_gen u_imm(.instr(instr), .opcode(opcode), .imm(imm));
    
    control u_ctrl(.opcode(opcode), .funct3(funct3), .funct7(funct7), 
                   .alu_ctrl(alu_ctrl), .reg_write(reg_write), .mem_read(mem_read),
                   .mem_write(mem_write), .branch(branch), .alu_src(alu_src), 
                   .mem_to_reg(mem_to_reg));
    
    assign alu_in2 = alu_src ? imm : rs2_data;
    alu u_alu(.a(rs1_data), .b(alu_in2), .alu_ctrl(alu_ctrl), .result(alu_out), .zero(zero));
    
    dmem u_dmem(.clk(clk), .addr(alu_out), .re(mem_read), .we(mem_write), 
                .wdata(rs2_data), .rdata(mem_data));  // Implement this
    
    // PC next logic
    assign pc_next = (branch & zero) ? pc + imm : pc_plus4;
    
    assign debug_pc = pc;
endmodule
