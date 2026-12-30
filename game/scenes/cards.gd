# 카드 도감: 공용·공용 진화·보스 카드·캐릭터별 카드 묶음. 묶음마다 얻은 수를 보이고, 누르면 카드 목록(cardlist.gd, 얻은 것만 효과가 보인다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Ct = preload("res://game/content/index.gd")
const Loot = preload("res://game/content/loot.gd")
const Deck = preload("res://game/content/deck.gd")
const ROW_H := 22.0
const Y0 := 60.0

var app
var groups: Array = []   # [이름, 색, 카드 배열]
var sel := 0
var scroll := 0.0
var close_btn := Rect2(85, 448, 100, 24)
var _ptr := {}

func _init(a) -> void:
	app = a
	var com: Array = Ct.common_upgrades() + Deck.common_extras()
	groups.append(["공용 카드", Color("ffe9a0"), com.filter(func(u): return not u.has("evo"))])
	groups.append(["공용 진화", Color("ffb0ff"), com.filter(func(u): return u.has("evo"))])
	groups.append(["보스 카드", Color("ffd24a"), Loot.list().filter(func(u): return not u.get("heir", false))])
	groups.append(["최종보스 카드", Color("ffb08a"), Loot.finals()])
	for ch in Ct.characters():
		groups.append([ch.name, ch.color, ch.upgrades() + Deck.own_extras(ch)])
		# 두 번째 전투 방식: 새로 생기거나 효과가 바뀌는 카드만
		var f = Ct.second(ch.id)
		if f != null: groups.append(["%s · %s" % [ch.name, f.form_name], ch.color, (f.upgrades() + Deck.own_extras(f)).filter(func(u): return u.get("form", false))])

func _cards(i: int) -> Array:
	return groups[i][2]

func _count(i: int) -> Vector2i:
	var seen: Dictionary = app.save.d.get("cards", {})
	var cs: Array = _cards(i)
	return Vector2i(cs.filter(func(u): return seen.has(u.id)).size(), cs.size())

func _row(i: int) -> Rect2:
	return Rect2(10, Y0 + i * ROW_H - scroll, C.W - 20, ROW_H - 3)

func _view() -> Rect2:
	return Rect2(0, Y0 - 2, C.W, close_btn.position.y - 6 - Y0)

func update(dt: float) -> void:
	var inp = app.inp
	var maxs: float = maxf(0.0, groups.size() * ROW_H - _view().size.y)
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if _view().has_point(p.start): _ptr[id] = p.pos.y
			continue
		scroll -= p.pos.y - _ptr[id]
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	scroll += inp.wheel * ROW_H
	var n: int = inp.nav().y
	if n != 0:
		sel = posmod(sel + n, groups.size())
		var r := _row(sel)
		if r.position.y < Y0: scroll -= Y0 - r.position.y
		if r.end.y > _view().end.y: scroll += r.end.y - _view().end.y
	scroll = clampf(scroll, 0.0, maxs)
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	var go := -1
	if inp.confirm(): go = sel
	for i in groups.size():
		if _view().has_point(_row(i).get_center()) and inp.tapped(_row(i)): go = i
	if go >= 0:
		sel = go
		app.snd.play("select")
		var g: Array = groups[go]
		app.push(load("res://game/scenes/cardlist.gd").new(app, g[0], g[1], _cards(go), app.save.d.get("cards", {})))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.92)
	ui.text("카드 도감", C.W / 2, 16, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	var all := Vector2i.ZERO
	for i in groups.size(): all += _count(i)
	ui.text("얻은 카드 %d / %d" % [all.x, all.y], C.W / 2, 42, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	for i in groups.size():
		var r := _row(i)
		if r.position.y < Y0 - 3 or r.end.y > _view().end.y + 1: continue
		var k := _count(i)
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if i == sel else Color(groups[i][1], 0.5))
		ui.text(groups[i][0], r.position.x + 8, r.position.y + 3, {"size": "s", "color": groups[i][1]})
		ui.text("%d / %d" % [k.x, k.y], r.end.x - 8, r.position.y + 3, {"size": "s", "align": "right", "color": Color("9affc8") if k.x == k.y else Color("d8c8e8")})
	ui.button(close_btn, "닫기", true, {"size": "s"})
