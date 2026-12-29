#!/usr/bin/env bash
# fx/dsrl/ 의 pixelfx 이펙트를 스프라이트 시트로 구워 assets/fx/ 에 넣는다.
# 사용: scripts/bake-fx.sh [이름...]   (이름을 생략하면 전부)
# 색 변형: fx/dsrl/variants.json (또는 variants-<무엇>.json, 모두 합쳐 읽는다) 에 {"새 이름": {"from": "원본 이름", "opts": {"palette": [...]}}} 를 적으면
#          원본을 그 설정으로 구워 새 이름으로 넣는다. 이름으로 원본을 주면 그 변형도 함께 굽는다.
# 여러 작업이 동시에 구워도 섞이지 않게 한 번에 하나씩 돈다 (잠금 파일)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec 9>"${TMPDIR:-/tmp}/dsrl-bake-fx.lock"
flock 9
PFX="$ROOT/.pixelfx"
[ -f "$PFX/tools/render.mjs" ] || "$ROOT/scripts/setup-pixelfx.sh"
mkdir -p "$PFX/src/fx/dsrl" "$ROOT/assets/fx"
cp "$ROOT"/fx/dsrl/*.js "$PFX/src/fx/dsrl/"
cp -r "$ROOT/fx/dsrl/lib" "$PFX/src/fx/dsrl/"
cd "$PFX"
# 원본의 meta 에 density: 2 가 있으면 시트 정보에도 적는다. 게임은 그만큼 줄여 그려 2배로 곱게 보인다 (draw.gd)
put_density() {
  local d; d="$(grep -oE 'density: *[0-9]+' "$ROOT/fx/dsrl/$1.js" | grep -oE '[0-9]+' | head -1 || true)"
  [ -n "$d" ] || return 0
  python3 - "$2" "$d" <<'PY'
import json, sys
j = json.load(open(sys.argv[1])); j["meta"]["pixelfx"]["density"] = int(sys.argv[2])
json.dump(j, open(sys.argv[1], "w"))
PY
}
names=("$@")
[ ${#names[@]} -gt 0 ] || names=($(cd "$ROOT/fx/dsrl" && ls *.js | sed 's/\.js$//'))
bake_one() {
  local n="$1"
  [ -f "$ROOT/fx/dsrl/$n.js" ] || return 0
  [ "$n" != skin-item ] || return 0   # 변형(variants-skins.json)으로만 쓰는 원본
  node tools/render.mjs "dsrl/$n" --sheet --all --zoom 3 >/dev/null
  cp "records/dsrl/$n/$n.png" "records/dsrl/$n/$n.json" "$ROOT/assets/fx/"
  put_density "$n" "$ROOT/assets/fx/$n.json"
  echo "구움: $n  (확인용 시트: $PFX/records/dsrl/$n/contact.png)"
}
bake_variant() {
  local v="$1" from="$2" opts="$3" od="$PFX/records/variants/$1"
  rm -rf "$od"; mkdir -p "$od"
  node tools/render.mjs "dsrl/$from" --sheet --all --zoom 3 --opts "$opts" --out "$od" >/dev/null
  cp "$od/dsrl/$from/$from.png" "$ROOT/assets/fx/$v.png"
  cp "$od/dsrl/$from/$from.json" "$ROOT/assets/fx/$v.json"
  put_density "$from" "$ROOT/assets/fx/$v.json"
  echo "구움(변형): $v ← $from  (확인용 시트: $od/dsrl/$from/contact.png)"
}
# 넷씩 동시에 굽는다. 하나라도 실패하면 멈춘다
pids=()
slot() { if [ ${#pids[@]} -ge 4 ]; then wait "${pids[0]}"; pids=("${pids[@]:1}"); fi; }
drain() { local q; for q in ${pids[@]+"${pids[@]}"}; do wait "$q"; done; pids=(); }
for n in "${names[@]}"; do slot; bake_one "$n" & pids+=($!); done
drain
# 색 변형: 이름으로 준 원본의 변형, 또는 이름으로 준 변형 자체
VJ="$ROOT/fx/dsrl"
if ls "$VJ"/variants*.json >/dev/null 2>&1; then
  while IFS=$'\t' read -r v from opts; do slot; bake_variant "$v" "$from" "$opts" & pids+=($!); done < <(python3 - "$VJ" "${names[@]}" <<'PY'
import json, sys, glob
vs = {}
for f in sorted(glob.glob(sys.argv[1] + "/variants*.json")): vs.update(json.load(open(f)))
want = set(sys.argv[2:])
for v, d in vs.items():
    if v.startswith("_"): continue
    if v in want or d["from"] in want:
        print(v, d["from"], json.dumps(d.get("opts", {})), sep="\t")
PY
)
  drain
fi
# 프레임의 빈 여백을 잘라 다시 담는다 (이미 자른 시트는 건너뛴다)
python3 "$ROOT/scripts/trim-fx.py"
# 빛 번짐(블룸) 그림도 다시 만든다
python3 "$ROOT/scripts/make-glow.py"
# Godot 가져오기 (새 그림의 .import). 잠금 안에서 돌려 동시에 두 번 가져오지 않는다
"${GODOT:-/opt/godot/godot}" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
