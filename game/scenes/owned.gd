# 보유 카드: 일시정지 메뉴 아래(코옵 게스트는 '방장이 멈췄습니다' 화면 아래)에 이름과 단계를 늘어놓고, 누르면 효과·남은 재료·저주를 보는 창을 연다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const LH := 13.0
const BOTTOM := 474.0

## 고른 카드 정의들 (고유 → 공용 → 진화 → 보스 카드 순)
static func cards(p) -> Array:
	var l: Array = p.upgrades.filter(func(u): return p.up.get(u.id, 0) > 0)
	var k := func(u): return 3 if u.has("loot") else (2 if u.has("evo") else (1 if u.get("common", false) else 0))
	var out: Array = []
	for i in 4: out.append_array(l.filter(func(u): return k.call(u) == i))
	return out

static func curses(p) -> Array:
	return C.CURSES.filter(func(c): return p.curses.has(c.id))

static func label(p, u: Dictionary) -> String:
	return "%s %d/%d" % [u.name, p.up.get(u.id, 0), int(u.max)] if int(u.max) > 1 else String(u.name)

static func _col(u: Dictionary) -> Color:
	return Color("ffb0ff") if u.has("evo") else (Color("ffd24a") if u.has("loot") else (Color("ffe9a0") if u.get("common", false) else Color("8ad4ff")))

## [글, x, y, 색] 들. 칸을 넘으면 마지막에 '외 n장'
static func _lay(ui, p, y0: float) -> Array:
	var items: Array = []
	for u in cards(p): items.append([label(p, u), _col(u)])
	for c in curses(p): items.append(["저주: " + String(c.name), Color("ff8a7a")])
	var out: Array = []
	var x := 14.0
	var y := y0 + 18.0
	for i in items.size():
		var w: float = ui.width(items[i][0], "s")
		if x + w > C.W - 14.0 and x > 14.0:
			x = 14.0
			y += LH
		if y + LH > BOTTOM - 4.0:
			# 마지막 줄 끝에 자리가 날 때까지 물리고 '외 n장'을 적는다
			var n: int = items.size() - i
			x = C.W
			while x + ui.width("외 %d장" % n, "s") > C.W - 14.0 and out.size() > 1:
				x = out.pop_back()[1]
				n += 1
			out.append(["외 %d장" % n, x, y - LH, Color("b8a8c8")])
			break
		out.append([items[i][0], x, y, items[i][1]])
		x += w + 10.0
	return out

static func rect(ui, p, y0: float) -> Rect2:
	var l := _lay(ui, p, y0)
	var b: float = y0 + 34.0
	for i in l: b = maxf(b, i[2] + LH + 5.0)
	return Rect2(8.0, y0, C.W - 16.0, minf(b, BOTTOM) - y0)

static func draw(ui, p, y0: float) -> void:
	var r := rect(ui, p, y0)
	ui.panel(r.position.x, r.position.y, r.size.x, r.size.y)
	var l := _lay(ui, p, y0)
	ui.text("보유 카드", 14, y0 + 4, {"size": "s", "color": Color("b8a8c8")})
	if l.is_empty():
		ui.text("아직 없음", 14, y0 + 18, {"size": "s", "color": Color("8a7a9a")})
		return
	ui.text("눌러서 자세히", C.W - 14, y0 + 4, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	for i in l: ui.text(i[0], i[1], i[2], {"size": "s", "color": i[3]})

## 눌렀으면 창을 연다. under: 창이 떠 있는 동안 돌릴 것 (코옵)
static func tap(app, p, y0: float, under = null) -> bool:
	if cards(p).is_empty() and curses(p).is_empty(): return false
	if not app.inp.tapped(rect(app.ui, p, y0)): return false
	app.snd.play("select")
	var w = load("res://game/scenes/cardlist.gd").new(app, "보유 카드", p.def.color, cards(p), null, p)
	w.under = under
	app.push(w)
	return true

## 이 카드가 재료인, 아직 못 얻은 진화
static func evo_of(p, id: String):
	for v in p.upgrades:
		if v.has("evo") and v.evo.has(id) and p.up.get(v.id, 0) == 0: return v
	return null

## "처형: 날 선 기운 2/3 + 마무리 0/1"
static func evo_line(p, v: Dictionary) -> String:
	var ms: Array = []
	for id in v.evo:
		for u in p.upgrades:
			if u.id == id: ms.append("%s %d/%d" % [u.name, p.up.get(id, 0), int(u.max)])
	return "%s: %s" % [v.name, " + ".join(ms)]
