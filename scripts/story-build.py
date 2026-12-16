# 대사 초안(간단한 줄 형식)을 JSON 으로 바꾼다.
#   # 보스id         장면 시작
#   M/S1/S2/S3/D 화자 표정 | 대사
#   Z 세계id 표정 | 한마디
import json, sys, collections
src, dst, base = sys.argv[1], sys.argv[2], sys.argv[3]
old = json.load(open(base, encoding="utf-8"))
out = collections.OrderedDict()
out["_doc"] = old["_doc"]
zones = collections.OrderedDict()
scenes = collections.OrderedDict()
cur = None
for raw in open(src, encoding="utf-8"):
    line = raw.rstrip("\n")
    if not line.strip() or line.startswith("//"):
        continue
    if line.startswith("# "):
        cur = line[2:].strip()
        scenes[cur] = {"meet": [], "shift": [], "defeat": []}
        continue
    head, text = line.split("|", 1)
    text = text.strip()
    parts = head.split()
    if parts[0] == "Z":
        zones[parts[1]] = {"face": parts[2], "text": text}
        continue
    tag, who, face = parts
    l = {"who": who, "face": face, "text": text}
    s = scenes[cur]
    if tag == "M": s["meet"].append(l)
    elif tag == "D": s["defeat"].append(l)
    else:
        i = int(tag[1:]) - 1
        while len(s["shift"]) <= i: s["shift"].append([])
        s["shift"][i].append(l)
out["_zones"] = zones
for k in old:
    if k.startswith("_"): continue
    if k not in scenes:
        sys.exit(f"빠진 보스: {k}")
    out[k] = scenes[k]
for k in scenes:
    if k not in old: sys.exit(f"없는 보스: {k}")
if set(old["_zones"]) != set(zones):
    sys.exit(f"구역 다름: {set(old['_zones']) ^ set(zones)}")
json.dump(out, open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
open(dst, "a").write("\n")
print("ok", len(scenes))
