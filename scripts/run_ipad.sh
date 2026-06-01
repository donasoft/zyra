#!/usr/bin/env bash
# 一键构建 + 安装 + 启动 Zyra 到 iPad 真机（iOS 15 兼容）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCHEME="Zyra"
BUNDLE_ID="com.zyra.fight"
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
    print(d['identifier'])
    break
"
}

DEVICE="$(pick_device)"
if [[ -z "$DEVICE" ]]; then
  echo "❌ 未找到已连接且可用的 iPad/iPhone。"
  echo "   请确认：数据线插好、iPad 已解锁、点过「信任此电脑」。"
  exit 1
fi

echo "📱 目标设备: $DEVICE"
echo "🔨 构建中..."
xcodebuild \
  -scheme "$SCHEME" \
  -destination "id=$DEVICE" \
  -configuration Debug \
  -allowProvisioningUpdates \
  build 2>&1 | tail -5

APP="$(find ~/Library/Developer/Xcode/DerivedData/Zyra-*/Build/Products/Debug-iphoneos/Zyra.app -maxdepth 0 2>/dev/null | head -1)"
if [[ ! -d "$APP" ]]; then
  echo "❌ 找不到 Zyra.app，构建可能失败。"
  exit 1
fi

if ! command -v ios-deploy >/dev/null; then
  echo ""
  echo "⚠️  需要 ios-deploy 才能把 App 装到 iOS 15 真机（devicectl 不支持 iOS 15）。"
  echo "   请先运行一次："
  echo "     brew install ios-deploy"
  echo ""
  echo "   构建已完成，App 路径："
  echo "     $APP"
  exit 2
fi

echo "📦 安装并启动..."
ios-deploy --id "$DEVICE" --bundle "$APP" --justlaunch --no-wifi
