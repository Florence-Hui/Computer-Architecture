module alu (
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  logic [3:0]  op,
    output logic [31:0] y
);

    always_comb begin
        case (op)
            rv32i_pkg::ALU_ADD:     y = a + b;
            rv32i_pkg::ALU_SUB:     y = a - b;
            rv32i_pkg::ALU_SLL:     y = a << b[4:0];
            rv32i_pkg::ALU_SLT:     y = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            rv32i_pkg::ALU_SLTU:    y = (a < b) ? 32'd1 : 32'd0;
            rv32i_pkg::ALU_XOR:     y = a ^ b;
            rv32i_pkg::ALU_SRL:     y = a >> b[4:0];
            rv32i_pkg::ALU_SRA:     y = $signed(a) >>> b[4:0];
            rv32i_pkg::ALU_OR:      y = a | b;
            rv32i_pkg::ALU_AND:     y = a & b;
            default:            y = 32'd0;
        endcase
    end

endmodule
