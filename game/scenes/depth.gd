# 심도 창: 제목 화면의 '심도' 버튼으로 연다. 0(끔)부터 연 가장 깊은 단계까지 바로 고르고,
# 단계마다 쌓이는 조건과 차원석 배율을 본다. 아직 못 연 단계도 무엇이 붙는지 미리 보인다(잠김).
# 고른 값은 save.d.depth 에 바로 적힌다. 조건 표는 cfg.gd DEPTH
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var app
var sel := 0                # 고른 심도 (0 = 끔)
const TOP := 58.0
const RH := 25.0
const CLOSE := Rect2(85, 420, 100, 26)

func _init(a) -> void:
	app = a
	sel = clampi(int(app.save.d.get("depth", 0)), 0, _max())

func _max() -> int:
	return clampi(int(app.save.d.get("depth_max", 0)), 0, int(C.DEPTH.max))

func _row(i: int) -> Rect2:
	return Rect2(14, TOP + i * RH, C.W - 28, RH - 3)

func _pick(v: int) -> void:
	v = clampi(v, 0, _max())
	if v == sel: return
	sel = v
	app.save.d.depth = sel
	app.save.flush()
	app.snd.play("pop")

func update(_dt: float) -> void:
	var inp = app.inp
	var nv: Vector2i = inp.nav()
	if nv.y != 0: _pick(sel + nv.y)
	if inp.key_hit(KEY_BRACKETRIGHT): _pick(sel + 1)
	if inp.key_hit(KEY_BRACKETLEFT): _pick(sel - 1)
	for i in int(C.DEPTH.max) + 1:
		if inp.tapped(_row(i)):
			if i <= _max(): _pick(i)
			else: app.snd.play("warn")
	if inp.back() or inp.confirm() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()

func _rule(lv: int) -> String:
	for ru in C.DEPTH.rules:
		if int(ru.lv) == lv: return ru.text
	return ""

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("심도", C.W / 2, 14, {"size": "l", "align": "center", "color": Color("ff9a6a")})
	ui.text("고른 단계까지의 조건이 모두 붙습니다 · 연 단계 %d / %d" % [_max(), int(C.DEPTH.max)], C.W / 2, 38, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	for i in int(C.DEPTH.max) + 1:
		var r := _row(i)
		var lk: bool = i > _max()
		var on: bool = i == sel
		var act: bool = i > 0 and i <= sel
		var edge := Color("ffd24a") if on else (Color("ff9a6a").darkened(0.35) if act else Color("3a3050") if lk else Color("5a4a7a"))
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, edge)
		var lab: String = "끔" if i == 0 else "심도 %d" % i
		var lc := Color("6a5a7a") if lk else (Color("ffd24a") if on else Color("ff9a6a") if act else Color("b8a8c8"))
		ui.text(lab, r.position.x + 8, r.position.y + 6, {"size": "s", "color": lc})
		var txt: String = "조건 없음" if i == 0 else _rule(i)
		if lk: txt += "  (잠김)"
		var tc := Color("6a5a7a") if lk else (Color.WHITE if act or on else Color("8a7a9a"))
		var x0: float = r.position.x + 58
		ui.text(txt, x0, r.position.y + 6, {"size": ui.fit(txt, r.end.x - x0 - 6, ["s"]), "color": tc})
	var y: float = TOP + (int(C.DEPTH.max) + 1) * RH + 6
	var mul: float = 1.0 + float(C.DEPTH.stones) * sel
	var sum: String = "심도 끔 · 차원석 ×1.0" if sel == 0 else "심도 %d · 조건 %d개 · 차원석 ×%.1f" % [sel, sel, mul]
	ui.text(sum, C.W / 2, y, {"align": "center", "color": Color("ffe9a0")})
	ui.text("위아래로 고르기 · 누른 단계로 바로 · 다음 판부터 적용", C.W / 2, y + 18, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	ui.button(CLOSE, "닫기", false)

func state() -> Dictionary:
	return {"screen": "depth", "depth": sel}
