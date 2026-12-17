# 대사 데이터. 대본(JSON)을 읽어 줄마다 고정 id 와 음성 파일 경로를 붙여 준다.
#   줄 id      <캐릭터>-<보스>-<장면>-<두 자리 번호>   예: kohaku-kuroha-meet-01, kohaku-noel-shift2-01
#              구역 입장은 <캐릭터>-zone-<구역>-<번호>, 후일담은 <캐릭터>-ending-<번호>
#   중간보스도 보스와 같은 자리에 id 로 둔다 (meet·defeat 만. shift 없음)
#   음성 파일  assets/voice/<id>.mp3  (있으면 대화 장면이 자동으로 튼다. 없으면 글자만 나온다)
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

static func _ids(raw: Array, prefix: String) -> Array:
	var out: Array = []
	for i in raw.size():
		var l: Dictionary = raw[i].duplicate()
		l.id = "%s-%02d" % [prefix, i + 1]
		l.voice = VOICE_DIR + l.id + ".mp3"
		out.append(l)
	return out

## 구역 입장 대화 (새 형식: _zones 의 값이 줄 배열). who 는 "me" 또는 인물 id. 옛 형식이면 빈 배열.
static func zone_lines(char_id: String, world_id: String) -> Array:
	var z = _doc(char_id).get("_zones", {}).get(world_id, [])
	return _ids(z, "%s-zone-%s" % [char_id, world_id]) if z is Array else []

## 후일담 (_ending: 줄 배열. 니힐을 쓰러뜨린 뒤 결과 화면 앞에 나온다). 없으면 빈 배열.
static func ending(char_id: String) -> Array:
	var z = _doc(char_id).get("_ending", [])
	return _ids(z, "%s-ending" % char_id) if z is Array else []

## 후일담의 배경이 될 고향 구역 id (_home). 없으면 빈 문자열.
static func home(char_id: String) -> String:
	return str(_doc(char_id).get("_home", ""))

## 장면의 줄들. scene: "meet" / "defeat" / "shift<N>" (N 은 1부터). 없으면 빈 배열.
static func lines(char_id: String, boss_id: String, scene: String) -> Array:
	var b: Dictionary = _doc(char_id).get(boss_id, {})
	var raw: Array = []
	if scene.begins_with("shift"):
		var i := int(scene.trim_prefix("shift")) - 1
		var sh: Array = b.get("shift", [])
		if i >= 0 and i < sh.size(): raw = sh[i]
	else:
		raw = b.get(scene, [])
	return _ids(raw, "%s-%s-%s" % [char_id, boss_id, scene])
