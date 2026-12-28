# 보스 연습: 한 번 쓰러뜨린 보스와 바로 싸운다. 도감 상세의 '연습'에서 열고, 싸움이 끝나면 다시 여기로 돌아온다.
# 고르는 것: 시작 페이즈, 구역(난이도. 최종·히든 보스는 언제나 마지막 구역), 강화(없음 / 그 구역까지 무작위).
# 보상·도감·배지·판 기록은 없다. 같이 하기에서는 방장이 방에서 고른다 (lobby.gd)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")

var app
var pr: Dictionary          # { boss, phase, zone, ups }
var def: Dictionary
var final := false
var sel := 0
var t := 0.0
var last := ""              # 방금 끝난 싸움 (승리·패배)
const ROWS := 3             # 페이즈, 구역, 강화
const START := Rect2(30, 404, 100, 26)
const CLOSE := Rect2(140, 404, 100, 26)

func _init(a, pr_: Dictionary, last_ := "") -> void:
	app = a
	pr = pr_.duplicate()
	last = last_
	var f: Dictionary = Run.find_fight(str(pr.get("boss", "")))
	def = f.get("def", {})
	final = f.has("world") and f.world.final
	pr.phase = clampi(int(pr.get("phase", 0)), 0, maxi(0, def.get("phases", [0]).size() - 1))
	pr.zone = clampi(int(pr.get("zone", 1)), 1, C.ZONES)
	pr.ups = bool(pr.get("ups", false))
	app.snd.music("title")

func _row(i: int) -> Rect2:
	return Rect2(20, 250 + i * 34, C.W - 40, 28)

func _arrow(i: int, dir: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.position.x + (r.size.x - 34 if dir > 0 else 104), r.position.y + 2, 30, 24)

func _change(i: int, dir: int) -> void:
	match i:
		0: pr.phase = posmod(int(pr.phase) + dir, def.phases.size())
		1:
			if final: return
			pr.zone = 1 + posmod(int(pr.zone) - 1 + dir, C.ZONES)
		2: pr.ups = not pr.ups
	app.snd.play("pop")

func _phase_name(k: int) -> String:
	var names: Array = def.get("phase_names", [])
	return "%d  %s" % [k + 1, names[k] if k < names.size() else "페이즈 %d" % (k + 1)]

func update(dt: float) -> void:
	t += dt
	if def.is_empty():
		app.pop()
		return
	var inp = app.inp
	var nv: Vector2i = inp.nav()
	sel = posmod(sel + nv.y, ROWS + 1)
	if nv.x != 0 and sel < ROWS: _change(sel, nv.x)
	for i in ROWS:
		for d in [-1, 1]:
			if inp.tapped(_arrow(i, d)):
				sel = i
				_change(i, d)
	if inp.back() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()
		return
	if inp.tapped(START) or (inp.confirm() and sel == ROWS):
		_go()

func _go() -> void:
	var ch = Content.character(app.save.d["char"])
	if ch == null or Content.locked(app.save.d, ch): ch = Content.characters()[0]
	app.snd.play("select")
	var g = Run.new(app, [Content.formed(app.save.d, ch)], randi(), "solo", 0, [app.save.d["name"]], [], false, {"practice": pr})
	app.replace(load("res://game/scenes/play.gd").new(app, g))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("보스 연습", C.W / 2, 16, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	if def.is_empty(): return
	var col := Color(def.color)
	var por: Dictionary = app.assets.bosses[def.id].portraits
	ui.portrait(por.get("base"), C.W / 2 - 48, 52, 96, Color.WHITE, col)
	ui.text("%s  %s" % [def.get("title", ""), def.name], C.W / 2, 154, {"align": "center", "color": col})
	var ch = Content.character(app.save.d["char"])
	if ch: ui.text("내 캐릭터  %s" % ch.name, C.W / 2, 174, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	ui.text("보상·도감·배지·판 기록은 남지 않습니다", C.W / 2, 192, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	if last != "": ui.text("방금 연습: " + last, C.W / 2, 222, {"align": "center", "color": Color("9affc8") if last == "승리" else Color("ff8a7a")})
	var vals := [_phase_name(int(pr.phase)), "마지막 구역" if final else "구역 %d" % int(pr.zone), "무작위" if pr.ups else "없음"]
	var labels := ["시작 페이즈", "구역", "강화"]
	for i in ROWS:
		var r := _row(i)
		var on: bool = sel == i
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else Color("5a4a7a"))
		ui.text(labels[i], r.position.x + 8, r.position.y + 8, {"size": "s", "color": Color("b8a8c8")})
		var lk: bool = i == 1 and final
		if not lk:
			ui.text("◀", _arrow(i, -1).get_center().x, r.position.y + 7, {"size": "s", "align": "center", "color": col})
			ui.text("▶", _arrow(i, 1).get_center().x, r.position.y + 7, {"size": "s", "align": "center", "color": col})
		var vx: float = (_arrow(i, -1).end.x + _arrow(i, 1).position.x) / 2.0
		var v: String = vals[i]
		ui.text(v, vx, r.position.y + 7, {"size": ui.fit(v, _arrow(i, 1).position.x - _arrow(i, -1).end.x - 4, ["m", "s"]), "align": "center", "color": Color("8a7a9a") if lk else Color.WHITE})
	ui.button(START, "시작", sel == ROWS)
	ui.button(CLOSE, "닫기", false)

func state() -> Dictionary:
	return {"screen": "practice", "boss": def.get("id", ""), "phase": pr.phase, "zone": pr.zone, "ups": pr.ups}
