#!/usr/bin/env python3
"""Generate the Raynux extra wallpapers (original, procedural artwork).

Writes 3840x2160 JPEGs to assets/wallpapers-extra/, which
tools/build-assets.py then packages into raynux-wallpapers-extra:
  Rays.jpg    soft light beams sweeping in from the top corner (dark)
  Tide.jpg    layered flowing wave bands (medium)
  Ridges.jpg  dusk horizon with layered hazy ridges (dark/medium)
  Mist.jpg    pale variant of the ridge landscape (light)

Each one carries the Raynux logo (assets/logo/*.svg) in the sky area, white
on the dark designs and deep teal on the light ones, with a soft shadow like
the default wallpaper. Colors come from assets/brand.md. Deterministic (fixed seeds), so re-running
gives the same images. Needs python3-numpy and python3-pil.
"""

import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "wallpapers-extra"
W, H = 3840, 2160


def brand_colors():
    colors = {"accent": "#38758C", "accent-light": "#73A9BE", "deep": "#17404F", "mist": "#B4CFD9"}
    brand = ROOT / "assets" / "brand.md"
    if brand.exists():
        for line in brand.read_text().splitlines():
            m = re.match(r"^\s*[-*]\s*`?([a-z-]+)`?\s*:\s*`?(#[0-9A-Fa-f]{6})", line)
            if m and m.group(1) in colors:
                colors[m.group(1)] = m.group(2)
    return {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float64) / 255
            for k, v in colors.items()}


C = brand_colors()
YY, XX = np.mgrid[0:H, 0:W].astype(np.float64)
U, V = XX / W, YY / H  # 0..1 coordinates


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def vertical(top, bottom, curve=1.0):
    return mix(np.broadcast_to(top, (H, W, 3)), np.broadcast_to(bottom, (H, W, 3)), V ** curve)


def fbm1d(n, seed, octaves=6, roughness=0.5):
    """1D fractal noise in [-1, 1] sampled at n points (for ridge lines)."""
    rng = np.random.default_rng(seed)
    out = np.zeros(n)
    amp, freq, total = 1.0, 2, 0.0
    x = np.linspace(0, 1, n)
    for _ in range(octaves):
        knots = rng.uniform(-1, 1, freq + 1)
        kx = np.linspace(0, 1, freq + 1)
        # Smooth (cosine) interpolation between random knots.
        idx = np.minimum((x * freq).astype(int), freq - 1)
        t = x * freq - idx
        t = (1 - np.cos(t * np.pi)) / 2
        out += amp * (knots[idx] * (1 - t) + knots[idx + 1] * t)
        total += amp
        amp *= roughness
        freq *= 2
    return out / total


def logo_mask(height):
    """The logo's alpha mask (0..1) rendered at the given height in pixels."""
    svg = sorted((ROOT / "assets" / "logo").glob("*.svg"))[0]
    with tempfile.NamedTemporaryFile(suffix=".png") as tmp:
        subprocess.run(["rsvg-convert", "-h", str(height), "--keep-aspect-ratio", "-o", tmp.name, str(svg)],
                       check=True)
        return np.asarray(Image.open(tmp.name).convert("RGBA"), dtype=np.float64)[..., 3] / 255


def add_logo(img, color, cy=0.34, size=0.22, shadow=0.35):
    """Composite the logo, centred horizontally at height fraction cy."""
    mask = logo_mask(int(H * size))
    mh, mw = mask.shape
    x0, y0 = (W - mw) // 2, int(H * cy - mh / 2)
    # Soft drop shadow: blurred, offset copy of the mask.
    pad = 80
    sh = np.zeros((mh + 2 * pad, mw + 2 * pad))
    sh[pad:pad + mh, pad:pad + mw] = mask
    sh = np.asarray(Image.fromarray((sh * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(28)),
                    dtype=np.float64) / 255
    off = 14
    region = img[y0 - pad + off:y0 + mh + pad + off, x0 - pad:x0 + mw + pad]
    region *= (1 - shadow * sh)[..., None]
    region = img[y0:y0 + mh, x0:x0 + mw]
    img[y0:y0 + mh, x0:x0 + mw] = region * (1 - mask[..., None]) + np.asarray(color) * mask[..., None]
    return img


def finish(img, name, seed):
    """Add fine grain (prevents banding) and save."""
    rng = np.random.default_rng(seed)
    img = img + rng.normal(0, 1.4 / 255, img.shape)
    img = np.clip(img, 0, 1)
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.jpg"
    Image.fromarray((img * 255 + 0.5).astype(np.uint8)).save(
        path, "JPEG", quality=90, optimize=True, progressive=True, subsampling=0)
    print(f"[wallpapers] {path.relative_to(ROOT)}")


def rays():
    night = C["deep"] * 0.32
    img = vertical(C["deep"] * 0.95, night, 0.9)
    # Light source just outside the top-right corner.
    ox, oy = 1.08 * W, -0.18 * H
    ang = np.arctan2(YY - oy, ox - XX)          # angle of each pixel from the source
    dist = np.hypot(XX - ox, YY - oy) / W
    beams = np.zeros((H, W))
    rng = np.random.default_rng(7)
    for _ in range(9):
        a0 = rng.uniform(0.18, 1.05)             # beam direction (radians)
        width = rng.uniform(0.012, 0.045)
        strength = rng.uniform(0.35, 1.0)
        beams += strength * np.exp(-((ang - a0) / width) ** 2)
    beams *= np.exp(-dist * 1.15)                # fade with distance
    glow = np.exp(-(dist / 0.35) ** 2)
    img = mix(img, C["accent-light"], 0.5 * beams)
    img = mix(img, C["accent-light"], 0.3 * glow)
    # Subtle vignette.
    vig = smoothstep(0.35, 1.05, np.hypot(U - 0.5, (V - 0.5) * 0.9) * 1.6)
    img = img * (1 - 0.35 * vig[..., None])
    img = add_logo(img, np.ones(3), cy=0.45)
    finish(img, "Rays", 1)


def tide():
    img = vertical(C["mist"] * 0.9 + 0.08, C["accent-light"], 1.2)  # sky
    layers = 6
    for i in range(layers):
        t = i / (layers - 1)
        base = 0.42 + 0.1 * i                    # band top, as a fraction of the height
        x = U * 2 * np.pi
        y = (base
             + 0.035 * np.sin(x * (1.1 + 0.25 * i) + i * 1.7)
             + 0.015 * np.sin(x * (3.3 + 0.4 * i) + i * 0.9)) * H
        cover = smoothstep(y - 2.5, y + 2.5, YY)  # anti-aliased edge
        col = mix(C["accent"][None, None, :], C["deep"][None, None, :] * 0.55,
                  np.full((1, 1), t))[0, 0]
        # Each band is lighter at its crest, darker below.
        shade = smoothstep(y, y + 0.22 * H, YY)
        band = mix(np.broadcast_to(col * 1.12, (H, W, 3)), np.broadcast_to(col * 0.85, (H, W, 3)), shade)
        img = mix(img, band, cover)
    img = add_logo(img, C["deep"], cy=0.22, size=0.2, shadow=0.15)
    finish(img, "Tide", 2)


def ridge_landscape(sky_top, sky_bottom, glow_col, near, far, haze, name, seed, logo, shadow):
    img = vertical(sky_top, sky_bottom, 1.4)
    horizon = 0.62
    glow = np.exp(-((V - horizon + 0.05) / 0.16) ** 2) * np.exp(-((U - 0.62) / 0.45) ** 2)
    img = mix(img, glow_col, 0.75 * glow)
    layers = 5
    for i in range(layers):
        t = i / (layers - 1)                      # 0 = farthest, 1 = nearest
        n = fbm1d(W, seed + i, octaves=7, roughness=0.55)
        n = (n - n.min()) / (n.max() - n.min())   # 0..1 across the width
        n = n ** 1.6                              # sharper peaks, wider valleys
        base = horizon + 0.02 + 0.075 * i
        amp = 0.16 + 0.06 * t
        ridge = (base - amp * n) * H
        cover = smoothstep(ridge[None, :] - 1.5, ridge[None, :] + 1.5, YY)
        col = mix(far[None, None, :], near[None, None, :], np.full((1, 1), t))[0, 0]
        # Atmospheric haze: lighter towards the ridge top.
        fade = smoothstep(ridge[None, :], ridge[None, :] + 0.25 * H, YY)
        layer = mix(np.broadcast_to(mix(col[None, None, :], haze[None, None, :],
                                        np.full((1, 1), 0.35 * (1 - t)))[0, 0], (H, W, 3)),
                    np.broadcast_to(col, (H, W, 3)), fade)
        img = mix(img, layer, cover)
    img = add_logo(img, logo, cy=0.3, shadow=shadow)
    finish(img, name, seed)


def main():
    rays()
    tide()
    ridge_landscape(sky_top=C["deep"] * 0.6, sky_bottom=C["accent"], glow_col=C["mist"],
                    near=C["deep"] * 0.45, far=C["accent-light"] * 0.85, haze=C["mist"],
                    name="Ridges", seed=30, logo=np.ones(3), shadow=0.35)
    ridge_landscape(sky_top=np.array([0.93, 0.95, 0.96]), sky_bottom=C["mist"], glow_col=np.ones(3),
                    near=C["accent"] * 0.95, far=C["mist"] * 0.92, haze=np.ones(3),
                    name="Mist", seed=40, logo=C["deep"], shadow=0.12)
    return 0


if __name__ == "__main__":
    sys.exit(main())
