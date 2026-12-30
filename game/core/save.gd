# 저장: 설정과 진행 상황을 user://save.json 한 파일에 둔다.
# 쓰는 도중에 꺼져도 잃지 않도록 새 파일(TMP)에 다 쓴 뒤 바꿔치기하고, 지난 저장(BAK)을 하나 남긴다.
# 읽을 때는 PATH → TMP → BAK 차례로 온전한 것을 쓴다. 셋 다 못 읽으면 깨진 파일을 BROKEN 으로 남겨 두고 새로 시작한다.
extends RefCounted

const PATH := "user://save.json"
const TMP := "user://save.tmp"
const BAK := "user://save.bak"
const BROKEN := "user://save-broken.json"
const BAK_GAP := 300000      # 켜 둔 동안 지난 저장을 새로 남기는 간격 (밀리초)
var d := {}
var note := ""               # 저장을 되살렸을 때 타이틀 화면에 띄울 말
var _bak_ms := 0

static func defaults() -> Dictionary:
	return {
		"vol": {"master": 1.0, "music": 0.7, "sfx": 0.8, "voice": 1.0}, "mute": false,
		# 키 설정: 동작마다 두 칸. 값은 물리 키코드(0 = 비어 있음)
		"keys": {
			"up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S], "left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D],
			"focus": [KEY_CTRL, 0], "dash": [KEY_SHIFT, 0], "burst": [KEY_R, KEY_SPACE],
			"pause": [KEY_ESCAPE, KEY_P], "mute": [KEY_M, 0], "console": [KEY_QUOTELEFT, 0],
		},
		"touch": {"move": "stick", "stick": 1.0, "stick_size": 1.0, "drag": 1.0, "flick": 1.0, "double_tap": false, "flick_dash": true, "vibrate": true,
			# 단추 배치 (scenes/padedit.gd): 단추 id → [가로, 세로(쓸 수 있는 창 안의 비율), 크기 배율]. 없으면 기본 자리. mirror 면 단추가 왼쪽, 조이스틱이 오른쪽
			"btn": {}, "btn_alpha": 1.0, "mirror": false},
		"display": {"fullscreen": false, "fit": "auto", "shake": true, "shake_lv": 2, "flash": true, "glow": 1, "fps": false, "cutin": true,
			"dim": 0.0, "mine": 1.0, "outline": false, "dmgnum": false, "kw": true},
		"dialogue": {"speed": 1, "auto": false, "skip_seen": false},
		"name": "", "char": "kohaku", "stones": 0, "best": 0, "seen": {}, "device": "",
		"go": "solo",     # 마지막에 고른 출격 방식 (scenes/menu.gd)
		"unlocked": [],   # 해금한 것의 id (캐릭터 등)
		# 도감: 보스 id → { met 만난 횟수, down 쓰러뜨린 횟수, by 쓰러뜨린 캐릭터 id 목록 }. codex_all 이면 만나지 않아도 전부 보인다 (/unlock all)
		"codex": {}, "codex_all": false,
		# 적 도감: 그림 이름 → 쓰러뜨린 수(0 이면 만나기만), 기믹 도감: 본 기믹 id → true
		"foes": {}, "envs": {},
		"duel_boss": "",   # 보스 맡기에서 마지막에 고른 보스
		# 상점: 산 상품 id (스킨 등. 세트는 묶은 상품들로 풀어서 적는다), 캐릭터 id → 장착한 스킨 id (없으면 기본 모습)
		"owned": [], "skin": {},
		# 카드 상점: 산 카드 id, 카드 구성: 캐릭터 id(두 번째 방식은 id#2) → {기본 카드 id: 끼운 카드 id} (content/deck.gd)
		"cards_own": [], "decks": {},
		# 두 번째 전투 방식: 산 캐릭터 id, 캐릭터 id → 지금 고른 방식(1·2. 없으면 1)
		"forms": [], "form": {},
		# 심도: 연 단계(0 이면 아직 없음)와 지금 고른 단계
		"depth_max": 0, "depth": 0, "rush_open": false,
		# 배지: 보스 id → 캐릭터 id → 배지 종류(down·nohit·noburst·nodash) → 딴 가장 높은 심도
		"badges": {},
		# 판 기록: 최근 것이 앞. 1구역 이상 돌파한 판만, 최대 C.HISTORY_MAX 개
		"history": [],
		# 더 깊은 균열: best 가장 깊이 돌파한 층, by 캐릭터 id → { n 층, depth 그때의 심도, score, picked 고른 강화, at 때 }
		"deep": {"best": 0, "by": {}},
		# 카드 도감: 한 번이라도 고른 강화 카드 id (진화·전리품 포함)
		"cards": {},
		# 보스 러시 기록: 캐릭터 id → 심도(글자) → { score 최고 점수, time 가장 빠른 완주 초 }
		"rush_rec": {},
		# 통계 (1구역 이상 돌파한 판만): 캐릭터 id → { runs, clears, zones, kills, time, boss: {보스 id: {n, sum, max}}, picks: {카드 id: 횟수} }
		"stats": {},
		# 들어 본 브금 이름 (회상록)
		"heard": {},
		# 첫 플레이 안내를 마쳤는가
		"tut_done": false,
	}

func _init() -> void:
	d = defaults()
	_load()
	if d.device == "":
		d.device = "%08x%08x" % [randi(), randi()]
		if d["name"] == "": d["name"] = "여우 %03d" % (randi() % 1000)
		flush()

func _load() -> void:
	var any := false
	for p in [PATH, TMP, BAK]:
		if not FileAccess.file_exists(p): continue
		any = true
		var j = _parse(FileAccess.get_file_as_string(p))
		if j == null: continue
		_merge(d, j)
		if p == PATH: _backup()
		else:
			# 바꿔치기하던 틈에 꺼졌으면 PATH 만 없고 TMP 가 가장 새것이다. 잃은 것이 없으므로 알리지 않는다
			if FileAccess.file_exists(PATH): DirAccess.copy_absolute(PATH, BROKEN)
			if p == BAK: note = "저장 파일이 깨져 지난 저장으로 되살렸습니다"
			flush()
		return
	if any:
		if FileAccess.file_exists(PATH): DirAccess.copy_absolute(PATH, BROKEN)
		note = "저장 파일을 읽지 못해 새로 시작합니다"

## 온전한 저장이면 Dictionary, 아니면 null
static func _parse(t: String):
	if t.strip_edges() == "": return null
	var js := JSON.new()
	return js.data if js.parse(t) == OK and js.data is Dictionary and not js.data.is_empty() else null

## 온전한 PATH 를 BAK 으로 남긴다. BAK 도 다 쓴 뒤 바꿔치기한다
func _backup() -> void:
	if DirAccess.copy_absolute(PATH, BAK + ".new") == OK: DirAccess.rename_absolute(BAK + ".new", BAK)
	_bak_ms = Time.get_ticks_msec()

# 저장 파일에 없는 새 항목은 기본값을 쓴다
func _merge(base: Dictionary, over: Dictionary) -> void:
	for k in over:
		if base.has(k) and base[k] is Dictionary and over[k] is Dictionary and k != "seen": _merge(base[k], over[k])
		elif k == "keys": pass
		elif base.get(k) is int and over[k] is float: base[k] = int(over[k])   # JSON 은 수를 전부 실수로 읽는다
		else: base[k] = over[k]
	if over.has("keys") and over["keys"] is Dictionary:
		var bk: Dictionary = base["keys"]
		var ok: Dictionary = over["keys"]
		for a in ok:
			if bk.has(a) and ok[a] is Array and ok[a].size() >= 2: bk[a] = [int(ok[a][0]), int(ok[a][1])]
		# 버스트 기본 키가 X 에서 R 로 바뀌었다. 예전 기본값 그대로 저장돼 있으면 새 기본값으로 옮긴다
		if bk.burst == [KEY_X, KEY_SPACE]: bk.burst = [KEY_R, KEY_SPACE]

func flush() -> void:
	var s := JSON.stringify(d)
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null: return
	f.store_string(s)
	var ok := f.get_error() == OK
	f.close()
	# 저장 공간이 모자라면 덜 써질 수 있다. 그대로 써졌을 때만 바꾼다
	if not ok or FileAccess.get_file_as_string(TMP) != s:
		DirAccess.remove_absolute(TMP)
		return
	if DirAccess.rename_absolute(TMP, PATH) == OK and Time.get_ticks_msec() - _bak_ms > BAK_GAP: _backup()

func reset_progress() -> void:
	d.stones = 0; d.best = 0; d.seen = {}; d.heard = {}; d.unlocked = []; d.codex = {}; d.codex_all = false; d.foes = {}; d.envs = {}
	d.owned = []; d.skin = {}; d.forms = []; d.form = {}; d.cards_own = []; d.decks = {}
	d.depth_max = 0; d.depth = 0; d.rush_open = false; d.badges = {}; d.history = []; d.deep = {"best": 0, "by": {}}
	d.cards = {}; d.rush_rec = {}; d.stats = {}
	flush()
	_backup()      # 지운 진행이 나중에 되살아나지 않게 한다

func reset_all() -> void:
	var dev: String = d.device
	d = defaults(); d.device = dev; d["name"] = "여우 %03d" % (randi() % 1000)
	flush()
	_backup()
