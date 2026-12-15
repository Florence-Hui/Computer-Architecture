module branch_cmp (
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  logic [2:0]  br_type,
    output logic        br_taken
);

    always_comb begin
        case (br_type)
            // beq (Branch Equal)
            3'b000: br_taken = (a == b);

            // bne (Branch Not Equal)
            3'b001: br_taken = (a != b);

            // blt (Branch Less Than - Signed)
            3'b100: br_taken = ($signed(a) < $signed(b));

            // bge (Branch Greater Than or Equal - Signed)
            3'b101: br_taken = ($signed(a) >= $signed(b));

            // bltu (Branch Less Than - Unsigned)
            3'b110: br_taken = (a < b);

            // bgeu (Branch Greater Than or Equal - Unsigned)
            3'b111: br_taken = (a >= b);

            default: br_taken = 1'b0;
        endcase
    end

endmodule
