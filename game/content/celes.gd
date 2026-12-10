# 셀레스 — 백묘 성기사. 노엘의 학원 동기이자 짝. 전투 수치는 초안·임시다.
# 좁고 강한 직선 검기를 쏘는 정면 화력형. 저속 이동 중에는 앞에 방패를 들어 탄을 막는다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/celes-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const GOLD := Color("ffe9a0")
const WHITE := Color("ffffff")
const NAVY := Color("3a4a9a")

var id := "celes"
var name := "셀레스"
var title := "백묘 성기사"
var asset := "celes"
var color := Color("ffd76a")
# 대시: 방패를 앞세워 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "charge"}
# 돌진: dmg 닿은 적 하나에 한 번 주는 피해, hit_r 판정 반지름(기체 중심), shield 방패가 앞에 나온 거리, clear_r 방패가 탄을 지우는 반지름 (임시값)
const RUSH := {"dmg": 55.0, "hit_r": 12.0, "shield": 9.0, "clear_r": 13.0}
# 방패가 막는 탄: 기체를 향해 오는 방향과 탄 진행 방향 사이 각이 이 값 안이어야 한다 (라디안, 임시값)
const SHIELD_FRONT := 1.05
var stats := {"speed": 150.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"임무 완수. ……조, 조금은 칭찬해도 됩니다.\"", "lose": "\"아직… 수련이 부족했습니다.\""}
# 제목 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "마법 왕국의 하늘",
	"intro": "마법 학원 기사단의 견습 성기사. 규칙과 예의를 중시하는 모범생으로, 학원을 뛰쳐나간 동기 노엘을 쫓고 있다.",
	"trait": "방패로 정면에서 날아오는 투사체를 막는다. 옆이나 뒤에서 오는 탄과 광선은 막지 못한다.",
	"skills": [
		["메인 샷", "검기. 두 줄로 나가 가까운 적을 따라가며, 적을 꿰뚫는다."],
		["서브웨폰", "방패. 저속 중에 앞을 막아, 정면에서 방패 쪽으로 날아온 투사체만 지운다. 막는 수는 시간이 지나면 회복된다. 광선은 못 막는다."],
		["버스트", "빛의 일섬. 거대한 초승달 검기를 위로 날려 탄을 지우고 벤다."],
		["대시", "방패를 앞세워 돌진한다. 지나는 길의 탄을 지우고, 부딪힌 적에게 피해를 준다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "edge", "branch": "검기", "name": "벼린 날", "max": 3,
			"desc": func(lv): return "검기 피해 +%d%%." % (20 * lv)},
		{"id": "pierce", "branch": "검기", "name": "꿰뚫는 검", "max": 2,
			"desc": func(lv): return "검기가 적을 %d명까지 꿰뚫는다." % (2 + lv)},
		{"id": "rapid", "branch": "검기", "name": "연속 찌르기", "max": 2,
			"desc": func(lv): return "검기를 %d%% 더 빨리 쏜다." % (15 * lv)},
		{"id": "crescent", "branch": "검기", "name": "초승달 베기", "max": 2,
			"desc": func(lv): return "%d번째 검기마다 넓은 초승달이 나가 지나는 적을 모두 벤다." % (7 - 2 * lv)},
		{"id": "shield", "branch": "방패", "name": "두꺼운 방패", "max": 2,
			"desc": func(lv): return "방패가 막는 투사체 %d발 (광선은 못 막는다)." % (3 + 2 * lv)},
		{"id": "regen", "branch": "방패", "name": "짧은 기도", "max": 2,
			"desc": func(lv): return "방패가 %.1f초마다 한 발씩 회복된다." % (3.0 - 0.8 * lv)},
		{"id": "reflect", "branch": "방패", "name": "되받아치기", "max": 2,
			"desc": func(lv): return "방패로 막은 탄이 빛의 화살이 되어 돌아간다. 피해 %d." % (12 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "judg", "branch": "버스트", "name": "심판의 여운", "max": 1,
			"desc": func(_lv): return "버스트를 쓴 뒤 7초 동안 검기 피해가 1.8배."},
		{"id": "sanct", "branch": "버스트", "name": "성역", "max": 1,
			"desc": func(_lv): return "버스트를 쓰면 방패가 가득 차고, 7초 동안 닳지 않는다."},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "volley": 0, "sh": 3.0, "sh_cd": 0.0, "sh_flash": 0.0, "emp": 0.0, "rush_hit": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	# 탄 그리기: pixelfx 로 구운 시트를 진행 방향으로 돌려 그린다
	k.draw_blade = func(c, s): D.fx_rot(c, fxs["celes-blade"], D.loop_frame(g, fxs["celes-blade"], s.seed), s.ang, s.x, s.y)
	k.draw_crescent = func(c, s): D.fx_rot(c, fxs["celes-crescent"], D.loop_frame(g, fxs["celes-crescent"]), s.ang, s.x, s.y)
	k.draw_bolt = func(c, s): D.fx_rot(c, fxs["celes-bolt"], D.loop_frame(g, fxs["celes-bolt"]), s.ang, s.x, s.y)
	# 버스트 '빛의 일섬': 큰 초승달 검기
	k.draw_burst = func(c, s): D.fx_frame(c, fxs["celes-burst"], D.loop_frame(g, fxs["celes-burst"]), s.x, s.y - 42.0)
	k.draw_none = func(_c, _s): pass

func _shield_max(p) -> int:
	return 3 + 2 * p.up.shield

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.emp = max(0.0, k.emp - dt)
	k.sh_flash = max(0.0, k.sh_flash - dt)
	# 메인 샷: 곧게 나가는 검기 두 줄
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += 0.12 / (1.0 + 0.15 * p.up.rapid)
		k.volley += 1
		var dmg: float = 4.0 * (1.0 + 0.2 * p.up.edge) * (1.8 if k.emp > 0.0 and p.up.judg > 0 else 1.0)
		var off: float = 2.0 if p.focus_in else 9.0
		for i in 2:
			g.add_shot({"x": p.x + (i * 2 - 1) * off, "y": p.y - 16.0, "ang": UP, "sp": 520.0, "dmg": dmg, "r": 5.0, "turn": 1.7, "range": 260.0, "pen": 1 + p.up.pierce, "seed": k.volley + i * 3, "owner": p.idx, "draw": k.draw_blade})
		if p.up.crescent > 0 and k.volley % (7 - 2 * p.up.crescent) == 0:
			g.add_shot({"x": p.x, "y": p.y - 18.0, "ang": UP, "sp": 300.0, "dmg": 45.0 * (1.0 + 0.2 * p.up.edge), "r": 17.0, "pierce": true, "owner": p.idx, "draw": k.draw_crescent})
	# 방패: 저속 이동 중에 앞을 막는다. 막을 수 있는 수가 정해져 있고 시간이 지나면 회복된다.
	var mx: int = _shield_max(p)
	if k.sh < mx:
		k.sh_cd += dt
		var every: float = 3.0 - 0.8 * p.up.regen
		if k.sh_cd >= every:
			k.sh_cd -= every
			k.sh = min(float(mx), k.sh + 1.0)
	else: k.sh_cd = 0.0
	if p.focus > 0.5 and p.dash_t <= 0.0 and k.sh >= 1.0:
		var hold: bool = k.emp > 0.0 and p.up.sanct > 0
		for b in g.bul:
			if b.dead or abs(b.x - p.x) > 15.0 + b.b.r or b.y > p.y - 12.0 or b.y < p.y - 30.0 - b.b.r: continue
			# 정면에서 방패 쪽(아래)으로 날아오는 탄만: 옆으로 흘러가거나 위로 가는 탄은 막지 않는다
			if absf(angle_difference(b.ang, PI / 2.0)) > SHIELD_FRONT: continue
			g.block_bullet(b)
			g.add_fx("celes-shield-hit", b.x, b.y)
			k.sh_flash = 0.12
			if not hold: k.sh -= 1.0
			if p.up.reflect > 0:
				g.add_shot({"x": b.x, "y": b.y, "ang": UP, "sp": 420.0, "dmg": 12.0 * p.up.reflect, "r": 4.0, "turn": 5.0, "range": 320.0, "owner": p.idx, "draw": k.draw_bolt})
			if k.sh < 1.0: break

## 버스트: 빛의 일섬. 거대한 초승달 검기가 위로 날아가며 탄을 지우고 벤다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 520.0, 0.5)
	g.shake = 0.3
	k.emp = 7.0
	if p.up.sanct > 0: k.sh = float(_shield_max(p))
	# 큰 초승달 검기 그림 하나(판정 없음)와, 초승달 호를 따라 늘어선 보이지 않는 판정 조각들이 같은 속도로 올라간다.
	# 그림의 기준점은 앞날 꼭대기에서 18 아래, 호는 반지름 150 (fx/dsrl/celes-burst.js). 그림 칸은 기준점 아래로 66 까지라
	# 그림용 탄은 42 아래에 두고 그린다: 탄이 화면 위로 나가 사라질 때 그림도 막 화면을 벗어난다.
	var oy: float = p.y - 20.0
	g.add_shot({"x": p.x, "y": oy + 42.0, "ang": UP, "sp": 330.0, "dmg": 0.0, "r": -999.0, "owner": -1, "draw": k.draw_burst})
	for i in 9:
		var dx: float = (i - 4) * 26.0
		var ay: float = -18.0 + 150.0 - sqrt(150.0 * 150.0 - dx * dx) + 9.0   # 호의 두꺼운 부분 가운데
		g.add_shot({"x": p.x + dx, "y": oy + ay, "ang": UP, "sp": 330.0, "dmg": 520.0, "r": 18.0, "pierce": true, "clear": 22.0, "owner": -1, "draw": k.draw_none})

## 대시: 방패를 앞세운 돌진. 방패 앞의 탄을 지우고, 몸에 닿은 적에게 대시 한 번에 한 번씩 피해를 준다.
## 양쪽 화면에서 불리고 위치는 출발·도착점으로 똑같이 계산한다. 피해는 g.hurt 가 호스트에서만 준다.
func on_dash(g, p) -> void:
	p.kit.rush_hit = {}
	g.add_fx("celes-shield-hit", p.dash_from.x, p.dash_from.y)

func dash_tick(g, p, k: float) -> void:
	var pos: Vector2 = g.dash_at(p, k)
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	var front: Vector2 = pos + dir * RUSH.shield
	for b in g.bul:
		if not b.dead and front.distance_to(Vector2(b.x, b.y)) < RUSH.clear_r + b.b.r:
			# 방패로 지운 탄도 대시로 피한 탄처럼 게이지가 된다 (지우면 run.gd 의 대시 회피 판정에 잡히지 않으므로)
			g.dash_dodge(p, b)
			g.block_bullet(b)
	for e in g.foes:
		if e.dead or p.kit.rush_hit.has(e.id): continue
		if pos.distance_to(Vector2(e.x, e.y)) < RUSH.hit_r + e.r or front.distance_to(Vector2(e.x, e.y)) < RUSH.clear_r + e.r:
			p.kit.rush_hit[e.id] = true
			g.hurt(e, RUSH.dmg, p.idx)
			g.add_fx("celes-shield-hit", front.x, front.y)
			g.shake = max(g.shake, 0.08)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if p.dash_t > 0.0:
		# 돌진: 지나온 길에 베인 빛 자국, 앞에는 진행 방향으로 돌린 방패
		var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
		var th: Dictionary = g.A.fx["celes-thrust"]
		var mid: Vector2 = p.dash_from.lerp(Vector2(p.x, p.y), 0.55)
		D.fx_rot(c, th, mini(th.n - 1, int(g.dash_k(p) * 0.6 * th.n)), dir.angle(), mid.x, mid.y, Color.WHITE, 1.4)
		var sh0: Dictionary = g.A.fx["celes-shield"]
		var sp: Vector2 = Vector2(p.x, p.y) + dir * 20.0
		D.fx_rot(c, sh0, D.loop_frame(g, sh0), dir.angle() + PI / 2.0, sp.x, sp.y, Color(1.4, 1.4, 1.4))
		return
	var n: int = int(k.sh)
	if p.focus > 0.5 and n > 0:
		# 방패: 앞쪽의 호. 방금 막았으면 밝게 번쩍인다
		var sh: Dictionary = g.A.fx["celes-shield"]
		D.fx_frame(c, sh, D.loop_frame(g, sh), p.x, p.y - 16.0, 1.0, Color(1.6, 1.6, 1.6) if k.sh_flash > 0.0 else Color.WHITE)
	# 남은 방패 수: 발밑의 점
	var mx: int = _shield_max(p)
	for i in mx:
		var px: float = roundf(p.x) - mx * 2 + i * 4 + 1
		if i < n: D.dot(c, Rect2(px, roundf(p.y) + 22, 2, 2), GOLD)
		else: c.draw_rect(Rect2(px, roundf(p.y) + 22, 2, 2), Color(0.3, 0.3, 0.4, 0.7))
