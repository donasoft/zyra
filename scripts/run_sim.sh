#!/usr/bin/env bash
# 一键：构建 Zyra → 在 iPad 模拟器安装并启动
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCHEME="Zyra"
BUNDLE_ID="com.zyra.fight"
# 默认 iPad mini 模拟器；可用 ZYRA_SIM_ID 覆盖
DEFAULT_SIM="6FA1735E-076F-4657-ACAF-C9F470903005"
SIM_ID="${ZYRA_SIM_ID:-$DEFAULT_SIM}"

cd "$ROOT"

echo "📱 模拟器: $SIM_ID"
xcrun simctl boot "$SIM_ID" 2>/dev/null || true
open -a Simulator

echo "🔨 构建中（Debug / iphonesimulator）..."
xcodebuild \
  -scheme "$SCHEME" \
  -destination "id=$SIM_ID" \
  -configuration Debug \
  build 2>&1 | tee /tmp/zyra-sim-build.log | grep -E 'error:|BUILD SUCCEEDED|BUILD FAILED|\*\* BUILD' || true

if ! grep -q 'BUILD SUCCEEDED' /tmp/zyra-sim-build.log; then
  echo "❌ 构建失败，完整日志: /tmp/zyra-sim-build.log"
  exit 1
fi

APP="$(find ~/Library/Developer/Xcode/DerivedData/Zyra-*/Build/Products/Debug-iphonesimulator/Zyra.app -maxdepth 0 2>/dev/null | head -1)"
if [[ ! -d "$APP" ]]; then
  echo "❌ 找不到 Zyra.app"
  exit 1
fi

echo "📦 安装并启动..."
xcrun simctl install "$SIM_ID" "$APP"
xcrun simctl launch "$SIM_ID" "$BUNDLE_ID"
echo "🎮 已在 iPad 模拟器启动「字斗」"
