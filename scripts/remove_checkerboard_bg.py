#!/usr/bin/env python3
"""批量去掉 AI 假透明 PNG 的棋盘格背景（无真实 Alpha 通道）。

典型特征：RGBA 但 alpha 全 255，边缘是 ~240 灰 + ~254 白交替棋盘格。

用法:
  .venv-img/bin/python scripts/remove_checkerboard_bg.py --dry-run
  .venv-img/bin/python scripts/remove_checkerboard_bg.py
  .venv-img/bin/python scripts/remove_checkerboard_bg.py --sync-assets
  .venv-img/bin/python scripts/remove_checkerboard_bg.py --file docs/mvp_assets/boss_fire_demon.png
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MVP = ROOT / "docs" / "mvp_assets"
ASSETS = ROOT / "Zyra" / "Resources" / "Assets.xcassets"

# 全屏/概念图，保留不透明背景
SKIP_STEMS = {
    "bg_volcano_battle_4_3",
    "concept_gameplay_collage",
    "logo_zyra_fight_concept",
    "appicon",
}

# 棋盘格检测：边缘主色需接近这些灰/白
CHECKER_LO = 228


def border_pixels(img: Image.Image, step: int = 4) -> np.ndarray:
    rgba = np.asarray(img.convert("RGBA"))
    h, w = rgba.shape[:2]
    strips = [
        rgba[0:h:step, 0, :3],
        rgba[0:h:step, w - 1, :3],
        rgba[0, 0:w:step, :3],
        rgba[h - 1, 0:w:step, :3],
    ]
    return np.concatenate(strips, axis=0)


def transparent_pixel_count(img: Image.Image) -> int:
    alpha = np.asarray(img.convert("RGBA"))[:, :, 3]
    return int((alpha < 250).sum())


def has_fake_checkerboard(img: Image.Image) -> bool:
    rgba = np.asarray(img.convert("RGBA"))
    alpha = rgba[:, :, 3]
    if alpha.min() < 250:
        # 已有真透明
        return False
    border = border_pixels(img)
    lum = border.mean(axis=1)
    light_ratio = (lum >= CHECKER_LO).mean()
    # 特效图边缘抗锯齿多，阈值放宽到 0.65
    return light_ratio >= 0.65


def detect_bg_colors(img: Image.Image) -> tuple[np.ndarray, np.ndarray]:
    border = border_pixels(img, step=2).astype(np.float32)
    # 取最亮簇作白格，次亮簇作灰格
    rounded = [tuple(p) for p in np.round(border / 5).astype(int)]
    counts = Counter(rounded)
    top = [np.array(k, dtype=np.float32) * 5 for k, _ in counts.most_common(12)]
    top.sort(key=lambda c: c.mean())
    if len(top) < 2:
        white = np.array([254.0, 254.0, 254.0])
        gray = np.array([243.0, 243.0, 243.0])
    else:
        gray = top[0]
        white = top[-1]
        if white.mean() - gray.mean() < 4:
            white = np.array([254.0, 254.0, 254.0])
            gray = np.array([243.0, 243.0, 243.0])
    return gray, white


def checker_distance(rgb: np.ndarray, gray: np.ndarray, white: np.ndarray) -> np.ndarray:
    d_gray = np.linalg.norm(rgb - gray, axis=2)
    d_white = np.linalg.norm(rgb - white, axis=2)
    return np.minimum(d_gray, d_white)


def remove_checkerboard(
    img: Image.Image,
    tolerance: float = 22.0,
    feather: float = 10.0,
) -> Image.Image:
    gray, white = detect_bg_colors(img)
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    rgb = rgba[:, :, :3]
    dist = checker_distance(rgb, gray, white)

    alpha = rgba[:, :, 3].copy()
    alpha[dist <= tolerance] = 0
    mask = (dist > tolerance) & (dist <= tolerance + feather)
    if mask.any():
        alpha[mask] = ((dist[mask] - tolerance) / feather * 255.0)

    rgba[:, :, 3] = np.clip(alpha, 0, 255)
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def remove_checkerboard_connected(
    img: Image.Image,
    tolerance: float = 22.0,
    feather: float = 10.0,
) -> Image.Image:
    """只去掉与图像边缘连通的棋盘格，避免误伤内部浅色区域（如写字板羊皮纸）。"""
    from collections import deque

    gray, white = detect_bg_colors(img)
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    h, w = rgba.shape[:2]
    rgb = rgba[:, :, :3]
    dist = checker_distance(rgb, gray, white)
    is_bg = dist <= tolerance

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

    alpha = rgba[:, :, 3].copy()
    alpha[remove] = 0

    edge_feather = np.zeros((h, w), dtype=bool)
    for y in range(h):
        for x in range(w):
            if remove[y, x] or dist[y, x] > tolerance + feather:
                continue
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and remove[ny, nx]:
                    edge_feather[y, x] = True
                    break
    if edge_feather.any():
        alpha[edge_feather] = ((dist[edge_feather] - tolerance) / feather * 255.0)

    rgba[:, :, 3] = np.clip(alpha, 0, 255)
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def process_file(
    src: Path,
    dst: Path,
    *,
    dry_run: bool,
    force: bool,
    tolerance: float,
    feather: float,
    connected: bool,
) -> str:
    if src.stem in SKIP_STEMS:
        return "skip_list"
    try:
        img = Image.open(src)
    except Exception as exc:
        return f"error:{exc}"

    if not force and not has_fake_checkerboard(img):
        return "skip_no_checker"

    if dry_run:
        return "would_process"

    dst.parent.mkdir(parents=True, exist_ok=True)
    remover = remove_checkerboard_connected if connected else remove_checkerboard
    out = remover(img, tolerance=tolerance, feather=feather)
    out.save(dst, optimize=True)
    return "processed"


def sync_to_assets(stems: set[str] | None = None) -> int:
    """同步 docs/mvp_assets → Assets.xcassets。

    stems=None 时：凡源图比 imageset 更透明或更新，一律覆盖。
    """
    copied = 0
    if stems is not None:
        candidates = sorted(stems)
    else:
        seen: set[str] = set()
        candidates = []
        for src in sorted(MVP.rglob("*.png")):
            if src.stem in seen or src.stem in SKIP_STEMS:
                continue
            seen.add(src.stem)
            candidates.append(src.stem)

    for stem in candidates:
        src = next(MVP.rglob(f"{stem}.png"), None)
        if not src:
            continue
        folder = ASSETS / f"{stem}.imageset"
        if not folder.exists():
            continue
        dst = folder / src.name
        if not dst.exists():
            should_copy = True
        else:
            src_img = Image.open(src)
            dst_img = Image.open(dst)
            src_tp = transparent_pixel_count(src_img)
            dst_tp = transparent_pixel_count(dst_img)
            should_copy = (
                src_tp > dst_tp
                or src.stat().st_mtime > dst.stat().st_mtime + 1
            )
        if should_copy:
            shutil.copy2(src, dst)
            copied += 1
            print(f"sync ✓ {stem}")
    return copied


def collect_pngs(single: Path | None) -> list[Path]:
    if single:
        return [single.resolve()]
    return sorted(MVP.rglob("*.png"))


def main() -> int:
    parser = argparse.ArgumentParser(description="Remove baked checkerboard from PNG assets")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--force", action="store_true", help="Process even if checkerboard not detected")
    parser.add_argument("--sync-assets", action="store_true", help="Copy processed PNGs into Assets.xcassets")
    parser.add_argument("--sync-only", action="store_true", help="Only sync mvp_assets → Assets.xcassets (no processing)")
    parser.add_argument("--file", type=Path, default=None, help="Single PNG path")
    parser.add_argument("--tolerance", type=float, default=22.0)
    parser.add_argument("--feather", type=float, default=10.0)
    parser.add_argument(
        "--connected",
        action="store_true",
        help="Only remove checker pixels connected to image border (preserves interior)",
    )
    args = parser.parse_args()

    if args.sync_only:
        n = sync_to_assets(None)
        print(json.dumps({"synced": n}, ensure_ascii=False))
        return 0

    files = collect_pngs(args.file)
    stats: Counter[str] = Counter()
    processed_stems: set[str] = set()

    for src in files:
        rel = src.relative_to(ROOT) if src.is_relative_to(ROOT) else src
        dst = src  # 就地覆盖源文件
        use_connected = args.connected or src.stem in {"ui_writing_panel", "ui_writing_panel-new"}
        status = process_file(
            src,
            dst,
            dry_run=args.dry_run,
            force=args.force,
            tolerance=args.tolerance,
            feather=args.feather,
            connected=use_connected,
        )
        stats[status] += 1
        if status == "processed":
            processed_stems.add(src.stem)
            print(f"✓ {rel}")
        elif status == "would_process":
            print(f"→ {rel}")
        elif status.startswith("skip"):
            print(f"· {rel} ({status})")

    print(
        json.dumps(
            {
                "total": len(files),
                "processed": stats["processed"],
                "would_process": stats["would_process"],
                "skipped": sum(v for k, v in stats.items() if k.startswith("skip")),
                "errors": sum(v for k, v in stats.items() if k.startswith("error")),
            },
            ensure_ascii=False,
        )
    )

    if args.sync_assets and not args.dry_run:
        n = sync_to_assets(processed_stems if processed_stems else None)
        print(f"synced {n} imagesets in Assets.xcassets")

    return 0


if __name__ == "__main__":
    sys.exit(main())
