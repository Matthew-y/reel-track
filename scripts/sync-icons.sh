#!/usr/bin/env bash
# 从 shared/assets/app-icon/ 生成两个 App 各平台的图标。
#
#   ./scripts/sync-icons.sh         生成并写回仓库
#   ./scripts/sync-icons.sh check   只校验，不一致则退出码 1
#
# 只依赖 macOS 自带的 sips；其他平台直接跳过（图标生成物已提交在仓库里）。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/shared/assets/app-icon"
MODE="${1:-write}"

if ! command -v sips >/dev/null 2>&1; then
  echo "跳过：没有 sips（本脚本只在 macOS 上生成图标）"
  exit 0
fi

LIGHT="$SRC/icon-light-1024.png"
DARK="$SRC/icon-dark-1024.png"
for f in "$LIGHT" "$DARK"; do
  [ -f "$f" ] || { echo "缺少源文件：$f"; exit 1; }
done

OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT

resize() { # resize <源图> <边长> <目标相对路径>
  mkdir -p "$OUT/$(dirname "$3")"
  sips -z "$2" "$2" "$1" --out "$OUT/$3" >/dev/null 2>&1
}

copy() { # copy <源图> <目标相对路径>
  mkdir -p "$OUT/$(dirname "$2")"
  cp "$1" "$OUT/$2"
}

# ── iOS：iOS 18 单尺寸（1024）+ dark 变体，两个 App 同格式 ──────────────
for app in \
  "apps/swift-ios/ReelTrack/Assets.xcassets/AppIcon.appiconset" \
  "apps/flutter/ios/Runner/Assets.xcassets/AppIcon.appiconset"; do
  copy "$LIGHT" "$app/icon-light-1024.png"
  copy "$DARK" "$app/icon-dark-1024.png"
done

# ── macOS：16/32/64/128/256/512/1024（对应 1x 与 2x） ────────────────────
MACOS="apps/flutter/macos/Runner/Assets.xcassets/AppIcon.appiconset"
for n in 16 32 64 128 256 512 1024; do
  resize "$LIGHT" "$n" "$MACOS/app_icon_$n.png"
done

# ── Android：mipmap 五档密度 ────────────────────────────────────────────
ANDROID="apps/flutter/android/app/src/main/res"
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  resize "$LIGHT" "${pair##*:}" "$ANDROID/mipmap-${pair%%:*}/ic_launcher.png"
done

# ── 写回或校验 ──────────────────────────────────────────────────────────
if [ "$MODE" = "check" ]; then
  fail=0
  while IFS= read -r generated; do
    rel="${generated#"$OUT"/}"
    if [ ! -f "$ROOT/$rel" ]; then
      echo "缺失：$rel"
      fail=1
      continue
    fi
    if [ "$(md5 -q "$generated")" != "$(md5 -q "$ROOT/$rel")" ]; then
      echo "不一致：$rel"
      fail=1
    fi
  done < <(find "$OUT" -type f)
  if [ "$fail" -ne 0 ]; then
    echo "图标与 shared/assets/app-icon 不一致，跑一次 ./scripts/sync-icons.sh 修复"
    exit 1
  fi
  echo "图标一致：$(find "$OUT" -type f | wc -l | tr -d ' ') 个文件"
  exit 0
fi

count=0
while IFS= read -r generated; do
  rel="${generated#"$OUT"/}"
  mkdir -p "$ROOT/$(dirname "$rel")"
  cp "$generated" "$ROOT/$rel"
  count=$((count + 1))
done < <(find "$OUT" -type f)
echo "已生成 $count 个图标文件"
