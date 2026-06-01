#!/usr/bin/env python3
"""Sync stroke_heng (横斩) sprite frames into Assets.xcassets.

Source: docs/battle_anim/stroke_heng/fx/sprite_assets/fx_stroke_heng_sprite_frames/
Xcode imagesets still use legacy name fire_slash_01..96.

Removes the AI matte: dark gray semi-transparent 960×960 backdrop that
chroma-key left behind (visible as a rectangular haze in-game).
"""

from __future__ import annotations

import argparse
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SRC = (
    ROOT
    / "docs/battle_anim/stroke_heng/fx/sprite_assets/fx_stroke_heng_sprite_frames"
)
FRAME_PREFIX = "fx_stroke_heng"
ASSETS = ROOT / "Zyra/Resources/Assets.xcassets"
FRAME_COUNT = 96


def contents_json(filename: str) -> str:
    return json.dumps(
        {
            "images": [
                {"idiom": "universal", "scale": "1x", "filename": filename},
                {"idiom": "universal", "scale": "2x"},
                {"idiom": "universal", "scale": "3x"},
            ],
            "info": {"author": "xcode", "version": 1},
        },
        indent=2,
    ) + "\n"


def _border_rgb(rgba: np.ndarray, step: int = 2) -> np.ndarray:
    h, w = rgba.shape[:2]
    strips = [
        rgba[0:h:step, 0, :3],
        rgba[0:h:step, w - 1, :3],
        rgba[0, 0:w:step, :3],
        rgba[h - 1, 0:w:step, :3],
    ]
    return np.concatenate(strips, axis=0).astype(np.float32)


def _flood_remove_from_edges(is_bg: np.ndarray) -> np.ndarray:
    h, w = is_bg.shape
    remove = np.zeros((h, w), dtype=bool)
    queue: deque[tuple[int, int]] = deque()

    for x in range(w):
        for y in (0, h - 1):
            if is_bg[y, x] and not remove[y, x]:
                remove[y, x] = True
                queue.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if is_bg[y, x] and not remove[y, x]:
                remove[y, x] = True
                queue.append((y, x))

    while queue:
        y, x = queue.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and is_bg[ny, nx] and not remove[ny, nx]:
                remove[ny, nx] = True
                queue.append((ny, nx))

    return remove


def remove_dark_matte(
    rgba: np.ndarray,
    *,
    color_tolerance: float = 42.0,
    dark_luminance: float = 105.0,
    dark_alpha: float = 210.0,
) -> np.ndarray:
    """Drop edge-connected dark gray matte; keep fire / bright smoke."""
    out = rgba.copy()
    rgb = out[:, :, :3].astype(np.float32)
    alpha = out[:, :, 3].astype(np.float32)
    bg = _border_rgb(out).mean(axis=0)
    dist = np.linalg.norm(rgb - bg, axis=2)
    lum = rgb.mean(axis=2)

    is_bg = (dist <= color_tolerance) | ((lum <= dark_luminance) & (alpha <= dark_alpha))
    remove = _flood_remove_from_edges(is_bg)
    out[:, :, 3][remove] = 0

    # Soften leftover dark fringe pixels attached to the effect edge.
    fringe = (~remove) & (out[:, :, 3] > 0) & (out[:, :, 3] < 255) & (lum < 70)
    out[:, :, 3][fringe] = np.minimum(out[:, :, 3][fringe], 72)

    return out


def process_frame(path: Path) -> Image.Image:
    rgba = np.asarray(Image.open(path).convert("RGBA"))
    cleaned = remove_dark_matte(rgba)
    return Image.fromarray(cleaned, "RGBA")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--clean-source",
        action="store_true",
        help="Also overwrite source sprite frames with cleaned PNGs",
    )
    args = parser.parse_args()

    if not SRC.is_dir():
        raise SystemExit(f"missing source dir: {SRC}")

    for i in range(1, FRAME_COUNT + 1):
        asset_name = f"fire_slash_{i:02d}"
        src_file = SRC / f"{FRAME_PREFIX}_{i:03d}.png"
        if not src_file.is_file():
            raise SystemExit(f"missing frame: {src_file}")

        img = process_frame(src_file)
        if args.clean_source:
            img.save(src_file, optimize=True)

        imageset = ASSETS / f"{asset_name}.imageset"
        imageset.mkdir(parents=True, exist_ok=True)
        dst_file = imageset / f"{asset_name}.png"
        img.save(dst_file, optimize=True)
        (imageset / "Contents.json").write_text(contents_json(f"{asset_name}.png"))

    print(f"synced {FRAME_COUNT} cleaned fire_slash imagesets -> {ASSETS}")


if __name__ == "__main__":
    main()
