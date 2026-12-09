#!/usr/bin/env bash
# pixelfx 체크아웃을 .pixelfx/ 에 준비한다. 이미 있으면 건너뛴다.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/.pixelfx"
trap '[ -d "$DEST" ] && touch "$DEST/.gdignore"' EXIT   # Godot 이 이 폴더를 훑지 않게
if [ -f "$DEST/tools/render.mjs" ]; then
  echo "pixelfx: 이미 준비됨 ($DEST)"
  exit 0
fi
git clone --depth 1 https://github.com/patch-gg/pixelfx "$DEST" >/dev/null 2>&1 \
  && echo "pixelfx: 준비 완료 ($DEST)" \
  || echo "pixelfx: 받기 실패 — 네트워크 설정을 확인하세요"
