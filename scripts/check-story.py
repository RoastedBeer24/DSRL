#!/usr/bin/env python3
"""대사 파일 점검 (docs/STORY.md 11장).

  python3 scripts/check-story.py [캐릭터 id ...]

- JSON 이 읽히는지, 보스마다 meet/shift/defeat 가 있는지
- shift 개수가 보스 정의의 페이즈 수와 맞는지 (구역 보스 2, 니힐·균열의 코하쿠·균열의 시안·균열의 우로보로스·균열의 베드르폴니르·시페르비아·와카모·파순 3)
- 보스 러시 전용 구역(story-ids.json 의 "rush": true, 와카모의 뜰)은 구역 입장 대화(_zones)를 두지 않는다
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


IDS = json.load(open(os.path.join(ROOT, "scripts/story-ids.json"), encoding="utf-8"))
MIDS = {m[0] for z in IDS["zones"].values() for m in z["mids"]}
BOSSES = {b[0] for z in IDS["zones"].values() for b in z["bosses"]}
PEOPLE = MIDS | BOSSES | set(IDS["chars"])     # 입장 대화·후일담에 나올 수 있는 인물
ZONES = {k for k, z in IDS["zones"].items() if not z.get("rush")}   # 입장 대화가 있는 구역 (러시 전용 구역은 뺀다)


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


# 숫자 표기 (STORY 10.0.1): 10 이상은 아라비아 숫자, 날짜는 3일부터
NUM = re.compile(r"(?<![가-힣0-9])(?:(?:스물|스무|서른|마흔|예순|일흔|여든|아흔)(?:하나|한|두|둘|세|셋|네|넷|다섯|여섯|일곱|여덟|아홉|이틀|하루|사흘|나흘)?(?:째|번|명|장|[^가-힣]|[은는이가을를의에도만쯤]|$)"
                 r"|열(?:하나|한|두|둘|세|셋|네|넷|다섯|여섯|일곱|여덟|아홉|하루|이틀)(?![가-힣]{2})|(?:사흘|나흘|닷새|엿새|이레|여드레|아흐레|열흘)"
                 r"|(?:열|[이삼사오육칠팔구]?[십백천]|[일이삼사오육칠팔구]만) (?:번|명|장|개|년|살|분|시간|초|권|걸음|닢|대|통|퍼센트|미터|도)(?![가-힣]{3})|[이삼사오육칠팔구][십백천][일이삼사오육칠팔구십]|(?:수십|수백|수천|몇백|몇십) )")
# 쓰지 않기로 한 말 (사용자 확정). 대사에 나오면 경고
BANNED = [(None, re.compile(r"망토 깃|봉인문|자장가|낭독"), "뺀 소재"),
          ("turtle", re.compile(r"(구먼|구만|일세|하게|게나|네그려|누)[.?!~,]|(구먼|구만|일세|게나|네그려)$"), "거북 노인 말투"),
          ("mirabel", re.compile(r"후배|선배|언니|동생"), "미라벨은 셀레스의 친모")]


def phases():
    """보스 id → shift 개수. 니힐·히든 보스는 3, 나머지는 2."""
    return {"nihil": 3, "kohaku_rift": 3, "cyan_rift": 3, "ouroboros_rift": 3, "vedrfolnir_rift": 3, "siferbia": 3, "wakamo": 3, "pasun": 3}


def main():
    want = sys.argv[1:]
    bad = 0
    warn = 0
    files = sorted(glob.glob(os.path.join(STORY, "*.json")))
    for path in files:
        cid = os.path.basename(path)[:-5]
        if cid in ("voices", "reacts") or (want and cid not in want):
            continue
        try:
            doc = json.load(open(path, encoding="utf-8"))
        except Exception as e:
            print(f"[{cid}] JSON 오류: {e}")
            bad += 1
            continue
        mf = me_faces(cid)
        opens = {}
        own = IDS["chars"].get(cid, ["", "", ""])[2]
        need_all = (BOSSES | MIDS) - {own}
        new_fmt = "_endings" in doc          # 3차 개편 형식 (중간보스·입장 대화·후일담)
        if new_fmt:
            have = {k for k in doc if not k.startswith("_")}
            if have - {own} != need_all:
                print(f"[{cid}] 빠진 장면 {sorted(need_all - have)} / 없는 id {sorted(have - need_all - {own})}")
                bad += 1

        def check_line(tag, l, other):
            nonlocal bad, warn
            who, face, text = l.get("who"), l.get("face"), l.get("text", "")
            if who == "me": ok = mf
            elif who == "boss" and other: ok = boss_faces(other)
            elif who in PEOPLE and who != "boss" and not other: ok = boss_faces(who) or me_faces(who)
            else:
                print(f"[{cid}/{tag}] who 가 이상함: {who}"); bad += 1; return
            if face not in ok:
                print(f"[{cid}/{tag}] 없는 표정 {who}:{face} (있는 것: {', '.join(sorted(ok))})"); bad += 1
            if len(text) > 60:
                print(f"[{cid}/{tag}] 긴 줄 {len(text)}자: {text}"); warn += 1
            if not text.strip():
                print(f"[{cid}/{tag}] 빈 줄"); bad += 1
            m = NUM.search(text)
            if m:
                print(f"[{cid}/{tag}] 한글 숫자 '{m[0].strip()}': {text}"); warn += 1
            for bid, rx, why in BANNED:
                if (bid is None or (bid == other and (bid != "turtle" or who == "boss"))) and rx.search(text):
                    print(f"[{cid}/{tag}] {why}: {text}"); warn += 1
            for k, m2 in l.get("met", {}).items():
                if k not in BOSSES | MIDS: print(f"[{cid}/{tag}] met 의 보스가 없음: {k}"); bad += 1
                check_line(tag + "~" + k, {"who": who, **m2}, other)
            if re.search(r"[가-힣]ㅁ", text):
                print(f"[{cid}/{tag}] 검열 ㅁ 이 낱말에 섞임: {text}"); warn += 1

        total = 0; dots = 0
        for bid, sc in doc.items():
            if bid.startswith("_"):
                continue
            mid = bid in MIDS
            need = 0 if mid else phases().get(bid, 2)
            if len(sc.get("shift", [])) != need:
                print(f"[{cid}/{bid}] shift {len(sc.get('shift', []))}개 (필요 {need})")
                bad += 1
            parts = [("meet", sc.get("meet", []))] + [(f"shift{i+1}", s) for i, s in enumerate(sc.get("shift", []))] + [("defeat", sc.get("defeat", []))]
            for name, lines in parts:
                if mid: lo, hi = (2, 6) if name == "meet" else (1, 5)
                else: lo, hi = (1, 4) if name.startswith("shift") else (4, 14)
                if not lo <= len(lines) <= hi:
                    print(f"[{cid}/{bid}/{name}] 줄 수 {len(lines)} (권장 {lo}~{hi})")
                    warn += 1
                starts = 0
                for i, l in enumerate(lines):
                    check_line(f"{bid}/{name}#{i+1}", l, bid)
                    text = l.get("text", "")
                    total += 1
                    if text.startswith(("…", "...")): dots += 1; starts += 1
                    if i == 0 and name == "meet" and l.get("who") == "boss":
                        w = text.split()[0] if text.split() else ""
                        opens[w] = opens.get(w, 0) + 1
                if new_fmt and starts > 1:
                    print(f"[{cid}/{bid}/{name}] 말줄임표로 여는 줄 {starts}개 (한 장면에 하나까지)"); warn += 1
        # 어떤 보스를 먼저 쓰러뜨린 판의 장면 (_met). shift 는 전부 바꾸거나 아예 두지 않는다
        for first, bs in doc.get("_met", {}).items():
            if first not in BOSSES | MIDS: print(f"[{cid}/_met] 없는 보스 {first}"); bad += 1
            for bid, sc in bs.items():
                if bid not in doc: print(f"[{cid}/_met/{first}] 없는 보스 {bid}"); bad += 1; continue
                if "shift" in sc and len(sc["shift"]) != len(doc[bid]["shift"]): print(f"[{cid}/_met/{first}/{bid}] shift 수가 다름"); bad += 1
                for name, lines in [(k, sc[k]) for k in ("meet", "defeat") if k in sc] + [("shift", s) for s in sc.get("shift", [])]:
                    if not (1 if name == "shift" or bid in MIDS else 4) <= len(lines) <= 14: print(f"[{cid}/_met/{first}/{bid}/{name}] 줄 수 {len(lines)}"); warn += 1
                    for i, l in enumerate(lines): check_line(f"_met/{first}/{bid}/{name}#{i+1}", l, bid)
        for w, n in opens.items():
            if n > 3 and w:
                print(f"[{cid}] 보스 첫마디가 '{w}'로 시작하는 장면 {n}개")
                warn += 1
        if new_fmt and total and dots / total > 0.1:
            print(f"[{cid}] 말줄임표로 여는 줄이 {dots}/{total} (열 줄에 하나까지)"); warn += 1
        zs = doc.get("_zones", {})
        if new_fmt and set(zs) != ZONES:
            print(f"[{cid}/_zones] 구역 다름 {sorted(set(zs) ^ ZONES)}"); bad += 1
        for wid, z in zs.items():
            if isinstance(z, dict):
                if z.get("face") not in mf:
                    print(f"[{cid}/_zones/{wid}] 없는 표정 {z.get('face')}")
                    bad += 1
                continue
            if not 1 <= len(z) <= 7:
                print(f"[{cid}/_zones/{wid}] 줄 수 {len(z)} (권장 1~7)"); warn += 1
            for i, l in enumerate(z): check_line(f"_zones/{wid}#{i+1}", l, None)
        if new_fmt:
            for last, scenes in doc["_endings"].items():
                if last not in BOSSES: print(f"[{cid}/_endings] 없는 보스 {last}"); bad += 1
                names = [s["id"] for s in scenes]
                if len(set(names)) != len(names): print(f"[{cid}/_endings/{last}] 장면 id 가 겹침"); bad += 1
                conds = sorted({b for s in scenes for b in s.get("when", []) + s.get("unless", [])})
                for s in scenes:
                    tag = f"_endings/{last}/{s['id']}"
                    if s.get("at") not in IDS["zones"]: print(f"[{cid}/{tag}] 없는 구역 {s.get('at')}"); bad += 1
                    if s.get("map") and s["map"] not in BOSSES: print(f"[{cid}/{tag}] 없는 보스 맵 {s['map']}"); bad += 1
                    if not s.get("cap"): print(f"[{cid}/{tag}] cap 이 없음"); bad += 1
                    for b in s.get("when", []) + s.get("unless", []):
                        if b not in BOSSES | MIDS: print(f"[{cid}/{tag}] 조건의 보스가 없음 {b}"); bad += 1
                    for i, l in enumerate(s["lines"]): check_line(f"{tag}#{i+1}", l, None)
                    if last == "nihil" and any("니힐" in l["text"] for l in s["lines"]):
                        print(f"[{cid}/{tag}] 니힐을 직접 말함 (히든 보스를 쓰러뜨린 판에도 나온다)"); warn += 1
                # 누구를 만났든 25~50줄
                for k in range(1 << len(conds)):
                    downs = {c for i, c in enumerate(conds) if k >> i & 1}
                    n = sum(len(s["lines"]) for s in scenes if set(s.get("when", [])) <= downs and not set(s.get("unless", [])) & downs)
                    if not 25 <= n <= 50: print(f"[{cid}/_endings/{last}] {'·'.join(sorted(downs)) or '아무도 안 만난'} 판: {n}줄 (권장 25~50)"); warn += 1
    # 싸움 중 보스의 반응 (reacts.json): 구역·최종·히든 보스 전부, 상황 셋, 30자까지
    if not want:
        rx = json.load(open(os.path.join(STORY, "reacts.json"), encoding="utf-8"))
        if set(rx) != BOSSES: print(f"[reacts] 보스 다름 {sorted(set(rx) ^ BOSSES)}"); bad += 1
        seen = {}
        for bid, whos in rx.items():
            if "_" not in whos: print(f"[reacts/{bid}] 모르는 사이의 말이 없음"); bad += 1
            for who, ls in whos.items():
                tag = f"reacts/{bid}/{who}"
                if who != "_" and who not in IDS["chars"]: print(f"[{tag}] 없는 캐릭터"); bad += 1
                if set(ls) != {"clean", "last", "burst"}: print(f"[{tag}] 상황 다름 {sorted(ls)}"); bad += 1
                for k, l in ls.items():
                    if l["face"] not in boss_faces(bid): print(f"[{tag}/{k}] 없는 표정 {l['face']}"); bad += 1
                    if len(l["text"]) > 30: print(f"[{tag}/{k}] 긴 줄 {len(l['text'])}자: {l['text']}"); warn += 1
                    if l["text"] in seen: print(f"[{tag}/{k}] {seen[l['text']]} 와 같은 말: {l['text']}"); warn += 1
                    seen[l["text"]] = tag
                    m = NUM.search(l["text"])
                    if m: print(f"[{tag}/{k}] 한글 숫자 '{m[0].strip()}': {l['text']}"); warn += 1
                    for b2, r2, why in BANNED:
                        if b2 in (None, bid) and r2.search(l["text"]): print(f"[{tag}/{k}] {why}: {l['text']}"); warn += 1
    print(f"오류 {bad}, 경고 {warn}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
