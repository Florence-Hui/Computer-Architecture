module regfile (
    input  logic        clk,
    input  logic        we,
    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    input  logic [4:0]  rd,
    input  logic [31:0] wd,
    output logic [31:0] rd1,
    output logic [31:0] rd2
);

    logic [31:0] regs [0:31];

    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            regs[i] = 32'd0;
        end
    end

    assign rd1 = (rs1 == 5'd0) ? 32'd0 : regs[rs1]; // The 0th register is always 0
    assign rd2 = (rs2 == 5'd0) ? 32'd0 : regs[rs2]; 

    always_ff @(posedge clk) begin
        if (we && (rd != 5'd0)) begin
            regs[rd] <= wd;
        end
    end

endmodule
