#!/usr/bin/env python3
"""대사 초안(간단한 줄 형식)을 대본 JSON 으로 바꾼다.
    python3 scripts/story-build.py <초안.txt> <캐릭터 id>           새로 만든다 → game/content/story/<id>.json (모든 장면이 있어야 한다)
    python3 scripts/story-build.py <초안.txt> <캐릭터 id> --add     지금 대본에서 초안에 적은 장면·구역·갈래·후일담만 바꾼다
줄 형식 (// 로 시작하는 줄과 빈 줄은 건너뛴다):
    # 보스id                     장면 시작 (구역 보스·최종 보스·히든 보스·중간보스)
    M 화자 표정 | 대사            조우.  화자는 me 또는 boss
    S1 화자 표정 | 대사           페이즈 전환 (S1, S2, S3). 중간보스는 쓰지 않는다
    D 화자 표정 | 대사            격파
    Z 구역id 화자 표정 | 대사     구역 입장 대화. 화자는 me 또는 인물 id (보스·중간보스·캐릭터)
한 판에서 어떤 보스를 먼저 쓰러뜨렸으면 바뀌는 대사 (없어도 된다):
    ~먼저만난보스 표정 | 대사      바로 앞줄이 그때는 이렇게 바뀐다
    # 보스id@먼저만난보스          그때는 장면을 통째로 바꾼다 (M·S1..·D. 안 적은 자리는 원래 장면. 여럿이면 먼저 적은 갈래가 앞선다)
    ! 보스id 장면 번호 먼저만난보스 표정 | 대사    (--add) 이미 있는 줄에 갈래를 붙인다. 장면은 meet·defeat·shift1.., 번호는 1부터
후일담 (장면 여럿. 위에서부터 조건이 맞는 것만 이어서 나온다):
    = 마지막보스                 이 아래는 그 보스를 마지막으로 쓰러뜨린 판의 후일담 (nihil 또는 히든 보스)
    @ 장면id 구역id [map=보스id] [late] [when=보스,보스] [unless=보스,보스] | 위쪽 작은 글
    E 화자 표정 | 대사            화자는 me 또는 인물 id
필요한 보스·구역 목록은 scripts/story-ids.json 에서 온다 (Godot 으로 뽑은 것). 검사는 scripts/check-story.py."""
import json, sys, os, collections
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
src, cid = sys.argv[1], sys.argv[2]
add = "--add" in sys.argv
dst = os.path.join(ROOT, "game/content/story", cid + ".json")
ids = json.load(open(os.path.join(ROOT, "scripts/story-ids.json"), encoding="utf-8"))
mids = {m[0] for z in ids["zones"].values() for m in z["mids"]}
bosses = {b[0] for z in ids["zones"].values() for b in z["bosses"]}
own = ids["chars"][cid][2]           # 내가 보스였던 캐릭터면 그 보스 id (혼자 할 때 나오지 않는다)
OD = collections.OrderedDict
old = json.load(open(dst, encoding="utf-8"), object_pairs_hook=OD) if add else OD()
zones = OD(); scenes = OD(); met = OD(); endings = OD(); last = None; tails = []
cur = None; into = None; end = None; stage = None

def blank(b): return {"meet": [], "defeat": []} if b in mids else {"meet": [], "shift": [], "defeat": []}

for n, raw in enumerate(open(src, encoding="utf-8"), 1):
    line = raw.rstrip("\n")
    if not line.strip() or line.startswith("//"): continue
    try:
        if line.startswith("# "):
            cur = line[2:].strip()
            if "@" in cur:
                cur, first = cur.split("@"); into = met.setdefault(first, OD()); into[cur] = blank(cur); continue
            if cur in scenes: sys.exit(f"{n}: 장면이 두 번 나옴: {cur}")
            into = scenes; scenes[cur] = blank(cur); continue
        if line.startswith("= "):
            end = endings.setdefault(line[2:].strip(), []); continue
        head, text = line.split("|", 1)
        text = text.strip(); parts = head.split()
        if parts[0] == "@":
            stage = OD(id=parts[1], at=parts[2])
            for w in parts[3:]:
                if w == "late": stage["late"] = True
                elif w.startswith("map="): stage["map"] = w[4:]
                else:
                    k, v = w.split("="); assert k in ("when", "unless"), w
                    stage[k] = v.split(",")
            stage["cap"] = text; stage["lines"] = []; end.append(stage); continue
        if parts[0] == "E":
            stage["lines"].append({"who": parts[1], "face": parts[2], "text": text}); continue
        if parts[0][0] == "~":
            last.setdefault("met", {})[parts[0][1:]] = {"face": parts[1], "text": text}; continue
        if parts[0] == "!":
            tails.append((n, parts[1:], text)); continue
        if parts[0] == "Z":
            _, wid, who, face = parts
            zones.setdefault(wid, []).append({"who": who, "face": face, "text": text}); continue
        tag, who, face = parts
        l = {"who": who, "face": face, "text": text}; s = into[cur]; last = l
        if tag == "M": s["meet"].append(l)
        elif tag == "D": s["defeat"].append(l)
        elif tag[0] == "S" and "shift" in s:
            i = int(tag[1:]) - 1
            while len(s["shift"]) <= i: s["shift"].append([])
            s["shift"][i].append(l)
        else: sys.exit(f"{n}: 알 수 없는 줄: {line}")
    except (ValueError, KeyError, TypeError, AttributeError, IndexError, AssertionError) as e:
        sys.exit(f"{n}: 형식 오류 ({e}): {line}")
met = OD((k, OD((b, {a: x for a, x in v.items() if x}) for b, v in m.items())) for k, m in met.items())
old_met = old.get("_met", OD())
for k, m in met.items(): old_met.setdefault(k, OD()).update(m)
out = OD()
out["_doc"] = "대사. 형식은 game/core/story.gd 머리글, 만드는 법은 scripts/story-build.py"
if old_met: out["_met"] = old_met
out["_zones"] = OD({**old.get("_zones", {}), **zones})
out["_endings"] = OD({**old.get("_endings", {}), **endings})
for k, v in old.items():
    if not k.startswith("_"): out[k] = v
out.update(scenes)
for n, p, text in tails:
    b, sc, num, first, face = p
    ls = out[b]["shift"][int(sc[5:]) - 1] if sc.startswith("shift") else out[b][sc]
    if not 1 <= int(num) <= len(ls): sys.exit(f"{n}: 없는 줄 {b} {sc} {num}")
    ls[int(num) - 1].setdefault("met", {})[first] = {"face": face, "text": text}
need = (bosses | mids) - {own}
have = {k for k in out if not k.startswith("_")}
# 내 캐릭터였던 보스 장면(own)은 있어도 되고 없어도 된다: 보스 러시에서 자기 자신과 만날 때만 나온다
if have - ({own} if own else set()) != need: sys.exit(f"빠진 장면: {sorted(need - have)}  없는 id: {sorted(have - need - {own})}")
zone_ids = {k for k, z in ids["zones"].items() if not z.get("rush")}   # 보스 러시 전용 구역(와카모의 뜰)은 입장 대화가 없다
if set(out["_zones"]) != zone_ids: sys.exit(f"구역 다름: {sorted(set(out['_zones']) ^ zone_ids)}")
if not out["_endings"].get("nihil"): sys.exit("후일담(= nihil)이 없음")
json.dump(out, open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
open(dst, "a").write("\n")
print("ok", cid, "초안의 장면", len(scenes), "갈래", {k: list(m) for k, m in met.items()}, "후일담", {k: [(s["id"], len(s["lines"])) for s in e] for k, e in endings.items()})
