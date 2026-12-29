# 상점의 '카드' 칸: 카드 구성(scenes/deck.gd)에 끼울 카드를 차원석으로 산다. 위의 칸 단추(스킨 / 카드)는 shop.gd 와 함께 쓴다.
# 위 단추로 공용·지금 캐릭터·모두를 가려 본다. '시험장'은 사기 전에 그 카드를 달고 시험장을 연다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const Scroller = preload("res://game/core/scroller.gd")
const BG := Color(0.05, 0.03, 0.09)
const TABS := ["스킨", "카드"]
const LH := 12.0
const HEAD := 16.0

static var filt := 0        # 0 공용, 1 지금 캐릭터, 2 모두

var app
var opaque := true
var rows: Array = []        # {head, col, y, h} 또는 {u 카드, def 캐릭터(공용이면 null), lines, y, h}
var total_h := 0.0
var view := Rect2(0, 78, C.W, 346.0)
var close_btn := Rect2(85, 446, 100, 24)
var sc = Scroller.new()
var sel := -1
var confirm := ""
var msg := ""
var msg_t := 0.0

static func _tab_r(i: int) -> Rect2:
	return Rect2(8 + i * 52, 32, 50, 20)

## 상점 머리: 제목, 칸 단추, 가진 차원석
static func draw_head(a, cur: int) -> void:
	a.ui.text("상점", C.W / 2, 4, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	for i in TABS.size(): a.ui.button(_tab_r(i), TABS[i], i == cur, {"size": "s"})
	var st: String = "%d" % int(a.save.d.stones)
	a.ui.text(st, C.W - 10, 36, {"size": "s", "align": "right", "color": Color("7fe8ff")})
	a.ui.tex(a.assets.icons.stone, C.W - 24 - a.ui.width(st, "s"), 35)

static func tab_input(a, cur: int) -> bool:
	var to := cur
	for i in TABS.size(): if a.inp.tapped(_tab_r(i)): to = i
	if a.inp.key_hit(KEY_Q) or a.inp.key_hit(KEY_E): to = 1 - cur
	if to == cur: return false
	a.snd.play("select")
	a.pop()
	a.push(load("res://game/scenes/shop.gd").new(a) if to == 0 else load("res://game/scenes/shop_cards.gd").new(a))
	return true

func _init(a, only_char := false) -> void:
	app = a
	if only_char: filt = 1
	_build()

func _filt_r(i: int) -> Rect2:
	return Rect2(8 + i * 86, 55, 84, 19)

func _names() -> Array:
	return ["공용", Content.character(app.save.d["char"]).name, "모두"]

func _build() -> void:
	rows.clear()
	sel = -1
	sc.reset()
	var gs: Array = []
	if filt != 1: gs.append(["공용 카드", Color("ffe9a0"), null, Deck.common_extras()])
	for ch in Content.characters():
		if filt == 0 or (filt == 1 and ch.id != app.save.d["char"]): continue
		gs.append([ch.name, Color(ch.color), ch, Deck.own_extras(ch)])
		# 두 번째 방식: 첫 번째와 다른 카드만
		var f = Content.second(ch.id)
		if f != null:
			var had: Array = gs[-1][3].map(func(u): return u.id)
			gs.append(["%s · %s" % [ch.name, f.form_name], Color(ch.color), f, Deck.own_extras(f).filter(func(u): return not had.has(u.id))])
	var y := 0.0
	for g in gs:
		var cs: Array = g[3].filter(func(u): return not u.has("evo"))
		if cs.is_empty(): continue
		rows.append({"head": g[0], "col": g[1], "y": y, "h": HEAD})
		y += HEAD
		for u in cs:
			var ls: Array = []
			for lv in range(1, int(u.max) + 1):
				ls.append_array(Array(app.ui.wrap((("%d단계  " % lv) if int(u.max) > 1 else "") + str(u.desc.call(lv)), C.W - 36.0, "s").split("\n")))
			for v in g[3]:
				if v.has("evo") and v.evo.has(u.id): ls.append("★ 진화 '%s'의 재료" % v.name)
			var h: float = 22.0 + ls.size() * LH + 26.0
			rows.append({"u": u, "def": g[2], "lines": ls, "y": y, "h": h})
			y += h + 4.0
		y += 4.0
	total_h = y

func _card(i: int) -> Rect2:
	return Rect2(8, view.position.y + rows[i].y - sc.y, C.W - 18, rows[i].h)

func _buy_r(i: int) -> Rect2:
	var r := _card(i)
	return Rect2(r.end.x - 70, r.end.y - 23, 64, 18)

func _lab_r(i: int) -> Rect2:
	var r := _card(i)
	return Rect2(r.end.x - 138, r.end.y - 23, 64, 18)

func _own(u: Dictionary) -> bool:
	return app.save.d.cards_own.has(u.id)

## 살 수 없는 까닭 (살 수 있으면 빈 글)
func _why(r: Dictionary) -> String:
	if r.def == null: return ""
	if Content.locked(app.save.d, Content.character(r.def.id)): return "%s 해금 필요" % r.def.name
	if r.def.get("form") == 2 and not app.save.d.forms.has(r.def.id): return "전투 방식 해금 필요"
	return ""

func _say(s: String) -> void:
	msg = s
	msg_t = 2.6

func _buy(i: int) -> void:
	sel = i
	var u: Dictionary = rows[i].u
	var d: Dictionary = app.save.d
	var cost: int = Deck.price(u)
	app.snd.play("select")
	if _own(u):
		_say("캐릭터 정보의 '카드 구성'에서 끼웁니다")
		return
	var why := _why(rows[i])
	if why != "" or int(d.stones) < cost:
		_say(why if why != "" else "차원석이 부족합니다 (%d / %d)" % [int(d.stones), cost])
		confirm = ""
		return
	if confirm != u.id:
		confirm = u.id
		_say("한 번 더 누르면 차원석 %d 개로 삽니다" % cost)
		return
	confirm = ""
	d.stones = int(d.stones) - cost
	d.cards_own.append(u.id)
	app.save.flush()
	app.snd.play("powerup")
	_say("%s 구매! 카드 구성에서 끼울 수 있습니다" % u.name)

## 그 카드를 최대로 단 시험장
func _try(i: int) -> void:
	var u: Dictionary = rows[i].u
	app.snd.play("select")
	var L = load("res://game/scenes/lab.gd")
	var def = rows[i].def
	if def != null:
		L.memo.char = def.id
		L.memo.form[def.id] = 2 if def.get("form") == 2 else 1
	var s = L.new(app)
	s.preset(u.id)
	app.push(s)

func update(dt: float) -> void:
	msg_t = maxf(0.0, msg_t - dt)
	if msg_t <= 0.0:
		msg = ""
		confirm = ""
	var inp = app.inp
	if tab_input(app, 1): return
	for i in 3:
		if inp.tapped(_filt_r(i)) and filt != i:
			filt = i
			app.snd.play("tick")
			_build()
			return
	var nv: Vector2i = inp.nav()
	if nv.x != 0:
		filt = posmod(filt + nv.x, 3)
		app.snd.play("tick")
		_build()
		return
	if nv.y != 0:
		var j := sel
		for k in rows.size():
			j = clampi(j + nv.y, 0, rows.size() - 1)
			if not rows[j].has("head"): break
		if not rows[j].has("head"):
			if j != sel: confirm = ""
			sel = j
			sc.show(rows[j].y, rows[j].h, view)
	sc.update(inp, dt, view, total_h)
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.confirm() and sel >= 0:
		_buy(sel)
		return
	for i in rows.size():
		if rows[i].has("head"): continue
		if inp.tapped(_buy_r(i).intersection(view)):
			_buy(i)
			return
		if app.scenes[0].get("g") == null and inp.tapped(_lab_r(i).intersection(view)) and _lab_ok():
			_try(i)
			return

## 코옵 방에서 연 상점에서는 시험장으로 나갈 수 없다
func _lab_ok() -> bool:
	return not app.net.coop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), BG)
	ui.clip = view
	for i in rows.size():
		var r: Dictionary = rows[i]
		var b := _card(i)
		if b.end.y < view.position.y or b.position.y > view.end.y: continue
		if r.has("head"):
			ui.text(r.head, 10, b.position.y + 1, {"size": "s", "color": r.col})
			continue
		var u: Dictionary = r.u
		var own := _own(u)
		var why := "" if own else _why(r)
		ui.panel(b.position.x, b.position.y, b.size.x, b.size.y, Color("ffd24a") if i == sel else Color("9affc8", 0.5) if own else Color("5a4a7a"), Color(0.08, 0.05, 0.12, 0.95))
		ui.text(u.name, b.position.x + 8, b.position.y + 5, {"size": "s", "color": Color("ffe9a0") if why == "" else Color("8a7a9a")})
		ui.text("%s%s" % [u.branch, " · 최대 %d단계" % int(u.max) if int(u.max) > 1 else ""], b.end.x - 8, b.position.y + 5, {"size": "s", "align": "right", "color": Color("8a7a9a")})
		for k in r.lines.size():
			ui.text(r.lines[k], b.position.x + 8, b.position.y + 20 + k * LH, {"size": "s", "color": Color("ffb0ff") if r.lines[k].begins_with("★") else Color("d8d0e0"), "rich": true})
		var by := _buy_r(i).position.y + 3
		if own: ui.text("보유", b.position.x + 8, by, {"size": "s", "color": Color("9affc8")})
		elif why != "": ui.text(why, b.position.x + 8, by, {"size": ui.fit(why, 100, ["s"]), "color": Color("ff9a7a")})
		else:
			ui.tex(app.assets.icons.stone, b.position.x + 8, by - 1)
			ui.text("%d" % Deck.price(u), b.position.x + 22, by, {"size": "s", "color": Color("7fe8ff")})
		if _lab_ok(): ui.button(_lab_r(i), "시험장", false, {"size": "s"})
		var cf: bool = confirm == u.id
		ui.button(_buy_r(i), "보유" if own else ("정말 구매" if cf else "구매"), cf, {"size": "s", "color": Color("ffe9a0") if cf else (Color.WHITE if not own and why == "" else Color("6a5a7a"))})
	ui.clip = Rect2()
	c.draw_rect(Rect2(0, 0, C.W, view.position.y), BG)
	c.draw_rect(Rect2(0, view.end.y, C.W, C.H - view.end.y), BG)
	draw_head(app, 1)
	var nm := _names()
	for i in 3: ui.button(_filt_r(i), nm[i], i == filt, {"size": ui.fit(nm[i], 74, ["s"])})
	sc.draw_bar(c, view, total_h)
	var hint: String = msg if msg != "" else "더 센 카드가 아니라, 다른 카드입니다"
	ui.text(hint, C.W / 2, 429, {"size": "s", "align": "center", "color": Color("ffd24a") if msg != "" else Color("8a7a9a")})
	ui.button(close_btn, "닫기", false, {"size": "s"})

func state() -> Dictionary:
	return {"screen": "shop_cards", "filt": filt, "sel": rows[sel].u.id if sel >= 0 else "", "stones": int(app.save.d.stones), "own": app.save.d.cards_own.duplicate(), "msg": msg}
