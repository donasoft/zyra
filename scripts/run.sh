#!/usr/bin/env bash
# 一键：构建 Zyra → 安装/启动到已连接的 iPad
# iOS 15 真机需 ios-deploy；若无则自动用 Xcode ⌘R 启动
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCHEME="Zyra"
BUNDLE_ID="com.zyra.fight"
PROJECT="$ROOT/Zyra.xcodeproj"
DEVICE_ID="${ZYRA_DEVICE_ID:-}"

cd "$ROOT"

pick_device() {
  if [[ -n "$DEVICE_ID" ]]; then
    echo "$DEVICE_ID"
    return
  fi
  xcrun xcdevice list 2>/dev/null | python3 -c "
import json, sys
devices = json.load(sys.stdin)
for d in devices:
    if d.get('simulator'): continue
    if d.get('platform') != 'com.apple.platform.iphoneos': continue
    if not d.get('available'): continue
    sys.stderr.write(f\"  ({d.get('name','?')}, iOS {d.get('operatingSystemVersion','?')})\n\")
    print(d['identifier'])
    break
else:
    sys.exit(1)
"
}

echo "🔍 查找已连接设备..."
DEVICE="$(pick_device)" || {
  echo "❌ 未找到可用真机。请确认："
  echo "   • 数据线已插好（建议原装或 MFi 线）"
  echo "   • iPad 已解锁，并点了「信任此电脑」"
  echo "   • Xcode → Window → Devices and Simulators 里能看到设备"
  exit 1
}

echo "📱 设备 UDID: $DEVICE"
echo "🔨 构建中（Debug / iphoneos）..."
if ! xcodebuild \
  -scheme "$SCHEME" \
  -destination "id=$DEVICE" \
  -configuration Debug \
  -allowProvisioningUpdates \
  build 2>&1 | tee /tmp/zyra-build.log | grep -E 'error:|warning:.*Zyra|BUILD SUCCEEDED|BUILD FAILED|\*\* BUILD'; then
  if ! grep -q 'BUILD SUCCEEDED' /tmp/zyra-build.log; then
    echo "❌ 构建失败，完整日志: /tmp/zyra-build.log"
    exit 1
  fi
fi

APP="$(find ~/Library/Developer/Xcode/DerivedData/Zyra-*/Build/Products/Debug-iphoneos/Zyra.app -maxdepth 0 2>/dev/null | head -1)"
if [[ ! -d "$APP" ]]; then
  echo "❌ 找不到 Zyra.app"
  exit 1
fi
echo "✅ 构建完成: $APP"

# 优先：ios-deploy（iOS 15 真机 CLI 安装唯一可靠方案）
IOS_DEPLOY=""
for candidate in ios-deploy "$ROOT/scripts/ios-deploy" /tmp/ios-deploy-build/build/Release/ios-deploy; do
  if [[ -x "$candidate" ]] || command -v "$candidate" >/dev/null 2>&1; then
    IOS_DEPLOY="$(command -v "$candidate" 2>/dev/null || echo "$candidate")"
    break
  fi
done

if [[ -n "$IOS_DEPLOY" ]]; then
  echo "📦 安装并启动（ios-deploy）..."
  "$IOS_DEPLOY" --id "$DEVICE" --bundle "$APP" --justlaunch --no-wifi
  echo "🎮 已在 iPad 上启动「字斗」"
  exit 0
fi

# 备选：触发 Xcode Run（等同你手动点 Run，但跳过重新编译）
echo ""
echo "ℹ️  未安装 ios-deploy（Homebrew 镜像异常时常见）。"
echo "   改用 Xcode ⌘R 安装并启动…"
echo "   （首次需在 Xcode 里选好 已连接的 iPad 作为运行目标）"
echo ""

osascript <<EOF
tell application "Xcode"
    activate
    open POSIX file "$PROJECT"
    delay 2
end tell
tell application "System Events"
    tell process "Xcode"
        keystroke "r" using command down
    end tell
end tell
EOF

echo "🎮 已发送 ⌘R 到 Xcode。若未启动，请在 Xcode 顶部确认目标设备为 已连接的 iPad 后再 Run。"
