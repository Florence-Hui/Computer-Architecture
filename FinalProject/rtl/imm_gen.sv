module imm_gen (
    input  logic [31:0] inst,
    input  logic [2:0]  imm_src,
    output logic [31:0] imm_ext
);

    always_comb begin
        case (imm_src)
            // I-Type: Loads, jalr, and I-type ALU
            3'b000: imm_ext = { {20{inst[31]}}, inst[31:20] };

            // S-Type: Stores (sb, sh, sw)
            3'b001: imm_ext = { {20{inst[31]}}, inst[31:25], inst[11:7] };

            // B-Type: Branches (beq, bne, blt, etc.)
            3'b010: imm_ext = { {20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0 };

            // U-Type: lui, auipc
            3'b011: imm_ext = { inst[31:12], 12'b0 };

            // J-Type: jal
            3'b100: imm_ext = { {12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0 };

            default: imm_ext = 32'b0;
        endcase
    end

endmodule
