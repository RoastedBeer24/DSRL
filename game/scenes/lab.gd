# 시험장 고르기: 캐릭터(해금 전에도 된다)와 카드 단계를 골라 허수아비 앞에 선다. 타이틀 화면의 '시험장'에서 연다.
# 카드는 누를 때마다 한 단계씩 오르고, 최대 다음은 빼기. 진화를 고르면 재료가 최대로 채워지고, 함께 못 고르는 카드는 빠진다.
# 고른 것은 게임을 끌 때까지 기억한다. 판은 content/lab.gd 가 세운다
# 보스 연습(practice.gd)도 카드를 고를 때 이 화면을 쓴다 (only: 지금 캐릭터로 고정하고 카드만). 고른 카드는 시험장과 같이 기억한다
# 두 번째 전투 방식이 있으면 이름 옆 단추(R·패드 Y)로 바꾼다. 사기 전에도 써 볼 수 있다. 카드는 방식마다 따로 기억한다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Loot = preload("res://game/content/loot.gd")
const Run = preload("res://game/run/run.gd")
const Deck = preload("res://game/content/deck.gd")
const Shop = preload("res://game/content/shop.gd")

const FACE := Rect2(64, 30, 128, 128)
const STRIP := Rect2(8, 32, C.W - 16, 26)
const SLOT := 26.0
const ROW := 18.0
const VIEW := Rect2(8, 104, C.W - 16, 208)
const TABS := ["고유", "공용", "진화", "보스"]
const OPTS := [["move", "움직이기"], ["shots", "탄 쏘기"], ["mobs", "졸개"], ["burst", "버스트 충전"]]
const FORM_BTN := Rect2(78, 60, 100, 18)      # 전투 방식 바꾸기
const START := Rect2(8, 444, 122, 26)
const CLEAR := Rect2(134, 444, 62, 26)
const CLOSE := Rect2(200, 444, 62, 26)

static var memo := {"char": "", "cards": {}, "form": {}, "opts": {"burst": true}}   # form: 캐릭터 id → 방식(1·2), cards: 캐릭터 id(두 번째 방식은 id#2) → {카드 id: 단계}

var app
var ch
var tab := 0
var sel := 0               # 지금 보는 카드 번호 (갈래 안)
var area := 2              # 키보드로 고르는 줄: 0 캐릭터, 1 갈래, 2 카드, 3 상대, 4 아래 단추
var col := 0               # 3·4 줄에서 고른 칸
var scroll := 0.0
var off := 0.0             # 얼굴 줄에서 가운데에 오는 자리
var lists: Array = []
var _ptr := {}
var _sp := {}
var _hold := 0.0
var only := false          # 카드만 고른다 (보스 연습)

## 그 캐릭터(방식)로 고른 카드 {카드 id: 단계}
static func cards_of(def) -> Dictionary:
	return memo.cards.get(def.id + ("#2" if def.get("form") == 2 else ""), {})

func _init(a, only_ := false) -> void:
	app = a
	only = only_
	if not app.assets.bosses.has("dummy"): app.assets.load_boss("dummy")
	ch = Content.character(memo.char if memo.char != "" and not only else app.save.d["char"])
	if ch != null and only and Content.locked(app.save.d, ch): ch = null
	if ch == null: ch = Content.characters()[0]
	off = float(Content.characters().find(ch))
	_load()

func _load() -> void:
	if not only: memo.char = ch.id
	var own: Array = _def_ch().upgrades() + Deck.own_extras(_def_ch())
	var com: Array = (Content.common_upgrades() + Deck.common_extras()).filter(func(u): return not u.get("instant", false))
	var plain := func(u): return not u.has("evo")
	var evo := func(u): return u.has("evo")
	lists = [own.filter(plain), com.filter(plain), own.filter(evo) + com.filter(evo), Loot.list()]
	sel = mini(sel, lists[tab].size() - 1)
	scroll = 0.0

## 지금 써 볼 방식의 정의. 처음에는 저장에서 고른 방식
func _def_ch():
	if only: return Content.formed(app.save.d, ch)
	var f2 = Content.second(ch.id)
	if f2 == null: return ch
	return f2 if int(memo.form.get(ch.id, 2 if Content.formed(app.save.d, ch) == f2 else 1)) == 2 else ch

func _key() -> String:
	return ch.id + ("#2" if _def_ch() != ch else "")

func _swap() -> void:
	memo.form[ch.id] = 2 if _def_ch() == ch else 1
	app.snd.play("select")
	_load()

func _lv() -> Dictionary:
	if not memo.cards.has(_key()): memo.cards[_key()] = {}
	return memo.cards[_key()]

func _def(id: String):
	for l in lists:
		for u in l:
			if u.id == id: return u
	return null

## 카드 u 를 n 단계로. 진화의 재료와 함께 못 고르는 카드를 맞춘다
func _put(u: Dictionary, n: int) -> void:
	var lv := _lv()
	if n <= 0: lv.erase(u.id)
	else:
		lv[u.id] = n
		for l in lists:
			for v in l:
				if v.id != u.id and (u.get("excl", []).has(v.id) or v.get("excl", []).has(u.id)): lv.erase(v.id)
		for m in u.get("evo", []):
			var md = _def(m)
			if md != null: _put(md, int(md.max))
	# 재료가 모자라게 된 진화는 빠진다
	for v in lists[2]:
		if lv.has(v.id) and v.evo.any(func(m): return _def(m) != null and int(lv.get(m, 0)) < int(_def(m).max)): lv.erase(v.id)

## 상점에서 '시험장'으로 열 때: 그 카드를 최대로 달고 그 줄을 보여 준다
func preset(id: String) -> void:
	var u = _def(id)
	if u == null: return
	_put(u, int(u.max))
	for i in lists.size(): if lists[i].has(u): tab = i
	sel = lists[tab].find(u)
	area = 2
	_reveal()

## 단 보스 카드 수. 실제 판에서 모을 수 있는 만큼(C.LAB.loot)만 단다 — 다 겹치면 서로를 불러 탄이 끝없이 는다
func _loots() -> int:
	return lists[3].filter(func(v): return _lv().has(v.id)).size()

func _bump(u: Dictionary, d: int) -> void:
	if tab == 3 and not _lv().has(u.id) and _loots() >= int(C.LAB.loot):
		app.snd.play("tick")
		return
	_put(u, posmod(int(_lv().get(u.id, 0)) + d, int(u.max) + 1))
	app.snd.play("pop")

func _count() -> int:
	return _lv().values().reduce(func(a, b): return a + b, 0)

func _tab_r(i: int) -> Rect2:
	return Rect2(8 + i * 64, 80, 62, 20)

func _card_r(i: int) -> Rect2:
	return Rect2(VIEW.position.x, VIEW.position.y + i * ROW - scroll, VIEW.size.x, ROW - 2)

func _opt_r(i: int) -> Rect2:
	return Rect2(8 + i * 64, 416, 62, 20)

func _icon(i: int) -> Rect2:
	return Rect2(roundf(STRIP.get_center().x + (i - off) * SLOT - 11.0), STRIP.position.y + 2, 22, 22)

func _pick(i: int) -> void:
	var all: Array = Content.characters()
	ch = all[posmod(i, all.size())]
	_hold = 0.0
	app.snd.play("select")
	_load()

func _set_tab(i: int) -> void:
	tab = posmod(i, TABS.size())
	sel = 0
	scroll = 0.0
	app.snd.play("tick")

func _reveal() -> void:
	var r := _card_r(sel)
	if r.position.y < VIEW.position.y: scroll -= VIEW.position.y - r.position.y
	if r.end.y > VIEW.end.y: scroll += r.end.y - VIEW.end.y

func update(dt: float) -> void:
	var inp = app.inp
	var all: Array = Content.characters()
	var list: Array = lists[tab]
	# 끌기: 얼굴 줄은 옆으로, 카드 목록은 위아래로
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if _ptr.has(id):
			scroll -= p.pos.y - _ptr[id]
			_ptr[id] = p.pos.y
		elif _sp.has(id):
			off = clampf(off - (p.pos.x - _sp[id]) / SLOT, 0.0, all.size() - 1.0)
			_sp[id] = p.pos.x
			_hold = 2.5
		elif VIEW.has_point(p.start): _ptr[id] = p.pos.y
		elif not only and STRIP.has_point(p.start): _sp[id] = p.pos.x
	for d in [_ptr, _sp]:
		for id in d.keys():
			if not inp.pointers.has(id): d.erase(id)
	scroll += inp.wheel * ROW
	_hold = maxf(0.0, _hold - dt)
	if _sp.is_empty() and _hold <= 0.0: off = lerpf(off, float(all.find(ch)), 1.0 - exp(-12.0 * dt))
	# 키보드·패드
	var nv: Vector2i = inp.nav()
	if nv.y != 0:
		if area == 2 and sel + nv.y >= 0 and sel + nv.y < list.size(): sel += nv.y
		else:
			area = posmod(area + nv.y, 5)
			while only and area in [0, 3]: area = posmod(area + nv.y, 5)
			col = 0
			if area == 2: sel = 0 if nv.y > 0 else list.size() - 1
		if area == 2: _reveal()
	if nv.x != 0:
		match area:
			0: _pick(all.find(ch) + nv.x)
			1: _set_tab(tab + nv.x)
			2: _bump(list[sel], nv.x)
			3: col = posmod(col + nv.x, OPTS.size())
			4: col = posmod(col + nv.x, 2 if only else 3)
		list = lists[tab]
	scroll = clampf(scroll, 0.0, maxf(0.0, list.size() * ROW - VIEW.size.y))
	var go := ""
	if inp.confirm():
		match area:
			2: _bump(list[sel], 1)
			3: _toggle(col)
			4: go = ["start", "clear", "close"][col]
			_: go = "start"
	for tp in inp.taps:
		if not only and STRIP.has_point(tp):
			for i in all.size():
				if _icon(i).grow(2.0).has_point(tp):
					_pick(i)
					return
		elif VIEW.has_point(tp):
			var i := int((tp.y - VIEW.position.y + scroll) / ROW)
			if i >= 0 and i < list.size():
				area = 2
				sel = i
				_bump(list[i], 1)
	if not only and Content.second(ch.id) != null and (inp.random_hit() or inp.tapped(FORM_BTN)):
		_swap()
		return
	for i in TABS.size():
		if inp.tapped(_tab_r(i)):
			area = 1
			_set_tab(i)
	for i in OPTS.size():
		if not only and inp.tapped(_opt_r(i)): _toggle(i)
	if inp.tapped(START): go = "start"
	if inp.tapped(CLEAR): go = "clear"
	if inp.tapped(CLOSE) or inp.back(): go = "close"
	match go:
		"start":
			if only:
				app.snd.play("select")
				app.pop()
			else: _go()
		"clear":
			memo.cards[_key()] = {}
			app.snd.play("select")
		"close":
			app.snd.play("select")
			app.pop()

func _toggle(i: int) -> void:
	memo.opts[OPTS[i][0]] = not memo.opts.get(OPTS[i][0], false)
	app.snd.play("pop")

func _go() -> void:
	app.snd.play("select")
	var pr: Dictionary = memo.opts.duplicate()
	pr.lab = true
	pr.cards = _lv().duplicate()
	var g = Run.new(app, [_def_ch()], randi(), "solo", 0, [app.save.d["name"]], [], false, {"practice": pr})
	app.replace(load("res://game/scenes/play.gd").new(app, g))

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("카드 고르기" if only else "시험장", C.W / 2, 8, {"size": "m", "align": "center", "color": Color("ffe9a0")})
	if not only: ui.text("기록·보상 없음", C.W - 8, 11, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	# 얼굴 줄
	var all: Array = Content.characters()
	if only: ui.text("보스 연습에서 지닐 카드. 누를 때마다 한 단계씩 오른다", C.W / 2, 38, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	else: c.draw_rect(STRIP, Color(0.06, 0.04, 0.1, 0.8))
	ui.clip = STRIP
	for i in (0 if only else all.size()):
		var r := _icon(i)
		if r.end.x < STRIP.position.x or r.position.x > STRIP.end.x: continue
		var por: Dictionary = app.assets.chars[Shop.look(app.save.d, all[i].id)].portraits
		ui.face(por.get("base"), r, FACE, Color.WHITE if all[i] == ch else Color(0.6, 0.58, 0.7))
	ui.clip = Rect2()
	var rs := _icon(all.find(ch))
	if not only and STRIP.grow(2.0).encloses(rs): c.draw_rect(rs.grow(1.5), Color("ffd24a") if area == 0 else ch.color, false, 1.0)
	var nm: String = ch.name + ("  (해금 전)" if Content.locked(app.save.d, ch) else "")
	ui.text(nm, 10, 63, {"color": ch.color})
	if not only and Content.second(ch.id) != null: ui.button(FORM_BTN, "방식: " + _def_ch().form_name, false, {"size": "s"})
	ui.text("고른 카드 %d장" % _count(), C.W - 10, 65, {"size": "s", "align": "right", "color": Color("b8a8c8")})
	for i in TABS.size():
		var n: int = lists[i].filter(func(u): return _lv().has(u.id)).size()
		ui.button(_tab_r(i), TABS[i] + (" %d/%d" % [n, int(C.LAB.loot)] if i == 3 and n > 0 else " %d" % n if n > 0 else ""), i == tab, {"size": "s"})
	if area == 1: c.draw_rect(_tab_r(tab).grow(1.0), Color("ffd24a"), false, 1.0)
	# 카드 목록
	var list: Array = lists[tab]
	for i in list.size():
		var r := _card_r(i)
		if r.position.y < VIEW.position.y - 0.5 or r.end.y > VIEW.end.y + 2.5: continue
		var u: Dictionary = list[i]
		var lv := int(_lv().get(u.id, 0))
		var on: bool = i == sel
		c.draw_rect(r, Color(0.2, 0.14, 0.28, 0.95) if on else Color(0.09, 0.06, 0.14, 0.95))
		if on: c.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), Color("ffd24a") if area == 2 else Color("8a7a9a"), false, 1.0)
		ui.text(u.name + ("  (상점)" if u.get("shop", false) else ""), r.position.x + 6, r.position.y + 2, {"size": "s", "color": Color.WHITE if lv > 0 else Color("a898b8")})
		var mx := int(u.max)
		for k in mx:
			var q := Rect2(r.end.x - 8 - (mx - k) * 10, r.position.y + 5, 7, 6)
			c.draw_rect(q, Color("ffd24a") if k < lv else Color(0.24, 0.2, 0.32))
	if list.size() * ROW > VIEW.size.y:
		var hk: float = VIEW.size.y / (list.size() * ROW)
		c.draw_rect(Rect2(C.W - 6, VIEW.position.y + scroll * hk, 2, VIEW.size.y * hk), Color("8a7a9a"))
	# 보고 있는 카드의 효과
	ui.panel(8, 316, C.W - 16, 94)
	if sel >= 0 and sel < list.size():
		var u2: Dictionary = list[sel]
		var lv2 := int(_lv().get(u2.id, 0))
		var hd: String = "%s  ·  %s" % [u2.get("branch", ""), u2.name]
		ui.text(hd, 15, 321, {"size": "s", "color": Color("ffe9a0")})
		var tail: String = "안 고름 (1단계 효과)" if lv2 == 0 and int(u2.max) > 1 else "안 고름" if lv2 == 0 else "%d/%d단계" % [lv2, int(u2.max)]
		ui.text(tail, C.W - 15, 334, {"size": "s", "align": "right", "color": Color("8a7a9a")})
		var ds: String = str(u2.desc.call(maxi(1, lv2)))
		if u2.has("evo"): ds += "\n재료: " + " + ".join(u2.evo.map(func(m): return _def(m).name if _def(m) != null else m)) + " (함께 채워짐)"
		ui.text(ui.wrap(ds, C.W - 32, "s"), 15, 348, {"size": "s"})
	# 상대와 아래 단추
	for i in (0 if only else OPTS.size()):
		var o_on: bool = memo.opts.get(OPTS[i][0], false)
		ui.button(_opt_r(i), OPTS[i][1], o_on, {"size": "s", "color": Color("9affc8") if o_on else Color("8a7a9a")})
	if area == 3: c.draw_rect(_opt_r(col).grow(1.0), Color("ffd24a"), false, 1.0)
	ui.button(START, "고르기 마침" if only else "시작", area != 4 or col == 0)
	ui.button(CLEAR, "비우기", area == 4 and col == 1, {"size": "s"})
	if not only: ui.button(CLOSE, "닫기", area == 4 and col == 2, {"size": "s"})

func state() -> Dictionary:
	return {"screen": "lab", "char": ch.id, "cards": _lv(), "opts": memo.opts, "area": area}
