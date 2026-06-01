#!/usr/bin/env bash
# 从 CC0 源下载并转换音频（需网络 + ffmpeg）
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP=/tmp/zyra-audio-import
AUDIO="$ROOT/Zyra/Resources/Audio"
mkdir -p "$TMP" "$AUDIO"

echo "→ 下载 Kenney RPG SFX (CC0)..."
curl -L --fail -o "$TMP/RPGsounds_Kenney.zip" \
  "https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip"
unzip -q -o "$TMP/RPGsounds_Kenney.zip" -d "$TMP"

echo "→ 下载战斗 BGM (CC0)..."
curl -L --fail -o "$TMP/jrpg_battle_loop.mp3" \
  "https://opengameart.org/sites/default/files/jrpg_battle_loop.mp3"

convert() { ffmpeg -y -loglevel error -i "$1" -c:a aac -b:a 128k "$2"; }

cp "$TMP/jrpg_battle_loop.mp3" "$AUDIO/bgm_battle.mp3"
OGG="$TMP/OGG"
convert "$OGG/knifeSlice2.ogg" "$AUDIO/sfx_slash.m4a"
convert "$OGG/chop.ogg" "$AUDIO/sfx_hit.m4a"
convert "$OGG/metalPot3.ogg" "$AUDIO/sfx_critical.m4a"
convert "$OGG/drawKnife1.ogg" "$AUDIO/sfx_fireball.m4a"
convert "$OGG/metalClick.ogg" "$AUDIO/sfx_impact.m4a"
convert "$OGG/doorClose_2.ogg" "$AUDIO/sfx_miss.m4a"
convert "$OGG/handleCoins.ogg" "$AUDIO/sfx_victory.m4a"
convert "$OGG/doorClose_4.ogg" "$AUDIO/sfx_defeat.m4a"
convert "$OGG/beltHandle1.ogg" "$AUDIO/sfx_button.m4a"
convert "$OGG/bookPlace1.ogg" "$AUDIO/sfx_submit.m4a"
convert "$OGG/metalLatch.ogg" "$AUDIO/sfx_combo.m4a"
convert "$OGG/knifeSlice.ogg" "$AUDIO/sfx_super.m4a"

python3 "$ROOT/scripts/add_audio_to_xcode.py" 2>/dev/null || true
echo "✅ 音频已写入 $AUDIO"
