#!/usr/bin/env python3
"""대사 초안(간단한 줄 형식)을 대본 JSON 으로 바꾼다.
    python3 scripts/story-build.py <초안.txt> <캐릭터 id>     → game/content/story/<id>.json
줄 형식 (// 로 시작하는 줄과 빈 줄은 건너뛴다):
    # 보스id                     장면 시작 (구역 보스·최종 보스·히든 보스·중간보스)
    M 화자 표정 | 대사            조우.  화자는 me 또는 boss
    S1 화자 표정 | 대사           페이즈 전환 (S1, S2, S3). 중간보스는 쓰지 않는다
    D 화자 표정 | 대사            격파
    Z 구역id 화자 표정 | 대사     구역 입장 대화. 화자는 me 또는 인물 id (보스·중간보스·캐릭터)
    E 화자 표정 | 대사            후일담. 화자는 me 또는 인물 id
    H 구역id                     고향 (후일담의 배경)
한 판에서 어떤 보스를 먼저 쓰러뜨렸으면 바뀌는 대사 (없어도 된다. 지크린데와 크림힐트):
    W 보스id                     그 보스
    ~ 표정 | 대사                바로 앞줄이 그때는 이렇게 바뀐다
    # 보스id@met                 그때는 장면을 통째로 바꾼다 (M·S1..·D. 안 적은 자리는 원래 장면)
    EM 화자 표정 | 대사           그때의 후일담
필요한 보스·구역 목록은 scripts/story-ids.json 에서 온다 (Godot 으로 뽑은 것). 검사는 scripts/check-story.py."""
import json, sys, os, collections
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
src, cid = sys.argv[1], sys.argv[2]
dst = os.path.join(ROOT, "game/content/story", cid + ".json")
ids = json.load(open(os.path.join(ROOT, "scripts/story-ids.json"), encoding="utf-8"))
mids = {m[0] for z in ids["zones"].values() for m in z["mids"]}
bosses = {b[0] for z in ids["zones"].values() for b in z["bosses"]}
own = ids["chars"][cid][2]           # 내가 보스였던 캐릭터면 그 보스 id (혼자 할 때 나오지 않는다)
out = collections.OrderedDict()
out["_doc"] = ("%s 편 대사. 보스 id 별로 meet(조우), shift(페이즈가 바뀔 때, 바뀌는 순서대로), defeat(격파). 중간보스는 meet·defeat 만. "
               "who: me(플레이어 캐릭터)/boss, _zones·_ending 에서는 me 또는 인물 id. face: 그쪽 초상화 표정. "
               "_zones 는 구역 입장 대화, _ending 은 후일담(니힐을 쓰러뜨린 뒤), _home 은 후일담 배경 구역. "
               "줄 id 는 story.gd 가 붙인다. scripts/story-build.py 로 만든다.") % ids["chars"][cid][0]
zones = collections.OrderedDict(); scenes = collections.OrderedDict(); ending = []; home = ""
met_boss = ""; met = collections.OrderedDict(); last = None
cur = None
for n, raw in enumerate(open(src, encoding="utf-8"), 1):
    line = raw.rstrip("\n")
    if not line.strip() or line.startswith("//"): continue
    try:
        if line.startswith("# "):
            cur = line[2:].strip()
            if cur.endswith("@met"):
                cur = cur[:-4]; met[cur] = {"meet": [], "shift": [], "defeat": []}; into = met; continue
            if cur in scenes: sys.exit(f"{n}: 장면이 두 번 나옴: {cur}")
            into = scenes
            scenes[cur] = {"meet": [], "defeat": []} if cur in mids else {"meet": [], "shift": [], "defeat": []}
            continue
        if line.startswith("H "):
            home = line.split()[1]; continue
        if line.startswith("W "):
            met_boss = line.split()[1]; continue
        head, text = line.split("|", 1)
        text = text.strip(); parts = head.split()
        if parts[0] == "~":
            last["met"] = {"face": parts[1], "text": text}; continue
        if parts[0] == "Z":
            _, wid, who, face = parts
            zones.setdefault(wid, []).append({"who": who, "face": face, "text": text}); continue
        if parts[0] == "E":
            _, who, face = parts
            ending.append({"who": who, "face": face, "text": text}); continue
        if parts[0] == "EM":
            _, who, face = parts
            met.setdefault("_ending", []).append({"who": who, "face": face, "text": text}); continue
        tag, who, face = parts
        l = {"who": who, "face": face, "text": text}; s = into[cur]; last = l
        if tag == "M": s["meet"].append(l)
        elif tag == "D": s["defeat"].append(l)
        elif tag[0] == "S" and "shift" in s:
            i = int(tag[1:]) - 1
            while len(s["shift"]) <= i: s["shift"].append([])
            s["shift"][i].append(l)
        else: sys.exit(f"{n}: 알 수 없는 줄: {line}")
    except (ValueError, KeyError, TypeError) as e:
        sys.exit(f"{n}: 형식 오류 ({e}): {line}")
need = (bosses | mids) - {own}
# 내 캐릭터였던 보스 장면(own)은 있어도 되고 없어도 된다: 보스 러시에서 자기 자신과 만날 때만 나온다
if set(scenes) - ({own} if own else set()) != need: sys.exit(f"빠진 장면: {sorted(need - set(scenes))}  없는 id: {sorted(set(scenes) - need - {own})}")
zone_ids = {k for k, z in ids["zones"].items() if not z.get("rush")}   # 보스 러시 전용 구역(와카모의 뜰)은 입장 대화가 없다
if set(zones) != zone_ids: sys.exit(f"구역 다름: {sorted(set(zones) ^ zone_ids)}")
if home not in ids["zones"]: sys.exit("H 고향 구역이 없음")
if not ending: sys.exit("E 후일담이 없음")
if met_boss:
    if met_boss not in bosses | mids: sys.exit(f"W 의 보스가 없음: {met_boss}")
    out["_met_boss"] = met_boss
    out["_met"] = {k: (v if k == "_ending" else {a: b for a, b in v.items() if b}) for k, v in met.items()}
elif met or any("met" in l for s in scenes.values() for l in s["meet"] + s["defeat"]): sys.exit("W 줄 없이 바뀌는 대사가 있음")
out["_home"] = home; out["_zones"] = zones; out["_ending"] = ending
out.update(scenes)
json.dump(out, open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
open(dst, "a").write("\n")
print("ok", cid, "장면", len(scenes), "줄", sum(len(v) for v in zones.values()) + len(ending) + sum(len(s["meet"]) + len(s["defeat"]) + sum(len(x) for x in s.get("shift", [])) for s in scenes.values()))
