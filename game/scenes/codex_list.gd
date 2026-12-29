# 도감의 '적'과 '기믹' 칸. 구역마다 묶은 한 줄짜리 목록이고, 위의 칸 단추(보스 / 적 / 기믹)는 codex.gd 와 함께 쓴다.
# 만난 것만 보인다(save.d.foes·envs). 그 구역의 보스를 만난 적이 있으면 웨이브의 적과 기믹도 이미 지나온 것으로 본다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Bestiary = preload("res://game/content/bestiary.gd")
const Envs = preload("res://game/content/envs.gd")
const D = preload("res://game/run/draw.gd")
const TABS := ["보스", "적", "기믹"]
const BG := Color(0.05, 0.03, 0.09)
const HEAD := 15.0
const LG := 3.0
const PIC := 38.0

var app
var opaque := true
var tab := 1
var rows: Array = []      # {head(구역 이름), col} 또는 {kind "foe"|"env", id, name, text, world, ok, y, h, …}
var total_h := 0.0
var view := Rect2(0, 56, C.W, 384.0)
var close_btn := Rect2(85, 446, 100, 24)
var scroll := 0.0
var goal := 0.0
var vel := 0.0
var t := 0.0
var found := 0
var all := 0
var _ptr := {}

static func _tab_r(i: int) -> Rect2:
	return Rect2(8 + i * 58, 32, 56, 20)

static func draw_tabs(a, cur: int, got: int, n: int) -> void:
	a.ui.text("도감", C.W / 2, 4, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	for i in TABS.size(): a.ui.button(_tab_r(i), TABS[i], i == cur, {"size": "s"})
	a.ui.text("발견 %d / %d" % [got, n], C.W - 8, 36, {"size": "s", "align": "right", "color": Color("b8a8c8")})

## 칸을 바꿨으면 true (장면을 갈아 끼운다). 키는 Q / E
static func tab_input(a, cur: int) -> bool:
	var to := cur
	for i in TABS.size(): if a.inp.tapped(_tab_r(i)): to = i
	if a.inp.key_hit(KEY_Q): to = posmod(cur - 1, TABS.size())
	if a.inp.key_hit(KEY_E): to = posmod(cur + 1, TABS.size())
	if to == cur: return false
	a.snd.play("select")
	a.pop()
	a.push(load("res://game/scenes/codex.gd").new(a) if to == 0 else load("res://game/scenes/codex_list.gd").new(a, to))
	return true

func _init(a, tab_ := 1) -> void:
	app = a
	tab = tab_
	var d: Dictionary = app.save.d
	var y := 0.0
	for w in Content.all_worlds():
		if w.get("wip"): continue
		var its: Array = []
		var been: bool = _been(w)
		if tab == 1:
			for f in Bestiary.FOES.get(w.id, []):
				var ok: bool = d.codex_all or d.foes.has(f[0]) or (been and f.size() < 4)
				its.append({"kind": "foe", "id": f[0], "name": f[1], "text": f[2], "ok": ok, "boss": f.size() > 3, "n": int(d.foes.get(f[0], 0))})
		else:
			for e in Bestiary.envs_of(w.id):
				its.append({"kind": "env", "id": e, "name": Envs.TEXT[e][0], "text": Bestiary.ENVS[e][1], "ok": d.codex_all or d.envs.has(e) or (been and not w.final), "side": ("손해" if Envs.HAZARD.has(e) else "이득") if Envs.SIDE.has(w.id) else ""})
		if its.is_empty(): continue
		rows.append({"head": w.name if not w.get("hidden") or its.any(func(q): return q.ok) else "???", "col": Color(w.bg[3]), "y": y, "h": HEAD})
		y += HEAD
		for it in its:
			it.world = w
			it.y = y
			it.lines = app.ui.wrap(it.text if it.ok else "아직 만나지 못했다.", C.W - PIC - 34.0, "s")
			it.h = maxf(PIC + 6.0, 20.0 + it.lines.count("\n") * 12.0 + 12.0 + 4.0)
			rows.append(it)
			y += it.h + LG
			all += 1
			if it.ok: found += 1
		y += 4.0
	total_h = y

func _been(w) -> bool:
	for b in Content.zone_bosses(w) + (w.get("midbosses") if w.get("midbosses") != null else []):
		if int(app.save.d.codex.get(b.id, {}).get("met", 0)) > 0: return true
	return false

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	var ms: float = maxf(0.0, total_h - view.size.y)
	var drag := false
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		var d: float = p.pos.y - _ptr[id]
		scroll -= d
		if dt > 0.0: vel = lerpf(vel, -d / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	drag = not _ptr.is_empty()
	if drag:
		scroll = clampf(scroll, 0.0, ms)
		goal = scroll
	elif absf(vel) > 20.0:
		scroll = clampf(scroll + vel * dt, 0.0, ms)
		vel *= exp(-5.0 * dt)
		goal = scroll
	else: vel = 0.0
	var step: float = inp.wheel * 40.0 + inp.nav().y * 60.0
	if step != 0.0:
		vel = 0.0
		goal = clampf(goal + step, 0.0, ms)
	if not drag and vel == 0.0: scroll = lerpf(scroll, goal, 1.0 - exp(-14.0 * dt))
	if tab_input(app, tab): return
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), BG)
	for r in rows:
		var y: float = view.position.y + r.y - scroll
		if y + r.h < view.position.y or y > view.end.y: continue
		if r.has("head"):
			ui.text(r.head, 10, y, {"size": "s", "color": r.col})
			var w: float = ui.width(r.head, "s")
			c.draw_rect(Rect2(14 + w, y + 6, C.W - 24 - w, 1), Color(r.col, 0.35))
			continue
		var col := Color(r.world.bg[3])
		ui.panel(8, y, C.W - 18, r.h, col.darkened(0.35) if r.ok else Color("3a2a4a"), Color(0.08, 0.05, 0.12, 0.92))
		var ctr := Vector2(11.0 + PIC / 2.0, y + r.h / 2.0)
		c.draw_rect(Rect2(ctr - Vector2(PIC, PIC) / 2.0, Vector2(PIC, PIC)), Color(0.03, 0.02, 0.06))
		if r.kind == "foe": _foe(c, r, ctr)
		elif r.ok: _env(c, r, ctr)
		else: ui.text("?", ctr.x, ctr.y - 6, {"align": "center", "color": Color("6a5a7a")})
		var x: float = 16.0 + PIC
		ui.text(r.name if r.ok else "???", x, y + 3, {"size": "s", "color": Color("ffe9a0") if r.ok else Color("6a5a7a")})
		ui.text(r.lines, x, y + 17, {"size": "s", "lh": 12, "color": Color("d8d0e0") if r.ok else Color("6a5a7a")})
		if not r.ok: continue
		if r.kind == "foe": ui.text(("졸개 · " if r.boss else "") + "격파 %d" % r.n, C.W - 16, y + 3, {"size": "s", "align": "right", "color": Color("8a7a9a")})
		elif r.side != "": ui.text(r.side, C.W - 16, y + 3, {"size": "s", "align": "right", "color": Envs.HARM_COL if r.side == "손해" else Envs.GOOD_COL})
	c.draw_rect(Rect2(0, 0, C.W, view.position.y), BG)
	c.draw_rect(Rect2(0, view.end.y, C.W, C.H - view.end.y), BG)
	draw_tabs(app, tab, found, all)
	if total_h > view.size.y:
		c.draw_rect(Rect2(C.W - 5, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = maxf(16.0, view.size.y * view.size.y / total_h)
		c.draw_rect(Rect2(C.W - 5, view.position.y + (view.size.y - th) * scroll / (total_h - view.size.y), 2, th), Color("ffd24a"))
	ui.button(close_btn, "닫기", false, {"size": "s"})

func _foe(c: CanvasItem, r: Dictionary, p: Vector2) -> void:
	var s: Dictionary = app.assets.enemies[r.id]
	var sz: Vector2 = s.tex.get_size()
	var k: float = minf(1.0, (PIC - 2.0) / maxf(sz.x, sz.y))
	var at := (p - sz * k / 2.0 + Vector2(0.0, sin(t * 2.0 + p.y * 0.05) * 1.5 if r.ok else 0.0)).round()
	c.draw_texture_rect(s.tex, Rect2(at, sz * k), false, Color.WHITE if r.ok else Color(0.1, 0.08, 0.14))

func _env(c: CanvasItem, r: Dictionary, p: Vector2) -> void:
	var im: String = Bestiary.ENVS[r.id][0]
	D.off = Vector2.ZERO
	if im.begins_with("strip-"):
		var side: bool = r.id in ["aurora", "ice", "tide"]   # 옆으로 누운 띠
		var h: float = PIC / 2.0
		D.strip(c, app.assets.fx[im], p + (Vector2(-h, 0.0) if side else Vector2(0.0, h)), 0.0 if side else -PI / 2.0, PIC, PIC * 0.7, t * 30.0, Color.WHITE)
	elif im != "":
		var s: Dictionary = app.assets.fx[im]
		var fz: Vector2 = s.frames[0].size / s.get("d", 1.0)
		for f in s.frames: fz = fz.max(f.size / s.get("d", 1.0))
		D.fx_frame(c, s, int(t * s.fps) % s.n, p.x, p.y, minf(1.0, PIC / maxf(fz.x, fz.y)))
	elif r.id == "desert":
		for i in 3:
			var x: float = p.x - 12.0 + i * 9.0 + fmod(t * 14.0, 9.0)
			c.draw_polyline([Vector2(x - 4, p.y - 8), Vector2(x + 2, p.y), Vector2(x - 4, p.y + 8)], Color("ffd890", 0.8), 1.5)
	else:   # 탐조등
		var q: Vector2 = p + Vector2(sin(t) * 6.0, 0.0)
		c.draw_circle(q, 11.0, Color(1.0, 0.95, 0.7, 0.25))
		c.draw_arc(q, 11.0, 0, TAU, 24, Color(1.0, 0.95, 0.7, 0.8), 1.0)

func state() -> Dictionary:
	return {"screen": "codex_list", "tab": tab, "found": found, "total": all, "scroll": scroll}
