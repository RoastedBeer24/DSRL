# 보스 도감: 목록. 제목 화면의 '도감'에서 연다.
# 세계마다 한 줄(구역 보스, 중간보스 둘), 맨 끝에 최종보스. 만난 보스만 보이고, 콘솔의 /unlock all 이면 전부 보인다.
# 카드를 누르면(또는 Enter) 상세(codex_entry.gd). 끌기·휠·위아래 키로 넘긴다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const ROW := 96.0         # 한 줄 높이 (세계 이름 + 카드)
const CW := 82.0          # 카드 폭
const CG := 4.0           # 카드 사이
const POR := 48.0         # 카드 초상화 크기

var app
var opaque := true     # 아래 장면(제목)은 그리지 않는다
var rows: Array = []      # [{world, items:[{def, world, kind, i}]}]
var list: Array = []      # 모든 항목 (순서대로)
var view := Rect2(0, 52, C.W, ROW * 4.0)
var close_btn := Rect2(85, 446, 100, 24)
var scroll := 0.0
var sel := 0
var t := 0.0
var _ptr := {}            # 끌기: 포인터 id → 지난 y
var _drag := false

func _init(a) -> void:
	app = a
	var cur = null
	for en in Content.codex_entries():
		if cur == null or cur.world != en.world:
			cur = {"world": en.world, "items": []}
			rows.append(cur)
		var it: Dictionary = en.duplicate()
		it["i"] = list.size()
		it["row"] = rows.size() - 1
		it["col"] = cur.items.size()
		cur.items.append(it)
		list.append(it)

func known(id: String) -> bool:
	var d: Dictionary = app.save.d
	if d.get("codex_all", false): return true
	return int(d.get("codex", {}).get(id, {}).get("met", 0)) > 0

func _max_scroll() -> float:
	return max(0.0, rows.size() * ROW - view.size.y)

func _card(it: Dictionary) -> Rect2:
	var n: int = rows[it.row].items.size()
	var x0: float = (C.W - (n * CW + (n - 1) * CG)) / 2.0
	return Rect2(x0 + it.col * (CW + CG), view.position.y + it.row * ROW - scroll + 13.0, CW, ROW - 15.0)

func _open(i: int) -> void:
	sel = i
	if not known(list[i].def.id):
		app.snd.play("pop")
		return
	app.snd.play("select")
	app.push(load("res://game/scenes/codex_entry.gd").new(app, self, i))

## 고른 카드가 보이도록 넘긴다
func _show_sel() -> void:
	var top: float = list[sel].row * ROW
	if top < scroll: scroll = top
	elif top + ROW > scroll + view.size.y: scroll = top + ROW - view.size.y

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	# 끌어서 넘기기
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		scroll -= p.pos.y - _ptr[id]
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	_drag = not _ptr.is_empty()
	scroll += inp.wheel * ROW * 0.5
	# 키보드: 좌우는 한 칸, 위아래는 한 줄
	var nv: Vector2i = inp.nav()
	if nv != Vector2i.ZERO:
		var it: Dictionary = list[sel]
		if nv.x != 0: sel = clampi(sel + nv.x, 0, list.size() - 1)
		elif nv.y != 0:
			var r: int = clampi(it.row + nv.y, 0, rows.size() - 1)
			var items: Array = rows[r].items
			sel = items[mini(it.col, items.size() - 1)].i
		_show_sel()
	scroll = clamp(scroll, 0.0, _max_scroll())
	# 손을 떼면 줄 단위로 맞춘다 (초상화는 잘라 그릴 수 없어서 줄이 통째로 보이게)
	if not _drag:
		var snap: float = clamp(roundf(scroll / ROW) * ROW, 0.0, _max_scroll())
		scroll = move_toward(scroll, snap, max(2.0, absf(snap - scroll) * 12.0) * dt)
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.confirm():
		_open(sel)
		return
	for it in list:
		if _visible(it.row) and inp.tapped(_card(it)):
			_open(it.i)
			return

func _visible(r: int) -> bool:
	var y: float = view.position.y + r * ROW - scroll
	return y >= view.position.y - 1.0 and y + ROW <= view.end.y + 1.0

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.05, 0.03, 0.09))
	var found := 0
	for it in list:
		if known(it.def.id): found += 1
	ui.text("보스 도감", C.W / 2, 10, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	ui.text("발견 %d / %d" % [found, list.size()], C.W / 2, 36, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	for r in rows.size():
		if not _visible(r): continue
		var y: float = view.position.y + r * ROW - scroll
		var w = rows[r].world
		ui.text(w.name, 10, y, {"size": "s", "color": Color(w.bg[3])})
		c.draw_rect(Rect2(10 + ui.width(w.name, "s") + 4, y + 6, C.W - 20 - ui.width(w.name, "s") - 4, 1), Color(w.bg[3], 0.35))
		for it in rows[r].items: _draw_card(c, it)
	# 넘치면 오른쪽에 스크롤 막대
	var ms := _max_scroll()
	if ms > 0.0:
		c.draw_rect(Rect2(C.W - 4, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = max(16.0, view.size.y * view.size.y / (rows.size() * ROW))
		c.draw_rect(Rect2(C.W - 4, view.position.y + (view.size.y - th) * scroll / ms, 2, th), Color("ffd24a"))
	ui.button(close_btn, "닫기", false, {"size": "s"})

func _draw_card(c: CanvasItem, it: Dictionary) -> void:
	var ui = app.ui
	var r := _card(it)
	var def: Dictionary = it.def
	var col := Color(def.color)
	var kn := known(def.id)
	var is_sel: bool = it.i == sel
	ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if is_sel else (col.darkened(0.3) if kn else Color("3a2a4a")), Color(0.08, 0.05, 0.12, 0.92))
	# 카드 폭에 안 들어가는 이름은 두 줄로 쓰고, 그 자리를 위해 위의 종류 글자를 생략한다
	var two: bool = kn and ui.width(def.name, "s") > CW - 10.0 and def.name.contains(" ")
	if not two:
		var kind: String = {"zone": "구역 보스", "mid": "중간보스", "final": "최종 보스"}[it.kind]
		ui.text(kind, r.get_center().x, r.position.y + 2, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	var px: float = r.get_center().x - POR / 2.0
	var py: float = r.position.y + (5.0 if two else 16.0)
	if kn:
		var por: Dictionary = app.assets.bosses[def.id].portraits
		ui.portrait(por.get("base"), px, py, POR, Color.WHITE, col)
		if two:
			ui.text(ui.wrap(def.name, CW - 10.0, "s"), r.get_center().x, r.end.y - 26, {"size": "s", "align": "center", "color": col, "lh": 12})
		else:
			ui.text(def.name, r.get_center().x, r.end.y - 13, {"size": "s", "align": "center", "color": col})
		var rec: Dictionary = app.save.d.codex.get(def.id, {})
		if int(rec.get("down", 0)) > 0: ui.text("★", r.end.x - 4, r.position.y + 2, {"size": "s", "align": "right", "color": Color("ffd24a")})
	else:
		# 모르는 보스: 도트의 검은 그림자만
		c.draw_rect(Rect2(px, py, POR, POR), Color(0.03, 0.02, 0.06))
		var B: Dictionary = app.assets.bosses[def.id].sheet
		var fw: float = B.meta.frame[0]
		var fh: float = B.meta.frame[1]
		var sz: Vector2 = app.assets.boss_size(B)
		var k: float = min(POR / sz.x, POR / sz.y) * 0.9 / app.assets.density(B)
		var dst := Rect2(px + (POR - fw * k) / 2.0, py + (POR - fh * k) / 2.0, fw * k, fh * k)
		c.draw_texture_rect_region(B.tex, dst, Rect2(0, 0, fw, fh), Color(0.16, 0.12, 0.22))
		ui.text("???", r.get_center().x, r.end.y - 13, {"size": "s", "align": "center", "color": Color("6a5a7a")})

func state() -> Dictionary:
	var found := 0
	for it in list:
		if known(it.def.id): found += 1
	return {"screen": "codex", "sel": sel, "id": list[sel].def.id, "found": found, "total": list.size(), "scroll": scroll}
