# 대사 데이터. 대본(JSON)을 읽어 줄마다 고정 id 와 음성 파일 경로를 붙여 준다.
#   줄 id      <캐릭터>-<보스>-<장면>-<두 자리 번호>   예: kohaku-kuroha-meet-01, kohaku-noel-shift2-01
#              구역 입장은 <캐릭터>-zone-<구역>-<번호>
#   중간보스도 보스와 같은 자리에 id 로 둔다 (meet·defeat 만. shift 없음)
#   음성 파일  assets/voice/<id>.mp3  (있으면 대화 장면이 자동으로 튼다. 없으면 글자만 나온다)
#   한 판에서 어떤 보스를 먼저 쓰러뜨렸으면 달라지는 대사가 있다 (부르는 쪽은 이번 판에 쓰러뜨린 보스 id 목록 downs 를 넘긴다):
#     줄 하나만   그 줄의 met { <먼저 쓰러뜨린 보스>: { face, text } }. id 는 원래 id 뒤에 -met-<그 보스>
#     장면 통째로 _met { <먼저 쓰러뜨린 보스>: { <보스>: { meet·shift·defeat } } }. id 는 <캐릭터>-<보스>-<장면>-met-<그 보스>-<번호>
#     여러 명을 쓰러뜨렸으면 앞에 적은 쪽을 쓴다
#   후일담 _endings { <마지막 보스>: [장면…] }. 전용 후일담이 없는 히든 보스는 nihil 것을 쓴다
#     장면 { id, at: 구역, map: 보스 맵(없어도 됨), late: 보스가 나온 뒤의 시간대, cap: 위쪽 작은 글, when·unless: [보스…], lines }
#     when 의 보스를 모두 쓰러뜨렸고 unless 의 보스는 하나도 쓰러뜨리지 않은 판에만 나온다
#     줄 id 는 <캐릭터>-ending-<장면 id>-<번호>, 히든 보스는 <캐릭터>-ending-<보스>-<장면 id>-<번호>
#   싸움 중 보스의 반응 story/reacts.json { <보스>: { "_"(모르는 사이) 또는 <캐릭터>: { clean·last·burst: { face, text } } } }
#     clean 한 번도 안 맞고 페이즈를 넘겼다 / last 목숨이 하나 남았다 / burst 버스트로 페이즈를 끝냈다
#     줄 id 는 <캐릭터>-<보스>-react-<상황>, 모르는 사이의 줄은 누가 듣든 같으므로 any-<보스>-react-<상황>
# 더빙을 붙일 때는 대본을 고치지 않고 음성 파일만 넣으면 된다. 녹음 목록은 scripts/voice-lines.py 가 만든다.
extends RefCounted

const VOICE_DIR := "res://assets/voice/"
static var _cache := {}

static func _doc(char_id: String) -> Dictionary:
	if not _cache.has(char_id):
		var path := "res://game/content/story/%s.json" % char_id
		var j = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_cache[char_id] = j if j is Dictionary else {}
	return _cache[char_id]

## 구역에 들어설 때 그 캐릭터가 하는 한마디 { face, text }. 없으면 빈 Dictionary. (옛 형식. 새 형식은 zone_lines)
static func zone_line(char_id: String, world_id: String) -> Dictionary:
	var z = _doc(char_id).get("_zones", {}).get(world_id, {})
	return z if z is Dictionary else {}

## 먼저 쓰러뜨리면 그 보스와의 장면이 통째로 달라지는 보스들 [id]
static func met_for(char_id: String, boss_id: String) -> Array:
	var m: Dictionary = _doc(char_id).get("_met", {})
	return m.keys().filter(func(k): return m[k].has(boss_id))

## 줄 하나라도 달라지게 하는 보스들 [id] (대사 검사용)
static func met_any(char_id: String, boss_id: String) -> Array:
	var out: Array = met_for(char_id, boss_id)
	var b: Dictionary = _doc(char_id).get(boss_id, {})
	for ls in [b.get("meet", []), b.get("defeat", [])] + b.get("shift", []):
		for l in ls:
			for k in l.get("met", {}):
				if not out.has(k): out.append(k)
	return out

## 페이즈 전환 대사의 수
static func shifts(char_id: String, boss_id: String) -> int:
	return _doc(char_id).get(boss_id, {}).get("shift", []).size()

static func _ids(raw: Array, prefix: String, downs: Array = []) -> Array:
	var out: Array = []
	for i in raw.size():
		var l: Dictionary = raw[i].duplicate()
		l.id = "%s-%02d" % [prefix, i + 1]
		var m: Dictionary = l.get("met", {})
		l.erase("met")
		for k in m:
			if not downs.has(k): continue
			l.merge(m[k], true)
			l.id += "-met-" + k
			break
		l.voice = VOICE_DIR + l.id + ".mp3"
		out.append(l)
	return out

## 구역 입장 대화 (새 형식: _zones 의 값이 줄 배열). who 는 "me" 또는 인물 id. 옛 형식이면 빈 배열.
static func zone_lines(char_id: String, world_id: String) -> Array:
	var z = _doc(char_id).get("_zones", {}).get(world_id, [])
	return _ids(z, "%s-zone-%s" % [char_id, world_id]) if z is Array else []

## 후일담의 장면들 전부 [{ id, at, map, late, cap, when, unless, lines }]. last: 마지막에 쓰러뜨린 보스
static func ending_all(char_id: String, last := "nihil") -> Array:
	var e: Dictionary = _doc(char_id).get("_endings", {})
	var own: bool = last != "nihil" and e.has(last)
	return e.get(last if own else "nihil", []).map(func(s):
		var d: Dictionary = s.duplicate()
		d.lines = _ids(s.lines, "%s-ending-%s%s" % [char_id, last + "-" if own else "", s.id])
		return d)

## 전용 후일담이 있는 마지막 보스들 [id]
static func ending_bosses(char_id: String) -> Array:
	return _doc(char_id).get("_endings", {}).keys()

## 이번 판에 나올 후일담 장면들
static func ending(char_id: String, last: String, downs: Array) -> Array:
	return ending_all(char_id, last).filter(func(s):
		return s.get("when", []).all(func(b): return downs.has(b)) and not s.get("unless", []).any(func(b): return downs.has(b)))

## 장면의 줄들. scene: "meet" / "defeat" / "shift<N>" (N 은 1부터). downs: 이번 판에 쓰러뜨린 보스 id. 없으면 빈 배열.
static func lines(char_id: String, boss_id: String, scene: String, downs: Array = []) -> Array:
	var m: Dictionary = _doc(char_id).get("_met", {})
	for k in m:
		if not downs.has(k): continue
		var alt: Array = _scene(m[k].get(boss_id, {}), scene)
		if not alt.is_empty(): return _ids(alt, "%s-%s-%s-met-%s" % [char_id, boss_id, scene, k])
	return _ids(_scene(_doc(char_id).get(boss_id, {}), scene), "%s-%s-%s" % [char_id, boss_id, scene], downs)

const REACTS := ["clean", "last", "burst"]

## 싸움 중 보스의 반응 한 줄 [줄]. 그 캐릭터에게 하는 말이 없으면 모르는 사이의 말, 그것도 없으면(중간보스) 빈 배열
static func react(char_id: String, boss_id: String, kind: String) -> Array:
	var b: Dictionary = _doc("reacts").get(boss_id, {})
	var who: String = char_id if b.has(char_id) else "_"
	if not b.get(who, {}).has(kind): return []
	var l: Dictionary = b[who][kind].duplicate()
	l.who = "boss"
	l.id = "%s-%s-react-%s" % [char_id if who != "_" else "any", boss_id, kind]
	l.voice = VOICE_DIR + l.id + ".mp3"
	return [l]

static func _scene(b: Dictionary, scene: String) -> Array:
	if not scene.begins_with("shift"): return b.get(scene, [])
	var i := int(scene.trim_prefix("shift")) - 1
	var sh: Array = b.get("shift", [])
	return sh[i] if i >= 0 and i < sh.size() else []
