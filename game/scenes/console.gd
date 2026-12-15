# 콘솔: 테스트용 명령 입력 창. PC 는 콘솔 키(기본 `), 휴대폰은 설정의 빌드 글자를 다섯 번 누르면 열린다.
# 열려 있는 동안 아래 장면은 멈춘다 (같이 하기 중에는 열지 않는다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")

const HELP := [
	"/unlock all   모든 해금 요소를 푼다 (도감 전부 포함)",
	"/lock all     해금을 모두 되돌린다",
	"/stones 수    차원석을 그 수로 맞춘다",
	"/noelburst a|b  노엘 버스트 시안 (a 빗자루 대소동, b 유성 마법진)",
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
	app.field_open("", 40, Rect2(20, 207, C.W - 28, 18), HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE)

func _out(s: String, col := Color("d8c8e8")) -> void:
	lines.append([s, col])
	while lines.size() > 12: lines.pop_front()

func _close() -> void:
	app.field_close()
	app.pop()

func _close_rect() -> Rect2:
	return Rect2(C.W - 52, 6, 46, 18)

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	if inp.key_hit(KEY_ESCAPE) or inp.tapped(_close_rect()) or (not skip and inp.hit("console")):
		_close()
		return
	skip = false
	# 글자는 입력칸(app.field)이 받는다. 콘솔 키 글자(`)는 지운다
	var f: LineEdit = app.field
	if f.text.contains("`"):
		f.text = f.text.replace("`", "")
		f.caret_column = f.text.length()
	line = f.text
	if app.field_done or inp.key_hit(KEY_ENTER) or inp.key_hit(KEY_KP_ENTER):
		app.field_done = false
		var cmd := line.strip_edges()
		line = ""
		f.text = ""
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
			d.codex_all = true
			app.save.flush()
			_out("모두 해금했습니다 (새로 %d개)" % n, Color("9affc8"))
		"/lock":
			if w.size() < 2 or w[1] != "all":
				_out("쓰는 법: /lock all", Color("ff8a7a"))
				return
			d.unlocked = []
			d.codex_all = false
			app.save.flush()
			_out("해금을 모두 되돌렸습니다", Color("9affc8"))
		"/stones":
			if w.size() < 2 or not w[1].is_valid_int():
				_out("쓰는 법: /stones 수", Color("ff8a7a"))
				return
			d.stones = max(0, int(w[1]))
			app.save.flush()
			_out("차원석: %d" % d.stones, Color("9affc8"))
		"/noelburst":
			var ch = Content.character("noel")
			if ch == null or w.size() < 2 or not (w[1] in ["a", "b"]):
				_out("쓰는 법: /noelburst a|b", Color("ff8a7a"))
				return
			ch.burst_variant = w[1].to_upper()
			_out("노엘 버스트: %s" % ("빗자루 대소동" if w[1] == "a" else "유성 마법진"), Color("9affc8"))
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
	ui.text(">", 8, 212, {"color": Color.WHITE})   # 입력 글자는 app.field 가 그린다

func state() -> Dictionary:
	return {"screen": "console", "lines": lines.map(func(l): return l[0])}
