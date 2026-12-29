# 강화 카드 목록. 캐릭터 정보창('강화 카드')과 도감('공용 카드')이 띄운다.
# 일시정지의 보유 카드(own: 지금 단계의 효과·남은 재료·저주)와 강화 고르기의 진화 안내도 이 창을 쓴다.
# 카드마다 갈래·이름·단계별 효과를 적는다. 넘치면 끌기·휠·위아래 키로 넘겨 본다. 닫기 버튼, 바깥 누르기, Esc 로 닫는다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Deck = preload("res://game/content/deck.gd")
const Owned = preload("res://game/scenes/owned.gd")
const LH := 13.0          # 작은 글자 한 줄 높이
const PAD := 10.0         # 상자 안쪽 여백

var app
var title := ""
var col := Color.WHITE
var box := Rect2(10, 24, C.W - 20, 432)
var close_btn := Rect2(85, 424, 100, 24)
var view := Rect2()
var body: Array = []      # [글, x, 영역 안 y, 색] 또는 ["_line", y]
var body_h := 0.0
var scroll := 0.0
var _ptr := {}
var under = null          # 코옵: 창을 보는 동안에도 돌려야 하는 것 (func(dt))
var _names := {}          # 카드 id → 이름 (진화 재료를 적을 때)

## cards: 강화 정의 배열 (upgrades.gd 형식: branch·name·max·desc(lv))
## seen: 카드 도감으로 열 때 저장의 cards (얻은 카드 id). 주면 얻지 않은 카드는 이름 대신 ??? 와 얻는 법만 보인다
## own: 판을 하는 중인 기체. 주면 지금 단계의 효과만, 진화는 모은 재료 단계와 함께 보인다
func _init(a, title_: String, color: Color, cards: Array, seen = null, own = null) -> void:
	app = a
	for u in preload("res://game/content/index.gd").common_upgrades() + Deck.common_extras() + cards: _names[u.id] = u.name
	title = title_
	col = color
	view = Rect2(box.position.x + 4.0, 60.0, box.size.x - 8.0, close_btn.position.y - 6.0 - 60.0)
	var ui = app.ui
	var x: float = box.position.x + PAD
	var w: float = box.size.x - PAD * 2.0 - 6.0
	var y := 0.0
	for i in cards.size():
		var u: Dictionary = cards[i]
		if i > 0:
			body.append(["_line", y - 4.0])
			y += 4.0
		var got: bool = seen == null or seen.has(u.id)
		var head: String = "%s  ·  %s" % [u.get("branch", ""), u.name if got else "???"]
		var lv0: int = own.up.get(u.id, 0) if own != null else 0
		if lv0 > 0 and int(u.max) > 1: head += "  %d/%d" % [lv0, int(u.max)]
		elif int(u.max) > 1: head += "  (최대 %d단계)" % int(u.max)
		if seen != null and got: head = "✓ " + head
		body.append([head, x, y, col if got else Color("8a7a9a")])
		y += LH + 1.0
		# 진화: 재료 (얻기 전에도 보인다)
		if u.has("evo") and own != null:
			if lv0 == 0:
				for ln in ui.wrap("재료: " + Owned.evo_line(own, u).split(": ", true, 1)[1], w - 8.0, "s").split("\n"):
					body.append([ln, x + 8.0, y, Color("ffb0ff")])
					y += LH
				for ln in ui.wrap("재료를 모두 최대 단계로 모으면 다음 강화에 꼭 나온다.", w - 8.0, "s").split("\n"):
					body.append([ln, x + 8.0, y, Color("b8a8c8")])
					y += LH
		elif u.has("evo"):
			var ms: Array = u.evo.map(func(id): return _names.get(id, id))
			body.append(["재료: " + " + ".join(ms) + " (둘 다 최대 단계)", x + 8.0, y, Color("ffb0ff")])
			y += LH
		if u.get("shop", false) and seen != null and not got:
			body.append(["상점의 카드 칸에서 사서 카드 구성에 끼우면 나온다", x + 8.0, y, Color("7fe8ff")])
			y += LH
		if u.has("loot") and own == null:
			var bd = preload("res://game/content/index.gd").find_boss(u.loot)
			var bn: String = bd.name if bd != null else u.loot
			body.append(["%s%s 쓰러뜨린 뒤의 강화에서" % [bn, preload("res://game/content/shop.gd").josa(bn, "을", "를")], x + 8.0, y, Color("ffd24a")])
			y += LH
		if not got:
			y += 6.0
			continue
		for lv in (range(1, int(u.max) + 1) if lv0 == 0 else [lv0]):
			var d: String = str(u.desc.call(lv))
			var pre: String = ("%d단계  " % lv) if int(u.max) > 1 and lv0 == 0 else ""
			var lines: PackedStringArray = ui.wrap(pre + d, w - 8.0, "s").split("\n")
			for ln in lines:
				body.append([ln, x + 8.0, y, Color.WHITE, true])
				y += LH
		if own != null and not u.has("evo"):
			var ev = Owned.evo_of(own, u.id)
			if ev != null:
				for ln in ui.wrap("★ " + Owned.evo_line(own, ev), w - 8.0, "s").split("\n"):
					body.append([ln, x + 8.0, y, Color("ffb0ff")])
					y += LH
		var ex: Array = u.get("excl", []) if own == null else []
		if not ex.is_empty():
			var names: Array = []
			for c in cards:
				if ex.has(c.id): names.append(c.name)
			if not names.is_empty():
				body.append(["함께 고를 수 없음: " + ", ".join(names), x + 8.0, y, Color("b8a8c8")])
				y += LH
		y += 6.0
	if own != null and title == "보유 카드":
		for cu in Owned.curses(own):
			body.append(["_line", y - 4.0])
			y += 4.0
			body.append(["저주  ·  " + String(cu.name), x, y, Color("ff8a7a")])
			y += LH + 1.0
			for ln in ui.wrap(String(cu.text), w - 8.0, "s").split("\n"):
				body.append([ln, x + 8.0, y, Color.WHITE, true])
				y += LH
			y += 6.0
	body_h = y
	if own != null and body_h < view.size.y:   # 내용이 짧으면 창도 짧게
		var cut: float = view.size.y - body_h
		box = Rect2(box.position + Vector2(0, cut / 2.0), box.size - Vector2(0, cut))
		view = Rect2(view.position + Vector2(0, cut / 2.0), Vector2(view.size.x, body_h))
		close_btn.position.y -= cut / 2.0

func _max_scroll() -> float:
	return max(0.0, body_h - view.size.y)

func update(dt: float) -> void:
	if under != null:
		under.call(dt)
		if app.scenes[-1] != self: return     # 그사이 다른 화면으로 넘어갔다
	var inp = app.inp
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
	var out := false
	for t in inp.taps:
		if not box.has_point(t): out = true
	if inp.back() or inp.confirm() or inp.tapped(close_btn) or out:
		app.snd.play("select")
		app.pop()

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.8)
	ui.panel(box.position.x, box.position.y, box.size.x, box.size.y, col, Color(0.06, 0.04, 0.1, 0.97))
	ui.text(title, C.W / 2, box.position.y + 10.0, {"align": "center", "color": col})
	for b in body:
		if b[0] == "_line":
			var ly: float = view.position.y + b[1] - scroll
			if ly > view.position.y and ly < view.end.y:
				ui.c.draw_rect(Rect2(box.position.x + PAD, ly, box.size.x - PAD * 2.0 - 6.0, 1), Color(col, 0.25))
			continue
		var y: float = view.position.y + b[2] - scroll
		if y < view.position.y - 1.0 or y + LH > view.end.y + 1.0: continue
		ui.text(b[0], b[1], y, {"size": "s", "color": b[3], "rich": b.size() > 4})
	var ms := _max_scroll()
	if ms > 0.0:
		var tx: float = box.end.x - 7.0
		ui.c.draw_rect(Rect2(tx, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = max(16.0, view.size.y * view.size.y / body_h)
		var ty: float = view.position.y + (view.size.y - th) * scroll / ms
		ui.c.draw_rect(Rect2(tx, ty, 2, th), col)
	ui.button(close_btn, "닫기", true, {"size": "s"})
