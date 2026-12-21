module regfile (
    input clk,
    input [4:0] rs1_addr, rs2_addr, rd_addr,
    input [31:0] rd_data,
    input we,
    output [31:0] rs1_data, rs2_data
);
    reg [31:0] regs [31:0];  // x0-x31
    
    integer i;
    initial for (i = 0; i < 32; i = i + 1) regs[i] = 0;
    
    always @(posedge clk) begin
        if (we && rd_addr != 0) regs[rd_addr] <= rd_data;
    end
    
    assign rs1_data = (rs1_addr == 0) ? 0 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == 0) ? 0 : regs[rs2_addr];
endmodule
