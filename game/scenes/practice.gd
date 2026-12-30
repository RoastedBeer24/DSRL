# 보스 연습: 한 번 쓰러뜨린 보스와 바로 싸운다. 도감 상세의 '연습'에서 열고, 싸움이 끝나면 다시 여기로 돌아온다.
# 고르는 것: 시작 페이즈, 구역(난이도. 최종·히든 보스는 언제나 마지막 구역), 심도(연 단계까지), 강화(없음 / 그 구역까지 무작위 / 직접 고르기: 시험장의 카드 화면 lab.gd).
# 보상·도감·배지·판 기록은 없다. 같이 하기에서는 방장이 방에서 고른다 (lobby.gd)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")
const Lab = preload("res://game/scenes/lab.gd")

var app
var pr: Dictionary          # { boss, phase, zone, depth, ups, cards } (run.gd practice)
static var memo := {}       # 지난번에 고른 구역·심도·강화
var def: Dictionary
var final := false
var sel := 0
var t := 0.0
var last := ""              # 방금 끝난 싸움 (승리·패배)
const UPS := ["없음", "무작위", "직접 고르기"]
const START := Rect2(30, 410, 100, 26)
const CLOSE := Rect2(140, 410, 100, 26)

func _init(a, pr_: Dictionary, last_ := "") -> void:
	app = a
	pr = memo.duplicate()
	pr.merge(pr_, true)
	last = last_
	var f: Dictionary = Run.find_fight(str(pr.get("boss", "")))
	def = f.get("def", {})
	final = f.has("world") and f.world.final
	pr.phase = clampi(int(pr.get("phase", 0)), 0, maxi(0, def.get("phases", [0]).size() - 1))
	pr.zone = clampi(int(pr.get("zone", 1)), 1, C.ZONES)
	pr.depth = clampi(int(pr.get("depth", 0)), 0, int(app.save.d.depth_max))
	pr.ups = clampi(int(pr.get("ups", 0)), 0, 2)
	if last_ != "": sel = _rows()   # 방금 싸웠으면 '시작'에 두어 바로 다시
	app.snd.music("title")

## 줄 수: 페이즈, 구역, 심도, 강화, (직접 고르기면) 카드 고르기
func _rows() -> int:
	return 5 if int(pr.ups) == 2 else 4

func _ch():
	var ch = Content.character(app.save.d["char"])
	return Content.characters()[0] if ch == null or Content.locked(app.save.d, ch) else ch

func _row(i: int) -> Rect2:
	return Rect2(20, 238 + i * 32, C.W - 40, 28)

func _arrow(i: int, dir: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.position.x + (r.size.x - 32 if dir > 0 else 78), r.position.y + 2, 30, 24)

func _change(i: int, dir: int) -> void:
	match i:
		0: pr.phase = posmod(int(pr.phase) + dir, def.phases.size())
		1:
			if final: return
			pr.zone = 1 + posmod(int(pr.zone) - 1 + dir, C.ZONES)
		2:
			if int(app.save.d.depth_max) <= 0: return
			pr.depth = posmod(int(pr.depth) + dir, int(app.save.d.depth_max) + 1)
		3: pr.ups = posmod(int(pr.ups) + dir, 3)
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
	sel = posmod(sel + nv.y, _rows() + 1)
	if nv.x != 0 and sel < 4: _change(sel, nv.x)
	for i in 4:
		for d in [-1, 1]:
			if inp.tapped(_arrow(i, d)):
				sel = i
				_change(i, d)
	if inp.back() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()
		return
	if _rows() == 5 and (inp.tapped(_row(4)) or (inp.confirm() and sel == 4)):
		app.snd.play("select")
		app.push(Lab.new(app, true))
		return
	if inp.tapped(START) or (inp.confirm() and sel == _rows()):
		_go()

func _go() -> void:
	var ch = Content.formed(app.save.d, _ch())
	app.snd.play("select")
	pr.erase("cards")
	if int(pr.ups) == 2: pr.cards = Lab.cards_of(ch).duplicate()
	memo = {"zone": pr.zone, "depth": pr.depth, "ups": pr.ups}
	var g = Run.new(app, [ch], randi(), "solo", 0, [app.save.d["name"]], [], false, {"practice": pr})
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
	var ch = _ch()
	if ch: ui.text("내 캐릭터  %s" % ch.name, C.W / 2, 174, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	ui.text("보상·도감·배지·판 기록은 남지 않습니다", C.W / 2, 192, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	if last != "": ui.text("방금 연습: " + last, C.W / 2, 212, {"align": "center", "color": Color("9affc8") if last == "승리" else Color("ff8a7a")})
	var vals := [_phase_name(int(pr.phase)), "마지막 구역" if final else "구역 %d" % int(pr.zone), "없음" if int(pr.depth) == 0 else "심도 %d" % int(pr.depth), UPS[int(pr.ups)]]
	var labels := ["시작 페이즈", "구역", "심도", "강화"]
	for i in 4:
		var r := _row(i)
		var on: bool = sel == i
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else Color("5a4a7a"))
		ui.text(labels[i], r.position.x + 8, r.position.y + 8, {"size": "s", "color": Color("b8a8c8")})
		var lk: bool = (i == 1 and final) or (i == 2 and int(app.save.d.depth_max) <= 0)
		if not lk:
			ui.text("◀", _arrow(i, -1).get_center().x, r.position.y + 7, {"size": "s", "align": "center", "color": col})
			ui.text("▶", _arrow(i, 1).get_center().x, r.position.y + 7, {"size": "s", "align": "center", "color": col})
		var vx: float = (_arrow(i, -1).end.x + _arrow(i, 1).position.x) / 2.0
		var v: String = vals[i]
		ui.text(v, vx, r.position.y + 7, {"size": ui.fit(v, _arrow(i, 1).position.x - _arrow(i, -1).end.x - 4, ["m", "s"]), "align": "center", "color": Color("8a7a9a") if lk else Color.WHITE})
	if _rows() == 5:
		var n: int = Lab.cards_of(Content.formed(app.save.d, ch)).values().reduce(func(a, b): return a + b, 0)
		ui.button(_row(4), "카드 고르기 (%d장)" % n if n > 0 else "카드 고르기", sel == 4, {"size": "s"})
	ui.button(START, "시작", sel == _rows())
	ui.button(CLOSE, "닫기", false)

func state() -> Dictionary:
	return {"screen": "practice", "boss": def.get("id", ""), "phase": pr.phase, "zone": pr.zone, "depth": pr.depth, "ups": pr.ups, "sel": sel}
