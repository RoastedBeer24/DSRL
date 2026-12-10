#!/usr/bin/env bash
# fx/dsrl/ 의 pixelfx 이펙트를 스프라이트 시트로 구워 assets/fx/ 에 넣는다.
# 사용: scripts/bake-fx.sh [이름...]   (이름을 생략하면 전부)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PFX="$ROOT/.pixelfx"
[ -f "$PFX/tools/render.mjs" ] || "$ROOT/scripts/setup-pixelfx.sh"
mkdir -p "$PFX/src/fx/dsrl" "$ROOT/assets/fx"
cp "$ROOT"/fx/dsrl/*.js "$PFX/src/fx/dsrl/"
cd "$PFX"
names=("$@")
[ ${#names[@]} -gt 0 ] || names=($(cd "$ROOT/fx/dsrl" && ls *.js | sed 's/\.js$//'))
for n in "${names[@]}"; do
  node tools/render.mjs "dsrl/$n" --sheet --all --zoom 3 >/dev/null
  cp "records/dsrl/$n/$n.png" "records/dsrl/$n/$n.json" "$ROOT/assets/fx/"
  echo "구움: $n  (확인용 시트: $PFX/records/dsrl/$n/contact.png)"
done
# 빛 번짐(블룸) 그림도 다시 만든다
python3 "$ROOT/scripts/make-glow.py"
