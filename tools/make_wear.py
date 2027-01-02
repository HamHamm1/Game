#!/usr/bin/env python3
"""Draws assets/textures/fx/wear.png, the noise behind the worn surfaces (wear.gdshaderinc).

r = soft clouds (stains, dust, moss), g = hairline cracks (0 none), b = fine grit.
wear_relief.png beside it holds the slopes of the same picture, for the light to catch:
r, g = the cracks, b, a = grit and shallow dents. Repeats without a seam; the shaders read it at sizes that never line up.
Run from godot/: python3 ../tools/make_wear.py
"""
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

N = 512
rng = np.random.default_rng(7)


def clouds(power, low=1, high=N):
    """Noise made of waves that all fit the picture, so its edges meet. 0..1, evenly spread."""
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N))
    f[0, 0] = 1
    amp = np.where((f >= low) & (f <= high), f ** -power, 0)
    n = np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * amp).real
    n = (n - n.mean()) / n.std()
    return np.clip(0.5 + n * 0.19, 0, 1)


def cracks(cells, width, kept):
    """Borders between scattered cells, bent and mostly rubbed out: short broken lines."""
    y, x = np.mgrid[0:N, 0:N] / N
    bend = 0.055
    x = (x + (clouds(1.7, 2, 90) - 0.5) * bend * 2) % 1
    y = (y + (clouds(1.7, 2, 90) - 0.5) * bend * 2) % 1
    p = rng.random((cells, 2))
    tiled = np.concatenate([p + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, _ = cKDTree(tiled).query(np.stack([x, y], -1).reshape(-1, 2), k=2)
    gap = (d[:, 1] - d[:, 0]).reshape(N, N) * N
    there = np.clip((clouds(1.5, 2, 12) - (1 - kept)) / 0.12, 0, 1)
    return np.clip(1 - gap / (width * (0.4 + there)), 0, 1) * there


soft = clouds(1.45)
lines = np.maximum(cracks(16, 3.2, 0.52), cracks(60, 2.2, 0.36) * 0.7)
grit = np.clip(clouds(0.45, 24) * 0.8 + clouds(0.9, 12) * 0.2, 0, 1)


def slope(height):
    """How steep it is to the right and down, 0.5 = level."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    return [np.clip(0.5 + d, 0, 1) for d in (dx, dy)]


relief = np.stack(slope(-lines * 0.9) + slope(soft * 5.0 + grit * 1.1), -1)
Image.fromarray((relief * 255).round().astype(np.uint8)).save("assets/textures/fx/wear_relief.png", optimize=True)
img = np.stack([soft, lines, grit], -1)
Image.fromarray((img * 255).round().astype(np.uint8)).save("assets/textures/fx/wear.png", optimize=True)
