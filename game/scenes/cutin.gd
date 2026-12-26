# 버스트 컷인: 버스트를 쓰는 순간 그 플레이어의 컷인 그림을 비스듬한 띠 안에 보여 준다 (공용 기능, 게임은 멈추지 않는다).
# 그림: 모습(assets.chars[look])의 cutin — 기본 캐릭터는 assets/characters/<asset>-cutin.png, 스킨은 assets/characters/skins/<asset>-cutin.png
# (+ 선택 .json, assets.gd 의 load_cutin). 그림이 없는 캐릭터는 컷인 없이 버스트만 나간다. 코옵에서는 자기 화면에서 자기 버스트에만 (play.gd).
# 시간은 play.gd 가 고정 간격으로 세고, 그릴 때 남은 조각(app.acc)을 더해 화면 주사율 그대로 부드럽게 움직인다.
#
# 연출 (수치는 cfg.gd 의 CUTIN):
#   0.00  화면 하얀 번쩍임, 띠가 왼쪽에서 오른쪽으로 빠르게 쓸며 열린다(두께도 튀어 오르듯). 띠 자체도 하얗게 빛났다 식는다
#   0.04  캐릭터 그림이 오른쪽에서 띠를 따라 미끄러져 들어온다 (잔상 셋). 그 뒤 천천히 밀리며 살짝 흔들린다. 시트면 칸을 돌린다
#   0.14  버스트 이름이 크게 튀어나왔다 자리를 잡는다. 이름 아래 줄이 그어지고 위에 모습 이름
#   상시  띠 안 세 겹: 천천히 흐르는 사선 무늬(먼 겹) → 반짝이는 마름모(가운데 겹) → 빠른 속도선(가까운 겹), 그림 위에 아주 빠른 빛줄기
#   끝    띠의 왼쪽 끝이 오른쪽으로 빠르게 쓸려 닫히며 얇아지고, 그림은 왼쪽으로 빠져나간다
#         그림의 json 에 "close": "slash" 가 있으면 대신 길게 베여 위아래 두 조각이 어긋나며 벌어진다
# 그림별 설정(json): seq 한 번만 재생할 칸 순서 [[칸, 초], …] · hold 끝난 뒤 되풀이할 마지막 칸 수 · hit 장면이 바뀌며 번쩍일 때(초)
#   · u 그림 눈의 가로 자리 · name 버스트 이름 자리 [가로, 세로(띠 반 두께의 비율)] · fade 왼쪽 끝을 흐리는 폭
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Shop = preload("res://game/content/shop.gd")
const L := 175.0           # 띠 반 길이 (화면 폭을 기울여도 다 덮게)

## 플레이어 p 의 컷인을 만든다. 그림이 없거나 설정에서 껐으면 {}
static func make(app, p) -> Dictionary:
	var look: Dictionary = app.assets.chars.get(p.look, {})
	var art: Dictionary = look.get("cutin", {})
	if art.is_empty() or not app.save.d.display.get("cutin", true): return {}
	var it: Dictionary = Shop.item(p.look)
	return {"t": 0.0, "art": art, "cols": Shop.cutin_colors(p.look, p.def), "name": Shop.burst_name(p.def),
		"sub": it.get("name", "%s  %s" % [p.def.title, p.def.name]), "flash": app.save.d.display.flash}

static func _c01(x: float) -> float: return clampf(x, 0.0, 1.0)
static func _out_expo(x: float) -> float: return 1.0 if x >= 1.0 else 1.0 - pow(2.0, -10.0 * x)
static func _out_cubic(x: float) -> float: return 1.0 - pow(1.0 - x, 3.0)
static func _in_cubic(x: float) -> float: return x * x * x
static func _out_back(x: float) -> float:
	var k := 1.70158
	return 1.0 + (k + 1.0) * pow(x - 1.0, 3.0) + k * pow(x - 1.0, 2.0)
## 같은 i 에 늘 같은 0~1 값 (보기용 무늬. 게임 로직의 무작위가 아니다)
static func _h(i: int, s: float) -> float:
	var v := sin(float(i) * 12.9898 + s * 78.233) * 43758.5453
	return v - floorf(v)

## 컷인 하나를 그린다. t 는 시작부터 지난 시간(초). 끝났으면(t ≥ CUTIN.time) 아무것도 안 그린다
static func draw(c: CanvasItem, app, cut: Dictionary, t: float) -> void:
	var T: float = C.CUTIN.time
	if t >= T or t < 0.0: return
	var ui = app.ui
	var dark: Color = cut.cols[0]
	var mid: Color = cut.cols[1]
	var lite: Color = cut.cols[2]
	var a: float = C.CUTIN.tilt
	var O := Vector2(C.W / 2.0, C.CUTIN.y)
	var dv := Vector2(cos(a), sin(a))
	var nv := Vector2(-sin(a), cos(a))
	# 열림·닫힘
	var po: float = _out_expo(_c01(t / C.CUTIN.open))
	var slash: bool = cut.art.get("close", "") == "slash"
	var ct: float = C.CUTIN.slash if slash else C.CUTIN.close
	var pk: float = _c01((t - (T - ct)) / ct)
	if slash and pk > 0.0:
		# 베인 띠: 벤 줄(세로 cv) 위아래 두 조각이 서로 반대로 미끄러지며 벌어지고 옅어진다
		var hv0: float = C.CUTIN.h / 2.0
		var cv: float = hv0 * 0.3
		var g: float = _out_cubic(pk)
		_band(c, app, cut, t, O + dv * (-14.0 * g) - nv * (13.0 * g), -L - 20.0, L + 20.0, -hv0, cv, 1.0 - pk, pk)
		_band(c, app, cut, t, O + dv * (14.0 * g) + nv * (13.0 * g), -L - 20.0, L + 20.0, cv, hv0, 1.0 - pk, pk)
		# 칼이 지나간 줄: 오른쪽 위에서 왼쪽 아래로 순식간에 그어지고 가늘어진다
		var ln1: float = _out_expo(_c01(pk / 0.35))
		var lw: float = 5.0 * (1.0 - pk)
		var q0 := O + dv * L + nv * (cv - 5.0)
		var q1 := q0.lerp(O - dv * L + nv * (cv + 5.0), ln1)
		c.draw_line(q0, q1, Color(1, 1, 1, 1.0 - pk * pk), lw)
		var gc := Color(lite.r, lite.g, lite.b) * (1.0 - pk)
		ui.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_line(q0, q1, gc, lw * 2.5 + 2.0, true))
		return
	var pc: float = 0.0 if slash else _in_cubic(pk)
	var thick: float = lerpf(0.3, 1.0, _out_back(_c01(t / (C.CUTIN.open * 1.4)))) * (1.0 - 0.75 * pc)
	var hv: float = C.CUTIN.h / 2.0 * thick
	var u0: float = lerpf(-L, L, pc)
	var u1: float = lerpf(-L, L, po)
	if u1 - u0 < 1.0 or hv < 0.5: return
	# 화면 번쩍임 (설정 '번쩍임 효과'를 끄면 약하게)
	var fl: float = pow(1.0 - _c01(t / 0.1), 2.0) * C.CUTIN.flash * (1.0 if cut.flash else 0.3)
	if fl > 0.0: c.draw_rect(Rect2(0, 0, C.W, C.H), Color(1, 1, 1, fl))
	_band(c, app, cut, t, O, u0, u1, -hv, hv, 1.0 - pc, pc)

## 띠 한 조각: 띠 좌표 [u0,u1]×[v0,v1] 만 그린다. O 는 띠 가운데(조각을 밀어낼 때는 민 자리), ga 는 투명도, pc 는 닫힌 정도
static func _band(c: CanvasItem, app, cut: Dictionary, t: float, O: Vector2, u0: float, u1: float, v0: float, v1: float, ga: float, pc: float) -> void:
	var ui = app.ui
	var dark: Color = cut.cols[0]
	var mid: Color = cut.cols[1]
	var lite: Color = cut.cols[2]
	var a: float = C.CUTIN.tilt
	var dv := Vector2(cos(a), sin(a))
	var nv := Vector2(-sin(a), cos(a))
	var whole: bool = is_equal_approx(-v0, v1)          # 베이기 전의 온전한 띠
	var hv: float = v1 if whole else C.CUTIN.h / 2.0     # 띠 반 두께 (무늬 자리의 기준)
	var art: Dictionary = cut.art
	var band_local := PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
	var band := PackedVector2Array()
	for q in band_local: band.append(O + dv * q.x + nv * q.y)
	# 바깥 그림자 띠 (띠보다 조금 두껍고 늦게 닫힌다) — 띠를 배경에서 떼어 보이게
	var sh := PackedVector2Array()
	for q in [Vector2(u0 - 6, v0 - 5), Vector2(u1 + 6, v0 - 5), Vector2(u1 + 6, v1 + 5), Vector2(u0 - 6, v1 + 5)]: sh.append(O + dv * q.x + nv * q.y)
	c.draw_colored_polygon(sh, Color(0, 0, 0, 0.35 * ga))
	# 띠 안은 띠 좌표(가로 u, 세로 v)로 그린다: 기울인 변환을 걸고 [u0,u1]×[-hv,hv] 로 자른다
	c.draw_set_transform(O, a, Vector2.ONE)
	var ba: float = C.CUTIN.a * (1.0 if whole else ga)
	for h in [[-hv, 0.0, mid.darkened(0.35), dark], [0.0, hv, dark, mid.darkened(0.45)]]:   # 위 절반·아래 절반의 색 (조각에 걸친 만큼만)
		var y0: float = maxf(h[0], v0)
		var y1: float = minf(h[1], v1)
		if y1 - y0 < 0.1: continue
		var c0 := Color((h[2] as Color).lerp(h[3], (y0 - h[0]) / (h[1] - h[0])), ba)
		var c1 := Color((h[2] as Color).lerp(h[3], (y1 - h[0]) / (h[1] - h[0])), ba)
		c.draw_polygon(PackedVector2Array([Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1)]), PackedColorArray([c0, c0, c1, c1]))
	var clip := Rect2(u0, v0, u1 - u0, v1 - v0)
	# 먼 겹: 천천히 흐르는 사선 무늬
	var sp1 := fmod(t * 70.0, 26.0)
	var x := -L - 40.0 - sp1
	while x < L + 40.0:
		var stripe := PackedVector2Array([Vector2(x, -hv), Vector2(x + 9.0, -hv), Vector2(x + 9.0 - hv * 0.9, hv), Vector2(x - hv * 0.9, hv)])
		for poly in Geometry2D.intersect_polygons(stripe, band_local): c.draw_colored_polygon(poly, Color(mid, 0.16 * ga))
		x += 26.0
	# 가운데 겹: 흐르는 마름모 반짝이
	for i in 16:
		var su: float = L - fmod(_h(i, 1.0) * 2.0 * L + t * (160.0 + 120.0 * _h(i, 2.0)), 2.0 * L)
		var sv: float = (_h(i, 3.0) * 2.0 - 1.0) * hv * 0.9
		var r: float = 1.0 + 2.0 * _h(i, 4.0)
		r *= 0.6 + 0.4 * sin(t * 18.0 + i)
		if su - r < u0 or su + r > u1 or sv - r < v0 or sv + r > v1: continue
		c.draw_colored_polygon(PackedVector2Array([Vector2(su, sv - r), Vector2(su + r, sv), Vector2(su, sv + r), Vector2(su - r, sv)]), Color(lite, 0.55 * ga))
	# 가까운 겹: 빠른 속도선 (그림이 들어오는 반대쪽으로 흐른다)
	for i in 26:
		var ln: float = 24.0 + 70.0 * _h(i, 5.0)
		var spd: float = 650.0 + 700.0 * _h(i, 6.0)
		var lu: float = L + 40.0 - fmod(_h(i, 7.0) * (2.0 * L + 100.0) + t * spd, 2.0 * L + 100.0)
		var lv: float = (_h(i, 8.0) * 2.0 - 1.0) * hv * 0.95
		var w: float = 0.5 if _h(i, 9.0) < 0.6 else 1.0
		var seg := Rect2(lu, lv, ln, w).intersection(clip)
		if seg.has_area(): c.draw_rect(seg, Color(lite.lerp(Color.WHITE, 0.4), (0.18 + 0.4 * _h(i, 10.0)) * ga))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 캐릭터 그림: 세운 채로, 띠(평행사변형)와 겹치는 부분만 그린다
	var den: float = art.density
	var k: float = 1.0 if art.fh / den <= C.CUTIN.h * 3.0 else 0.5
	var size := Vector2(art.fw, art.fh) / den * k
	var eye: Vector2 = art.eye / den * k
	var enter: float = _out_cubic(_c01((t - 0.04) / 0.22))
	var su2: float = lerpf(190.0, 0.0, enter) - 10.0 * maxf(0.0, t - 0.26) - (300.0 * pc if whole else 0.0)
	var sv2: float = sin(t * 7.0) * 0.8
	var src: Rect2 = app.assets.cutin_src(art, app.assets.cutin_frame(art, t))
	var au: float = art.u
	var fade: float = art.fade / den * k
	# 잔상: 들어오는 동안 뒤에 밝은 색으로 셋
	if enter < 1.0:
		for j in range(3, 0, -1):
			var gu: float = su2 + 22.0 * j * (1.0 - enter)
			_art(c, art.tex, src, _art_pos(O, dv, nv, au + gu, -hv * 0.1 + sv2, eye), size, band, Color(lite.r, lite.g, lite.b, 0.28 / j * ga), fade)
	_art(c, art.tex, src, _art_pos(O, dv, nv, au + su2, -hv * 0.1 + sv2, eye), size, band, Color(1, 1, 1, ga), fade)
	# 그림 위 빛줄기: 아주 빠르게 몇 가닥
	c.draw_set_transform(O, a, Vector2.ONE)
	for i in 6:
		var spd2: float = 1500.0 + 900.0 * _h(i, 11.0)
		var lu2: float = L + 120.0 - fmod(_h(i, 12.0) * (2.0 * L + 240.0) + t * spd2, 2.0 * L + 240.0)
		var lv2: float = (_h(i, 13.0) * 2.0 - 1.0) * hv * 0.85
		var seg2 := Rect2(lu2, lv2, 60.0 + 60.0 * _h(i, 14.0), 0.5).intersection(clip)
		if seg2.has_area(): c.draw_rect(seg2, Color(1, 1, 1, 0.55 * ga))
	# 열릴 때 띠가 하얗게 빛났다 식는다
	var wf: float = 1.0 - _c01(t / 0.2)
	if wf > 0.0: c.draw_rect(clip, Color(lite.lerp(Color.WHITE, 0.6), 0.85 * wf * wf))
	# 자세가 바뀌는 순간의 번쩍임 (hit)
	var hf: float = 1.0 - _c01((t - art.hit) / 0.16) if art.hit > 0.0 and t >= art.hit else 0.0
	if hf > 0.0: c.draw_rect(clip, Color(lite.lerp(Color.WHITE, 0.7), 0.8 * hf * hf))
	# 가장자리 선: 밝은 선 + 바깥 가는 선(조금 늦게 그어진다)
	var e1: float = u0 + (u1 - u0) * _out_expo(_c01((t - 0.03) / 0.2))
	for s in [-1.0, 1.0]:
		if not whole and s * hv != (v0 if s < 0 else v1): continue   # 벤 쪽에는 테두리가 없다
		c.draw_rect(Rect2(u0, s * hv - (1.0 if s < 0 else 0.0), u1 - u0, 1.0), Color(lite, 0.95 * ga))
		c.draw_rect(Rect2(u0, s * hv - (0.5 if s < 0 else -0.5), u1 - u0, 0.5), Color(1, 1, 1, 0.8 * ga))
		if e1 > u0: c.draw_rect(Rect2(u0, s * (hv + 4.0) - 0.25, e1 - u0, 0.5), Color(lite, 0.7 * ga))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 빛 번짐: 가장자리 선이 은은하게 빛난다
	var gl := Color(lite.r * 0.5, lite.g * 0.5, lite.b * 0.5) * ga
	var ea := O + dv * u0
	var eb := O + dv * u1
	var top := nv * v0
	var bot := nv * v1
	if not whole: return
	ui.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_line(ea + top, eb + top, gl, 4.0, true)
		c2.draw_line(ea + bot, eb + bot, gl, 4.0, true))
	# 버스트 이름: 크게 튀어나왔다가 자리를 잡고, 끝에 왼쪽으로 빠지며 사라진다
	var tp: float = _c01((t - 0.14) / 0.2)
	if tp > 0.0:
		var sc: float = lerpf(2.2, 1.0, _out_back(tp)) if tp < 1.0 else 1.0
		var ta: float = _c01(tp * 3.0) * (1.0 - _c01(pc * 3.0))   # 띠가 닫히기 시작하면 먼저 사라진다
		var anchor: Vector2 = O + dv * (art.name.x - 40.0 * pc) + nv * (hv * art.name.y)
		var nm: String = cut.name
		var nsz: String = ui.fit(nm, 128.0, ["l", "m"])
		c.draw_set_transform(anchor.round(), 0.0, Vector2(sc, sc))
		ui.text(nm, 0, -12 if nsz == "l" else -7, {"size": nsz, "align": "center", "color": Color(lite.lerp(Color.WHITE, 0.35), ta)})
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 이름 아래 줄이 그어지고, 위에 모습 이름
		var uw: float = 110.0 * _out_expo(_c01((t - 0.24) / 0.25))
		if uw > 1.0: c.draw_rect(Rect2((anchor + Vector2(-55, 15)).round(), Vector2(uw, 1)), Color(lite, ta))
		var sa: float = _c01((t - 0.24) / 0.12) * (1.0 - _c01(pc * 3.0))
		if sa > 0.0:
			var sub: String = cut.sub
			ui.text(sub, anchor.x, anchor.y - 30 + 4.0 * (1.0 - sa), {"size": "s", "align": "center", "color": Color(1, 1, 1, 0.9 * sa)})

## 눈이 띠 좌표 (u, v) 에 오도록 그림 왼쪽 위 자리 (화면 좌표, 반 픽셀에 맞춤)
static func _art_pos(O: Vector2, dv: Vector2, nv: Vector2, u: float, v: float, eye: Vector2) -> Vector2:
	var p: Vector2 = O + dv * u + nv * v - eye
	return (p * 2.0).round() / 2.0

## 그림(dst 왼쪽 위 pos, 크기 size)을 다각형 clip 과 겹치는 부분만 그린다 (UV 를 맞춰 잘라 그린다). fade: 왼쪽 끝 이 폭만큼 서서히 옅게
static func _art(c: CanvasItem, tex: Texture2D, src: Rect2, pos: Vector2, size: Vector2, clip: PackedVector2Array, mod: Color, fade := 0.0) -> void:
	if mod.a <= 0.0: return
	var ts: Vector2 = tex.get_size()
	for part in ([[0.0, size.x]] if fade <= 0.0 else [[0.0, fade], [fade, size.x]]):
		var quad := PackedVector2Array([pos + Vector2(part[0], 0), pos + Vector2(part[1], 0), pos + Vector2(part[1], size.y), pos + Vector2(part[0], size.y)])
		for poly in Geometry2D.intersect_polygons(quad, clip):
			var uvs := PackedVector2Array()
			var cols := PackedColorArray()
			for q in poly:
				uvs.append((src.position + (q - pos) / size * src.size) / ts)
				cols.append(Color(mod, mod.a * (clampf((q.x - pos.x) / fade, 0.0, 1.0) if fade > 0.0 else 1.0)))
			c.draw_polygon(poly, cols, uvs, tex)
