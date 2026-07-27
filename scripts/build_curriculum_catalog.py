#!/usr/bin/env python3
"""Build Zyra/Resources/CurriculumCatalog.json from 统编版教材字表."""
from __future__ import annotations

import argparse
import json
import pathlib
import re
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCES = ROOT / "scripts" / "curriculum_sources"
OUT = ROOT / "Zyra" / "Resources" / "CurriculumCatalog.json"
REPORT = ROOT / "scripts" / "curriculum_report.json"
CHARACTER_SET = ROOT / "Zyra" / "Resources" / "CharacterSet.json"
MANIFEST = ROOT / "Zyra" / "Resources" / "CharacterTemplates" / "manifest.json"

WRITING_URL = (
    "https://cdn.jsdelivr.net/gh/zispace/hanzi-chars-ext@main/"
    "%E5%9C%B0%E5%8C%BA%E5%AD%97%E8%A1%A8/"
    "%E4%B8%AD%E5%9B%BD%E5%A4%A7%E9%99%86%E4%BA%BA%E6%B0%91%E6%95%99%E8%82%B2%E5%87%BA%E7%89%88%E7%A4%BE"
    "%E3%80%8A%E4%B9%89%E5%8A%A1%E6%95%99%E8%82%B2%E6%95%99%E7%A7%91%E4%B9%A6%C2%B7%E8%AF%AD%E6%96%87"
    "%E3%80%8B%EF%BC%88%E7%BB%9F%E7%BC%96%E7%89%88%EF%BC%89%E5%86%99%E5%AD%97%E8%A1%A8.txt"
)
RECOGNITION_URL = (
    "https://cdn.jsdelivr.net/gh/zispace/hanzi-chars-ext@main/"
    "%E5%9C%B0%E5%8C%BA%E5%AD%97%E8%A1%A8/"
    "%E4%B8%AD%E5%9B%BD%E5%A4%A7%E9%99%86%E4%BA%BA%E6%B0%91%E6%95%99%E8%82%B2%E5%87%BA%E7%89%88%E7%A4%BE"
    "%E3%80%8A%E4%B9%89%E5%8A%A1%E6%95%99%E8%82%B2%E6%95%99%E7%A7%91%E4%B9%A6%C2%B7%E8%AF%AD%E6%96%87"
    "%E3%80%8B%EF%BC%88%E7%BB%9F%E7%BC%96%E7%89%88%EF%BC%89%E8%AF%86%E5%AD%97%E8%A1%A8.txt"
)

GRADE_CN = {"一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6}
SEM_CN = {"上": 1, "下": 2}
SECTION_RE = re.compile(
    r"##\s*([一二三四五六])年级([上下]).*?共\s*(\d+)\s*字"
)
ALT_SECTION_RE = re.compile(
    r"##\s*([一二三四五六])级年([上下]).*?共\s*(\d+)\s*字"
)
CJK_RE = re.compile(r"^[\u4e00-\u9fff]$")


def fetch_or_read(name: str, url: str) -> str:
    path = SOURCES / name
    if path.exists():
        return path.read_text(encoding="utf-8")
    SOURCES.mkdir(parents=True, exist_ok=True)
    print(f"Downloading {name} …")
    req = urllib.request.Request(url, headers={"User-Agent": "Zyra-build/1.0"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        text = resp.read().decode("utf-8")
    path.write_text(text, encoding="utf-8")
    return text


def parse_char_line(line: str) -> str | None:
    line = line.strip()
    if not line or line.startswith("#"):
        return None
    char = line.replace("※", "").strip()
    if len(char) == 1 and CJK_RE.match(char):
        return char
    return None


def extract_all_characters(text: str) -> list[str]:
    chars: list[str] = []
    for raw in text.splitlines():
        ch = parse_char_line(raw)
        if ch:
            chars.append(ch)
    return chars


def parse_section_headers(text: str) -> list[tuple[int, int, int]]:
    headers: list[tuple[int, int, int]] = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line.startswith("##"):
            continue
        m = SECTION_RE.search(line) or ALT_SECTION_RE.search(line)
        if not m:
            continue
        grade = GRADE_CN[m.group(1)]
        semester = SEM_CN[m.group(2)]
        expected = int(m.group(3))
        headers.append((grade, semester, expected))
    return headers


def parse_sections(text: str) -> list[dict]:
    headers = parse_section_headers(text)
    chars = extract_all_characters(text)
    if not headers:
        raise ValueError("No section headers found")

    expected_total = sum(count for _, _, count in headers)
    remainder = chars[expected_total:]
    if remainder:
        # 识字表源文件仅标注到五年级下，剩余字归入六年级上下册（按写字表 180/120 比例切分）。
        g6s1 = min(180, max(0, len(remainder) - 120))
        g6s2 = len(remainder) - g6s1
        if g6s1:
            headers.append((6, 1, g6s1))
        if g6s2:
            headers.append((6, 2, g6s2))

    sections: list[dict] = []
    index = 0
    for grade, semester, count in headers:
        chunk = chars[index : index + count]
        index += count
        sections.append(
            {
                "grade": grade,
                "semester": semester,
                "expected_count": count,
                "characters": chunk,
            }
        )

    if index != len(chars):
        raise ValueError(
            f"Character count mismatch: consumed {index}, total {len(chars)}"
        )
    return sections


def dedupe_preserve(items: list[str]) -> list[str]:
    seen: set[str] = set()
    out: list[str] = []
    for c in items:
        if c not in seen:
            seen.add(c)
            out.append(c)
    return out


def list_id(grade: int, semester: int, list_type: str) -> str:
    return f"g{grade}s{semester}_{list_type}"


def list_label(grade: int, semester: int, list_type: str) -> str:
    sem = "上册" if semester == 1 else "下册"
    kind = "写字表" if list_type == "writing" else "识字表"
    cn = "一二三四五六"[grade - 1]
    return f"{cn}年级{sem}·{kind}"


def build_lists(sections: list[dict], list_type: str) -> list[dict]:
    lists: list[dict] = []
    for sec in sections:
        grade = sec["grade"]
        semester = sec["semester"]
        chars = dedupe_preserve(sec["characters"])
        lists.append(
            {
                "id": list_id(grade, semester, list_type),
                "grade": grade,
                "semester": semester,
                "listType": list_type,
                "label": list_label(grade, semester, list_type),
                "characters": chars,
            }
        )
    return lists


def load_set1300() -> set[str]:
    payload = json.loads(CHARACTER_SET.read_text(encoding="utf-8"))
    return set(payload["characters"])


def load_manifest() -> set[str]:
    if not MANIFEST.exists():
        return set()
    return set(json.loads(MANIFEST.read_text(encoding="utf-8")))


def coverage_report(lists: list[dict], set1300: set[str], manifest: set[str]) -> list[dict]:
    rows: list[dict] = []
    for item in lists:
        chars = item["characters"]
        in_set = [c for c in chars if c in set1300]
        in_manifest = [c for c in in_set if c in manifest] if manifest else in_set
        rows.append(
            {
                "id": item["id"],
                "label": item["label"],
                "total": len(chars),
                "in_character_set_1300": len(in_set),
                "with_stroke_template": len(in_manifest),
                "missing_from_1300": sorted(set(chars) - set1300),
                "missing_template": sorted(set(in_set) - manifest) if manifest else [],
            }
        )
    return rows


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--force-fetch", action="store_true", help="Re-download source txt files")
    args = parser.parse_args()

    if args.force_fetch:
        for name in ("writing.txt", "recognition.txt"):
            p = SOURCES / name
            if p.exists():
                p.unlink()

    writing_text = fetch_or_read("writing.txt", WRITING_URL)
    recognition_text = fetch_or_read("recognition.txt", RECOGNITION_URL)

    writing_sections = parse_sections(writing_text)
    recognition_sections = parse_sections(recognition_text)

    if len(writing_sections) != 12:
        raise SystemExit(f"Expected 12 writing sections, got {len(writing_sections)}")
    if len(recognition_sections) != 12:
        raise SystemExit(f"Expected 12 recognition sections, got {len(recognition_sections)}")

    lists = build_lists(writing_sections, "writing") + build_lists(
        recognition_sections, "recognition"
    )

    catalog = {
        "version": 1,
        "publisher": "人民教育出版社·统编版",
        "editionNote": "2016-2019审定（现行主流人教版/统编教材）",
        "source": "zispace/hanzi-chars-ext 统编版写字表/识字表",
        "lists": lists,
    }

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    set1300 = load_set1300()
    manifest = load_manifest()
    report = {
        "lists": coverage_report(lists, set1300, manifest),
        "generated": str(OUT.relative_to(ROOT)),
    }
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    g4 = next(r for r in report["lists"] if r["id"] == "g4s1_writing")
    print(f"Wrote {OUT} ({len(lists)} lists)")
    print(f"四年级上册·写字表: {g4['total']} 字, 可练(有模板) {g4['with_stroke_template']}/{g4['total']}")
    print(f"Report: {REPORT}")


if __name__ == "__main__":
    main()
