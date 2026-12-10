# 시작 화면 겸 자동 업데이트. 게임 본체(res://game/…)를 불러오기 전에 돈다.
#
# 게임 내용은 여러 묶음(pck)으로 나뉘어 배포된다. 여기서는 서버의 목록(manifest.json)과 비교해
# 바뀐 묶음만 내려받아 user://packs/ 에 두고, 실행 파일에 든 것보다 새 묶음을 덮어씌운 뒤 게임을 시작한다.
#   boot/update.json   목록 주소 (manifest_url) 와 내려받기 페이지 (page_url)
#   boot/build.json    이 실행 파일에 든 내용의 빌드 번호 (CI 가 채운다): { build, app, packs: { 이름: 빌드 } }
#   manifest.json      { build, min_app, packs: [ { name, build, size, sha256, url } ] }
# 이 파일은 묶음으로 바꿀 수 없다(이미 실행 중이므로). 고치면 exe/apk 를 새로 배포해야 하니 단순하게 둔다.
# 인터넷이 안 되면 이미 받아 둔 묶음으로 그냥 시작한다.
extends Control

const STATE := "user://packs/state.json"
const MAIN := "res://game/main.tscn"

var cfg := {}
var bundled := {}
var state := {"packs": {}}
var label: Label
var bar: ColorRect
var http: HTTPRequest
var todo: Array = []
var total := 0
var got := 0
var cur := {}
var manifest := {}
var notice := false

func _ready() -> void:
	cfg = _json("res://boot/update.json")
	bundled = _json("res://boot/build.json")
	var st = _json(STATE)
	if st.has("packs"): state = st
	label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	add_child(label)
	bar = ColorRect.new()
	bar.color = Color("7fd4ff")
	add_child(bar)
	var url: String = cfg.get("manifest_url", "")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--manifest="): url = a.trim_prefix("--manifest=")
		if a == "--no-update": url = ""
	# 개발 중(에디터 실행)에는 업데이트를 건너뛴다
	if url == "" or (OS.has_feature("editor") and not url.begins_with("http://127.0.0.1")):
		_launch()
		return
	label.text = "업데이트 확인 중…"
	http = HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(_on_manifest, CONNECT_ONE_SHOT)
	if http.request(url) != OK: _launch()

func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	return j if j is Dictionary else {}

func _on_manifest(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var j = JSON.parse_string(body.get_string_from_utf8()) if result == OK and code == 200 else null
	if not (j is Dictionary) or not j.has("packs"):
		_launch()
		return
	manifest = j
	# 실행 파일 자체가 너무 오래됐으면 묶음을 받지 않고 새 설치 파일을 안내한다
	if int(j.get("min_app", 0)) > int(bundled.get("app", 0)):
		_ask_new_app()
		return
	var keep := {}
	for p in j.packs:
		var have: int = int(bundled.get("packs", {}).get(p.name, 0))
		if int(p.build) <= have: continue                       # 실행 파일에 든 것이 같거나 새롭다
		var st: Dictionary = state.packs.get(p.name, {})
		if int(st.get("build", -1)) == int(p.build) and FileAccess.file_exists(st.get("file", "")):
			keep[p.name] = st
			continue
		todo.append(p)
		total += int(p.size)
	# 더는 필요 없는 예전 묶음은 지운다. 새로 받을 묶음의 예전 파일은 남겨 둔다:
	# 받다가 끊기면 그것으로 시작해야 한다. 새 파일을 다 받은 뒤에 지운다(_on_pack).
	var want := {}
	for p in todo: want[p.name] = true
	for n in state.packs.keys():
		if keep.has(n) or want.has(n): continue
		DirAccess.remove_absolute(state.packs[n].get("file", ""))
		state.packs.erase(n)
	state.build = int(j.build)
	_next()

func _next() -> void:
	if todo.is_empty():
		_save_state()
		_launch()
		return
	cur = todo.pop_front()
	DirAccess.make_dir_recursive_absolute("user://packs")
	cur.file = "user://packs/%s-%d.pck" % [cur.name, int(cur.build)]
	http.download_file = cur.file + ".part"
	http.timeout = 120.0
	http.request_completed.connect(_on_pack, CONNECT_ONE_SHOT)
	if http.request(cur.url) != OK: _launch()

func _on_pack(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var part: String = cur.file + ".part"
	if result != OK or code != 200 or FileAccess.get_sha256(part) != cur.sha256:
		# 받다 말았거나 깨졌으면 이번에는 이미 있는 것으로 시작한다. 다음 실행 때 다시 받는다.
		DirAccess.remove_absolute(part)
		_save_state()
		_launch()
		return
	DirAccess.rename_absolute(part, cur.file)
	var prev: String = state.packs.get(cur.name, {}).get("file", "")
	if prev != "" and prev != cur.file: DirAccess.remove_absolute(prev)
	got += int(cur.size)
	state.packs[cur.name] = {"build": int(cur.build), "file": cur.file}
	_save_state()
	_next()

func _save_state() -> void:
	DirAccess.make_dir_recursive_absolute("user://packs")
	var f := FileAccess.open(STATE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(state))

func _process(_dt: float) -> void:
	if http == null or cur.is_empty() or total <= 0: return
	var now: int = got + http.get_downloaded_bytes()
	label.text = "업데이트 받는 중…  %.1f / %.1f MB" % [now / 1048576.0, total / 1048576.0]
	var w := size.x * 0.6
	bar.position = Vector2(size.x * 0.2, size.y * 0.5 + 30)
	bar.size = Vector2(w * clamp(float(now) / total, 0.0, 1.0), 6)

func _ask_new_app() -> void:
	notice = true
	label.text = "새 버전이 나왔습니다.\n설치 파일을 새로 받아야 합니다.\n\n화면을 누르면 내려받기 페이지가 열립니다.\n(Esc: 지금 버전으로 그냥 하기)"

func _input(ev: InputEvent) -> void:
	if not notice: return
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		notice = false
		_launch()
	elif (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
		OS.shell_open(cfg.get("page_url", ""))

func _launch() -> void:
	var build: int = int(bundled.get("build", 0))
	if not notice:
		for n in state.packs:
			var st: Dictionary = state.packs[n]
			if int(st.build) > int(bundled.get("packs", {}).get(n, 0)) and FileAccess.file_exists(st.file):
				if ProjectSettings.load_resource_pack(st.file, true): build = max(build, int(st.build))
	Engine.set_meta("dsrl_build", build)
	get_tree().change_scene_to_file.call_deferred(MAIN)
