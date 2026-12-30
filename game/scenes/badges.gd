# 배지: 보스 하나 × 캐릭터 하나마다 격파·노히트·버스트 없이·대시 없이 (cfg BADGES).
# 두 가지로 본다: 캐릭터별(한 캐릭터가 모든 보스에게서 딴 배지) / 보스별(한 보스에게서 모든 캐릭터가 딴 배지). ◀▶ 로 넘긴다.
# 타이틀 화면의 '배지'와 도감 상세의 '배지'(그 보스의 보스별 보기)에서 연다.
# ★ 는 딴 배지, ★N 은 심도 N 에서 딴 것 (같은 배지를 더 깊은 심도에서 따면 숫자가 오른다)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")

var app
var opaque := true
var by_boss := false        # true 보스별, false 캐릭터별
var ci := 0                 # 캐릭터별: 보는 캐릭터 번호
var bi := 0                 # 보스별: 보는 보스 번호 (codex_entries 차례)
var bosses: Array = []
var scroll := 0.0
var vel := 0.0
var _ptr := {}
var t := 0.0
const VIEW := Rect2(0, 86, C.W, 318)
const RH := 18.0
const NAME_W := 112.0
const CX := 120.0           # 첫 배지 칸 x
const CS := 36.0            # 배지 칸 간격
const SWITCH := Rect2(14, 412, 118, 24)
const CLOSE := Rect2(138, 412, 118, 24)
const LEFT := Rect2(6, 36, 30, 24)
const RIGHT := Rect2(C.W - 36, 36, 30, 24)
const SHORT := {"down": "격파", "nohit": "노히트", "noburst": "무버스트", "nodash": "무대시"}

## boss_id 를 주면 그 보스의 보스별 보기로 연다
func _init(a, boss_id := "") -> void:
	app = a
	bosses = Content.codex_entries().map(func(en): return en.def)
	var cid: String = str(app.save.d["char"])
	for i in Content.characters().size():
		if Content.characters()[i].id == cid: ci = i
	if boss_id != "":
		by_boss = true
		for i in bosses.size():
			if bosses[i].id == boss_id: bi = i

func _known(id: String) -> bool:
	var d: Dictionary = app.save.d
	return d.get("codex_all", false) or int(d.codex.get(id, {}).get("met", 0)) > 0

func _rows() -> Array:
	if by_boss: return Content.characters()
	return bosses

func _badge_of(boss_id: String, char_id: String) -> Dictionary:
	return app.save.d.badges.get(boss_id, {}).get(char_id, {})

func _max_scroll() -> float:
	return maxf(0.0, _rows().size() * RH - VIEW.size.y)

func _turn(d: int) -> void:
	scroll = 0.0
	if by_boss:
		# 모르는 보스는 건너뛴다 (하나도 모르면 그대로)
		for k in bosses.size():
			bi = posmod(bi + d, bosses.size())
			if _known(bosses[bi].id): break
	else: ci = posmod(ci + d, Content.characters().size())
	app.snd.play("pop")

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	if by_boss and not _known(bosses[bi].id): _turn(1)
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if VIEW.has_point(p.start): _ptr[id] = p.pos.y
			continue
		var dy: float = p.pos.y - _ptr[id]
		scroll -= dy
		if dt > 0.0: vel = lerpf(vel, -dy / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	if _ptr.is_empty() and absf(vel) > 20.0:
		scroll += vel * dt
		vel *= exp(-5.0 * dt)
	elif _ptr.is_empty(): vel = 0.0
	if inp.wheel != 0.0: scroll += inp.wheel * RH * 2.0
	var nv: Vector2i = inp.nav()
	if nv.y != 0: scroll += nv.y * RH * 3.0
	scroll = clampf(scroll, 0.0, _max_scroll())
	if nv.x != 0: _turn(nv.x)
	if inp.tapped(LEFT): _turn(-1)
	if inp.tapped(RIGHT): _turn(1)
	if inp.tapped(SWITCH) or inp.key_hit(KEY_TAB):
		by_boss = not by_boss
		scroll = 0.0
		app.snd.play("select")
	if inp.back() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.05, 0.03, 0.09))
	ui.text("배지", C.W / 2, 8, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	# 보고 있는 캐릭터·보스
	var title := ""
	var tcol := Color.WHITE
	if by_boss:
		var bd: Dictionary = bosses[bi]
		title = bd.name if _known(bd.id) else "???"
		tcol = Color(bd.color)
	else:
		var ch = Content.characters()[ci]
		title = ch.name
		tcol = ch.color
	ui.text("◀", LEFT.get_center().x, LEFT.position.y + 5, {"align": "center", "color": tcol})
	ui.text("▶", RIGHT.get_center().x, RIGHT.position.y + 5, {"align": "center", "color": tcol})
	ui.text(title, C.W / 2, 40, {"size": ui.fit(title, C.W - 84, ["m", "s"]), "align": "center", "color": tcol})
	# 모은 수
	var have := 0
	var total := 0
	for row in _rows():
		var bid: String = bosses[bi].id if by_boss else row.id
		var cid: String = row.id if by_boss else Content.characters()[ci].id
		if not by_boss and not _known(bid): continue
		var got: Dictionary = _badge_of(bid, cid)
		total += C.BADGES.size()
		have += got.size()
	ui.text("모은 배지 %d / %d" % [have, total], C.W / 2, 58, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	# 칸 이름
	for k in C.BADGES.size():
		var b: Dictionary = C.BADGES[k]
		ui.text(SHORT[b.id], CX + k * CS + (CS - 2) / 2.0, 72, {"size": "s", "align": "center", "color": Color(b.color)})
	ui.clip = VIEW
	var rows := _rows()
	for i in rows.size():
		var y: float = VIEW.position.y + i * RH - scroll
		if y + RH < VIEW.position.y or y > VIEW.end.y: continue
		var row = rows[i]
		var bid: String = bosses[bi].id if by_boss else row.id
		var cid: String = row.id if by_boss else Content.characters()[ci].id
		if i % 2 == 0: c.draw_rect(Rect2(4, y, C.W - 8, RH), Color(1, 1, 1, 0.03))
		var nm: String = row.name
		var ncol := Color(row.color)
		if not by_boss and not _known(bid):
			nm = "???"
			ncol = Color("5a4a6a")
		ui.text(nm, 10, y + 3, {"size": "s", "color": ncol})
		var got: Dictionary = _badge_of(bid, cid)
		for k in C.BADGES.size():
			var b: Dictionary = C.BADGES[k]
			var r := Rect2(CX + k * CS, y + 2, CS - 2, RH - 4)
			if got.has(b.id):
				var dv: int = int(got[b.id])
				c.draw_rect(r, Color(b.color, 0.22))
				c.draw_rect(r, Color(b.color), false, 1.0)
				ui.text("★%d" % dv if dv > 0 else "★", r.get_center().x, r.position.y + 1, {"size": "s", "align": "center", "color": Color(b.color)})
			else:
				c.draw_rect(r, Color(0.2, 0.16, 0.26, 0.6), false, 1.0)
	ui.clip = Rect2()
	var ms := _max_scroll()
	if ms > 0.0:
		c.draw_rect(Rect2(C.W - 4, VIEW.position.y, 2, VIEW.size.y), Color(0.25, 0.2, 0.35))
		var th: float = maxf(16.0, VIEW.size.y * VIEW.size.y / (rows.size() * RH))
		c.draw_rect(Rect2(C.W - 4, VIEW.position.y + (VIEW.size.y - th) * scroll / ms, 2, th), Color("ffd24a"))
	ui.button(SWITCH, "캐릭터별 보기" if by_boss else "보스별 보기", false, {"size": "s"})
	ui.button(CLOSE, "닫기", false, {"size": "s"})
	ui.text("★N: 심도 N 에서 땀 · 보스 하나와의 싸움 기준", C.W / 2, 444, {"size": "s", "align": "center", "color": Color("6a5a7a")})

func state() -> Dictionary:
	return {"screen": "badges", "by_boss": by_boss, "char": Content.characters()[ci].id, "boss": bosses[bi].id}
