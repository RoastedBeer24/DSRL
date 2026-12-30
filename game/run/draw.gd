# 전장 그리기 도구와 그리기 순서. c 는 게임 화면 CanvasItem.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Relics = preload("res://game/content/relics.gd")
const Envs = preload("res://game/content/envs.gd")
const Recolor = preload("res://game/core/recolor.gd")
const SkinFx = preload("res://game/content/skinfx.gd")

# 빛 번짐(블룸) 층. main 이 ui.glow 를 넣어 준다. 여기 쌓인 것은 더하기 합성 층에 그려져 본체 아래에서 빛난다.
#   항목: [텍스처, 원본 Rect2, 그릴 Rect2, Transform2D, Color] 또는 Callable(c) (선 같은 것을 직접 그린다)
static var glow: Array = []
# 내 공격 흐리게 (설정 > 화면): mine_k 가 1보다 작으면 플레이어 공격을 바로 그리지 않고 mine 에 모은다.
# main 이 흐린 층(적·탄 아래)에 한꺼번에 그린다. 공격의 빛 번짐도 따로 모아 같은 만큼 흐린다
static var mine_k := 1.0
static var mine: Array = []             # [화면 흔들림, Callable(c)]
static var off := Vector2.ZERO          # 화면 흔들림 (play 가 정한다)
# 스킨 색: 지금 그리는 플레이어의 색 옮기기 규칙(content/skinfx.gd). 비어 있으면 그대로. 아래 도구들이 받는 색과 tc() 로 감싼 색에만 쓴다
static var tint: Array = []
static var _tcache: Dictionary = {}

static func use(p) -> void:
	tint = p.tint if p != null else []
	if p != null: _tcache = p.tint_cache

static func tc(col: Color) -> Color:
	if tint.is_empty(): return col
	var k := Color(col, 1.0)
	if not _tcache.has(k):
		if _tcache.size() > 2000: _tcache.clear()
		_tcache[k] = Recolor.color(k, tint)
	return Color(_tcache[k], col.a)

static func _mine(c: CanvasItem, f: Callable) -> void:
	if mine_k >= 1.0: f.call(c)
	else: mine.append([off, f])

const PAD := 8.0                        # assets.gd 의 GLOW_PAD

static func _glow(s: Dictionary, frame: int, dst: Rect2, xf: Transform2D, mod: Color, k := 1.0) -> void:
	if not s.has("glow"): return
	var sc: float = dst.size.x / s.frames[frame].size.x * s.get("d", 1.0)
	glow.append([s.glow, s.gframes[frame], dst.grow(PAD * sc), xf, Color(mod.r * k, mod.g * k, mod.b * k, mod.a)])

## 이펙트 시트의 한 프레임을 (x, y)에 중심(피벗)을 맞춰 그린다.
static func fx_frame(c: CanvasItem, s: Dictionary, frame: int, x: float, y: float, scale := 1.0, mod := Color.WHITE) -> void:
	var i := clampi(frame, 0, s.n - 1)
	var r: Rect2 = s.frames[i]
	scale /= s.get("d", 1.0)   # 2배 밀도 그림은 절반으로 줄여 그린다
	var pv: Vector2 = s.pivot * scale
	var cut: Vector2 = (s.pivot - s.pv[i]) * scale   # 잘라낸 여백
	var dst := Rect2(roundf(x - pv.x) + cut.x, roundf(y - pv.y) + cut.y, r.size.x * scale, r.size.y * scale)
	c.draw_texture_rect_region(s.tex, dst, r, mod)
	_glow(s, i, dst, Transform2D(0.0, off), mod)

## 오른쪽을 보는 프레임을 ang 방향으로 돌려 그린다 (탄 이펙트용).
static func fx_rot(c: CanvasItem, s: Dictionary, frame: int, ang: float, x: float, y: float, mod := Color.WHITE, scale := 1.0) -> void:
	var i := clampi(frame, 0, s.n - 1)
	var r: Rect2 = s.frames[i]
	scale /= s.get("d", 1.0)
	c.draw_set_transform(Vector2(x, y) + off, ang, Vector2(scale, scale))
	c.draw_texture_rect_region(s.tex, Rect2(-s.pv[i], r.size), r, mod)
	c.draw_set_transform(off, 0.0, Vector2.ONE)
	_glow(s, i, Rect2(-s.pv[i], r.size), Transform2D(ang, Vector2(scale, scale), 0.0, Vector2(x, y) + off), mod)

## 시트 한 프레임을 아무 변환으로나 그린다 (한쪽으로만 늘이기, 돌린 뒤 타원으로 누르기). m 은 화면 px 기준, 원점은 그림의 중심
static func fx_mat(c: CanvasItem, s: Dictionary, frame: int, m: Transform2D, mod := Color.WHITE) -> void:
	var i := clampi(frame, 0, s.n - 1)
	var r: Rect2 = s.frames[i]
	var xf := Transform2D(0.0, off) * m * Transform2D(0.0, Vector2.ONE / float(s.get("d", 1.0)), 0.0, Vector2.ZERO)
	c.draw_set_transform_matrix(xf)
	c.draw_texture_rect_region(s.tex, Rect2(-s.pv[i], r.size), r, mod)
	c.draw_set_transform(off, 0.0, Vector2.ONE)
	_glow(s, i, Rect2(-s.pv[i], r.size), xf, mod)

## 띠 그림(strip-*)을 a 에서 ang 방향으로 길이 L, 폭 w 만큼 깐다. 그림은 가로로 끝이 이어져 있고 scroll(화면 px)만큼 앞으로 흘려 움직인다.
## stretch: 세로로 늘어난 만큼 가로도 늘릴지 (0 이면 결의 길이가 늘 같다). top 이면 a 가 띠의 가운데가 아니라 위 끝이다
static func strip(c: CanvasItem, s: Dictionary, a: Vector2, ang: float, L: float, w: float, scroll: float, mod := Color.WHITE, top := false, stretch := 0.0) -> void:
	if w <= 0.0 or L <= 0.0: return
	var sz: Vector2 = s.tex.get_size()
	var d: float = s.d
	var along: float = d / lerpf(1.0, maxf(0.25, w * d / sz.y), stretch)
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.draw_set_transform(a + off, ang, Vector2.ONE)
	c.draw_texture_rect_region(s.tex, Rect2(0.0, 0.0 if top else -w / 2.0, L, w), Rect2(fposmod(-scroll * along, sz.x), 0.0, L * along, sz.y), mod)
	c.draw_set_transform(off, 0.0, Vector2.ONE)

## 띠 둘레의 번짐 (가운데가 밝고 가장자리로 사라진다)
static func halo(g, a: Vector2, ang: float, L: float, w: float, col: Color, k := 1.0) -> void:
	var s: Dictionary = g.A.fx["strip-halo"]
	col = tc(col)
	glow.append([s.tex, Rect2(Vector2(8, 0), Vector2(8, s.tex.get_height())), Rect2(0.0, -w / 2.0, L, w), Transform2D(ang, a + off), Color(col.r * k, col.g * k, col.b * k)])

## 길을 따라 휘는 빛 꼬리. pts[0] 이 오래된 끝. 폭은 w0→w1, 밝기는 k0→k1, 색은 cols 를 고르게 이어 물들인다
static func trail(c: CanvasItem, g, pts: Array, w0: float, w1: float, k0: float, k1: float, cols: Array, core := 0.8) -> void:
	var n: int = pts.size()
	if n < 2: return
	var body: Dictionary = g.A.fx["strip-beam"]
	var hot: Dictionary = g.A.fx["strip-core"]
	var hl: Dictionary = g.A.fx["strip-halo"]
	var L := PackedVector2Array()
	var R := PackedVector2Array()
	var us := PackedFloat32Array()
	var dist := 0.0
	for i in n:
		var d: Vector2 = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var nr: Vector2 = d.normalized().orthogonal() * lerpf(w0, w1, float(i) / (n - 1)) * 0.5
		L.append(pts[i] + nr)
		R.append(pts[i] - nr)
		if i > 0: dist += (pts[i] - pts[i - 1]).length()
		us.append(dist * body.d / body.tex.get_width() - fmod(g.time * 2.0, 1.0))
	if not tint.is_empty(): cols = cols.map(tc)
	var tints: Array = []
	for i in n:
		var q: float = float(i) / (n - 1) * (cols.size() - 1)
		tints.append(cols[int(q)].lerp(cols[mini(int(q) + 1, cols.size() - 1)], fmod(q, 1.0)))
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var gq: Array = []
	for i in range(1, n):
		if (pts[i] - pts[i - 1]).length_squared() < 0.04: continue
		var a0: float = lerpf(k0, k1, float(i - 1) / (n - 1))
		var a1: float = lerpf(k0, k1, float(i) / (n - 1))
		var q := PackedVector2Array([L[i - 1], L[i], R[i], R[i - 1]])
		var uv := PackedVector2Array([Vector2(us[i - 1], 0), Vector2(us[i], 0), Vector2(us[i], 1), Vector2(us[i - 1], 1)])
		c.draw_primitive(q, PackedColorArray([Color(tints[i - 1], a0), Color(tints[i], a1), Color(tints[i], a1), Color(tints[i - 1], a0)]), uv, body.tex)
		if core > 0.0:
			var w := Color.WHITE
			c.draw_primitive(q, PackedColorArray([Color(w, a0 * core), Color(w, a1 * core), Color(w, a1 * core), Color(w, a0 * core)]), uv, hot.tex)
		var m0: Vector2 = (L[i - 1] + R[i - 1]) * 0.5
		var m1: Vector2 = (L[i] + R[i]) * 0.5
		var e0: Vector2 = (L[i - 1] - m0) * 1.6 + (L[i - 1] - m0).normalized() * 5.0
		var e1: Vector2 = (L[i] - m1) * 1.6 + (L[i] - m1).normalized() * 5.0
		gq.append([PackedVector2Array([m0 + e0 + off, m1 + e1 + off, m1 - e1 + off, m0 - e0 + off]), _dim(tints[i - 1], a0 * 0.5), _dim(tints[i], a1 * 0.5)])
	var guv := PackedVector2Array([Vector2(0.4, 0), Vector2(0.6, 0), Vector2(0.6, 1), Vector2(0.4, 1)])
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for e in gq: c2.draw_primitive(e[0], PackedColorArray([e[1], e[2], e[2], e[1]]), guv, hl.tex))

## 길을 따라 휘는 띠 (비단·끈). ws·cols 는 pts 와 같은 수(폭 전체·색). 무늬는 가로로 이어지는 strip-* 그림이고 색을 곱한다
static func ribbon(c: CanvasItem, s: Dictionary, pts: Array, ws: Array, cols: Array, scroll := 0.0) -> void:
	var n: int = pts.size()
	if n < 2: return
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var L: Array = []
	var us: Array = []
	var dist: float = scroll
	for i in n:
		L.append((pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal() * ws[i] * 0.5)
		if i > 0: dist += pts[i].distance_to(pts[i - 1])
		us.append(dist * s.d / s.tex.get_width())
	for i in range(1, n):
		if (pts[i] - pts[i - 1]).length_squared() < 0.04: continue
		c.draw_primitive(PackedVector2Array([pts[i - 1] + L[i - 1], pts[i] + L[i], pts[i] - L[i], pts[i - 1] - L[i - 1]]), PackedColorArray([cols[i - 1], cols[i], cols[i], cols[i - 1]]),
			PackedVector2Array([Vector2(us[i - 1], 0), Vector2(us[i], 0), Vector2(us[i], 1), Vector2(us[i - 1], 1)]), s.tex)

static func _dim(col: Color, k: float) -> Color:
	return Color(col.r * k, col.g * k, col.b * k)

## 둥근 빛 무리 (더하기 합성). r 은 빛이 닿는 끝
static func light(g, pos: Vector2, r: float, col: Color, k := 1.0) -> void:
	if k <= 0.0 or r <= 0.0: return
	var s: Dictionary = g.A.fx["strip-light"]
	glow.append([s.tex, s.frames[0], Rect2(-r, -r, r * 2.0, r * 2.0), Transform2D(0.0, pos + off), _dim(tc(col), k)])

## 조명 기둥: a(등)에서 b(바닥)로 벌어지며 사라진다. 폭은 w0→w1
static func cone(g, a: Vector2, b: Vector2, w0: float, w1: float, col: Color, k := 1.0) -> void:
	var s: Dictionary = g.A.fx["strip-cone"]
	col = tc(col)
	var nr: Vector2 = (b - a).normalized().orthogonal() * 0.5
	# 사다리꼴 하나로는 결이 접혀 보여 길이로 여덟 토막 낸다
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(off, 0.0, Vector2.ONE)
		var cl := _dim(col, k)
		for i in 8:
			var u0: float = i / 8.0
			var u1: float = (i + 1) / 8.0
			var p0: Vector2 = a.lerp(b, u0)
			var p1: Vector2 = a.lerp(b, u1)
			var n0: Vector2 = nr * lerpf(w0, w1, u0)
			var n1: Vector2 = nr * lerpf(w0, w1, u1)
			c2.draw_primitive(PackedVector2Array([p0 + n0, p1 + n1, p1 - n1, p0 - n0]), PackedColorArray([cl, cl, cl, cl]), PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), s.tex))

## 예고 띠: 쏘는 쪽으로 흐르는 빛 화살촉과 빛줄기, 또렷한 테두리. w 는 판정 폭 그대로. 속이 비쳐 실제 광선과 구분된다. t 는 예고가 시작된 뒤의 시간
static func lane(c: CanvasItem, g, a: Vector2, ang: float, L: float, w: float, col: Color, k := 1.0, t := 0.0) -> void:
	if w < 0.5 or k <= 0.01: return
	col = tc(col)
	var hot := col.lerp(Color.WHITE, 0.35)
	c.draw_set_transform(a + off, ang, Vector2.ONE)
	c.draw_rect(Rect2(0, -w / 2.0, L, w), Color(col, 0.07 * k))
	strip(c, g.A.fx["strip-lane"], a, ang, L, w, t * 90.0, Color(hot, 0.62 * k), false, 1.0)
	c.draw_set_transform(a + off, ang, Vector2.ONE)
	for sd in [-1.0, 1.0]: c.draw_line(Vector2(0, sd * (w / 2.0 + 0.5)), Vector2(L, sd * (w / 2.0 + 0.5)), Color(hot, minf(1.0, 0.95 * k)), 1.2, true)
	c.draw_set_transform(off, 0.0, Vector2.ONE)

## 빛기둥: 색을 입힌 몸 + 다른 빠르기로 흐르는 흰 심지 + 번짐 + 뿌리의 섬광. w 는 보이는(판정) 폭, k 는 밝기
static func beam(c: CanvasItem, g, a: Vector2, ang: float, L: float, w: float, col: Color, k := 1.0, flare := true, core := 1.0) -> void:
	if w < 0.5 or k <= 0.01: return
	var fx: Dictionary = g.A.fx
	var keep: Array = tint   # 이미 옮긴 색을 halo 에서 또 옮기지 않게
	col = tc(col)
	tint = []
	var hot := col.lerp(Color.WHITE, 0.18)
	strip(c, fx["strip-beam"], a, ang, L, w, g.time * 260.0, Color(hot.r * 1.12, hot.g * 1.12, hot.b * 1.12, k))
	if core > 0.0: strip(c, fx["strip-core"], a, ang, L, w, g.time * 420.0, Color(1, 1, 1, k * core), false, 1.0 if w > 20.0 else 0.0)
	halo(g, a, ang, L, w * 1.5 + 16.0, col, 0.55 * k)
	if flare:
		var fs: float = clampf(w / 18.0, 0.45, 1.9)
		var fl: Dictionary = fx["beam-flare"]
		var fi: int = loop_frame(g, fl)
		fx_rot(c, fl, fi, ang, a.x, a.y, Color(col.r * 1.1, col.g * 1.1, col.b * 1.1, k), fs)
		fx_rot(c, fx["beam-flare-core"], fi, ang, a.x, a.y, Color(1, 1, 1, k * lerpf(0.6, 1.0, core)), fs)
	tint = keep

## 빛 고리: 매끈한 심지 + 번짐. a0~a1 이 TAU 보다 짧으면 호. k 는 밝기.
static func ring(c: CanvasItem, pos: Vector2, r: float, col: Color, k := 1.0, a0 := 0.0, a1 := TAU, w := 1.5) -> void:
	col = tc(col)
	var n: int = maxi(8, int(48.0 * (a1 - a0) / TAU))
	c.draw_arc(pos, r, a0, a1, n, Color(col, 0.85 * k), w + 1.0, true)
	c.draw_arc(pos, r, a0, a1, n, Color(col.lerp(Color.WHITE, 0.7), k), max(0.8, w - 0.5), true)
	var gp := pos + off
	var g1 := Color(col.r * 0.22 * k, col.g * 0.22 * k, col.b * 0.22 * k)
	var g2 := Color(col.r * 0.4 * k, col.g * 0.4 * k, col.b * 0.4 * k)
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_arc(gp, r, a0, a1, n, g1, w + 9.0, true)
		c2.draw_arc(gp, r, a0, a1, n, g2, w + 4.0, true))

## 빛줄기: a(꼬리)에서 b(머리)로 갈수록 밝아지고 머리는 하얗다.
static func streak(c: CanvasItem, a: Vector2, b: Vector2, col: Color, k := 1.0, w := 1.5) -> void:
	col = tc(col)
	var m: Vector2 = a.lerp(b, 0.6)
	c.draw_polyline_colors(PackedVector2Array([a, m, b]), PackedColorArray([Color(col, 0.0), Color(col, 0.8 * k), Color(1, 1, 1, k)]), w, true)
	var ga := a + off
	var gb := b + off
	var gc := Color(col.r * 0.45 * k, col.g * 0.45 * k, col.b * 0.45 * k)
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline_colors(PackedVector2Array([ga, gb]), PackedColorArray([Color.BLACK, gc]), w + 5.0, true))

## 작은 빛 점 (UI 표시용): 본체 사각형 + 둘레 번짐.
static func dot(c: CanvasItem, r: Rect2, col: Color, k := 0.35) -> void:
	col = tc(col)
	c.draw_rect(r, col)
	var gr := Rect2(r.position + off, r.size).grow(2.0)
	var gc := Color(col.r * k, col.g * k, col.b * k)
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_rect(gr, gc))

## 보스 패턴 이펙트 (run.gd 의 efx). under 는 적 아래, over 는 광선 위, 나머지는 광선 아래. 탄은 언제나 맨 위
static func _efx(c: CanvasItem, g, under: bool, over := false, my := false) -> void:
	for f in g.fx:
		if mine_k < 1.0 and f.get("my", false) != my: continue
		if not f.has("b") or f.get("under", false) != under or f.get("over", false) != over: continue
		var fr: int = int(f.t * f.s.fps)
		if f.has("dur"): fr = fr % f.s.n
		if f.get("flip", false):
			var i := clampi(fr, 0, f.s.n - 1)
			var r: Rect2 = f.s.frames[i]
			var scv: Vector2 = Vector2(-f.sc, f.sc) / float(f.s.get("d", 1.0))
			c.draw_set_transform(Vector2(f.x, f.y) + off, f.rot, scv)
			c.draw_texture_rect_region(f.s.tex, Rect2(-f.s.pv[i], r.size), r, f.mod)
			c.draw_set_transform(off, 0.0, Vector2.ONE)
			_glow(f.s, i, Rect2(-f.s.pv[i], r.size), Transform2D(f.rot, scv, 0.0, Vector2(f.x, f.y) + off), f.mod)
		elif f.rot != 0.0: fx_rot(c, f.s, fr, f.rot, f.x, f.y, f.mod, f.sc)
		else: fx_frame(c, f.s, fr, f.x, f.y, f.sc, f.mod)

static func loop_frame(g, s: Dictionary, off := 0) -> int:
	return (int(g.time * s.fps) + off) % s.n

## 전장 전체. 적 탄을 맨 위에 그려 항상 보이게 한다.
static func field(c: CanvasItem, g) -> void:
	_portal(c, g)
	_efx(c, g, true)
	Relics.BX.off = off
	if Relics.BX.D == null: Relics.BX.D = load("res://game/run/draw.gd")   # 서로 부르는 사이라 여기서 넘겨준다
	_mine(c, func(c2):
		if mine_k < 1.0: _efx(c2, g, true, false, true)
		for p in g.players:   # 캐릭터가 적 아래에 그리는 것 (보스를 가리지 않게: 흑월·마법진)
			if not p.gone and p.def.has_method("draw_back"):
				use(p)
				p.def.draw_back(c2, g, p)
		use(null)
		Relics.draw_under(c2, g))
	if Envs.D == null: Envs.D = load("res://game/run/draw.gd")
	Envs.draw_under(c, g)
	_foes(c, g)
	_mine(c, func(c2):
		for s in g.shots:
			use(g.players[s.owner] if s.get("owner", -1) >= 0 and s.owner < g.players.size() else null)
			s.draw.call(c2, s)
		use(null)
		Relics.draw(c2, g))
	_hearts(c, g)
	for p in g.players: _player(c, g, p)
	Envs.draw_over(c, g)
	for f in g.fx:
		if not f.has("b") and (mine_k >= 1.0 or not f.get("my", false)): fx_frame(c, f.s, int(f.t * f.s.fps), f.x, f.y)
	_efx(c, g, false)
	_beams(c, g)
	_efx(c, g, false, true)
	_bullets(c, g)
	_env(c, g)
	_mine(c, func(c2):
		if mine_k < 1.0:
			for f in g.fx:
				if not f.has("b") and f.get("my", false): fx_frame(c2, f.s, int(f.t * f.s.fps), f.x, f.y)
			_efx(c2, g, false, false, true)
			_efx(c2, g, false, true, true)
		for p in g.players:   # 캐릭터가 탄 위에 그리는 것 (화면을 덮는 연출: 우로보로스의 턱)
			if not p.gone and p.def.has_method("draw_over"):
				use(p)
				p.def.draw_over(c2, g, p)
		use(null))
	if g.polar != 0:
		for p in g.players: _polar_aura(c, g, p)
	for p in g.players: _hitbox(c, g, p)

## 기체의 음양 (균열의 코하쿠): 둘레에 흰(양)·검은(음) 고리와 도는 점 셋. 같은 빛깔 탄은 지나간다
static func _polar_aura(c: CanvasItem, g, p) -> void:
	if p.gone or g.dead: return
	var q := Vector2(p.x, p.y) + off
	var yang: bool = g.polar > 0
	var col: Color = Color(0.96, 0.94, 1.0) if yang else Color(0.05, 0.0, 0.06)
	var rim := Color("ff6a9a")
	var r: float = 15.0 + sin(g.time * 6.0) * 1.0
	c.draw_arc(q, r + 1.5, 0.0, TAU, 32, Color(rim, 0.55), 1.0, true)
	c.draw_arc(q, r, 0.0, TAU, 32, Color(col, 0.85), 2.5, true)
	for i in 3:
		var a: float = g.time * (2.0 if yang else -2.0) + i * TAU / 3.0
		var d := q + Vector2.from_angle(a) * r
		c.draw_circle(d, 2.2, col)
		c.draw_circle(d, 1.0, Color(0.05, 0.0, 0.06) if yang else Color(0.96, 0.94, 1.0))

## 보스 페이즈에 딸린 환경: 모래 폭풍(가로로 흩날리는 모래), 어둠(내 기체 둘레만 보인다)
static func _env(c: CanvasItem, g) -> void:
	if g.sand > 0.0:
		var k: float = g.sand
		c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.55, 0.38, 0.15, 0.10 * k))
		for i in 70:
			var sp: float = 160.0 + (i * 37 % 90)
			var x: float = fposmod(i * 53.0 + g.time * sp, C.W + 40.0) - 20.0
			var y: float = fposmod(i * 97.0 + sin(g.time * 1.3 + i) * 12.0, C.H)
			var ln: float = 4.0 + (i % 4) * 2.0
			c.draw_line(Vector2(x, y), Vector2(x + ln, y + ln * 0.12), Color(1.0, 0.82, 0.5, (0.25 + (i % 3) * 0.15) * k), 1.0)
	if g.ice > 0.0:
		# 얼음 바닥: 화면 가장자리에 서리, 가끔 반짝이는 결정
		var ki: float = g.ice
		for e2 in 2:
			var x0: float = 0.0 if e2 == 0 else C.W - 10.0
			c.draw_rect(Rect2(x0, 0, 10, C.H), Color(0.75, 0.92, 1.0, 0.10 * ki))
		for i in 24:
			var fx2: float = fposmod(i * 71.0, C.W)
			var fy2: float = fposmod(i * 131.0 + g.time * (8.0 + i % 5), C.H)
			var tw: float = 0.5 + 0.5 * sin(g.time * 3.0 + i)
			c.draw_rect(Rect2(fx2, fy2, 1, 1), Color(0.85, 0.97, 1.0, 0.5 * ki * tw))
	if g.lava > 0.0:
		# 차오르는 용암: 바닥 띠 + 일렁이는 표면 + 빛
		var fy: float = g.floor_y()
		# 뒤쪽 물결(어둡고 반대로 흐른다) 위에 앞쪽 껍질. 그림의 겉면은 띠 위에서 4 아래라 그만큼 올려 깐다
		var lv: Dictionary = g.A.fx["strip-lava"]
		c.draw_rect(Rect2(0, fy + 40.0, C.W, maxf(0.0, C.H - fy - 38.0)), Color("2a0705"))
		strip(c, lv, Vector2(0, fy - 7.5 + sin(g.time * 0.9) * 1.0), 0.0, C.W, 96.0, 50.0 - g.time * 5.0, Color(0.75, 0.6, 0.6), true)
		strip(c, lv, Vector2(0, fy - 4.5 + sin(g.time * 1.4) * 1.0), 0.0, C.W, 96.0, g.time * 9.0, Color.WHITE, true)
		if C.H - fy > 88.0:   # 아래쪽은 겉면 물결을 뺀 속만 뒤집어 잇는다
			c.draw_set_transform(off, 0.0, Vector2.ONE)
			c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			var iy: float = fy + 91.0 + sin(g.time * 1.4) * 1.0
			var hh: float = 56.0 * lv.d
			c.draw_texture_rect_region(lv.tex, Rect2(0, iy, C.W, 56.0), Rect2(fposmod(-g.time * 9.0 * lv.d, lv.tex.get_width()), lv.tex.get_height() - hh, C.W * lv.d, -hh), Color.WHITE)
		halo(g, Vector2(0, fy + 2.0), 0.0, C.W, 44.0, Color("ff7a1e"), 0.5 + 0.1 * sin(g.time * 3.0))
	if g.dark > 0.0 and not g.me.gone and g.duel.get("side", "") != "boss":   # 보스를 맡은 사람은 어둠 없이 본다
		var k2: float = g.dark
		# 빛의 중심: 보통은 기체(시야가 좁아진다). 보스 정의의 dark_light 가 "boss" 면 보스만 비춘다(네페르 일식: 기체는 어둠 속에 흐리게)
		var on_boss: bool = g.boss != null and g.boss.def.get("dark_light", "") == "boss"
		var ctr := Vector2(g.boss.x, g.boss.y) if on_boss else Vector2(g.me.x, g.me.y)
		var r0: float = lerp(400.0, 88.0, k2)
		# 가장자리가 부드럽게 짙어지는 구멍 그림(strip-dark) + 그 바깥을 채우는 네 면
		var dk := Color(1, 1, 1, 0.74 * k2)
		var R: float = r0 * 1.5
		var hole := Rect2(ctr - Vector2(R, R), Vector2(R, R) * 2.0)
		c.draw_texture_rect(g.A.fx["strip-dark"].tex, hole, false, dk)
		var ink := Color("030008", 0.74 * k2)
		c.draw_rect(Rect2(-40, -40, C.W + 80, maxf(0.0, hole.position.y + 40.0)), ink)
		c.draw_rect(Rect2(-40, hole.end.y, C.W + 80, maxf(0.0, C.H + 40.0 - hole.end.y)), ink)
		c.draw_rect(Rect2(-40, hole.position.y, maxf(0.0, hole.position.x + 40.0), hole.size.y), ink)
		c.draw_rect(Rect2(hole.end.x, hole.position.y, maxf(0.0, C.W + 40.0 - hole.end.x), hole.size.y), ink)

## 최종보스가 차원을 여는 연출 (페이즈가 바뀌는 무적 시간). 0~0.3 하늘에 금이 가며 길어지고,
## 0.3~0.8 렌즈 모양으로 벌어져 그 세계의 빛이 보이고, 0.8~1 크게 번지며 사라진다(배경에 스며든다).
static func _portal(c: CanvasItem, g) -> void:
	if g.portal <= 0.0 or g.boss == null: return
	var w = preload("res://game/content/index.gd").world(g.portal_id)
	if w == null: return
	var k: float = g.portal
	var cA := Color(w.bg[1])
	var cB := Color(w.bg[2])
	var cE := Color(w.bg[3])
	var ctr := Vector2(g.boss.x, g.boss.y + 10.0)
	var L: float = 150.0 * clamp(k / 0.3, 0.0, 1.0) + 120.0 * clamp((k - 0.8) / 0.2, 0.0, 1.0)
	var wd: float = 46.0 * clamp((k - 0.3) / 0.5, 0.0, 1.0) + 200.0 * pow(clamp((k - 0.8) / 0.2, 0.0, 1.0), 2.0)
	var fade: float = 1.0 - clamp((k - 0.85) / 0.15, 0.0, 1.0)
	# 지그재그 균열선: 칸마다 정해진 흔들림 (시간에 따라 조금씩 떨린다)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var v: float = -1.0 + 2.0 * i / n
		var jit: float = sin(i * 12.9898 + floorf(g.time * 14.0) * 0.7) * 4.0
		var hw: float = wd * sqrt(max(0.0, 1.0 - v * v)) + 1.0
		left.append(ctr + Vector2(-hw + jit, v * L))
		right.append(ctr + Vector2(hw + jit, v * L))
	var poly := left.duplicate()
	for i in range(n, -1, -1): poly.append(right[i])
	# 안쪽: 그 세계의 하늘빛 (가운데가 밝다)
	if wd > 1.5:
		c.draw_colored_polygon(poly, Color(cA, 0.95 * fade))
		# 소용돌이치는 성운 두 겹: 뒤는 느리고 크게, 앞은 빠르고 밝게
		var rf: Dictionary = g.A.fx["strip-rift"]
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		for ly in 2:
			var uv := PackedVector2Array()
			var sp: float = g.time * (0.10 if ly == 0 else -0.17)
			for q in poly: uv.append((q - ctr).rotated(g.time * (0.12 if ly == 0 else -0.2)) / (200.0 if ly == 0 else 120.0) + Vector2(sp, sp * 0.6))
			c.draw_colored_polygon(poly, Color((cB if ly == 0 else cE).lerp(Color.WHITE, 0.15), (0.9 if ly == 0 else 0.55) * fade), uv, rf.tex)
		var inner := PackedVector2Array()
		for q in poly: inner.append(ctr + (q - ctr) * Vector2(0.55, 0.9))
		c.draw_colored_polygon(inner, Color(cB, 0.3 * fade))
		for i in 10:
			var a: float = i * 2.39 + g.time * 0.6
			var q2: Vector2 = ctr + Vector2(cos(a) * wd * 0.5, sin(a * 1.7) * L * 0.6)
			c.draw_rect(Rect2(q2.round(), Vector2(1, 1)), Color(cE, 0.8 * fade))
	# 가장자리: 그 세계의 빛 + 흰 심지, 빛 번짐
	for side in [left, right]: trail(c, g, Array(side), 5.0, 5.0, 0.95 * fade, 0.95 * fade, [cE, cE], 0.9)
	# 균열에서 튀어나가는 조각
	for i in 14:
		var a2: float = i * TAU / 14.0 + i * 0.37
		var q3: float = fmod(k * 2.2 + i * 0.29, 1.0)
		var dir := Vector2(cos(a2), sin(a2))
		var p0: Vector2 = ctr + dir * (wd * 0.6 + 10.0 + q3 * 110.0)
		streak(c, p0 - dir * 8.0, p0, cE, sin(q3 * PI) * fade, 1.0)

## 떨어진 하트: 은은한 빛 위에 하트 아이콘, 살짝 위아래로 흔들린다
static func _hearts(c: CanvasItem, g) -> void:
	var t: Texture2D = g.A.icons.get("heart")
	if t == null: return
	for h in g.hearts:
		var bob: float = roundf(sin(h.t * 5.0))
		var p := Vector2(roundf(h.x), roundf(h.y) + bob)
		c.draw_circle(p, 9.0, Color(1.0, 0.35, 0.45, 0.16 + 0.08 * sin(h.t * 8.0)))
		c.draw_texture(t, p - (t.get_size() / 2.0).round())

static func _foes(c: CanvasItem, g) -> void:
	for e in g.foes: _foe(c, g, e)

## 적 하나 (시간 정지 중 시전자를 잿빛 위에 다시 그릴 때도 쓴다)
static func _foe(c: CanvasItem, g, e) -> void:
	_foe_status(c, g, e)
	if not e.boss and e.def.has("fx"):   # 구역 환경의 물건: 이펙트 시트로 그린다 (envs.gd)
		var fs: Dictionary = g.A.fx[e.def.fx]
		fx_frame(c, fs, loop_frame(g, fs, e.id * 3), e.x, e.y, 1.0, Color(1.8, 1.8, 1.8) if e.flash > 0.0 else Color.WHITE)
		return
	if not e.boss:
		var s: Dictionary = g.A.enemies[e.def.spr]
		var t: Texture2D = s.white if e.flash > 0.0 else s.tex
		c.draw_texture(t, Vector2(roundf(e.x - t.get_width() / 2.0), roundf(e.y - t.get_height() / 2.0)))
		return
	var B: Dictionary = g.A.bosses[e.def.id].sheet
	var m: Dictionary = B.meta
	var fr: int = g.boss_frame(e)
	var ds: Vector2 = g.A.boss_size(B)
	var px1: float = 1.0 / g.A.density(B)   # 그림 한 픽셀 (2배 밀도면 0.5)
	var col: Color = Color(e.def.color)
	var mod := Color.WHITE
	var oy := 0.0
	if e.state == "leave":
		var k: float = clamp(e.st / C.BOSS.leave, 0.0, 1.0)
		mod.a = 1.0 - k
		oy = -k * k * 70.0
	elif e.state == "down":
		mod = Color(1, 1, 1, 0.75 + 0.25 * sin(e.t * 24.0))
	# 무적일 때: 몸을 감싸는 고리
	if e.state == "shift" or e.state == "enter":
		var k2: float = e.st / (C.BOSS.shift if e.state == "shift" else C.BOSS.enter)
		var rr: float = e.r + 14.0 + sin(g.time * 9.0) * 2.0
		var cp := Vector2(e.x, e.y)
		ring(c, cp, rr, col, 0.8 + 0.2 * sin(g.time * 9.0))
		# 바깥을 도는 흰 호: 앞쪽이 밝고 꼬리로 갈수록 옅어진다
		var h0: float = g.time * 2.4
		for j in 4:
			ring(c, cp, rr + 4.0, Color(0.85, 0.9, 1.0), 1.0 - j * 0.24, h0 - (j + 1) * 0.35, h0 - j * 0.35, 1.0)
		if e.state == "shift":
			# 기운이 모여드는 빛줄기
			for i in 12:
				var a: float = i * TAU / 12.0 + g.time * 0.7
				var q: float = fmod(k2 * 3.0 + i * 0.37, 1.0)
				var d0: float = lerp(100.0, rr, q)
				var dir := Vector2(cos(a), sin(a))
				streak(c, cp + dir * (d0 + 14.0), cp + dir * d0, col, sin(q * PI))
	# 보스 몸 뒤에 그리는 것 (보기용): 정의의 "draw_back": func(c, g, e). 쿠로하의 그림자 꼬리처럼 몸에 가려야 하는 것
	if e.def.has("draw_back"): e.def.draw_back.call(c, g, e)
	var dst := Rect2(roundf(e.x - ds.x / 2.0), roundf(e.y - ds.y / 2.0 + oy), ds.x, ds.y)
	# 몸 기울기 (정의 "bank", run.gd 가 가로 빠르기로 구한다): 몸 가운데를 축으로 돌려 그린다
	var tilt: bool = absf(e.bank) > 0.01
	if tilt:
		c.draw_set_transform(Vector2(e.x, e.y + oy) + off, e.bank, Vector2.ONE)
		dst.position -= Vector2(e.x, e.y + oy)
	# 어두운 몸이 배경에 묻히는 보스는 정의의 rim 색으로 1픽셀 윤곽을 두른다
	if e.def.has("rim"):
		var rc := Color(e.def.rim, 0.85 * mod.a)
		for q in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			c.draw_texture_rect_region(B.white, Rect2(dst.position + q * px1, dst.size), g.A.boss_src(B, fr), rc)
	c.draw_texture_rect_region(B.tex, dst, g.A.boss_src(B, fr), mod)
	# 맞는 동안에는 하얗게 물든다 (완전히 하얘지면 그림이 안 보여서 반쯤만)
	if e.flash > 0.0 and e.state == "fight": c.draw_texture_rect_region(B.white, dst, g.A.boss_src(B, fr), Color(1, 1, 1, 0.4))
	if tilt: c.draw_set_transform(off, 0.0, Vector2.ONE)
	# 화면 밖으로 날아간 보스: 가장자리에 다시 들어올 쪽을 가리키는 표시
	if e.state == "fight" and g.foe_away(e): _away_mark(c, g, e)
	# 보스가 직접 그리는 것 (보기용, 판정 없음): 정의의 "draw": func(c, g, e). 호스트·게스트 양쪽에서 각자 그린다 (미라벨의 분신·거울 등)
	if e.def.has("draw"): e.def.draw.call(c, g, e)

## 화면 밖으로 날아간 보스의 자리 표시 (보기용, 양쪽): 보스 쪽 가장자리에 보스 색 꺾쇠 둘이 깜빡이며 그쪽을 가리키고,
## 가까울수록(곧 들어올수록) 크고 진해진다. 그 사이 보스는 무적이다 (run.gd foe_away)
static func _away_mark(c: CanvasItem, g, e) -> void:
	var col := Color(e.def.color)
	var q := Vector2(clampf(e.x, 10.0, g.W - 10.0), clampf(e.y, 46.0, g.H - 10.0))
	var dv := Vector2(e.x, e.y) - q
	var far: float = dv.length()
	var dir: Vector2 = dv / far if far > 0.5 else Vector2.UP
	var k: float = clampf(1.0 - (far - 20.0) / 140.0, 0.25, 1.0)
	var pulse: float = 0.55 + 0.45 * sin(g.time * 12.0)
	var n := Vector2(-dir.y, dir.x)
	for j in 2:
		var tip: Vector2 = q + dir * (2.0 - j * 5.0)
		var s: float = 4.0 + 3.0 * k
		var a2: float = (0.5 + 0.5 * k) * pulse * (1.0 - j * 0.35)
		streak(c, tip - dir * s + n * s, tip, col, a2, 1.5)
		streak(c, tip - dir * s - n * s, tip, col, a2, 1.5)
	dot(c, Rect2(q - dir * 9.0 - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1), 0.6 * pulse)

## 강화가 건 적 상태 표시: 묶임(노란 별 셋이 돈다), 느려짐(푸른 고리), 취약(붉은 꺾쇠)
static func _foe_status(c: CanvasItem, g, e) -> void:
	if e.dead: return
	var cp := Vector2(e.x, e.y)
	if e.stun_t > 0.0:
		for i in 3:
			var a: float = g.time * 5.0 + i * TAU / 3.0
			c.draw_circle(cp + Vector2(cos(a) * (e.r + 3.0), -e.r - 4.0 + sin(a) * 2.0), 1.5, Color("ffe46a"))
	if e.slow_t > 0.0: ring(c, cp, e.r + 3.0, Color("7ad0ff"), 0.6, 0.0, TAU, 1.0)
	if e.vuln_t > 0.0:
		var rr: float = e.r + 5.0
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner: Vector2 = cp + q * rr
			c.draw_line(corner, corner - Vector2(q.x * 4.0, 0), Color("ff6a6a"), 1.0)
			c.draw_line(corner, corner - Vector2(0, q.y * 4.0), Color("ff6a6a"), 1.0)

static func _player(c: CanvasItem, g, p) -> void:
	if p.gone or g.dead: return
	var sheet: Dictionary = g.A.chars[p.look].sheet
	var tint := Color.WHITE if p.idx == 0 else Color(0.82, 0.92, 1.0)
	var fr: int = g.player_frame(p)
	var src: Rect2 = g.A.char_src(sheet, fr)
	if g.players.size() > 1:
		# 코옵: 발밑 표시로 누가 누구인지 구분한다
		var pc: Color = C.P_COLORS[p.idx]
		ring(c, Vector2(p.x, p.y + 4.0), 11.0, pc, 0.6 if p.local else 0.3, 0.0, TAU, 1.0)
	_mine(c, func(c2):
		use(p)
		p.def.draw_under(c2, g, p)
		use(null)
		_skin_burst(c2, g, p))
	# 대시 잔상: 빛으로 된 그림자. 번짐 층에 더해 그려 빛나 보인다
	for i in p.trail.size():
		var q: Vector2 = p.trail[i]
		var tr: Rect2 = g.A.char_dst(sheet, q.x, q.y)
		var ka: float = 0.45 - i * 0.06
		c.draw_texture_rect_region(sheet.tex, tr, src, Color(0.6, 0.85, 1.0, ka * 0.6))
		glow.append([sheet.tex, src, tr, Transform2D(0.0, off), Color(0.35 * ka * 2.0, 0.6 * ka * 2.0, 1.0 * ka * 2.0)])
	# 순간이동은 사라져 있는 동안 그리지 않는다. 도약은 그림자를 남기고 그림만 떠오른다
	var hidden: bool = p.dash_t > 0.0 and p.dash_kind == "teleport" and g.dash_k(p) < 0.5
	if p.hop > 0.5: c.draw_circle(Vector2(p.x, p.y + 18.0), 6.0 - p.hop * 0.15, Color(0, 0, 0, 0.35))
	if not hidden and (p.dash_t > 0.0 or p.inv <= 0.0 or int(g.time * 15.0) % 2 == 1):
		var m := tint
		if p.dash_t > 0.0: m = Color(0.8, 0.95, 1.0, 0.85)
		c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, p.x, p.y - p.hop), src, m)
	if p.frost > 0.05 and not hidden: _frost(c, g, p)
	# 수호 결계: 남은 수만큼 옅은 금빛 고리
	if p.ward > 0 and not hidden:
		for i in p.ward:
			var wa: float = 0.35 + 0.15 * sin(g.time * 4.0 + i * 1.7)
			ring(c, Vector2(p.x, p.y - p.hop), 17.0 + i * 3.0, Color("ffe08a"), wa, 0.0, TAU, 1.0)

## 스킨 버스트: 옷에 맞는 소품이 버스트를 쓴 자리에서 사방으로 흩날린다 (보기용, 판정 없음)
static func _skin_burst(c: CanvasItem, g, p) -> void:
	var u: float = (g.time - p.skin_t) / C.SKIN_BURST.t
	if u < 0.0 or u >= 1.0 or p.skin_item == "": return
	var s: Dictionary = g.A.fx[p.skin_item]
	var a: float = C.SKIN_BURST.a * (1.0 - u) * minf(1.0, u * 8.0)
	for i in C.SKIN_BURST.n:
		var ang: float = i * 2.39996 + p.skin_t
		var far: float = C.SKIN_BURST.r * (0.45 + 0.55 * fmod(i * 0.618, 1.0)) * (1.0 - (1.0 - u) * (1.0 - u))
		var q: Vector2 = p.skin_at + Vector2.from_angle(ang + u * 0.7) * far
		fx_rot(c, s, loop_frame(g, s, i * 2), sin(ang * 3.0) * 0.5 + u * 2.0 * (1.0 if i % 2 == 0 else -1.0), q.x, q.y, Color(1, 1, 1, a), 1.0 - 0.3 * u)

## 쌓인 서리 (로키): 발밑에서부터 얼음 결정이 돋아 몸을 감싼다. 쌓일수록 수가 늘고 하얘진다
static func _frost(c: CanvasItem, _g, p) -> void:
	var k: float = p.frost
	var q := Vector2(p.x, p.y - p.hop)
	c.draw_arc(q, 15.0, PI / 2.0 - PI * k, PI / 2.0 + PI * k, 32, Color(0.75, 0.94, 1.0, 0.35 + 0.45 * k), 1.5, true)
	var n: int = 3 + int(k * 8.0)
	for i in n:
		var a: float = PI / 2.0 + (float(i % 2) * 2.0 - 1.0) * PI * k * float(i + 1) / n
		var d := Vector2(cos(a), sin(a))
		var h: float = 3.0 + 4.0 * k * (0.6 + 0.4 * sin(i * 2.3))
		var b := q + d * 13.0
		var s := Vector2(-d.y, d.x) * 1.6
		c.draw_colored_polygon(PackedVector2Array([b + s, b - d * h, b - s, b + d * 2.0]), Color(0.72, 0.93, 1.0, 0.55 + 0.35 * k))
		c.draw_line(b, b - d * h, Color(1, 1, 1, 0.5 + 0.4 * k), 0.8, true)

## 판정점. 저속 이동 중에만 보이고, 탄 위에 그린다.
static func _hitbox(c: CanvasItem, g, p) -> void:
	var dbg: bool = g.app != null and g.app.dbg.hitbox   # 콘솔 /hitbox: 저속이 아니어도 보이고 피격 반경도 그린다
	if p.gone or g.dead or not p.local or (p.focus <= 0.3 and not dbg): return
	var x := roundf(p.x)
	var y := roundf(p.y)
	if dbg: c.draw_arc(Vector2(x, y), p.def.stats.hit_r, 0.0, TAU, 24, Color("ff5a6a"), 1.0)
	c.draw_rect(Rect2(x - 2, y - 3, 4, 6), Color("e0344a"))
	c.draw_rect(Rect2(x - 3, y - 2, 6, 4), Color("e0344a"))
	c.draw_rect(Rect2(x - 1, y - 2, 2, 4), Color.WHITE)
	c.draw_rect(Rect2(x - 2, y - 1, 4, 2), Color.WHITE)
	var gp := Vector2(x, y) + off
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(gp, 6.0, Color(0.35, 0.06, 0.1), true, -1.0, true)
		c2.draw_circle(gp, 3.5, Color(0.5, 0.2, 0.25), true, -1.0, true))

static func _beams(c: CanvasItem, g) -> void:
	# 예고 띠가 한꺼번에 여럿이면(BEAM_MANY 개 이상) 가장 먼저 켜질 것만 또렷하게 그리고, 나머지는 옅게, 좁혀 오는 선 없이 그린다
	var nw := 0
	var soon := INF
	for b in g.beams:
		if b.dead or b.style != "" or b.t >= b.warn: continue
		nw += 1
		soon = minf(soon, b.warn - b.t)
	for b in g.beams:
		if b.style == "silk":
			_silk(c, g, b)
			continue
		# "x-" 로 시작하는 모양은 보스가 직접 그린다 (스칼렛의 배·앵무새 표시. 정의의 "draw" 가 이 광선을 보고 그린다)
		if b.style.begins_with("x-"): continue
		if b.style != "":
			_wall(c, g, b)
			continue
		var a := Vector2(b.x, b.y)
		var L: float = b.len
		var e: Vector2 = a + Vector2(cos(b.ang), sin(b.ang)) * L
		if b.t < b.warn:
			# 예고: 광선이 실제로 지나갈 폭만큼의 띠. 발사가 가까울수록 진해지고,
			# 바깥에서 좁혀 오는 선이 띠에 닿는 순간 발사된다. 깜빡임은 늘 초당 2번쯤으로 느리게 (눈의 피로)
			var k: float = b.t / b.warn
			var hw: float = b.width / 2.0
			var pulse: float = 0.5 + 0.5 * sin(b.t * 13.0)
			var many: bool = nw >= C.BEAM_MANY
			var em: float = 1.0 if not many or b.warn - b.t <= soon + 0.12 else 0.55
			var col := Color(b.col.r, b.col.g, b.col.b)
			# 넓은 띠(문·벽처럼 화면을 크게 막는 광선)는 속을 아주 옅게 칠해, 그 안의 탄과 기체가 가려지지 않게 한다.
			# 속은 옅고 테두리만 또렷하게: 실제 광선(흰 심지가 꽉 찬 띠)과 한눈에 구분되도록 한다
			var wide: bool = b.width > 30.0
			lane(c, g, a, b.ang, L, b.width, col, (0.55 + 0.45 * k + 0.12 * pulse) * em * (0.6 if wide else 1.0), b.t)
			c.draw_set_transform(a + off, b.ang, Vector2.ONE)
			if not many:
				var gap: float = hw + 1.0 + (1.0 - k) * (hw * 1.5 + 6.0)
				var closing := Color(col.lerp(Color.WHITE, 0.2), 0.35 + 0.3 * k)
				c.draw_line(Vector2(0, -gap - 0.5), Vector2(L, -gap - 0.5), closing, 1.0, true)
				c.draw_line(Vector2(0, gap + 0.5), Vector2(L, gap + 0.5), closing, 1.0, true)
			c.draw_set_transform(off, 0.0, Vector2.ONE)
			# 켜지기 직전: 빛결이 한 번 번쩍인다
			if b.warn - b.t < 0.1: strip(c, g.A.fx["strip-beam"], a, b.ang, L, b.width, g.time * 260.0, Color(col.lerp(Color.WHITE, 0.6), 0.16 if wide else (0.26 if many else 0.5)))
			# 예고 띠도 은은하게 빛난다
			var gk: float = ((0.03 + 0.05 * k) if wide else (0.08 + 0.12 * k)) * em
			var gcol := Color(col.r * gk, col.g * gk, col.b * gk)
			halo(g, a, b.ang, L, b.width * 1.25 + 10.0, gcol, 1.6)
		else:
			var k2: float = (b.t - b.warn) / b.life
			var w: float = g.beam_w(b)
			if b.width > C.BEAM_WIDE:
				# 화면을 크게 덮는 광선: 흰 심지로 꽉 채우면 눈이 부시고 안의 탄·기체가 가려진다. 속은 제 색으로 비치게, 흰빛은 테두리에만
				var kw: float = clampf(w / b.width, 0.0, 1.0)
				strip(c, g.A.fx["strip-beam"], a, b.ang, L, w, g.time * 260.0, Color(b.col, 0.55 * kw))
				var nv: Vector2 = Vector2(-sin(b.ang), cos(b.ang)) * maxf(0.0, w / 2.0 - 1.5)
				for sd in [-1.0, 1.0]:
					c.draw_line(a + nv * sd, e + nv * sd, Color(b.col, 0.95), 4.0, true)
					c.draw_line(a + nv * sd, e + nv * sd, Color.WHITE, 1.6, true)
					var ea: Vector2 = a + nv * sd + off
					var ee: Vector2 = e + nv * sd + off
					var ec := Color(b.col.r * 0.4, b.col.g * 0.4, b.col.b * 0.4)
					glow.append(func(c2: CanvasItem):
						c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
						c2.draw_line(ea, ee, ec, 9.0))
				continue
			# 본체: 빛결이 흐르는 몸 + 흰 심지 + 뿌리의 섬광 (뿌리가 화면 안에 있을 때만)
			beam(c, g, a, b.ang, L, w, b.col, 1.0 - 0.35 * k2, Rect2(-6, -6, C.W + 12, C.H + 12).has_point(a))

## 은실 (츠즈라의 예고선, 판정 없음): 가늘게 빛나는 실. 예고(warn)가 길면 시작점에서 뿜어져 나와 팽팽해지고, 빛 한 점이 실을 타고 흐른다.
## 끝나기 직전 떨리기 시작해, 튕기는 순간(warn 끝) 크게 떨며 life 동안 사라진다. 마디(wave 반파의 경계)마다 금 매듭이 맺힌다
static func _silk(c: CanvasItem, g, b) -> void:
	var L: float = b.len
	var dir := Vector2(cos(b.ang), sin(b.ang))
	var nrm := Vector2(-dir.y, dir.x)
	var a0 := Vector2(b.x, b.y)
	var spin: bool = b.warn >= 0.5
	var reach: float = L * (1.0 - pow(1.0 - clampf(b.t / 0.24, 0.0, 1.0), 3.0) if spin else 1.0)
	var amp := 0.0
	var al := 0.85
	var pluck := false
	if b.t < b.warn:
		var pl: float = minf(0.4, b.warn * 0.35)
		if spin: al = 0.5 + 0.35 * b.t / b.warn
		if spin and b.warn - b.t < pl: amp = 1.4 * (1.0 - (b.warn - b.t) / pl)
	else:
		var k2: float = clampf((b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
		amp = 4.5 * (1.0 - k2) * (1.0 - k2)
		al = 1.0 - k2 * k2
		pluck = true
	var hw: int = maxi(1, b.wave)
	var ph: float = sin(g.time * 64.0)
	var n: int = maxi(2, int(reach / 4.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var s: float = reach * i / n
		pts.append(a0 + dir * s + nrm * (amp * sin(PI * hw * s / L) * ph))
	var col: Color = b.col
	var core: Color = col.lerp(Color.WHITE, 0.6 if not pluck else 0.85)
	c.draw_polyline(pts, Color(col, 0.3 * al), 2.2, true)
	c.draw_polyline(pts, Color(core, al), 0.9, true)
	# 실을 타고 흐르는 빛 한 점 (예고 동안), 뿜어져 나오는 머리
	var glints: Array = []
	if not pluck:
		var sg: float = fmod(b.t * 230.0 + absf(b.x * 7.0 + b.y * 3.0), L + 80.0) - 40.0
		if sg > 0.0 and sg < reach: glints.append(a0 + dir * sg)
		if spin and b.t < 0.24: glints.append(a0 + dir * reach)
	for q in glints:
		c.draw_circle(q, 1.2, Color(1, 1, 1, 0.9), true, -1.0, true)
	# 금 매듭: 정상파의 마디 (튕겨도 움직이지 않는 자리)
	var knots: Array = []
	if b.wave >= 2:
		for j in range(1, b.wave):
			var s2: float = L * j / b.wave
			if s2 < reach: knots.append(a0 + dir * s2)
	var kc := Color("ffd86a")
	var kb: float = 1.0 if pluck or int(g.time * 14.0) % 2 == 0 else 0.75
	for q in knots:
		var r := 3.0
		c.draw_arc(q, 5.0, 0.0, TAU, 16, Color(kc, 0.45 * al * kb), 1.0, true)
		c.draw_colored_polygon(PackedVector2Array([q + dir * r, q + nrm * r, q - dir * r, q - nrm * r]), Color(kc, al * kb))
		c.draw_circle(q, 1.0, Color(1, 1, 1, al), true, -1.0, true)
	# 빛 번짐
	var gp := PackedVector2Array()
	for q in pts: gp.append(q + off)
	var gk: float = (0.32 if pluck else 0.2) * al
	var gc := Color(col.r * gk, col.g * gk, col.b * gk)
	var gq: Array = []
	for q in glints + knots: gq.append(q + off)
	glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(gp, gc, 4.0, true)
		for q in gq: c2.draw_circle(q, 3.5, Color(0.5, 0.42, 0.25), true, -1.0, true))

## 벽처럼 쓰는 넓은 광선: 덩굴(초록, 가시 마디) · 불벽(주황, 일렁임). 예고 동안은 가장자리에서 새싹·불씨가 돋는다
static func _wall(c: CanvasItem, g, b) -> void:
	var hw: float = b.width / 2.0
	var a := Vector2(b.x, b.y) + off
	c.draw_set_transform(a, b.ang, Vector2.ONE)
	var vine: bool = b.style == "vine"
	var base := Color("2f6a2a") if vine else Color("c8401a")
	var lite := Color("7fd06a") if vine else Color("ffb040")
	if b.style == "water":   # 물의 문 (수문 게): 짙은 물빛 벽에 물결이 흘러내린다
		base = Color("2a6a9a")
		lite = Color("8ae8ff")
	if b.style == "sun":   # 판결의 햇빛 (마이트): 반투명 금빛 벽. 넓게 내리꽂혀도 안쪽 탄이 비쳐 보인다
		base = Color("c8901e")
		lite = Color("fff0b0")
	if b.t < b.warn:
		var k: float = b.t / b.warn
		c.draw_rect(Rect2(0, -hw, b.len, b.width), Color(base, 0.07 + 0.08 * k))
		# 곧 솟을 벽의 결이 가운데서부터 차오른다
		var wp: Dictionary = g.A.fx["strip-" + (b.style if g.A.fx.has("strip-" + b.style) else "fire")]
		strip(c, wp, Vector2(b.x, b.y), b.ang, b.len, b.width * (0.35 + 0.6 * k), g.time * 12.0, Color(1, 1, 1, 0.10 + 0.22 * k), false, 0.6)
		c.draw_set_transform(a, b.ang, Vector2.ONE)
		if b.style == "water":   # 물의 문 예고: 문이 닫힐 테두리를 또렷하게
			for sd in [-1.0, 1.0]: c.draw_line(Vector2(0, sd * hw), Vector2(b.len, sd * hw), Color(lite, 0.45 + 0.45 * k), 1.0)
		var y := 6.0
		while y < b.len:
			var s1: float = 2.0 + 4.0 * k + sin(y * 0.3 + g.time * 6.0)
			for sd in [-1.0, 1.0]:
				c.draw_line(Vector2(y, sd * hw), Vector2(y + 2.0, sd * (hw - s1)), Color(lite, 0.5 + 0.5 * k), 1.0)
			y += 9.0
	else:
		var k2: float = clamp((b.t - b.warn) / 0.25, 0.0, 1.0) * clamp((b.warn + b.life - b.t) / 0.3, 0.0, 1.0)
		var w: float = g.beam_w(b)
		var wa := 0.92
		if b.style == "water":   # 물의 문은 처음부터 판정 폭 그대로 쾅 닫히고, 짙기만 오르내린다. 문 안쪽의 탄·기체가 비쳐 보이게 반투명
			wa = 0.55 * minf(1.0, k2 * 1.6)
		elif b.style == "sun":
			wa = 0.5 * minf(1.0, k2 * 1.6)
		var ws: Dictionary = g.A.fx["strip-" + (b.style if g.A.fx.has("strip-" + b.style) else "fire")]
		strip(c, ws, Vector2(b.x, b.y), b.ang, b.len, w, g.time * {"vine": 14.0, "fire": 70.0, "water": 150.0, "sun": 60.0}.get(b.style, 60.0), Color(1, 1, 1, wa), false, 0.6)
		halo(g, Vector2(b.x, b.y), b.ang, b.len, w * 1.3 + 14.0, lite, 0.16 if vine else 0.3)
	c.draw_set_transform(off, 0.0, Vector2.ONE)

static func _bullets(c: CanvasItem, g) -> void:
	var sv = g.app.get("save") if g.app != null else null
	var hl: bool = sv != null and bool(sv.d.display.get("outline", false))   # 설정: 탄 테두리 강조
	# 음양: 지금 스쳐 지나가는(같은 빛깔) 탄은 흐리게 그려 피할 탄이 또렷이 보이게 한다. 뒤집히기 전 예고 동안 도로 진해진다
	var pass_a := 1.0
	if g.polar != 0:
		pass_a = C.POLAR_PASS_A
		for b in g.beams:
			if not b.dead and b.style == "x-flip": pass_a = lerpf(C.POLAR_PASS_A, 1.0, clampf(b.t / maxf(b.warn * 0.7, 0.01), 0.0, 1.0))
	for b in g.bul:
		var d: Dictionary = b.b
		var t: Texture2D = d.tex
		var ang: float = (b.ang if d.rot else b.t * d.spin) if (d.rot or d.spin != 0.0) else 0.0
		var pos := Vector2(roundf(b.x), roundf(b.y)) + off
		c.draw_set_transform(pos, ang, Vector2.ONE)
		var half := Vector2(t.get_width() / 2.0, t.get_height() / 2.0)
		if ang == 0.0: half = half.round()
		if b.t < b.ghost:
			# 예고: 흐릿하게 (판정 없음). 켜지기 직전으로 갈수록 또렷해진다
			c.draw_texture(t, -half, Color(1, 1, 1, 0.18 + 0.3 * b.t / b.ghost))
			continue
		if pass_a < 0.99 and b.pol != 0 and b.pol == g.polar:
			c.draw_texture(t, -half, Color(1, 1, 1, pass_a))
			continue
		# 어두운 테두리: 밝은 배경(사막·용암 등)에서도 탄 윤곽이 보이게, 조금 크게 그린 검은 그림자를 먼저 깐다
		if hl:   # 밝은 테 → 어두운 테 → 탄: 어떤 배경에서도 윤곽이 또렷하다
			c.draw_set_transform(pos, ang, Vector2(C.BULLET_RIM + 0.35, C.BULLET_RIM + 0.35))
			c.draw_texture(t, -half, Color(1, 1, 1, 0.55))
		c.draw_set_transform(pos, ang, Vector2(C.BULLET_RIM, C.BULLET_RIM))
		c.draw_texture(t, -half, Color(0, 0, 0, 1.0 if hl else C.BULLET_RIM_A))
		c.draw_set_transform(pos, ang, Vector2.ONE)
		if b.blink > 0.0 and int(b.blink * 16.0) % 2 == 0: c.draw_texture(t, -half, Color(2.2, 2.2, 2.2))
		else: c.draw_texture(t, -half)
		# 음양 탄은 색에 더해 모양으로도 나눈다: 흰 탄은 바깥 고리, 검은 탄은 가운데 검은 점과 마름모 테
		if b.pol != 0 and hl:   # 탄 테두리 강조를 켰을 때만
			c.draw_set_transform(pos, 0.0, Vector2.ONE)
			var rr: float = maxf(half.x, half.y) + 1.5
			if b.pol > 0: c.draw_arc(Vector2.ZERO, rr, 0.0, TAU, 16, Color(1, 1, 1, 0.9), 1.0)
			else:
				c.draw_circle(Vector2.ZERO, maxf(1.5, rr * 0.35), Color(0.02, 0, 0.05))
				var dm := PackedVector2Array([Vector2(0, -rr), Vector2(rr, 0), Vector2(0, rr), Vector2(-rr, 0), Vector2(0, -rr)])
				c.draw_polyline(dm, Color(0.75, 0.45, 1.0, 0.9), 1.0)
		if d.glow: glow.append([d.glow, Rect2(Vector2.ZERO, d.glow.get_size()), Rect2(-half - Vector2(PAD, PAD), d.glow.get_size()), Transform2D(ang, pos), C.GLOW.bullet])
	c.draw_set_transform(off, 0.0, Vector2.ONE)

## 시간 정지: 잿빛 화면 위에 다시 그리는 것 — 화면을 두른 큰 시계판(초침이 똑딱 돈다), 시전자, 기체(색이 남는다)
## v 는 run.tstop_view()
static func tstop_post(c: CanvasItem, g, v: Dictionary) -> void:
	var cast = g._foe_by_id.get(g.tstop.get("caster", -1))
	var k: float = clampf(v.r / 560.0, 0.0, 1.0)
	# 플레이어가 건 시간 정지(엘리제 버스트, tstop.pc)는 캐릭터가 자기 시계판을 그린다
	if k > 0.05 and int(g.tstop.get("pc", -1)) < 0:
		var cp := Vector2(C.W / 2.0, C.H / 2.0)
		var R := 128.0
		var gold := Color("ffd89a")
		ring(c, cp, R, gold, 0.55 * k, 0.0, TAU, 1.5)
		ring(c, cp, R - 6.0, gold, 0.25 * k, 0.0, TAU, 1.0)
		for i in 60:
			var a: float = i * TAU / 60.0 - PI / 2.0
			var dir := Vector2(cos(a), sin(a))
			var ln: float = 8.0 if i % 5 == 0 else 3.0
			c.draw_line(cp + dir * (R - ln), cp + dir * R, Color(gold, (0.7 if i % 5 == 0 else 0.35) * k), 1.0)
		# 초침: 멈춰 있는 동안 한 칸씩 똑딱 (0.5초마다), 분침은 멈춰 있다
		var sec: float = floor(maxf(v.t - C.TSTOP.in, 0.0) * 2.0)
		var sa: float = -PI / 2.0 + sec * TAU / 60.0 * 5.0
		c.draw_line(cp, cp + Vector2(cos(sa), sin(sa)) * (R - 12.0), Color(1.0, 0.95, 0.85, 0.75 * k), 1.0)
		c.draw_line(cp, cp + Vector2(0, -1) * (R - 40.0), Color(gold, 0.55 * k), 2.0)
		c.draw_circle(cp, 3.0, Color(gold, 0.8 * k))
	if cast and not cast.dead: _foe(c, g, cast)
	# 시전자가 멈춘 시간에 둔 탄: 색 그대로, 반짝이며 (아직 맞지 않는다)
	for b in g.bul:
		if b.dead or not b.vivid: continue
		var t: Texture2D = b.b.tex
		var ang: float = b.ang if b.b.rot else 0.0
		var pos := Vector2(roundf(b.x), roundf(b.y)) + off
		c.draw_set_transform(pos, ang, Vector2.ONE)
		c.draw_texture(t, -Vector2(t.get_width(), t.get_height()) / 2.0, Color(1, 1, 1, 0.85 + 0.15 * sin(g.time * 14.0 + b.id)))
	c.draw_set_transform(off, 0.0, Vector2.ONE)
	for p in g.players: _player(c, g, p)
	for p in g.players: _hitbox(c, g, p)
