# programs/test_jump.s
# Tests: jal, jalr
.text
.globl _start

_start:
    # 1. Test JAL (Jump and Link)
    # Jumps to the label 'pass_jal' and stores the return address (PC+4) in x1.
    jal x1, pass_jal
    
    # If JAL fails and doesn't jump, this error flag will execute
    addi x10, x0, 1      # Set failure flag in x10
    
pass_jal:
    # Test JALR (Jump and Link Register)
    # JALR requires the target address to be in a register.
    la x2, pass_jalr
    
    # Jump to the address in x2 + 0, and store the return address in x3
    jalr x3, x2, 0
    
    # If JALR fails, this error flag will execute
    addi x11, x0, 1      # Set failure flag in x11
    
pass_jalr:
    # End of test
end:
    .word 0x00000000