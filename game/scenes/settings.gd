# 설정: 소리, 조작(키 설정·터치), 화면, 대사, 기타. 타이틀 화면과 일시정지 메뉴에서 연다.
# 항목 종류: slider(0~1), toggle, choice(값 목록), key(키 두 칸), action(누르면 실행), text(이름 입력)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Inp = preload("res://game/core/inp.gd")
const Save = preload("res://game/core/save.gd")
const ROW_H := 24.0
const Y0 := 78.0

var app
var tab := 0
var sel := 0
var slot := 0             # 키 설정: 고른 칸 (0 또는 1)
var waiting := false      # 키 입력을 기다리는 중
var editing := false      # 이름 입력 중
var under = null          # 코옵: 설정을 보는 동안에도 돌려야 하는 것 (func(dt))
var msg := ""
var tabs := ["소리", "조작", "화면", "대사", "기타"]
const TAB_ICONS := ["tab-sound", "tab-control", "tab-display", "tab-dialogue", "tab-etc"]
var confirm := ""         # 한 번 더 눌러야 실행되는 action 의 id
var build_taps := 0       # 빌드 글자를 연달아 누른 수 (다섯 번이면 콘솔)
var build_t := 0.0

func _init(a) -> void:
	app = a

func _items() -> Array:
	var d: Dictionary = app.save.d
	match tab:
		0: return [
			{"t": "slider", "label": "전체 음량", "d": d.vol, "k": "master"},
			{"t": "slider", "label": "브금", "d": d.vol, "k": "music"},
			{"t": "slider", "label": "효과음", "d": d.vol, "k": "sfx"},
			{"t": "slider", "label": "음성", "d": d.vol, "k": "voice"},
			{"t": "toggle", "label": "음소거", "d": d, "k": "mute"},
		]
		1:
			var out: Array = []
			# 키보드 키는 PC 에서만, 터치 항목은 휴대폰이나 화면을 만진 적 있는 PC 에서만 (안 쓰는 줄로 칸이 좁아지지 않게)
			if not app.mobile:
				for a in [["up", "위"], ["down", "아래"], ["left", "왼쪽"], ["right", "오른쪽"], ["focus", "저속(집중)"], ["dash", "대시"], ["burst", "버스트"], ["pause", "일시정지"], ["mute", "음소거"], ["console", "콘솔"]]:
					out.append({"t": "key", "label": a[1], "k": a[0]})
				out.append({"t": "action", "label": "키 설정 기본값으로", "id": "keys"})
			if app.mobile or app.inp.touch_seen:
				out.append({"t": "choice", "label": "터치 이동", "d": d.touch, "k": "move", "vals": ["stick", "drag"], "names": ["조이스틱", "끌어서 이동"]})
				if d.touch.get("move", "stick") == "stick": out.append({"t": "slider", "label": "조이스틱 감도", "d": d.touch, "k": "stick", "min": 0.5, "max": 1.5})
				if d.touch.get("move", "stick") == "stick": out.append({"t": "slider", "label": "조이스틱 크기", "d": d.touch, "k": "stick_size", "min": 0.7, "max": 1.6})
				else: out.append({"t": "slider", "label": "터치 이동 감도", "d": d.touch, "k": "drag", "min": 0.5, "max": 2.0})
				out.append({"t": "toggle", "label": "쓸어서 대시", "d": d.touch, "k": "flick_dash"})
				out.append({"t": "slider", "label": "쓸기 감도", "d": d.touch, "k": "flick", "min": 0.5, "max": 2.0})
				out.append({"t": "toggle", "label": "두 번 눌러 버스트", "d": d.touch, "k": "double_tap"})
				out.append({"t": "open", "label": "단추 배치", "id": "padedit"})
			if app.mobile: out.append({"t": "toggle", "label": "진동", "d": d.touch, "k": "vibrate"})
			if not app.mobile:
				# 패드 안내는 한 줄에 다 안 들어가서 두 줄로
				out.append({"t": "info", "id": "pad", "label": "패드  이동 스틱·십자키 · 저속 LB·LT"})
				out.append({"t": "info", "id": "pad2", "label": "대시 A·RB·RT · 버스트 B·X · 일시정지 Start"})
			return out
		2:
			var out2: Array = []
			if not app.mobile: out2.append({"t": "toggle", "label": "전체 화면", "d": d.display, "k": "fullscreen"})
			out2.append({"t": "choice", "label": "화면 맞춤", "d": d.display, "k": "fit", "vals": ["auto", "integer", "fit"], "names": ["자동", "정수 배율", "꽉 채우기"]})
			out2.append({"t": "toggle", "label": "화면 흔들림", "d": d.display, "k": "shake"})
			if d.display.shake: out2.append({"t": "choice", "label": "흔들림 세기", "d": d.display, "k": "shake_lv", "vals": [1, 2], "names": ["약하게", "강하게"]})
			out2.append({"t": "slider", "label": "배경 어둡게", "d": d.display, "k": "dim", "min": 0.0, "max": 0.5})
			out2.append({"t": "choice", "label": "내 공격 진하기", "d": d.display, "k": "mine", "vals": [1.0, 0.7, 0.4], "names": ["100%", "70%", "40%"]})
			out2.append({"t": "toggle", "label": "탄 테두리 강조", "d": d.display, "k": "outline"})
			out2.append({"t": "toggle", "label": "피해 숫자", "d": d.display, "k": "dmgnum"})
			out2.append({"t": "toggle", "label": "설명 강조 (색·밑줄)", "d": d.display, "k": "kw"})
			out2.append({"t": "toggle", "label": "번쩍임 효과", "d": d.display, "k": "flash"})
			out2.append({"t": "toggle", "label": "버스트 컷인", "d": d.display, "k": "cutin"})
			out2.append({"t": "choice", "label": "빛 번짐", "d": d.display, "k": "glow", "vals": [0, 1, 2], "names": ["약하게", "보통", "강하게"]})
			out2.append({"t": "toggle", "label": "초당 프레임 표시", "d": d.display, "k": "fps"})
			return out2
		3: return [
			{"t": "choice", "label": "글자 속도", "d": d.dialogue, "k": "speed", "vals": [0, 1, 2, 3], "names": ["느리게", "보통", "빠르게", "즉시"]},
			{"t": "toggle", "label": "자동 진행", "d": d.dialogue, "k": "auto"},
			{"t": "toggle", "label": "본 대화 건너뛰기", "d": d.dialogue, "k": "skip_seen"},
		]
	return [
		{"t": "text", "label": "이름 (같이 하기)", "d": d, "k": "name"},
		{"t": "action", "label": "첫 플레이 안내 다시 보기", "id": "tutorial"},
		{"t": "action", "label": "진행 초기화 (차원석·해금·스킨·기록)", "id": "progress"},
		{"t": "action", "label": "설정까지 전부 초기화", "id": "all"},
		{"t": "info", "id": "build", "label": "빌드 %d · Godot %s" % [app.build, Engine.get_version_info().string.split(" ")[0]]},
	]

func _row(i: int) -> Rect2:
	# 줄이 많으면(조작 탭, 터치 항목까지) 아래 안내·알림 줄(C.H-52) 위까지 들어가도록 줄 높이를 줄인다
	var h: float = min(ROW_H, (C.H - 54.0 - Y0) / max(1, _items().size()))
	return Rect2(8, Y0 + i * h, C.W - 16, h - 2)

func _tab_rect(i: int) -> Rect2:
	var w := (C.W - 16.0) / tabs.size()
	return Rect2(8 + i * w, 44, w - 2, 22)

func _changed() -> void:
	app.save.flush()
	app.snd.apply_volume()
	app.apply_display()
	app.layout()

func _adjust(it: Dictionary, dir: int) -> void:
	match it.t:
		"slider":
			var lo: float = it.get("min", 0.0)
			var hi: float = it.get("max", 1.0)
			it.d[it.k] = clamp(snappedf(float(it.d[it.k]) + dir * (hi - lo) / 10.0, 0.01), lo, hi)
		"toggle": it.d[it.k] = not it.d[it.k]
		"choice":
			var i: int = it.vals.find(it.d[it.k])
			it.d[it.k] = it.vals[posmod(i + (dir if dir != 0 else 1), it.vals.size())]
		"key": slot = posmod(slot + dir, 2)
	if it.t != "key":
		app.snd.play("select", 0.03)
		_changed()

func _activate(it: Dictionary) -> void:
	match it.t:
		"toggle", "choice": _adjust(it, 0)
		"open":
			app.snd.play("select", 0.03)
			var pe = load("res://game/scenes/padedit.gd").new(app)
			pe.under = under
			app.push(pe)
		"key":
			waiting = true
			msg = "누를 키를 입력하세요 (Esc: 비우기)"
			app.inp.capture = func(k: int):
				waiting = false
				msg = ""
				var keys: Dictionary = app.save.d["keys"]
				if k == KEY_ESCAPE:
					# 일시정지 키만은 비울 수 없다 (빠져나올 방법이 없어진다)
					if it.k != "pause" or slot == 1: keys[it.k][slot] = 0
				else:
					# 다른 동작이 쓰던 키면 그쪽을 비운다
					for a in keys:
						for s in 2:
							if int(keys[a][s]) == k:
								keys[a][s] = 0
								msg = "겹치는 키를 비웠습니다"
					keys[it.k][slot] = k
				app.save.flush()
				app.queue_redraw()
		"text":
			editing = not editing
			if editing:
				var r := _row(sel)
				app.field_open(str(it.d[it.k]), 10, Rect2(110, r.position.y + 1, C.W - 122, r.size.y), HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				app.field_close()
				_changed()
		"action":
			if confirm != it.id:
				confirm = it.id
				msg = "한 번 더 누르면 실행합니다"
				return
			confirm = ""
			match it.id:
				"keys":
					app.save.d["keys"] = Save.defaults()["keys"]
					msg = "키 설정을 기본값으로 되돌렸습니다"
				"tutorial":
					app.save.d.tut_done = false
					msg = "다음 판에서 안내가 다시 나옵니다"
				"progress":
					app.save.reset_progress()
					msg = "진행을 초기화했습니다"
				"all":
					app.save.reset_all()
					msg = "전부 초기화했습니다"
			_changed()
			app.queue_redraw()

func update(_dt: float) -> void:
	build_t = max(0.0, build_t - _dt)
	if build_t <= 0.0: build_taps = 0
	if under:
		under.call(_dt)
		app.buttons_on = false
		if app.scenes[-1] != self: return     # 그사이 강화·결과 화면으로 넘어갔다
	var inp = app.inp
	if waiting: return
	var items := _items()
	if editing:
		var it: Dictionary = items[sel]
		# 글자는 입력칸(app.field)이 받는다 (한글 조합 때문에)
		var s: String = app.field.text
		it.d[it.k] = s
		var outside := false
		for tp in inp.taps:
			if not app.field_rect.has_point(tp): outside = true
		if app.field_done or inp.key_hit(KEY_ENTER) or inp.key_hit(KEY_ESCAPE) or outside:
			if s.strip_edges() == "": it.d[it.k] = "여우"
			_activate(it)
		return
	if inp.back():
		app.save.flush()
		app.pop()
		return
	var nv: Vector2i = inp.nav()
	if inp.key_hit(KEY_Q) or inp.key_hit(KEY_PAGEUP): _set_tab(tab - 1)
	if inp.key_hit(KEY_E) or inp.key_hit(KEY_PAGEDOWN) or inp.key_hit(KEY_TAB): _set_tab(tab + 1)
	for i in tabs.size():
		if inp.tapped(_tab_rect(i)): _set_tab(i)
	items = _items()
	if nv.y != 0:
		sel = posmod(sel + nv.y, items.size() + 1)
		confirm = ""
		msg = ""
	if sel >= items.size():
		if inp.confirm():
			app.save.flush()
			app.pop()
	else:
		var it2: Dictionary = items[sel]
		if nv.x != 0: _adjust(it2, nv.x)
		if inp.confirm(): _activate(it2)
	for i in items.size():
		var r := _row(i)
		if not inp.tapped(r): continue
		sel = i
		var it3: Dictionary = items[i]
		var tx: float = 0.0
		for tp in inp.taps:
			if r.has_point(tp): tx = tp.x
		match it3.t:
			"info":
				# 빌드 글자를 빠르게 다섯 번 누르면 콘솔 (휴대폰에는 콘솔 키가 없다)
				if it3.get("id") == "build":
					build_taps += 1
					build_t = 1.5
					if build_taps >= 5:
						build_taps = 0
						app.open_console()
						return
			"slider": _adjust(it3, -1 if tx < 180 else 1)
			"key":
				slot = 0 if tx < 205 else 1
				_activate(it3)
			_: _activate(it3)
	if inp.tapped(_back_rect()):
		app.save.flush()
		app.pop()

func _set_tab(i: int) -> void:
	tab = posmod(i, tabs.size())
	sel = 0
	confirm = ""
	msg = ""
	app.snd.play("select", 0.03)

func _back_rect() -> Rect2:
	return Rect2(75, C.H - 34, 120, 24)

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("설정 · %s" % tabs[tab], C.W / 2, 12, {"size": "l", "align": "center"})
	# 탭은 아이콘으로 (그림이 없으면 글자)
	var ic: Dictionary = app.assets.icons
	for i in tabs.size():
		var tn: String = TAB_ICONS[i]
		if ic.has(tn): ui.button(_tab_rect(i), "", i == tab, {"icon": ic[tn]})
		else: ui.button(_tab_rect(i), tabs[i], i == tab, {"size": "s"})
	var items := _items()
	var keys: Dictionary = app.save.d["keys"]
	for i in items.size():
		var it: Dictionary = items[i]
		var r := _row(i)
		var on: bool = i == sel
		if on: ui.rect(r.position.x, r.position.y, r.size.x, r.size.y, Color(0.16, 0.1, 0.24, 0.95))
		var y: float = r.position.y + 5
		var lc := Color("ffe9a0") if on else Color.WHITE
		match it.t:
			"info": ui.text(it.label, C.W / 2, y, {"size": "s", "align": "center", "color": Color("8a7a9a")})
			"open":
				ui.text(it.label, 16, y, {"color": lc})
				ui.text("▶", C.W - 16, y, {"align": "right", "color": Color("9affc8")})
			"action": ui.text(("▶ " if confirm == it.id else "") + it.label, 16, y, {"color": Color("ff8a7a") if confirm == it.id else lc})
			"slider":
				ui.text(it.label, 16, y, {"color": lc})
				var lo: float = it.get("min", 0.0)
				var hi: float = it.get("max", 1.0)
				var k: float = (float(it.d[it.k]) - lo) / (hi - lo)
				ui.text("◀", 128, y, {"size": "s", "color": Color("8a7a9a")})
				ui.rect(142, r.position.y + 9, 76, 5, Color("2a2444"))
				ui.rect(142, r.position.y + 9, roundf(76 * k), 5, Color("5fb4ff"))
				ui.text("▶", 222, y, {"size": "s", "color": Color("8a7a9a")})
				ui.text("%d" % roundi(float(it.d[it.k]) * 100), C.W - 14, y + 1, {"size": "s", "align": "right", "color": Color("b8a8c8")})
			"toggle":
				ui.text(it.label, 16, y, {"color": lc})
				ui.text("켬" if it.d[it.k] else "끔", C.W - 16, y, {"align": "right", "color": Color("9affc8") if it.d[it.k] else Color("8a7a9a")})
			"choice":
				ui.text(it.label, 16, y, {"color": lc})
				ui.text("◀ %s ▶" % it.names[max(0, it.vals.find(it.d[it.k]))], C.W - 16, y, {"align": "right", "color": Color("9affc8")})
			"text":
				ui.text(it.label, 16, y, {"color": lc})
				if not (editing and on): ui.text(str(it.d[it.k]), C.W - 16, y, {"align": "right", "color": Color("9affc8")})   # 입력 중에는 app.field 가 그린다
			"key":
				ui.text(it.label, 16, y, {"color": lc})
				for s in 2:
					var kr := Rect2(150 + s * 56, r.position.y + 2, 52, r.size.y - 4)
					var hot: bool = on and slot == s
					ui.panel(kr.position.x, kr.position.y, kr.size.x, kr.size.y, Color("ffd24a") if hot else Color("3a3048"))
					ui.text("…" if hot and waiting else Inp.key_name(int(keys[it.k][s])), kr.position.x + kr.size.x / 2, kr.position.y + floorf((kr.size.y - 10.0) / 2.0) - 1.0, {"size": "s", "align": "center", "color": Color("ffe9a0") if hot else Color("d8c8e8")})
	if msg != "": ui.text(msg, C.W / 2, C.H - 52, {"size": "s", "align": "center", "color": Color("ffd24a")})
	ui.button(_back_rect(), "돌아가기", sel >= items.size())
	# 알림이 있으면 탭 안내는 감춘다 (같은 자리)
	if msg == "" and not app.inp.touch_seen: ui.text("Q / E  탭 바꾸기", C.W / 2, C.H - 50, {"size": "s", "align": "center", "color": Color("6a5a7a")})

func state() -> Dictionary:
	return {"screen": "settings", "tab": tab, "sel": sel}
