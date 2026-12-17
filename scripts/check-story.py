#!/usr/bin/env python3
"""대사 파일 점검 (docs/STORY.md 11장).

  python3 scripts/check-story.py [캐릭터 id ...]

- JSON 이 읽히는지, 보스마다 meet/shift/defeat 가 있는지
- shift 개수가 보스 정의의 페이즈 수와 맞는지 (구역 보스 2, 니힐·균열의 코하쿠·균열의 시안·균열의 우로보로스·균열의 베드르폴니르 3)
- face 가 그 인물에게 있는 표정인지
    보스: assets/bosses/<id>-portrait-<표정>.png
    플레이어: 초상화 파일 + 캐릭터 스크립트의 face_alias
    초상화가 아직 없는 인물은 PLANNED_FACES 에 적은 표정으로 검사한다 (그림이 들어오면 그림이 기준)
- 줄 수 (meet·defeat 4~14, shift 하나에 1~4. 사이에 따른 권장 폭은 docs/STORY.md 11.1)
- 긴 줄 (60자 넘음), 반복되는 여는 말("어머")
- 아스모 검열: ㅁ 바로 앞에 글자가 붙어 있으면 경고 (가린 낱말은 통째로 ㅁ)
문제가 있으면 끝에 개수를 출력하고 1 로 끝난다.
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORY = os.path.join(ROOT, "game/content/story")

# 초상화가 들어오기 전에 대사를 먼저 쓴 인물의 예정 표정. 초상화 파일이 하나라도 생기면 쓰지 않는다.
PLANNED_FACES = {
    "ouroboros_rift": {"base", "cold", "laugh"},  # 균열의 우로보로스 (보스)
    "ouroboros": {"base", "smile", "serious", "yawn"},  # 우로보로스 (플레이어)
    "vedrfolnir_rift": {"base", "cold", "weary", "sorrow"},  # 균열의 베드르폴니르 (보스)
    "mumyeong": {"base", "smile", "serious", "wry"},  # 무명객 (플레이어)
}


def boss_faces(bid):
    out = set()
    for f in glob.glob(os.path.join(ROOT, "assets/bosses", bid + "-portrait-*.png")):
        out.add(os.path.basename(f)[len(bid) + 10:-4])
    return out or set(PLANNED_FACES.get(bid, ()))


def char_script(cid):
    for name in (cid + ".gd", cid + "_p.gd"):
        p = os.path.join(ROOT, "game/content", name)
        if os.path.exists(p):
            return open(p, encoding="utf-8").read()
    return ""


def me_faces(cid):
    src = char_script(cid)
    m = re.search(r'var asset := "([^"]+)"', src)
    asset = m.group(1) if m else cid
    out = set()
    drawn = False
    # 캐릭터 id 이름의 초상화도 본다 (스크립트의 asset 이 아직 임시값일 때)
    for name in {asset, cid}:
        for d in ("assets/characters", "assets/bosses"):
            for f in glob.glob(os.path.join(ROOT, d, name + "-portrait*.png")):
                b = os.path.basename(f)[:-4]
                face = b[len(name) + len("-portrait"):].lstrip("-")
                out.add(face or "base")
                drawn = True
    m = re.search(r"var face_alias := \{([^}]*)\}", src, re.S)
    if m:
        out |= set(re.findall(r'"(\w+)"\s*:', m.group(1)))
    # 초상화가 아직 없으면 예정 표정을 더한다 (스크립트에 face_alias 만 먼저 들어온 경우에도)
    if not drawn:
        out |= set(PLANNED_FACES.get(cid, ()))
    return out


def phases():
    """보스 id → shift 개수. 니힐·히든 보스는 3, 나머지는 2."""
    return {"nihil": 3, "kohaku_rift": 3, "cyan_rift": 3, "ouroboros_rift": 3, "vedrfolnir_rift": 3}


def main():
    want = sys.argv[1:]
    bad = 0
    warn = 0
    files = sorted(glob.glob(os.path.join(STORY, "*.json")))
    for path in files:
        cid = os.path.basename(path)[:-5]
        if cid == "voices" or (want and cid not in want):
            continue
        try:
            doc = json.load(open(path, encoding="utf-8"))
        except Exception as e:
            print(f"[{cid}] JSON 오류: {e}")
            bad += 1
            continue
        mf = me_faces(cid)
        opens = {}
        for bid, sc in doc.items():
            if bid.startswith("_"):
                continue
            bf = boss_faces(bid)
            need = phases().get(bid, 2)
            if len(sc.get("shift", [])) != need:
                print(f"[{cid}/{bid}] shift {len(sc.get('shift', []))}개 (필요 {need})")
                bad += 1
            parts = [("meet", sc.get("meet", []))] + [(f"shift{i+1}", s) for i, s in enumerate(sc.get("shift", []))] + [("defeat", sc.get("defeat", []))]
            for name, lines in parts:
                lo, hi = (1, 4) if name.startswith("shift") else (4, 14)
                if not lo <= len(lines) <= hi:
                    print(f"[{cid}/{bid}/{name}] 줄 수 {len(lines)} (권장 {lo}~{hi})")
                    warn += 1
                for i, l in enumerate(lines):
                    who, face, text = l.get("who"), l.get("face"), l.get("text", "")
                    if who not in ("me", "boss"):
                        print(f"[{cid}/{bid}/{name}#{i+1}] who 가 이상함: {who}")
                        bad += 1
                    ok = mf if who == "me" else bf
                    if face not in ok:
                        print(f"[{cid}/{bid}/{name}#{i+1}] 없는 표정 {who}:{face} (있는 것: {', '.join(sorted(ok))})")
                        bad += 1
                    if len(text) > 60:
                        print(f"[{cid}/{bid}/{name}#{i+1}] 긴 줄 {len(text)}자: {text}")
                        warn += 1
                    if re.search(r"[가-힣]ㅁ", text):
                        print(f"[{cid}/{bid}/{name}#{i+1}] 검열 ㅁ 이 낱말에 섞임: {text}")
                        warn += 1
                    if i == 0 and name == "meet" and who == "boss":
                        w = text.split()[0] if text.split() else ""
                        opens[w] = opens.get(w, 0) + 1
        for w, n in opens.items():
            if n > 3 and w:
                print(f"[{cid}] 보스 첫마디가 '{w}'로 시작하는 장면 {n}개")
                warn += 1
        for wid, z in doc.get("_zones", {}).items():
            if z.get("face") not in mf:
                print(f"[{cid}/_zones/{wid}] 없는 표정 {z.get('face')}")
                bad += 1
    print(f"오류 {bad}, 경고 {warn}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
