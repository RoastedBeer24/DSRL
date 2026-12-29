# 카드 구성: 판에 나올 카드를 바꿔 둔다 (규칙은 content/deck.gd). 캐릭터 정보에서 연다 (코옵 방에서도).
# 자리를 누르면 같은 갈래의 후보가 뜬다. 하나를 고르면 그 자리에 끼운다. 다른 자리에 끼운 카드를 고르면 옮겨 온다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const Scroller = preload("res://game/core/scroller.gd")
const BG := Color(0.05, 0.03, 0.09)
const ROW := 19.0
const HEAD := 15.0
const LH := 12.0

var app
var def                     # 캐릭터 정의 (방식까지)
var opaque := true
var tab := 0                # 0 전용, 1 공용
var sw := {}                # 지금 바꿈표
var by := {}                # 카드 id → 정의
var rows: Array = []        # {head, y} 또는 {u 자리의 기본 카드, y}
var total_h := 0.0
var sel := 0
var view := Rect2(0, 60, C.W, 330.0)
var sc = Scroller.new()
var pick := -1              # 후보를 고르는 중인 자리 (rows 번호)
var opts: Array = []        # {u, lines, y, h, st "now" 지금·"ok"·"used" 다른 자리·"shop" 안 삼}
var osel := 0
var oh := 0.0
var osc = Scroller.new()
var pbox := Rect2(8, 60, C.W - 16, 380)
var pview := Rect2(12, 82, C.W - 24, 330)
var pclose := Rect2(95, 414, 80, 22)
var reset_btn := Rect2(8, 446, 94, 24)
var shop_btn := Rect2(106, 446, 72, 24)
var close_btn := Rect2(182, 446, 80, 24)

func _init(a, d) -> void:
	app = a
	def = d
	for u in Deck.every(def): by[u.id] = u
	sw = Deck.of(app.save.d, def)
	_build()

func _tab_r(i: int) -> Rect2:
	return Rect2(8 + i * 58, 34, 56, 20)

func _build() -> void:
	rows.clear()
	var y := 0.0
	var last := ""
	var l: Array = Deck.slots(def, tab == 1)
	var brs: Array = []
	for u in l: if not brs.has(Deck.branch(u)): brs.append(Deck.branch(u))
	for b in brs:
		for u in l:
			if Deck.branch(u) != b: continue
			if b != last:
				last = b
				rows.append({"head": b, "n": l.filter(func(v): return Deck.branch(v) == b).size(), "y": y + 2.0, "h": HEAD})
				y += HEAD + 2.0
			rows.append({"u": u, "y": y, "h": ROW - 2.0})
			y += ROW
	total_h = y
	sel = 1

func _now(u: Dictionary) -> Dictionary:
	return by.get(sw.get(u.id, u.id), u)

func _row(i: int) -> Rect2:
	return Rect2(8, view.position.y + rows[i].y - sc.y, C.W - 18, rows[i].h)

func _open(i: int) -> void:
	pick = i
	osc.reset()
	opts.clear()
	var s: Dictionary = rows[i].u
	var cur := _now(s)
	var y := 0.0
	var l: Array = [s] + Deck.options(def, s)
	for u in l:
		var st := "ok"
		if u.id == cur.id: st = "now"
		elif u.get("shop", false) and not app.save.d.cards_own.has(u.id): st = "shop"
		elif sw.values().has(u.id): st = "used"
		var ls: Array = []
		for lv in range(1, int(u.max) + 1):
			ls.append_array(Array(app.ui.wrap((("%d단계  " % lv) if int(u.max) > 1 else "") + str(u.desc.call(lv)), pview.size.x - 24.0, "s").split("\n")))
		for v in by.values():
			if v.has("evo") and v.evo.has(u.id): ls.append("★ 진화 '%s'의 재료" % v.name)
		var h: float = 24.0 + ls.size() * LH
		opts.append({"u": u, "st": st, "lines": ls, "y": y, "h": h})
		y += h + 4.0
	oh = y
	osel = 0
	for k in opts.size(): if opts[k].st == "now": osel = k
	app.snd.play("select")

func _opt(i: int) -> Rect2:
	return Rect2(pview.position.x, pview.position.y + opts[i].y - osc.y, pview.size.x - 6, opts[i].h)

func _choose(i: int) -> void:
	var o: Dictionary = opts[i]
	if o.st == "shop":
		app.snd.play("tick")
		return
	var s: Dictionary = rows[pick].u
	for k in sw.keys(): if sw[k] == o.u.id: sw.erase(k)
	if o.u.id == s.id: sw.erase(s.id)
	else: sw[s.id] = o.u.id
	_save()
	app.snd.play("powerup")
	pick = -1

func _save() -> void:
	Deck.put(app.save.d, def, sw.duplicate())
	app.save.flush()

## 지금 구성에서 재료가 모자라 나오지 않는 기본 진화, 새로 나오는 진화의 이름
func _evos() -> Array:
	var has := {}
	for u in Deck.pool(def, sw): has[u.id] = true
	var lost: Array = []
	var got: Array = []
	for u in by.values():
		if not u.has("evo"): continue
		if u.get("shop", false):
			if has.has(u.id): got.append(u.name)
		elif not has.has(u.id): lost.append(u.name)
	return [lost, got]

func update(dt: float) -> void:
	var inp = app.inp
	var nv: Vector2i = inp.nav()
	if pick >= 0:
		if nv.y != 0:
			osel = clampi(osel + nv.y, 0, opts.size() - 1)
			osc.show(opts[osel].y, opts[osel].h, pview)
		osc.update(inp, dt, pview, oh)
		if inp.back() or inp.tapped(pclose):
			app.snd.play("select")
			pick = -1
			return
		if inp.confirm():
			_choose(osel)
			return
		for i in opts.size():
			if inp.tapped(_opt(i).intersection(pview)):
				osel = i
				_choose(i)
				return
		for t in inp.taps:
			if not pbox.has_point(t): pick = -1
		return
	for i in 2:
		if (inp.tapped(_tab_r(i)) or (nv.x != 0 and i != tab)) and i != tab:
			tab = i
			app.snd.play("tick")
			sc.reset()
			_build()
			return
	if nv.y != 0:
		var j := sel
		for k in 2:
			j += nv.y
			if j >= 0 and j < rows.size() and not rows[j].has("head"): break
		if j >= 0 and j < rows.size() and not rows[j].has("head"):
			sel = j
			sc.show(rows[j].y - HEAD, rows[j].h + HEAD, view)
	sc.update(inp, dt, view, total_h)
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.tapped(reset_btn):
		sw = {}
		_save()
		app.snd.play("select")
		return
	if inp.tapped(shop_btn):
		app.snd.play("select")
		app.pop()
		app.push(load("res://game/scenes/shop_cards.gd").new(app, true))
		return
	if inp.confirm():
		_open(sel)
		return
	for i in rows.size():
		if not rows[i].has("head") and inp.tapped(_row(i).intersection(view)):
			sel = i
			_open(i)
			return

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), BG)
	ui.clip = view
	for i in rows.size():
		var r: Dictionary = rows[i]
		var b := _row(i)
		if b.end.y < view.position.y or b.position.y > view.end.y: continue
		if r.has("head"):
			ui.text("%s  %d칸" % [r.head, r.n], 10, b.position.y, {"size": "s", "color": Color("8a7a9a")})
			continue
		var u: Dictionary = _now(r.u)
		var ch: bool = u.id != r.u.id
		c.draw_rect(b, Color(0.2, 0.14, 0.28, 0.95) if i == sel else Color(0.09, 0.06, 0.14, 0.95))
		c.draw_rect(Rect2(b.position, Vector2(2, b.size.y)), Color("ffd24a") if ch else Color(def.color, 0.5))
		if i == sel: c.draw_rect(Rect2(b.position + Vector2(0.5, 0.5), b.size - Vector2.ONE), Color("ffd24a"), false, 1.0)
		ui.text(u.name, b.position.x + 8, b.position.y + 2, {"size": "s", "color": Color("ffd24a") if ch else Color.WHITE})
		var n: int = Deck.options(def, r.u).filter(func(v): return app.save.d.cards_own.has(v.id)).size()
		var side: String = "← " + r.u.name if ch else ("바꿀 카드 %d" % n if n > 0 else "")
		ui.text(side, b.end.x - 6, b.position.y + 2, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	ui.clip = Rect2()
	c.draw_rect(Rect2(0, 0, C.W, view.position.y), BG)
	c.draw_rect(Rect2(0, view.end.y, C.W, C.H - view.end.y), BG)
	ui.text("카드 구성", C.W / 2, 4, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	for i in 2: ui.button(_tab_r(i), ["전용", "공용"][i], i == tab, {"size": "s"})
	var nm: String = def.name + ((" · " + def.form_name) if Content.second(def.id) != null else "")
	ui.text(nm, C.W - 10, 38, {"size": ui.fit(nm, 130, ["s"]), "align": "right", "color": Color(def.color)})
	sc.draw_bar(c, view, total_h)
	var ev := _evos()
	var s: String = "카드 수와 갈래는 그대로, 같은 갈래끼리 바꿉니다."
	if not ev[0].is_empty(): s = "안 나오는 진화: " + ", ".join(ev[0])
	if not ev[1].is_empty(): s += ("\n" if not ev[0].is_empty() else " ") + "새 진화: " + ", ".join(ev[1])
	ui.text(ui.wrap(s, C.W - 20, "s"), 10, 396, {"size": "s", "lh": 12, "color": Color("ff9a7a") if not ev[0].is_empty() else Color("b8a8c8")})
	ui.button(reset_btn, "기본 구성으로", false, {"size": "s", "color": Color.WHITE if not sw.is_empty() else Color("6a5a7a")})
	ui.button(shop_btn, "카드 상점", false, {"size": "s"})
	ui.button(close_btn, "닫기", false, {"size": "s"})
	if pick >= 0: _draw_pick(c)

func _draw_pick(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.02, 0.01, 0.04, 0.8))
	ui.panel(pbox.position.x, pbox.position.y, pbox.size.x, pbox.size.y, Color(def.color), Color(0.06, 0.04, 0.1, 1.0))
	ui.text("%s 자리에 넣을 카드" % Deck.branch(rows[pick].u), C.W / 2, pbox.position.y + 6, {"size": "s", "align": "center", "color": Color("ffe9a0")})
	ui.clip = pview
	for i in opts.size():
		var o: Dictionary = opts[i]
		var b := _opt(i)
		if b.end.y < pview.position.y or b.position.y > pview.end.y: continue
		var off: bool = o.st == "shop"
		c.draw_rect(b.intersection(pview), Color(0.18, 0.13, 0.26) if i == osel else Color(0.1, 0.07, 0.15))
		if i == osel and pview.encloses(b): c.draw_rect(Rect2(b.position + Vector2(0.5, 0.5), b.size - Vector2.ONE), Color("ffd24a"), false, 1.0)
		ui.text(o.u.name, b.position.x + 8, b.position.y + 5, {"size": "s", "color": Color("8a7a9a") if off else (Color("ffd24a") if o.u.get("shop", false) else Color.WHITE)})
		var tag: String = {"now": "지금", "ok": "", "used": "다른 자리에 있음", "shop": "상점 %d" % Deck.price(o.u)}[o.st]
		ui.text(tag, b.end.x - 6, b.position.y + 5, {"size": "s", "align": "right", "color": Color("9affc8") if o.st == "now" else Color("8a7a9a")})
		for k in o.lines.size(): ui.text(o.lines[k], b.position.x + 8, b.position.y + 20 + k * LH, {"size": "s", "rich": true, "color": Color("ffb0ff") if o.lines[k].begins_with("★") else (Color("6a5a7a") if off else Color("d8d0e0"))})
	ui.clip = Rect2()
	osc.draw_bar(c, pview, oh)
	ui.button(pclose, "취소", false, {"size": "s"})

func state() -> Dictionary:
	return {"screen": "deck", "char": Deck.key(def), "tab": tab, "swaps": sw, "pick": pick}
