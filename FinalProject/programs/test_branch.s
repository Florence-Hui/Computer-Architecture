# programs/test_branch.s
# Tests: beq, bne, blt, bge, bltu, bgeu

.text
.globl _start

_start:
    # Setup initial values (Relies on Partner A's addi)
    addi x1, x0, 5      # x1 = 5
    addi x2, x0, 5      # x2 = 5
    addi x3, x0, -1     # x3 = -1 (0xFFFFFFFF)
    addi x4, x0, 10     # x4 = 10

    # Test BEQ (Branch Equal)
    beq x1, x2, pass_beq  # 5 == 5, should branch
    addi x10, x0, 1       # Failure flag in x10
pass_beq:

    # Test BNE (Branch Not Equal)
    bne x1, x4, pass_bne  # 5 != 10, should branch
    addi x11, x0, 1       # Failure flag in x11
pass_bne:

    # Test BLT (Branch Less Than - Signed)
    blt x3, x1, pass_blt  # -1 < 5, should branch
    addi x12, x0, 1       # Failure flag in x12
pass_blt:

    # Test BGE (Branch Greater Than/Equal - Signed)
    bge x1, x3, pass_bge  # 5 >= -1, should branch
    addi x13, x0, 1       # Failure flag in x13
pass_bge:

    # Test BLTU (Branch Less Than - Unsigned)
    # x3 (-1) is 0xFFFFFFFF unsigned, which is > 5
    bltu x1, x3, pass_bltu # 5 < 0xFFFFFFFF, should branch
    addi x14, x0, 1        # Failure flag in x14
pass_bltu:

    # Test BGEU (Branch Greater Than/Equal - Unsigned)
    bgeu x3, x1, pass_bgeu # 0xFFFFFFFF >= 5, should branch
    addi x15, x0, 1        # Failure flag in x15
pass_bgeu:
end:
    .word 0x00000000