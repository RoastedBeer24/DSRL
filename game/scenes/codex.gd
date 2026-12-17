# 보스 도감: 목록. 제목 화면의 '도감'에서 연다.
# 세계마다 묶음(세계 이름 + 카드 줄). 한 줄에 들어가는 카드 수(COLS)를 넘으면 구역 보스·중간보스로 줄을 나누고,
# 그래도 넘치면 다음 줄로 넘긴다 (세계·보스가 늘어도 화면 폭을 넘지 않는다). 맨 끝에 최종보스.
# 만난 보스만 보이고, 콘솔의 /unlock all 이면 전부 보인다.
# 카드를 누르면(또는 Enter) 상세(codex_entry.gd). 끌기(놓으면 관성)·휠·방향키로 넘긴다.
# 스크롤은 목표 위치(goal)로 부드럽게 따라가고, 칸 밖으로 걸친 줄은 위아래를 배경으로 덮어 잘라 보인다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const HEAD := 13.0        # 세계 이름 줄 높이
const CH := 81.0          # 카드 높이
const LG := 4.0           # 카드 줄 사이
const CW := 82.0          # 카드 폭
const CG := 4.0           # 카드 사이
const POR := 48.0         # 카드 초상화 크기
const COLS := int((C.W - 16.0 + CG) / (CW + CG))   # 한 줄에 들어가는 카드 수

var app
var opaque := true     # 아래 장면(제목)은 그리지 않는다
var rows: Array = []      # 카드 줄 [{world, head(세계 첫 줄인가), y(내용 안 위치), h, items:[{def, world, kind, i, row, col}]}]
var total_h := 0.0        # 내용 전체 높이
var list: Array = []      # 모든 항목 (순서대로)
var view := Rect2(0, 52, C.W, 388.0)
var close_btn := Rect2(140, 446, 100, 24)
var cards_btn := Rect2(30, 446, 100, 24)   # 공용 강화 카드 목록
var scroll := 0.0
var goal := 0.0          # 스크롤이 따라가는 목표 (휠·키보드)
var vel := 0.0           # 끌다 놓았을 때의 관성 (초당)
var sel := 0
var t := 0.0
var _ptr := {}            # 끌기: 포인터 id → 지난 y
var _drag := false
const BG := Color(0.05, 0.03, 0.09)

func _init(a) -> void:
	app = a
	# 세계별로 모은다 (순서는 codex_entries 그대로)
	var groups: Array = []
	for en in Content.codex_entries():
		if groups.is_empty() or groups[-1].world != en.world:
			groups.append({"world": en.world, "items": []})
		groups[-1].items.append(en)
	var y := 0.0
	for gr in groups:
		# 한 줄에 다 들어가면 한 줄, 아니면 종류(구역 보스·중간보스)마다 나눈 뒤 COLS 씩 끊는다
		var parts: Array = []
		if gr.items.size() <= COLS: parts.append(gr.items)
		else:
			for en in gr.items:
				if parts.is_empty() or parts[-1][-1].kind != en.kind: parts.append([])
				parts[-1].append(en)
		var first := true
		for part in parts:
			var k := 0
			while k < part.size():
				var h: float = (HEAD if first else 0.0) + CH
				var row := {"world": gr.world, "head": first, "y": y, "h": h, "items": []}
				for en in part.slice(k, k + COLS):
					var it: Dictionary = en.duplicate()
					it["i"] = list.size()
					it["row"] = rows.size()
					it["col"] = row.items.size()
					row.items.append(it)
					list.append(it)
				rows.append(row)
				y += h + LG
				k += COLS
				first = false
		y += 2.0   # 세계 사이 조금 더 띄운다
	total_h = y

func known(id: String) -> bool:
	var d: Dictionary = app.save.d
	if d.get("codex_all", false): return true
	return int(d.get("codex", {}).get(id, {}).get("met", 0)) > 0

func _max_scroll() -> float:
	return max(0.0, total_h - view.size.y)

func _row_y(r: int) -> float:
	return view.position.y + rows[r].y - scroll

func _card(it: Dictionary) -> Rect2:
	var row: Dictionary = rows[it.row]
	var n: int = row.items.size()
	var x0: float = (C.W - (n * CW + (n - 1) * CG)) / 2.0
	return Rect2(x0 + it.col * (CW + CG), _row_y(it.row) + (HEAD if row.head else 0.0), CW, CH)

func _open(i: int) -> void:
	sel = i
	if not known(list[i].def.id):
		app.snd.play("pop")
		return
	app.snd.play("select")
	app.push(load("res://game/scenes/codex_entry.gd").new(app, self, i))

## 고른 카드가 보이도록 목표 스크롤을 옮긴다. 되도록 그 세계 이름부터 보이게
func _show_sel() -> void:
	var row: Dictionary = rows[list[sel].row]
	var hy: float = row.y
	for r in rows:
		if r.world == row.world and r.head:
			hy = r.y
			break
	var bottom: float = row.y + row.h
	if row.y < goal or bottom > goal + view.size.y:
		goal = hy if bottom - hy <= view.size.y else (row.y if row.y < goal else bottom - view.size.y)
	goal = clamp(goal, 0.0, _max_scroll())
	vel = 0.0

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	var ms: float = _max_scroll()
	# 끌어서 넘기기: 손가락을 그대로 따라가고, 놓으면 그 빠르기로 미끄러지다 멈춘다
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		var d: float = p.pos.y - _ptr[id]
		scroll -= d
		if dt > 0.0: vel = lerpf(vel, -d / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	_drag = not _ptr.is_empty()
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
	# 휠: 반 줄씩 (목표를 옮기고 부드럽게 따라간다)
	if inp.wheel != 0.0:
		vel = 0.0
		goal = clamp(goal + inp.wheel * (CH + LG) * 0.5, 0.0, ms)
	# 키보드: 좌우는 한 칸, 위아래는 화면에서 가장 가까운 줄의 가장 가까운 카드
	var nv: Vector2i = inp.nav()
	if nv != Vector2i.ZERO:
		var it: Dictionary = list[sel]
		if nv.x != 0: sel = clampi(sel + nv.x, 0, list.size() - 1)
		elif nv.y != 0:
			var r: int = clampi(it.row + nv.y, 0, rows.size() - 1)
			var cx: float = _card(it).get_center().x
			var best: Dictionary = rows[r].items[0]
			for o in rows[r].items:
				if absf(_card(o).get_center().x - cx) < absf(_card(best).get_center().x - cx): best = o
			sel = best.i
		app.snd.play("pop")
		_show_sel()
	if not _drag and vel == 0.0:
		scroll = lerpf(scroll, goal, 1.0 - exp(-14.0 * dt))
		if absf(goal - scroll) < 0.3: scroll = goal
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.tapped(cards_btn):
		app.snd.play("select")
		var Ct = preload("res://game/content/index.gd")
		app.push(load("res://game/scenes/cardlist.gd").new(app, "공용 강화 카드", Color("ffe9a0"), Ct.common_upgrades()))
		return
	if inp.confirm():
		_open(sel)
		return
	for tp in inp.taps:
		if not view.has_point(tp): continue
		for it in list:
			if _visible(it.row) and _card(it).has_point(tp):
				_open(it.i)
				return

## 줄이 칸에 조금이라도 걸치는가 (걸친 줄은 그리고, 칸 밖 부분은 배경으로 덮는다)
func _visible(r: int) -> bool:
	var y: float = _row_y(r)
	return y + rows[r].h > view.position.y and y < view.end.y

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), BG)
	ui.clip = view
	for r in rows.size():
		if not _visible(r): continue
		var y: float = _row_y(r)
		var w = rows[r].world
		if rows[r].head:
			ui.text(w.name, 10, y, {"size": "s", "color": Color(w.bg[3])})
			c.draw_rect(Rect2(10 + ui.width(w.name, "s") + 4, y + 6, C.W - 20 - ui.width(w.name, "s") - 4, 1), Color(w.bg[3], 0.35))
		for it in rows[r].items: _draw_card(c, it)
	ui.clip = Rect2()
	# 칸 밖으로 걸친 부분은 배경으로 덮고, 경계는 살짝 흐리게 (잘린 줄이 갑자기 나타나거나 사라지지 않게)
	c.draw_rect(Rect2(0, 0, C.W, view.position.y), BG)
	c.draw_rect(Rect2(0, view.end.y, C.W, C.H - view.end.y), BG)
	for i in 6:
		var a: float = 0.85 * (1.0 - i / 6.0)
		c.draw_rect(Rect2(0, view.position.y + i, C.W - 6, 1), Color(BG, a))
		c.draw_rect(Rect2(0, view.end.y - 1 - i, C.W - 6, 1), Color(BG, a))
	var found := 0
	for it in list:
		if known(it.def.id): found += 1
	ui.text("보스 도감", C.W / 2, 10, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	ui.text("발견 %d / %d" % [found, list.size()], C.W / 2, 36, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	# 넘치면 오른쪽에 스크롤 막대
	var ms := _max_scroll()
	if ms > 0.0:
		c.draw_rect(Rect2(C.W - 4, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = max(16.0, view.size.y * view.size.y / total_h)
		c.draw_rect(Rect2(C.W - 4, view.position.y + (view.size.y - th) * scroll / ms, 2, th), Color("ffd24a"))
	ui.button(cards_btn, "공용 카드", false, {"size": "s"})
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
		var kind: String = {"zone": "구역 보스", "mid": "중간보스", "final": "최종 보스", "hidden": "히든 보스"}[it.kind]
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
		# 대기 모습의 몸 범위만 칸에 맞춘다 (프레임의 빈 여백은 빼고)
		var bd: Rect2 = app.assets.boss_body(B)
		var k: float = min(POR / bd.size.x, POR / bd.size.y) * 0.9
		var dst := Rect2(px + (POR - bd.size.x * k) / 2.0, py + (POR - bd.size.y * k) / 2.0, bd.size.x * k, bd.size.y * k)
		var fr0: int = B.meta.animations.idle.frames[0]
		c.draw_texture_rect_region(B.tex, dst, Rect2(app.assets.boss_src(B, fr0).position + bd.position, bd.size), Color(0.16, 0.12, 0.22))
		ui.text("???", r.get_center().x, r.end.y - 13, {"size": "s", "align": "center", "color": Color("6a5a7a")})

func state() -> Dictionary:
	var found := 0
	for it in list:
		if known(it.def.id): found += 1
	return {"screen": "codex", "sel": sel, "id": list[sel].def.id, "found": found, "total": list.size(), "scroll": scroll}
