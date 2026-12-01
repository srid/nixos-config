#!/usr/bin/env python3
"""Convert an image to little-endian RGB565 for embedding in the firmware.

Usage: png_to_rgb565.py <src-image> <out.rgb565> [width height]

Output is the raw pixel stream only (no header), matching what
Arduino_GFX's draw16bitRGBBitmap() expects on a little-endian MCU.
"""
import sys

from PIL import Image


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    src, dst = sys.argv[1], sys.argv[2]
    img = Image.open(src).convert("RGB")
    if len(sys.argv) >= 5:
        img = img.resize((int(sys.argv[3]), int(sys.argv[4])), Image.LANCZOS)

    out = bytearray()
    raw = img.tobytes()
    for i in range(0, len(raw), 3):
        r, g, b = raw[i], raw[i + 1], raw[i + 2]
        v = ((r & 0xF8) << 8) | ((g & 0xFC) << 3) | (b >> 3)
        out += v.to_bytes(2, "little")

    with open(dst, "wb") as f:
        f.write(out)
    print(f"{dst}: {img.width}x{img.height}, {len(out)} bytes")


if __name__ == "__main__":
    main()
