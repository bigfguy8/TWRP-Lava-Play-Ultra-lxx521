#!/usr/bin/env python3
"""Decode legacy LZ4 block format (0x02 0x21 0x4C 0x18 header) to CPIO.

v3.2 fix: Improved error handling, configurable max uncompressed size.
"""
import sys
import lz4.block

def decode_lz4(infile, outfile, max_uncompressed=128 * 1024 * 1024):
    """Decode LZ4 block format to CPIO."""
    with open(infile, 'rb') as f:
        data = f.read()

    if len(data) < 4:
        raise ValueError(f"File too small: {len(data)} bytes")

    # Check magic header
    magic = data[:4]
    expected = b'\x02\x21\x4c\x18'
    if magic != expected:
        raise ValueError(f"Invalid LZ4 header: {magic.hex()} (expected {expected.hex()})")

    pos = 4
    output = bytearray()
    block_count = 0

    while pos < len(data):
        if pos + 4 > len(data):
            raise ValueError(f"Truncated block size at position {pos}")

        bs = int.from_bytes(data[pos:pos+4], 'little')
        pos += 4

        if bs == 0:
            break  # End marker

        if pos + bs > len(data):
            raise ValueError(f"Block {block_count}: truncated data (need {bs}, have {len(data)-pos})")

        block_data = data[pos:pos+bs]
        pos += bs

        try:
            decompressed = lz4.block.decompress(block_data, uncompressed_size=max_uncompressed)
        except Exception as e:
            raise ValueError(f"Block {block_count}: decompression failed: {e}")

        if len(output) + len(decompressed) > max_uncompressed:
            raise ValueError(f"Decompressed size {len(output) + len(decompressed)} exceeds limit {max_uncompressed}")

        output += decompressed
        block_count += 1

    with open(outfile, 'wb') as f:
        f.write(output)

    print(f"Decoded: {len(output):,} bytes ({block_count} blocks) -> {outfile}")
    return len(output)


def parse_limit(value, default_mb=128):
    """Parse max-uncompressed limit.

    Values > 1 MiB (1048576) are explicit byte counts (e.g. 94371840);
    smaller values are mebibytes (e.g. 90 -> 94371840 bytes).
    Default (no argument) is 128 MiB.
    """
    if value is None:
        return default_mb * 1024 * 1024
    n = int(value)
    if n <= 0:
        raise ValueError(f"max_uncompressed must be positive, got {n}")
    return n if n > 1024 * 1024 else n * 1024 * 1024


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print("Usage: decode_lz4.py <input.lz4> <output.cpio> [max_uncompressed_mb_or_bytes]")
        sys.exit(1)

    infile, outfile = sys.argv[1], sys.argv[2]
    limit = parse_limit(sys.argv[3] if len(sys.argv) > 3 else None)

    try:
        decode_lz4(infile, outfile, limit)
    except Exception as e:
        print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(1)