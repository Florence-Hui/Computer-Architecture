// Description:
//   Combinational instruction decoder for the RV32IM multicycle processor.
//   Decodes opcode, funct3, and funct7 into datapath control signals,
//   immediate-format selects, and the RV32M multiply/divide indicator.
//   All outputs receive safe defaults at the start of always_comb to prevent
//   inferred latches or X-propagation; unknown opcodes assert illegal_op.
//
// Inputs:
//   opcode     [6:0] - Instruction opcode (IR[6:0])
//   funct3     [2:0] - Instruction funct3 field (IR[14:12])
//   funct7     [6:0] - Instruction funct7 field (IR[31:25])
//
// Outputs:
//   alu_src_a        - ALU input A mux select (RS1 or PC)
//   alu_src_b        - ALU input B mux select (RS2 or Imm)
//   alu_op     [3:0] - 4-bit ALU operation code
//   is_mdu           - High for RV32M R-type instructions (funct7 == 7'b0000001)
//   rf_we            - Register file write enable (gated by ST_WB in cpu.sv)
//   wb_sel           - Register file writeback data mux select
//   mem_we           - Data memory write enable (gated by ST_MEM in cpu.sv)
//   pc_sel           - Next-PC calculation select
//   imm_src    [2:0] - Immediate generator format select (I/S/B/U/J)
//   illegal_op       - High when opcode is unsupported, triggering ST_HALT
module control (
    input  logic [6:0]              opcode,
    input  logic [2:0]              funct3,
    input  logic [6:0]              funct7,
    output rv32i_pkg::alu_src_a_t   alu_src_a,
    output rv32i_pkg::alu_src_b_t   alu_src_b,
    output logic [3:0]              alu_op,
    output logic                    is_mdu,
    output logic                    rf_we,
    output rv32i_pkg::wb_sel_t      wb_sel,
    output logic                    mem_we,
    output rv32i_pkg::pc_sel_t      pc_sel,
    output logic [2:0]              imm_src,
    output logic                    illegal_op
);

    always_comb begin
        // Safe defaults
        alu_src_a  = rv32i_pkg::ALU_A_RS1;
        alu_src_b  = rv32i_pkg::ALU_B_RS2;
        alu_op     = rv32i_pkg::ALU_ADD;
        is_mdu     = 1'b0;
        rf_we      = 1'b0;
        wb_sel     = rv32i_pkg::WB_ALU;
        mem_we     = 1'b0;
        pc_sel     = rv32i_pkg::PC_PC4;
        imm_src    = 3'b000;
        illegal_op = 1'b0;

        case (opcode)
            // Arithmetic / Upper Immediate
            rv32i_pkg::OP_R_TYPE: begin
                alu_src_a = rv32i_pkg::ALU_A_RS1;
                alu_src_b = rv32i_pkg::ALU_B_RS2;
                alu_op    = {funct7[5], funct3};
                is_mdu    = (funct7 == 7'b0000001);
                rf_we     = 1'b1;
                wb_sel    = rv32i_pkg::WB_ALU;
            end
            rv32i_pkg::OP_IMM: begin
                alu_src_a = rv32i_pkg::ALU_A_RS1;
                alu_src_b = rv32i_pkg::ALU_B_IMM;
                alu_op    = {(funct3 == 3'b101) ? funct7[5] : 1'b0, funct3};
                rf_we     = 1'b1;
                wb_sel    = rv32i_pkg::WB_ALU;
                imm_src   = 3'b000;
            end
            rv32i_pkg::OP_LUI: begin
                rf_we   = 1'b1;
                wb_sel  = rv32i_pkg::WB_IMM;
                imm_src = 3'b011;
            end
            rv32i_pkg::OP_AUIPC: begin
                alu_src_a = rv32i_pkg::ALU_A_PC;
                alu_src_b = rv32i_pkg::ALU_B_IMM;
                alu_op    = rv32i_pkg::ALU_ADD;
                rf_we     = 1'b1;
                wb_sel    = rv32i_pkg::WB_ALU;
                imm_src   = 3'b011;
            end

            // Load / Store / Branch / Jump / Fence
            rv32i_pkg::OP_LOAD: begin
                alu_src_a = rv32i_pkg::ALU_A_RS1;
                alu_src_b = rv32i_pkg::ALU_B_IMM;
                alu_op    = rv32i_pkg::ALU_ADD;
                rf_we     = 1'b1;
                wb_sel    = rv32i_pkg::WB_MEM;
                mem_we    = 1'b0;
                pc_sel    = rv32i_pkg::PC_PC4;
                imm_src   = 3'b000;
            end
            rv32i_pkg::OP_STORE: begin
                alu_src_a = rv32i_pkg::ALU_A_RS1;
                alu_src_b = rv32i_pkg::ALU_B_IMM;
                alu_op    = rv32i_pkg::ALU_ADD;
                rf_we     = 1'b0;
                mem_we    = 1'b1;
                pc_sel    = rv32i_pkg::PC_PC4;
                imm_src   = 3'b001;
            end
            rv32i_pkg::OP_BRANCH: begin
                alu_src_a = rv32i_pkg::ALU_A_RS1;
                alu_src_b = rv32i_pkg::ALU_B_RS2;
                rf_we     = 1'b0;
                mem_we    = 1'b0;
                pc_sel    = rv32i_pkg::PC_BRANCH;
                imm_src   = 3'b010;
            end
            rv32i_pkg::OP_JAL: begin
                rf_we   = 1'b1;
                wb_sel  = rv32i_pkg::WB_PC4;
                mem_we  = 1'b0;
                pc_sel  = rv32i_pkg::PC_JAL;
                imm_src = 3'b100;
            end
            rv32i_pkg::OP_JALR: begin
                alu_src_a = rv32i_pkg::ALU_A_RS1;
                alu_src_b = rv32i_pkg::ALU_B_IMM;
                alu_op    = rv32i_pkg::ALU_ADD;
                rf_we     = 1'b1;
                wb_sel    = rv32i_pkg::WB_PC4;
                mem_we    = 1'b0;
                pc_sel    = rv32i_pkg::PC_JALR;
                imm_src   = 3'b000;
            end
            rv32i_pkg::OP_FENCE: begin
                rf_we   = 1'b0;
                mem_we  = 1'b0;
                pc_sel  = rv32i_pkg::PC_PC4;
                imm_src = 3'b000;
            end

            // Unknown / unsupported opcode
            default: begin
                illegal_op = 1'b1;
            end
        endcase
    end

endmodule
