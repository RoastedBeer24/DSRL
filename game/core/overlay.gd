# 게임 화면 위, 창 해상도로 그리는 것들: 초상화(원본 해상도 그대로)와 터치 버튼.
extends Control
const C = preload("res://game/core/cfg.gd")
var app
var btn := {}
var al := 1.0                        # 단추 진하기 (설정)
var stick_home := Vector2(52, 428)   # 조이스틱을 쥐지 않았을 때 흐리게 보여 주는 자리 (게임 좌표)

func _draw() -> void:
	var px: float = app.px
	var o: Vector2 = app.view_rect.position
	# 초상화: 256 원본을 게임 속 128 자리에 그린다. 2배 화면이면 1:1 로 찍힌다.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_equal_approx(fmod(px, 2.0), 0.0) else CanvasItem.TEXTURE_FILTER_LINEAR
	for h in app.ui.hires:
		if h is Callable:
			h.call(self, o, px)      # 초상화 위에 얹는 것 (잠김 표시 등)
			continue
		var r: Rect2 = h[1]
		var dst := Rect2(o + r.position * px, r.size * px)
		var cl: Rect2 = h[4] if h.size() > 4 else Rect2()
		var sr: Rect2 = h[5] if h.size() > 5 else Rect2()
		if sr.has_area():
			# 그림의 일부(얼굴)만: 찍힐 크기에 맞춰 줄인 그림에서 그 부분을 잘라 그린다
			var k: Vector2 = Vector2(h[0].get_size()) / sr.size
			var tf: Texture2D = app.ui.fit_tex(h[0], dst.size * k)
			var f: Vector2 = Vector2(tf.get_size()) / Vector2(h[0].get_size())
			var vr: Rect2 = r.intersection(cl) if cl.has_area() else r
			if not vr.has_area(): continue
			var s2 := Rect2((sr.position + (vr.position - r.position) / r.size * sr.size) * f, vr.size / r.size * sr.size * f)
			draw_texture_rect_region(tf, Rect2(o + vr.position * px, vr.size * px), s2, h[2])
			continue
		var t: Texture2D = app.ui.fit_tex(h[0], dst.size)
		if cl.has_area() and not cl.encloses(r):
			# 자르는 칸 밖은 빼고 그린다
			var vis: Rect2 = r.intersection(cl)
			if not vis.has_area(): continue
			var ts := Vector2(t.get_size())
			var src := Rect2((vis.position - r.position) / r.size * ts, vis.size / r.size * ts)
			draw_texture_rect_region(t, Rect2(o + vis.position * px, vis.size * px), src, h[2])
			continue
		draw_texture_rect(t, dst, false, h[2])
	var edit: bool = app.btn_edit != ""
	if not edit and not (app.buttons_on and app.inp.touch_seen): return
	# 단추 진하기: 그린 뒤에 색을 바꿀 수 없어 색마다 곱한다
	al = float(app.save.d.touch.get("btn_alpha", 1.0))
	_draw_stick(o, px, edit)
	var f: Font = app.ui.font_s
	var sz := int(10 * max(1.0, floor(px)))
	for id in btn:
		if not edit and not app.btn_only.is_empty() and not app.btn_only.has(id): continue
		var b: Dictionary = btn[id]
		var on: bool = app.inp.btn_held(id) or (id == "burst" and app.burst_fill >= 1.0) or app.btn_edit == id
		var ic: Dictionary = app.assets.icons
		if id == "pause" and ic.has("pause-big"):
			var pt: Texture2D = ic["pause-big"]
			var ps: float = b.r * 2.0
			draw_texture_rect(pt, Rect2(b.pos - Vector2(ps, ps) / 2.0, Vector2(ps, ps)), false, _a(Color(1, 1, 1, 0.8)))
			continue
		if id == "pause":
			var w: float = 3.0 * px
			draw_rect(Rect2(b.pos.x - w * 1.5, b.pos.y - w * 1.5, w, w * 3.0), _a(Color(1, 1, 1, 0.7)))
			draw_rect(Rect2(b.pos.x + w * 0.5, b.pos.y - w * 1.5, w, w * 3.0), _a(Color(1, 1, 1, 0.7)))
			continue
		draw_circle(b.pos, b.r, _a(Color(1, 1, 1, 0.16 if on else 0.08)))
		if id == "burst":
			# 충전 표시를 겸한다: 게이지만큼 아래부터 차오른다
			var fill: float = clamp(app.burst_fill, 0.0, 1.0)
			var col := Color(1.0, 0.54, 0.72, 0.5) if fill >= 1.0 else Color(0.37, 0.7, 1.0, 0.4)
			var R: float = b.r - 3.0 * px
			var y0: float = R - 2.0 * R * fill
			var pts := PackedVector2Array()
			for i in 25:
				var yy: float = lerp(y0, R, i / 24.0)
				var hw: float = sqrt(max(0.0, R * R - yy * yy))
				pts.append(b.pos + Vector2(-hw, yy))
			for i in 25:
				var yy2: float = lerp(R, y0, i / 24.0)
				var hw2: float = sqrt(max(0.0, R * R - yy2 * yy2))
				pts.append(b.pos + Vector2(hw2, yy2))
			if fill > 0.02 and pts.size() >= 3 and y0 < R - 1.0: draw_colored_polygon(pts, _a(col))
		draw_arc(b.pos, b.r, 0, TAU, 40, _a(Color(1, 1, 1, 0.9 if on else 0.45)), max(1.0, px * 0.75))
		# 아이콘이 있으면 글자 대신 아이콘 (게임 화면 1배 크기의 정수배로)
		var iname: String = {"focus": "icon-focus", "dash": "icon-dash", "burst": app.burst_icon}.get(id, "")
		if ic.has(iname):
			var it: Texture2D = ic[iname]
			var k: float = maxf(1.0, floorf(px))
			draw_texture_rect(it, Rect2((b.pos - it.get_size() * k / 2.0).round(), it.get_size() * k), false, _a(Color.WHITE if on else Color(1, 1, 1, 0.75)))
			continue
		var lab: String = b.label
		var tw := f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(f, b.pos + Vector2(-tw / 2.0, sz * 0.35), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, _a(Color("ffe46a") if on else Color.WHITE))

func _a(c: Color) -> Color:
	return Color(c, minf(1.0, c.a * al))

## 떠오르는 조이스틱: 쥐고 있으면 받침과 손잡이, 아니면 자리만 흐리게
func _draw_stick(o: Vector2, px: float, edit := false) -> void:
	if not app.inp.stick_on and not (edit and app.save.d.touch.get("move", "stick") == "stick"): return
	var R: float = app.inp.stick_r() * px
	var w: float = max(1.0, px * 0.75)
	var sd: Array = app.inp.stick_draw()
	if sd.is_empty():
		var h: Vector2 = o + stick_home * px
		draw_arc(h, R, 0, TAU, 40, _a(Color(1, 1, 1, 0.18)), w)
		draw_circle(h, R * 0.42, _a(Color(1, 1, 1, 0.08)))
		return
	var base: Vector2 = o + sd[0] * px
	var knob: Vector2 = o + sd[1] * px
	if knob.distance_to(base) > R: knob = base + (knob - base).normalized() * R
	draw_circle(base, R, Color(0.1, 0.06, 0.18, 0.35))
	draw_arc(base, R, 0, TAU, 40, Color(1.0, 0.86, 0.5, 0.6), w)
	draw_circle(knob, R * 0.42, Color(1, 1, 1, 0.45))
	draw_arc(knob, R * 0.42, 0, TAU, 24, Color(1.0, 0.86, 0.5, 0.9), w)
