# 판 기록: 1구역 이상 돌파한 판을 최근 것부터 C.HISTORY_MAX 개까지 (play.gd 의 _history 가 남긴다).
# 목록에서 하나를 누르면 자세히: 지난 구역, 고른 강화·저주, 결과, 피해 기록.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")

var app
var opaque := true
var list: Array = []
var open := -1              # 자세히 보는 기록 번호 (-1 이면 목록)
var sel := 0
var scroll := 0.0
var vel := 0.0
var _ptr := {}
var _moved := 0.0
const VIEW := Rect2(0, 44, C.W, 362)
const RH := 40.0
const CLOSE := Rect2(85, 446, 100, 24)
const STATS := Rect2(218, 12, 48, 18)    # 통계 (stats.gd)

func _init(a) -> void:
	app = a
	list = app.save.d.get("history", [])

func _max_scroll() -> float:
	if open >= 0: return 0.0
	return maxf(0.0, list.size() * RH - VIEW.size.y)

func _row(i: int) -> Rect2:
	return Rect2(8, VIEW.position.y + i * RH - scroll, C.W - 16, RH - 4)

func update(dt: float) -> void:
	var inp = app.inp
	if open >= 0:
		if inp.back() or inp.tapped(CLOSE) or inp.confirm():
			open = -1
			app.snd.play("select")
		return
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if VIEW.has_point(p.start): _ptr[id] = p.pos.y
			_moved = 0.0
			continue
		var dy: float = p.pos.y - _ptr[id]
		scroll -= dy
		_moved += absf(dy)
		if dt > 0.0: vel = lerpf(vel, -dy / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	if _ptr.is_empty() and absf(vel) > 20.0:
		scroll += vel * dt
		vel *= exp(-5.0 * dt)
	elif _ptr.is_empty(): vel = 0.0
	if inp.wheel != 0.0: scroll += inp.wheel * RH
	var nv: Vector2i = inp.nav()
	if nv.y != 0 and not list.is_empty():
		sel = clampi(sel + nv.y, 0, list.size() - 1)
		var r := _row(sel)
		if r.position.y < VIEW.position.y: scroll -= VIEW.position.y - r.position.y
		if r.end.y > VIEW.end.y: scroll += r.end.y - VIEW.end.y
	scroll = clampf(scroll, 0.0, _max_scroll())
	if inp.tapped(STATS):
		app.snd.play("select")
		app.push(load("res://game/scenes/stats.gd").new(app))
		return
	if inp.back() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()
		return
	if inp.confirm() and not list.is_empty():
		open = sel
		app.snd.play("select")
		return
	if _moved < 6.0:
		for tp in inp.taps:
			if not VIEW.has_point(tp): continue
			for i in list.size():
				if _row(i).has_point(tp):
					sel = i
					open = i
					app.snd.play("select")
					return

static func _when(at: int) -> String:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(at + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%d.%02d.%02d %02d:%02d" % [d.year % 100, d.month, d.day, d.hour, d.minute]

static func _mode(m: String) -> String:
	return {"solo": "혼자", "coop": "같이", "rush": "보스 러시"}.get(m, m)

func _result(h: Dictionary) -> String:
	if h.get("won", false): return "끝까지" + ((" · 이어서 %d단계" if h.get("mode", "") == "rush" else " · 깊이 %d층") % int(h.deep) if int(h.get("deep", 0)) > 0 else "")
	var k: String = h.get("killer", "")
	return ("%s에게 쓰러짐" % k) if k != "" else "쓰러짐"

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.05, 0.03, 0.09))
	ui.text("판 기록", C.W / 2, 8, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	if open >= 0:
		_draw_detail(c, list[open])
		ui.button(CLOSE, "목록", false, {"size": "s"})
		return
	if list.is_empty():
		ui.text("아직 기록이 없습니다.\n구역을 하나 이상 돌파한 판이 남습니다.", C.W / 2, 180, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	ui.clip = VIEW
	for i in list.size():
		var r := _row(i)
		if r.end.y < VIEW.position.y or r.position.y > VIEW.end.y: continue
		var h: Dictionary = list[i]
		var ch = Content.character(str(h.get("char", "")))
		var col: Color = ch.color if ch else Color.WHITE
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if i == sel else Color("3a2a4a"))
		var por = app.assets.chars.get(str(h.get("look", "")), app.assets.chars.get(str(h.get("char", "")), null))
		if por: ui.face(por.portraits.get("base"), Rect2(r.position.x + 4, r.position.y + 4, 28, 28), Rect2(64, 30, 128, 128))
		var top: String = "%s · %s" % [ch.name if ch else "?", _mode(str(h.get("mode", "")))]
		if int(h.get("depth", 0)) > 0: top += " · 심도 %d" % int(h.depth)
		ui.text(top, r.position.x + 38, r.position.y + 4, {"size": "s", "color": col})
		ui.text(_when(int(h.get("at", 0))), r.end.x - 6, r.position.y + 4, {"size": "s", "align": "right", "color": Color("6a5a7a")})
		var res := _result(h)
		ui.text(res, r.position.x + 38, r.position.y + 19, {"size": ui.fit(res, 130, ["m", "s"]), "color": Color("ffe46a") if h.get("won", false) else Color("ff9a8a")})
		ui.text("%07d" % int(h.get("score", 0)), r.end.x - 6, r.position.y + 19, {"size": "s", "align": "right", "color": Color("d8c8e8")})
	ui.clip = Rect2()
	ui.button(STATS, "통계", false, {"size": "s"})
	ui.button(CLOSE, "닫기", false, {"size": "s"})

func _draw_detail(c: CanvasItem, h: Dictionary) -> void:
	var ui = app.ui
	var ch = Content.character(str(h.get("char", "")))
	var col: Color = ch.color if ch else Color.WHITE
	var y := 40.0
	ui.text("%s  %s" % [ch.title if ch else "", ch.name if ch else "?"], C.W / 2, y, {"align": "center", "color": col})
	y += 18
	var sub := "%s · %s" % [_mode(str(h.get("mode", ""))), _when(int(h.get("at", 0)))]
	if str(h.get("mate", "")) != "": sub += " · 함께: " + str(h.mate)
	ui.text(sub, C.W / 2, y, {"size": ui.fit(sub, C.W - 16, ["s"]), "align": "center", "color": Color("8a7a9a")})
	y += 18
	var secs: int = int(h.get("time", 0))
	var st: Dictionary = h.get("st", {})
	var rows := [
		["결과", _result(h), Color("ffe46a") if h.get("won", false) else Color("ff9a8a")],
		["심도", "%d" % int(h.get("depth", 0)), Color("ff9a6a")],
		["점수", "%07d" % int(h.get("score", 0)), Color.WHITE],
		["차원석", "+%d" % int(h.get("stones", 0)), Color("7fe8ff")],
		["시간", "%d분 %02d초" % [secs / 60, secs % 60], Color.WHITE],
		["준 피해", "%d (보스 %d)" % [int(st.get("dmg_b", 0)) + int(st.get("dmg_f", 0)), int(st.get("dmg_b", 0))], Color.WHITE],
		["맞은 수 · 결계", "%d · %d" % [int(st.get("hit", 0)), int(st.get("ward", 0))], Color.WHITE],
		["지운 탄 · 스침", "%d · %d" % [int(st.get("clr", 0)), int(st.get("graze", 0))], Color.WHITE],
		["대시 · 버스트", "%d · %d" % [int(st.get("dash", 0)), int(st.get("burst", 0))], Color.WHITE],
	]
	ui.panel(14, y, C.W - 28, rows.size() * 16 + 8)
	for i in rows.size():
		var ry: float = y + 5 + i * 16
		ui.text(rows[i][0], 24, ry, {"size": "s", "color": Color("b8a8c8")})
		var v: String = rows[i][1]
		ui.text(v, C.W - 24, ry, {"size": "s", "align": "right", "color": rows[i][2]})
	y += rows.size() * 16 + 16
	# 지난 구역
	ui.text("지난 구역", 16, y, {"size": "s", "color": Color("8ad4ff")})
	y += 14
	var names: Array = []
	for wid in h.get("worlds", []):
		var w = Content.world(str(wid))
		names.append(w.name if w else str(wid))
	var wl: String = ui.wrap(" → ".join(names), C.W - 32, "s")
	ui.text(wl, 16, y, {"size": "s", "color": Color("d8c8e8"), "lh": 13})
	y += (wl.count("\n") + 1) * 13 + 8
	ui.text("고른 강화", 16, y, {"size": "s", "color": Color("8ad4ff")})
	y += 14
	var pk: String = ui.wrap(" · ".join(h.get("picked", [])), C.W - 32, "s")
	var ls: Array = Array(pk.split("\n"))
	var room: int = maxi(1, int((CLOSE.position.y - 6 - y) / 13))
	if ls.size() > room:
		ls = ls.slice(0, room)
		ls[room - 1] += " …"
	ui.text("\n".join(ls), 16, y, {"size": "s", "color": Color("d8c8e8"), "lh": 13})

func state() -> Dictionary:
	return {"screen": "history", "n": list.size(), "open": open}
