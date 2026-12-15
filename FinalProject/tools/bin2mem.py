#!/usr/bin/env python3
"""Convert a compiled RV32I binary (.bin) or Verilog hex (.hex) into four
byte-lane initialization files (<prefix>0.txt .. <prefix>3.txt) of 1024 lines
each for memory.sv.
"""

import os
import sys

TARGET_WORDS = 1024


def read_bytes(input_path: str) -> bytearray:
    if input_path.lower().endswith(".bin"):
        with open(input_path, "rb") as f:
            return bytearray(f.read())

    raw_bytes = bytearray()
    base_addr = None
    cur_addr = 0
    with open(input_path, "r", encoding="utf-8") as f:
        for line in f:
            for tok in line.split():
                if tok.startswith("@"):
                    addr = int(tok[1:], 16)
                    if base_addr is None:
                        base_addr = addr
                    offset = addr - base_addr
                    while len(raw_bytes) < offset:
                        raw_bytes.append(0)
                    cur_addr = offset
                elif len(tok) == 8:
                    word = int(tok, 16)
                    raw_bytes.extend(word.to_bytes(4, "little"))
                    cur_addr += 4
                else:
                    byte_val = int(tok, 16)
                    if cur_addr == len(raw_bytes):
                        raw_bytes.append(byte_val)
                    else:
                        while len(raw_bytes) <= cur_addr:
                            raw_bytes.append(0)
                        raw_bytes[cur_addr] = byte_val
                    cur_addr += 1
    return raw_bytes


def write_byte_lanes(data: bytearray, output_prefix: str) -> None:
    total_bytes = TARGET_WORDS * 4
    if len(data) > total_bytes:
        print(f"Warning: {len(data)} bytes exceeds {total_bytes}-byte IMEM limit; truncating.")
        data = data[:total_bytes]
    elif len(data) < total_bytes:
        data.extend(b"\x00" * (total_bytes - len(data)))

    out_dir = os.path.dirname(output_prefix)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)

    for lane in range(4):
        out_path = f"{output_prefix}{lane}.txt"
        with open(out_path, "w", encoding="utf-8") as f:
            for word_idx in range(TARGET_WORDS):
                f.write(f"{data[word_idx * 4 + lane]:02x}\n")

    print(f"Wrote {output_prefix}[0-3].txt ({TARGET_WORDS} words)")


def main() -> None:
    if len(sys.argv) != 3:
        print("Usage: python3 tools/bin2mem.py <input.bin|input.hex> <output_prefix>")
        sys.exit(1)

    data = read_bytes(sys.argv[1])
    write_byte_lanes(data, sys.argv[2])


if __name__ == "__main__":
    main()
