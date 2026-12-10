# 콘솔: 테스트용 명령 입력 창. PC 는 콘솔 키(기본 `), 휴대폰은 설정의 빌드 글자를 다섯 번 누르면 열린다.
# 열려 있는 동안 아래 장면은 멈춘다 (같이 하기 중에는 열지 않는다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")

const HELP := [
	"/unlock all   모든 해금 요소를 푼다",
	"/lock all     해금을 모두 되돌린다",
	"/stones 수    차원석을 그 수로 맞춘다",
	"/help         명령 목록",
]

var app
var editing := true       # main 이 전역 단축키(음소거 등)를 받지 않게 한다
var line := ""
var lines: Array = []       # [글, 색]
var t := 0.0
var skip := true          # 연 직후의 콘솔 키 글자(`)는 받지 않는다

func _init(a) -> void:
	app = a
	_out("명령을 입력하세요. /help 로 목록을 봅니다.", Color("8a7a9a"))
	if app.mobile: DisplayServer.virtual_keyboard_show("")

func _out(s: String, col := Color("d8c8e8")) -> void:
	lines.append([s, col])
	while lines.size() > 12: lines.pop_front()

func _close() -> void:
	if app.mobile: DisplayServer.virtual_keyboard_hide()
	app.pop()

func _close_rect() -> Rect2:
	return Rect2(C.W - 52, 6, 46, 18)

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	if inp.key_hit(KEY_ESCAPE) or inp.tapped(_close_rect()) or (not skip and inp.hit("console")):
		_close()
		return
	var typed: String = inp.text_input
	if skip:
		typed = typed.replace("`", "")
		skip = false
	if inp.hit("console"): typed = typed.replace("`", "")
	line = (line + typed).substr(0, 40)
	if inp.key_hit(KEY_BACKSPACE): line = line.substr(0, max(0, line.length() - 1))
	if inp.key_hit(KEY_ENTER) or inp.key_hit(KEY_KP_ENTER):
		var cmd := line.strip_edges()
		line = ""
		if cmd != "":
			_out("> " + cmd, Color("ffe9a0"))
			run(cmd)

## 명령 하나를 실행한다.
func run(cmd: String) -> void:
	var w: PackedStringArray = cmd.to_lower().split(" ", false)
	var d: Dictionary = app.save.d
	match w[0]:
		"/help":
			for h in HELP: _out(h)
		"/unlock":
			if w.size() < 2 or w[1] != "all":
				_out("쓰는 법: /unlock all", Color("ff8a7a"))
				return
			var n := 0
			for id in Content.lockables():
				if not d.unlocked.has(id):
					d.unlocked.append(id)
					n += 1
			app.save.flush()
			_out("모두 해금했습니다 (새로 %d개)" % n, Color("9affc8"))
		"/lock":
			if w.size() < 2 or w[1] != "all":
				_out("쓰는 법: /lock all", Color("ff8a7a"))
				return
			d.unlocked = []
			app.save.flush()
			_out("해금을 모두 되돌렸습니다", Color("9affc8"))
		"/stones":
			if w.size() < 2 or not w[1].is_valid_int():
				_out("쓰는 법: /stones 수", Color("ff8a7a"))
				return
			d.stones = max(0, int(w[1]))
			app.save.flush()
			_out("차원석: %d" % d.stones, Color("9affc8"))
		_:
			_out("알 수 없는 명령입니다. /help 를 입력해 보세요.", Color("ff8a7a"))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.rect(0, 0, C.W, 230, Color(0.03, 0.02, 0.06, 0.93))
	ui.rect(0, 230, C.W, 1, Color("5a4a7a"))
	ui.text("콘솔", 8, 8, {"color": Color("ffe9a0")})
	ui.button(_close_rect(), "닫기", false, {"size": "s"})
	for i in lines.size():
		ui.text(lines[i][0], 8, 32 + i * 14, {"size": "s", "color": lines[i][1]})
	var cur := "_" if int(t * 2.0) % 2 == 0 else " "
	ui.text("> " + line + cur, 8, 212, {"color": Color.WHITE})

func state() -> Dictionary:
	return {"screen": "console", "lines": lines.map(func(l): return l[0])}
