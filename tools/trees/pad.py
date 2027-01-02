#!/usr/bin/env python3
"""Lets the colour of a cut-out picture run on under its clear parts, so that it has no
dark rim from afar.   python3 tools/trees/pad.py in.png out.png"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as g

a = np.array(Image.open(sys.argv[1]).convert("RGBA")).astype("f8")
CELL = 256 if "-cells" in sys.argv else 512      # nothing may reach into the next picture
for c in range(CELL, a.shape[1], CELL): a[:, c - 3:c + 3, 3] = 0
for c in range(CELL, a.shape[0], CELL): a[c - 2:c + 2, :, 3] = 0
for e in (a[:2], a[-2:], a[:, :2], a[:, -2:]): e[..., 3] = 0
w = a[:, :, 3] / 255; w0 = np.where(w > .5, w, 0)
fill = a[:, :, :3].copy(); todo = w <= .5
for r in (1, 3, 9, 40, 200):
    bw = g(w0, r)
    if not todo.any(): break
    hit = todo & (bw > .002)
    for i in range(3): fill[:, :, i][hit] = (g(a[:, :, i] * w0, r) / np.maximum(bw, 1e-9))[hit]
    todo &= ~hit
a[:, :, :3] = fill.clip(0, 255)
Image.fromarray(a.astype("u1")).save(sys.argv[2], optimize=True)
