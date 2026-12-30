# 캐릭터 정보창. 타이틀 화면에서 초상화를 누르면 뜬다. 닫기 버튼, 바깥 누르기, Esc 로 닫는다.
# 소개·특징·기술 설명은 상자 안 스크롤 영역에 그린다. 넘치면 끌기·휠·위아래 키로 넘겨 본다
# 초상화는 모습 고르기: 기본 모습 → 그 캐릭터의 스킨들(상점 목록 game/content/shop.gd 에서 저절로)을 좌우로 넘긴다
# (초상화 위 휠·좌우 끌기·←/→·양옆 ◀ ▶). 가진 스킨으로 넘기면 바로 장착, 기본 모습이면 해제. 없는 스킨은 어둡게 값만 보인다
# 두 번째 전투 방식이 있는 캐릭터는 본문 위에 방식 단추 둘이 있다(R·패드 Y 로도 넘긴다). 산 방식이면 고르는 즉시 저장되고, 아니면 여는 조건과 값을 보인다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Shop = preload("res://game/content/shop.gd")
const SkinFx = preload("res://game/content/skinfx.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const LH := 13.0          # 작은 글자 한 줄 높이
const PAD := 10.0         # 상자 안쪽 여백

var app
var ch                    # 지금 보이는 방식의 정의 (첫 번째 또는 두 번째)
var forms: Array = []     # 전투 방식 [첫 번째, 두 번째]. 하나뿐이면 비어 있다
var forms_y := 0.0        # 방식 단추 줄의 y
var ask := false          # 한 번 더 누르면 산다
var box := Rect2(10, 24, C.W - 20, 432)
var close_btn := Rect2(182, 424, 72, 24)
var deck_btn := Rect2(98, 424, 80, 24)    # 카드 구성 (scenes/deck.gd)
var cards_btn := Rect2(16, 424, 78, 24)   # 이 캐릭터의 고유 강화 카드 목록
var head: Array = []      # 머리 부분 줄 [글, x, y, 색]
var body: Array = []      # 스크롤 영역 줄 [글, x, 영역 안 y, 색]
var view := Rect2()       # 스크롤 영역 (게임 좌표)
var body_h := 0.0
var scroll := 0.0
var _ptr := {}            # 끌기: 포인터 id → 지난 y
const POR := Rect2(18, 32, 96, 96)   # 초상화 자리
var looks: Array = []     # 넘겨 볼 모습: 캐릭터 id(기본) + 스킨 id 들
var fx_y := 0.0           # 이펙트 미리 보기 줄의 위쪽 끝
var li := 0               # 지금 보이는 모습 번호
var slide := 0.0          # 넘길 때 초상화가 밀려 들어오는 양 (-1~1, 줄어든다)
var _hp := {}             # 초상화에서 시작한 손가락: id → 시작 x
var arrow_l := Rect2(18, 66, 14, 28)
var arrow_r := Rect2(100, 66, 14, 28)

func _init(a, character) -> void:
	app = a
	ch = Content.formed(app.save.d, character)
	var f2 = Content.second(character.id)
	if f2 != null: forms = [Content.character(character.id), f2]
	looks = [ch.id]
	for it in Shop.skins_of(ch.id): looks.append(it.id)
	li = maxi(0, looks.find(Shop.look(app.save.d, ch.id)))
	_layout()

## 모습을 d 칸 넘긴다. 가진 스킨이면 장착, 기본 모습이면 해제 (없는 스킨은 보이기만)
func _go(d: int) -> void:
	if looks.size() < 2 or d == 0: return
	li = posmod(li + d, looks.size())
	slide = float(signi(d))
	var sd: Dictionary = app.save.d
	if li == 0:
		if Shop.equipped(sd, ch.id) != "": sd.skin.erase(ch.id)
	else:
		var it: Dictionary = Shop.item(looks[li])
		if Shop.owned(sd, it): Shop.equip(sd, it, true)
	app.save.flush()
	app.snd.play("select", 0.03)

func _form_btn(i: int) -> Rect2:
	return Rect2(box.position.x + PAD + i * 117.0, forms_y, 113, 20)

func _buy_btn() -> Rect2:
	return Rect2(box.position.x + PAD, close_btn.position.y - 28.0, box.size.x - PAD * 2.0, 22)

## 지금 보이는 방식을 아직 사지 않았나
func _form_locked() -> bool:
	return ch.get("form") == 2 and not app.save.d.forms.has(ch.id)

## 방식 i 를 보인다. 산 방식(첫 번째 포함)이면 그것으로 고른다
func _show_form(i: int) -> void:
	ask = false
	ch = forms[i]
	if not _form_locked():
		app.save.d.form[ch.id] = i + 1
		app.save.flush()
	scroll = 0.0
	head.clear()
	body.clear()
	_layout()
	app.snd.play("select")

## 두 번째 방식을 산다: 조건을 채웠고 차원석이 있으면. 두 번 눌러야 산다
func _buy_form() -> void:
	var d: Dictionary = app.save.d
	if Content.form_wins(d, ch.id) < int(C.FORM.need) or int(d.stones) < int(C.FORM.price):
		ask = false
		app.snd.play("tick")
		return
	if not ask:
		ask = true
		app.snd.play("select")
		return
	d.stones = int(d.stones) - int(C.FORM.price)
	d.forms.append(ch.id)
	app.snd.play("powerup")
	_show_form(1)

## 줄 배치를 한 번만 계산한다 (글자 폭에 맞춰 줄바꿈)
func _layout() -> void:
	var ui = app.ui
	var x := 122.0
	var right: float = box.end.x - PAD
	var y := 78.0
	# 출신: 칸이 좁으면 이름 다음 줄로 내려 쓴다
	var ow: String = ui.wrap(ch.info.world, right - x - 30.0, "s")
	for i in ow.split("\n").size():
		var ln: String = ow.split("\n")[i]
		if i == 0: head.append(["출신", x, y, Color("b8a8c8")])
		head.append([ln, x + 30.0, y, Color("b8a8c8")])
		y += LH
	head.append(["체력  %d" % ch.stats.max_hp, x, y + 1.0, Color.WHITE])
	var bar_y := y + 15.0
	head.append(["_bars", x, bar_y, Color.WHITE])
	var top: float = max(136.0 if Shop.skins_of(ch.id).is_empty() else 156.0, bar_y + 30.0)   # 스킨이 있으면 초상화 아래 모습 이름 줄
	if not forms.is_empty():
		forms_y = top
		top += 26.0
	# 스킨이 있으면 지금 보는 모습의 이펙트 줄
	fx_y = top
	if not Shop.skins_of(ch.id).is_empty(): top += 40.0
	view = Rect2(box.position.x + 4.0, top, box.size.x - 8.0, close_btn.position.y - 6.0 - top - (28.0 if _form_locked() else 0.0))
	# 본문
	var bx: float = box.position.x + PAD
	var bw: float = box.size.x - PAD * 2.0 - 6.0   # 오른쪽은 스크롤 막대 자리
	var by := 0.0
	by = _para(ch.info.intro, bx, by, bw, Color("e8dcf0")) + 6.0
	by = _para("▶ " + ch.info.trait, bx, by, bw, Color("ffe9a0")) + 8.0
	for sk in ch.info.skills:
		body.append([sk[0], bx, by, ch.color])
		by += LH
		by = _para(sk[1], bx + 8.0, by, bw - 8.0, Color.WHITE) + 5.0
	body_h = by

func _para(s: String, x: float, y: float, w: float, col: Color) -> float:
	for ln in app.ui.wrap(s, w, "s").split("\n"):
		body.append([ln, x, y, col])
		y += LH
	return y

func _max_scroll() -> float:
	return max(0.0, body_h - view.size.y)

func update(dt: float) -> void:
	var inp = app.inp
	slide = move_toward(slide, 0.0, dt * 6.0)
	if looks.size() > 1:
		# 초상화: 좌우로 끌기, 휠, ←/→, 양옆 단추
		for id in inp.pointers:
			if not _hp.has(id) and POR.has_point(inp.pointers[id].start): _hp[id] = inp.pointers[id].start.x
		for id in _hp.keys():
			if inp.pointers.has(id):
				var dx: float = inp.pointers[id].pos.x - _hp[id]
				if absf(dx) > 24.0:
					_go(-1 if dx > 0.0 else 1)
					_hp[id] = inp.pointers[id].pos.x
				continue
			_hp.erase(id)
		if inp.wheel != 0.0 and POR.has_point(inp.mouse):
			_go(int(signf(inp.wheel)))
			inp.wheel = 0.0
		var nx: int = inp.nav().x
		if nx != 0: _go(nx)
		if inp.tapped(arrow_l): _go(-1)
		elif inp.tapped(arrow_r): _go(1)
	# 끌어서 넘기기 (상자 안에서만)
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		scroll -= p.pos.y - _ptr[id]
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	scroll += inp.wheel * LH * 2.0
	if inp.held("up"): scroll -= 160.0 * dt
	if inp.held("down"): scroll += 160.0 * dt
	scroll = clamp(scroll, 0.0, _max_scroll())
	if not forms.is_empty():
		for i in 2:
			if inp.tapped(_form_btn(i)) and ch != forms[i]:
				_show_form(i)
				return
		if inp.random_hit():
			_show_form(1 - forms.find(ch))
			return
		if _form_locked() and (inp.confirm() or inp.tapped(_buy_btn())):
			_buy_form()
			return
	if inp.tapped(cards_btn):
		app.snd.play("select")
		app.push(load("res://game/scenes/cardlist.gd").new(app, "%s · 강화 카드" % (ch.form_name if ch.get("form") == 2 else ch.name), ch.color, Deck.pool(ch, Deck.of(app.save.d, ch)).filter(func(u): return not u.get("common", false))))
		return
	if inp.tapped(deck_btn):
		app.snd.play("select")
		app.push(load("res://game/scenes/deck.gd").new(app, ch))
		return
	var out := false
	for t in inp.taps:
		if not box.has_point(t): out = true
	if inp.back() or inp.confirm() or inp.tapped(close_btn) or out:
		app.snd.play("select")
		app.pop()

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.8)
	ui.panel(box.position.x, box.position.y, box.size.x, box.size.y, ch.color, Color(0.06, 0.04, 0.1, 0.97))
	_draw_look(ui)
	var x := 122.0
	ui.text(ch.title, x, 34, {"size": "s", "color": Color("d8c8e8")})
	ui.text(ch.name, x, 46, {"size": "l", "color": ch.color})
	for h in head:
		if h[0] == "_bars":
			_bar(h[1], h[2], "이동", ch.stats.speed, 170.0)
			_bar(h[1], h[2] + 12.0, "저속", ch.stats.focus_speed, 80.0)
		else:
			ui.text(h[0], h[1], h[2], {"size": "s", "color": h[3]})
	if not forms.is_empty():
		for i in 2:
			var on: bool = ch == forms[i]
			var lk: bool = i == 1 and not app.save.d.forms.has(ch.id)
			ui.button(_form_btn(i), forms[i].form_name + (" (잠김)" if lk else ""), on, {"size": "s", "color": Color("8a7a9a") if lk and not on else Color.WHITE})
		if _form_locked():
			var w: int = mini(Content.form_wins(app.save.d, ch.id), int(C.FORM.need))
			var lb: String = "최종보스 %d종 격파 %d/%d  ·  차원석 %d" % [int(C.FORM.need), w, int(C.FORM.need), int(C.FORM.price)]
			var ok: bool = w >= int(C.FORM.need) and int(app.save.d.stones) >= int(C.FORM.price)
			if ok: lb = "한 번 더 누르면 엽니다 (차원석 %d)" % int(C.FORM.price) if ask else "열기 (차원석 %d)" % int(C.FORM.price)
			elif w >= int(C.FORM.need): lb = "차원석이 모자랍니다 (%d / %d)" % [int(app.save.d.stones), int(C.FORM.price)]
			ui.button(_buy_btn(), lb, ok, {"size": "s", "color": Color("ffe9a0") if ok else Color("8a7a9a")})
	if looks.size() > 1:
		var fr := Rect2(box.position.x + PAD, fx_y, box.size.x - PAD * 2.0, 35)
		ui.c.draw_rect(fr, Color(0.03, 0.02, 0.06, 0.7))
		ui.c.draw_rect(fr, Color(ch.color, 0.3), false, 1.0)
		ui.text("이펙트", fr.position.x + 5.0, fr.position.y + 3.0, {"size": "s", "color": Color("b8a8c8")})
		SkinFx.draw_show(app, ui.c, looks[li], fr.grow_individual(-34.0, 0.0, 0.0, 0.0), Time.get_ticks_msec() / 1000.0, Color(1, 1, 1, 1.0 - slide * slide * 0.6))
	# 본문: 영역 안에 다 들어가는 줄만 그린다 (잘린 줄이 비어져 나오지 않게)
	for b in body:
		var y: float = view.position.y + b[2] - scroll
		if y < view.position.y - 1.0 or y + LH > view.end.y + 1.0: continue
		ui.text(b[0], b[1], y, {"size": "s", "color": b[3]})
	# 넘치면 오른쪽에 스크롤 막대
	var ms := _max_scroll()
	if ms > 0.0:
		var tx: float = box.end.x - 7.0
		ui.c.draw_rect(Rect2(tx, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = max(16.0, view.size.y * view.size.y / body_h)
		var ty: float = view.position.y + (view.size.y - th) * scroll / ms
		ui.c.draw_rect(Rect2(tx, ty, 2, th), ch.color)
	ui.button(cards_btn, "강화 카드", false, {"size": "s"})
	ui.button(deck_btn, "카드 구성", false, {"size": "s", "color": Color("ffd24a") if app.save.d.decks.has(Deck.key(ch)) else Color.WHITE})
	ui.button(close_btn, "닫기", true, {"size": "s"})

## 초상화(모습 고르기). 스킨이 있으면 양옆 ◀ ▶, 아래에 모습 이름·상태와 점
func _draw_look(ui) -> void:
	var sd: Dictionary = app.save.d
	var lid: String = looks[li]
	var it: Dictionary = Shop.item(lid)
	var own: bool = li == 0 or Shop.owned(sd, it)
	var key: String = lid if app.assets.chars.has(lid) else ch.id
	var por: Dictionary = app.assets.chars[key].portraits
	var k: float = slide * slide
	var x: float = POR.position.x + roundf(slide * 10.0)
	ui.portrait(por.base, x, POR.position.y, POR.size.x, Color(1, 1, 1, 1.0 - k * 0.6) if own else Color(0.32, 0.3, 0.38, 1.0 - k * 0.6), ch.color)
	if looks.size() < 2: return
	var blink: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 250.0)
	ui.text("◀", arrow_l.get_center().x, arrow_l.position.y + 8, {"size": "s", "align": "center", "color": Color(1, 1, 1, blink)})
	ui.text("▶", arrow_r.get_center().x, arrow_r.position.y + 8, {"size": "s", "align": "center", "color": Color(1, 1, 1, blink)})
	# 모습 이름 (스킨 이름에서 캐릭터 이름을 뗀다: '잔월의 마녀 노엘' → '잔월의 마녀')
	var nm: String = "기본 모습" if li == 0 else str(it.name).trim_suffix(" " + ch.name)
	var st: String = "장착 중" if own and Shop.look(sd, ch.id) == lid else ""
	var y: float = POR.end.y + 4.0
	ui.text(nm, POR.get_center().x, y, {"size": ui.fit(nm, POR.size.x + 8.0, ["s"]), "align": "center", "color": ch.color if own else Color("8a7a9a")})
	for j in looks.size():
		var on: bool = j == li
		var dx: float = POR.get_center().x + (j - (looks.size() - 1) / 2.0) * 7.0
		ui.c.draw_rect(Rect2(dx - (2.0 if on else 1.0), y + 15.0, 4.0 if on else 2.0, 2), ch.color if on else Color(0.4, 0.35, 0.5))
	if own:
		if st != "": ui.text(st, box.end.x - PAD, y, {"size": "s", "align": "right", "color": Color("9affc8")})
	else:
		# 없는 스킨: 상점 값 (초상화는 위층에 그려져 그 위에는 얹지 못한다)
		var pr: String = "%d" % Shop.price(it)
		var px: float = box.end.x - PAD - ui.width(pr, "s")
		ui.text(pr, box.end.x - PAD, y, {"size": "s", "align": "right", "color": Color("7fe8ff")})
		ui.tex(app.assets.icons.stone, px - 13.0, y)
		ui.text("상점에서 구매", px - 16.0, y, {"size": "s", "align": "right", "color": Color("8a7a9a")})

## 능력치 막대: 이름, 값, 막대가 가득 찼을 때의 값
func _bar(x: float, y: float, label: String, v: float, full: float) -> void:
	var ui = app.ui
	ui.text(label, x, y, {"size": "s", "color": Color("b8a8c8")})
	var w: float = box.end.x - PAD - (x + 30.0)
	ui.c.draw_rect(Rect2(x + 30, y + 5, w, 4), Color(0.2, 0.15, 0.3))
	ui.c.draw_rect(Rect2(x + 30, y + 5, roundf(w * clamp(v / full, 0.0, 1.0)), 4), ch.color)
