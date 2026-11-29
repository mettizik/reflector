"""Writes the PWA icons: two overlapping soft circles on the app background.

Usage: make_icons.py <output-dir> <background-hex> <circle-hex> <circle2-hex>
"""
import math
import struct
import sys
import zlib
from pathlib import Path

SIZES = {'Icon-192.png': 192, 'Icon-512.png': 512, 'Icon-maskable-192.png': 192, 'Icon-maskable-512.png': 512}
FAVICON = ('../favicon.png', 32)
MASKABLE_SCALE = 0.8
ANY_SCALE = 1.0
SUPERSAMPLE = 3


def rgb(value):
    value = value.lstrip('#')
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def coverage(dist, radius, pixel):
    return min(1.0, max(0.0, (radius - dist) / pixel + 0.5))


def mix(base, top, alpha):
    return tuple(base[i] * (1 - alpha) + top[i] * alpha for i in range(3))


def render(size, scale, bg, c1, c2):
    pixel = 1.0 / size
    rows = bytearray()
    for y in range(size):
        rows.append(0)
        for x in range(size):
            acc = [0.0, 0.0, 0.0]
            for sy in range(SUPERSAMPLE):
                for sx in range(SUPERSAMPLE):
                    u = (x + (sx + 0.5) / SUPERSAMPLE) / size - 0.5
                    v = (y + (sy + 0.5) / SUPERSAMPLE) / size - 0.5
                    color = mix(bg, c2, 0.0)
                    d2 = math.hypot(u - 0.09 * scale, v - 0.07 * scale)
                    color = mix(color, c2, coverage(d2, 0.25 * scale, pixel / SUPERSAMPLE) * 0.85)
                    d1 = math.hypot(u + 0.07 * scale, v + 0.06 * scale)
                    color = mix(color, c1, coverage(d1, 0.27 * scale, pixel / SUPERSAMPLE))
                    for i in range(3):
                        acc[i] += color[i]
            rows.extend(int(round(a / SUPERSAMPLE ** 2)) for a in acc)
    return bytes(rows)


def png(size, data):
    def chunk(tag, body):
        return struct.pack('>I', len(body)) + tag + body + struct.pack('>I', zlib.crc32(tag + body))

    header = struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0)
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', header) + chunk(b'IDAT', zlib.compress(data, 9)) + chunk(b'IEND', b'')


def main():
    out = Path(sys.argv[1])
    bg, c1, c2 = (rgb(a) for a in sys.argv[2:5])
    out.mkdir(parents=True, exist_ok=True)
    for name, size in SIZES.items():
        scale = MASKABLE_SCALE if 'maskable' in name else ANY_SCALE
        (out / name).write_bytes(png(size, render(size, scale, bg, c1, c2)))
    name, size = FAVICON
    (out / name).resolve().write_bytes(png(size, render(size, ANY_SCALE, bg, c1, c2)))


main()
