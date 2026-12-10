# 링링 — 묘지기 강시. 시오리와 티격태격하는 사이 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 탄을 스칠수록 '혼'이 쌓인다. 혼이 가득 차면 혼불이 커지고 꿰뚫는다. 버스트는 모은 혼만큼 세게 터진다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/ling-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const JADE := Color("4fe0b8")

var id := "lingling"
var name := "링링"
var title := "묘지기 강시"
var asset := "lingling"
var color := Color("4fe0b8")
var unlock := true          # 차원석으로 해금
var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"이겼다~! 이제 만두 먹으러 가도 되지? 응?\"", "lose": "\"으앙… 배고파서 힘이 안 나…\""}
var info := {
	"world": "저승 등불 거리의 하늘",
	"intro": "저승 묘지를 지키는 강시. 밝고 먹을 것을 아주 좋아한다. 사신 시오리와는 만나기만 하면 티격태격한다.",
	"trait": "탄을 스칠수록 강해진다. 대담하게 스칠수록 세다.",
	"skills": [
		["메인 샷", "혼불. 적을 천천히 따라간다. 혼이 가득 차면 커지고 적을 꿰뚫는다."],
		["서브웨폰", "혼 모으기. 탄을 스치면 혼이 쌓인다. 혼은 가만히 두면 조금씩 빠진다."],
		["버스트", "혼 폭발. 주위에 큰 혼의 고리가 터져 탄을 지운다. 모은 혼이 많을수록 세다."],
		["대시", "순간 이동. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "orb", "branch": "혼불", "name": "혼불 하나 더", "max": 3,
			"desc": func(lv): return "한 번에 혼불 %d개." % (2 + lv)},
		{"id": "chase", "branch": "혼불", "name": "따라붙는 혼", "max": 2,
			"desc": func(lv): return "혼불이 %s 꺾이며 쫓아간다." % ("크게" if lv == 1 else "아주 크게")},
		{"id": "heavy", "branch": "혼불", "name": "무거운 혼", "max": 2,
			"desc": func(lv): return "혼불 피해 +%d%%." % (25 * lv)},
		{"id": "graze", "branch": "혼", "name": "넓은 소매", "max": 2,
			"desc": func(lv): return "스침 판정 반경 +%d." % (4 * lv),
			"apply": func(_g, p, lv): p.mods.graze_r = 4.0 * lv},
		{"id": "hunger", "branch": "혼", "name": "먹보", "max": 2,
			"desc": func(lv): return "스칠 때 혼이 %d%% 더 쌓인다." % (40 * lv)},
		{"id": "keep", "branch": "혼", "name": "단단한 부적", "max": 1,
			"desc": func(_lv): return "혼이 저절로 빠지지 않는다."},
		{"id": "wisp", "branch": "혼", "name": "떠도는 혼", "max": 2,
			"desc": func(lv): return "혼이 가득 찬 동안 곁에 혼불 %d개가 돌며 닿는 적을 태운다." % (2 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "refill", "branch": "버스트", "name": "되살아나는 혼", "max": 1,
			"desc": func(_lv): return "버스트로 지운 탄만큼 혼이 다시 쌓인다."},
		{"id": "hop", "branch": "대시", "name": "강시 뜀뛰기", "max": 2,
			"desc": func(lv): return "대시하면 혼이 %d%% 쌓인다." % (15 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "soul": 0.0, "n": 0, "wa": 0.0, "wisps": [], "refill": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_orb = func(c, s): D.fx_frame(c, fxs["ling-orb"], D.loop_frame(g, fxs["ling-orb"], s.seed), s.x, s.y, s.get("sc", 1.0))
	g.on("graze", func(q, _b):
		if q == p: k.soul = min(1.0, k.soul + 0.035 * (1.0 + 0.4 * p.up.hunger)))
	g.on("bulletCleared", func(_b, _b2):
		if k.refill > 0.0: k.soul = min(1.0, k.soul + 0.01))

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.refill = max(0.0, k.refill - dt)
	if p.up.keep <= 0: k.soul = max(0.0, k.soul - 0.03 * dt)
	var full: bool = k.soul >= 1.0
	# 메인 샷: 혼불. 혼이 가득 차면 커지고 꿰뚫는다
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += 0.15
		var n: int = 2 + p.up.orb
		var mul: float = 1.0 + 0.25 * p.up.heavy
		for i in n:
			k.n += 1
			var o: float = i - (n - 1) / 2.0
			var s := {"x": p.x + o * 8.0, "y": p.y - 14.0, "ang": UP + o * (0.04 if p.focus_in else 0.13), "sp": 360.0,
				"dmg": 4.2 * mul, "r": 4.0, "turn": 2.0 + 2.0 * p.up.chase, "range": 240.0, "seed": k.n % 5, "owner": p.idx, "draw": k.draw_orb}
			if full:
				s.sc = 1.6; s.r = 6.0; s.dmg = 4.2 * mul * 1.4; s.pen = 3
			g.add_shot(s)
	# 떠도는 혼
	var nw: int = 2 * p.up.wisp if full else 0
	k.wa += 3.0 * dt
	k.wisps.resize(nw)
	for i in nw:
		var a: float = k.wa + TAU * i / max(1, nw)
		var q := Vector2(p.x + cos(a) * 22.0, p.y + sin(a) * 22.0)
		k.wisps[i] = q
		for e in g.foes:
			if not e.dead and Vector2(e.x - q.x, e.y - q.y).length() < e.r + 7.0: g.hurt(e, 40.0 * dt, p.idx)

## 버스트: 혼 폭발. 모은 혼이 많을수록 피해와 고리가 커진다. 혼은 다 쓴다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var pw: float = 1.0 + 1.5 * k.soul
	k.soul = 0.0
	if p.up.refill > 0: k.refill = 1.0
	g.add_fx("ling-blast", p.x, p.y)
	g.clear_ring(p.x, p.y, 440.0 * (0.8 + 0.2 * pw), 0.8)
	g.shake = 0.35
	for e in g.foes:
		if e.dead: continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		g.hurt(e, (300.0 if d < 70.0 * pw else 120.0) * pw, p.idx)
	# 사방으로 흩어지는 혼불
	for i in 12:
		k.n += 1
		g.add_shot({"x": p.x, "y": p.y, "ang": TAU * i / 12.0, "sp": 220.0, "dmg": 20.0 * pw, "r": 6.0, "turn": 3.0, "range": 300.0, "life": 2.0, "sc": 1.6, "pen": 3, "seed": i % 5, "owner": p.idx, "draw": k.draw_orb})

func on_dash(_g, p) -> void:
	if p.up.hop > 0: p.kit.soul = min(1.0, p.kit.soul + 0.15 * p.up.hop)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var orb: Dictionary = g.A.fx["ling-orb"]
	for i in k.wisps.size():
		var q = k.wisps[i]
		if q != null: D.fx_frame(c, orb, D.loop_frame(g, orb, i * 2), q.x, q.y)
	# 혼 게이지: 발밑의 작은 호. 가득 차면 맥동한다
	if k.soul > 0.02:
		var full: bool = k.soul >= 1.0
		var kk: float = 0.6 + (0.4 * sin(g.time * 8.0) if full else 0.0)
		D.ring(c, Vector2(p.x, p.y + 2.0), 15.0, JADE, kk * 0.7, PI * 0.25 + PI * 0.5 * (1.0 - k.soul), PI * 0.75, 1.0)
