//   Standalone unit testbench for rtl/mdu.sv. Drives the start/done
//   handshake across all 8 RV32M operations (MUL, MULH, MULHSU, MULHU,
//   DIV, DIVU, REM, REMU), including positive/negative operand combinations,
//   unsigned upper-word products, divide-by-zero, and signed overflow
//   (-2^31 / -1). Reports any mismatches and prints a final error count.

`timescale 10ns/10ns

module mdu_tb;
    logic        clk   = 1'b0;
    logic        start = 1'b0;
    logic [31:0] a     = 32'd0;
    logic [31:0] b     = 32'd0;
    logic [2:0]  op    = 3'd0;
    logic [31:0] y;
    logic        done;
    int          errors = 0;

    mdu dut (
        .clk   (clk),
        .start (start),
        .a     (a),
        .b     (b),
        .op    (op),
        .y     (y),
        .done  (done)
    );

    always #4 clk = ~clk;

    task check(
        input logic [31:0] ta,
        input logic [31:0] tb,
        input logic [2:0]  top,
        input logic [31:0] exp,
        input string       name
    );
        @(negedge clk);
        a     = ta;
        b     = tb;
        op    = top;
        start = 1'b1;

        @(posedge clk);
        @(negedge clk);
        start = 1'b0;

        while (!done) @(negedge clk);

        if (y !== exp) begin
            $display("FAIL [%s] op=%b a=%h b=%h exp=%h got=%h",
                     name, top, ta, tb, exp, y);
            errors++;
        end

        @(posedge clk); // Let MDU return to S_IDLE
    endtask

    initial begin
        // MUL (3'b000)
        check(32'd10,        32'd5,         3'b000, 32'd50,        "MUL pos*pos");
        check(32'hFFFF_FFFD, 32'd4,         3'b000, 32'hFFFF_FFF4, "MUL neg*pos");
        check(32'h8000_0000, 32'h8000_0000, 3'b000, 32'd0,         "MUL low32");

        // MULH (3'b001) - signed x signed
        check(32'h7FFF_FFFF, 32'h7FFF_FFFF, 3'b001, 32'h3FFF_FFFF, "MULH max*max");
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, 3'b001, 32'd0,         "MULH -1*-1");
        check(32'hFFFF_FFFE, 32'd3,         3'b001, 32'hFFFF_FFFF, "MULH -2*3");
        check(32'h8000_0000, 32'h8000_0000, 3'b001, 32'h4000_0000, "MULH min*min");

        // MULHSU (3'b010) - signed x unsigned
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, 3'b010, 32'hFFFF_FFFF, "MULHSU -1*maxu");
        check(32'h8000_0000, 32'd2,         3'b010, 32'hFFFF_FFFF, "MULHSU min*2");

        // MULHU (3'b011) - unsigned x unsigned
        check(32'hFFFF_FFFF, 32'hFFFF_FFFF, 3'b011, 32'hFFFF_FFFE, "MULHU maxu*maxu");
        check(32'h8000_0000, 32'd2,         3'b011, 32'd1,         "MULHU 2^31*2");

        // DIV (3'b100) - signed
        check(32'd20,        32'd3,         3'b100, 32'd6,         "DIV 20/3");
        check(32'hFFFF_FFEC, 32'd3,         3'b100, 32'hFFFF_FFFA, "DIV -20/3");
        check(32'd20,        32'hFFFF_FFFD, 3'b100, 32'hFFFF_FFFA, "DIV 20/-3");
        check(32'hFFFF_FFEC, 32'hFFFF_FFFD, 3'b100, 32'd6,         "DIV -20/-3");
        check(32'd10,        32'd0,         3'b100, 32'hFFFF_FFFF, "DIV by 0");
        check(32'h8000_0000, 32'hFFFF_FFFF, 3'b100, 32'h8000_0000, "DIV overflow");

        // DIVU (3'b101) - unsigned
        check(32'hFFFF_FFEC, 32'd3,         3'b101, 32'h5555_554E, "DIVU large/3");
        check(32'd10,        32'd0,         3'b101, 32'hFFFF_FFFF, "DIVU by 0");

        // REM (3'b110) - signed
        check(32'd20,        32'd3,         3'b110, 32'd2,         "REM 20%3");
        check(32'hFFFF_FFEC, 32'd3,         3'b110, 32'hFFFF_FFFE, "REM -20%3");
        check(32'd20,        32'hFFFF_FFFD, 3'b110, 32'd2,         "REM 20%-3");
        check(32'hFFFF_FFEC, 32'hFFFF_FFFD, 3'b110, 32'hFFFF_FFFE, "REM -20%-3");
        check(32'd123,       32'd0,         3'b110, 32'd123,       "REM by 0");
        check(32'h8000_0000, 32'hFFFF_FFFF, 3'b110, 32'd0,         "REM overflow");

        // REMU (3'b111) - unsigned
        check(32'hFFFF_FFEC, 32'd3,         3'b111, 32'd2,         "REMU large%3");
        check(32'hDEAD_BEEF, 32'd0,         3'b111, 32'hDEAD_BEEF, "REMU by 0");

        $display("MDU check done, errors: %0d", errors);
        $finish;
    end
endmodule