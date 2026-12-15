// Description:
//   Shared architectural constants, instruction opcodes, multicycle FSM
//   states, datapath multiplexer select enums, and 4-bit ALU operation codes
//   for the RV32IM multicycle processor.
//
// Contents:
//   - OP_*        : 7-bit RISC-V base opcodes (IR[6:0])
//   - state_t     : 7-state multicycle FSM enum (ST_FETCH through ST_HALT,
//                   including ST_MULDIV for iterative RV32M execution)
//   - alu_src_a_t : ALU operand A mux select (RS1 vs. PC)
//   - alu_src_b_t : ALU operand B mux select (RS2 vs. Immediate)
//   - wb_sel_t    : Register file writeback mux select (ALU, MEM, PC+4, IMM)
//   - pc_sel_t    : Next-PC mux select (PC+4, Branch, JAL, JALR)
//   - ALU_*       : 4-bit ALU operation encodings ({funct7[5], funct3})

package rv32i_pkg;

    // RV32I Opcodes (IR[6:0])
    localparam logic [6:0] OP_R_TYPE = 7'b0110011; // add, sub, sll, etc.
    localparam logic [6:0] OP_IMM    = 7'b0010011; // addi, slti, etc.
    localparam logic [6:0] OP_LUI    = 7'b0110111; // lui
    localparam logic [6:0] OP_AUIPC  = 7'b0010111; // auipc
    localparam logic [6:0] OP_LOAD   = 7'b0000011; // lb, lh, lw, lbu, lhu
    localparam logic [6:0] OP_STORE  = 7'b0100011; // sb, sh, sw
    localparam logic [6:0] OP_BRANCH = 7'b1100011; // beq, bne, blt, bge, bltu, bgeu
    localparam logic [6:0] OP_JAL    = 7'b1101111; // jal
    localparam logic [6:0] OP_JALR   = 7'b1100111; // jalr
    localparam logic [6:0] OP_FENCE  = 7'b0001111; // fence

    // Excluded Instructions
    localparam logic [6:0] OP_SYSTEM = 7'b1110011; // ecall, ebreak, csr*

    // Multicycle FSM states
    typedef enum logic [2:0] {
        ST_FETCH,
        ST_DECODE,
        ST_EXECUTE,
        ST_MULDIV,
        ST_MEM,
        ST_WB,
        ST_HALT
    } state_t;

    // ALU input A select
    typedef enum logic [0:0] {
        ALU_A_RS1 = 1'b0,
        ALU_A_PC  = 1'b1
    } alu_src_a_t;

    // ALU input B select
    typedef enum logic [0:0] {
        ALU_B_RS2 = 1'b0,
        ALU_B_IMM = 1'b1
    } alu_src_b_t;

    // Register writeback select
    typedef enum logic [1:0] {
        WB_ALU = 2'd0,
        WB_MEM = 2'd1,
        WB_PC4 = 2'd2,
        WB_IMM = 2'd3
    } wb_sel_t;

    // Next PC select
    typedef enum logic [1:0] {
        PC_PC4    = 2'd0,
        PC_BRANCH = 2'd1,
        PC_JAL    = 2'd2,
        PC_JALR   = 2'd3
    } pc_sel_t;

    
    // 4-bit ALU operation codes: {funct7[5], funct3}
    localparam logic [3:0] ALU_ADD  = 4'b0000;
    localparam logic [3:0] ALU_SUB  = 4'b1000;
    localparam logic [3:0] ALU_SLL  = 4'b0001;
    localparam logic [3:0] ALU_SLT  = 4'b0010;
    localparam logic [3:0] ALU_SLTU = 4'b0011;
    localparam logic [3:0] ALU_XOR  = 4'b0100;
    localparam logic [3:0] ALU_SRL  = 4'b0101;
    localparam logic [3:0] ALU_SRA  = 4'b1101;
    localparam logic [3:0] ALU_OR   = 4'b0110;
    localparam logic [3:0] ALU_AND  = 4'b0111;

endpackage
