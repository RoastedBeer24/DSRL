# 페이지 — 책벌레 요정. 별의 도서관 서가 사이에 사는 수줍은 요정 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 깃펜이 적을 따라간다. 쓰는 동안 앞에 '글자 덫'을 하나씩 써 두는데, 덫은 천천히 떠올라 닿는 적에게 터진다.
# 저속 중에는 덫이 그 자리에 머물러, 길목에 깔아 둘 수 있다.
# 이펙트: fx/dsrl/page-quill.js, page-glyph.js, page-blink.js (pixelfx → assets/fx/). 책 폭풍의 종이는 코드로 그린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const INK := Color("a08aff")
const PAPER := Color("f4e8c8")

var id := "page"
var name := "페이지"
var title := "책벌레 요정"
var asset := "page"
var color := Color("e8c890")
var unlock := true          # 차원석으로 해금
# 깃펜 한 자루의 피해 (한 번에 2·3·4자루일 때). 글자 덫: 쓰는 간격, 터질 때 피해, 남는 시간 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const QUILL := [4.4, 3.5, 3.0]
const QUILL_GAP := 0.135
const GLYPH_GAP := 0.7
const GLYPH_DMG := 11.0
const GLYPH_LIFE := 3.2
# 대시: 반짝이는 빛과 함께 순간이동. 출발점과 도착점에 반짝임 (page-blink)
var dash := {"kind": "teleport"}
var stats := {"speed": 150.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"끝, 끝났어요…? 이 이야기, 꼭 적어 둘게요.\"", "lose": "\"죄, 죄송해요… 다음 장에서는 더 잘할게요…\""}
var info := {
	"world": "별의 도서관 하늘",
	"intro": "별의 도서관 서가 사이에서 사는 책벌레 요정. 수줍음이 많아 말끝을 흐리지만 책 이야기만 나오면 말이 많아진다. 금서를 펼친 사서 아스트레아를 말리러 나섰다.",
	"trait": "깃펜으로 멀리서 맞히고, 앞에 글자 덫을 써 둔다. 적에게 다가가 덫을 깔수록 세다.",
	"skills": [
		["메인 샷", "깃펜. 쉬지 않고 날아가 가까운 적을 따라간다."],
		["서브웨폰", "글자 덫. 앞에 글자를 써 두면 천천히 떠오르다 닿은 적에게 터진다. 저속 중에 쓴 글자는 그 자리에 머문다."],
		["버스트", "책 폭풍. 책장이 페이지를 감싸고 휘몰아쳐 둘레의 탄을 지우고 적을 벤다. 끝나면 깃펜이 사방으로 흩어진다."],
		["대시", "별빛 순간이동. 반짝이는 빛과 함께 그 자리에서 사라져 조금 떨어진 곳에 나타난다. 사라진 동안 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "quill", "branch": "깃펜", "name": "깃펜 하나 더", "max": 2,
			"desc": func(lv): return "한 번에 깃펜 %d자루. 한 자루의 피해는 조금 줄어든다." % (2 + lv)},
		{"id": "nib", "branch": "깃펜", "name": "날카로운 펜촉", "max": 3,
			"desc": func(lv): return "깃펜 피해 +%d%%." % (25 * lv)},
		{"id": "ink", "branch": "깃펜", "name": "번지는 잉크", "max": 2,
			"desc": func(lv): return "깃펜이 맞으면 잉크가 번져 주변 적에게 피해 %d." % (3 * lv)},
		{"id": "rate", "branch": "글자 덫", "name": "빠른 필기", "max": 2,
			"desc": func(lv): return "글자 덫을 %d%% 더 자주 쓴다." % (20 * lv)},
		{"id": "bold", "branch": "글자 덫", "name": "굵은 글씨", "max": 2,
			"desc": func(lv): return "글자 덫 피해 +%d%%, 터지는 범위 +%d." % [30 * lv, 6 * lv]},
		{"id": "long", "branch": "글자 덫", "name": "마르지 않는 잉크", "max": 2,
			"desc": func(lv): return "글자 덫이 %.1f초 동안 남는다." % (GLYPH_LIFE + 1.4 * lv)},
		{"id": "bang", "branch": "글자 덫", "name": "느낌표", "max": 2,
			"desc": func(lv): return "글자 덫이 터지면 깃펜 %d자루가 튀어나가 적을 쫓는다." % (2 * lv)},
		{"id": "mark", "branch": "스침", "name": "책갈피", "max": 2,
			"desc": func(lv): return "탄에 스치면 그 자리에 글자 덫을 쓴다 (%.1f초에 한 번까지)." % (1.6 - 0.5 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "tome", "branch": "버스트", "name": "두꺼운 책", "max": 1,
			"desc": func(_lv): return "책 폭풍이 1.5초 더 이어지고 더 넓게 휘몰아친다."},
		{"id": "flip", "branch": "대시", "name": "책장 넘기기", "max": 2,
			"desc": func(lv): return "순간이동한 길에 글자 덫 %d개를 남긴다." % (1 + lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "glyph_cd": 0.3, "mark_cd": 0.0, "n": 0, "glyphs": [], "storm": 0.0, "storm_len": 0.0, "spin": 0.0, "arrived": false}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_quill = func(c, s): D.fx_rot(c, fxs["page-quill"], D.loop_frame(g, fxs["page-quill"], s.seed), s.ang, s.x, s.y)
	k.quill_hit = func(s, e):
		if p.up.ink <= 0: return
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < 22.0 + f.r: g.hurt(f, 3.0 * p.up.ink, p.idx)
	# 책갈피: 탄에 스치면 그 자리에 덫
	g.on("graze", func(q, _b):
		if q != p or p.up.mark <= 0 or k.mark_cd > 0.0: return
		k.mark_cd = 1.6 - 0.5 * p.up.mark
		_glyph(g, p, p.x, p.y - 12.0, true))

func _quill(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var n: int = 2 + p.up.quill
	var s := {"x": x, "y": y, "ang": ang, "sp": 430.0, "dmg": QUILL[n - 2] * (1.0 + 0.25 * p.up.nib), "r": 4.0, "turn": 3.4, "range": 300.0,
		"seed": k.n % 6, "owner": p.idx, "draw": k.draw_quill, "on_hit": k.quill_hit}
	s.merge(o, true)
	return s

## 글자 덫을 쓴다. still 이면 떠오르지 않고 그 자리에 머문다.
func _glyph(_g, p, x: float, y: float, still: bool) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	k.glyphs.append({"x": x, "y": y, "t": 0.0, "life": GLYPH_LIFE + 1.4 * p.up.long, "vy": 0.0 if still else -40.0, "seed": k.n % 16, "pop": -1.0})
	if k.glyphs.size() > 14: k.glyphs.pop_front()

func _pop(g, p, gl: Dictionary) -> void:
	var k: Dictionary = p.kit
	gl.pop = 0.0
	var rr: float = 16.0 + 6.0 * p.up.bold
	var dmg: float = GLYPH_DMG * (1.0 + 0.3 * p.up.bold)
	for e in g.foes:
		if not e.dead and Vector2(e.x - gl.x, e.y - gl.y).length() < rr + e.r: g.hurt(e, dmg, p.idx)
	if g.fx.size() < 60: g.add_fx("talisman-hit", gl.x, gl.y)
	for i in 2 * p.up.bang:
		g.add_shot(_quill(g, p, gl.x, gl.y, UP + (i - (2 * p.up.bang - 1) / 2.0) * 0.7, {"dmg": 3.5, "turn": 7.0, "range": 360.0, "life": 1.6}))

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.mark_cd = max(0.0, k.mark_cd - dt)
	# 메인 샷: 깃펜
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += QUILL_GAP
		var n: int = 2 + p.up.quill
		for i in n:
			var o: float = i - (n - 1) / 2.0
			g.add_shot(_quill(g, p, p.x + o * 6.0, p.y - 14.0, UP + o * (0.04 if p.focus_in else 0.14)))
	# 서브웨폰: 글자 덫을 앞에 써 둔다
	k.glyph_cd -= dt
	if not p.firing: k.glyph_cd = max(k.glyph_cd, 0.0)
	elif k.glyph_cd <= 0.0:
		k.glyph_cd += GLYPH_GAP / (1.0 + 0.2 * p.up.rate)
		_glyph(g, p, p.x, p.y - 30.0, p.focus_in)
	# 덫: 떠오르다(저속 중에 쓴 것은 머문다) 닿은 적에게 터진다
	for gl in k.glyphs:
		if gl.pop >= 0.0:
			gl.pop += dt
			continue
		gl.t += dt
		gl.y += gl.vy * dt
		gl.vy *= 1.0 - 0.2 * dt
		# 떠오르는 덫은 가까운 적 쪽으로 조금씩 옆걸음한다
		if gl.vy != 0.0:
			var tgt = g.nearest(gl.x, gl.y, 150.0)
			if tgt: gl.x = move_toward(gl.x, tgt.x, 26.0 * dt)
		for e in g.foes:
			if not e.dead and Vector2(e.x - gl.x, e.y - gl.y).length() < e.r + 8.0:
				_pop(g, p, gl)
				break
	k.glyphs = k.glyphs.filter(func(gl): return (gl.pop < 0.0 and gl.t < gl.life and gl.y > -12.0) or (gl.pop >= 0.0 and gl.pop < 0.2))
	# 버스트: 책 폭풍. 둘레를 휘도는 책장이 탄을 지우고 적을 벤다
	if k.storm > 0.0:
		k.storm -= dt
		k.spin += dt * 7.0
		var R: float = _storm_r(p)
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < R + 8.0: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - p.x, e.y - p.y).length() < R + 10.0 + e.r: g.hurt(e, 220.0 * dt, p.idx)
		if k.storm <= 0.0:
			# 끝: 책장이 깃펜이 되어 사방으로 흩어진다
			for i in 16:
				g.add_shot(_quill(g, p, p.x + cos(TAU * i / 16.0) * R, p.y + sin(TAU * i / 16.0) * R, TAU * i / 16.0,
					{"dmg": 14.0, "turn": 6.0, "range": 400.0, "life": 2.0}))

func _storm_r(p) -> float:
	var k: Dictionary = p.kit
	var age: float = k.storm_len - k.storm
	var full: float = 92.0 + 22.0 * p.up.tome
	return lerp(18.0, full, clamp(age / 0.6, 0.0, 1.0))

## 버스트: 책 폭풍. 책장이 페이지를 둘러싸고 휘몰아친다. 끝나면 깃펜이 사방으로 흩어진다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.3
	k.storm_len = 2.6 + 1.5 * p.up.tome
	k.storm = k.storm_len

## 대시: 별빛 순간이동. 떠나는 자리에 반짝임 (도착점의 반짝임은 나타나는 순간 dash_tick 에서)
func on_dash(g, p) -> void:
	p.kit.arrived = false
	g.add_fx("page-blink", p.dash_from.x, p.dash_from.y)
	if p.up.flip <= 0: return
	var n: int = 1 + p.up.flip
	for i in n:
		var q: Vector2 = p.dash_from.lerp(p.dash_to, (i + 0.5) / n)
		_glyph(g, p, q.x, q.y, true)

## 순간이동 중: 절반이 지나 도착점에 나타나는 순간 반짝인다 (run.gd 의 teleport 와 같은 시점)
func dash_tick(g, p, k: float) -> void:
	if k >= 0.5 and not p.kit.arrived:
		p.kit.arrived = true
		g.add_fx("page-blink", p.dash_to.x, p.dash_to.y)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 사라진 동안: 출발점에서 도착점으로 별빛 줄기가 스친다
	if p.dash_t > 0.0 and not k.arrived:
		var dk: float = g.dash_k(p) * 2.0
		var head: Vector2 = p.dash_from.lerp(p.dash_to, clamp(dk, 0.0, 1.0))
		var tail: Vector2 = p.dash_from.lerp(p.dash_to, clamp(dk - 0.5, 0.0, 1.0))
		D.streak(c, tail, head, INK, 0.8, 1.5)
		D.dot(c, Rect2(head.x - 1.0, head.y - 1.0, 2.0, 2.0), Color("ffe9a0"), 0.6)
	var gf: Dictionary = g.A.fx["page-glyph"]
	for gl in k.glyphs:
		if gl.pop >= 0.0:
			# 터짐: 글자가 번쩍 커지며 사라진다
			var a: float = gl.pop / 0.2
			D.fx_frame(c, gf, D.loop_frame(g, gf, gl.seed), gl.x, gl.y, 1.0 + a, Color(1.6, 1.5, 1.2, 1.0 - a))
			continue
		var left: float = gl.life - gl.t
		var fade: float = clamp(gl.t * 6.0, 0.0, 1.0) * clamp(left * 2.0, 0.0, 1.0)
		D.fx_frame(c, gf, D.loop_frame(g, gf, gl.seed), gl.x, gl.y, 1.0, Color(1, 1, 1, fade))
	# 책 폭풍: 둘레를 휘도는 책장 (두 겹, 안쪽은 반대로 돈다)
	if k.storm > 0.0:
		var R: float = _storm_r(p)
		var a0: float = clamp(k.storm * 3.0, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y), R, INK, 0.5 * a0, 0.0, TAU, 1.0)
		for layer in 2:
			var rr: float = R * (1.0 if layer == 0 else 0.62)
			var cnt: int = 14 if layer == 0 else 9
			for i in cnt:
				var a: float = (k.spin if layer == 0 else -k.spin * 1.3) + TAU * i / cnt
				var q := Vector2(p.x + cos(a) * rr, p.y + sin(a) * rr * 0.9)
				# 지나온 자리에 옅은 빛줄기, 그 위에 펄럭이는 책장
				var dir: float = 1.0 if layer == 0 else -1.3
				var back := Vector2(p.x + cos(a - 0.35 * dir) * rr, p.y + sin(a - 0.35 * dir) * rr * 0.9)
				D.streak(c, back, q, INK, 0.55 * a0, 1.0)
				var flap: float = sin(g.time * 14.0 + i) * 0.5 + 0.5
				c.draw_set_transform(q + D.off, a + PI / 2.0, Vector2(1.0, 0.45 + 0.55 * flap))
				c.draw_rect(Rect2(-5, -3.5, 10, 7), Color(INK.darkened(0.4), a0))
				c.draw_rect(Rect2(-4, -2.5, 8, 5), Color(PAPER, a0))
				c.draw_line(Vector2(-3, -1), Vector2(3, -1), Color(INK, 0.8 * a0), 1.0)
				c.draw_line(Vector2(-3, 1), Vector2(2, 1), Color(INK, 0.8 * a0), 1.0)
				c.draw_set_transform(D.off, 0.0, Vector2.ONE)
