# 갈림길: 마지막 일반 구역의 강화를 고른 뒤, 히든 세계가 열려 있으면 나온다 (index.gd hidden_open).
# 위는 균열의 근원(니힐), 아래로 열린 히든 세계들. 코옵에서는 호스트만 고르고, 게스트는 호스트가 연 구역을 따라간다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const D = preload("res://game/run/draw.gd")
const CARD := {"x": 10.0, "w": 250.0, "h": 118.0, "y0": 118.0, "gap": 132.0}
# 카드가 셋 이상이면 (히든 세계가 둘 이상 열림) 카드를 낮추고 위로 당겨 화면 안에 다 들어가게 한다
# 여덟 장부터는(한 장이 low 보다 낮아지면) 고른 카드만 open 높이로 펴서 설명을 다 보이고, 나머지는 한 줄만 보인다
const CARD_MANY := {"top": 72.0, "bottom": 436.0, "gap": 4.0, "low": 46.0, "open": 56.0}

var app
var play
var g
var opts: Array = []      # [{world, id(히든이 아니면 ""), name, hint, col, known}]
var sel := 0
var t := 0.0
var done := false

func _init(a, play_, hidden: Array) -> void:
	app = a
	play = play_
	g = play.g
	var fin = Content.final_world()
	opts.append(_opt(fin, ""))
	for w in hidden: opts.append(_opt(w, w.id))
	app.snd.duck(true)

func _opt(w, id: String) -> Dictionary:
	var f: Dictionary = w.get("fork") if w.get("fork") != null else {}
	var known: bool = int(app.save.d.codex.get(w.boss.id, {}).get("met", 0)) > 0
	# orbs: 틈 둘레를 도는 두 빛의 색 (없으면 균열의 코하쿠의 흰 불·검은 불)
	var orbs: Array = f.get("orbs", ["f4f0ff", "2a1030"])
	return {"world": w, "id": id, "name": f.get("name", w.name), "col": Color(f.get("col", w.boss.color)),
		"hint": f.get("hint_known", f.get("hint", "")) if known else f.get("hint", ""), "known": known,
		"orbs": [Color(orbs[0]), Color(orbs[1])]}

func _rect(i: int) -> Rect2:
	var n: int = opts.size()
	if n <= 2: return Rect2(CARD.x, CARD.y0 + i * CARD.gap, CARD.w, CARD.h)
	var h: float = minf(CARD.h, (CARD_MANY.bottom - CARD_MANY.top - (n - 1) * CARD_MANY.gap) / n)
	if h < CARD_MANY.low:
		var h2: float = (CARD_MANY.bottom - CARD_MANY.top - (n - 1) * CARD_MANY.gap - CARD_MANY.open) / (n - 1)
		return Rect2(CARD.x, CARD_MANY.top + i * (h2 + CARD_MANY.gap) + (CARD_MANY.open - h2 if i > sel else 0.0), CARD.w, CARD_MANY.open if i == sel else h2)
	return Rect2(CARD.x, CARD_MANY.top + i * (h + CARD_MANY.gap), CARD.w, h)

## 설명 글을 n 줄까지만. 더 있으면 끝을 … 로 줄인다
static func _cut(txt: String, n: int) -> String:
	var ls: PackedStringArray = txt.split("\n")
	if ls.size() <= n: return txt
	ls = ls.slice(0, n)
	var last: String = ls[n - 1].strip_edges()
	ls[n - 1] = last.substr(0, last.length() - 1).rstrip(" .,") + "…"
	return "\n".join(ls)

func update(dt: float) -> void:
	t += dt
	if play.coop:
		play.pump_in()
		play.pump_out()
	if done or t < 0.6: return
	var inp = app.inp
	var ns: int = posmod(sel + inp.nav().y, opts.size())
	if ns != sel:
		sel = ns
		app.snd.play("select", 0.05)
	var go: bool = inp.confirm()
	for i in opts.size():
		if inp.tapped(_rect(i)):
			sel = i
			go = true
	if go:
		done = true
		app.snd.play("powerup")
		g.next_zone(opts[sel].id)
		play.pump_out()
		app.snd.duck(false)
		play.handled_end = false
		app.pop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	var k: float = clampf(t / 0.6, 0.0, 1.0)
	ui.dim(0.97 * k)
	ui.text("갈림길", C.W / 2, 22, {"size": "l", "align": "center", "color": Color(1.0, 0.9, 0.6, k)})
	var nw: String = ["두", "세", "네", "다섯", "여섯", "일곱", "여덟"][clampi(opts.size() - 2, 0, 6)]
	ui.text(ui.wrap("하늘이 %s 갈래로 찢어져 있다. 어느 쪽으로 갈까?" % nw, C.W - 30, "s"), C.W / 2, 48 if opts.size() > 2 else 56, {"size": "s", "align": "center", "color": Color(0.85, 0.78, 0.92, k)})
	for i in opts.size():
		var o: Dictionary = opts[i]
		var r := _rect(i)
		var on: bool = i == sel
		var col: Color = o.col
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else col.darkened(0.35), Color(0.08, 0.05, 0.12, 0.95 * k) if on else Color(0.05, 0.03, 0.08, 0.92 * k))
		# 카드가 다섯 장 이상이면 낮아진다: 틈 그림을 왼쪽으로 붙이고, '히든'과 이름을 한 줄에, 설명은 줄 간격을 좁혀 세 줄까지
		# 여섯 장 이상(very)이면 글을 조금 더 위로 붙이고 줄 간격을 더 좁힌다
		var tight: bool = r.size.y < 80.0
		var very: bool = r.size.y < 62.0
		_portal(c, Vector2(r.position.x + (30.0 if tight else 40.0), r.get_center().y), col, o.id != "", on, i, o.orbs, r.size.y)
		var tx: float = r.position.x + (60.0 if tight else 82.0)
		var top: float = 10.0 if r.size.y >= CARD.h else 6.0   # 낮은 카드(셋 이상)는 글을 조금 위로
		var tag: String = "히든" if o.id != "" else "최종 구역"
		var tag_col: Color = Color("ff8aa8") if o.id != "" else Color("8ad4ff")
		var name_col: Color = Color("ffe9a0") if on else Color.WHITE
		if tight:
			ui.text(o.name, tx, r.position.y + (5.0 if r.size.y < 46.0 else 3.0 if very else 5.0), {"color": name_col})
			ui.text(tag, r.end.x - 8.0, r.position.y + (5.0 if very else 7.0), {"size": "s", "align": "right", "color": tag_col})
			ui.text(_cut(ui.wrap(o.hint, r.end.x - tx - 6.0, "s"), 3 if r.size.y >= 50.0 else 1), tx, r.position.y + (21.0 if r.size.y < 46.0 else 20.0 if very else 24.0), {"size": "s", "color": Color("d8c8e8"), "lh": 11 if very else 12})
		else:
			ui.text(tag, tx, r.position.y + top, {"size": "s", "color": tag_col})
			ui.text(o.name, tx, r.position.y + top + 16.0, {"color": name_col})
			ui.text(ui.wrap(o.hint, r.end.x - tx - 8.0, "s"), tx, r.position.y + top + 38.0, {"size": "s", "color": Color("d8c8e8"), "lh": 13})
	ui.text("히든 길을 골라도 보상은 같습니다", C.W / 2, C.H - 40, {"size": "s", "align": "center", "color": Color(0.55, 0.48, 0.65, k)})

## 갈라진 하늘: 세로로 찢어진 틈. 히든 쪽은 그 세계의 두 빛(fork 의 orbs, 기본은 흰 여우불과 검은 여우불)이 틈 둘레를 돈다
func _portal(c: CanvasItem, ctr: Vector2, col: Color, hidden: bool, on: bool, seed_i: int, orbs: Array, card_h: float) -> void:
	var tm: float = t * (1.6 if on else 0.7)
	var h: float = minf(46.0, card_h * 0.4)
	var pts := PackedVector2Array()
	var n := 14
	for side in [-1.0, 1.0]:
		for j in n + 1:
			var u: float = float(j) / n if side < 0.0 else 1.0 - float(j) / n
			var y: float = ctr.y - h + u * h * 2.0
			var w: float = sin(u * PI) * (9.0 + 2.0 * sin(tm * 2.0 + u * 7.0))
			var jag: float = (fmod(float(j * 7 + seed_i * 3), 5.0) - 2.0) * 1.2
			pts.append(Vector2(ctr.x + side * (w + jag * sin(u * PI)), y))
	c.draw_colored_polygon(pts, Color(0.02, 0.0, 0.05))
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col, 0.9 if on else 0.55), 1.0)
	# 틈 안의 별
	for s in 7:
		var u2: float = fposmod(s * 0.37 + tm * 0.12, 1.0)
		var q := Vector2(ctr.x + sin(s * 2.3 + tm) * 4.0, ctr.y - h * 0.8 + u2 * h * 1.6)
		c.draw_rect(Rect2(q.x - 0.5, q.y - 0.5, 1.0, 1.0), Color(col.lightened(0.5), 0.8))
	if hidden:
		for s in 2:
			var a: float = tm * 1.3 + s * PI
			var q := ctr + Vector2(cos(a) * 22.0, sin(a) * h * 0.74)
			var fc: Color = orbs[s]
			c.draw_circle(q, 3.2, Color(fc, 0.95))
			c.draw_circle(q + Vector2(0.0, -2.5), 2.0, Color(fc, 0.7))
			D.ring(c, q, 4.5, Color("ff4a6a") if s == 1 else Color("ffb0c8"), 0.5)
	else:
		D.ring(c, ctr, 30.0 + sin(tm * 2.0) * 2.0, col, 0.35)

func state() -> Dictionary:
	return {"screen": "fork", "sel": sel, "opts": opts.map(func(o): return o.id if o.id != "" else o.world.id)}
