# 아라 — 해태 수호 소녀. 홍란의 장터를 지키던 고지식한 문지기 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 앞을 막는 방패가 늘 서 있다. 방패로 막은 탄은 '불씨'로 삼켜 두었다가 다음 불꽃 구슬을 크게 만든다.
# 버스트는 화면의 탄을 모두 삼켰다가 삼킨 만큼 센 불길로 토해 낸다.
# 대시는 돌진이다. 돌진하며 닿은 적 탄을 삼키고(지우고), 끝나면 삼킨 수만큼 화염탄을 내뿜는다.
# 이펙트: fx/dsrl/ara-orb.js (pixelfx → assets/fx/). 방패와 불길은 코드로 그린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const JADE := Color("7ee8c8")
const FIRE := Color("ff7a3a")

var id := "ara"
var name := "아라"
var title := "해태 수호 소녀"
var asset := "ara"
var color := Color("7ee8c8")
var unlock := true          # 차원석으로 해금
# 대시: 돌진 (run.gd 의 대시 방식 틀). 삼키기는 dash_tick, 화염탄은 on_dash_end
var dash := {"kind": "charge"}
# 돌진 삼키기: 기체에서 탄 반지름 + GULP_R 안의 탄을 삼킨다. 화염탄은 삼킨 탄 하나에 한 발, FLAME_MAX 발까지.
# 한 발 FLAME_DMG 라 가득 채우면 적 하나에 약 66 (기본 공격 약 1초치, 임시값)
const GULP_R := 10.0
const FLAME_MAX := 12
const FLAME_DMG := 5.5
# 불꽃 구슬 한 알의 피해 (한 번에 2·3·4알일 때). 알이 늘면 한 알은 조금 약해진다 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const ORB := [4.6, 3.6, 3.1]
const ORB_GAP := 0.15
# 방패: 막는 힘(기본 2)과 한 칸이 차는 시간
const GUARD := 2
const GUARD_REGEN := 3.2
# 불씨 하나로 커진 구슬 한 번(한 번에 쏘는 알 전부)의 피해 배율
const EMBER_MUL := 1.7
var stats := {"speed": 148.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"문 앞은 지켜 냈습니다. ……규칙대로, 통행세는 받지 않겠어요.\"", "lose": "\"문지기가 문을 비우다니… 다시 서겠습니다.\""}
var info := {
	"world": "도깨비 달밤 장터의 하늘",
	"intro": "장터의 문을 지키는 해태 소녀. 고지식하고 규칙에 엄격해서 내기 좋아하는 홍란과는 늘 부딪친다. 불을 삼키는 해태의 힘을 물려받았다.",
	"trait": "앞을 막는 방패가 늘 서 있다. 막아 낸 탄을 불씨로 삼켜 다음 구슬을 키우고, 탄 사이로 돌진해 삼킨 탄을 화염으로 되돌려 준다. 막을수록 세진다.",
	"skills": [
		["메인 샷", "불꽃 구슬. 쉬지 않고 날아가 적을 따라간다. 불씨가 있으면 커지고 세진다."],
		["서브웨폰", "해태 방패. 앞에서 오는 투사체를 막고 불씨로 삼킨다. 막는 힘은 시간이 지나면 회복된다. 저속 중에는 넓어진다. 광선은 못 막는다."],
		["버스트", "삼킴. 화면의 탄을 모두 삼켰다가, 삼킨 만큼 센 불길을 위로 토해 낸다."],
		["대시", "돌진. 지나가며 닿은 적 탄을 삼키고, 돌진이 끝나면 삼킨 만큼 화염탄을 내뿜어 적을 노린다(최대 %d발). 삼킨 탄이 없으면 나가지 않는다. 대시 중에는 무적이다." % FLAME_MAX],
	],
}

func upgrades() -> Array:
	return [
		{"id": "orb", "branch": "불꽃 구슬", "name": "구슬 한 알 더", "max": 2,
			"desc": func(lv): return "한 번에 불꽃 구슬 %d알. 한 알의 피해는 조금 줄어든다." % (2 + lv)},
		{"id": "heat", "branch": "불꽃 구슬", "name": "센 불", "max": 3,
			"desc": func(lv): return "불꽃 구슬 피해 +%d%%." % (20 * lv)},
		{"id": "spark", "branch": "불꽃 구슬", "name": "불똥", "max": 2,
			"desc": func(lv): return "불꽃 구슬이 맞으면 주변 적에게 불똥이 튄다. 피해 %d." % (3 * lv)},
		{"id": "guard", "branch": "방패", "name": "두꺼운 방패", "max": 2,
			"desc": func(lv): return "방패의 막는 힘 %d (광선은 못 막는다)." % (GUARD + lv)},
		{"id": "regen", "branch": "방패", "name": "다잡은 마음", "max": 2,
			"desc": func(lv): return "막는 힘이 %.1f초마다 한 칸씩 찬다." % (GUARD_REGEN - 0.6 * lv)},
		{"id": "wide", "branch": "방패", "name": "넓은 방패", "max": 1,
			"desc": func(_lv): return "방패가 늘 저속 중만큼 넓다."},
		{"id": "spit", "branch": "방패", "name": "되뱉기", "max": 2,
			"desc": func(lv): return "방패로 막은 탄을 불꽃 구슬로 되뱉는다. 피해 %d." % (8 * lv)},
		{"id": "hoard", "branch": "불씨", "name": "불씨 품기", "max": 2,
			"desc": func(lv): return "불씨를 %d개까지 품고, 불씨로 커진 구슬의 피해 +%d%%." % [6 + 3 * lv, 25 * lv]},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "deep", "branch": "버스트", "name": "큰 숨", "max": 1,
			"desc": func(_lv): return "토해 내는 불길이 1초 더 길고 더 넓다."},
		{"id": "step", "branch": "대시", "name": "문지기 걸음", "max": 2,
			"desc": func(lv): return "대시하면 막는 힘이 %d칸 차고 불씨가 %d개 생긴다." % [lv, lv]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "n": 0, "guard": float(GUARD), "regen": 0.0, "flash": 0.0, "ember": 0,
		"gulp": [], "breath": 0.0, "breath_len": 0.0, "power": 0, "puff_cd": 0.0, "eat": 0, "spew": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_orb = func(c, s): D.fx_rot(c, fxs["ara-orb"], D.loop_frame(g, fxs["ara-orb"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_none = func(_c, _s): pass
	# 불똥: 맞은 자리 둘레의 다른 적에게 작은 피해
	k.orb_hit = func(s, e):
		if s.get("sc", 1.0) > 1.0 and g.fx.size() < 60: g.add_fx("hit", s.x, s.y)
		if p.up.spark <= 0: return
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < 24.0 + f.r: g.hurt(f, 3.0 * p.up.spark, p.idx)

func _guard_max(p) -> int:
	return GUARD + p.up.guard

func _ember_max(p) -> int:
	return 6 + 3 * p.up.hoard

func _orb(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 400.0, "dmg": 4.0, "r": 4.0, "turn": 3.6, "range": 320.0,
		"seed": k.n % 6, "owner": p.idx, "draw": k.draw_orb, "on_hit": k.orb_hit}
	s.merge(o, true)
	return s

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.flash = max(0.0, k.flash - dt)
	k.spew = max(0.0, k.spew - dt)
	# 메인 샷: 불꽃 구슬. 불씨가 있으면 한 번에 쏘는 알이 모두 커진다
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += ORB_GAP
		var n: int = 2 + p.up.orb
		var mul: float = 1.0 + 0.2 * p.up.heat
		var big: bool = k.ember > 0
		if big:
			k.ember -= 1
			mul *= EMBER_MUL + 0.25 * p.up.hoard
		for i in n:
			var o: float = i - (n - 1) / 2.0
			var s := _orb(g, p, p.x + o * 7.0, p.y - 14.0, UP + o * (0.05 if p.focus_in else 0.16), {"dmg": ORB[n - 2] * mul})
			if big:
				s.sc = 1.5; s.r = 6.0
			g.add_shot(s)
	# 서브웨폰: 해태 방패. 늘 앞을 막고, 막은 탄은 불씨가 된다
	var mx: int = _guard_max(p)
	if k.guard < mx:
		k.regen += dt
		var every: float = GUARD_REGEN - 0.6 * p.up.regen
		if k.regen >= every:
			k.regen -= every
			k.guard = min(float(mx), k.guard + 1.0)
	else: k.regen = 0.0
	if p.dash_t <= 0.0 and k.guard >= 1.0:
		var hw: float = _half_width(p)
		for b in g.bul:
			if b.dead or abs(b.x - p.x) > hw + b.b.r or b.y > p.y - 10.0 or b.y < p.y - 28.0 - b.b.r: continue
			g.block_bullet(b)
			k.flash = 0.12
			k.guard -= 1.0
			k.ember = mini(k.ember + 1, _ember_max(p))
			if p.up.spit > 0: g.add_shot(_orb(g, p, b.x, b.y, UP, {"dmg": 8.0 * p.up.spit, "sc": 1.3, "r": 5.0, "turn": 5.0}))
			if k.guard < 1.0: break
	# 버스트: 삼킨 탄의 불꽃이 아라에게 빨려 든다(그림만)
	for q in k.gulp:
		q.t += dt
		var a: float = clamp(q.t / q.dur, 0.0, 1.0)
		q.x = lerp(q.x0, p.x, a * a)
		q.y = lerp(q.y0, p.y - 8.0, a * a)
	k.gulp = k.gulp.filter(func(q): return q.t < q.dur)
	# 버스트: 토해 내는 불길. 아라 위쪽 기둥 안의 탄을 지우고 적을 태운다
	if k.breath > 0.0:
		k.breath -= dt
		var on: bool = k.breath < k.breath_len
		if on:
			var w: float = 22.0 + 8.0 * p.up.deep
			var dps: float = 300.0 + 8.0 * min(k.power, 60)
			for b in g.bul:
				if not b.dead and abs(b.x - p.x) < w + b.b.r and b.y < p.y - 6.0: g.block_bullet(b)
			for e in g.foes:
				if not e.dead and abs(e.x - p.x) < w + e.r and e.y < p.y: g.hurt(e, dps * dt, p.idx)
			# 불길 그림: 불꽃 구슬이 굵게 솟구친다 (그림만)
			k.puff_cd -= dt
			while k.puff_cd <= 0.0:
				k.puff_cd += 0.016
				k.n += 1
				g.add_shot({"x": p.x + g.vrng.randf_range(-w * 0.7, w * 0.7), "y": p.y - 14.0, "ang": UP + g.vrng.randf_range(-0.06, 0.06),
					"sp": g.vrng.randf_range(420.0, 560.0), "dmg": 0.0, "r": -999.0, "sc": g.vrng.randf_range(1.6, 2.6), "life": 1.0,
					"seed": k.n % 6, "owner": -1, "draw": k.draw_orb})

func _half_width(p) -> float:
	return 20.0 if p.focus > 0.5 or p.up.wide > 0 else 13.0

## 버스트: 삼킴. 화면의 탄을 모두 삼키고(지우고) 적에게 피해를 준 뒤, 잠시 뒤 삼킨 만큼 센 불길을 위로 토해 낸다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.shake = 0.3
	var n := 0
	for b in g.bul:
		if b.dead: continue
		n += 1
		if k.gulp.size() < 80:
			k.gulp.append({"x0": b.x, "y0": b.y, "x": b.x, "y": b.y, "t": 0.0, "dur": 0.35 + Vector2(b.x - p.x, b.y - p.y).length() / 900.0})
		g.block_bullet(b)
	g.clear_ring(p.x, p.y, 480.0, 0.4)   # 그 사이에 새로 쏜 탄도 지운다
	for e in g.foes:
		if not e.dead: g.hurt(e, 90.0, p.idx)
	k.ember = _ember_max(p)
	k.power = n
	k.breath_len = 1.4 + 1.0 * p.up.deep
	k.breath = k.breath_len + 0.55       # 0.55초 머금었다가 토한다
	k.puff_cd = 0.0

func on_dash(_g, p) -> void:
	var k: Dictionary = p.kit
	k.eat = 0
	if p.up.step <= 0: return
	k.guard = min(float(_guard_max(p)), k.guard + p.up.step)
	k.ember = mini(k.ember + p.up.step, _ember_max(p))

## 돌진 중 매 프레임: 닿은 적 탄을 삼킨다. 호스트는 지우고 알리고, 게스트는 자기 화면에서 먼저 치운다(block_bullet)
func dash_tick(g, p, _k: float) -> void:
	var kit: Dictionary = p.kit
	for b in g.bul:
		if b.dead or Vector2(b.x - p.x, b.y - p.y).length() > b.b.r + GULP_R: continue
		g.block_bullet(b)
		kit.eat += 1
		if kit.gulp.size() < 80:
			kit.gulp.append({"x0": b.x, "y0": b.y, "x": b.x, "y": b.y, "t": 0.0, "dur": 0.18})

## 돌진이 끝나면: 삼킨 탄 수만큼(FLAME_MAX 까지) 화염탄을 부채꼴로 내뿜는다. 적이 있으면 따라가고 없으면 위로 간다
func on_dash_end(g, p) -> void:
	var kit: Dictionary = p.kit
	var n: int = mini(kit.eat, FLAME_MAX)
	kit.eat = 0
	if n <= 0: return
	kit.spew = 0.25
	for i in n:
		var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
		g.add_shot(_orb(g, p, p.x + o * 6.0, p.y - 12.0, UP + o * 0.7, {"dmg": FLAME_DMG, "sc": 1.4, "r": 5.0, "sp": 330.0, "turn": 6.0, "range": 480.0}))

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var orb: Dictionary = g.A.fx["ara-orb"]
	# 삼켜지는 불꽃
	for q in k.gulp:
		D.fx_rot(c, orb, D.loop_frame(g, orb, int(q.x0) % 6), atan2(p.y - q.y, p.x - q.x), q.x, q.y)
	# 돌진 중: 삼킨 만큼 몸에 불빛이 돈다. 끝나고 내뿜을 때: 입가에서 퍼지는 불 고리
	if p.dash_t > 0.0 and k.eat > 0:
		D.ring(c, Vector2(p.x, p.y - 4.0), 9.0 + mini(k.eat, FLAME_MAX) * 0.5, FIRE, 0.7, 0.0, TAU, 1.5)
	if k.spew > 0.0:
		var sa: float = 1.0 - k.spew / 0.25
		D.ring(c, Vector2(p.x, p.y - 10.0), lerp(6.0, 22.0, sa), FIRE, 1.0 - sa, PI, TAU, 2.0)
	# 머금는 동안: 입가에 모이는 불
	if k.breath > k.breath_len:
		var a: float = 1.0 - (k.breath - k.breath_len) / 0.55
		D.ring(c, Vector2(p.x, p.y - 10.0), lerp(26.0, 6.0, a), FIRE, 0.4 + 0.6 * a, 0.0, TAU, 1.5)
	# 방패: 앞쪽 호. 막는 힘이 있으면 옥빛, 방금 막았으면 밝게
	if p.dash_t <= 0.0 and k.guard >= 1.0:
		var hw: float = _half_width(p)
		var kk: float = 1.0 if k.flash > 0.0 else 0.55
		var r: float = hw + 6.0
		var sweep: float = asin(clamp(hw / r, 0.0, 1.0))
		D.ring(c, Vector2(p.x, p.y - 22.0 + r), r, JADE, kk, UP - sweep, UP + sweep, 2.0)
	# 남은 막는 힘: 발밑의 옥빛 점, 불씨: 그 아래 불빛 점
	var mx: int = _guard_max(p)
	var gn: int = int(k.guard)
	for i in mx:
		var px: float = roundf(p.x) - mx * 2 + i * 4 + 1
		if i < gn: D.dot(c, Rect2(px, roundf(p.y) + 22, 2, 2), JADE)
		else: c.draw_rect(Rect2(px, roundf(p.y) + 22, 2, 2), Color(0.3, 0.3, 0.4, 0.7))
	var en: int = mini(k.ember, 12)
	for i in en:
		D.dot(c, Rect2(roundf(p.x) - en + i * 2, roundf(p.y) + 25, 1, 1), FIRE)
