# 링링 — 묘지기 강시. 시오리와 티격태격하는 사이 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# '혼'을 모아 다음 첫 혼불을 크게 키운다. 저속 중에는 쏘지 않고 혼을 모으고, 탄을 스쳐도 조금 모인다.
# 버스트로 지운 탄만큼 혼을 얻는다. 대시는 폴짝 뛰어오르는 도약이고, 내려앉은 자리의 적에게 피해를 준다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/ling-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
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

var id := "lingling"
var name := "링링"
var title := "묘지기 강시"
var asset := "lingling"
var color := Color("4fe0b8")
var unlock := true          # 차원석으로 해금
# 대시: 폴짝 뛰는 도약 (run.gd 의 대시 방식 틀). 착지는 on_dash_end
var dash := {"kind": "leap"}
var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"이겼다~! 이제 만두 먹으러 가도 되지? 응?\"", "lose": "\"으앙… 배고파서 힘이 안 나…\""}
var info := {
	"world": "저승 등불 거리의 하늘",
	"intro": "저승 묘지를 지키는 강시. 밝고 먹을 것을 아주 좋아한다. 사신 시오리와는 만나기만 하면 티격태격한다.",
	"trait": "혼을 모았다가 한 방에 쏟는다. 저속으로 숨을 고를수록 다음 한 발이 세다.",
	"skills": [
		["메인 샷", "혼불. 적을 천천히 따라간다. 혼이 어느 정도 모여 있으면 다음 첫 혼불이 모인 혼만큼 커지고 세진다. 쏘면 혼을 다 쓴다."],
		["서브웨폰", "혼 모으기. 저속 중에는 혼불을 쏘지 않고 혼을 계속 모은다. 탄을 스쳐도 조금 모인다."],
		["버스트", "혼 폭발. 주위에 큰 혼의 고리가 터져 탄을 지운다. 지운 탄만큼 혼을 얻는다."],
		["대시", "도약. 폴짝 뛰어올라 내려앉으며, 내려앉은 자리의 적에게 피해를 준다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "orb", "branch": "혼불", "name": "혼불 하나 더", "max": 2,
			"desc": func(lv): return "한 번에 혼불 %d개." % (2 + lv)},
		{"id": "chase", "branch": "혼불", "name": "따라붙는 혼", "max": 2,
			"desc": func(lv): return "혼불이 %s 꺾이며 쫓아간다." % ("크게" if lv == 1 else "아주 크게")},
		{"id": "heavy", "branch": "혼불", "name": "무거운 혼", "max": 2,
			"desc": func(lv): return "혼불 피해 +%d%%." % (15 * lv)},
		{"id": "graze", "branch": "혼", "name": "넓은 소매", "max": 2,
			"desc": func(lv): return "스침 판정 반경 +%d." % (4 * lv),
			"apply": func(_g, p, lv): p.mods.graze_r = 4.0 * lv},
		{"id": "hunger", "branch": "혼", "name": "먹보", "max": 2,
			"desc": func(lv): return "스칠 때 혼이 %d%% 더 쌓인다." % (40 * lv)},
		{"id": "wisp", "branch": "혼", "name": "떠도는 혼", "max": 2,
			"desc": func(lv): return "혼이 가득 찬 동안 곁에 혼불 %d개가 돌며 닿는 적을 태운다." % (2 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "soul": 0.0, "n": 0, "wa": 0.0, "wisps": [], "land": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_orb = func(c, s): D.fx_frame(c, fxs["ling-orb"], D.loop_frame(g, fxs["ling-orb"], s.seed), s.x, s.y, s.get("sc", 1.0))
	g.on("graze", func(q, _b):
		if q == p: k.soul = min(1.0, k.soul + SOUL_GRAZE * (1.0 + 0.4 * p.up.hunger)))

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.land = max(0.0, k.land - dt)
	# 서브웨폰: 저속 중에는 쏘지 않고 혼을 모은다 (대시 중에는 모으지 않는다)
	var gather: bool = p.focus_in and p.firing
	if gather: k.soul = min(1.0, k.soul + SOUL_RATE * dt)
	# 메인 샷: 혼불. 혼이 SOUL_READY 이상이면 이번 첫 혼불이 혼만큼 커진다
	k.fire_cd -= dt
	if not p.firing or gather: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += ORB_GAP
		var n: int = 2 + p.up.orb
		var mul: float = 1.0 + 0.15 * p.up.heavy
		for i in n:
			k.n += 1
			var o: float = i - (n - 1) / 2.0
			g.add_shot({"x": p.x + o * 8.0, "y": p.y - 14.0, "ang": UP + o * 0.13, "sp": 360.0,
				"dmg": ORB_DMG * mul, "r": 4.0, "turn": 2.0 + 2.0 * p.up.chase, "range": 240.0, "seed": k.n % 5, "owner": p.idx, "draw": k.draw_orb})
		if k.soul >= SOUL_READY:
			# 쌓인 혼을 다 실은 큰 혼불: 가운데로 하나 더 나간다. 크기와 피해가 혼에 비례한다
			var sv: float = k.soul
			k.soul = 0.0
			k.n += 1
			g.add_shot({"x": p.x, "y": p.y - 16.0, "ang": UP, "sp": 300.0, "dmg": (ORB_DMG + SOUL_DMG * sv) * mul,
				"r": 4.0 + 5.0 * sv, "sc": 1.2 + 1.3 * sv, "turn": 3.0 + 2.0 * p.up.chase, "range": 420.0, "seed": k.n % 5, "owner": p.idx, "draw": k.draw_orb})
	# 떠도는 혼 (강화): 혼이 가득 찬 동안 곁을 돈다
	var full: bool = k.soul >= 1.0
	var nw: int = 2 * p.up.wisp if full else 0
	k.wa += 3.0 * dt
	k.wisps.resize(nw)
	for i in nw:
		var a: float = k.wa + TAU * i / max(1, nw)
		var q := Vector2(p.x + cos(a) * 22.0, p.y + sin(a) * 22.0)
		k.wisps[i] = q
		for e in g.foes:
			if not e.dead and Vector2(e.x - q.x, e.y - q.y).length() < e.r + 7.0: g.hurt(e, 40.0 * dt, p.idx)

## 버스트: 혼 폭발. 탄을 지우는 고리와 둘레 피해, 사방으로 흩어지는 혼불. 고리가 닿을 탄 수만큼 혼을 얻는다
## (버스트는 호스트·게스트 양쪽에서 불리므로 그 순간 화면의 탄을 세어 양쪽이 같게 얻는다)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var reach: float = 440.0 * 0.8
	var n := 0
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < reach: n += 1
	k.soul = min(1.0, k.soul + SOUL_PER_CLEAR * n)
	g.add_fx("ling-blast", p.x, p.y)
	g.clear_ring(p.x, p.y, 440.0, 0.8)
	g.shake = 0.35
	for e in g.foes:
		if e.dead: continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		g.hurt(e, 300.0 if d < 70.0 else 120.0, p.idx)
	# 사방으로 흩어지는 혼불
	for i in 12:
		k.n += 1
		g.add_shot({"x": p.x, "y": p.y, "ang": TAU * i / 12.0, "sp": 220.0, "dmg": 20.0, "r": 6.0, "turn": 3.0, "range": 300.0, "life": 2.0, "sc": 1.6, "pen": 3, "seed": i % 5, "owner": p.idx, "draw": k.draw_orb})

func on_dash(_g, _p) -> void:
	pass

## 도약 착지: 내려앉은 자리의 작은 범위 적에게만 피해 (피해는 g.hurt 가 호스트에서만 준다)
func on_dash_end(g, p) -> void:
	var at: Vector2 = p.dash_to
	p.kit.land = 0.3
	g.shake = max(g.shake, 0.08)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < LAND_R + e.r: g.hurt(e, LAND_DMG, p.idx)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var orb: Dictionary = g.A.fx["ling-orb"]
	for i in k.wisps.size():
		var q = k.wisps[i]
		if q != null: D.fx_frame(c, orb, D.loop_frame(g, orb, i * 2), q.x, q.y)
	# 착지 충격: 내려앉은 자리에서 퍼지는 옥빛 고리 (피해 범위만큼)
	if k.land > 0.0:
		var a: float = 1.0 - k.land / 0.3
		var at := Vector2(p.dash_to.x, p.dash_to.y + 4.0)
		D.ring(c, at, lerp(6.0, LAND_R + 6.0, a), JADE, 1.0 - a, 0.0, TAU, 2.0)
		D.ring(c, at, lerp(3.0, LAND_R * 0.6, a), Color("c8fff0"), (1.0 - a) * 0.8, 0.0, TAU, 1.0)
	# 도약 중: 내려앉을 자리 표시
	if p.dash_t > 0.0 and p.dash_kind == "leap":
		D.ring(c, Vector2(p.dash_to.x, p.dash_to.y + 4.0), LAND_R * 0.6, JADE, 0.35 + 0.4 * g.dash_k(p), 0.0, TAU, 1.0)
	# 혼 게이지: 발밑의 작은 호. 다음 한 발에 실릴 만큼 모이면 밝아지고, 가득 차면 맥동한다
	if k.soul > 0.02:
		var full: bool = k.soul >= 1.0
		var kk: float = (0.6 if k.soul >= SOUL_READY else 0.3) + (0.4 * sin(g.time * 8.0) if full else 0.0)
		D.ring(c, Vector2(p.x, p.y + 2.0), 15.0, JADE, kk * 0.7, PI * 0.25 + PI * 0.5 * (1.0 - k.soul), PI * 0.75, 1.0)
