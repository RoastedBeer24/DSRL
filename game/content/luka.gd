# 루카 — 용기사 견습. 덜렁대지만 용감하다. 어깨 위 새끼 용과 함께 다닌다 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 새끼 용이 쉬지 않고 유도 불꽃을 뱉는다. 루카는 앞을 창으로 찌르는데, 가까울수록 세고 창이 맞으면 용이 신이 나서 더 빨리 뱉는다.
# 이펙트: fx/dsrl/luka-flame.js, luka-drake.js (pixelfx → assets/fx/). 창 찌르기는 셀레스의 찌르기 시트를 돌려 쓴다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const STEEL := Color("bfe0ff")
const FLAME := Color("ffa030")

var id := "luka"
var name := "루카"
var title := "용기사 견습"
var asset := "luka"
var color := Color("6ab8ff")
var unlock := true          # 차원석으로 해금
# 용의 불꽃: 간격과 한 발의 피해. 창: 간격, 피해, 닿는 거리 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const FLAME_GAP := 0.1
const FLAME_DMG := 6.5
const SPEAR_GAP := 0.5
const SPEAR_DMG := 6.0
const SPEAR_REACH := 96.0
# 대시: 창을 앞세우고 돌진한다. 창끝은 도착점 너머 LANCE_AHEAD 까지 뻗는다.
# 지나는 길과 창끝에 닿은 적마다 한 번씩 LANCE_DMG (대시 한 번에 기본 공격 약 1초치, 임시값)
const LANCE_DMG := 44.0
const LANCE_AHEAD := 34.0
const LANCE_W := 7.0          # 창 판정의 반폭
var dash := {"kind": "charge"}
# 창이 맞으면 잠시 용이 신난다: 불꽃 간격이 줄어드는 정도와 시간
const EXCITE := 0.15
const EXCITE_T := 0.8
# 용이 떠 있는 자리 (루카 기준, 오른쪽 어깨 위)
const PERCH := Vector2(12.0, -16.0)
var stats := {"speed": 154.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"이겼다! 봤지, 불씨야? 우리 진짜 용기사 같았어!\"", "lose": "\"아야야… 넘어진 건 아니야! 잠깐 쉬는 거야!\""}
var info := {
	"world": "용암 용의 둥지 하늘",
	"intro": "용기사 견습생. 덜렁대고 자주 넘어지지만 겁은 없다. 어깨 위의 새끼 용 '불씨'와 함께, 용왕의 딸 이그나를 만나러 용의 둥지로 날아들었다.",
	"trait": "새끼 용이 멀리서 쏘고, 루카는 가까이서 찌른다. 창이 맞을 때마다 용이 신이 나서 더 빨리 쏜다.",
	"skills": [
		["메인 샷", "새끼 용의 불꽃. 어깨 위의 용이 쉬지 않고 불꽃을 뱉어 적을 따라간다."],
		["서브웨폰", "창 찌르기. 앞을 길게 찌른다. 가까운 적일수록 큰 피해를 주고, 맞히면 용이 잠시 더 빨리 쏜다."],
		["버스트", "커진 용의 화염. 용이 커다랗게 자라 앞으로 화염을 내뿜는다. 화염 안의 탄을 지우고 적을 태운다."],
		["대시", "돌진 찌르기. 창을 앞세우고 짧게 돌진한다. 지나는 길과 그 앞까지 뻗은 창끝에 닿은 적을 꿰뚫는다. 돌진 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "twin", "branch": "새끼 용", "name": "불꽃 한 줄기 더", "max": 2,
			"desc": func(lv): return "용이 한 번에 불꽃 %d발을 뱉는다. 한 발의 피해는 조금 줄어든다." % (1 + lv)},
		{"id": "hot", "branch": "새끼 용", "name": "뜨거운 숨", "max": 3,
			"desc": func(lv): return "용의 불꽃 피해 +%d%%." % (20 * lv)},
		{"id": "eye", "branch": "새끼 용", "name": "용의 눈", "max": 1,
			"desc": func(_lv): return "불꽃이 크게 꺾이며 쫓아가고, 더 멀리서도 적을 찾는다."},
		{"id": "burn", "branch": "새끼 용", "name": "불붙이기", "max": 2,
			"desc": func(lv): return "불꽃에 맞은 적이 2초 동안 타며 초당 %d 피해를 입는다." % (6 * lv)},
		{"id": "reach", "branch": "창", "name": "긴 창", "max": 2,
			"desc": func(lv): return "창이 %d%% 더 멀리 닿는다." % (25 * lv)},
		{"id": "heavy", "branch": "창", "name": "무거운 창", "max": 2,
			"desc": func(lv): return "창 피해 +%d%%." % (20 * lv)},
		{"id": "quick", "branch": "창", "name": "연속 찌르기", "max": 2,
			"desc": func(lv): return "창을 %d%% 더 자주 찌른다." % (15 * lv)},
		{"id": "bond", "branch": "창", "name": "한 몸", "max": 2,
			"desc": func(lv): return "창이 맞으면 용이 %.1f초 동안 %d%% 더 빨리 쏜다." % [EXCITE_T + 0.6 * lv, int((EXCITE + 0.05 * lv) * 100)]},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "roar", "branch": "버스트", "name": "용왕의 숨결", "max": 1,
			"desc": func(_lv): return "화염이 1.2초 더 길고 더 넓게 퍼진다."},
		{"id": "lance", "branch": "대시", "name": "돌격", "max": 2,
			"desc": func(lv): return "돌진 찌르기 피해 +%d%%." % (40 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "spear_cd": 0.2, "n": 0, "excite": 0.0, "burns": {}, "breath": 0.0, "puff_cd": 0.0, "thrust": 0.0, "tip": 0.0, "grow": 0.0, "lanced": {}, "lance_fx": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_flame = func(c, s): D.fx_rot(c, fxs["luka-flame"], D.loop_frame(g, fxs["luka-flame"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_none = func(_c, _s): pass
	# 불꽃 명중: 불붙이기
	k.flame_hit = func(_s, e):
		if p.up.burn > 0: k.burns[e.id] = {"e": e, "t": 2.0}
	# 창 명중: 가까울수록 세고, 맞으면 용이 신난다
	k.spear_hit = func(s, _e):
		var dist: float = Vector2(s.x - s.x0, s.y - s.y0).length()
		var reach: float = SPEAR_REACH * (1.0 + 0.25 * p.up.reach)
		s.dmg = s.base * lerp(1.7, 0.6, clamp(dist / reach, 0.0, 1.0))
		k.excite = EXCITE_T + 0.6 * p.up.bond
		if g.fx.size() < 60: g.add_fx("hit", s.x, s.y)

func _perch(g, p) -> Vector2:
	return Vector2(p.x + PERCH.x, p.y + PERCH.y + sin(g.time * 5.0) * 1.5)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.excite = max(0.0, k.excite - dt)
	k.thrust = max(0.0, k.thrust - dt)
	k.lance_fx = max(0.0, k.lance_fx - dt)
	k.grow = move_toward(k.grow, 1.0 if k.breath > 0.0 else 0.0, dt * 4.0)
	var dr: Vector2 = _perch(g, p)
	# 메인 샷: 새끼 용의 불꽃. 대시 중과 화염을 뿜는 동안은 쉰다
	var fast: float = 1.0 + ((EXCITE + 0.05 * p.up.bond) if k.excite > 0.0 else 0.0)
	k.fire_cd -= dt * fast
	if k.breath > 0.0 or not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += FLAME_GAP
		var n: int = 1 + p.up.twin
		var dmg: float = FLAME_DMG * [1.0, 0.62, 0.45][n - 1] * (1.0 + 0.2 * p.up.hot)
		for i in n:
			k.n += 1
			var o: float = i - (n - 1) / 2.0
			g.add_shot({"x": dr.x, "y": dr.y - 6.0, "ang": UP + o * 0.22, "sp": 420.0, "dmg": dmg, "r": 4.0,
				"turn": 6.0 if p.up.eye > 0 else 3.2, "range": 420.0 if p.up.eye > 0 else 300.0,
				"seed": k.n % 5, "owner": p.idx, "draw": k.draw_flame, "on_hit": k.flame_hit})
	# 서브웨폰: 창 찌르기. 빠르게 뻗었다 사라지는 꿰뚫는 판정
	k.spear_cd -= dt
	if not p.firing: k.spear_cd = max(k.spear_cd, 0.0)
	elif k.spear_cd <= 0.0:
		k.spear_cd += SPEAR_GAP / (1.0 + 0.15 * p.up.quick)
		var reach: float = SPEAR_REACH * (1.0 + 0.25 * p.up.reach)
		var base: float = SPEAR_DMG * (1.0 + 0.2 * p.up.heavy)
		g.add_shot({"x": p.x - 3.0, "y": p.y - 16.0, "x0": p.x - 3.0, "y0": p.y - 16.0, "ang": UP, "sp": 900.0, "life": reach / 900.0,
			"dmg": base, "base": base, "r": 6.0, "pen": 99, "owner": p.idx, "draw": k.draw_none, "on_hit": k.spear_hit})
		k.thrust = 0.14
		k.tip = reach
	# 불붙이기
	for id_ in k.burns.keys():
		var b: Dictionary = k.burns[id_]
		b.t -= dt
		if b.t <= 0.0 or b.e.dead: k.burns.erase(id_)
		else: g.hurt(b.e, 6.0 * p.up.burn * dt, p.idx)
	# 버스트: 커진 용의 화염. 용 앞의 부채꼴 안에서 탄을 지우고 적을 태운다
	if k.breath > 0.0:
		k.breath -= dt
		var half: float = 0.34 + 0.12 * p.up.roar
		var reach2: float = 300.0
		for b in g.bul:
			if b.dead: continue
			var rel := Vector2(b.x - dr.x, b.y - dr.y)
			if rel.length() < reach2 and abs(angle_difference(UP, rel.angle())) < half + 0.1: g.block_bullet(b)
		for e in g.foes:
			if e.dead: continue
			var rel2 := Vector2(e.x - dr.x, e.y - dr.y)
			if rel2.length() < reach2 + e.r and abs(angle_difference(UP, rel2.angle())) < half + e.r / max(rel2.length(), 1.0):
				g.hurt(e, 380.0 * dt, p.idx)
		# 화염 그림: 불꽃을 부채꼴로 굵게 뿜는다 (그림만)
		k.puff_cd -= dt
		while k.puff_cd <= 0.0:
			k.puff_cd += 0.012
			k.n += 1
			g.add_shot({"x": dr.x, "y": dr.y - 10.0, "ang": UP + g.vrng.randf_range(-half, half), "sp": g.vrng.randf_range(380.0, 520.0),
				"dmg": 0.0, "r": -999.0, "sc": g.vrng.randf_range(1.4, 2.8), "life": 0.6, "seed": k.n % 5, "owner": -1, "draw": k.draw_flame})

## 버스트: 커진 용의 화염. 용이 크게 자라 앞으로 화염을 내뿜는다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.35
	k.breath = 2.4 + 1.2 * p.up.roar
	k.puff_cd = 0.0

## 대시: 돌진 찌르기. 이번 돌진에 맞힌 적을 비운다.
func on_dash(_g, p) -> void:
	p.kit.lanced = {}
	p.kit.lance_fx = 0.0

## 돌진 중 창끝 자리. 몸은 run.gd 의 돌진(charge)과 같은 길로 움직인다 (게스트 화면의 상대 기체도 같게 보이도록 직접 계산)
func _lance(p, k: float) -> Array:
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	var body: Vector2 = p.dash_from.lerp(p.dash_to, 1.0 - (1.0 - k) * (1.0 - k))
	var reach: float = LANCE_AHEAD * clamp(k * 3.0, 0.0, 1.0)
	return [body, body + dir * (16.0 + reach), dir]

## 돌진하는 동안: 출발점부터 지금 창끝까지 닿은 적을 한 번씩 꿰뚫는다 (피해는 g.hurt 가 호스트만 준다)
func dash_tick(g, p, k: float) -> void:
	var l: Array = _lance(p, k)
	var a: Vector2 = p.dash_from
	var tip: Vector2 = l[1]
	var dmg: float = LANCE_DMG * (1.0 + 0.4 * p.up.lance)
	for e in g.foes:
		if e.dead or p.kit.lanced.has(e.id): continue
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), a, tip)
		if q.distance_to(Vector2(e.x, e.y)) < e.r + LANCE_W:
			p.kit.lanced[e.id] = true
			g.hurt(e, dmg, p.idx)
			if g.fx.size() < 60: g.add_fx("hit", q.x, q.y)
	if k >= 1.0:
		p.kit.lance_fx = 0.16
		if g.fx.size() < 60: g.add_fx("hit", tip.x, tip.y)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 돌진 찌르기: 몸 앞으로 뻗은 창 빛줄기와 창끝. 끝나는 순간 창끝이 한 번 더 번쩍인다
	if p.dash_t > 0.0 or k.lance_fx > 0.0:
		var l: Array = _lance(p, g.dash_k(p) if p.dash_t > 0.0 else 1.0)
		var dir: Vector2 = l[2]
		var a2: float = 1.0 if p.dash_t > 0.0 else k.lance_fx / 0.16
		D.streak(c, l[0] + dir * 4.0, l[1], STEEL, a2, 2.0)
		var th: Dictionary = g.A.fx["celes-thrust"]
		var fr: int = int(g.dash_k(p) * (th.n - 1)) if p.dash_t > 0.0 else th.n - 1
		D.fx_rot(c, th, fr, dir.angle(), l[1].x - dir.x * 8.0, l[1].y - dir.y * 8.0, Color(0.75, 0.9, 1.2, a2))
	# 창 찌르기: 루카 앞으로 뻗는 빛줄기와 창끝
	if k.thrust > 0.0:
		var a: float = k.thrust / 0.14
		var tip: float = k.tip * (1.0 - a * a * 0.6)
		var base := Vector2(p.x - 3.0, p.y - 14.0)
		D.streak(c, base, base + Vector2(0, -tip), STEEL, 0.5 + 0.5 * a, 1.5)
		var th: Dictionary = g.A.fx["celes-thrust"]
		D.fx_rot(c, th, mini(int((1.0 - a) * th.n), th.n - 1), UP, base.x, base.y - tip + 8.0, Color(0.75, 0.9, 1.2))
	# 새끼 용: 어깨 위에서 날갯짓한다. 화염을 뿜는 동안은 커진다
	var dr: Vector2 = _perch(g, p)
	var dk: Dictionary = g.A.fx["luka-drake"]
	var sc: float = 1.0 + 1.2 * k.grow
	D.fx_frame(c, dk, D.loop_frame(g, dk), dr.x, dr.y + 4.0 * k.grow, sc)
	if k.excite > 0.0: D.ring(c, dr, 10.0 * sc, FLAME, 0.3, 0.0, TAU, 1.0)
