`timescale 10ns/10ns

module cpu_tb;

    parameter PROG = "programs/build/rv32i_test";

    logic clk = 1'b0;
    logic LED;
    logic RGB_R;
    logic RGB_G;
    logic RGB_B;

    logic [31:0] expected_regs [0:31];
    string       expect_file;
    int          errors;
    bit          has_expect;

    top #(
        .PROG (PROG)
    ) dut (
        .clk   (clk),
        .LED   (LED),
        .RGB_R (RGB_R),
        .RGB_G (RGB_G),
        .RGB_B (RGB_B)
    );

    always begin
        #4 clk = ~clk;
    end

    initial begin
        errors = 0;
        has_expect = $value$plusargs("EXPECT=%s", expect_file);
        if (has_expect) begin
            $readmemh(expect_file, expected_regs);
        end

        $dumpfile("cpu_tb.vcd");
        $dumpvars(0, cpu_tb);

        wait (dut.u_cpu.state == rv32i_pkg::ST_HALT);
        #8;

        $display("state=%0d PC=%h IR=%h",
                 dut.u_cpu.state, dut.u_cpu.PC, dut.u_cpu.IR);

        if (has_expect) begin
            for (int i = 0; i < 32; i++) begin
                if (expected_regs[i] !== 32'hxxxxxxxx) begin
                    if (dut.u_cpu.u_rf.regs[i] !== expected_regs[i]) begin
                        $display("FAIL: reg[%0d] = %8h, expected = %8h",
                                 i, dut.u_cpu.u_rf.regs[i], expected_regs[i]);
                        errors++;
                    end else begin
                        $display("PASS: reg[%0d] = %8h", i, expected_regs[i]);
                    end
                end
            end

            if (errors == 0) begin
                $display("RESULT: ALL TESTS PASSED!");
            end else begin
                $display("RESULT: %0d TESTS FAILED.", errors);
            end
        end

        $finish;
    end

    initial begin
        #100000;
        $display("TIMEOUT: state=%0d PC=%h IR=%h",
                 dut.u_cpu.state, dut.u_cpu.PC, dut.u_cpu.IR);
        $finish;
    end

endmodule
