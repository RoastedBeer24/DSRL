# 다음 구역 고르기: 구역 보스 뒤의 강화를 고르면 나온다 (첫 구역과 최종 구역 앞은 아니다. 보스 러시에도 없다).
# 아직 안 나온 구역 중 무작위로 뽑힌 둘에서 하나를 고르거나, '무작위 진입'으로 둘 중 아무 데나 간다. 코옵에서는 호스트만 고른다.
# 카드에는 그 구역의 맵과 환경 기믹, 만나 본 보스의 이름이 보인다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Envs = preload("res://game/content/envs.gd")
const CARD := {"x": 8.0, "y": 74.0, "w": 124.0, "h": 318.0, "gap": 130.0, "map": 160.0}
const RAND_BTN := Rect2(55, 404, 160, 30)

var app
var play
var g
var opts: Array = []      # [{world, tex, env, bosses}]
var sel := 0              # 0·1 카드, 2 무작위 진입
var t := 0.0
var done := false

func _init(a, play_) -> void:
	app = a
	play = play_
	g = play.g
	for w in g.roll_zones(2): opts.append(_opt(w))
	app.snd.duck(true)

func _opt(w) -> Dictionary:
	var names: Array = Content.zone_bosses(w).map(func(d): return d.name if int(app.save.d.codex.get(d.id, {}).get("met", 0)) > 0 else "???")
	return {"world": w, "tex": load("res://assets/bg/%s-a.png" % w.id), "env": Envs.texts(w.id), "bosses": names}

func _rect(i: int) -> Rect2:
	return Rect2(CARD.x + i * CARD.gap, CARD.y, CARD.w, CARD.h)

func update(dt: float) -> void:
	t += dt
	if play.coop:
		play.pump_in()
		play.pump_out()
	if done or t < 0.5: return
	var inp = app.inp
	var nv: Vector2i = inp.nav()
	var ns := sel
	if nv.y > 0: ns = 2
	elif nv.y < 0 and sel == 2: ns = 0
	elif nv.x != 0 and opts.size() > 1: ns = 0 if sel == 1 or (sel == 2 and nv.x < 0) else 1
	if ns != sel:
		sel = ns
		app.snd.play("select", 0.05)
	var go: bool = inp.confirm()
	for i in opts.size():
		if inp.tapped(_rect(i)):
			sel = i
			go = true
	if inp.tapped(RAND_BTN):
		sel = 2
		go = true
	if not go: return
	done = true
	app.snd.play("powerup")
	g.next_zone("", opts[sel if sel < opts.size() else g.rng.randi() % opts.size()].world.id)
	play.pump_out()
	app.snd.duck(false)
	play.handled_end = false
	app.pop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	var k: float = clampf(t / 0.4, 0.0, 1.0)
	ui.dim(0.95 * k)
	ui.text("깊이 %d층" % (g.deep_n + 1) if g.deep_on else "다음 구역", C.W / 2, 22, {"size": "l", "align": "center", "color": Color(1.0, 0.9, 0.6, k)})
	ui.text("어느 쪽으로 내려갈까?" if g.deep_on else "어느 하늘로 갈까?", C.W / 2, 50, {"size": "s", "align": "center", "color": Color(0.85, 0.78, 0.92, k)})
	for i in opts.size():
		var o: Dictionary = opts[i]
		var r := _rect(i)
		var on: bool = i == sel
		var col := Color(o.world.bg[3])
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else col.darkened(0.45), Color(0.05, 0.03, 0.08, 0.95 * k))
		# 맵: 실제 구역 배경을 그대로 천천히 흘려 보인다
		var m := Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6.0, CARD.map))
		var top: float = fposmod(-t * (24.0 if on else 10.0), 960.0)
		var src := Rect2((270.0 - m.size.x) * 0.5 * 2.0, top * 2.0, m.size.x * 2.0, m.size.y * 2.0)
		var over: float = src.end.y - 1920.0
		var tint := Color(1, 1, 1, k) if on else Color(0.55, 0.52, 0.62, k)
		if over > 0.0:
			var h1: float = src.size.y - over
			c.draw_texture_rect_region(o.tex, Rect2(m.position, Vector2(m.size.x, h1 / 2.0)), Rect2(src.position, Vector2(src.size.x, h1)), tint)
			c.draw_texture_rect_region(o.tex, Rect2(m.position + Vector2(0, h1 / 2.0), Vector2(m.size.x, over / 2.0)), Rect2(src.position.x, 0.0, src.size.x, over), tint)
		else: c.draw_texture_rect_region(o.tex, m, src, tint)
		for j in 12: c.draw_rect(Rect2(m.position.x, m.end.y - 24.0 + j * 2.0, m.size.x, 2.0), Color(0.05, 0.03, 0.08, j / 11.0 * k))
		var y: float = m.end.y + 4.0
		var nm: String = ui.wrap(o.world.name, r.size.x - 12.0, "s")
		ui.text(nm, r.get_center().x, y, {"size": "s", "align": "center", "color": Color("ffe9a0") if on else Color.WHITE, "lh": 13})
		y += 13.0 * (nm.count("\n") + 1) + 5.0
		for en in o.env:   # 이득(초록)과 손해(주황)
			var ds: String = ui.wrap(en[1], r.size.x - 14.0, "s")
			ui.text(en[0], r.position.x + 7.0, y, {"size": "s", "color": en[2]})
			ui.text(ds, r.position.x + 7.0, y + 12.0, {"size": "s", "color": Color("d8c8e8"), "lh": 12})
			y += 12.0 + 12.0 * (ds.count("\n") + 1) + 4.0
		ui.text(ui.wrap("보스 " + "·".join(o.bosses), r.size.x - 14.0, "s"), r.position.x + 7.0, y, {"size": "s", "color": Color("ff9ab0"), "lh": 12})
	ui.button(RAND_BTN, "무작위 진입", sel == 2)
	ui.text("둘 중 아무 데나 들어갑니다", C.W / 2, 440, {"size": "s", "align": "center", "color": Color("ffd24a") if sel == 2 else Color(0.55, 0.48, 0.65, k)})

func state() -> Dictionary:
	return {"screen": "zonepick", "sel": sel, "opts": opts.map(func(o): return o.world.id)}
