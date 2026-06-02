#!/usr/bin/env python3
"""Generate Zyra/Resources/CharacterTemplates.json from hanzi-writer-data SVG strokes."""
from __future__ import annotations

import argparse
import json
import math
import pathlib
import re
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

ROOT = pathlib.Path(__file__).resolve().parents[1]
DEFAULT_INPUT = ROOT / "Zyra" / "Resources" / "CharacterSet.json"
DEFAULT_OUTPUT = ROOT / "Zyra" / "Resources" / "CharacterTemplates.json"
DEFAULT_REPORT = ROOT / "scripts" / "generation_report.json"
CACHE_DIR = ROOT / "scripts" / "data" / "cache"
HANZI_URL = "https://raw.githubusercontent.com/chanind/hanzi-writer-data/master/data/{char}.json"


def fetch_char_data(char: str) -> dict | None:
    cache = CACHE_DIR / f"{ord(char)}.json"
    if cache.exists():
        return json.loads(cache.read_text(encoding="utf-8"))
    url = HANZI_URL.format(char=urllib.parse.quote(char))
    try:
        with urllib.request.urlopen(url, timeout=15) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        return data
    except (urllib.error.URLError, urllib.error.HTTPError, json.JSONDecodeError, TimeoutError):
        return None


def parse_path_points(path: str) -> list[tuple[float, float]]:
    nums = re.findall(r"-?\d+\.?\d*", path)
    values = [float(n) for n in nums]
    points: list[tuple[float, float]] = []
    i = 0
    while i + 1 < len(values):
        points.append((values[i], values[i + 1]))
        i += 2
    return points


def direction_deg(p0: tuple[float, float], p1: tuple[float, float]) -> float:
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    return math.degrees(math.atan2(dy, dx))


def polyline_length(pts: list[tuple[float, float]]) -> float:
    total = 0.0
    for i in range(1, len(pts)):
        dx = pts[i][0] - pts[i - 1][0]
        dy = pts[i][1] - pts[i - 1][1]
        total += math.hypot(dx, dy)
    return total


def resample_polyline(pts: list[tuple[float, float]], count: int) -> list[tuple[float, float]]:
    if len(pts) < 2 or count < 2:
        return pts
    seg_lengths: list[float] = []
    total = 0.0
    for i in range(1, len(pts)):
        dx = pts[i][0] - pts[i - 1][0]
        dy = pts[i][1] - pts[i - 1][1]
        seg = math.hypot(dx, dy)
        seg_lengths.append(seg)
        total += seg
    if total <= 1e-8:
        return [pts[0]] * count

    targets = [total * i / (count - 1) for i in range(count)]
    sampled: list[tuple[float, float]] = []
    seg_index = 0
    traversed = 0.0
    for target in targets:
        while seg_index < len(seg_lengths) and traversed + seg_lengths[seg_index] < target:
            traversed += seg_lengths[seg_index]
            seg_index += 1
        if seg_index >= len(seg_lengths):
            sampled.append(pts[-1])
            continue
        seg_len = seg_lengths[seg_index]
        if seg_len <= 1e-8:
            sampled.append(pts[seg_index])
            continue
        t = (target - traversed) / seg_len
        x0, y0 = pts[seg_index]
        x1, y1 = pts[seg_index + 1]
        sampled.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
    return sampled


def normalize_strokes_from_medians(medians: list[list[list[float]]], resample_count: int = 20) -> dict:
    stroke_pts: list[list[tuple[float, float]]] = []
    all_pts: list[tuple[float, float]] = []
    for median in medians:
        pts = [(float(p[0]), float(p[1])) for p in median if len(p) >= 2]
        if len(pts) < 2:
            continue
        resampled = resample_polyline(pts, resample_count)
        stroke_pts.append(resampled)
        all_pts.extend(resampled)
    if not all_pts:
        return {"strokes": [], "regions": [[0.1, 0.1, 0.9, 0.9]]}

    xs = [p[0] for p in all_pts]
    ys = [p[1] for p in all_pts]
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    w = max(max_x - min_x, 1.0)
    h = max(max_y - min_y, 1.0)

    def norm(p: tuple[float, float]) -> tuple[float, float]:
        return ((p[0] - min_x) / w, (p[1] - min_y) / h)

    strokes = []
    for pts in stroke_pts:
        normalized = [norm(p) for p in pts]
        start, end = normalized[0], normalized[-1]
        strokes.append(
            {
                "points": [list(p) for p in normalized],
                "expectedDirection": direction_deg(start, end),
            }
        )

    return {
        "strokes": strokes,
        "regions": [[0.08, 0.08, 0.92, 0.92]],
    }


def build_template(char: str) -> tuple[str, dict | None]:
    data = fetch_char_data(char)
    if not data:
        return char, None
    if "medians" in data and data["medians"]:
        return char, normalize_strokes_from_medians(data["medians"])
    if "strokes" in data:
        raw = [parse_path_points(s) for s in data["strokes"]]
        medians = [[list(p) for p in pts] for pts in raw if len(pts) >= 2]
        if medians:
            return char, normalize_strokes_from_medians(medians)
    return char, None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, default=DEFAULT_INPUT)
    parser.add_argument("--output", type=pathlib.Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--report", type=pathlib.Path, default=DEFAULT_REPORT)
    parser.add_argument("--workers", type=int, default=16)
    args = parser.parse_args()

    payload = json.loads(args.input.read_text(encoding="utf-8"))
    chars: list[str] = payload["characters"]
    templates: dict[str, dict] = {}
    missing: list[str] = []

    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = {pool.submit(build_template, c): c for c in chars}
        for i, fut in enumerate(as_completed(futures), 1):
            char, tpl = fut.result()
            if tpl and tpl["strokes"]:
                templates[char] = tpl
            else:
                missing.append(char)
            if i % 100 == 0:
                print(f"Progress {i}/{len(chars)}")

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(templates, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

    split_dir = args.output.parent / "CharacterTemplates"
    split_dir.mkdir(parents=True, exist_ok=True)
    manifest: list[str] = []
    for char, tpl in templates.items():
        hex_name = format(ord(char), "X")
        (split_dir / f"{hex_name}.json").write_text(
            json.dumps(tpl, ensure_ascii=False, separators=(",", ":")),
            encoding="utf-8",
        )
        manifest.append(char)
    (split_dir / "manifest.json").write_text(
        json.dumps(sorted(manifest, key=ord), ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    report = {
        "total": len(chars),
        "generated": len(templates),
        "missing": missing,
        "coverage": round(len(templates) / len(chars), 4),
    }
    args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Templates: {len(templates)}/{len(chars)} ({report['coverage']*100:.1f}%)")
    print(f"Wrote {args.output}")


if __name__ == "__main__":
    import urllib.parse  # noqa: E402

    main()
