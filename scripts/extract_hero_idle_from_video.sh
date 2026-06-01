#!/usr/bin/env bash
# 角色 idle 视频 → 透明 PNG → Assets.xcassets（边缘连通抠图，支持黑底/绿幕）
#
# 用法:
#   ./scripts/extract_hero_idle_from_video.sh docs/mvp_assets/hero_idle_new.mp4 12 auto hero_idle
#   ./scripts/extract_hero_idle_from_video.sh docs/mvp_assets/boss_idle.mp4 12 auto boss_idle
#
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VIDEO="${1:?请传入视频路径，如 docs/mvp_assets/boss_idle.mp4}"
FRAME_COUNT="${2:-12}"
BG_MODE="${3:-auto}"
PREFIX="${4:-hero_idle}"
PYTHON="${ROOT}/.venv-veo/bin/python"
SCRIPT="${ROOT}/scripts/extract_hero_idle_frames.py"

if [[ ! -x "$PYTHON" ]]; then
  echo "缺少 .venv-veo，正在创建…" >&2
  python3 -m venv "${ROOT}/.venv-veo"
  "${ROOT}/.venv-veo/bin/pip" install -q numpy pillow
  PYTHON="${ROOT}/.venv-veo/bin/python"
fi

exec "$PYTHON" "$SCRIPT" "$VIDEO" --frames "$FRAME_COUNT" --bg "$BG_MODE" --prefix "$PREFIX"
