# programs/test_load_store.s
# Tests: sw, lw, sh, lh, lhu, sb, lb, lbu
.text
.globl _start

_start:
    # 1. Setup Base Address and Test Data 
    addi x1, x0, 512       # x1 = 512 (Arbitrary base memory address)
    
    lui x2, 0x87654        # x2 = 0x87654000
    addi x2, x2, 0x321     # x2 = 0x87654321 (Test data pattern)

    
    # 2. Word Operations (32-bit)
    sw x2, 0(x1)           # Store 0x87654321 at address 512
    lw x3, 0(x1)           # Load word into x3 (Expect: 0x87654321)

    # 3. Halfword Operations (16-bit)
    sh x2, 4(x1)           # Store lower 16 bits (0x4321) at address 516
    lh x4, 4(x1)           # Load signed (Expect: 0x00004321)
    lhu x5, 4(x1)          # Load unsigned (Expect: 0x00004321)
    
    # Test negative halfword sign-extension
    lui x6, 0x0000B
    addi x6, x6, -1075     # x6 = 0xABCD (Negative when treated as 16-bit)
    sh x6, 8(x1)           # Store 0xABCD at address 520
    lh x7, 8(x1)           # Load signed (Expect: 0xFFFFABCD)
    lhu x8, 8(x1)          # Load unsigned (Expect: 0x0000ABCD)

    
    # 4. Byte Operations (8-bit)
    sb x2, 12(x1)          # Store lower 8 bits (0x21) at address 524
    lb x9, 12(x1)          # Load signed (Expect: 0x00000021)
    lbu x10, 12(x1)        # Load unsigned (Expect: 0x00000021)
    
    # Test negative byte sign-extension
    addi x11, x0, -5       # x11 = 0xFFFFFFFB (Lower byte is 0xFB, negative as 8-bit)
    sb x11, 16(x1)         # Store 0xFB at address 528
    lb x12, 16(x1)         # Load signed (Expect: 0xFFFFFFFB)
    lbu x13, 16(x1)        # Load unsigned (Expect: 0x000000FB)

end:
    .word 0x00000000