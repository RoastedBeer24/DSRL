# 루카 — 용기사 견습. 덜렁대지만 용감하다. 어깨 위 새끼 용과 함께 다닌다 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 새끼 용이 쉬지 않고 유도 불꽃을 뱉는다. 루카는 앞을 창으로 찌르는데, 가까울수록 세고 창이 맞으면 용이 신이 나서 더 빨리 뱉는다.
# 저속(집중) 중에는 찌르기를 멈추고 창에 힘을 모은다. 저속을 풀면 모은 만큼 센 창을 앞으로 던져 꿰뚫는다.
# 이펙트: fx/dsrl/luka-flame.js, luka-drake.js (pixelfx → assets/fx/). 창 찌르기는 셀레스의 찌르기 시트를 돌려 쓴다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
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
# 강화 수치 (임시값)
const FIREBALL := {"gap": 0.4, "dmg": 30.0, "splash_r": 22.0, "splash": 15.0}
const GROW := {"young": 30, "adult": 90, "twin": 0.6}
const ROAR := {"every": 12, "r": 34.0, "r2": 46.0, "stun": 0.6, "cone": 0.6, "len": 120.0}
# 모아 던지기: t 초 모으면 가득. min 보다 적게 모았으면 던지지 않는다. 피해 = dmg × 모은 정도 (줄지은 적을 모두 꿰뚫는다)
const THROW := {"t": 1.5, "min": 0.15, "dmg": 34.0, "sp": 620.0, "r": 6.0}
const JAV := {"r": 12.0, "clear": 20.0}                          # 길을 뚫는 창: 가득 모아 던진 창의 굵기와 탄을 지우는 반지름
const TRIPLE := {"gap": 0.06, "ang": 0.35, "k": 0.55, "reach": 0.85, "t_dx": 11.0, "t_ang": 0.02, "t_k": 0.5}   # k: 양옆 찌르기의 피해 배율. t_*: 던질 때 양옆 창의 자리·벌어짐·피해 배율
const JOINT := {"n": 2, "near": 40.0, "t": 0.3, "half": 0.25, "len": 70.0, "dps": 120.0, "cd": 0.6}
const SOAR := {"t": 3.5, "cd": 0.25, "k": 2.0, "w": 18.0, "fire_t": 1.5, "dps": 150.0}
const SWEEP := {"amp": 1.31, "period": 1.0, "len": 360.0, "dps": 300.0, "half": 0.3}
const EMBERS := {"t": 2.0, "n": 16, "dmg": 12.0}
const CHAIN := {"win": 0.6, "max": 3, "k": 0.8, "cd_k": 1.5}
const FLANCE := {"t": 1.2, "w": 12.0, "dps": 40.0, "excite": 1.2, "fast": 0.2, "burn": 10.0, "burn_t": 2.0}
const GRIT := {"max": 5, "per": 0.05, "decay": 2.5}
# 진화 '화룡창' (합격 + 불붙은 창): 창이 맞으면 창이 지나간 줄에 불길이 남고, 맞은 적 둘레로 불꽃이 터진다 (임시값)
const EVO := {"t": 0.5, "w": 10.0, "dps": 12.0, "r": 26.0, "dmg": 4.0, "len": 60.0}
# 상점 카드 (deck.gd). '창 신호': 용이 창에 맞은 적 곁으로 날아가 keep 초 동안 아래쪽 off 거리에서 뱉는다(불꽃 피해 k 배). '창끝': 닿는 거리의 from 너머에서 맞은 찌르기의 피해 배율 (임시값)
const HUNT := {"sp": 240.0, "off": 24.0, "keep": 2.0, "k": 1.2}
const TIP := {"from": 0.6, "k": [2.0, 3.0]}
var stats := {"speed": 154.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"이겼다! 봤지, 불씨야? 우리 진짜 용기사 같았어!\"", "lose": "\"또 넘어졌다. ……괜찮아, 일어나는 건 잘하니까.\""}
var info := {
	"world": "용암 용의 둥지 하늘",
	"intro": "용의 둥지를 섬기는 용기사 견습생. 자주 넘어지지만 매일 다시 일어난다. 계약한 새끼 화룡 '이글이'와 함께 언젠가 화룡 이그나를 이기는 것이 꿈이다. 그만큼 강해지려고, 균열의 하늘로 날아올랐다.",
	"trait": "새끼 용이 멀리서 쏘고, 루카는 가까이서 찌른다. 저속으로 힘을 모았다가 풀면 창을 던져 멀리까지 꿰뚫는다.",
	"skills": [
		["기본 공격", "새끼 용의 불꽃. 어깨 위의 용이 쉬지 않고 불꽃을 뱉어 적을 따라간다."],
		["보조", "창 찌르기. 앞을 길게 찌른다. 가까운 적일수록 큰 피해를 주고, 맞히면 용이 잠시 더 빨리 쏜다. 저속 중에는 찌르기를 멈추고 힘을 모으고, 저속을 풀면 모은 만큼 센 창을 던져 꿰뚫는다."],
		["버스트", "커진 용의 화염. 용이 커다랗게 자라 앞으로 화염을 내뿜는다. 화염 안의 탄을 지우고 적을 태운다."],
		["대시", "돌진 찌르기. 창을 앞세우고 짧게 돌진한다. 지나는 길과 그 앞까지 뻗은 창끝에 닿은 적을 꿰뚫는다. 돌진 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "fireball", "branch": "기본 · 변형", "cat": "atk", "name": "화염구", "max": 1,
			"desc": func(_lv): return "용이 불꽃을 머금었다가 0.4초마다 큰 화염구(%d)로 뱉는다. 맞으면 둘레까지 터진다." % FIREBALL.dmg},
		{"id": "grow", "branch": "기본", "cat": "atk", "name": "무럭무럭", "max": 2,
			"desc": func(lv): return "적을 %d마리 쓰러뜨리면 용이 자라 불꽃이 커지고 하나를 꿰뚫는다." % GROW.young + (" %d마리면 두 갈래로 뱉는다." % GROW.adult if lv >= 2 else "")},
		{"id": "roar", "branch": "기본", "cat": "def", "name": "포효", "max": 2,
			"desc": func(lv): return "불꽃 12발마다 용이 포효해 루카 둘레의 탄을 날려 버린다." + (" 더 넓게, 위쪽 적이 움츠러든다." if lv >= 2 else "")},
		{"id": "javelin", "branch": "보조 · 변형", "cat": "def", "name": "길을 뚫는 창", "max": 1, "excl": ["triple"],
			"desc": func(_lv): return "가득 모아 던진 창이 두 배로 굵어지고, 지나간 길의 적 탄을 지운다."},
		{"id": "triple", "branch": "보조 · 변형", "cat": "atk", "name": "삼단 찌르기", "max": 1, "excl": ["javelin"],
			"desc": func(_lv): return "창을 좌·가운데·우 세 번 빠르게 찌른다(양옆은 피해 %d%%, 조금 짧게). 모아 던질 때는 양옆 창도 함께 날아간다(피해 %d%%)." % [roundi(TRIPLE.k * 100.0), roundi(TRIPLE.t_k * 100.0)]},
		{"id": "joint", "branch": "보조", "cat": "atk", "name": "합격", "max": 2,
			"desc": func(lv): return "창이 맞으면 용이 그 적에게 바로 불꽃 2발을 뿜는다." + (" 가까이서 맞으면 짧은 숨결로 앞을 태운다." if lv >= 2 else "")},
		{"id": "soar", "branch": "버스트 · 변형", "cat": "atk", "name": "용기사의 비상", "max": 1, "excl": ["sweep"],
			"desc": func(_lv): return "화염 대신 3.5초 동안 커진 용에 올라탄다. 대시가 거의 바로 차고, 돌진 피해 2배, 지나온 길에 불길."},
		{"id": "sweep", "branch": "버스트 · 변형", "cat": "atk", "name": "화염 쓸기", "max": 1, "excl": ["soar"],
			"desc": func(_lv): return "용이 고개를 좌우로 휘둘러 화면 위쪽을 넓고 길게 쓸어 낸다(피해는 조금 약하다)."},
		{"id": "embers", "branch": "버스트", "cat": "util", "name": "잿불", "max": 2,
			"desc": func(lv): return "화염이 꺼진 자리에 잿불이 2초 남아 들어오는 탄을 지운다." + (" 꺼질 때 불꽃 16발로 튄다." if lv >= 2 else "")},
		{"id": "chain", "branch": "대시 · 변형", "cat": "atk", "name": "연환 찌르기", "max": 1,
			"desc": func(_lv): return "돌진 찌르기가 적을 꿰뚫으면 0.6초 안에 대기 없이 다시 돌진(세 번까지). 끝나면 대기가 길어진다."},
		{"id": "flamelance", "branch": "대시", "cat": "atk", "name": "불붙은 창", "max": 2,
			"desc": func(lv): return "돌진 찌르기가 지나간 줄에 1.2초 불길." + (" 꿰뚫린 적은 타고, 용이 신난다." if lv >= 2 else "")},
		{"id": "grit", "branch": "특성", "cat": "atk", "name": "투지", "max": 1,
			"desc": func(_lv): return "창·돌진이 맞을 때마다 투지(최대 5층): 층마다 불꽃 간격 -5%. 5층이면 불꽃이 커지고 꿰뚫는다."},
		{"id": "evo_luka", "branch": "진화", "cat": "atk", "name": "화룡창", "max": 1, "evo": ["joint", "flamelance"],
			"desc": func(_lv): return "창이 맞으면 맞은 자리 둘레로 불꽃이 터지고(%d), 창이 지나간 줄에 불길이 %.1f초 남는다(초당 %d)." % [EVO.dmg, EVO.t, EVO.dps]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "luka_signal", "branch": "기본 · 변형", "cat": "atk", "name": "창 신호", "max": 1,
			"desc": func(_lv): return "창에 맞은 적에게 용이 날아가 %d초 동안 곁에서 불꽃을 뱉는다. 그 불꽃은 피해 +%d%%." % [HUNT.keep, roundi((HUNT.k - 1.0) * 100.0)]},
		{"id": "luka_tip", "branch": "보조", "cat": "atk", "name": "창끝", "max": 2,
			"desc": func(lv): return "찌르기가 창끝(거리 %d 너머)에 걸리면 피해 %d배." % [roundi(SPEAR_REACH * TIP.from), TIP.k[lv - 1]]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "spear_cd": 0.2, "n": 0, "excite": 0.0, "excite_k": EXCITE, "burns": {}, "breath": 0.0, "breath_t": 0.0, "puff_cd": 0.0,
		"thrust": 0.0, "thrust_a": UP, "tip": 0.0, "grow": 0.0, "lanced": {}, "lance_fx": 0.0,
		"hit": {}, "kills": 0, "flames": 0, "roar_fx": 0.0, "chg": 0.0, "hold": false, "tq": [], "joint_cd": 0.0, "jbreath": 0.0,
		"soar": 0.0, "lines": [], "ember_cone": {}, "chain": 0, "chain_win": 0.0, "grit": 0, "grit_t": 0.0,
		"hunt": 0.0, "hunt_e": null, "drake": Vector2.ZERO, "out": false, "tip_fx": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_flame = func(c, s): D.fx_rot(c, fxs["luka-flame"], D.loop_frame(g, fxs["luka-flame"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_spear = func(c, s):
		var dir := Vector2(cos(s.ang), sin(s.ang))
		var kk: float = s.get("kk", 1.0)
		var h := Vector2(s.x, s.y)
		var big: bool = s.has("clear")
		D.streak(c, h - dir * (18.0 + 26.0 * kk), h + dir * 4.0, STEEL, 0.6 + 0.4 * kk, (1.5 + 1.5 * kk) * (2.0 if big else 1.0))
		D.streak(c, h - dir * (8.0 + 10.0 * kk), h + dir * 4.0, Color.WHITE, 0.9, (0.8 + 0.6 * kk) * (1.6 if big else 1.0))
		var nr := dir.orthogonal() * (2.5 + 1.5 * kk) * (1.8 if big else 1.0)
		c.draw_colored_polygon(PackedVector2Array([h + dir * (9.0 + 5.0 * kk), h + nr, h - dir * 3.0, h - nr]), Color.WHITE)
		if big: D.ring(c, h, s.clear, STEEL, 0.5, s.ang - 1.2, s.ang + 1.2, 1.5)
	k.draw_none = func(_c, _s): pass
	k.flame_hit = func(s, e):
		k.hit[e.id] = g.time
		if s.get("ball", false):
			for f in g.foes:
				if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < FIREBALL.splash_r + f.r: g.hurt(f, FIREBALL.splash, p.idx, "main")
			if g.fx.size() < 60: g.add_fx("hit", e.x, e.y, p.fx)
	# 창 명중: 가까울수록 세고, 맞으면 용이 신난다 (투지면 층이 쌓인다)
	k.spear_hit = func(s, e):
		k.hit[e.id] = g.time
		if not s.get("jav", false):
			var dist: float = Vector2(s.x - s.x0, s.y - s.y0).length()
			s.dmg = s.base * lerp(1.7, 0.6, clamp(dist / s.reach, 0.0, 1.0))
			# 창끝: 끝에 걸린 찌르기만 세다
			if p.up.luka_tip > 0 and dist >= SPEAR_REACH * TIP.from:
				s.dmg *= TIP.k[p.up.luka_tip - 1]
				k.tip_fx = {"x": s.x, "y": s.y, "t": 0.16}
		_excite(p, EXCITE_T, EXCITE)
		_signal(p, e)
		var once: Dictionary = s.get("once", {})
		if not once.get("hit", false):
			once.hit = true
			_grit(p)
			if p.up.get("evo_luka", 0) > 0: _evo_flame(g, p, s, e)
			if p.up.joint > 0:
				var dr: Vector2 = _perch(g, p)
				for i in JOINT.n:
					g.add_shot(_flame(g, p, dr, UP + (i - 0.5) * 0.4, {"lock": e.id, "turn": 8.0, "range": 999.0}))
				if p.up.joint >= 2 and k.joint_cd <= 0.0 and Vector2(e.x - p.x, e.y - p.y).length() < JOINT.near + e.r:
					k.joint_cd = JOINT.cd
					k.jbreath = JOINT.t
		if g.fx.size() < 60: g.add_fx("hit", s.x, s.y, p.fx)
	g.on("kill", func(e, _o = null):
		if k.hit.has(e.id) and g.time - k.hit[e.id] < 0.3:
			k.kills += 1
		k.hit.erase(e.id))

## 진화 화룡창: 창이 지나간 줄(맞은 적에서 창 뿌리 쪽으로)에 불길을 남기고, 맞은 자리 둘레 적에게 불꽃 (피해는 g.hurt 가 호스트만 준다)
func _evo_flame(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	var a := Vector2(s.get("x0", p.x - 3.0), s.get("y0", p.y - 16.0))
	var b := Vector2(e.x, e.y)
	if a.distance_to(b) > EVO.len: a = b + (a - b).normalized() * EVO.len   # 불길은 맞은 자리에서 EVO.len 까지만 (화면을 가로지르지 않게)
	k.lines.append({"a": a, "b": b, "w": EVO.w, "t": EVO.t, "dps": EVO.dps, "clear": false, "src": "sub"})
	for f in g.foes:
		if not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < EVO.r + f.r: g.hurt(f, EVO.dmg, p.idx, "sub")
	if g.fx.size() < 60: g.add_fx("hit", e.x, e.y, p.fx)

func _excite(p, t: float, fast: float) -> void:
	var k: Dictionary = p.kit
	if p.up.grit > 0: return
	if k.excite <= 0.0 or fast >= k.excite_k: k.excite_k = fast
	k.excite = max(k.excite, t)

func _grit(p) -> void:
	if p.up.grit <= 0: return
	p.kit.grit = mini(p.kit.grit + 1, GRIT.max)
	p.kit.grit_t = GRIT.decay

## 창 신호: 창에 맞은 적을 용에게 알린다
func _signal(p, e) -> void:
	if p.up.luka_signal <= 0: return
	p.kit.hunt = HUNT.keep
	p.kit.hunt_e = e

## 창 신호의 용: 표적 아래로 날아가고, 시간이 다하거나 적이 쓰러지면 어깨로 돌아온다
func _update_drake(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.hunt = maxf(0.0, k.hunt - dt)
	var e = k.hunt_e
	if k.hunt <= 0.0 or e == null or e.dead or not g.foes.has(e) or k.breath > 0.0 or k.soar > 0.0:
		k.hunt = 0.0
		k.hunt_e = null
		e = null
	var home: Vector2 = _shoulder(g, p)
	if not k.out:
		if e == null: return
		k.out = true
		k.drake = home
	var to: Vector2 = home if e == null else Vector2(clampf(e.x, 10.0, g.W - 10.0), e.y + e.r + HUNT.off)
	k.drake = k.drake.move_toward(to, HUNT.sp * dt * (1.0 if e != null else 1.6))
	if e == null and k.drake.distance_to(home) < 4.0: k.out = false

## 용이 표적 곁에 다 왔나
func _near_prey(p) -> bool:
	var k: Dictionary = p.kit
	return k.out and k.hunt_e != null and k.drake.distance_to(Vector2(k.hunt_e.x, k.hunt_e.y)) < k.hunt_e.r + HUNT.off + 16.0

func _perch(g, p) -> Vector2:
	var k: Dictionary = p.kit
	return k.drake if k.out and k.breath <= 0.0 and k.soar <= 0.0 else _shoulder(g, p)

func _shoulder(g, p) -> Vector2:
	return Vector2(p.x + PERCH.x, p.y + PERCH.y + sin(g.time * 5.0) * 1.5)

func _stage(p) -> int:
	if p.up.grow <= 0: return 0
	if p.up.grow >= 2 and p.kit.kills >= GROW.adult: return 2
	return 1 if p.kit.kills >= GROW.young else 0

func _flame(g, p, dr: Vector2, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": dr.x, "y": dr.y - 6.0, "ang": ang, "sp": 420.0, "dmg": FLAME_DMG, "r": 4.0, "turn": 3.2, "range": 300.0,
		"seed": k.n % 5, "owner": p.idx, "src": "main", "draw": k.draw_flame, "on_hit": k.flame_hit}
	var big: bool = _stage(p) >= 1 or (p.up.grit > 0 and k.grit >= GRIT.max)
	if big:
		s.sc = 1.3; s.pen = 1
	s.merge(o, true)
	if k.out and s.src == "main" and _near_prey(p): s.dmg *= HUNT.k
	return s

## 창 한 번 찌르기 (각도 ang, 피해 배율 mul, 닿는 거리 배율 rk)
func _thrust(g, p, ang: float, mul: float, rk: float) -> void:
	var k: Dictionary = p.kit
	var reach: float = SPEAR_REACH * rk
	var base: float = SPEAR_DMG * mul
	g.add_shot({"x": p.x - 3.0, "y": p.y - 16.0, "x0": p.x - 3.0, "y0": p.y - 16.0, "ang": ang, "sp": 900.0, "life": reach / 900.0,
		"dmg": base, "base": base, "reach": reach, "r": 6.0, "pen": 99, "owner": p.idx, "src": "sub", "draw": k.draw_none, "on_hit": k.spear_hit,
		"once": k.get("once_cur", {})})
	k.thrust = 0.14
	k.thrust_a = ang
	k.tip = reach

## 모은 창을 던진다: 모은 정도 k.chg 에 비례한 피해. 삼단 찌르기면 양옆으로도, 길을 뚫는 창이면 가득 모았을 때 굵어지고 탄을 지운다
func _hurl(g, p) -> void:
	var k: Dictionary = p.kit
	var kk: float = k.chg
	k.chg = 0.0
	if kk < THROW.min: return
	var once := {}
	for i in ([0, -1, 1] if p.up.triple > 0 else [0]):
		var s := {"x": p.x - 3.0 + i * TRIPLE.t_dx, "y": p.y - 16.0 + absf(i) * 8.0, "x0": p.x - 3.0, "y0": p.y - 16.0, "ang": UP + i * TRIPLE.t_ang, "sp": THROW.sp, "r": THROW.r, "pen": 99, "kk": kk,
			"dmg": THROW.dmg * kk * (TRIPLE.t_k if i != 0 else 1.0), "jav": true, "once": once, "owner": p.idx, "src": "sub", "draw": k.draw_spear, "on_hit": k.spear_hit}
		if p.up.javelin > 0 and kk >= 1.0:
			s.r = JAV.r
			s.clear = JAV.clear
		g.add_shot(s)
	k.thrust = 0.12
	k.thrust_a = UP
	k.tip = 26.0
	k.spear_cd = maxf(k.spear_cd, 0.2)
	g.sfx("dash", 0.05, 0.4 + 0.4 * kk)

func on_kit(g, p, d: Array) -> void:
	if d[0] != "hurl": return
	p.kit.chg = d[1]
	_hurl(g, p)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.excite = max(0.0, k.excite - dt)
	k.thrust = max(0.0, k.thrust - dt)
	k.lance_fx = max(0.0, k.lance_fx - dt)
	k.roar_fx = max(0.0, k.roar_fx - dt)
	k.joint_cd -= dt
	k.soar = max(0.0, k.soar - dt)
	if k.grit > 0:
		k.grit_t -= dt
		if k.grit_t <= 0.0:
			k.grit -= 1
			k.grit_t = GRIT.decay
	k.grow = move_toward(k.grow, 1.0 if k.breath > 0.0 or k.soar > 0.0 else 0.0, dt * 4.0)
	if p.up.luka_signal > 0: _update_drake(g, p, dt)
	if not k.tip_fx.is_empty():
		k.tip_fx.t -= dt
		if k.tip_fx.t <= 0.0: k.tip_fx = {}
	var dr: Vector2 = _perch(g, p)
	# 기본 공격: 새끼 용의 불꽃 (화염구면 0.4초마다 큰 한 발). 화염을 뿜는 동안은 쉰다
	var fast: float = 1.0 + (k.excite_k if k.excite > 0.0 else 0.0)
	if p.up.grit > 0: fast = 1.0 / (1.0 - GRIT.per * k.grit)
	k.fire_cd -= dt * fast
	if k.breath > 0.0 or not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		if p.up.fireball > 0:
			k.fire_cd += FIREBALL.gap * p.mods.rate
			g.add_shot(_flame(g, p, dr, UP, {"dmg": FIREBALL.dmg, "sp": 330.0, "turn": 3.0, "r": 7.0, "sc": 2.0, "ball": true, "pen": 0}))
			k.flames += 4
		else:
			k.fire_cd += FLAME_GAP * p.mods.rate
			if _stage(p) >= 2:
				for i in 2:
					g.add_shot(_flame(g, p, dr, UP + (i - 0.5) * 0.36, {"dmg": FLAME_DMG * GROW.twin}))
			else:
				g.add_shot(_flame(g, p, dr, UP))
			k.flames += 1
		# 포효: 불꽃 12발마다 둘레 탄을 날린다
		if p.up.roar > 0 and k.flames >= ROAR.every:
			k.flames -= ROAR.every
			_roar(g, p)
	# 저속 중에는 창에 힘을 모은다. 대시하는 동안에는 focus_in 이 꺼지므로 대시 전의 상태를 이어 간다 (모으던 창을 놓치지 않게)
	if p.dash_t <= 0.0:
		if p.focus_in:
			var c0: float = k.chg
			k.chg = minf(1.0, k.chg + dt / THROW.t)
			if c0 < 1.0 and k.chg >= 1.0: g.sfx("tick", 0.1, 0.9)
		elif k.hold and p.local:
			# 던지는 순간은 자기 기체에서 정하고 상대에게 알린다 (상대 화면의 저속 상태는 한 박자 늦는다)
			g.kit_tell(p, ["hurl", k.chg])
			_hurl(g, p)
		k.hold = p.focus_in
	# 보조: 창 찌르기 (변형: 삼단 찌르기). 저속 중에는 찌르지 않는다
	k.spear_cd -= dt
	if not p.firing or k.hold: k.spear_cd = max(k.spear_cd, 0.0)
	elif k.spear_cd <= 0.0:
		k.once_cur = {}
		if p.up.triple > 0:
			k.spear_cd += SPEAR_GAP
			for i in 3:
				k.tq.append({"t": TRIPLE.gap * i, "a": UP + (i - 1) * TRIPLE.ang, "once": k.once_cur, "k": 1.0 if i == 1 else TRIPLE.k, "rk": 1.0 if i == 1 else TRIPLE.reach})
		else:
			k.spear_cd += SPEAR_GAP
			_thrust(g, p, UP, 1.0, 1.0)
	for q in k.tq:
		q.t -= dt
		if q.t <= 0.0:
			k.once_cur = q.once
			_thrust(g, p, q.a, q.k, q.rk)
	k.tq = k.tq.filter(func(q): return q.t > 0.0)
	# 불붙은 창 2단계의 화상
	for id_ in k.burns.keys():
		var b: Dictionary = k.burns[id_]
		b.t -= dt
		if b.t <= 0.0 or b.e.dead: k.burns.erase(id_)
		else: g.hurt(b.e, FLANCE.burn * dt, p.idx, "dash")
	# 합격 2단계: 짧은 숨결
	if k.jbreath > 0.0:
		k.jbreath -= dt
		_cone(g, p, dr, UP, JOINT.half, JOINT.len, JOINT.dps * dt, "sub")
	# 비상: 대시가 거의 바로 찬다
	if k.soar > 0.0 and p.dash_t <= 0.0: p.dash_cd = min(p.dash_cd, SOAR.cd)
	# 연환 찌르기: 기회를 놓치면 대기가 길어진다
	if k.chain_win > 0.0:
		k.chain_win -= dt
		if k.chain_win <= 0.0 and p.dash_t <= 0.0:
			k.chain = 0
			p.dash_cd = g.dash_wait(p) * CHAIN.cd_k
	_update_fire(g, p, dt, dr)

## 부채꼴(가운데 ang, 반각 half, 길이 len) 안의 탄을 지우고 적에게 dmg
func _cone(g, p, at: Vector2, ang: float, half: float, len: float, dmg: float, src: String) -> void:
	for b in g.bul:
		if b.dead: continue
		var rel := Vector2(b.x - at.x, b.y - at.y)
		if rel.length() < len and abs(angle_difference(ang, rel.angle())) < half + 0.1: g.block_bullet(b)
	if dmg <= 0.0: return
	for e in g.foes:
		if e.dead: continue
		var rel2 := Vector2(e.x - at.x, e.y - at.y)
		if rel2.length() < len + e.r and abs(angle_difference(ang, rel2.angle())) < half + e.r / max(rel2.length(), 1.0):
			g.hurt(e, dmg, p.idx, src)

func _roar(g, p) -> void:
	var k: Dictionary = p.kit
	var r: float = ROAR.r2 if p.up.roar >= 2 else ROAR.r
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < r + b.b.r: g.block_bullet(b)
	if p.up.roar >= 2:
		for e in g.foes:
			if e.dead or e.boss: continue
			var rel := Vector2(e.x - p.x, e.y - p.y)
			if rel.length() < ROAR.len and abs(angle_difference(UP, rel.angle())) < ROAR.cone: g.stun(e, ROAR.stun)
	k.roar_fx = 0.3

## 화염(기본·쓸기)·비상의 불길·잿불·불붙은 창
func _update_fire(g, p, dt: float, dr: Vector2) -> void:
	var k: Dictionary = p.kit
	if k.breath > 0.0:
		k.breath -= dt
		k.breath_t += dt
		var ang: float = UP
		var half: float = 0.34
		var len: float = 300.0
		var dps: float = 380.0
		if p.up.sweep > 0:
			ang = UP + SWEEP.amp * sin(TAU * k.breath_t / SWEEP.period)
			half = SWEEP.half; len = SWEEP.len; dps = SWEEP.dps
		_cone(g, p, dr, ang, half, len, dps * dt, "burst")
		k.cone_now = {"ang": ang, "half": half, "len": len}
		# 화염 그림: 불꽃을 부채꼴로 굵게 뿜는다 (그림만)
		k.puff_cd -= dt
		while k.puff_cd <= 0.0:
			k.puff_cd += 0.012
			k.n += 1
			g.add_shot({"x": dr.x, "y": dr.y - 10.0, "ang": ang + g.vrng.randf_range(-half, half), "sp": g.vrng.randf_range(380.0, 520.0) * len / 300.0,
				"dmg": 0.0, "r": -999.0, "sc": g.vrng.randf_range(1.4, 2.8), "life": 0.6, "seed": k.n % 5, "owner": -1, "draw": k.draw_flame})
		if k.breath <= 0.0 and p.up.embers > 0:
			k.ember_cone = {"x": dr.x, "y": dr.y, "ang": k.cone_now.ang, "half": k.cone_now.half, "len": k.cone_now.len, "t": EMBERS.t}
	# 잿불: 화염 자리(부채꼴) 또는 비상 불길 자리에 남아 탄을 지운다
	var ec: Dictionary = k.ember_cone
	if not ec.is_empty():
		ec.t -= dt
		_cone(g, p, Vector2(ec.x, ec.y), ec.ang, ec.half, ec.len, 0.0, "burst")
		if ec.t <= 0.0:
			if p.up.embers >= 2:
				for i in EMBERS.n:
					var u: float = (i % 4 + 0.5) / 4.0
					var a: float = ec.ang + ec.half * ((i / 4) / 1.5 - 1.0)
					var q: Vector2 = Vector2(ec.x, ec.y) + Vector2(cos(a), sin(a)) * ec.len * u
					g.add_shot(_flame(g, p, q + Vector2(0, 6), a, {"dmg": EMBERS.dmg, "turn": 6.0, "range": 480.0, "src": "burst", "lock": -1}))
			k.ember_cone = {}
	for ln in k.lines:
		ln.t -= dt
		for b in g.bul:
			if b.dead or not ln.clear: continue
			var q2 := Vector2(b.x, b.y)
			if Geometry2D.get_closest_point_to_segment(q2, ln.a, ln.b).distance_to(q2) < ln.w + b.b.r: g.block_bullet(b)
		for e in g.foes:
			if e.dead: continue
			var q3 := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q3, ln.a, ln.b).distance_to(q3) < ln.w + e.r: g.hurt(e, ln.dps * dt, p.idx, ln.src)
		if ln.t <= 0.0 and ln.get("ember", false) and p.up.embers > 0:
			ln.ember = false
			k.lines.append({"a": ln.a, "b": ln.b, "w": ln.w, "t": EMBERS.t, "dps": 0.0, "clear": true, "src": "burst", "last": p.up.embers >= 2})
		if ln.t <= 0.0 and ln.get("last", false):
			for i in 4:
				g.add_shot(_flame(g, p, ln.a.lerp(ln.b, (i + 0.5) / 4.0), UP, {"dmg": EMBERS.dmg, "turn": 6.0, "range": 480.0, "src": "burst", "lock": -1}))
	k.lines = k.lines.filter(func(ln): return ln.t > 0.0)

## 버스트: 커진 용의 화염. 용이 크게 자라 앞으로 화염을 내뿜는다. (변형: 비상, 화염 쓸기)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.35
	if p.up.soar > 0:
		k.soar = SOAR.t * p.mods.bdur
		p.dash_cd = 0.0
		return
	k.breath = 2.4 * p.mods.bdur
	k.breath_t = 0.0
	k.puff_cd = 0.0

## 대시: 돌진 찌르기. 이번 돌진에 맞힌 적을 비운다.
func on_dash(_g, p) -> void:
	var k: Dictionary = p.kit
	k.lanced = {}
	k.lance_fx = 0.0
	k.chain_on = k.chain_win > 0.0
	k.chain_win = 0.0
	if not k.chain_on: k.chain = 0

## 돌진 중 창끝 자리. 몸은 run.gd 의 돌진(charge)과 같은 길로 움직인다 (게스트 화면의 상대 기체도 같게 보이도록 직접 계산)
func _lance(g, p, k: float) -> Array:
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	var body: Vector2 = g.dash_at(p, k)
	var reach: float = LANCE_AHEAD * clamp(k * 3.0, 0.0, 1.0)
	return [body, body + dir * (16.0 + reach), dir]

## 돌진하는 동안: 출발점부터 지금 창끝까지 닿은 적을 한 번씩 꿰뚫는다 (피해는 g.hurt 가 호스트만 준다)
func dash_tick(g, p, k: float) -> void:
	var kit: Dictionary = p.kit
	var l: Array = _lance(g, p, k)
	var a: Vector2 = p.dash_from
	var tip: Vector2 = l[1]
	var dmg: float = LANCE_DMG
	if kit.soar > 0.0: dmg *= SOAR.k
	if kit.get("chain_on", false): dmg *= CHAIN.k
	var first: bool = kit.lanced.is_empty()
	for e in g.foes:
		if e.dead or kit.lanced.has(e.id): continue
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), a, tip)
		if q.distance_to(Vector2(e.x, e.y)) < e.r + LANCE_W:
			kit.lanced[e.id] = true
			kit.hit[e.id] = g.time
			g.hurt(e, dmg, p.idx, "dash")
			_signal(p, e)
			if p.up.flamelance >= 2:
				kit.burns[e.id] = {"e": e, "t": FLANCE.burn_t}
				_excite(p, FLANCE.excite, FLANCE.fast)
			if g.fx.size() < 60: g.add_fx("hit", q.x, q.y, p.fx)
	if first and not kit.lanced.is_empty(): _grit(p)
	if k >= 1.0:
		kit.lance_fx = 0.16
		if g.fx.size() < 60: g.add_fx("hit", tip.x, tip.y, p.fx)

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	var tip: Vector2 = _lance(g, p, 1.0)[1]
	if k.soar > 0.0:
		k.lines.append({"a": p.dash_from, "b": tip, "w": SOAR.w, "t": SOAR.fire_t, "dps": SOAR.dps, "clear": true, "src": "burst", "ember": true})
	if p.up.flamelance > 0:
		k.lines.append({"a": p.dash_from, "b": tip, "w": FLANCE.w, "t": FLANCE.t, "dps": FLANCE.dps, "clear": false, "src": "dash"})
	# 연환 찌르기: 꿰뚫었으면 곧바로 다시 (세 번까지)
	if p.up.chain > 0 and k.soar <= 0.0:
		if not k.lanced.is_empty() and k.chain < CHAIN.max - 1:
			k.chain += 1
			k.chain_win = CHAIN.win
			p.dash_cd = 0.0
		else:
			k.chain = 0
			p.dash_cd = g.dash_wait(p) * CHAIN.cd_k

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 불길 줄 (비상·불붙은 창·잿불)
	for ln in k.lines:
		var la: float = clamp(ln.t * 2.0, 0.0, 1.0)
		var col: Color = FLAME if ln.dps > 0.0 else Color(0.9, 0.3, 0.15)
		D.streak(c, ln.a, ln.b, col, la * (0.8 if ln.dps > 0.0 else 0.4), ln.w * 0.5)
		if ln.dps <= 0.0:
			for j in 5:
				var q: Vector2 = ln.a.lerp(ln.b, fmod(j * 0.21 + g.time * 0.3, 1.0))
				D.dot(c, Rect2(roundf(q.x), roundf(q.y), 1, 1), Color(1.0, 0.45, 0.2, la), 1.0)
	# 잿불 부채꼴: 깜빡이는 붉은 점
	if not k.ember_cone.is_empty():
		var ec: Dictionary = k.ember_cone
		var ea: float = clamp(ec.t, 0.0, 1.0)
		for j in 18:
			var u: float = fmod(j * 0.37, 1.0)
			var a: float = ec.ang + ec.half * (fmod(j * 0.61, 2.0) - 1.0)
			var q: Vector2 = Vector2(ec.x, ec.y) + Vector2(cos(a), sin(a)) * ec.len * (0.15 + 0.85 * u)
			if int(g.time * 8.0 + j) % 3 != 0: D.dot(c, Rect2(roundf(q.x), roundf(q.y), 2, 2), Color(1.0, 0.4, 0.15, ea), 0.6)
	# 모으는 창: 치켜든 창이 모인 만큼 길고 밝아지고, 가득 차면 창끝이 반짝인다
	if k.chg > 0.0 and p.dash_t <= 0.0:
		var b0 := Vector2(p.x - 3.0, p.y - 12.0)
		var tp := b0 + Vector2(0, -(14.0 + 16.0 * k.chg))
		D.streak(c, b0, tp, STEEL, 0.4 + 0.6 * k.chg, 1.0 + 1.5 * k.chg)
		c.draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -7), tp + Vector2(2.5, 0), tp + Vector2(0, 2), tp + Vector2(-2.5, 0)]), Color.WHITE if k.chg >= 1.0 else D.tc(STEEL))
		D.ring(c, Vector2(p.x, p.y + 2.0), 16.0, STEEL, 0.35 + 0.4 * k.chg, PI / 2.0 - PI * 0.4 * k.chg, PI / 2.0 + PI * 0.4 * k.chg, 1.5)
		if k.chg >= 1.0: D.ring(c, tp, 5.0 + 1.5 * sin(g.time * 18.0), Color.WHITE, 0.7, 0.0, TAU, 1.0)
	# 돌진 찌르기: 몸 앞으로 뻗은 창 빛줄기와 창끝. 끝나는 순간 창끝이 한 번 더 번쩍인다
	if p.dash_t > 0.0 or k.lance_fx > 0.0:
		var l: Array = _lance(g, p, g.dash_k(p) if p.dash_t > 0.0 else 1.0)
		var dir: Vector2 = l[2]
		var a2: float = 1.0 if p.dash_t > 0.0 else k.lance_fx / 0.16
		D.streak(c, l[0] + dir * 4.0, l[1], STEEL, a2, 2.0)
		var th: Dictionary = p.fx["celes-thrust"]
		var fr: int = int(g.dash_k(p) * (th.n - 1)) if p.dash_t > 0.0 else th.n - 1
		D.fx_rot(c, th, fr, dir.angle(), l[1].x - dir.x * 8.0, l[1].y - dir.y * 8.0, Color(0.75, 0.9, 1.2, a2))
	if k.chain_win > 0.0: D.ring(c, Vector2(p.x, p.y - 14.0), 4.0, STEEL, 0.9, 0.0, TAU, 1.0)
	# 창 찌르기: 루카 앞으로 뻗는 빛줄기와 창끝
	if k.thrust > 0.0:
		var a: float = k.thrust / 0.14
		var tip: float = k.tip * (1.0 - a * a * 0.6)
		var base := Vector2(p.x - 3.0, p.y - 14.0)
		var dv := Vector2(cos(k.thrust_a), sin(k.thrust_a))
		D.streak(c, base, base + dv * tip, STEEL, 0.5 + 0.5 * a, 1.5)
		var th: Dictionary = p.fx["celes-thrust"]
		D.fx_rot(c, th, mini(int((1.0 - a) * th.n), th.n - 1), k.thrust_a, base.x + dv.x * (tip - 8.0), base.y + dv.y * (tip - 8.0), Color(0.75, 0.9, 1.2))
	# 창끝: 끝에 걸린 자리가 번쩍인다
	if not k.tip_fx.is_empty():
		var tk: float = k.tip_fx.t / 0.16
		D.ring(c, Vector2(k.tip_fx.x, k.tip_fx.y), 4.0 + 8.0 * (1.0 - tk), Color.WHITE, tk, 0.0, TAU, 1.5)
	# 새끼 용: 어깨 위에서 날갯짓한다. 화염을 뿜는 동안과 비상 중에는 커진다. 무럭무럭 단계만큼 조금 크다
	var dr: Vector2 = _perch(g, p)
	var dk: Dictionary = p.fx["luka-drake"]
	var sc: float = 1.0 + 0.15 * _stage(p) + 1.2 * k.grow
	D.fx_frame(c, dk, D.loop_frame(g, dk), dr.x, dr.y + 4.0 * k.grow, sc)
	if k.excite > 0.0: D.ring(c, dr, 10.0 * sc, FLAME, 0.3, 0.0, TAU, 1.0)
	for i in k.grit:
		var ga: float = g.time * 4.0 + i * TAU / GRIT.max
		D.dot(c, Rect2(roundf(dr.x + cos(ga) * 9.0), roundf(dr.y + sin(ga) * 9.0), 1, 1), FLAME, 1.0)
	if k.roar_fx > 0.0:
		var ra: float = 1.0 - k.roar_fx / 0.3
		D.ring(c, Vector2(p.x, p.y), lerp(8.0, ROAR.r2 if p.up.roar >= 2 else ROAR.r, ra), FLAME, 1.0 - ra, 0.0, TAU, 2.0)
	if k.jbreath > 0.0:
		D.ring(c, dr, JOINT.len * 0.5, FLAME, k.jbreath / JOINT.t * 0.6, UP - JOINT.half, UP + JOINT.half, 3.0)
