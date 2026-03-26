module pc(input clk, rst, input [31:0] pc_next, output reg [31:0] pc);
    always @(posedge clk) if(rst) pc<=0; else pc<=pc_next;
endmodule

module regfile(input clk, input [4:0] rs1_addr, rs2_addr, rd_addr,
               input [31:0] rd_data, input we,
               output [31:0] rs1_data, rs2_data);
    reg [31:0] regs[31:0];
    integer i;
    initial for(i=0;i<32;i=i+1) regs[i]=0;
    always @(posedge clk) if(we && rd_addr!=0) regs[rd_addr]<=rd_data;
    assign rs1_data=(rs1_addr==0)?0:regs[rs1_addr];
    assign rs2_data=(rs2_addr==0)?0:regs[rs2_addr];
endmodule

module alu(input [31:0] a, b, input [3:0] alu_ctrl,
           output reg [31:0] result, output zero);
    assign zero=(result==0);
    always @(*) case(alu_ctrl)
        4'b0000: result=a+b;
        4'b0001: result=a-b;
        4'b0010: result=a&b;
        4'b0011: result=a|b;
        default: result=0;
    endcase
endmodule

module control(input [6:0] opcode, input [2:0] funct3, input [6:0] funct7,
               output reg [3:0] alu_ctrl,
               output reg reg_write, mem_read, mem_write, branch, alu_src, mem_to_reg);
    always @(*) begin
        alu_ctrl=0; reg_write=0; mem_read=0;
        mem_write=0; branch=0; alu_src=0; mem_to_reg=0;
        case(opcode)
            7'b0110011: begin
                reg_write=1;
                case(funct3)
                    3'b000: alu_ctrl=(funct7==7'b0100000)?4'b0001:4'b0000;
                    3'b110: alu_ctrl=4'b0011;
                    3'b111: alu_ctrl=4'b0010;
                    default: alu_ctrl=4'b0000;
                endcase
            end
            7'b0010011: begin
                reg_write=1; alu_src=1;
                case(funct3)
                    3'b000: alu_ctrl=4'b0000;
                    3'b110: alu_ctrl=4'b0011;
                    3'b111: alu_ctrl=4'b0010;
                    default: alu_ctrl=4'b0000;
                endcase
            end
            7'b0000011: begin reg_write=1; mem_read=1; alu_src=1; mem_to_reg=1; end
            7'b0100011: begin mem_write=1; alu_src=1; end
            7'b1100011: begin branch=1; alu_ctrl=4'b0001; end
        endcase
    end
endmodule

module imm_gen(input [31:0] instr, input [6:0] opcode, output reg [31:0] imm);
    always @(*) case(opcode)
        7'b0010011: imm={{20{instr[31]}},instr[31:20]};
        7'b0000011: imm={{20{instr[31]}},instr[31:20]};
        7'b0100011: imm={{20{instr[31]}},instr[31:25],instr[11:7]};
        7'b1100011: imm={{20{instr[31]}},instr[7],instr[30:25],instr[11:8],1'b0};
        default: imm=32'h0;
    endcase
endmodule

module imem(input [31:0] addr, output [31:0] instr);
    reg [31:0] rom[0:31];
    integer k;
    initial begin
        rom[0]=32'h00500093;
        rom[1]=32'h00300113;
        rom[2]=32'h002081b3;
        rom[3]=32'h40208233;
        rom[4]=32'h0020f2b3;
        rom[5]=32'h0020e333;
        rom[6]=32'h00112023;
        rom[7]=32'h00012383;
        rom[8]=32'h00000000;
        for(k=9;k<32;k=k+1) rom[k]=32'h00000013;
    end
    assign instr=rom[addr[11:2]];
endmodule

module imem_hwtest(input [31:0] addr, output [31:0] instr);
    reg [31:0] rom[0:31];
    integer k;
    initial begin
        for(k=0;k<32;k=k+1) rom[k]=32'h00000013; // all NOP
        // PC=0x00  addi x1, x0, 24   x1=0x18
        rom[0] = 32'h01800093;
        // PC=0x04  addi x3, x0, 1    x3=1
        rom[1] = 32'h00100193;
        // PC=0x08  nop
        rom[2] = 32'h00000013;
        // PC=0x0C  nop
        rom[3] = 32'h00000013;
        // PC=0x10  LPSETUP imm=5, rs1=x1, opcode=0001011
        rom[4] = 32'h0050800B; 
        // PC=0x14  loop_start: addi x3, x3, 3
        rom[5] = 32'h00318193;
        // PC=0x18  loop_end: addi x3, x3, 4
        rom[6] = 32'h00418193;
        // PC=0x1C  nop
        rom[7] = 32'h00000013;
        // PC=0x20  poison: addi x3, x0, 99
        rom[8] = 32'h06300193;
    end
    assign instr=rom[addr[11:2]];
endmodule


module dmem(input clk, input [31:0] addr, input we,
            input [31:0] wdata, output [31:0] rdata);
    reg [31:0] mem[0:1023];
    integer j;
    initial for(j=0;j<1024;j=j+1) mem[j]=0;
    always @(posedge clk) if(we) mem[addr[11:2]]<=wdata;
    assign rdata=mem[addr[11:2]];
endmodule

module rv32i_core(input clk, rst, output [31:0] debug_pc);

    wire [31:0] pc,pc_next,pc_plus4,instr,rs1_data,rs2_data;
    wire [31:0] alu_in2,alu_out,imm,mem_data;
    wire [4:0]  rs1,rs2,rd;
    wire [6:0]  opcode,funct7;
    wire [2:0]  funct3;
    wire        reg_write,mem_read,mem_write,branch,alu_src,mem_to_reg,zero;
    wire [3:0]  alu_ctrl;

    // HW loop registers
    reg  [31:0] lp_count, lp_start, lp_end;
    reg         lp_active;
    wire        is_lpsetup;
    wire [11:0] lp_imm;

    localparam CUSTOM0_OPCODE = 7'b0001011;
    localparam LPSETUP_F3     = 3'b000;

    pc u_pc(.clk(clk),.rst(rst),.pc_next(pc_next),.pc(pc));
    assign pc_plus4=pc+32'd4;
    imem u_imem(.addr(pc),.instr(instr));

    assign rs1=instr[19:15]; assign rs2=instr[24:20]; assign rd=instr[11:7];
    assign opcode=instr[6:0]; assign funct3=instr[14:12]; assign funct7=instr[31:25];

    assign is_lpsetup = (opcode==CUSTOM0_OPCODE) && (funct3==LPSETUP_F3);
    assign lp_imm     = instr[31:20];

    regfile u_rf(.clk(clk),.rs1_addr(rs1),.rs2_addr(rs2),.rd_addr(rd),
                 .rd_data(mem_to_reg?mem_data:alu_out),.we(reg_write),
                 .rs1_data(rs1_data),.rs2_data(rs2_data));
    imm_gen u_imm(.instr(instr),.opcode(opcode),.imm(imm));
    control u_ctrl(.opcode(opcode),.funct3(funct3),.funct7(funct7),
                   .alu_ctrl(alu_ctrl),.reg_write(reg_write),.mem_read(mem_read),
                   .mem_write(mem_write),.branch(branch),.alu_src(alu_src),
                   .mem_to_reg(mem_to_reg));

    assign alu_in2=alu_src?imm:rs2_data;
    alu  u_alu(.a(rs1_data),.b(alu_in2),.alu_ctrl(alu_ctrl),.result(alu_out),.zero(zero));
    dmem u_dmem(.clk(clk),.addr(alu_out),.we(mem_write),
                .wdata(rs2_data),.rdata(mem_data));

    wire hw_loop_jump = lp_active && (pc==lp_end) && (lp_count>32'd1);
    wire hw_loop_exit = lp_active && (pc==lp_end) && (lp_count==32'd1);

    assign pc_next = hw_loop_jump    ? lp_start :
                     (branch & zero) ? (pc+imm)  :
                                        pc_plus4;
    assign debug_pc=pc;

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            lp_active<=1'b0; lp_count<=32'd0;
            lp_start<=32'd0; lp_end<=32'd0;
        end else begin
            if(is_lpsetup && (lp_imm!=12'd0)) begin
                lp_count  <= {20'b0, lp_imm};
                lp_start  <= pc + 32'd4;
                lp_end    <= rs1_data;
                lp_active <= 1'b1;
            end else if(hw_loop_jump) begin
                lp_count  <= lp_count - 32'd1;
            end else if(hw_loop_exit) begin
                lp_active <= 1'b0;
            end
        end
    end
endmodule

`timescale 1ns/1ps
module tb_top;
    reg clk=0, rst=1;
    wire [31:0] pc;
    rv32i_core dut(.clk(clk),.rst(rst),.debug_pc(pc));
    always #5 clk=~clk;

    initial begin
        $dumpfile("rv32i.vcd");
        $dumpvars(0,tb_top);
        $dumpvars(0, dut.u_rf.regs[1]);
        $dumpvars(0, dut.u_rf.regs[2]);
        $dumpvars(0, dut.u_rf.regs[3]);
        $dumpvars(0, dut.u_rf.regs[4]);
        $dumpvars(0, dut.u_rf.regs[5]);
        $dumpvars(0, dut.u_rf.regs[6]);
        $dumpvars(0, dut.u_rf.regs[7]);
        $display("=== RV32I Core Test ===");
        #20 rst=0;
        repeat(30) @(posedge clk);
        #1;
        $display("--- Final Register Values ---");
        $display("x1 (expect  5) = %0d", dut.u_rf.regs[1]);
        $display("x2 (expect  3) = %0d", dut.u_rf.regs[2]);
        $display("x3 (expect  8) = %0d", dut.u_rf.regs[3]);
        $display("x4 (expect  2) = %0d", dut.u_rf.regs[4]);
        $display("x5 (expect  1) = %0d", dut.u_rf.regs[5]);
        $display("x6 (expect  7) = %0d", dut.u_rf.regs[6]);
        $display("x7 (expect  5) = %0d", dut.u_rf.regs[7]);
        $display("Final PC       = 0x%08h", pc);
        $finish;
    end
endmodule

module rv32i_core_hwtest(input clk, rst, output [31:0] debug_pc);
    wire [31:0] pc,pc_next,pc_plus4,instr,rs1_data,rs2_data;
    wire [31:0] alu_in2,alu_out,imm,mem_data;
    wire [4:0]  rs1,rs2,rd;
    wire [6:0]  opcode,funct7;
    wire [2:0]  funct3;
    wire        reg_write,mem_read,mem_write,branch,alu_src,mem_to_reg,zero;
    wire [3:0]  alu_ctrl;

    reg  [31:0] lp_count, lp_start, lp_end;
    reg         lp_active;
    wire        is_lpsetup;
    wire [11:0] lp_imm;

    localparam CUSTOM0_OPCODE = 7'b0001011;
    localparam LPSETUP_F3     = 3'b000;

    pc          u_pc  (.clk(clk),.rst(rst),.pc_next(pc_next),.pc(pc));
    assign      pc_plus4 = pc + 32'd4;
    imem_hwtest u_imem(.addr(pc),.instr(instr));   // ← uses hw test ROM

    assign rs1=instr[19:15]; assign rs2=instr[24:20]; assign rd=instr[11:7];
    assign opcode=instr[6:0]; assign funct3=instr[14:12]; assign funct7=instr[31:25];

    assign is_lpsetup = (opcode==CUSTOM0_OPCODE) && (funct3==LPSETUP_F3);
    assign lp_imm     = instr[31:20];

    regfile u_rf (.clk(clk),.rs1_addr(rs1),.rs2_addr(rs2),.rd_addr(rd),
                  .rd_data(mem_to_reg?mem_data:alu_out),.we(reg_write),
                  .rs1_data(rs1_data),.rs2_data(rs2_data));
    imm_gen u_imm(.instr(instr),.opcode(opcode),.imm(imm));
    control u_ctrl(.opcode(opcode),.funct3(funct3),.funct7(funct7),
                   .alu_ctrl(alu_ctrl),.reg_write(reg_write),.mem_read(mem_read),
                   .mem_write(mem_write),.branch(branch),.alu_src(alu_src),
                   .mem_to_reg(mem_to_reg));

    assign alu_in2=alu_src?imm:rs2_data;
    alu  u_alu(.a(rs1_data),.b(alu_in2),.alu_ctrl(alu_ctrl),.result(alu_out),.zero(zero));
    dmem u_dmem(.clk(clk),.addr(alu_out),.we(mem_write),
                .wdata(rs2_data),.rdata(mem_data));

    wire hw_loop_jump = lp_active && (pc==lp_end) && (lp_count>32'd1);
    wire hw_loop_exit = lp_active && (pc==lp_end) && (lp_count==32'd1);

    assign pc_next = hw_loop_jump    ? lp_start :
                     (branch & zero) ? (pc+imm)  :
                                        pc_plus4;
    assign debug_pc=pc;

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            lp_active<=1'b0; lp_count<=32'd0;
            lp_start<=32'd0; lp_end<=32'd0;
        end else begin
            if(is_lpsetup && (lp_imm!=12'd0)) begin
                lp_count  <= {20'b0, lp_imm};
                lp_start  <= pc + 32'd4;
                lp_end    <= rs1_data;
                lp_active <= 1'b1;
            end else if(hw_loop_jump) begin
                lp_count  <= lp_count - 32'd1;
            end else if(hw_loop_exit) begin
                lp_active <= 1'b0;
            end
        end
    end
endmodule


`timescale 1ns/1ps
module tb_hw_loop;
    reg  clk=0, rst=1;
    wire [31:0] debug_pc;
    integer     cycle_count;

    rv32i_core_hwtest dut(.clk(clk),.rst(rst),.debug_pc(debug_pc));
    always #5 clk=~clk;

    initial cycle_count=0;
    always @(posedge clk) cycle_count=cycle_count+1;

    // ── Dump block – runs at time 0, SEPARATE from reset ──
    initial begin
        $dumpfile("rv32i_hw.vcd");
        $dumpvars(0, tb_hw_loop);
        // Explicitly dump register array elements
        $dumpvars(0, dut.u_rf.regs[0]);
        $dumpvars(0, dut.u_rf.regs[1]);
        $dumpvars(0, dut.u_rf.regs[2]);
        $dumpvars(0, dut.u_rf.regs[3]);
    end

    // ── Debug: print lp_active transitions ──
    always @(dut.lp_active)
        $display(">>> lp_active=%b at PC=%08h cycle=%0d",
                 dut.lp_active, debug_pc, cycle_count);

    // ── Main test ──
    initial begin
        rst=1;
        repeat(4) @(posedge clk);   // hold reset for 4 cycles
        rst=0;

        $display("=== HW Loop Test Started ===");
        $monitor("PC=%08h  lp_active=%b  lp_count=%0d  x3=%0d  cycle=%0d",
                 debug_pc, dut.lp_active, dut.lp_count,
                 dut.u_rf.regs[3], cycle_count);

        wait(dut.u_rf.regs[3]==32'd36);
        #10;
        if(dut.lp_active!==1'b0)
            $display("FAIL: lp_active stuck HIGH");
        else
            $display("PASS: x3=%0d (expected 36), cycles=%0d",
                     dut.u_rf.regs[3], cycle_count);
        $finish;
    end

    initial begin #5000; $display("FAIL: TIMEOUT"); $finish; end
endmodule


