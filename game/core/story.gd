# 대사 데이터. 대본(JSON)을 읽어 줄마다 고정 id 와 음성 파일 경로를 붙여 준다.
#   줄 id      <캐릭터>-<보스>-<장면>-<두 자리 번호>   예: kohaku-kuroha-meet-01, kohaku-noel-shift2-01
#              구역 입장은 <캐릭터>-zone-<구역>-<번호>, 후일담은 <캐릭터>-ending-<번호>
#   중간보스도 보스와 같은 자리에 id 로 둔다 (meet·defeat 만. shift 없음)
#   음성 파일  assets/voice/<id>.mp3  (있으면 대화 장면이 자동으로 튼다. 없으면 글자만 나온다)
#   한 판에서 어떤 보스(_met_boss)를 먼저 쓰러뜨렸으면 달라지는 대사가 있다 (지크린데와 크림힐트):
#     줄 하나만   그 줄의 met { face, text }. id 는 원래 id 뒤에 -met
#     장면 통째로 _met { <보스>: { meet·shift·defeat }, _ending: [] }. id 는 <캐릭터>-<보스>-<장면>-met-<번호>
#     부르는 쪽은 이번 판에 쓰러뜨린 보스 id 목록(downs)을 넘긴다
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

## 이번 판에 이 대본의 _met_boss 를 쓰러뜨렸나
static func met(char_id: String, downs: Array) -> bool:
	var b: String = _doc(char_id).get("_met_boss", "")
	return b != "" and downs.has(b)

## 대사가 달라지는 보스 [id] (없으면 빈 배열). lines·ending 의 downs 로 그대로 넘길 수 있다
static func met_list(char_id: String) -> Array:
	var b: String = _doc(char_id).get("_met_boss", "")
	return [b] if b != "" else []

## 그 보스의 장면이 통째로 달라지나 (_met)
static func has_met_scene(char_id: String, boss_id: String) -> bool:
	return _doc(char_id).get("_met", {}).has(boss_id)

## 페이즈 전환 대사의 수
static func shifts(char_id: String, boss_id: String) -> int:
	return _doc(char_id).get(boss_id, {}).get("shift", []).size()

static func _ids(raw: Array, prefix: String, is_met := false) -> Array:
	var out: Array = []
	for i in raw.size():
		var l: Dictionary = raw[i].duplicate()
		l.id = "%s-%02d" % [prefix, i + 1]
		if is_met and l.has("met"):
			l.merge(l.met, true)
			l.id += "-met"
		l.erase("met")
		l.voice = VOICE_DIR + l.id + ".mp3"
		out.append(l)
	return out

## 구역 입장 대화 (새 형식: _zones 의 값이 줄 배열). who 는 "me" 또는 인물 id. 옛 형식이면 빈 배열.
static func zone_lines(char_id: String, world_id: String) -> Array:
	var z = _doc(char_id).get("_zones", {}).get(world_id, [])
	return _ids(z, "%s-zone-%s" % [char_id, world_id]) if z is Array else []

## 후일담 (_ending: 줄 배열. 니힐을 쓰러뜨린 뒤 결과 화면 앞에 나온다). 없으면 빈 배열.
static func ending(char_id: String, downs: Array = []) -> Array:
	var mz: Array = _doc(char_id).get("_met", {}).get("_ending", [])
	if not mz.is_empty() and met(char_id, downs): return _ids(mz, "%s-ending-met" % char_id)
	var z = _doc(char_id).get("_ending", [])
	return _ids(z, "%s-ending" % char_id) if z is Array else []

## 후일담의 배경이 될 고향 구역 id (_home). 없으면 빈 문자열.
static func home(char_id: String) -> String:
	return str(_doc(char_id).get("_home", ""))

## 장면의 줄들. scene: "meet" / "defeat" / "shift<N>" (N 은 1부터). downs: 이번 판에 쓰러뜨린 보스 id. 없으면 빈 배열.
static func lines(char_id: String, boss_id: String, scene: String, downs: Array = []) -> Array:
	var is_met := met(char_id, downs)
	if is_met:
		var alt: Array = _scene(_doc(char_id).get("_met", {}).get(boss_id, {}), scene)
		if not alt.is_empty(): return _ids(alt, "%s-%s-%s-met" % [char_id, boss_id, scene])
	return _ids(_scene(_doc(char_id).get(boss_id, {}), scene), "%s-%s-%s" % [char_id, boss_id, scene], is_met)

static func _scene(b: Dictionary, scene: String) -> Array:
	if not scene.begins_with("shift"): return b.get(scene, [])
	var i := int(scene.trim_prefix("shift")) - 1
	var sh: Array = b.get("shift", [])
	return sh[i] if i >= 0 and i < sh.size() else []
