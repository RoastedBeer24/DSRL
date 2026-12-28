# 탄을 피하는 봇: 둘레 여덟 방향(과 제자리)을 0.3초 앞까지 내다보고 가장 덜 위험한 쪽으로 움직인다.
# 밸런스 측정(scripts/balance-sim.gd)과 도감의 패턴 미리보기가 같이 쓴다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Envs = preload("res://game/content/envs.gd")
# 캐릭터마다 사람이 할 법한 자리 (보스와의 세로 거리 dy, 좌우로 흔드는 폭 sway)
const STYLE := {"marin": {"dy": 125.0}, "saha": {"dy": 110.0}, "neji": {"sway": 30.0},
	"luka": {"dy": 115.0}, "page": {"dy": 125.0}, "tobi": {"sway": 40.0}, "asmo": {"dy": 170.0}}
const DIRS := [Vector2(1, 0), Vector2(0.70710678, 0.70710678), Vector2(0, 1), Vector2(-0.70710678, 0.70710678),
	Vector2(-1, 0), Vector2(-0.70710678, -0.70710678), Vector2(0, -1), Vector2(0.70710678, -0.70710678), Vector2.ZERO]
# 직전에 고른 방향 (기체 번호별). 좌우 두 자리가 똑같이 안전할 때 매 걸음 방향을 뒤집으며 제자리에서 떨지 않게 한다
static var PREV := {}

# 다음 0.3초 동안 기체가 그 방향으로 움직인다고 보고, 가까이 올 탄의 위험을 더한다
static func danger(g, pos: Vector2, hr: float) -> float:
	var d := 0.0
	for b in g.bul:
		if b.dead: continue
		var v: Vector2 = Vector2.from_angle(b.ang) * (0.0 if (b.halt > 0.0 and b.t >= b.halt) else b.sp)
		var bp: Vector2 = Vector2(b.x, b.y)
		var rel: Vector2 = bp - pos
		if rel.length() > 90.0: continue
		var rr: float = b.b.r + hr + 3.0
		for k in [0.0, 0.08, 0.16, 0.28]:
			var q: Vector2 = rel + v * k
			var dist: float = q.length()
			if dist < rr: d += 100.0 / (1.0 + k * 6.0)
			elif dist < rr + 10.0: d += 4.0
	for bm in g.beams:
		if bm.deny != "": continue   # 판정이 없는 구역(칙령·바람)은 위험이 아니다
		var dir: Vector2 = Vector2.from_angle(bm.ang)
		# 옆으로 움직이는 광선(다가오는 벽)은 조금 앞 자리를 보고, 토막 광선은 길이 밖(벽의 틈)을 안전하게 본다
		var rel2: Vector2 = pos - Vector2(bm.x + bm.vx * 0.15, bm.y)
		var along: float = rel2.dot(dir)
		var side: float = abs(rel2.cross(dir))
		if along > 0.0 and along < bm.len + hr + 4.0 and side < bm.width / 2.0 + hr + 6.0: d += 300.0 if bm.t > bm.warn - 0.35 else 40.0
		# 다가오는 벽: 0.9초 안에 닿을 토막 앞이면, 빠져나갈 수 있는 토막 끝(틈)에서 멀수록 위험하게 본다 (틈 쪽으로 미리 옮겨 가게)
		if bm.vx != 0.0 and bm.life > 0.0 and along > -4.0 and along < bm.len + 4.0:
			var nrm := Vector2(-dir.y, dir.x)
			var s: float = rel2.dot(nrm)
			var ds: float = -bm.vx * nrm.x
			if s * ds < 0.0 and abs(s) < abs(ds) * 0.9:
				var esc := 60.0
				var p0 := Vector2(bm.x, bm.y)
				for k2 in [0.0, bm.len]:
					var ep: Vector2 = p0 + dir * k2
					if ep.x > 8.0 and ep.x < C.W - 8.0 and ep.y > 20.0 and ep.y < C.H - 14.0: esc = min(esc, abs(along - k2))
				d += 60.0 + esc * 1.5
	return d + Envs.danger(g, pos, hr)

## 한 걸음의 조작. o: style(STYLE 의 한 칸), dash_farm(탄 사이로 적극 대시), burst(게이지가 차면 버스트, 기본 true)
static func decide(g, p, o := {}) -> Dictionary:
	var c := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}
	if p.dash_t > 0.0: return c
	var st: Dictionary = p.def.stats
	var hr: float = st.hit_r
	var tgt = g.boss if g.boss else g.nearest(p.x, p.y)
	# 캐릭터마다 사람이 할 법한 자리: 마린·루카는 사거리가 짧은 보조 무기를 쓰려고 보스에게 붙고, 페이지는 글자 덫이 닿게 다가가고,
	# 네지는 포탑을 깔려고, 토비는 기세를 올리려고 좌우로 움직이고, 아스모는 잉크 덩이(사거리 210)가 닿게 조금 다가간다
	var want := Vector2(tgt.x if tgt else C.W / 2.0, 400.0)
	var style: Dictionary = o.get("style", STYLE.get(p.def.id, {}))
	if tgt and style.has("dy"): want.y = clamp(tgt.y + style.dy, 200.0, 420.0)
	if style.has("sway"): want.x = clamp(want.x + style.sway * sin(g.time * 1.3), 12.0, C.W - 12.0)
	var best := 1e18
	var pick := Vector2.ZERO
	var pick_focus := false
	var here := danger(g, Vector2(p.x, p.y), hr)
	for f in [false, true]:
		var sp: float = st.focus_speed if f else st.speed
		for dv in DIRS:
			var np: Vector2 = Vector2(p.x, p.y) + dv * sp * 0.15
			np.x = clamp(np.x, 8.0, C.W - 8.0); np.y = clamp(np.y, 20.0, C.H - 14.0)
			var score: float = danger(g, np, hr) + np.distance_to(want) * 0.15 + (0.5 if f else 0.0)
			var prev: Vector2 = PREV.get(p.idx, Vector2.ZERO)
			if dv != Vector2.ZERO and dv.dot(prev) < -0.5: score += 6.0
			elif dv != Vector2.ZERO and dv.dot(prev) > 0.5: score -= 1.0   # 같은 위험이면 가던 쪽을 이어 간다 (대각선을 번갈아 고르며 맴돌지 않게)
			if score < best:
				best = score; pick = dv; pick_focus = f
	PREV[p.idx] = pick
	c.ax = pick.x; c.ay = pick.y; c.focus = pick_focus
	# 피할 곳이 없으면 대시 (위험이 가장 낮은 쪽으로)
	if best >= 100.0 and here >= 100.0 and p.dash_cd <= 0.0:
		var bd := Vector2.UP
		var bs := 1e18
		for dv in DIRS:
			if dv == Vector2.ZERO: continue
			var np: Vector2 = Vector2(p.x, p.y) + dv * C.DASH.dist
			if np.x < 8 or np.x > C.W - 8 or np.y < 20 or np.y > C.H - 14: continue
			var s2: float = danger(g, np, hr)
			if s2 < bs: bs = s2; bd = dv
		c.dash = true; c.dash_dir = bd
	# 적극적인 대시: 지나가는 길에 탄이 둘 이상 있고 내릴 자리가 안전하면 뚫고 지나간다
	if o.get("dash_farm", false) and not c.dash and p.dash_cd <= 0.0 and g.boss:
		var bd2 := Vector2.ZERO
		var bn := 1
		for dv in DIRS:
			if dv == Vector2.ZERO: continue
			var a0 := Vector2(p.x, p.y)
			var a1: Vector2 = a0 + dv * C.DASH.dist
			if a1.x < 8 or a1.x > C.W - 8 or a1.y < 120 or a1.y > C.H - 14: continue
			if danger(g, a1, hr) >= 100.0: continue
			var n := 0
			for b in g.bul:
				if b.dead: continue
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.y), a0, a1)
				if q.distance_to(Vector2(b.x, b.y)) < b.b.r + C.DODGE.r: n += 1
			if n > bn: bn = n; bd2 = dv
		if bd2 != Vector2.ZERO: c.dash = true; c.dash_dir = bd2
	if o.get("burst", true) and p.gauge >= 100.0 and g.boss and g.boss.state == "fight": c.burst = true
	return c
