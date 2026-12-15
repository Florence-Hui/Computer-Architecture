`timescale 10ns/10ns

module alu_tb;
    logic [31:0] a, b, y;
    logic [3:0]  op;
    int errors = 0;

    alu dut (.a(a), .b(b), .op(op), .y(y));

    task check(input logic [31:0] ta, tb, input logic [3:0] top, input logic [31:0] exp);
        a  = ta;
        b  = tb;
        op = top;
        #1;
        if (y !== exp) begin
            $display("FAIL op=%b a=%h b=%h exp=%h got=%h", top, ta, tb, exp, y);
            errors++;
        end
    endtask

    initial begin
        check(32'd10,        32'd5,         rv32i_pkg::ALU_ADD,  32'd15);
        check(32'd5,         32'd10,        rv32i_pkg::ALU_SUB,  32'hFFFF_FFFB);
        check(32'd1,         32'hFFFF_FF04, rv32i_pkg::ALU_SLL,  32'h0000_0010);
        check(32'h8000_0000, 32'hFFFF_FF04, rv32i_pkg::ALU_SRL,  32'h0800_0000);
        check(32'h8000_0000, 32'hFFFF_FF04, rv32i_pkg::ALU_SRA,  32'hF800_0000);
        check(32'hFFFF_FFFF, 32'd1,         rv32i_pkg::ALU_SLT,  32'd1);
        check(32'hFFFF_FFFF, 32'd1,         rv32i_pkg::ALU_SLTU, 32'd0);
        check(32'hAAAA_5555, 32'hF0F0_0F0F, rv32i_pkg::ALU_XOR,  32'h5A5A_5A5A);
        check(32'hAAAA_5555, 32'hF0F0_0F0F, rv32i_pkg::ALU_OR,   32'hFAFA_5F5F);
        check(32'hAAAA_5555, 32'hF0F0_0F0F, rv32i_pkg::ALU_AND,  32'hA0A0_0505);

        $display("ALU check done, errors: %0d", errors);
        $finish;
    end
endmodule
