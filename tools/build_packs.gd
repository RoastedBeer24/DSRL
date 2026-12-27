# 업데이트 묶음(pck)과 목록(manifest.json)을 만든다. CI 가 부른다.
#   godot --headless --path . -s tools/build_packs.gd -- --build=42 --out=build/packs --base-url=https://…/download/v42 [--prev=이전 manifest.json]
# 묶음마다 원본 파일들의 해시를 구해, 이전 목록과 같으면 다시 만들지 않고 이전 항목(주소 포함)을 그대로 쓴다.
# 그래서 플레이어는 내용이 바뀐 묶음만 받게 된다.
extends SceneTree

# 묶음 나누기. 한 파일만 바뀌어도 그 묶음을 통째로 다시 받으므로, 자주 바뀌는 것과 큰 것을 잘게 나눈다:
#   code            game/ 전부 (스크립트·콘텐츠 데이터. 작고 자주 바뀐다)
#   char-<id>       캐릭터 한 명의 도트·초상화·컷인 (assets/characters/<id>-…)
#   skin-<id>       스킨 하나 (assets/characters/skins/<스킨 id>-…)
#   boss-<id>       보스 한 명의 시트·초상화 (assets/bosses/<id>-…)
#   fx-<앞말>       이펙트 시트를 이름의 첫 마디별로 (assets/fx/<앞말>-…, 공용 efx-<종류>-… 는 둘째 마디까지. 빛 번짐 glow/ 도 같은 묶음)
#   music-<곡>      브금 곡마다
#   bullets · enemies · ui · font · voice · sfx · misc   나머지는 폴더별
# 파일이 새로 생기면 규칙대로 알아서 묶이므로, 캐릭터·보스·세계를 늘려도 이 파일은 고치지 않아도 된다.
const DIRS := [
	["font", "res://assets/ui/fonts/"],
	["ui", "res://assets/ui/"],
	["bullets", "res://assets/bullets/"],
	["enemies", "res://assets/enemies/"],
	["voice", "res://assets/voice/"],
	["sfx", "res://assets/audio/"],
	["code", "res://game/"],
	["misc", "res://assets/"],
]
# 인물 그림 파일 이름에서 인물 id 뒤에 붙는 말 (이 앞까지가 id)
const PARTS := ["-sheet", "-portrait", "-cutin", "-idle"]

func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var build := int(args.get("build", "1"))
	var out: String = args.get("out", "build/packs")
	var base: String = args.get("base-url", "")
	var prev := {}
	if args.has("prev") and FileAccess.file_exists(args.prev):
		var j = JSON.parse_string(FileAccess.get_file_as_string(args.prev))
		if j is Dictionary:
			for p in j.get("packs", []): prev[p.name] = p
	DirAccess.make_dir_recursive_absolute(out)
	var groups := {}
	for f in _walk("res://game") + _walk("res://assets"):
		var g := _group(f)
		if g == "": continue
		if not groups.has(g): groups[g] = []
		groups[g].append(f)
	var packs: Array = []
	var bundled := {}
	var names := groups.keys()
	names.sort()
	for g in names:
		var files: Array = groups[g]
		files.sort()
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		for f in files:
			h.update(f.to_utf8_buffer())
			h.update(FileAccess.get_sha256(f).to_utf8_buffer())
		var src := h.finish().hex_encode()
		var old: Dictionary = prev.get(g, {})
		if old.get("src", "") == src:
			packs.append(old)
			bundled[g] = int(old.build)
			print("그대로: %s (빌드 %d)" % [g, int(old.build)])
			continue
		var path := "%s/%s.pck" % [out, g]
		var pk := PCKPacker.new()
		pk.pck_start(path)
		var seen := {}
		for f in files:
			pk.add_file(f, f)
			# 가져온 그림·소리는 .import 가 가리키는 변환 결과(.godot/imported/…)도 함께 넣는다
			if f.ends_with(".import"):
				var cf := ConfigFile.new()
				cf.load(f)
				for d in cf.get_value("deps", "dest_files", []):
					if not seen.has(d) and FileAccess.file_exists(d):
						seen[d] = true
						pk.add_file(d, d)
		pk.flush()
		packs.append({"name": g, "build": build, "size": FileAccess.get_file_as_bytes(path).size(), "sha256": FileAccess.get_sha256(path), "src": src, "url": "%s/%s.pck" % [base, g]})
		bundled[g] = build
		print("새로 만듦: %s (%d개 파일)" % [g, files.size()])
	var man := {"build": build, "min_app": int(_json("res://boot/build.json").get("app", 1)), "packs": packs}
	_write(out + "/manifest.json", JSON.stringify(man, " "))
	# 실행 파일에 넣을 빌드 정보
	_write("res://boot/build.json", JSON.stringify({"build": build, "app": man.min_app, "packs": bundled}))
	quit()

func _group(f: String) -> String:
	if f.ends_with(".uid"): return ""
	var name := f.get_file()
	var stem := name.trim_suffix(".import").get_basename()
	if f.begins_with("res://assets/audio/music-"): return stem
	if f.begins_with("res://assets/characters/skins/"): return "skin-" + _who(name)
	if f.begins_with("res://assets/characters/"): return "char-" + _who(name)
	if f.begins_with("res://assets/bosses/"): return "boss-" + _who(name)
	if f.begins_with("res://assets/bg/boss-"): return "bg-boss-" + stem.get_slice("-", 1)   # 구역 보스 맵 (보스별)
	if f.begins_with("res://assets/bg/"): return "bg-" + stem.get_slice("-", 0)   # 구역 배경 지도 (구역별)
	if f.begins_with("res://assets/fx/"):
		# 공용 이펙트(efx-<세계 또는 종류>-…)는 둘째 마디까지, 나머지는 첫 마디(보스·캐릭터 id)별로
		var a := stem.get_slice("-", 0)
		return "fx-" + (a + "-" + stem.get_slice("-", 1) if a == "efx" else a)
	for d in DIRS:
		if f.begins_with(d[1]): return d[0]
	return ""

## 인물 그림 파일 이름 → 인물 id (예: fox-shrine-maiden-portrait-base.png → fox-shrine-maiden)
func _who(name: String) -> String:
	var best := -1
	for p in PARTS:
		var i := name.find(p)
		if i > 0 and (best < 0 or i < best): best = i
	return name.substr(0, best) if best > 0 else name.trim_suffix(".import").get_basename()

func _walk(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null: return out
	if d.file_exists(".gdignore"): return out      # 원본 보관 폴더 (예: assets/audio/src) 는 넣지 않는다
	for f in d.get_files(): out.append(dir + "/" + f)
	for s in d.get_directories(): out.append_array(_walk(dir + "/" + s))
	return out

func _json(p: String) -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
	return j if j is Dictionary else {}

func _write(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()
