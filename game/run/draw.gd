# 전장 그리기 도구와 그리기 순서. c 는 게임 화면 CanvasItem.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

## 이펙트 시트의 한 프레임을 (x, y)에 중심(피벗)을 맞춰 그린다.
static func fx_frame(c: CanvasItem, s: Dictionary, frame: int, x: float, y: float, scale := 1.0, mod := Color.WHITE) -> void:
	var r: Rect2 = s.frames[clampi(frame, 0, s.n - 1)]
	var pv: Vector2 = s.pivot * scale
	c.draw_texture_rect_region(s.tex, Rect2(roundf(x - pv.x), roundf(y - pv.y), r.size.x * scale, r.size.y * scale), r, mod)

## 오른쪽을 보는 프레임을 ang 방향으로 돌려 그린다 (탄 이펙트용).
static func fx_rot(c: CanvasItem, s: Dictionary, frame: int, ang: float, x: float, y: float, mod := Color.WHITE) -> void:
	var r: Rect2 = s.frames[clampi(frame, 0, s.n - 1)]
	c.draw_set_transform(Vector2(x, y), ang, Vector2.ONE)
	c.draw_texture_rect_region(s.tex, Rect2(-s.pivot, r.size), r, mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func loop_frame(g, s: Dictionary, off := 0) -> int:
	return (int(g.time * s.fps) + off) % s.n

## 전장 전체. 적 탄을 맨 위에 그려 항상 보이게 한다.
static func field(c: CanvasItem, g) -> void:
	_foes(c, g)
	for s in g.shots: s.draw.call(c, s)
	for p in g.players: _player(c, g, p)
	for f in g.fx: fx_frame(c, f.s, int(f.t * f.s.fps), f.x, f.y)
	_beams(c, g)
	_bullets(c, g)
	for p in g.players: _hitbox(c, g, p)

static func _foes(c: CanvasItem, g) -> void:
	for e in g.foes:
		if not e.boss:
			var s: Dictionary = g.A.enemies[e.def.spr]
			var t: Texture2D = s.white if e.flash > 0.0 else s.tex
			c.draw_texture(t, Vector2(roundf(e.x - t.get_width() / 2.0), roundf(e.y - t.get_height() / 2.0)))
			continue
		var B: Dictionary = g.A.bosses[e.def.id].sheet
		var m: Dictionary = B.meta
		var fw: float = m.frame[0]
		var fh: float = m.frame[1]
		var an: Dictionary = m.animations.get(e.anim, m.animations.idle)
		var fr: int = an.frames[int(e.anim_t * an.fps) % an.frames.size()]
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
			c.draw_arc(Vector2(e.x, e.y), rr, 0, TAU, 28, Color(col.r, col.g, col.b, 0.9), 1.0)
			c.draw_arc(Vector2(e.x, e.y), rr + 4.0, g.time * 2.0, g.time * 2.0 + PI * 1.2, 16, Color(1, 1, 1, 0.7), 1.0)
			if e.state == "shift":
				# 기운이 모여드는 선
				for i in 10:
					var a: float = i * TAU / 10.0 + g.time * 0.7
					var d0: float = lerp(90.0, rr, fmod(k2 * 3.0 + i * 0.37, 1.0))
					c.draw_line(Vector2(e.x + cos(a) * d0, e.y + sin(a) * d0), Vector2(e.x + cos(a) * (d0 + 7.0), e.y + sin(a) * (d0 + 7.0)), Color(col.r, col.g, col.b, 0.8), 1.0)
		var dst := Rect2(roundf(e.x - fw / 2.0), roundf(e.y - fh / 2.0 + oy), fw, fh)
		c.draw_texture_rect_region(B.tex, dst, Rect2(fr * fw, 0, fw, fh), mod)
		# 맞는 동안에는 하얗게 물든다 (완전히 하얘지면 그림이 안 보여서 반쯤만)
		if e.flash > 0.0 and e.state == "fight": c.draw_texture_rect_region(B.white, dst, Rect2(fr * fw, 0, fw, fh), Color(1, 1, 1, 0.4))

static func _player(c: CanvasItem, g, p) -> void:
	if p.gone or g.dead: return
	var sheet: Dictionary = g.A.chars[p.def.id].sheet
	var tint := Color.WHITE if p.idx == 0 else Color(0.82, 0.92, 1.0)
	var fr: int = g.player_frame(p)
	var src := Rect2(fr * C.SPRITE_W, 0, C.SPRITE_W, C.SPRITE_H)
	if g.players.size() > 1:
		# 코옵: 발밑 표시로 누가 누구인지 구분한다
		var pc: Color = C.P_COLORS[p.idx]
		c.draw_arc(Vector2(p.x, p.y + 4.0), 11.0, 0, TAU, 20, Color(pc.r, pc.g, pc.b, 0.55 if p.local else 0.3), 1.0)
	p.def.draw_under(c, g, p)
	# 대시 잔상
	for i in p.trail.size():
		var q: Vector2 = p.trail[i]
		c.draw_texture_rect_region(sheet.tex, Rect2(roundf(q.x - C.SPRITE_W / 2.0), roundf(q.y - C.SPRITE_H / 2.0), C.SPRITE_W, C.SPRITE_H), src, Color(0.7, 0.85, 1.0, 0.5 - i * 0.07))
	if p.dash_t > 0.0 or p.inv <= 0.0 or int(g.time * 15.0) % 2 == 1:
		var m := tint
		if p.dash_t > 0.0: m = Color(0.8, 0.95, 1.0, 0.85)
		c.draw_texture_rect_region(sheet.tex, Rect2(roundf(p.x - C.SPRITE_W / 2.0), roundf(p.y - C.SPRITE_H / 2.0), C.SPRITE_W, C.SPRITE_H), src, m)

## 판정점. 저속 이동 중에만 보이고, 탄 위에 그린다.
static func _hitbox(c: CanvasItem, g, p) -> void:
	if p.gone or g.dead or p.focus <= 0.3 or not p.local: return
	var x := roundf(p.x)
	var y := roundf(p.y)
	c.draw_rect(Rect2(x - 2, y - 3, 4, 6), Color("e0344a"))
	c.draw_rect(Rect2(x - 3, y - 2, 6, 4), Color("e0344a"))
	c.draw_rect(Rect2(x - 1, y - 2, 2, 4), Color.WHITE)
	c.draw_rect(Rect2(x - 2, y - 1, 4, 2), Color.WHITE)

static func _beams(c: CanvasItem, g) -> void:
	for b in g.beams:
		var a := Vector2(b.x, b.y)
		var e: Vector2 = a + Vector2(cos(b.ang), sin(b.ang)) * 700.0
		if b.t < b.warn:
			# 예고: 광선이 실제로 지나갈 폭만큼의 띠. 발사가 가까울수록 진해지고 빨리 깜빡이며,
			# 바깥에서 좁혀 오는 선이 띠에 닿는 순간 발사된다.
			var k: float = b.t / b.warn
			var hw: float = b.width / 2.0
			var pulse: float = 0.5 + 0.5 * sin(b.t * (10.0 + k * 34.0))
			var col := Color(b.col.r, b.col.g, b.col.b)
			c.draw_set_transform(a, b.ang, Vector2.ONE)
			c.draw_rect(Rect2(0, -hw, 700, b.width), Color(col, 0.12 + 0.2 * k + 0.1 * pulse))
			var edge := Color(col.lerp(Color.WHITE, 0.35), 0.6 + 0.4 * k)
			c.draw_rect(Rect2(0, -hw - 1, 700, 1), edge)
			c.draw_rect(Rect2(0, hw, 700, 1), edge)
			var gap: float = hw + 1.0 + (1.0 - k) * (hw * 1.5 + 6.0)
			var closing := Color(col, 0.35 + 0.3 * k)
			c.draw_rect(Rect2(0, -gap - 1, 700, 1), closing)
			c.draw_rect(Rect2(0, gap, 700, 1), closing)
			# 가운데 점선: 쏘는 방향으로 흐른다
			var off: float = fmod(b.t * 90.0, 12.0)
			var d: float = off - 12.0
			while d < 700.0:
				c.draw_rect(Rect2(max(d, 0.0), -0.5, 6.0 + min(d, 0.0), 1), Color(1, 1, 1, 0.55 + 0.4 * pulse))
				d += 12.0
			if b.warn - b.t < 0.1: c.draw_rect(Rect2(0, -hw, 700, b.width), Color(1, 1, 1, 0.45))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var k2: float = (b.t - b.warn) / b.life
			var w: float = b.width * (1.0 - k2 * k2 * 0.7)
			c.draw_line(a, e, Color(b.col.r, b.col.g, b.col.b, 0.85), w)
			c.draw_line(a, e, Color.WHITE, max(1.0, w - 4.0))

static func _bullets(c: CanvasItem, g) -> void:
	for b in g.bul:
		var d: Dictionary = b.b
		var t: Texture2D = d.tex
		if d.rot or d.spin != 0.0:
			c.draw_set_transform(Vector2(roundf(b.x), roundf(b.y)), b.ang if d.rot else b.t * d.spin, Vector2.ONE)
			c.draw_texture(t, Vector2(-t.get_width() / 2.0, -t.get_height() / 2.0))
		else:
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c.draw_texture(t, Vector2(roundf(b.x - t.get_width() / 2.0), roundf(b.y - t.get_height() / 2.0)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
