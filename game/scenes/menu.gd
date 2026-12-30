# 타이틀 화면에서 여는 고르기 창. "go" 출격(보통·보스 러시·대전·시험장), "log" 기록실(도감·배지·회상록·기록).
# 줄마다 이름과 한 줄 설명이 있다. 출격은 마지막에 고른 방식이 먼저 잡혀 있어 두 번만 누르면 시작한다 (save 의 go)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")
const X := 20.0
const Y := 128.0
const H := 44.0
const GAP := 50.0
const CLOSE := Rect2(85, 338, 100, 26)
const ROWS := {
	"go": [["solo", "보통", "구역을 지나 균열의 근원까지 내려간다"], ["rush", "보스 러시", "웨이브 없이 보스만 잇달아 싸운다"],
		["duel", "대전", "봇과 보스·도전자를 번갈아 맡는다"], ["lab", "시험장", "허수아비에게 캐릭터와 카드를 써 본다"]],
	"log": [["codex", "도감", "만난 보스와 적, 구역 기믹, 카드"], ["badges", "배지", "보스마다 캐릭터마다 딴 배지"],
		["memoir", "회상록", "본 이야기와 들어 본 곡"], ["history", "기록", "지난 판과 통계"]],
}

var app
var kind := "go"
var rows: Array = []
var sel := 0
var t := 0.0
var msg := ""
var msg_t := 0.0

func _init(a, k: String) -> void:
	app = a
	kind = k
	rows = ROWS[k]
	if k == "go":
		for i in rows.size():
			if rows[i][0] == str(app.save.d.get("go", "solo")): sel = i
		if _why(rows[sel][0]) != "": sel = 0

func _ch():
	var ch = Content.character(app.save.d["char"])
	return ch if ch != null else Content.characters()[0]

## 고를 수 없는 까닭. 고를 수 있으면 빈 글자
func _why(id: String) -> String:
	if id == "rush" and not Content.rush_open(app.save.d): return "니힐을 한 번 쓰러뜨리면 열린다"
	return ""

func _rect(i: int) -> Rect2:
	return Rect2(X, Y + i * GAP, C.W - X * 2.0, H)

func _depth() -> int:
	return clampi(int(app.save.d.get("depth", 0)), 0, int(app.save.d.get("depth_max", 0)))

func update(dt: float) -> void:
	t += dt
	msg_t = maxf(0.0, msg_t - dt)
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, rows.size() + 1)
	var go := -1
	if inp.confirm(): go = sel
	for i in rows.size():
		if inp.tapped(_rect(i)):
			sel = i
			go = i
	if inp.back() or inp.tapped(CLOSE) or go == rows.size():
		app.snd.play("select")
		app.pop()
		return
	if go < 0: return
	app.snd.play("select")
	var id: String = rows[go][0]
	var why := _why(id)
	if why != "":
		msg = why
		msg_t = 2.5
		return
	if kind == "go" and app.save.d.get("go", "") != id:
		app.save.d["go"] = id
		app.save.flush()
	if id == "solo" or id == "rush":
		var g = Run.new(app, [Content.formed(app.save.d, _ch())], randi(), "solo", 0, [app.save.d["name"]], [], id == "rush", {"depth": _depth()})
		app.replace(load("res://game/scenes/play.gd").new(app, g))
	else: app.push(load("res://game/scenes/%s.gd" % id).new(app))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.92)
	var ch = _ch()
	ui.text("출격" if kind == "go" else "기록실", C.W / 2, 62, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	if kind == "go":
		var dv := _depth()
		ui.text(ch.name + (" · 심도 %d" % dv if dv > 0 else ""), C.W / 2, 96, {"align": "center", "color": ch.color})
	for i in rows.size():
		var r := _rect(i)
		var lk: bool = _why(rows[i][0]) != ""
		ui.button(r, "", i == sel)
		ui.text(rows[i][1], r.position.x + 18, r.position.y + 7, {"color": Color("8a7a9a") if lk else Color("ffe9a0") if i == sel else Color.WHITE})
		ui.text(_why(rows[i][0]) if lk else rows[i][2], r.position.x + 18, r.position.y + 25, {"size": "s", "color": Color("8a7a9a") if lk else Color("c8b8d8")})
	ui.button(CLOSE, "뒤로", sel == rows.size())
	if msg_t > 0.0: ui.text(msg, C.W / 2, 372, {"size": "s", "align": "center", "color": Color("ffd24a")})

func state() -> Dictionary:
	return {"screen": "menu", "kind": kind, "sel": sel, "id": rows[sel][0] if sel < rows.size() else "back"}
