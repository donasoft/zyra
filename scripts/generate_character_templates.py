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


def normalize_strokes(raw_strokes: list[str]) -> dict:
    all_pts: list[tuple[float, float]] = []
    stroke_pts: list[list[tuple[float, float]]] = []
    for s in raw_strokes:
        pts = parse_path_points(s)
        if len(pts) < 2:
            continue
        stroke_pts.append(pts)
        all_pts.extend(pts)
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
        start = norm(pts[0])
        end_raw = max(pts, key=lambda p: (p[0] - pts[0][0]) ** 2 + (p[1] - pts[0][1]) ** 2)
        end = norm(end_raw)
        mid = norm(pts[len(pts) // 2]) if len(pts) > 2 else None
        entry = {
            "points": [list(start), list(end)],
            "expectedDirection": direction_deg(start, end),
        }
        if mid:
            entry["points"].insert(1, list(mid))
        strokes.append(entry)

    return {
        "strokes": strokes,
        "regions": [[0.08, 0.08, 0.92, 0.92]],
    }


def build_template(char: str) -> tuple[str, dict | None]:
    data = fetch_char_data(char)
    if not data or "strokes" not in data:
        return char, None
    return char, normalize_strokes(data["strokes"])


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
    args.output.write_text(json.dumps(templates, ensure_ascii=False, indent=2), encoding="utf-8")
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
