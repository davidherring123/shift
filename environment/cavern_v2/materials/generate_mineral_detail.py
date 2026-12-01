"""Bake tileable limestone detail for world triplanar UV2 (one tile per 96 m)."""

from pathlib import Path
import struct
import zlib

import numpy as np


size = 1024
y, x = np.mgrid[:size, :size] / size
rng = np.random.default_rng(217)


def noise(u, v, cols, rows):
    grid = rng.random((rows, cols))
    i, j = np.floor(u * cols).astype(int), np.floor(v * rows).astype(int)
    a, b = u * cols - i, v * rows - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    low = grid[j % rows, i % cols] * (1 - a) + grid[j % rows, (i + 1) % cols] * a
    high = grid[(j + 1) % rows, i % cols] * (1 - a) + grid[(j + 1) % rows, (i + 1) % cols] * a
    return low * (1 - b) + high * b


bed = y + .14 * noise(x, y, 4, 3) + .025 * noise(x, y, 12, 8)
strata = noise(x, bed, 5, 23)
grain = noise(x, bed, 69, 112)
seam = np.exp(-((strata - .52 + .025 * (grain - .5)) / .045) ** 2)
deposit = seam * noise(x, y, 9, 5)
stain = noise(x, bed, 16, 3) * np.clip((.65 - strata) * 2.8, 0, 1)
# Straight alpha keeps the underlying rock visible between calcite and dark wash.
white = .54 * deposit
dark = .52 * stain * (1 - white)
alpha = white + dark
rgb = (white[..., None] * [152, 134, 105] + dark[..., None] * [31, 30, 26])
rgba = np.dstack((rgb / np.maximum(alpha[..., None], 1e-9), alpha * 255)).astype("uint8")


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


scanlines = b"".join(b"\0" + row.tobytes() for row in rgba)
Path(__file__).with_name("mineral_detail.png").write_bytes(
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(scanlines, 9))
    + chunk(b"IEND", b"")
)
