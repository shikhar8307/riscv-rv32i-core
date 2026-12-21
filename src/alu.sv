module alu (
    input [31:0] a, b,
    input [3:0] alu_ctrl,  // 0000=ADD, 0001=SUB, 0010=AND, etc.
    output reg [31:0] result,
    output zero
);
    assign zero = (result == 0);
    
    always @(*) begin
        case (alu_ctrl)
            4'b0000: result = a + b;    // ADD
            4'b0001: result = a - b;    // SUB
            4'b0010: result = a & b;    // AND
            4'b0011: result = a | b;    // OR
            4'b0100: result = (a < b) ? 1 : 0;  // SLT
            default: result = 0;
        endcase
    end
endmodule
