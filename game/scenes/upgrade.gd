# 강화 고르기 (구역마다 두 번: 중간 mid, 보스 뒤). 코옵에서는 각자 고르고, 모두 고르면 이어 가거나 다음 구역으로 간다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const CARD := {"x": 8.0, "w": 254.0, "h": 84.0, "y0": 170.0, "gap": 92.0}

var app
var play
var g
var p
var choices: Array = []
var sel := 0
var t := 0.0
var picked := false
var mid := false

func _init(a, play_, mid_ := false) -> void:
	app = a
	play = play_
	mid = mid_
	g = play.g
	p = g.me
	choices = g.roll_upgrades(p, 3)
	app.snd.duck(true)

func _rect(i: int) -> Rect2:
	return Rect2(CARD.x, CARD.y0 + i * CARD.gap, CARD.w, CARD.h)

func update(dt: float) -> void:
	t += dt
	if play.coop:
		play.pump_in()
		play.pump_out()
	if picked or choices.is_empty():
		_wait()
		return
	if t < 0.4: return
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, choices.size())
	var go: bool = inp.confirm()
	for i in choices.size():
		if inp.tapped(_rect(i)):
			sel = i
			go = true
	if go:
		var u: Dictionary = choices[sel]
		g.apply_upgrade(p, u.id)
		picked = true
		if play.coop and app.net.coop():
			if g.mode == "host": app.net.send("ev", [["up", p.idx, u.id]])
			else: app.net.send("req", [["up", u.id]])

func _wait() -> void:
	if g.mode == "guest":
		# 호스트가 다음 구역을 열면 닫힌다
		if g.ended == "": _close()
		return
	for q in g.players:
		if not q.gone and int(q.get_meta("chose", -1)) != g.pick_n: return
	# 마지막 일반 구역 뒤: 히든 세계가 열려 있으면 갈림길에서 고른다 (코옵은 호스트가 고른다)
	if not mid and g.zone == C.ZONES - 1:
		var opts: Array = preload("res://game/content/index.gd").hidden_open(app.save.d, g.run_worlds, play.coop)
		if not opts.is_empty():
			app.pop()
			app.push(load("res://game/scenes/fork.gd").new(app, play, opts))
			return
	if mid: g.resume_mid()
	else: g.next_zone()
	play.pump_out()
	_close()

func _close() -> void:
	app.snd.duck(false)
	play.handled_end = false
	app.pop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.9)
	ui.text("숨 고르기" if mid else "구역 돌파!", C.W / 2, 16, {"size": "l", "align": "center", "color": Color("ffe46a")})
	var por: Dictionary = app.assets.chars[p.look].portraits
	ui.portrait(por.get("smile", por.base), 8, 50, 96, Color.WHITE, p.def.color)
	ui.panel(110, 60, C.W - 118, 76, p.def.color)
	ui.text(p.def.name, 116, 66, {"size": "s", "color": p.def.color})
	ui.text(ui.wrap("기다리는 중…" if picked else "힘이 하나 더 깨어나려 해. 어느 걸로 할까?", C.W - 132), 116, 82)
	if picked:
		var wt := "상대가 고르는 중…" if play.coop else ""
		if play.coop and g.mode == "guest" and not mid and g.zone == C.ZONES - 1: wt = "호스트가 고른 뒤 갈림길을 정합니다…"
		ui.text(wt, C.W / 2, 260, {"align": "center", "color": Color("b8a8c8")})
		return
	ui.text("강화를 하나 고르세요", C.W / 2, 152, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	for i in choices.size():
		var u: Dictionary = choices[i]
		var r := _rect(i)
		var on: bool = i == sel
		var lv: int = p.up[u.id]
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else Color("5a4a7a"), Color(0.14, 0.09, 0.2, 0.96) if on else Color(0.07, 0.05, 0.11, 0.94))
		ui.text(u.branch, r.position.x + 8, r.position.y + 7, {"size": "s", "color": Color("8ad4ff")})
		var tag := "공용" if u.get("common", false) else "새 강화"
		if u.get("instant", false): tag = "바로 적용"
		elif lv > 0: tag = "%d단계 → %d단계" % [lv, lv + 1]
		ui.text(tag, r.end.x - 8, r.position.y + 7, {"size": "s", "align": "right", "color": Color("ffd24a") if lv == 0 else Color("9affc8")})
		ui.text(u.name, r.position.x + 8, r.position.y + 22, {"color": Color("ffe9a0") if on else Color.WHITE})
		ui.text(ui.wrap(u.desc.call(lv + 1), r.size.x - 16, "s"), r.position.x + 8, r.position.y + 42, {"size": "s", "color": Color("d8c8e8"), "lh": 13})

func state() -> Dictionary:
	return {"screen": "upgrade", "choices": choices.map(func(u): return u.id), "picked": picked}
