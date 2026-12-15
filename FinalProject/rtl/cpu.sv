// Description:
//   Top-level unpipelined multicycle RV32IM processor core. Coordinates
//   instruction fetch, decode, ALU/MDU execution, memory access, and
//   register writeback using a 7-state FSM (ST_FETCH, ST_DECODE, ST_EXECUTE,
//   ST_MULDIV, ST_MEM, ST_WB, ST_HALT). Base RV32I instructions execute in
//   5 clock cycles; RV32M instructions stall in ST_MULDIV until mdu_done
//   asserts, then latch mdu_y into ALUOut and reuse the standard WB path.
//
// Inputs:
//   clk                  - System clock (posedge-triggered)
//   imem_data_out [31:0] - Fetched 32-bit instruction from instruction memory
//   dmem_data_out [31:0] - Read data from data memory / MMIO
//
// Outputs:
//   imem_address  [31:0] - Current PC sent to instruction memory (init 0x1000)
//   dmem_address  [31:0] - Effective memory address (ALUOut)
//   dmem_data_in  [31:0] - Store data (rs2)
//   dmem_wren            - Data memory write enable (active only in ST_MEM)
//   funct3        [2:0]  - Load/store width and sign-extension control
module cpu (
    input  logic        clk,
    output logic [31:0] imem_address,
    input  logic [31:0] imem_data_out,
    output logic [31:0] dmem_address,
    output logic [31:0] dmem_data_in,
    output logic        dmem_wren,
    output logic [2:0]  funct3,
    input  logic [31:0] dmem_data_out
);

    // Architectural and internal registers (posedge clk only)
    rv32i_pkg::state_t state      = rv32i_pkg::ST_FETCH;
    rv32i_pkg::state_t next_state;

    logic [31:0] PC     = 32'h00001000;
    logic [31:0] IR     = 32'd0;
    logic [31:0] ALUOut = 32'd0;

    // Instruction fields
    logic [6:0] opcode;
    logic [4:0] rd;
    logic [2:0] funct3_ir;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [6:0] funct7;

    assign opcode    = IR[6:0];
    assign rd        = IR[11:7];
    assign funct3_ir = IR[14:12];
    assign rs1       = IR[19:15];
    assign rs2       = IR[24:20];
    assign funct7    = IR[31:25];

    // Control signals
    rv32i_pkg::alu_src_a_t alu_src_a;
    rv32i_pkg::alu_src_b_t alu_src_b;
    logic [3:0]            alu_op;
    logic                  is_mdu;
    logic                  rf_we;
    rv32i_pkg::wb_sel_t    wb_sel;
    logic                  mem_we;
    rv32i_pkg::pc_sel_t    pc_sel;
    logic [2:0]            imm_src;
    logic                  illegal_op;

    // Datapath wires
    logic [31:0] rs1_val;
    logic [31:0] rs2_val;
    logic [31:0] imm_ext;
    logic [31:0] alu_a;
    logic [31:0] alu_b;
    logic [31:0] alu_y;
    logic        br_taken;
    logic [31:0] wb_data;
    logic [31:0] pc_plus4;
    logic [31:0] next_pc;
    logic        rf_wen;
    logic        mdu_start;    
    logic        mdu_done;     
    logic [31:0] mdu_y;

    // Submodule instantiations
    control u_ctrl (
        .opcode     (opcode),
        .funct3     (funct3_ir),
        .funct7     (funct7),
        .alu_src_a  (alu_src_a),
        .alu_src_b  (alu_src_b),
        .alu_op     (alu_op),
        .is_mdu     (is_mdu),
        .rf_we      (rf_we),
        .wb_sel     (wb_sel),
        .mem_we     (mem_we),
        .pc_sel     (pc_sel),
        .imm_src    (imm_src),
        .illegal_op (illegal_op)
    );

    regfile u_rf (
        .clk (clk),
        .we  (rf_wen),
        .rs1 (rs1),
        .rs2 (rs2),
        .rd  (rd),
        .wd  (wb_data),
        .rd1 (rs1_val),
        .rd2 (rs2_val)
    );

    imm_gen u_imm (
        .inst    (IR),
        .imm_src (imm_src),
        .imm_ext (imm_ext)
    );

    alu u_alu (
        .a  (alu_a),
        .b  (alu_b),
        .op (alu_op),
        .y  (alu_y)
    );

    assign mdu_start = (state == rv32i_pkg::ST_EXECUTE) && is_mdu;

    mdu u_mdu (
        .clk   (clk),
        .start (mdu_start),
        .a     (rs1_val),
        .b     (rs2_val),
        .op    (funct3_ir),
        .y     (mdu_y),
        .done  (mdu_done)
    );

    branch_cmp u_cmp (
        .a        (rs1_val),
        .b        (rs2_val),
        .br_type  (funct3_ir),
        .br_taken (br_taken)
    );

    // ALU input multiplexers
    assign alu_a = (alu_src_a == rv32i_pkg::ALU_A_PC)  ? PC      : rs1_val;
    assign alu_b = (alu_src_b == rv32i_pkg::ALU_B_IMM) ? imm_ext : rs2_val;

    // Writeback multiplexer
    always_comb begin
        case (wb_sel)
            rv32i_pkg::WB_ALU: wb_data = ALUOut;
            rv32i_pkg::WB_MEM: wb_data = dmem_data_out;
            rv32i_pkg::WB_PC4: wb_data = pc_plus4;
            rv32i_pkg::WB_IMM: wb_data = imm_ext;
            default:           wb_data = ALUOut;
        endcase
    end

    // Next PC logic
    assign pc_plus4 = PC + 32'd4;
    always_comb begin
        case (pc_sel)
            rv32i_pkg::PC_PC4:    next_pc = pc_plus4;
            rv32i_pkg::PC_BRANCH: next_pc = br_taken ? (PC + imm_ext) : pc_plus4;
            rv32i_pkg::PC_JAL:    next_pc = PC + imm_ext;
            rv32i_pkg::PC_JALR:   next_pc = ALUOut & 32'hFFFFFFFE;
            default:              next_pc = pc_plus4;
        endcase
    end

    // Memory access signals
    assign imem_address = PC;
    assign dmem_address = ALUOut;
    assign dmem_data_in = rs2_val;
    assign funct3       = funct3_ir;
    assign dmem_wren    = (state == rv32i_pkg::ST_MEM) && mem_we;

    // Register file write enable gated by WB state
    assign rf_wen = (state == rv32i_pkg::ST_WB) && rf_we;

    // Next-state logic (5-stage multicycle + HALT)
    always_comb begin
        case (state)
            rv32i_pkg::ST_FETCH:   next_state = rv32i_pkg::ST_DECODE;
            rv32i_pkg::ST_DECODE:  next_state = rv32i_pkg::ST_EXECUTE;
            rv32i_pkg::ST_EXECUTE: begin
                if (illegal_op)  next_state = rv32i_pkg::ST_HALT;
                else if (is_mdu) next_state = rv32i_pkg::ST_MULDIV;
                else             next_state = rv32i_pkg::ST_MEM;
            end
            rv32i_pkg::ST_MULDIV: begin
                if (mdu_done) next_state = rv32i_pkg::ST_MEM;
                else          next_state = rv32i_pkg::ST_MULDIV;
            end
            rv32i_pkg::ST_MEM:     next_state = rv32i_pkg::ST_WB;
            rv32i_pkg::ST_WB:      next_state = rv32i_pkg::ST_FETCH;
            rv32i_pkg::ST_HALT:    next_state = rv32i_pkg::ST_HALT;
            default:               next_state = rv32i_pkg::ST_HALT;
        endcase
    end

    // Sequential state and datapath registers
    always_ff @(posedge clk) begin
        state <= next_state;

        case (state)
            rv32i_pkg::ST_DECODE: begin
                IR <= imem_data_out;
            end
            rv32i_pkg::ST_EXECUTE: begin
                if (!is_mdu) ALUOut <= alu_y;
            end
            rv32i_pkg::ST_MULDIV: begin
                if (mdu_done) ALUOut <= mdu_y;
            end
            rv32i_pkg::ST_WB: begin
                PC <= next_pc;
            end
            default: begin
            end
        endcase
    end

endmodule
