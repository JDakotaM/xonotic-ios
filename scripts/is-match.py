#!/usr/bin/env python3
"""Exits with 0 if a screenshot (.bmp, portrait or landscape) shows more than Xonotic's loading screen.

The loading screen is a logo on black: the outer fifths along the long side are dark.
"""
import struct, sys

data = open(sys.argv[1], "rb").read()
offset, = struct.unpack_from("<I", data, 10)
width, height, _, bits = struct.unpack_from("<iiHH", data, 18)
height, step = abs(height), bits // 8
stride = (width * step + 3) // 4 * 4
bright = total = 0
for y in range(0, height, 7):
    for x in range(0, width, 7):
        position = x / width if width > height else y / height
        if 0.2 < position < 0.8:
            continue
        total += 1
        pixel = offset + y * stride + x * step
        bright += max(data[pixel:pixel + 3]) > 24
share = bright / total
print(f"{share:.0%} of the outer picture is lit")
sys.exit(share < 0.25)
