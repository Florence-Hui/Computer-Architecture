module mdu (
    input  logic        clk,
    input  logic        start,
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  logic [2:0]  op,
    output logic [31:0] y,
    output logic        done
);

    localparam [1:0] S_IDLE = 2'd0,
                     S_CALC = 2'd1,
                     S_DONE = 2'd2;

    logic [1:0]  state = S_IDLE;
    logic [5:0]  count = 6'd0;

    // Latched operation metadata
    logic [2:0]  op_reg;
    logic        is_div_reg;
    logic        a_neg_reg;
    logic        b_neg_reg;
    logic [31:0] op_a;
    logic [31:0] op_b;

    // 64-bit working register (shared by multiplier and divider)
    logic [63:0] acc;

    // Sign/magnitude extraction on start
    logic is_div, a_signed, b_signed, a_neg, b_neg;
    logic [31:0] a_abs, b_abs;

    assign is_div   = op[2];
    assign a_signed = (op == 3'b001) || (op == 3'b010) || (op == 3'b100) || (op == 3'b110);
    assign b_signed = (op == 3'b001) || (op == 3'b100) || (op == 3'b110);
    assign a_neg    = a_signed && a[31];
    assign b_neg    = b_signed && b[31];
    assign a_abs    = a_neg ? (~a + 32'd1) : a;
    assign b_abs    = b_neg ? (~b + 32'd1) : b;

    // Combinational next-step arithmetic
    logic [32:0] mul_sum;
    logic [63:0] mul_next;
    logic [32:0] div_rem_shifted;
    logic [63:0] div_next;
    logic [63:0] prod_signed;
    logic [31:0] quot_signed;
    logic [31:0] rem_signed;

    always_comb begin
        // Multiplier step: shift-and-add
        mul_sum  = acc[0] ? ({1'b0, acc[63:32]} + {1'b0, op_a}) : {1'b0, acc[63:32]};
        mul_next = {mul_sum, acc[31:1]};

        // Divider step: 33-bit shifted remainder prevents overflow when op_b >= 2^31
        div_rem_shifted = {acc[63:32], acc[31]};
        if (div_rem_shifted >= {1'b0, op_b}) begin
            div_next = {div_rem_shifted[31:0] - op_b, acc[30:0], 1'b1};
        end else begin
            div_next = {div_rem_shifted[31:0], acc[30:0], 1'b0};
        end

        // Final sign fixup (evaluated on the last cycle)
        prod_signed = (a_neg_reg ^ b_neg_reg) ? (~mul_next + 64'd1) : mul_next;
        quot_signed = (a_neg_reg ^ b_neg_reg) ? (~div_next[31:0] + 32'd1) : div_next[31:0];
        rem_signed  = a_neg_reg               ? (~div_next[63:32] + 32'd1) : div_next[63:32];
    end

    assign done = (state == S_DONE);

    always_ff @(posedge clk) begin
        case (state)
            S_IDLE: begin
                if (start) begin
                    op_reg     <= op;
                    is_div_reg <= is_div;
                    a_neg_reg  <= a_neg;
                    b_neg_reg  <= b_neg;
                    op_a       <= a_abs;
                    op_b       <= b_abs;

                    // Handle RISC-V division edge cases in 1 cycle
                    if (is_div && (b == 32'd0)) begin
                        y     <= op[1] ? a : 32'hFFFF_FFFF; // REM/REMU -> a, DIV/DIVU -> -1
                        state <= S_DONE;
                    end else if ((op == 3'b100 || op == 3'b110) &&
                                 (a == 32'h8000_0000) && (b == 32'hFFFF_FFFF)) begin
                        y     <= op[1] ? 32'd0 : 32'h8000_0000; // REM -> 0, DIV -> -2^31
                        state <= S_DONE;
                    end else begin
                        acc   <= is_div ? {32'd0, a_abs} : {32'd0, b_abs};
                        count <= 6'd32;
                        state <= S_CALC;
                    end
                end
            end

            S_CALC: begin
                acc <= is_div_reg ? div_next : mul_next;

                if (count == 6'd1) begin
                    case (op_reg)
                        3'b000: y <= prod_signed[31:0];  // MUL
                        3'b001: y <= prod_signed[63:32]; // MULH
                        3'b010: y <= prod_signed[63:32]; // MULHSU
                        3'b011: y <= prod_signed[63:32]; // MULHU
                        3'b100: y <= quot_signed;        // DIV
                        3'b101: y <= div_next[31:0];     // DIVU
                        3'b110: y <= rem_signed;         // REM
                        3'b111: y <= div_next[63:32];    // REMU
                    endcase
                    state <= S_DONE;
                end else begin
                    count <= count - 6'd1;
                end
            end

            S_DONE: begin
                state <= S_IDLE;
            end

            default: begin
                state <= S_IDLE;
            end
        endcase
    end

endmodule