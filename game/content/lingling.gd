# 링링 — 묘지기 강시. 시오리와 티격태격하는 사이 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# '혼'을 모아 다음 첫 혼불을 크게 키운다. 저속 중에는 쏘지 않고 혼을 모으고, 탄을 스쳐도 조금 모인다.
# 버스트로 지운 탄만큼 혼을 얻는다. 대시는 폴짝 뛰어오르는 도약이고, 내려앉은 자리의 적에게 피해를 준다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/ling-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const JADE := Color("4fe0b8")
# 혼불 한 알 피해와 발사 간격
const ORB_DMG := 4.6
const ORB_GAP := 0.15
# 혼: 저속 중 초당 모이는 양, 스칠 때 모이는 양. ready 이상 모이면 다음 첫 혼불이 커진다(쏘면 혼을 다 쓴다)
# 큰 혼불의 덤 피해 = SOUL_DMG × 혼(0~1). 저속으로 쏘지 않은 동안 잃는 화력(약 61/초)과 비슷하게 돌려받도록
# SOUL_RATE × SOUL_DMG ≈ 70 으로 잡았다 (임시값)
const SOUL_RATE := 0.5
const SOUL_GRAZE := 0.035
const SOUL_READY := 0.3
const SOUL_DMG := 140.0
# 버스트로 지운 탄 하나당 얻는 혼 (임시값: 50개면 가득)
const SOUL_PER_CLEAR := 0.02
# 도약 착지 충격: 반지름과 적 하나당 피해 (대시 한 번에 기본 공격 약 1초치, 임시값)
const LAND_R := 16.0
const LAND_DMG := 50.0
# 강화 수치 (임시값)
const BOUNCE := {"r": 90.0, "k": 0.5}
const SLEEVE := {"spread": 0.95, "turn": 6.0, "k": 1.1}
const DUMP := {"every": 5, "soul": 0.1, "t": 4.0, "pick": 14.0}
const CHILL := {"r": 32.0, "k": 0.5, "per": 0.02, "max": 0.2}
const RAIN := {"max": 10, "fan": 1.05, "k": 1.1}
const CHAIN := {"r": 60.0, "n": 2, "t": 3.0, "vuln": 0.25}
const OVER := {"cap": 1.5, "every": 0.3, "cost": 0.05, "r": 14.0}
const HORDE := {"n": 6, "t": 4.0, "every": 0.5, "hop": 50.0, "r": 14.0, "dmg": 11.0}
const FEAST := {"t": 5.0, "every": 0.6, "soul": 0.5, "clear_cd": 0.2, "orb": 6.0}
const HOP3 := {"r": 13.0, "dmg": 22.0}
const HEAVY := {"r": 26.0, "pool_t": 1.5, "pool_r": 20.0, "soul": 0.03}
const STIFF := {"still": 1.0, "cd": 6.0, "soul": 0.15}
# ── 상점 카드 (extras)
# 발 구르기: 혼을 SOUL_READY 이상 모아 뛰면 착지에 모두 쏟는다. 반지름 r, 더하는 피해 = dmg × 혼
const STOMP := {"r": 36.0, "dmg": 200.0}
# 혼불 자국: 혼 full 이상으로 쏜 큰 혼불에 맞은 적은 t 초 동안 혼불 피해 +k(단계별)
const SCAR := {"full": 0.95, "t": 5.0, "k": [0.25, 0.4]}
# 진화 '혼백 폭발'(넘치는 혼 + 혼 사슬): 큰 혼불 피해 k 배. 맞으면 터져 혼 조각 n 개가 다른 적을 쫓는다(한 조각 = 큰 혼불 피해 × share) (임시값)
const SHATTER := {"k": 1.15, "n": 4, "share": 0.25, "range": 200.0}

var id := "lingling"
var name := "링링"
var title := "묘지기 강시"
var asset := "lingling"
var color := Color("4fe0b8")
var unlock := true          # 차원석으로 해금
# 대시: 폴짝 뛰는 도약 (run.gd 의 대시 방식 틀). 착지는 on_dash_end
var dash := {"kind": "leap"}
var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"이겼다! 시오리, 오늘 밥은 내가 산다.\"", "lose": "\"아직 안 끝났어. ……밥 한 그릇만 먹고 다시 간다.\""}
var info := {
	"world": "저승 등불 거리의 하늘",
	"intro": "저승 등불 거리의 묘지를 지키는 강시. 몸은 차갑지만 밝고, 먹는 일과 함께 먹을 사람을 아낀다. 하늘이 이어진 김에 다른 세계를 실컷 구경하고, 균열도 막아 볼 생각이다. 시오리와는 만나기만 하면 티격태격한다.",
	"trait": "혼을 모았다가 한 방에 쏟는다. 저속으로 숨을 고를수록 다음 한 발이 세다.",
	"skills": [
		["기본 공격", "혼불. 적을 천천히 따라간다. 혼이 어느 정도 모여 있으면 다음 첫 혼불이 모인 혼만큼 커지고 세진다. 쏘면 혼을 다 쓴다."],
		["보조", "혼 모으기. 저속 중에는 혼불을 쏘지 않고 혼을 계속 모은다. 탄을 스쳐도 조금 모인다."],
		["버스트", "혼 폭발. 주위에 큰 혼의 고리가 터져 탄을 지운다. 지운 탄만큼 혼을 얻는다."],
		["대시", "도약. 폴짝 뛰어올라 내려앉으며, 내려앉은 자리의 적에게 피해를 준다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "bounce_orb", "branch": "기본 · 변형", "cat": "atk", "name": "콩콩 혼불", "max": 1,
			"desc": func(_lv): return "혼불이 적을 맞히면 콩 튀어 올라 가까운 다른 적에게 한 번 더 뛰어든다(두 번째는 절반 피해)."},
		{"id": "sleeve", "branch": "기본 · 변형", "cat": "atk", "name": "펄럭 소매", "max": 1,
			"desc": func(_lv): return "혼불이 소매에서 양옆으로 크게 휘어 나가 화면 끝까지 따라간다. 혼불 피해 +10%."},
		{"id": "dumpling", "branch": "기본", "cat": "util", "name": "배고픈 혼불", "max": 2,
			"desc": func(lv): return "혼불로 적을 5마리 쓰러뜨릴 때마다 만두가 떨어진다. 주우면 혼 +0.1." + (" 그리고 4초 동안 혼불 한 알 더, 스치면 혼 두 배." if lv >= 2 else "")},
		{"id": "chill", "branch": "보조 · 변형", "cat": "util", "name": "저승 한기", "max": 1,
			"desc": func(_lv): return "저속 중 가까운 적 탄이 절반 속도로 느려지고, 그 탄에서 혼을 빨아들인다."},
		{"id": "soul_rain", "branch": "보조 · 변형", "cat": "atk", "name": "혼 소나기", "max": 1, "excl": ["soul_chain"],
			"desc": func(_lv): return "큰 혼불 대신 모은 혼을 작은 혼불 소나기로 흩뿌린다(혼 0.1당 1알, 피해 총합 110%)."},
		{"id": "soul_chain", "branch": "보조 · 변형", "cat": "atk", "name": "혼 사슬", "max": 1, "excl": ["soul_rain"],
			"desc": func(_lv): return "큰 혼불이 맞은 적과 둘레 적 2마리를 3초 사슬로 묶는다. 묶인 적은 받는 피해 +25%(보스는 피해만)."},
		{"id": "overflow", "branch": "보조", "cat": "atk", "name": "넘치는 혼", "max": 2,
			"desc": func(lv): return "혼을 1.5까지 모아 더 큰 혼불을 쏜다." + (" 가득하면 몸 둘레 혼불꽃이 닿는 탄을 태운다(혼 소모)." if lv >= 2 else "")},
		{"id": "jiangshi_horde", "branch": "버스트 · 변형", "cat": "atk", "name": "강시 떼", "max": 1,
			"desc": func(_lv): return "혼 폭발 대신 꼬마 강시 여섯이 4초 동안 적에게 폴짝폴짝 뛰어가 내려앉으며 치고 탄을 지운다."},
		{"id": "feast", "branch": "버스트", "cat": "atk", "name": "만두 한 상", "max": 2,
			"desc": func(lv): return "버스트 뒤 5초 동안 0.6초마다 큰 혼불이 함께 나간다." + (" 그동안 스친 탄은 혼불이 되어 적을 노린다." if lv >= 2 else "")},
		{"id": "three_hops", "branch": "대시 · 변형", "cat": "atk", "name": "강시 뜀", "max": 1, "excl": ["lingling_stomp"],
			"desc": func(_lv): return "대시가 낮은 도약 세 번으로 바뀌고, 내려앉을 때마다 충격(%d)." % HOP3.dmg},
		{"id": "heavy_land", "branch": "대시", "cat": "util", "name": "무거운 착지", "max": 2,
			"desc": func(lv): return "착지 충격이 넓어지고 그 안의 적 탄을 지운다." + (" 착지 자리에 혼 웅덩이가 남아 들어온 탄을 혼으로 바꾼다." if lv >= 2 else "")},
		{"id": "stiff", "branch": "특성", "cat": "def", "name": "강시 경직", "max": 1,
			"desc": func(_lv): return "저속으로 1초 가만히 있으면 몸이 굳어 탄 한 발을 버티고 혼 +0.15. 다시 굳기까지 6초."},
		# 진화: 넘치는 혼과 혼 사슬을 모두 최대로 모으면 나온다
		{"id": "evo_lingling", "branch": "진화", "cat": "atk", "name": "혼백 폭발", "max": 1, "evo": ["overflow", "soul_chain"],
			"desc": func(_lv): return "큰 혼불 피해 +%d%%. 맞으면 터져 혼 조각 %d개가 다른 적을 쫓는다(조각마다 %d%%)." % [roundi((SHATTER.k - 1.0) * 100.0), SHATTER.n, roundi(SHATTER.share * 100.0)]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "lingling_stomp", "branch": "대시 · 변형", "cat": "atk", "name": "발 구르기", "max": 1, "excl": ["three_hops"],
			"desc": func(_lv): return "혼을 모아 뛰면 착지에 모두 쏟는다. 충격이 넓어지고, 혼이 가득하면 피해 +%d. 큰 혼불은 나가지 않는다." % STOMP.dmg},
		{"id": "lingling_scar", "branch": "기본", "cat": "atk", "name": "혼불 자국", "max": 2,
			"desc": func(lv): return "혼을 가득 모은 큰 혼불에 맞은 적은 %d초 동안 혼불 피해를 %d%% 더 받는다." % [SCAR.t, roundi(SCAR.k[lv - 1] * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "soul": 0.0, "n": 0, "land": 0.0, "hit": {}, "kills": 0, "dumps": [], "full_t": 0.0,
		"chains": [], "over_cd": 0.0, "horde": [], "feast": 0.0, "feast_cd": 0.0, "graze_cd": 0.0, "hop_i": 0,
		"pools": [], "still": 0.0, "stiff_cd": 0.0, "lands": [], "scar": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_orb = func(c, s): D.fx_frame(c, fxs["ling-orb"], D.loop_frame(g, fxs["ling-orb"], s.seed), s.x, s.y, s.get("sc", 1.0))
	# 혼불이 맞힌 적을 적어 둔다 (만두: 처치 직전에 맞힌 적만 센다. 게스트는 처치에 쏜 사람이 없어 이렇게 센다)
	k.orb_hit = func(s, e):
		k.hit[e.id] = g.time
		if p.up.bounce_orb > 0 and not s.get("big", false) and not s.get("bounced", false):
			var nx = null
			var bd: float = BOUNCE.r
			for f in g.foes:
				if f.dead or f == e: continue
				var d: float = Vector2(f.x - e.x, f.y - e.y).length()
				if d < bd: bd = d; nx = f
			if nx:
				s.bounced = true
				s.pen = 1
				s.lock = nx.id
				s.turn = 6.0
				s.ang = -PI / 2.0 + (0.6 if nx.x > e.x else -0.6)
				s.dmg_next = s.dmg * BOUNCE.k
				s.on_hit = k.orb_hit2
		if s.get("full", false): k.scar[e.id] = g.time + SCAR.t
		elif p.up.lingling_scar > 0 and not s.get("big", false) and k.scar.get(e.id, 0.0) > g.time: s.dmg *= 1.0 + SCAR.k[p.up.lingling_scar - 1]
	k.orb_hit2 = func(s, e):
		k.hit[e.id] = g.time
		if s.has("dmg_next"): s.dmg = s.dmg_next
	k.big_hit = func(s, e):
		k.hit[e.id] = g.time
		if s.get("full", false): k.scar[e.id] = g.time + SCAR.t
		# 혼백 폭발: 터지며 혼 조각이 흩어져 가까운 다른 적들을 나눠 쫓는다 (맞은 적은 건너뛴다. 다른 적이 없으면 조각도 없다)
		if p.up.get("evo_lingling", 0) > 0:
			g.add_fx("hit", e.x, e.y, p.fx)
			var others: Array = []
			for f in g.foes:
				if f.dead or f == e or f.y < -4.0: continue
				var d: float = Vector2(f.x - e.x, f.y - e.y).length()
				if d < SHATTER.range: others.append([d, f])
			others.sort_custom(func(a, b): return a[0] < b[0])
			if not others.is_empty():
				for i in SHATTER.n:
					var f = others[i % others.size()][1]
					g.add_shot(_orb(g, p, s.x, s.y, UP + TAU * (i + 0.5) / SHATTER.n, {"sp": 240.0, "dmg": s.dmg * SHATTER.share, "turn": 6.0, "range": SHATTER.range,
						"life": 1.6, "sc": 1.1, "src": "sub", "bounced": true, "on_hit": k.orb_hit2, "skip": {e.id: true}, "lock": f.id}))
		if p.up.soul_chain > 0:
			var ids: Array = [e.id]
			g.stun(e, CHAIN.t); g.vuln(e, CHAIN.t, CHAIN.vuln)
			for f in g.foes:
				if ids.size() > CHAIN.n or f.dead or f == e: continue
				if Vector2(f.x - e.x, f.y - e.y).length() < CHAIN.r:
					ids.append(f.id)
					g.stun(f, CHAIN.t); g.vuln(f, CHAIN.t, CHAIN.vuln)
			k.chains.append({"ids": ids, "t": CHAIN.t})
	g.on("graze", func(q, b):
		if q != p: return
		var gain: float = SOUL_GRAZE * (2.0 if k.full_t > 0.0 else 1.0)
		k.soul = min(_cap(p), k.soul + gain)
		# 만두 한 상 2단계: 배부른 동안 스친 탄이 혼불이 된다
		if p.up.feast >= 2 and k.feast > 0.0 and k.graze_cd <= 0.0:
			k.graze_cd = FEAST.clear_cd
			var at := Vector2(p.x, p.y)
			if b and not b.dead:
				at = Vector2(b.x, b.y)
				if g.auth: g.clear_bullet(b)
			k.n += 1
			g.add_shot({"x": at.x, "y": at.y, "ang": UP, "sp": 260.0, "dmg": FEAST.orb, "r": 4.0, "turn": 4.0, "range": 420.0,
				"seed": k.n % 5, "owner": p.idx, "src": "main", "draw": k.draw_orb}))
	g.on("kill", func(e, _o = null):
		if p.up.dumpling <= 0 or not k.hit.has(e.id) or g.time - k.hit[e.id] > 0.3: return
		k.hit.erase(e.id)
		k.kills += 1
		if k.kills % DUMP.every == 0: k.dumps.append({"x": e.x, "y": e.y, "t": 0.0}))

func _cap(p) -> float:
	return OVER.cap if p.up.overflow > 0 else 1.0

func _orb(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 360.0, "dmg": ORB_DMG, "r": 4.0, "turn": 2.0, "range": 240.0, "seed": k.n % 5,
		"owner": p.idx, "src": "main", "draw": k.draw_orb, "on_hit": k.orb_hit}
	s.merge(o, true)
	return s

## 큰 혼불 (혼 sv 만큼). 혼 소나기면 작은 혼불 여럿으로 흩뿌린다
func _big(g, p, sv: float) -> void:
	var k: Dictionary = p.kit
	var full: bool = p.up.lingling_scar > 0 and sv >= SCAR.full
	var mul: float = SLEEVE.k if p.up.sleeve > 0 else 1.0
	var total: float = (ORB_DMG + SOUL_DMG * sv) * mul * (SHATTER.k if p.up.get("evo_lingling", 0) > 0 else 1.0)
	if p.up.soul_rain > 0:
		var n: int = clampi(int(sv * 10.0), 1, RAIN.max)
		for i in n:
			var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
			g.add_shot(_orb(g, p, p.x, p.y - 16.0, UP + o * RAIN.fan, {"sp": 300.0, "dmg": total * RAIN.k / n, "turn": 4.0, "range": 420.0,
				"sc": 1.0 + 0.4 * min(sv, 1.0), "src": "sub", "big": true, "full": full}))
		return
	g.add_shot(_orb(g, p, p.x, p.y - 16.0, UP, {"sp": 300.0, "dmg": total, "r": 4.0 + 5.0 * sv, "sc": 1.2 + 1.3 * sv, "turn": 3.0,
		"range": 420.0, "src": "sub", "big": true, "full": full, "on_hit": k.big_hit}))

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.land = max(0.0, k.land - dt)
	k.full_t = max(0.0, k.full_t - dt)
	k.feast = max(0.0, k.feast - dt)
	k.graze_cd -= dt
	if k.scar.size() > 40:
		for eid in k.scar.keys():
			if k.scar[eid] < g.time: k.scar.erase(eid)
	var cap: float = _cap(p)
	# 보조: 저속 중에는 쏘지 않고 혼을 모은다 (대시 중에는 모으지 않는다)
	var gather: bool = p.focus_in and p.firing
	if gather: k.soul = min(cap, k.soul + SOUL_RATE * dt)
	# 저승 한기: 저속 중 가까운 탄을 늦추고(호스트가 위치를 되돌린다) 그 탄에서 혼을 빨아들인다
	if p.up.chill > 0 and p.focus_in:
		var nb := 0
		for b in g.bul:
			if b.dead or Vector2(b.x - p.x, b.y - p.y).length() > CHILL.r: continue
			nb += 1
			if g.auth:
				b.x -= cos(b.ang) * b.sp * dt * CHILL.k
				b.y -= sin(b.ang) * b.sp * dt * CHILL.k
		k.soul = min(cap, k.soul + min(CHILL.max, CHILL.per * nb) * dt)
	# 기본 공격: 혼불. 혼이 SOUL_READY 이상이면 큰 혼불이 함께 나간다
	k.fire_cd -= dt
	if not p.firing or gather: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += ORB_GAP * p.mods.rate
		var n: int = 2 + (1 if k.full_t > 0.0 else 0)
		for i in n:
			var o: float = i - (n - 1) / 2.0
			if p.up.sleeve > 0:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				g.add_shot(_orb(g, p, p.x + side * 8.0, p.y - 10.0, UP + side * SLEEVE.spread, {"dmg": ORB_DMG * SLEEVE.k, "turn": SLEEVE.turn, "range": 600.0}))
			else:
				g.add_shot(_orb(g, p, p.x + o * 8.0, p.y - 14.0, UP + o * 0.13))
		if k.soul >= SOUL_READY:
			var sv: float = k.soul
			k.soul = 0.0
			_big(g, p, sv)
	# 만두 한 상: 배부른 동안 0.6초마다 큰 혼불 (모아 둔 혼은 그대로)
	if k.feast > 0.0 and p.firing:
		k.feast_cd -= dt
		if k.feast_cd <= 0.0:
			k.feast_cd = FEAST.every
			_big(g, p, FEAST.soul)
	# 넘치는 혼 2단계: 가득하면 몸 둘레 불꽃이 탄을 태운다
	k.over_cd -= dt
	if p.up.overflow >= 2 and k.soul >= OVER.cap - 0.001 and k.over_cd <= 0.0:
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < OVER.r + b.b.r:
				g.block_bullet(b)
				k.soul -= OVER.cost
				k.over_cd = OVER.every
				break
	_update_extras(g, p, dt)

## 만두·사슬·강시 떼·웅덩이·경직
func _update_extras(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var cap: float = _cap(p)
	for d in k.dumps:
		d.t += dt
		d.y += 30.0 * dt
		if Vector2(d.x - p.x, d.y - p.y).length() < DUMP.pick:
			d.t = 99.0
			k.soul = min(cap, k.soul + DUMP.soul)
			if p.up.dumpling >= 2: k.full_t = DUMP.t
			g.add_fx("hit", d.x, d.y, p.fx)
	k.dumps = k.dumps.filter(func(d): return d.t < 3.0 and d.y < g.H + 10.0)
	for ch in k.chains: ch.t -= dt
	k.chains = k.chains.filter(func(ch): return ch.t > 0.0)
	# 꼬마 강시: 0.5초마다 가까운 적 쪽으로 뛰어 내려앉는다
	for m in k.horde:
		m.t -= dt
		m.hk = min(1.0, m.hk + dt / 0.3)
		m.x = lerp(m.fx, m.tx, m.hk); m.y = lerp(m.fy, m.ty, m.hk)
		if m.hk >= 1.0 and not m.landed:
			m.landed = true
			for e in g.foes:
				if not e.dead and Vector2(e.x - m.x, e.y - m.y).length() < HORDE.r + e.r: g.hurt(e, HORDE.dmg, p.idx, "burst")
			for b in g.bul:
				if not b.dead and Vector2(b.x - m.x, b.y - m.y).length() < HORDE.r + b.b.r: g.block_bullet(b)
		m.cd -= dt
		if m.cd <= 0.0:
			m.cd = HORDE.every
			var tgt = g.nearest(m.x, m.y)
			var to := Vector2(m.x, m.y - HORDE.hop)
			if tgt:
				var d := Vector2(tgt.x - m.x, tgt.y - m.y)
				to = Vector2(m.x, m.y) + d.limit_length(HORDE.hop)
			m.fx = m.x; m.fy = m.y; m.tx = clamp(to.x, 4.0, g.W - 4.0); m.ty = clamp(to.y, 4.0, g.H - 4.0)
			m.hk = 0.0; m.landed = false
	k.horde = k.horde.filter(func(m): return m.t > 0.0)
	# 혼 웅덩이: 들어온 탄을 지우고 혼으로
	for pl in k.pools:
		pl.t -= dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - pl.x, b.y - pl.y).length() < HEAVY.pool_r + b.b.r:
				g.block_bullet(b)
				k.soul = min(cap, k.soul + HEAVY.soul)
	k.pools = k.pools.filter(func(pl): return pl.t > 0.0)
	for l in k.lands: l.t -= dt
	k.lands = k.lands.filter(func(l): return l.t > 0.0)
	# 강시 경직: 저속으로 가만히 1초 → 굳는다. 굳은 동안 몸에 닿을 탄 하나를 지운다
	k.stiff_cd = max(0.0, k.stiff_cd - dt)
	if p.up.stiff > 0:
		var still: bool = p.focus_in and p.dash_t <= 0.0 and Vector2(p.x - k.get("px", p.x), p.y - k.get("py", p.y)).length() <= 2.0 * dt
		k.px = p.x; k.py = p.y
		if not still: k.still = 0.0
		elif k.stiff_cd <= 0.0: k.still += dt
		if k.still >= STIFF.still:
			for b in g.bul:
				if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < p.def.stats.hit_r + 3.0 + b.b.r:
					g.block_bullet(b)
					k.soul = min(cap, k.soul + STIFF.soul)
					k.still = 0.0
					k.stiff_cd = STIFF.cd
					g.add_fx("hit", p.x, p.y, p.fx)
					break

## 착지 충격 (반지름 r, 피해 dmg). 무거운 착지면 넓어지고 탄을 지운다
func _land(g, p, at: Vector2, r: float, dmg: float) -> void:
	var k: Dictionary = p.kit
	if p.up.heavy_land > 0:
		r = max(r, HEAVY.r) * (0.7 if p.up.three_hops > 0 else 1.0)
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
		if p.up.heavy_land >= 2: k.pools.append({"x": at.x, "y": at.y, "t": HEAVY.pool_t})
	k.lands.append({"x": at.x, "y": at.y, "r": r, "t": 0.3})
	g.shake = max(g.shake, 0.08)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < r + e.r: g.hurt(e, dmg, p.idx, "dash")

## 버스트: 혼 폭발. 탄을 지우는 고리와 둘레 피해, 사방으로 흩어지는 혼불. 고리가 닿을 탄 수만큼 혼을 얻는다
## (버스트는 호스트·게스트 양쪽에서 불리므로 그 순간 화면의 탄을 세어 양쪽이 같게 얻는다). 변형: 강시 떼
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var reach: float = 440.0 * 0.8
	var n := 0
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < reach: n += 1
	k.soul = min(_cap(p), k.soul + SOUL_PER_CLEAR * n)
	g.add_fx("ling-blast", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 440.0, 0.8)
	g.shake = 0.35
	if p.up.feast > 0:
		k.feast = FEAST.t * p.mods.bdur
		k.feast_cd = 0.0
	if p.up.jiangshi_horde > 0:
		for i in HORDE.n:
			var a: float = TAU * i / HORDE.n
			var x: float = p.x + cos(a) * 14.0
			var y: float = p.y + sin(a) * 14.0
			k.horde.append({"x": x, "y": y, "fx": x, "fy": y, "tx": x, "ty": y, "hk": 1.0, "landed": true,
				"cd": 0.08 * i, "t": HORDE.t * p.mods.bdur})
		return
	for e in g.foes:
		if e.dead: continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		g.hurt(e, 300.0 if d < 70.0 else 120.0, p.idx, "burst")
	# 사방으로 흩어지는 혼불
	for i in 12:
		k.n += 1
		g.add_shot({"x": p.x, "y": p.y, "ang": TAU * i / 12.0, "sp": 220.0, "dmg": 20.0, "r": 6.0, "turn": 3.0, "range": 300.0, "life": 2.0,
			"sc": 1.6, "pen": 3, "seed": i % 5, "owner": p.idx, "src": "burst", "draw": k.draw_orb})

func on_dash(_g, p) -> void:
	p.kit.hop_i = 0

## 강시 뜀: 낮은 도약 세 번. 1/3, 2/3 지점에서 내려앉는다 (마지막은 on_dash_end)
func dash_tick(g, p, kk: float) -> void:
	if p.up.three_hops <= 0: return
	p.hop = absf(sin(kk * PI * 3.0)) * C.LEAP_H * 0.5
	var k: Dictionary = p.kit
	if k.hop_i < 2 and kk >= (k.hop_i + 1) / 3.0:
		k.hop_i += 1
		_land(g, p, g.dash_at(p, k.hop_i / 3.0), HOP3.r, HOP3.dmg)

## 도약 착지: 내려앉은 자리의 작은 범위 적에게만 피해 (피해는 g.hurt 가 호스트에서만 준다)
func on_dash_end(g, p) -> void:
	p.kit.land = 0.3
	if p.up.three_hops > 0: _land(g, p, p.dash_to, HOP3.r, HOP3.dmg)
	elif p.up.lingling_stomp > 0 and p.kit.soul >= SOUL_READY:
		var sv: float = p.kit.soul
		p.kit.soul = 0.0
		g.add_fx("ling-blast", p.dash_to.x, p.dash_to.y, p.fx)
		_land(g, p, p.dash_to, STOMP.r, LAND_DMG + STOMP.dmg * sv)
	else: _land(g, p, p.dash_to, LAND_R, LAND_DMG)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var orb: Dictionary = p.fx["ling-orb"]
	# 만두: 하얀 동그라미에 주름
	for d in k.dumps:
		var q := Vector2(roundf(d.x), roundf(d.y))
		D.dot(c, Rect2(q.x - 3.0, q.y - 2.0, 6, 4), Color("fff4e0"), 1.0)
		D.dot(c, Rect2(q.x - 2.0, q.y - 3.0, 4, 1), Color("fff4e0"), 1.0)
		D.dot(c, Rect2(q.x - 1.0, q.y - 2.0, 2, 1), Color("d8b890"), 1.0)
	# 혼불 자국: 적 둘레를 도는 옥빛 호 (1초 남으면 깜빡인다)
	for eid in k.scar:
		var left: float = k.scar[eid] - g.time
		var se = g._foe_by_id.get(eid)
		if left <= 0.0 or se == null or se.dead or (left < 1.0 and int(g.time * 10.0) % 2 == 0): continue
		for j in 2: D.ring(c, Vector2(se.x, se.y), se.r + 4.0, JADE, 0.7, g.time * 4.0 + j * PI, g.time * 4.0 + j * PI + 1.1, 1.5)
	# 혼 사슬: 묶인 적 사이를 옥빛 선으로
	for ch in k.chains:
		var pts: Array = []
		for id in ch.ids:
			var e = g._foe_by_id.get(id)
			if e and not e.dead: pts.append(Vector2(e.x, e.y))
		for i in range(1, pts.size()):
			c.draw_line(pts[0], pts[i], D.tc(Color(JADE, 0.6 * clamp(ch.t, 0.0, 1.0))), 1.0)
		for q in pts: D.ring(c, q + Vector2(0, 6), 5.0, JADE, 0.7, 0.0, TAU, 1.0)
	# 꼬마 강시: 옥빛 반투명 실루엣 (도약 높이만큼 띄운다)
	for m in k.horde:
		var hy: float = sin(m.hk * PI) * 6.0
		var q := Vector2(roundf(m.x), roundf(m.y - hy))
		var col := Color(JADE, 0.75)
		D.dot(c, Rect2(q.x - 2.0, q.y - 5.0, 4, 4), col, 1.0)
		D.dot(c, Rect2(q.x - 3.0, q.y - 1.0, 6, 5), col, 1.0)
		D.dot(c, Rect2(q.x + 1.0, q.y - 2.0, 4, 1), col, 1.0)
		D.dot(c, Rect2(q.x - 3.0, q.y - 6.0, 6, 1), Color("1a6a58"), 1.0)
	for pl in k.pools:
		D.ring(c, Vector2(pl.x, pl.y + 3.0), HEAVY.pool_r, JADE, 0.5 * clamp(pl.t, 0.0, 1.0), 0.0, TAU, 1.0)
	# 착지 충격: 내려앉은 자리에서 퍼지는 옥빛 고리 (피해 범위만큼)
	for l in k.lands:
		var a: float = 1.0 - l.t / 0.3
		var at := Vector2(l.x, l.y + 4.0)
		D.ring(c, at, lerp(6.0, l.r + 6.0, a), JADE, 1.0 - a, 0.0, TAU, 2.0)
		D.ring(c, at, lerp(3.0, l.r * 0.6, a), Color("c8fff0"), (1.0 - a) * 0.8, 0.0, TAU, 1.0)
	# 도약 중: 내려앉을 자리 표시
	if p.dash_t > 0.0 and p.dash_kind == "leap":
		D.ring(c, Vector2(p.dash_to.x, p.dash_to.y + 4.0), LAND_R * 0.6, JADE, 0.35 + 0.4 * g.dash_k(p), 0.0, TAU, 1.0)
	# 저승 한기: 저속 중 푸른 안개 고리
	if p.up.chill > 0 and p.focus_in:
		D.ring(c, Vector2(p.x, p.y), CHILL.r, Color("9fd8ff"), 0.35, 0.0, TAU, 1.0)
	# 넘치는 혼 불꽃 / 배부름 김 / 경직
	if p.up.overflow >= 2 and k.soul >= OVER.cap - 0.001:
		D.fx_frame(c, orb, D.loop_frame(g, orb, 2), p.x + cos(g.time * 6.0) * OVER.r, p.y + sin(g.time * 6.0) * OVER.r)
	if k.feast > 0.0:
		for i in 3:
			var t: float = fmod(g.time * 1.5 + i * 0.33, 1.0)
			D.dot(c, Rect2(roundf(p.x - 6.0 + i * 6.0), roundf(p.y - 12.0 - t * 10.0), 1, 2), Color(1, 1, 1, 0.6 * (1.0 - t)))
	if p.up.stiff > 0 and k.still >= STIFF.still:
		D.ring(c, Vector2(p.x, p.y), 9.0, Color("a8c0d0"), 0.8, 0.0, TAU, 1.0)
	# 혼 게이지: 발밑의 작은 호. 다음 한 발에 실릴 만큼 모이면 밝아지고, 가득 차면 맥동한다 (1을 넘으면 두 겹)
	if k.soul > 0.02:
		var cap: float = _cap(p)
		var full: bool = k.soul >= cap - 0.001
		var kk: float = (0.6 if k.soul >= SOUL_READY else 0.3) + (0.4 * sin(g.time * 8.0) if full else 0.0)
		var s1: float = min(k.soul, 1.0)
		D.ring(c, Vector2(p.x, p.y + 2.0), 15.0, JADE, kk * 0.7, PI * 0.25 + PI * 0.5 * (1.0 - s1), PI * 0.75, 1.0)
		if k.soul > 1.0:
			var s2: float = (k.soul - 1.0) / (cap - 1.0)
			D.ring(c, Vector2(p.x, p.y + 2.0), 18.0, Color("c8fff0"), kk * 0.7, PI * 0.25 + PI * 0.5 * (1.0 - s2), PI * 0.75, 1.0)
