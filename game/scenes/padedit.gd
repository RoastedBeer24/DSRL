# 단추 배치: 설정 > 조작에서 연다. 화면 버튼을 끌어 옮기고, 고른 버튼의 크기와 전체 진하기를 정하고, 좌우를 뒤집는다.
# 자리는 창에서 쓸 수 있는 영역(app.btn_area)에 대한 비율로 저장한다 (save.d.touch.btn). 버튼은 overlay 가 그린다.
# 겹치거나 가운데 조절 칸에 놓으면 가까운 빈 자리로 밀린다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const PANEL := Rect2(35, 96, 200, 150)
const NAMES := {"burst": "버스트", "dash": "대시", "focus": "저속", "pause": "일시정지"}
const IDS := ["burst", "dash", "focus", "pause"]

var app
var opaque := true
var under = null        # 코옵: 배치하는 동안에도 돌려야 하는 것 (func(dt))
var id := "burst"       # 고른 버튼
var hold := -99         # 버튼을 끌고 있는 손가락 (-99 이면 없음)
var off := Vector2.ZERO
var bad := false        # 지금 자리에 놓으면 밀려난다
var btns := [Rect2(43, 196, 90, 20), Rect2(137, 196, 90, 20), Rect2(85, 220, 100, 20)]   # 좌우 뒤집기, 기본값으로, 돌아가기

func _init(a) -> void:
	app = a

func _touch() -> Dictionary:
	return app.save.d.touch

func _write(k: String, pos: Vector2, s: float) -> void:
	var v: Vector2 = (pos - app.btn_area.position) / app.btn_area.size
	_touch().btn[k] = [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), s]
	app.place_buttons()

func _scale(k: String) -> float:
	var o: Array = _touch().btn.get(k, [])
	return float(o[2]) if o.size() == 3 else 1.0

func _screen_panel() -> Rect2:
	return Rect2(app.view_rect.position + PANEL.position * app.px, PANEL.size * app.px)

## 이 자리에 이 버튼을 놓을 수 있나 (다른 버튼·조절 칸·화면 끝)
func _free(k: String, pos: Vector2, r: float) -> bool:
	var a: Rect2 = app.btn_area
	if pos.x < a.position.x + r - 0.5 or pos.x > a.end.x - r + 0.5 or pos.y < a.position.y + r - 0.5 or pos.y > a.end.y - r + 0.5: return false
	var pr := _screen_panel()
	if pos.distance_to(Vector2(clampf(pos.x, pr.position.x, pr.end.x), clampf(pos.y, pr.position.y, pr.end.y))) < r: return false
	for o in app.overlay.btn:
		if o != k and pos.distance_to(app.overlay.btn[o].pos) < r + app.overlay.btn[o].r + C.PAD_EDIT.gap * app.px: return false
	return true

## 놓을 수 있는 가장 가까운 자리 (없으면 그대로)
func _settle(k: String) -> void:
	var b: Dictionary = app.overlay.btn[k]
	if _free(k, b.pos, b.r): return
	var step: float = 3.0 * app.px
	for i in range(1, 160):
		var n := 8 + i * 4
		for j in n:
			var p: Vector2 = b.pos + Vector2.from_angle(TAU * j / n) * step * i
			if _free(k, p, b.r):
				_write(k, p, _scale(k))
				return

func update(dt: float) -> void:
	if under:
		under.call(dt)
		app.buttons_on = false
		if app.scenes[-1] != self:
			app.btn_edit = ""
			return
	app.btn_edit = id
	var inp = app.inp
	if hold != -99:
		var b: Dictionary = app.overlay.btn[id]
		if inp.pointers.has(hold):
			_write(id, inp.pointers[hold].spos + off, _scale(id))
			bad = not _free(id, app.overlay.btn[id].pos, b.r)
		else:
			hold = -99
			bad = false
			_settle(id)
			app.save.flush()
		return
	for pid in inp.pointers:
		var p: Dictionary = inp.pointers[pid]
		if p.get("pe", false): continue
		p.pe = true          # 손가락마다 처음 댄 순간만 본다
		for k in app.overlay.btn:
			var b2: Dictionary = app.overlay.btn[k]
			if p.spos.distance_to(b2.pos) > b2.r * 1.15: continue
			id = k
			hold = pid
			off = b2.pos - p.spos
			app.snd.play("select", 0.03)
			return
	if inp.back() or inp.tapped(btns[2]):
		_close()
		return
	for i in IDS.size():
		if inp.tapped(_tab(i)):
			id = IDS[i]
			app.snd.play("select", 0.03)
	for row in 2:
		var d := 0
		if inp.tapped(_arrow(row, 0)): d = -1
		elif inp.tapped(_arrow(row, 1)): d = 1
		if d == 0: continue
		app.snd.play("select", 0.03)
		if row == 0:
			_write(id, app.overlay.btn[id].pos, clampf(snappedf(_scale(id) + d * 0.1, 0.01), C.PAD_EDIT.min, C.PAD_EDIT.max))
			_settle(id)
		else: _touch().btn_alpha = clampf(snappedf(float(_touch().btn_alpha) + d * 0.1, 0.01), C.PAD_EDIT.a_min, C.PAD_EDIT.a_max)
		app.save.flush()
	if inp.tapped(btns[0]):
		# 옮겨 둔 자리도 함께 뒤집는다. 일시정지는 그대로
		_touch().mirror = not _touch().mirror
		for k in _touch().btn:
			if k != "pause": _touch().btn[k][0] = 1.0 - float(_touch().btn[k][0])
		_apply()
	if inp.tapped(btns[1]):
		_touch().btn = {}
		_touch().btn_alpha = 1.0
		_touch().mirror = false
		_apply()

func _apply() -> void:
	app.layout()
	for k in IDS: _settle(k)
	app.snd.play("select", 0.03)
	app.save.flush()

func _close() -> void:
	app.btn_edit = ""
	app.save.flush()
	app.pop()

func _tab(i: int) -> Rect2:
	return Rect2(PANEL.position.x + 8 + i * 43, PANEL.position.y + 22, 41 if i < 3 else 55, 18)   # 일시정지는 글자가 길다

func _arrow(row: int, side: int) -> Rect2:
	return Rect2(PANEL.position.x + (84 if side == 0 else 164), PANEL.position.y + 44 + row * 24, 28, 22)

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("단추 배치", C.W / 2, 60, {"size": "l", "align": "center"})
	ui.panel(PANEL.position.x, PANEL.position.y, PANEL.size.x, PANEL.size.y, Color("ff8a7a") if bad else Color("3a3048"))
	ui.text("놓으면 빈 자리로 밀려요" if bad else "단추를 끌어서 옮기세요", C.W / 2, PANEL.position.y + 6, {"size": "s", "align": "center", "color": Color("ff8a7a") if bad else Color("b8a8c8")})
	for i in IDS.size(): ui.button(_tab(i), NAMES[IDS[i]], IDS[i] == id, {"size": "s"})
	var vals := [_scale(id), float(_touch().btn_alpha)]
	for row in 2:
		var y: float = PANEL.position.y + 50 + row * 24
		ui.text(["크기", "전체 진하기"][row], PANEL.position.x + 10, y, {"size": "s"})
		for s in 2:
			var a := _arrow(row, s)
			ui.text(["◀", "▶"][s], a.get_center().x, y, {"size": "s", "align": "center", "color": Color("9affc8")})
		ui.text("%d%%" % roundi(vals[row] * 100.0), PANEL.position.x + 138, y, {"size": "s", "align": "center"})
	ui.button(btns[0], "좌우 뒤집기", _touch().mirror, {"size": "s"})
	ui.button(btns[1], "기본값으로", false, {"size": "s"})
	ui.button(btns[2], "돌아가기", false, {"size": "s"})

func state() -> Dictionary:
	return {"screen": "padedit", "id": id, "btn": _touch().btn, "mirror": _touch().mirror}
