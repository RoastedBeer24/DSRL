# 캐릭터 정보창. 제목 화면에서 초상화를 누르면 뜬다. 닫기 버튼, 바깥 누르기, Esc 로 닫는다.
# 소개·특징·기술 설명은 상자 안 스크롤 영역에 그린다. 넘치면 끌기·휠·위아래 키로 넘겨 본다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Shop = preload("res://game/content/shop.gd")
const LH := 13.0          # 작은 글자 한 줄 높이
const PAD := 10.0         # 상자 안쪽 여백

var app
var ch
var box := Rect2(10, 24, C.W - 20, 432)
var close_btn := Rect2(140, 424, 100, 24)
var cards_btn := Rect2(30, 424, 100, 24)   # 이 캐릭터의 고유 강화 카드 목록
var head: Array = []      # 머리 부분 줄 [글, x, y, 색]
var body: Array = []      # 스크롤 영역 줄 [글, x, 영역 안 y, 색]
var view := Rect2()       # 스크롤 영역 (게임 좌표)
var body_h := 0.0
var scroll := 0.0
var _ptr := {}            # 끌기: 포인터 id → 지난 y

func _init(a, character) -> void:
	app = a
	ch = character
	_layout()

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
	var top: float = max(136.0, bar_y + 30.0)
	view = Rect2(box.position.x + 4.0, top, box.size.x - 8.0, close_btn.position.y - 6.0 - top)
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
	if inp.tapped(cards_btn):
		app.snd.play("select")
		app.push(load("res://game/scenes/cardlist.gd").new(app, "%s · 강화 카드" % ch.name, ch.color, ch.upgrades()))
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
	var por: Dictionary = app.assets.chars[Shop.look(app.save.d, ch.id)].portraits
	ui.portrait(por.base, 18, 32, 96, Color.WHITE, ch.color)
	var x := 122.0
	ui.text(ch.title, x, 34, {"size": "s", "color": Color("d8c8e8")})
	ui.text(ch.name, x, 46, {"size": "l", "color": ch.color})
	for h in head:
		if h[0] == "_bars":
			_bar(h[1], h[2], "이동", ch.stats.speed, 170.0)
			_bar(h[1], h[2] + 12.0, "저속", ch.stats.focus_speed, 80.0)
		else:
			ui.text(h[0], h[1], h[2], {"size": "s", "color": h[3]})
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
	ui.button(close_btn, "닫기", true, {"size": "s"})

## 능력치 막대: 이름, 값, 막대가 가득 찼을 때의 값
func _bar(x: float, y: float, label: String, v: float, full: float) -> void:
	var ui = app.ui
	ui.text(label, x, y, {"size": "s", "color": Color("b8a8c8")})
	var w: float = box.end.x - PAD - (x + 30.0)
	ui.c.draw_rect(Rect2(x + 30, y + 5, w, 4), Color(0.2, 0.15, 0.3))
	ui.c.draw_rect(Rect2(x + 30, y + 5, roundf(w * clamp(v / full, 0.0, 1.0)), 4), ch.color)
