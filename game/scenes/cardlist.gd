# 강화 카드 목록. 캐릭터 정보창('강화 카드')과 도감('공용 카드')이 띄운다.
# 카드마다 갈래·이름·단계별 효과를 적는다. 넘치면 끌기·휠·위아래 키로 넘겨 본다. 닫기 버튼, 바깥 누르기, Esc 로 닫는다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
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

## cards: 강화 정의 배열 (upgrades.gd 형식: branch·name·max·desc(lv))
## seen: 카드 도감으로 열 때 저장의 cards (얻은 카드 id). 주면 얻지 않은 카드는 이름 대신 ??? 와 얻는 법만 보인다
func _init(a, title_: String, color: Color, cards: Array, seen = null) -> void:
	app = a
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
		if int(u.max) > 1: head += "  (최대 %d단계)" % int(u.max)
		if seen != null and got: head = "✓ " + head
		body.append([head, x, y, col if got else Color("8a7a9a")])
		y += LH + 1.0
		# 진화: 재료 (얻기 전에도 보인다)
		if u.has("evo"):
			var ms: Array = []
			for id in u.evo:
				var nm: String = id
				for c in cards:
					if c.id == id: nm = c.name
				ms.append(nm)
			body.append(["재료: " + " + ".join(ms) + " (둘 다 최대 단계)", x + 8.0, y, Color("ffb0ff")])
			y += LH
		if u.has("loot"):
			var bd = preload("res://game/content/index.gd").find_boss(u.loot)
			body.append(["%s을(를) 쓰러뜨린 뒤의 강화에서" % (bd.name if bd != null else u.loot), x + 8.0, y, Color("ffd24a")])
			y += LH
		if not got:
			y += 6.0
			continue
		for lv in range(1, int(u.max) + 1):
			var d: String = str(u.desc.call(lv))
			var pre: String = ("%d단계  " % lv) if int(u.max) > 1 else ""
			var lines: PackedStringArray = ui.wrap(pre + d, w - 8.0, "s").split("\n")
			for ln in lines:
				body.append([ln, x + 8.0, y, Color.WHITE, true])
				y += LH
		var ex: Array = u.get("excl", [])
		if not ex.is_empty():
			var names: Array = []
			for c in cards:
				if ex.has(c.id): names.append(c.name)
			if not names.is_empty():
				body.append(["함께 고를 수 없음: " + ", ".join(names), x + 8.0, y, Color("b8a8c8")])
				y += LH
		y += 6.0
	body_h = y

func _max_scroll() -> float:
	return max(0.0, body_h - view.size.y)

func update(dt: float) -> void:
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
	ui.text(title, C.W / 2, 34, {"align": "center", "color": col})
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
