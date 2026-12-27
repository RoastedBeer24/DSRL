#!/usr/bin/env bash
# fx/bg/ 의 구역 배경 지도를 구워 assets/bg/<구역>-a.png(들어설 때), -b.png(중간보스 뒤)로 넣는다. pixelfx core 를 쓴다.
# 구역 보스 맵은 boss-<보스 id> → assets/bg/boss-<보스 id>-a.png. 히든 구역과 보스 맵은 시간대가 하나(-a)뿐이다.
# 사용: scripts/bake-bg.sh [구역 또는 boss-<보스 id>...]   (이름을 생략하면 전부)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PFX="$ROOT/.pixelfx"
[ -d "$PFX/src/core" ] || "$ROOT/scripts/setup-pixelfx.sh"
mkdir -p "$PFX/src/bg" "$ROOT/assets/bg"
cp -r "$ROOT"/fx/bg/. "$PFX/src/bg/"
ALL=(youkai fantasy scifi temple clockwork underworld desert dokkaebi aurora dragon library forest rift rift_youkai rift_scifi rift_dragon rift_forest high_shelf desire_sky wakamo_garden
  boss-kuroha boss-tsuzura boss-noel boss-mirabel boss-fa00 boss-cyan boss-lyra boss-scarlet boss-elise boss-rivetta boss-valerie boss-shiori boss-enju boss-nefer boss-maite boss-hongran boss-meari boss-bulgasari boss-sigri boss-skadi boss-loki boss-igna boss-aurelia boss-kriemhild boss-astrea boss-asmo boss-silva boss-melissa)
zones=("$@"); [ ${#zones[@]} -gt 0 ] || zones=("${ALL[@]}")
one() {
  local t; t="$(mktemp -d)"
  node "$PFX/src/bg/bake.mjs" "$1" "$2" "$t/o.png"
  [ -f "$t/o.png" ] && python3 - "$t/o.png" "$ROOT/assets/bg/$1-$2.png" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1])
if "/boss-" in sys.argv[2]:   # 보스 맵은 작은 불빛·독 같은 드문 색이 뭉개지지 않게 색을 넉넉히
    im = im.convert("RGB").quantize(255, method=Image.Quantize.MAXCOVERAGE, kmeans=4, dither=Image.Dither.NONE)
else:
    im = im.quantize(128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
im.save(sys.argv[2], optimize=True)
PY
  rm -rf "$t"
}
pids=(); fail=0
for z in "${zones[@]}"; do for s in a b; do
  [[ $z == boss-* && $s == b ]] && continue
  if [ ${#pids[@]} -ge 4 ]; then wait "${pids[0]}" || fail=1; pids=("${pids[@]:1}"); fi
  one "$z" "$s" & pids+=($!)
done; done
for p in "${pids[@]}"; do wait "$p" || fail=1; done
exit $fail
