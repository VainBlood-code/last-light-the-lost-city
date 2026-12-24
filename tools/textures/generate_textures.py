"""Procedural PBR texture generator for LAST LIGHT: THE LOST CITY.

Uses only Python stdlib + NumPy to emit tileable 256x256 PNG maps
(optimized for mobile VRAM and low-spec dev machines).
"""
import os
import struct
import zlib
import numpy as np

OUT_DIR = os.path.join("assets", "textures")
SIZE = 256


def write_png(path: str, rgb: np.ndarray) -> None:
    """Write an (H, W, 3) uint8 numpy array as an RGB PNG."""
    h, w, c = rgb.shape
    assert c == 3
    raw = b"".join(b"\x00" + rgb[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def tileable_noise(size: int, scale: int, seed: int) -> np.ndarray:
    """Smooth tileable value noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    grid = rng.random((scale, scale), dtype=np.float32)
    y = np.linspace(0, scale, size, endpoint=False)
    x = np.linspace(0, scale, size, endpoint=False)
    yi = np.floor(y).astype(int) % scale
    xi = np.floor(x).astype(int) % scale
    yf = (y - np.floor(y)).astype(np.float32)
    xf = (x - np.floor(x)).astype(np.float32)
    yf = yf * yf * (3 - 2 * yf)
    xf = xf * xf * (3 - 2 * xf)
    y1 = (yi + 1) % scale
    x1 = (xi + 1) % scale
    top = grid[yi[:, None], xi[None, :]] * (1 - xf[None, :]) + grid[yi[:, None], x1[None, :]] * xf[None, :]
    bot = grid[y1[:, None], xi[None, :]] * (1 - xf[None, :]) + grid[y1[:, None], x1[None, :]] * xf[None, :]
    return top * (1 - yf[:, None]) + bot * yf[:, None]


def fbm(size: int, seed: int, octaves: int = 4) -> np.ndarray:
    val = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for i in range(octaves):
        val += amp * tileable_noise(size, 4 * (2 ** i), seed + i * 31)
        norm += amp
        amp *= 0.5
    return val / norm


def height_to_normal(height: np.ndarray, strength: float = 2.0) -> np.ndarray:
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([(nx / length) * 0.5 + 0.5, (ny / length) * 0.5 + 0.5, (nz / length) * 0.5 + 0.5], axis=-1)
    return np.clip(rgb * 255, 0, 255).astype(np.uint8)


def gray_to_rgb(arr: np.ndarray) -> np.ndarray:
    g = np.clip(arr * 255, 0, 255).astype(np.uint8)
    return np.stack([g, g, g], axis=-1)


def colorize(n: np.ndarray, c0: tuple, c1: tuple) -> np.ndarray:
    a = np.array(c0, dtype=np.float32)
    b = np.array(c1, dtype=np.float32)
    rgb = a[None, None, :] * (1 - n[..., None]) + b[None, None, :] * n[..., None]
    return np.clip(rgb * 255, 0, 255).astype(np.uint8)


MATERIALS = {
    "concrete": dict(c0=(0.30, 0.30, 0.31), c1=(0.56, 0.55, 0.52), rough=(0.75, 0.95), metal=0.0, strength=2.2, seed=101),
    "rusted_metal": dict(c0=(0.24, 0.12, 0.08), c1=(0.48, 0.25, 0.14), rough=(0.55, 0.90), metal=0.65, strength=3.0, seed=202),
    "asphalt": dict(c0=(0.10, 0.10, 0.11), c1=(0.24, 0.24, 0.25), rough=(0.80, 0.96), metal=0.0, strength=2.5, seed=303),
    "wood": dict(c0=(0.22, 0.14, 0.08), c1=(0.42, 0.28, 0.16), rough=(0.65, 0.88), metal=0.0, strength=1.8, seed=404),
    "soil": dict(c0=(0.18, 0.13, 0.09), c1=(0.32, 0.24, 0.16), rough=(0.88, 1.00), metal=0.0, strength=2.8, seed=505),
    "vegetation": dict(c0=(0.14, 0.22, 0.11), c1=(0.28, 0.38, 0.18), rough=(0.70, 0.92), metal=0.0, strength=1.6, seed=606),
    "fabric": dict(c0=(0.20, 0.22, 0.19), c1=(0.34, 0.36, 0.31), rough=(0.85, 0.98), metal=0.0, strength=1.2, seed=707),
    "plastic": dict(c0=(0.18, 0.20, 0.22), c1=(0.32, 0.34, 0.36), rough=(0.30, 0.55), metal=0.0, strength=0.8, seed=808),
    "glass": dict(c0=(0.12, 0.18, 0.22), c1=(0.24, 0.34, 0.40), rough=(0.05, 0.20), metal=0.1, strength=0.4, seed=909),
}


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, cfg in MATERIALS.items():
        n = fbm(SIZE, cfg["seed"], octaves=4)
        if name == "wood":
            # Stretch noise vertically for wood grain
            n = 0.65 * n + 0.35 * np.sin(np.linspace(0, 18 * np.pi, SIZE)[None, :] + n * 4.0) * 0.5 + 0.5
        albedo = colorize(n, cfg["c0"], cfg["c1"])
        normal = height_to_normal(n, cfg["strength"])
        r0, r1 = cfg["rough"]
        roughness = gray_to_rgb(r0 + (r1 - r0) * n)
        metallic = gray_to_rgb(np.full_like(n, cfg["metal"]))

        write_png(os.path.join(OUT_DIR, f"{name}_albedo.png"), albedo)
        write_png(os.path.join(OUT_DIR, f"{name}_normal.png"), normal)
        write_png(os.path.join(OUT_DIR, f"{name}_roughness.png"), roughness)
        write_png(os.path.join(OUT_DIR, f"{name}_metallic.png"), metallic)

    # Emission map for streetlights / enemy eyes / emergency signs
    em = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    dist = np.sqrt((xx - SIZE / 2) ** 2 + (yy - SIZE / 2) ** 2) / (SIZE / 2)
    glow = np.clip(1.0 - dist, 0.0, 1.0) ** 2
    em[..., 0] = glow * 1.0
    em[..., 1] = glow * 0.72
    em[..., 2] = glow * 0.35
    write_png(os.path.join(OUT_DIR, "streetlight_emission.png"), np.clip(em * 255, 0, 255).astype(np.uint8))

    print(f"Generated {len(MATERIALS) * 4 + 1} PBR textures in {OUT_DIR}")


if __name__ == "__main__":
    main()
