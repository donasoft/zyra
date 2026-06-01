#!/usr/bin/env python3
"""从角色 idle 视频抽帧：支持黑底 / 绿幕，仅移除与画面边缘连通的背景。"""

from __future__ import annotations

import argparse
import subprocess
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Zyra/Resources/Assets.xcassets"

CONTENTS_JSON = """{
  "images" : [
    { "filename" : "%(name)s", "idiom" : "universal", "scale" : "1x" },
    { "idiom" : "universal", "scale" : "2x" },
    { "idiom" : "universal", "scale" : "3x" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
"""


def border_pixels(rgb: np.ndarray, step: int = 2) -> np.ndarray:
    h, w = rgb.shape[:2]
    strips = [
        rgb[0:h:step, 0],
        rgb[0:h:step, w - 1],
        rgb[0, 0:w:step],
        rgb[h - 1, 0:w:step],
    ]
    return np.concatenate(strips, axis=0)


def flood_remove_from_edges(is_bg: np.ndarray) -> np.ndarray:
    h, w = is_bg.shape
    remove = np.zeros((h, w), dtype=bool)
    queue: deque[tuple[int, int]] = deque()

    for x in range(w):
        for y in (0, h - 1):
            if is_bg[y, x]:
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
            if 0 <= ny < h and 0 <= nx < w and not remove[ny, nx] and is_bg[ny, nx]:
                remove[ny, nx] = True
                queue.append((ny, nx))

    return remove


def apply_alpha_mask(
    rgba: np.ndarray,
    remove: np.ndarray,
    *,
    edge_metric: np.ndarray,
    edge_lo: float,
    feather: float,
) -> Image.Image:
    alpha = rgba[:, :, 3].copy()
    alpha[remove] = 0

    if feather > 0:
        h, w = remove.shape
        hi = edge_lo + feather
        for y in range(h):
            for x in range(w):
                if remove[y, x] or edge_metric[y, x] > hi:
                    continue
                if edge_metric[y, x] <= edge_lo:
                    continue
                for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and remove[ny, nx]:
                        t = (edge_metric[y, x] - edge_lo) / feather
                        alpha[y, x] = min(alpha[y, x], np.clip(t, 0, 1) * 255.0)
                        break

    rgba[:, :, 3] = np.clip(alpha, 0, 255)
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def remove_black_background_connected(
    img: Image.Image,
    *,
    black_threshold: int = 22,
    feather: int = 6,
) -> Image.Image:
    """只去掉与四边连通的近黑像素，避免误伤头发/黑袍/黑鞋。"""
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    rgb = rgba[:, :, :3]
    max_channel = rgb.max(axis=2)
    is_bg = max_channel <= black_threshold
    remove = flood_remove_from_edges(is_bg)
    return apply_alpha_mask(
        rgba,
        remove,
        edge_metric=max_channel,
        edge_lo=float(black_threshold),
        feather=float(feather),
    )


def detect_greenscreen_key(rgb: np.ndarray) -> np.ndarray:
    border = border_pixels(rgb).astype(np.float32)
    greenish = border[(border[:, 1] > border[:, 0] + 15) & (border[:, 1] > border[:, 2] + 15)]
    if len(greenish) == 0:
        return np.array([120.0, 224.0, 120.0], dtype=np.float32)
    return greenish.mean(axis=0)


def remove_greenscreen_background_connected(
    img: Image.Image,
    *,
    key_color: np.ndarray | None = None,
    dist_tolerance: float = 48.0,
    green_excess_min: float = 52.0,
    feather: float = 6.0,
    despill_strength: float = 1.0,
    defringe: bool = True,
) -> Image.Image:
    """只去掉与四边连通的绿幕像素（浅绿幕友好）。"""
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    rgb = rgba[:, :, :3]
    key = key_color if key_color is not None else detect_greenscreen_key(rgb)

    green_excess = rgb[:, :, 1] - np.maximum(rgb[:, :, 0], rgb[:, :, 2])
    dist = np.linalg.norm(rgb - key, axis=2)
    is_bg = (green_excess >= green_excess_min) | (dist <= dist_tolerance)
    remove = flood_remove_from_edges(is_bg)
    out = apply_alpha_mask(
        rgba,
        remove,
        edge_metric=dist,
        edge_lo=0.0,
        feather=feather,
    )
    out = despill_green(out, strength=despill_strength)
    if defringe:
        out = defringe_green_matte(out)
    return out


def despill_green(img: Image.Image, strength: float = 1.0) -> Image.Image:
    """减弱绿幕溢色：边缘像素去绿更强。"""
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    alpha = rgba[:, :, 3]
    visible = alpha > 4
    if not visible.any():
        return img

    a_norm = np.clip(alpha / 255.0, 0, 1)
    # 半透明边缘去绿权重更高
    edge_weight = np.clip(1.0 - np.abs(a_norm - 0.55) / 0.55, 0.35, 1.0)

    r, g, b = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2]
    limit = np.maximum(r, b)
    spill = np.maximum(0.0, g - limit)
    effective = np.clip(strength * edge_weight, 0, 1)
    rgba[:, :, 1] = np.where(visible, g - spill * effective, g)
    rgba[:, :, 1] = np.clip(rgba[:, :, 1], 0, 255)
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def defringe_green_matte(img: Image.Image) -> Image.Image:
    """收缩半透明绿边：去绿 + 腐蚀 alpha + 轻微模糊，消除锯齿绿晕。"""
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    r, g, b, a = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2], rgba[:, :, 3]

    green_excess = g - np.maximum(r, b)
    fringe = (a > 0) & (a < 252) & (green_excess > 4)
    if fringe.any():
        g[fringe] = np.minimum(g[fringe], np.maximum(r[fringe], b[fringe]))
        # 仍偏绿的半透明像素进一步降低 alpha
        strong = fringe & (green_excess > 10)
        a[strong] = a[strong] * np.clip(1.0 - (green_excess[strong] - 10.0) / 35.0, 0.15, 1.0)

    rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2], rgba[:, :, 3] = r, g, b, a
    pil = Image.fromarray(rgba.astype(np.uint8), "RGBA")

    # 腐蚀 1px 去掉绿晕外圈，再柔化 alpha 去锯齿
    r_ch, g_ch, b_ch, a_ch = pil.split()
    a_ch = a_ch.filter(ImageFilter.MinFilter(3))
    a_ch = a_ch.filter(ImageFilter.GaussianBlur(radius=0.6))
    return Image.merge("RGBA", (r_ch, g_ch, b_ch, a_ch))


def extract_frames(video: Path, out_dir: Path, frame_count: int) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    duration = float(
        subprocess.check_output(
            [
                "ffprobe",
                "-v",
                "error",
                "-show_entries",
                "format=duration",
                "-of",
                "csv=p=0",
                str(video),
            ],
            text=True,
        ).strip()
    )
    fps = frame_count / duration
    pattern = out_dir / "source_%02d.png"
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-i",
            str(video),
            "-vf",
            f"fps={fps}",
            str(pattern),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    frames = sorted(out_dir.glob("source_*.png"))
    if len(frames) < frame_count:
        raise SystemExit(f"期望 {frame_count} 帧，实际 {len(frames)}")
    return frames[:frame_count]


def sync_assets(processed: list[Path], prefix: str) -> None:
    for i, src in enumerate(processed, start=1):
        idx = f"{i:02d}"
        name = f"{prefix}_{idx}.png"
        set_dir = ASSETS / f"{prefix}_{idx}.imageset"
        set_dir.mkdir(parents=True, exist_ok=True)
        dst = set_dir / name
        Image.open(src).save(dst, optimize=True)
        contents = set_dir / "Contents.json"
        if not contents.exists():
            contents.write_text(CONTENTS_JSON % {"name": name}, encoding="utf-8")
        print(f"  ✓ {name}")


def default_video_for_prefix(prefix: str) -> Path:
    if prefix == "boss_idle":
        return ROOT / "docs/mvp_assets/boss_idle.mp4"
    return ROOT / "docs/mvp_assets/hero_idle.mp4"


def default_out_for_prefix(prefix: str) -> Path:
    return ROOT / "docs/mvp_assets" / f"{prefix}_extracted"


def main() -> None:
    parser = argparse.ArgumentParser(description="角色 idle 视频 → 透明 PNG 序列（黑底 / 绿幕）")
    parser.add_argument(
        "--prefix",
        choices=("hero_idle", "boss_idle"),
        default="hero_idle",
        help="资源前缀，对应 Assets 中 hero_idle_XX / boss_idle_XX",
    )
    parser.add_argument("video", nargs="?", default=None)
    parser.add_argument("--frames", type=int, default=12)
    parser.add_argument("--out", default=None)
    parser.add_argument(
        "--bg",
        choices=("black", "green", "auto"),
        default="auto",
        help="背景类型；auto 会根据画面边缘自动判断",
    )
    parser.add_argument("--black-threshold", type=int, default=22)
    parser.add_argument("--green-dist", type=float, default=48.0)
    parser.add_argument("--green-excess", type=float, default=52.0)
    parser.add_argument("--feather", type=float, default=6.0)
    parser.add_argument("--despill", type=float, default=1.0, help="去绿溢色强度 0~1")
    parser.add_argument("--no-defringe", action="store_true", help="关闭边缘去绿锯齿后处理")
    parser.add_argument("--no-sync", action="store_true")
    args = parser.parse_args()

    prefix = args.prefix
    video = Path(args.video) if args.video else default_video_for_prefix(prefix)
    out_dir = Path(args.out) if args.out else default_out_for_prefix(prefix)
    if not video.is_file():
        raise SystemExit(f"找不到视频: {video}")

    print(f"→ [{prefix}] 抽 {args.frames} 帧: {video.name}")
    sources = extract_frames(video, out_dir, args.frames)

    sample = np.asarray(Image.open(sources[0]).convert("RGB"))
    bg_mode = args.bg
    if bg_mode == "auto":
        border = border_pixels(sample)
        green_excess = border[:, 1].astype(float) - np.maximum(border[:, 0], border[:, 2]).astype(float)
        bg_mode = "green" if green_excess.mean() > 35 else "black"
        print(f"→ 自动检测背景: {bg_mode}")

    processed: list[Path] = []
    if bg_mode == "green":
        key = detect_greenscreen_key(sample.astype(np.float32))
        print(
            f"→ 边缘连通抠绿幕 key≈{key.astype(int).tolist()} "
            f"(dist≤{args.green_dist}, excess≥{args.green_excess})…"
        )
        remover = lambda im: remove_greenscreen_background_connected(
            im,
            key_color=key,
            dist_tolerance=args.green_dist,
            green_excess_min=args.green_excess,
            feather=args.feather,
            despill_strength=args.despill,
            defringe=not args.no_defringe,
        )
    else:
        print(f"→ 边缘连通抠黑 (threshold={args.black_threshold}, feather={args.feather})…")
        remover = lambda im: remove_black_background_connected(
            im,
            black_threshold=args.black_threshold,
            feather=int(args.feather),
        )

    for i, src in enumerate(sources, start=1):
        out = out_dir / f"{prefix}_{i:02d}.png"
        remover(Image.open(src)).save(out, optimize=True)
        processed.append(out)

    if not args.no_sync:
        print("→ 写入 Assets.xcassets …")
        sync_assets(processed, prefix)

    print(f"完成。BattleScene 请确认 {prefix}FrameCount = {args.frames}")


if __name__ == "__main__":
    main()
