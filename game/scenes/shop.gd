# 상점: 제목 화면의 '상점'에서 연다. 상품 목록은 game/content/shop.gd (데이터만 늘리면 여기도 따라 늘어난다).
# 세트는 맨 위에 큰 배너(세트 일러스트 + 할인 표시)로, 그 아래에 상품 카드가 한 줄에 하나씩.
# 카드: 미리보기(초상화 + 뒷모습 대기 모션), 이름, 소개, 가격, 단추(구매 → 한 번 더 눌러 확정 / 산 스킨은 장착·장착 중(누르면 해제)).
# 위아래 키·끌기·휠로 넘기고 Enter 로 고른 카드의 단추를 누른다. 초상화는 잘라 그릴 수 없어 카드가 통째로 보이는 것만 그린다(도감과 같다)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Shop = preload("res://game/content/shop.gd")
const GAP := 4.0            # 카드 사이
const BANNER_H := 172.0     # 세트 배너 카드 높이
const CARD_H := 80.0       # 상품 카드 높이
const POR := 64.0           # 카드 초상화 크기
const BW := 64.0            # 단추 폭
const SPR_W := 36.0         # 뒷모습 칸 폭

var app
var opaque := true          # 아래 장면(제목)은 그리지 않는다
var list: Array = []        # [{it, y(내용 안), h}]
var total_h := 0.0
var view := Rect2(0, 54, C.W, 370.0)
var close_btn := Rect2(85, 446, 100, 24)
var scroll := 0.0
var goal := 0.0           # 휠·키보드로 옮길 목표 스크롤 (부드럽게 따라간다)
var vel := 0.0            # 끌다 놓았을 때의 관성 (초당)
var sel := 0
var t := 0.0
var msg := ""
var msg_t := 0.0
var confirm := ""           # 한 번 더 누르면 사는 상품 id
var _ptr := {}
var _drag := false
var _art := {}              # 세트 배너 그림: 이름 → {tex, density} (없으면 빈 사전)

func _init(a) -> void:
	app = a
	var items: Array = Shop.all().filter(func(it): return it.kind == "bundle")
	var rest: Array = Shop.all().filter(func(it): return it.kind != "bundle")
	rest.sort_custom(func(x, y): return int(x.get("order", 0)) < int(y.get("order", 0)))
	items.append_array(rest)
	var y := 0.0
	for it in items:
		var h: float = BANNER_H if it.kind == "bundle" else CARD_H
		list.append({"it": it, "y": y, "h": h})
		y += h + GAP
	total_h = max(0.0, y - GAP)

func _banner(name: String) -> Dictionary:
	if _art.has(name): return _art[name]
	var r := {}
	var p := "%s/%s.png" % [Shop.ART_DIR, name]
	if ResourceLoader.exists(p):
		r = {"tex": load(p), "density": 2.0}
		var jp := "%s/%s.json" % [Shop.ART_DIR, name]
		if FileAccess.file_exists(jp):
			var j = JSON.parse_string(FileAccess.get_file_as_string(jp))
			if j is Dictionary: r.density = float(j.get("density", 2))
	_art[name] = r
	return r

func _say(s: String) -> void:
	msg = s
	msg_t = 2.6

func _max_scroll() -> float:
	return max(0.0, total_h - view.size.y)

func _card(i: int) -> Rect2:
	return Rect2(8, view.position.y + list[i].y - scroll, C.W - 16, list[i].h)

## 카드가 칸에 조금이라도 걸치는가 (걸친 카드는 그리고, 칸 밖 부분은 배경으로 덮는다. 도감과 같다)
func _visible(i: int) -> bool:
	var r := _card(i)
	return r.end.y > view.position.y and r.position.y < view.end.y

## 카드의 단추 자리
func _btn(i: int) -> Rect2:
	var r := _card(i)
	return Rect2(r.end.x - BW - 6, r.end.y - 24, BW, 18)

func _show_sel() -> void:
	var e: Dictionary = list[sel]
	if e.y < goal: goal = e.y
	elif e.y + e.h > goal + view.size.y: goal = e.y + e.h - view.size.y
	goal = clamp(goal, 0.0, _max_scroll())
	vel = 0.0

func _char_name(it: Dictionary) -> String:
	var ch = Content.character(str(it.get("char", "")))
	return ch.name if ch else ""

## 단추 글자와 쓸 수 있는지: [글, 켜짐, 강조]
func _btn_state(it: Dictionary) -> Array:
	var d: Dictionary = app.save.d
	if Shop.owned(d, it):
		if it.kind == "skin":
			var on: bool = Shop.equipped(d, it.char) == it.id
			return ["장착 중" if on else "장착", true, on]
		return ["보유", false, false]
	if Shop.reason(d, it) != "": return ["잠김", false, false]
	if confirm == it.id: return ["정말 구매", true, true]
	return ["구매", true, false]

## 고른 카드의 단추를 누른다
func _act(i: int) -> void:
	sel = i
	var it: Dictionary = list[i].it
	var d: Dictionary = app.save.d
	if Shop.owned(d, it):
		if it.kind != "skin":
			app.snd.play("select")
			_say("이미 모두 가지고 있습니다")
			return
		var on: bool = Shop.equipped(d, it.char) == it.id
		Shop.equip(d, it, not on)
		app.save.flush()
		app.snd.play("powerup" if not on else "select")
		_say(("%s 장착!" % it.name) if not on else ("%s%s 기본 모습으로 되돌렸습니다" % [_char_name(it), Shop.josa(_char_name(it), "을", "를")]))
		return
	var why: String = Shop.reason(d, it)
	if why != "":
		app.snd.play("select")
		_say(why)
		confirm = ""
		return
	var cost: int = Shop.cost(d, it)
	if int(d.stones) < cost:
		app.snd.play("select")
		_say("차원석이 부족합니다 (%d / %d)" % [int(d.stones), cost])
		confirm = ""
		return
	if confirm != it.id:
		confirm = it.id
		app.snd.play("select")
		_say("한 번 더 누르면 차원석 %d 개로 삽니다" % cost)
		return
	confirm = ""
	var got: Array = Shop.missing(d, it)
	Shop.buy(d, it)
	# 스킨을 사면 바로 입혀 본다 (상점에서 언제든 해제할 수 있다). 세트는 묶은 스킨을 모두
	for id in got:
		var s: Dictionary = Shop.item(id)
		if s.get("kind") == "skin": Shop.equip(d, s, true)
	app.save.flush()
	app.snd.play("powerup")
	_say("%s 구매! 장착했습니다" % it.name if got.any(func(id): return Shop.item(id).get("kind") == "skin") else "%s 구매!" % it.name)

func update(dt: float) -> void:
	t += dt
	msg_t = max(0.0, msg_t - dt)
	if msg_t <= 0.0:
		msg = ""
		confirm = ""
	var inp = app.inp
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		# 끌어서 넘기기: 손가락을 그대로 따라가고, 놓으면 그 빠르기로 미끄러지다 멈춘다 (도감과 같다)
		var dd: float = p.pos.y - _ptr[id]
		scroll -= dd
		if dt > 0.0: vel = lerpf(vel, -dd / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	_drag = not _ptr.is_empty()
	var ms: float = _max_scroll()
	if _drag:
		scroll = clamp(scroll, 0.0, ms)
		goal = scroll
	elif absf(vel) > 20.0:
		scroll = clamp(scroll + vel * dt, 0.0, ms)
		vel *= exp(-5.0 * dt)
		if scroll <= 0.0 or scroll >= ms: vel = 0.0
		goal = scroll
	else:
		vel = 0.0
	if inp.wheel != 0.0:
		vel = 0.0
		goal = clamp(goal + inp.wheel * CARD_H * 0.5, 0.0, ms)
	var nv: Vector2i = inp.nav()
	if nv.y != 0:
		sel = clampi(sel + nv.y, 0, list.size() - 1)
		if confirm != list[sel].it.id: confirm = ""
		_show_sel()
	if not _drag and vel == 0.0:
		scroll = lerpf(scroll, goal, 1.0 - exp(-14.0 * dt))
		if absf(goal - scroll) < 0.3: scroll = goal
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.confirm():
		_act(sel)
		return
	for i in list.size():
		if not _visible(i): continue
		if inp.tapped(_btn(i).intersection(view)):
			_act(i)
			return
		if inp.tapped(_card(i).intersection(view)) and sel != i:
			sel = i
			confirm = ""
			app.snd.play("select", 0.03)

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	var bg := Color(0.05, 0.03, 0.09)
	c.draw_rect(Rect2(0, 0, C.W, C.H), bg)
	ui.clip = view
	for i in list.size():
		if not _visible(i): continue
		if list[i].it.kind == "bundle": _draw_bundle(c, i)
		else: _draw_item(c, i)
	ui.clip = Rect2()
	# 칸 밖으로 걸친 부분은 배경으로 덮고, 경계는 살짝 흐리게 (잘린 카드가 갑자기 나타나거나 사라지지 않게)
	c.draw_rect(Rect2(0, 0, C.W, view.position.y), bg)
	c.draw_rect(Rect2(0, view.end.y, C.W, C.H - view.end.y), bg)
	for k in 6:
		var a: float = 0.85 * (1.0 - k / 6.0)
		c.draw_rect(Rect2(0, view.position.y + k, C.W - 6, 1), Color(bg, a))
		c.draw_rect(Rect2(0, view.end.y - 1 - k, C.W - 6, 1), Color(bg, a))
	ui.text("상점", C.W / 2, 10, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	var st: String = "%d" % int(app.save.d.stones)
	var sw: float = 14.0 + ui.width(st, "s")
	ui.tex(app.assets.icons.stone, C.W / 2 - sw / 2.0, 37)
	ui.text(st, C.W / 2 - sw / 2.0 + 14.0, 38, {"size": "s", "color": Color("7fe8ff")})
	var ms := _max_scroll()
	if ms > 0.0:
		c.draw_rect(Rect2(C.W - 4, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = max(16.0, view.size.y * view.size.y / (total_h + 0.001))
		c.draw_rect(Rect2(C.W - 4, view.position.y + (view.size.y - th) * scroll / ms, 2, th), Color("ffd24a"))
	# 아래 한 줄: 알림, 없으면 고른 상품에 대한 안내
	var hint := msg
	var hc := Color("ffd24a")
	if hint == "":
		hc = Color("8a7a9a")
		var it: Dictionary = list[sel].it
		var d: Dictionary = app.save.d
		if Shop.owned(d, it) and it.kind == "skin":
			hint = "다시 누르면 기본 모습으로 되돌립니다" if Shop.equipped(d, it.char) == it.id else "누르면 %s에게 입힙니다" % _char_name(it)
		elif not Shop.owned(d, it) and Shop.reason(d, it) != "": hint = Shop.reason(d, it)
		else: hint = "스킨은 모습만 바뀌는 수집용입니다"
	ui.text(hint, C.W / 2, 429, {"size": ui.fit(hint, C.W - 12, ["s"]), "align": "center", "color": hc})
	ui.button(close_btn, "닫기", false, {"size": "s"})

## 가격 표시: 돌 아이콘 + 값. 오른쪽 끝을 x 에 맞춘다. 할인 전 값(old)이 있으면 그 앞에 취소선과 함께
func _price(c: CanvasItem, x: float, y: float, v: int, old := -1, big := false) -> void:
	var ui = app.ui
	var sz := "m" if big else "s"
	var vs := "%d" % v
	var w: float = ui.width(vs, sz)
	ui.text(vs, x, y, {"size": sz, "align": "right", "color": Color("ffe9a0") if big else Color("7fe8ff")})
	ui.tex(app.assets.icons.stone, x - w - 13, y + (2 if big else 0))
	if old >= 0:
		var os := "%d" % old
		var ox: float = x - w - 17
		var ow: float = ui.width(os, "s")
		ui.text(os, ox, y + (2 if big else 0), {"size": "s", "align": "right", "color": Color("8a7a9a")})
		c.draw_rect(Rect2(ox - ow - 1, y + (2 if big else 0) + 6, ow + 2, 1), Color("ff6a7a"))

func _frame(i: int, col: Color) -> Rect2:
	var r := _card(i)
	var on: bool = i == sel
	app.ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else col.darkened(0.35), Color(0.08, 0.05, 0.12, 0.95))
	return r

## 세트 배너: 위쪽에 세트 일러스트(없으면 묶은 스킨들의 모습), 아래에 이름·할인·가격·단추
func _draw_bundle(c: CanvasItem, i: int) -> void:
	var ui = app.ui
	var it: Dictionary = list[i].it
	var col := Color(it.get("color", "ffd27a"))
	var r := _frame(i, col)
	var d: Dictionary = app.save.d
	var area := Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, 118)
	var art: Dictionary = _banner(str(it.get("art", "")))
	if not art.is_empty():
		# 배너 칸을 꽉 채운다 (넘치는 쪽은 잘라 쓴다. 가로는 가운데, 세로는 위쪽을 더 남긴다)
		var tex: Texture2D = art.tex
		var ds: Vector2 = tex.get_size() / art.density
		var k: float = max(area.size.x / ds.x, area.size.y / ds.y)
		var src_sz: Vector2 = area.size / k * art.density
		var src := Rect2((tex.get_size() - src_sz) * Vector2(0.5, 0.2), src_sz)   # 세로는 위쪽을 더 남긴다(얼굴)
		c.draw_texture_rect_region(tex, area, src)
	else:
		# 그림이 아직 없으면: 색 띠 위에 묶은 스킨들의 대기 모습
		for k in 12:
			c.draw_rect(Rect2(area.position.x, area.position.y + k * area.size.y / 12.0, area.size.x, area.size.y / 12.0 + 1), col.darkened(0.6 + 0.025 * k).lerp(Color(0.1, 0.04, 0.16), 0.4))
		var ids: Array = it.items
		for k in ids.size():
			var cx: float = area.position.x + area.size.x * (k + 1) / (ids.size() + 1)
			_idle(c, str(ids[k]), cx, area.position.y + area.size.y / 2.0 + 6, 2.0)
		ui.text("일러스트 준비 중", area.end.x - 4, area.position.y + 3, {"size": "s", "align": "right", "color": Color(1, 1, 1, 0.5)})
	c.draw_rect(Rect2(area.position.x, area.position.y, area.size.x, area.size.y), Color(col, 0.5), false, 1.0)
	# 할인 띠 (왼쪽 위)
	var off := int(round(float(it.get("off", 0.0)) * 100.0))
	if off > 0:
		var tag := "%d%% 할인" % off
		var tw: float = ui.width(tag, "s") + 10
		var bob: float = roundf(sin(t * 4.0) * 0.5)
		c.draw_rect(Rect2(area.position.x - 2, area.position.y + 6 + bob, tw, 14), Color("d8283c"))
		c.draw_rect(Rect2(area.position.x - 2, area.position.y + 6 + bob, tw, 1), Color("ff8a8a"))
		ui.text(tag, area.position.x + 3, area.position.y + 8 + bob, {"size": "s", "color": Color("fff4c0")})
	var y: float = area.end.y + 4
	ui.text(it.name, r.position.x + 8, y, {"size": ui.fit(it.name, 150.0, ["m", "s"]), "color": col})
	var bs: Array = _btn_state(it)
	if not Shop.owned(d, it):
		var miss: int = Shop.missing(d, it).size()
		var full: int = Shop.full_price(it)
		var cost: int = Shop.cost(d, it)
		if miss < it.items.size():
			# 일부를 가졌다: 남은 값만 (세트 가격 - 가진 것의 정가)
			var left_full := 0
			for id in Shop.missing(d, it): left_full += Shop.price(Shop.item(id))
			_price(c, r.end.x - BW - 12, y, cost, left_full, true)
		else: _price(c, r.end.x - BW - 12, y, cost, full, true)
	else: ui.text("모두 보유", r.end.x - BW - 12, y + 2, {"size": "s", "align": "right", "color": Color("9affc8")})
	ui.button(_btn(i), bs[0], bs[2], {"size": "s", "color": Color("ffe9a0") if bs[2] else (Color.WHITE if bs[1] else Color("6a5a7a"))})

## 상품 카드 (스킨): 초상화, 뒷모습 대기 모션, 이름, 가격·단추
func _draw_item(c: CanvasItem, i: int) -> void:
	var ui = app.ui
	var it: Dictionary = list[i].it
	var col := Color(it.get("color", "ffd27a"))
	var r := _frame(i, col)
	var d: Dictionary = app.save.d
	var x0: float = r.position.x + 6
	var y0: float = r.position.y + 6
	var A = app.assets
	var reason: String = "" if Shop.owned(d, it) else Shop.reason(d, it)
	var dimc := Color.WHITE if reason == "" else Color(0.45, 0.42, 0.52)
	if it.kind == "skin" and A.chars.has(it.id):
		var look: Dictionary = A.chars[it.id]
		ui.portrait(look.portraits.base, x0, y0, POR, dimc, col)
		# 뒷모습: 초상화 옆 좁은 칸에 대기 모션
		var box := Rect2(x0 + POR + 4, y0, SPR_W, POR)
		c.draw_rect(box, Color(0.03, 0.02, 0.06, 0.7))
		c.draw_rect(box, Color(col, 0.35), false, 1.0)
		_idle(c, it.id, box.get_center().x, box.get_center().y, 1.0, dimc, box)
		# 스킨 그림이 아직 없으면 기본 모습으로 보인다: 그렇다고 알린다
		if look.sheet == A.chars[it.char].sheet and look.portraits.base == A.chars[it.char].portraits.base:
			ui.text("준비 중", box.get_center().x, box.end.y - 12, {"size": "s", "align": "center", "color": Color(1, 1, 1, 0.7)})
	var tx: float = x0 + POR + SPR_W + 10
	var tw: float = r.end.x - 8 - tx
	ui.text(it.name, tx, y0, {"size": ui.fit(it.name, tw, ["m", "s"]), "color": col})
	var by: float = _btn(i).position.y
	if reason != "":
		ui.text(ui.wrap(reason, tw, "s"), tx, y0 + 20, {"size": "s", "color": Color("ff9a7a"), "lh": 12})
	elif Shop.owned(d, it): ui.text("보유", tx, by + 3, {"size": "s", "color": Color("9affc8")})
	else: _price(c, r.end.x - BW - 12, by + 3, Shop.cost(d, it))
	var bs: Array = _btn_state(it)
	ui.button(_btn(i), bs[0], bs[2], {"size": "s", "color": Color("ffe9a0") if bs[2] else (Color.WHITE if bs[1] else Color("6a5a7a"))})

## 모습 id 의 뒷모습 대기 모션을 (x, y) 가운데로. k 배로 키운다. clip 이 있으면 그 안에 들어가는 만큼만
func _idle(c: CanvasItem, look_id: String, x: float, y: float, k := 1.0, mod := Color.WHITE, clip := Rect2()) -> void:
	var A = app.assets
	if not A.chars.has(look_id): return
	var sheet: Dictionary = A.chars[look_id].sheet
	var an: Dictionary = sheet.meta.animations.idle
	var fr: int = int(an.frames[int(t * float(an.fps)) % an.frames.size()])
	var src: Rect2 = A.char_src(sheet, fr)
	var dst: Rect2 = A.char_dst(sheet, x, y)
	dst = Rect2(x - dst.size.x * k / 2.0, y - dst.size.y * k / 2.0, dst.size.x * k, dst.size.y * k)
	if clip.has_area():
		var cut := dst.intersection(clip)
		if not cut.has_area(): return
		var sk: Vector2 = src.size / dst.size
		src = Rect2(src.position + (cut.position - dst.position) * sk, cut.size * sk)
		dst = cut
	c.draw_texture_rect_region(sheet.tex, dst, src, mod)

func state() -> Dictionary:
	var d: Dictionary = app.save.d
	return {"screen": "shop", "sel": sel, "id": list[sel].it.id, "stones": int(d.stones), "owned": d.owned.duplicate(), "skin": d.skin.duplicate(), "msg": msg, "scroll": scroll}
