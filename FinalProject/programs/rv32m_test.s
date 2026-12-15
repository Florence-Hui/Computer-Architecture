# Setup operands
    addi x1, x0, 20         # x1 = 20 (0x00000014)
    addi x2, x0, 3          # x2 = 3  (0x00000003)
    addi x3, x0, -20        # x3 = -20 (0xffffffec)
    addi x4, x0, -3         # x4 = -3  (0xfffffffd)
    lui  x5, 0x80000        # x5 = -2^31 (0x80000000)
    addi x6, x0, -1         # x6 = -1 (0xffffffff)

    # Multiply instructions
    mul    x7,  x1, x2      # 20 * 3 = 60 (0x0000003c)
    mul    x8,  x3, x2      # -20 * 3 = -60 (0xffffffc4)
    mulh   x9,  x5, x5      # (-2^31) * (-2^31) >> 32 = 0x40000000
    mulh   x10, x3, x2      # (-20 * 3) >> 32 = 0xffffffff
    mulhsu x11, x6, x6      # (-1 * (2^32-1)) >> 32 = 0xffffffff
    mulhu  x12, x6, x6      # ((2^32-1) * (2^32-1)) >> 32 = 0xfffffffe

    # Divide instructions
    div    x13, x1, x2      # 20 / 3 = 6 (0x00000006)
    div    x14, x3, x2      # -20 / 3 = -6 (0xfffffffa)
    div    x15, x1, x0      # 20 / 0 = -1 (0xffffffff)
    div    x16, x5, x6      # -2^31 / -1 = -2^31 (0x80000000)
    divu   x17, x3, x2      # 0xffffffec / 3 = 0x5555554e
    divu   x18, x1, x0      # 20 / 0 = 0xffffffff

    # Remainder instructions
    rem    x19, x1, x2      # 20 % 3 = 2 (0x00000002)
    rem    x20, x3, x2      # -20 % 3 = -2 (0xfffffffe)
    rem    x21, x1, x0      # 20 % 0 = 20 (0x00000014)
    rem    x22, x5, x6      # -2^31 % -1 = 0 (0x00000000)
    remu   x23, x3, x2      # 0xffffffec % 3 = 2 (0x00000002)
    remu   x24, x1, x0      # 20 % 0 = 20 (0x00000014)