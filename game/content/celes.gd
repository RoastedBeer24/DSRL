# 셀레스 — 백묘 성기사. 노엘의 학원 동기이자 짝. 전투 수치는 초안·임시다.
# 좁고 강한 직선 검기를 쏘는 정면 화력형. 저속 이동 중에는 앞에 방패를 들어 탄을 막는다.
# 방패로 막을 때마다 빛이 한 칸 담기고(3칸), 다음 방패 돌진이 적에게 닿으면 담긴 만큼 넓고 세게 부딪힌다.
# 빛은 적에게 주는 피해에만 실린다. 돌진이 지우는 탄은 그대로다. 아무도 치지 못한 돌진은 빛을 쓰지 않는다.
# 코옵: 막은 탄의 번호를 서로 알려 두 화면이 같은 수를 세고, 다 썼는지는 호스트가 정해 알린다 (on_kit).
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
const RUSH := {"dmg": 45.0, "hit_r": 12.0, "shield": 9.0, "clear_r": 13.0}
# 담긴 빛: 최대 칸 수, 한 칸마다 돌진 피해 +dmg, 적에게 닿는 거리 +r (임시값)
const LIGHT := {"max": 3, "dmg": 20.0, "r": 5.0}
# 방패가 막는 탄: 기체를 향해 오는 방향과 탄 진행 방향 사이 각이 이 값 안이어야 한다 (라디안, 임시값)
const SHIELD_FRONT := 1.05
# 강화 수치 (임시값)
const BLADE := {"dmg": 4.0, "every": 0.12}
const CRESC := {"dmg": 22.0, "every": [7, 5], "clear": 14.0}
const ONEPT := {"dmg": 9.6, "sp": 1040.0, "pen": 3, "turn": 3.5}
# 검기 부채: 한 번 쏜 부채가 같은 적에게 full 갈래까지는 그대로, 그다음 갈래부터는 피해 weak 배 (붙어서 다 맞힐 때 과하지 않게)
const FAN := {"n": 5, "dmg": 3.8, "spread": 0.5, "focus": 0.12, "full": 2, "weak": 0.4}
const REFLECT := {"dmg": 12.0}
const PARRY := {"win": 0.35, "rest": 0.6, "dmg": 10.0, "boost": 3}
const AEGIS := {"r": 18.0, "max": 2, "every": 4.0}
const BASH := {"dps": 40.0, "pop_r": 40.0, "pop_dmg": 60.0}
const SANCT := {"r": 48.0, "t": 5.0, "dps": 150.0}
const TRIPLE := {"gap": 0.25, "k": 0.45, "tilt": 0.35}
const OATH := {"t": 7.0, "extra_max": 4.0}
const PATH := {"t": 1.2, "w": 10.0, "dps": 50.0}
const DOUBLE := {"win": 0.6, "k": 1.5}
# 진화 '심판의 초승달'(초승달 베기 + 되받아치기): 초승달이 적을 벨 때마다 빛의 화살 n 발이 양옆으로 튀어나와 적을 쫓는다 (임시값)
const JUDGE := {"n": 2, "dmg": 10.0, "pen": 2}
# ── 상점 카드 (extras)
# 방패 던지기: 저속을 hold 초 넘게 누르다 떼면 방패가 앞으로 나갔다(빠르기 sp, out 초) 돌아온다. 가고 올 때 닿은 적에게 dmg, 판정 r.
# 지울 수 있는 탄은 던질 때 남은 막기 수만큼. 받은 뒤 rest 초가 지나야 또 던진다 (임시값)
const DISC := {"hold": 0.25, "sp": 420.0, "out": 0.4, "back": 520.0, "dmg": 10.0, "r": 13.0, "rest": 0.7, "life": 2.5}
# 빛의 검: 빛이 가득 담긴 동안 every 번째 발사마다(단계별) 한 자루. 피해 dmg, pen 명을 꿰뚫는다 (임시값)
const LSWORD := {"every": [6, 4], "dmg": 11.0, "pen": 2}
var stats := {"speed": 150.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"임무 완수. 경과는 보고서에 정확히 적어 두겠습니다.\"", "lose": "\"수련이 부족했습니다. 원인을 정리해 다시 출격하겠습니다.\""}
# 타이틀 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "마법 왕국의 하늘",
	"intro": "마법 학원 기사단의 견습 성기사이자 수석. 규칙과 절차를 중시하는 모범생이다. 거울을 깨고 학원을 떠난 동기 노엘을 데려오라는 임무를 받았다. 노엘을 데려오고 균열도 막을 생각이다. 실은 임무보다 노엘이 더 걱정된다.",
	"trait": "저속 중에 방패로 정면의 탄을 막고, 막은 빛을 모아 돌진으로 되갚는다. 옆이나 뒤에서 오는 탄과 광선은 막지 못한다.",
	"skills": [
		["기본 공격", "검기. 두 줄로 나가 가까운 적을 따라가며, 적을 꿰뚫는다."],
		["보조", "방패. 저속 중에 앞을 막아, 정면에서 방패 쪽으로 날아온 투사체만 지운다. 막을 때마다 방패에 빛이 한 칸 담긴다(%d칸). 막는 수는 시간이 지나면 회복된다. 광선은 못 막는다." % LIGHT.max],
		["버스트", "빛의 일섬. 거대한 초승달 검기를 위로 날려 탄을 지우고 벤다."],
		["대시", "방패를 앞세워 돌진한다. 지나는 길의 탄을 지우고, 부딪힌 적에게 피해를 준다. 담긴 빛이 있으면 그만큼 넓고 세게 부딪히고, 빛은 적에게 닿았을 때만 쓰인다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "crescent", "branch": "기본", "cat": "atk", "name": "초승달 베기", "max": 2,
			"desc": func(lv): return ("%d번째 발사마다 초승달 검기(피해 %d, 꿰뚫음)." % [CRESC.every[lv - 1], CRESC.dmg]) + (" 지나는 길의 탄도 벤다." if lv >= 2 else "")},
		{"id": "onepoint", "branch": "기본 · 변형", "cat": "atk", "name": "일점 찌르기", "max": 1, "excl": ["bladefan"],
			"desc": func(_lv): return "검기 두 줄 대신 길고 빠른 찌르기 한 줄. 피해 2.4배, 적 3명을 꿰뚫고 날카롭게 꺾인다."},
		{"id": "bladefan", "branch": "기본 · 변형", "cat": "atk", "name": "검기 부채", "max": 1, "excl": ["onepoint"],
			"desc": func(_lv): return "검기가 다섯 갈래 부채꼴로. 저속 중에는 부채가 좁아진다. 한 적에게 셋째 갈래부터는 피해 %d%%." % (FAN.weak * 100)},
		{"id": "reflect", "branch": "보조", "cat": "atk", "name": "되받아치기", "max": 2,
			"desc": func(lv): return "방패로 막은 탄이 빛의 화살이 되어 적을 쫓는다(피해 %d)." % REFLECT.dmg + (" 화살이 두 적을 꿰뚫고, 막을 때 곁의 탄 하나도 지운다." if lv >= 2 else "")},
		{"id": "parry", "branch": "보조 · 변형", "cat": "atk", "name": "완벽한 방어", "max": 1, "excl": ["aegis", "celes_throw"],
			"desc": func(_lv): return "저속을 막 시작한 0.35초 동안 막은 탄은 방패가 닳지 않고 적에게 튕겨 간다. 튕겨 내면 다음 검기 3번이 2배."},
		{"id": "aegis", "branch": "보조 · 변형", "cat": "def", "name": "빛의 방벽", "max": 1, "excl": ["parry", "celes_throw"],
			"desc": func(_lv): return "저속 중 방패가 둥근 방벽이 되어 모든 방향의 탄을 막는다. 막는 수 2, 4초마다 회복."},
		{"id": "shieldbash", "branch": "보조", "cat": "atk", "name": "방패 강타", "max": 2,
			"desc": func(lv): return "저속 중 방패 앞의 적에게 초당 %d." % BASH.dps + (" 방패가 다 닳는 순간 터져 둘레의 탄을 지우고 %d 피해." % BASH.pop_dmg if lv >= 2 else "")},
		{"id": "sanctum", "branch": "버스트 · 변형", "cat": "atk", "name": "성역", "max": 1, "excl": ["triple"],
			"desc": func(_lv): return "일섬 대신 쓴 자리에 5초 동안 성역을 편다. 들어온 탄은 사라지고 안의 적은 초당 150 피해."},
		{"id": "triple", "branch": "버스트 · 변형", "cat": "atk", "name": "삼연 일섬", "max": 1, "excl": ["sanctum"],
			"desc": func(_lv): return "일섬이 가운데·왼쪽·오른쪽으로 세 번 나간다. 한 번의 위력은 0.45배."},
		{"id": "oath", "branch": "버스트", "cat": "util", "name": "기사의 맹세", "max": 2,
			"desc": func(lv): return "버스트를 쓰면 방패가 가득 차고 7초 동안 닳지 않는다." + (" 그동안 막을 때마다 검기 한 줄이 더 나간다." if lv >= 2 else "")},
		{"id": "lightpath", "branch": "대시 · 변형", "cat": "atk", "name": "빛의 궤적", "max": 1,
			"desc": func(_lv): return "돌진한 길에 빛의 띠가 1.2초 남아 닿은 탄을 지우고 적에게 초당 50."},
		{"id": "doublecharge", "branch": "대시 · 변형", "cat": "atk", "name": "연속 돌진", "max": 1,
			"desc": func(_lv): return "돌진이 끝나고 0.6초 안에 한 번 더 돌진할 수 있다. 두 번째 돌진의 피해 1.5배."},
		# 진화: 초승달 베기와 되받아치기를 모두 최대로 모으면 나온다
		{"id": "evo_celes", "branch": "진화", "cat": "atk", "name": "심판의 초승달", "max": 1, "evo": ["crescent", "reflect"],
			"desc": func(_lv): return "초승달이 적을 벨 때마다 빛의 화살 %d발이 양옆으로 튀어 적을 쫓는다(피해 %d, 꿰뚫음)." % [JUDGE.n, JUDGE.dmg]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "celes_throw", "branch": "보조 · 변형", "cat": "atk", "name": "방패 던지기", "max": 1, "excl": ["parry", "aegis"],
			"desc": func(_lv): return "저속을 떼면 방패가 날아갔다 돌아오며 적을 친다(%d). 남은 막기 수만큼 탄을 지운다. 그동안은 못 막는다." % DISC.dmg},
		{"id": "celes_sword", "branch": "기본", "cat": "atk", "name": "빛의 검", "max": 2,
			"desc": func(lv): return "방패에 빛이 %d칸 가득한 동안, %d번째 발사마다 빛의 검(피해 %d, 꿰뚫음)이 함께 나간다." % [LIGHT.max, LSWORD.every[lv - 1], LSWORD.dmg]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "volley": 0, "sh": 3.0, "sh_cd": 0.0, "sh_flash": 0.0, "emp": 0.0, "rush_hit": {},
		"focus_t": 0.0, "rest": 0.0, "boost": 0, "extra": 0, "sanct": [], "paths": [], "chain": 0.0, "second": false, "trip": [], "light": 0, "cycle": 0, "seen": {},
		"disc": {}, "disc_cd": 0.0, "held": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 탄 그리기: pixelfx 로 구운 시트를 진행 방향으로 돌려 그린다
	k.draw_blade = func(c, s): D.fx_rot(c, fxs["celes-blade"], D.loop_frame(g, fxs["celes-blade"], s.seed), s.ang, s.x, s.y)
	k.draw_point = func(c, s): D.fx_rot(c, fxs["celes-blade"], D.loop_frame(g, fxs["celes-blade"], s.seed), s.ang, s.x, s.y, Color(1.3, 1.3, 1.5), 1.5)
	k.draw_sword = func(c, s):
		D.streak(c, Vector2(s.x, s.y) - Vector2.from_angle(s.ang) * 26.0, Vector2(s.x, s.y), GOLD, 0.7, 2.0)
		D.fx_rot(c, fxs["celes-bolt"], D.loop_frame(g, fxs["celes-bolt"], s.seed), s.ang, s.x, s.y, Color(1.3, 1.3, 1.3), 1.7)
	k.draw_crescent = func(c, s): D.fx_rot(c, fxs["celes-crescent"], D.loop_frame(g, fxs["celes-crescent"]), s.ang, s.x, s.y)
	k.draw_bolt = func(c, s): D.fx_rot(c, fxs["celes-bolt"], D.loop_frame(g, fxs["celes-bolt"]), s.ang, s.x, s.y)
	# 버스트 '빛의 일섬': 큰 초승달 검기
	k.draw_burst = func(c, s): D.fx_rot(c, fxs["celes-burst"], D.loop_frame(g, fxs["celes-burst"]), s.ang + PI / 2.0, s.x + cos(s.ang) * 42.0, s.y + sin(s.ang) * 42.0, Color.WHITE, s.get("sc", 1.0))
	k.draw_none = func(_c, _s): pass
	# 검기 부채: 같은 적에게 겹쳐 맞는 갈래는 약해진다
	k.fan_hit = func(s, e):
		if not s.has("dmg0"): s.dmg0 = s.dmg
		var n: int = s.fan.get(e.id, 0) + 1
		s.fan[e.id] = n
		s.dmg = s.dmg0 * (1.0 if n <= FAN.full else FAN.weak)
	# 진화 '심판의 초승달': 벤 자리에서 빛의 화살이 양옆으로 튀어나와 휘어 든다
	k.cres_hit = func(s, _e):
		if g.fx.size() < 60: g.add_fx("celes-shield-hit", s.x, s.y, p.fx)
		for i in JUDGE.n:
			var side: float = -1.0 if i % 2 == 0 else 1.0
			g.add_shot({"x": s.x, "y": s.y, "ang": UP + side * (1.1 + 0.3 * (i / 2)), "sp": 380.0, "dmg": JUDGE.dmg, "r": 4.0, "turn": 5.0, "range": 360.0,
				"pen": JUDGE.pen, "life": 1.6, "owner": p.idx, "src": "main", "draw": k.draw_bolt})

func _shield_max(p) -> int:
	return AEGIS.max if p.up.aegis > 0 else 3

func _shield_every(p) -> float:
	return AEGIS.every if p.up.aegis > 0 else 3.0

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.emp = max(0.0, k.emp - dt)
	k.sh_flash = max(0.0, k.sh_flash - dt)
	k.rest = max(0.0, k.rest - dt)
	# 연속 돌진: 첫 돌진 뒤 잠깐 다시 돌진할 수 있다. 창이 지나면 평소 재사용 대기로 돌아간다
	if k.chain > 0.0:
		k.chain -= dt
		if k.chain <= 0.0 and p.dash_t <= 0.0: p.dash_cd = g.dash_wait(p) - DOUBLE.win
	# 저속을 막 시작한 시간 (완벽한 방어의 받아치기 창)
	if p.focus > 0.5:
		if k.focus_t == 0.0 and k.rest > 0.0: k.focus_t = 99.0   # 저속을 너무 빨리 다시 쓰면 창이 열리지 않는다
		k.focus_t += dt
	else:
		if k.focus_t > 0.0: k.rest = PARRY.rest
		k.focus_t = 0.0
	_update_zones(g, p, dt)
	# 메인 샷: 곧게 나가는 검기 두 줄 (변형: 일점 찌르기 한 줄, 검기 부채 다섯 갈래)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += BLADE.every * p.mods.rate
		k.volley += 1
		var mul := 1.0
		if k.boost > 0:
			mul = 2.0
			k.boost -= 1
		var extra: int = 0
		if k.extra > 0:
			extra = 1
			k.extra -= 1
		if p.up.onepoint > 0:
			g.add_shot({"x": p.x, "y": p.y - 18.0, "ang": UP, "sp": ONEPT.sp, "dmg": ONEPT.dmg * mul, "r": 4.0, "turn": ONEPT.turn, "range": 320.0, "pen": ONEPT.pen, "seed": k.volley, "owner": p.idx, "src": "main", "draw": k.draw_point})
		elif p.up.bladefan > 0:
			var spr: float = lerp(FAN.spread, FAN.focus, clamp(p.focus, 0.0, 1.0))
			var hits := {}   # 이번 부채가 적마다 몇 갈래 맞았는지
			for i in FAN.n:
				var a: float = UP + (i - (FAN.n - 1) / 2.0) * spr / ((FAN.n - 1) / 2.0)
				g.add_shot({"x": p.x, "y": p.y - 16.0, "ang": a, "sp": 500.0, "dmg": FAN.dmg * mul, "r": 4.0, "turn": 1.0, "range": 240.0, "pen": 1, "seed": k.volley + i, "owner": p.idx, "src": "main", "draw": k.draw_blade, "fan": hits, "on_hit": k.fan_hit})
		else:
			var off: float = 2.0 if p.focus_in else 9.0
			for i in 2:
				g.add_shot({"x": p.x + (i * 2 - 1) * off, "y": p.y - 16.0, "ang": UP, "sp": 520.0, "dmg": BLADE.dmg * mul, "r": 5.0, "turn": 1.7, "range": 260.0, "pen": 1, "seed": k.volley + i * 3, "owner": p.idx, "src": "main", "draw": k.draw_blade})
		for i in extra:
			g.add_shot({"x": p.x, "y": p.y - 16.0, "ang": UP, "sp": 520.0, "dmg": BLADE.dmg, "r": 5.0, "turn": 2.5, "range": 300.0, "pen": 1, "seed": k.volley + 7, "owner": p.idx, "src": "main", "draw": k.draw_blade})
		# 빛의 검: 빛이 가득 담겨 있는 동안만
		if p.up.celes_sword > 0 and k.light >= LIGHT.max and k.volley % LSWORD.every[p.up.celes_sword - 1] == 0:
			g.add_shot({"x": p.x, "y": p.y - 22.0, "ang": UP, "sp": 640.0, "dmg": LSWORD.dmg, "r": 6.0, "turn": 3.0, "range": 320.0, "pen": LSWORD.pen, "seed": k.volley, "sc": 1.0,
				"owner": p.idx, "src": "main", "draw": k.draw_sword})
		var cl: int = p.up.crescent
		if cl > 0 and k.volley % CRESC.every[cl - 1] == 0:
			var cs := {"x": p.x, "y": p.y - 18.0, "ang": UP, "sp": 300.0, "dmg": CRESC.dmg, "r": 17.0, "pen": 99, "owner": p.idx, "src": "main", "draw": k.draw_crescent}
			if cl >= 2: cs.clear = CRESC.clear
			if p.up.get("evo_celes", 0) > 0: cs.on_hit = k.cres_hit
			g.add_shot(cs)
	# 방패: 저속 이동 중에 앞을 막는다. 막을 수 있는 수가 정해져 있고 시간이 지나면 회복된다.
	var mx: int = _shield_max(p)
	if k.sh < mx:
		k.sh_cd += dt
		var every: float = _shield_every(p)
		if k.sh_cd >= every:
			k.sh_cd -= every
			k.sh = min(float(mx), k.sh + 1.0)
	else: k.sh_cd = 0.0
	_update_disc(g, p, dt)
	if p.focus > 0.5 and p.dash_t <= 0.0 and k.disc.is_empty():
		# 방패 강타: 방패 앞의 적을 친다
		if p.up.shieldbash > 0 and k.sh >= 1.0:
			for e in g.foes:
				if e.dead: continue
				if abs(e.x - p.x) < 15.0 + e.r and e.y < p.y - 8.0 and e.y > p.y - 34.0 - e.r: g.hurt(e, BASH.dps * dt, p.idx, "sub")
		if k.sh >= 1.0: _block(g, p)

## 방패 던지기: 저속을 떼는 순간은 자기 기체에서 정하고 상대에게 알린다. 대시로 저속이 끊긴 것은 던지기로 치지 않는다
func _update_disc(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if p.up.celes_throw <= 0: return
	var d: Dictionary = k.disc
	if d.is_empty():
		k.disc_cd = max(0.0, k.disc_cd - dt)
		if p.focus_in: k.held += dt
		else:
			if p.local and p.firing and k.held >= DISC.hold and k.disc_cd <= 0.0:
				g.kit_tell(p, ["t", int(k.sh)])
				_throw(g, p, int(k.sh))
			k.held = 0.0
		return
	k.held = 0.0
	d.t += dt
	if not d.back:
		d.y -= DISC.sp * (1.0 - 0.7 * d.t / DISC.out) * dt
		if d.t >= DISC.out:
			d.back = true
			d.hit = {}     # 돌아올 때 같은 적을 한 번 더 친다
	else:
		var q: Vector2 = Vector2(d.x, d.y).move_toward(Vector2(p.x, p.y - 12.0), DISC.back * dt)
		d.x = q.x
		d.y = q.y
		if q.distance_to(Vector2(p.x, p.y - 12.0)) < 6.0 or d.t > DISC.life:
			k.disc = {}
			k.disc_cd = DISC.rest
			g.add_fx("celes-shield-hit", p.x, p.y - 16.0, p.fx)
			return
	for e in g.foes:
		if e.dead or d.hit.has(e.id) or Vector2(e.x - d.x, e.y - d.y).length() > DISC.r + e.r: continue
		d.hit[e.id] = true
		g.hurt(e, DISC.dmg, p.idx, "sub")
		g.add_fx("celes-shield-hit", d.x, d.y, p.fx)
	for b in g.bul:
		if d.left <= 0: break
		if b.dead or Vector2(b.x - d.x, b.y - d.y).length() > DISC.r + b.b.r: continue
		g.block_bullet(b)
		g.add_fx("celes-shield-hit", b.x, b.y, p.fx)
		d.left -= 1
		_charge(g, p, b)
		if p.up.reflect > 0: _reflect(g, p, b)
		if k.emp <= 0.0 or p.up.oath <= 0: k.sh = max(0.0, k.sh - 1.0)

func _throw(g, p, n: int) -> void:
	p.kit.disc = {"x": p.x, "y": p.y - 18.0, "t": 0.0, "back": false, "left": n, "hit": {}}
	g.add_fx("celes-shield-hit", p.x, p.y - 18.0, p.fx)

## 방패로 막기. 완벽한 방어의 창 안이거나 맹세 중이면 닳지 않는다
func _block(g, p) -> void:
	var k: Dictionary = p.kit
	var parry: bool = p.up.parry > 0 and k.focus_t < PARRY.win
	var hold: bool = parry or (k.emp > 0.0 and p.up.oath > 0)
	for b in g.bul:
		if b.dead: continue
		if p.up.aegis > 0:
			if Vector2(b.x - p.x, b.y - p.y).length() > AEGIS.r + b.b.r: continue
		else:
			if abs(b.x - p.x) > 15.0 + b.b.r or b.y > p.y - 12.0 or b.y < p.y - 30.0 - b.b.r: continue
			# 정면에서 방패 쪽(아래)으로 날아오는 탄만: 옆으로 흘러가거나 위로 가는 탄은 막지 않는다
			if absf(angle_difference(b.ang, PI / 2.0)) > SHIELD_FRONT: continue
		g.block_bullet(b)
		g.add_fx("celes-shield-hit", b.x, b.y, p.fx)
		k.sh_flash = 0.12
		_charge(g, p, b)
		if parry:
			k.boost = PARRY.boost * 2
			g.add_shot({"x": b.x, "y": b.y, "ang": UP, "sp": 460.0, "dmg": PARRY.dmg, "r": 4.0, "turn": 6.0, "range": 360.0, "owner": p.idx, "src": "sub", "draw": k.draw_bolt})
		if p.up.oath >= 2 and k.emp > 0.0: k.extra = min(OATH.extra_max, k.extra + 1)
		if p.up.reflect > 0: _reflect(g, p, b)
		if not hold:
			k.sh -= 1.0
			if k.sh < 1.0 and p.up.shieldbash >= 2: _pop(g, p)
		if k.sh < 1.0: break

## 되받아치기: 막은 탄이 빛의 화살이 된다
func _reflect(g, p, b) -> void:
	var rs := {"x": b.x, "y": b.y, "ang": UP, "sp": 420.0, "dmg": REFLECT.dmg, "r": 4.0, "turn": 5.0, "range": 320.0, "owner": p.idx, "src": "sub", "draw": p.kit.draw_bolt}
	if p.up.reflect >= 2:
		rs.pen = 2
		var near_b = null
		var nd := 16.0
		for b2 in g.bul:
			if b2.dead: continue
			var d2 := Vector2(b2.x - b.x, b2.y - b.y).length()
			if d2 < nd: nd = d2; near_b = b2
		if near_b: g.block_bullet(near_b)
	g.add_shot(rs)

## 막은 빛을 한 칸 담는다. cycle 은 몇 번째로 모으는 중인지: 다 쓴 뒤에 늦게 온 소식은 버린다
func _charge(g, p, b) -> void:
	var k: Dictionary = p.kit
	if k.light >= LIGHT.max or k.seen.has(b.id): return
	k.seen[b.id] = true
	k.light += 1
	if p.local or g.auth: g.kit_tell(p, ["l", k.cycle, b.id])
	if p.local and k.light >= LIGHT.max: g.sfx("tick", 0.1, 0.9)

func on_kit(g, p, d: Array) -> void:
	var k: Dictionary = p.kit
	match d[0]:
		"t": _throw(g, p, int(d[1]))
		"l":
			if int(d[1]) != k.cycle or k.seen.has(int(d[2])): return
			k.seen[int(d[2])] = true
			k.light = mini(LIGHT.max, k.light + 1)
		"u":
			k.cycle = int(d[1])
			k.light = 0
			k.seen.clear()

## 방패 강타 2단계: 방패가 다 닳는 순간 터진다
func _pop(g, p) -> void:
	g.add_fx("burst", p.x, p.y - 10.0, p.fx)
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < BASH.pop_r: g.block_bullet(b)
	for e in g.foes:
		if not e.dead and Vector2(e.x - p.x, e.y - p.y).length() < BASH.pop_r + e.r: g.hurt(e, BASH.pop_dmg, p.idx, "sub")

## 성역과 빛의 띠
func _update_zones(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for z in k.sanct:
		z.t -= dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - z.x, b.y - z.y).length() < SANCT.r: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - z.x, e.y - z.y).length() < SANCT.r + e.r: g.hurt(e, SANCT.dps * dt, p.idx, "burst")
		if Vector2(p.x - z.x, p.y - z.y).length() < SANCT.r: k.sh = float(_shield_max(p))
	k.sanct = k.sanct.filter(func(z): return z.t > 0.0)
	for z in k.paths:
		z.t -= dt
		var a: Vector2 = z.a
		var b2: Vector2 = z.b
		for b in g.bul:
			if not b.dead and Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.y), a, b2).distance_to(Vector2(b.x, b.y)) < PATH.w / 2.0 + b.b.r: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), a, b2).distance_to(Vector2(e.x, e.y)) < PATH.w / 2.0 + e.r: g.hurt(e, PATH.dps * dt, p.idx, "dash")
	k.paths = k.paths.filter(func(z): return z.t > 0.0)
	# 삼연 일섬: 남은 일섬을 차례로
	for t in k.trip:
		t.t -= dt
		if t.t <= 0.0: _slash(g, p, t.x, t.y, t.ang, TRIPLE.k)
	k.trip = k.trip.filter(func(t): return t.t > 0.0)

## 버스트: 빛의 일섬. 거대한 초승달 검기가 날아가며 탄을 지우고 벤다. (변형: 성역, 삼연 일섬)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 520.0, 0.5)
	g.shake = 0.3
	k.emp = OATH.t
	if p.up.oath > 0: k.sh = float(_shield_max(p))
	if p.up.sanctum > 0:
		k.sanct.append({"x": p.x, "y": p.y - 20.0, "t": SANCT.t * p.mods.bdur})
		return
	if p.up.triple > 0:
		_slash(g, p, p.x, p.y, UP, TRIPLE.k)
		k.trip.append({"t": TRIPLE.gap, "x": p.x, "y": p.y, "ang": UP - TRIPLE.tilt})
		k.trip.append({"t": TRIPLE.gap * 2.0, "x": p.x, "y": p.y, "ang": UP + TRIPLE.tilt})
		return
	_slash(g, p, p.x, p.y, UP, 1.0)

## 초승달 일섬 하나: 그림 하나(판정 없음)와, 초승달 호를 따라 늘어선 보이지 않는 판정 조각들이 같은 속도로 나아간다.
## 그림의 기준점은 앞날 꼭대기에서 18 아래, 호는 반지름 150 (fx/dsrl/celes-burst.js).
func _slash(g, p, x: float, y: float, ang: float, mul: float) -> void:
	var k: Dictionary = p.kit
	var fwd := Vector2(cos(ang), sin(ang))
	var side := Vector2(-fwd.y, fwd.x)
	var o := Vector2(x, y) + fwd * 20.0
	# 그림용 탄은 42 뒤에 두고 42 앞에 그린다: 탄이 화면 밖으로 나가 사라질 때 그림도 막 화면을 벗어난다
	g.add_shot({"x": o.x - fwd.x * 42.0, "y": o.y - fwd.y * 42.0, "ang": ang, "sp": 330.0, "dmg": 0.0, "r": -999.0, "owner": -1, "draw": k.draw_burst})
	for i in 9:
		var dx: float = (i - 4) * 26.0
		var ay: float = -18.0 + 150.0 - sqrt(150.0 * 150.0 - dx * dx) + 9.0   # 호의 두꺼운 부분 가운데 (앞쪽이 -)
		var q: Vector2 = o + side * dx - fwd * ay
		g.add_shot({"x": q.x, "y": q.y, "ang": ang, "sp": 330.0, "dmg": 520.0 * mul, "r": 18.0, "pierce": true, "clear": 22.0, "owner": p.idx, "src": "burst", "draw": k.draw_none})

## 대시: 방패를 앞세운 돌진. 방패 앞의 탄을 지우고, 몸에 닿은 적에게 대시 한 번에 한 번씩 피해를 준다.
## 양쪽 화면에서 불리고 위치는 출발·도착점으로 똑같이 계산한다. 피해는 g.hurt 가 호스트에서만 준다.
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.rush_hit = {}
	# 연속 돌진: 창 안에서 쓴 두 번째 돌진
	k.second = k.chain > 0.0
	k.chain = 0.0
	g.add_fx("celes-shield-hit", p.dash_from.x, p.dash_from.y, p.fx)

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	# 적에게 닿은 돌진은 담긴 빛을 다 쓴다
	if g.auth and k.light > 0 and not k.rush_hit.is_empty():
		k.light = 0
		k.seen.clear()
		k.cycle += 1
		g.kit_tell(p, ["u", k.cycle])
	if p.up.lightpath > 0: k.paths.append({"a": p.dash_from, "b": p.dash_to, "t": PATH.t})
	if p.up.doublecharge > 0 and not k.second:
		k.chain = DOUBLE.win
		p.dash_cd = 0.0
	k.second = false

func dash_tick(g, p, k: float) -> void:
	var pos: Vector2 = g.dash_at(p, k)
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	var front: Vector2 = pos + dir * RUSH.shield
	for b in g.bul:
		if not b.dead and front.distance_to(Vector2(b.x, b.y)) < RUSH.clear_r + b.b.r:
			# 방패로 지운 탄도 대시로 피한 탄처럼 게이지가 된다 (지우면 run.gd 의 대시 회피 판정에 잡히지 않으므로)
			g.dash_dodge(p, b)
			g.block_bullet(b)
	var lt: int = p.kit.light
	var wide: float = LIGHT.r * lt
	for e in g.foes:
		if e.dead or p.kit.rush_hit.has(e.id): continue
		if pos.distance_to(Vector2(e.x, e.y)) < RUSH.hit_r + wide + e.r or front.distance_to(Vector2(e.x, e.y)) < RUSH.clear_r + wide + e.r:
			p.kit.rush_hit[e.id] = true
			g.hurt(e, (RUSH.dmg + LIGHT.dmg * lt) * (DOUBLE.k if p.kit.second else 1.0), p.idx, "dash")
			g.add_fx("celes-shield-hit", front.x, front.y, p.fx)
			for i in lt:   # 담긴 빛만큼 빛이 옆으로 터진다
				var bp: Vector2 = front + dir.orthogonal() * (i - (lt - 1) / 2.0) * 18.0 + dir * 8.0
				g.add_fx("celes-shield-hit", bp.x, bp.y, p.fx)
			g.shake = max(g.shake, 0.08 + 0.05 * lt)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 성역: 쓴 자리의 둥근 빛
	for z in k.sanct:
		var a: float = clamp(z.t, 0.0, 1.0)
		D.ring(c, Vector2(z.x, z.y), SANCT.r, GOLD, 0.7 * a, 0.0, TAU, 2.0)
		D.ring(c, Vector2(z.x, z.y), SANCT.r - 5.0 + sin(g.time * 6.0) * 2.0, WHITE, 0.35 * a, 0.0, TAU, 1.0)
	# 빛의 궤적: 돌진한 길의 띠
	for z in k.paths:
		D.streak(c, z.a, z.b, GOLD, clamp(z.t / PATH.t, 0.0, 1.0), PATH.w * 0.6)
	if p.dash_t > 0.0:
		# 돌진: 지나온 길에 베인 빛 자국, 앞에는 진행 방향으로 돌린 방패
		var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
		var th: Dictionary = p.fx["celes-thrust"]
		var mid: Vector2 = p.dash_from.lerp(Vector2(p.x, p.y), 0.55)
		D.fx_rot(c, th, mini(th.n - 1, int(g.dash_k(p) * 0.6 * th.n)), dir.angle(), mid.x, mid.y, Color.WHITE, 1.4)
		var sh0: Dictionary = p.fx["celes-shield"]
		var sp: Vector2 = Vector2(p.x, p.y) + dir * 20.0
		D.fx_rot(c, sh0, D.loop_frame(g, sh0), dir.angle() + PI / 2.0, sp.x, sp.y, Color(1.4, 1.4, 1.4), 1.0 + 0.22 * k.light)
		# 담긴 빛: 방패 앞에 겹겹이 두른 빛의 호
		for i in k.light:
			D.ring(c, Vector2(p.x, p.y), 24.0 + i * 5.0, GOLD, 0.9 - 0.2 * i, dir.angle() - 0.9, dir.angle() + 0.9, 2.0)
		return
	var n: int = int(k.sh)
	# 던진 방패: 빙글 돌며 날아간다
	if not k.disc.is_empty():
		var ds: Dictionary = p.fx["celes-shield"]
		D.fx_rot(c, ds, D.loop_frame(g, ds), g.time * 22.0, k.disc.x, k.disc.y, Color(1.4, 1.4, 1.4) if k.disc.left > 0 else Color(0.9, 0.9, 1.0), 1.1)
		D.ring(c, Vector2(k.disc.x, k.disc.y), DISC.r, GOLD, 0.6, g.time * 22.0, g.time * 22.0 + PI, 1.5)
	# 담긴 빛: 머리 위에 떠 있는 빛 조각. 가득 차면 반짝인다
	for i in k.light:
		var lp := Vector2(p.x + (i - (k.light - 1) / 2.0) * 7.0, p.y - 27.0 + sin(g.time * 4.0 + i) * 1.0)
		var lk: float = 0.75 + 0.25 * sin(g.time * 10.0) if k.light >= LIGHT.max else 0.7
		c.draw_colored_polygon(PackedVector2Array([lp + Vector2(0, -3.5), lp + Vector2(2.2, 0), lp + Vector2(0, 3.5), lp + Vector2(-2.2, 0)]), D.tc(Color(GOLD, lk)))
		D.dot(c, Rect2(lp.x - 0.75, lp.y - 0.75, 1.5, 1.5), WHITE, 0.5 * lk)
	if p.focus > 0.5 and n > 0 and k.disc.is_empty():
		if p.up.aegis > 0:
			# 빛의 방벽: 둘레를 감싸는 둥근 막
			D.ring(c, Vector2(p.x, p.y), AEGIS.r, GOLD, 1.0 if k.sh_flash > 0.0 else 0.6, 0.0, TAU, 1.5)
		else:
			# 방패: 앞쪽의 호. 방금 막았으면 밝게 번쩍인다. 받아치기 창이면 더 밝다
			var sh: Dictionary = p.fx["celes-shield"]
			var br: bool = k.sh_flash > 0.0 or (p.up.parry > 0 and k.focus_t < PARRY.win)
			D.fx_frame(c, sh, D.loop_frame(g, sh), p.x, p.y - 16.0, 1.0, Color(1.6, 1.6, 1.6) if br else Color.WHITE)
	# 남은 방패 수: 발밑의 점
	var mx: int = _shield_max(p)
	for i in mx:
		var px: float = roundf(p.x) - mx * 2 + i * 4 + 1
		if i < n: D.dot(c, Rect2(px, roundf(p.y) + 22, 2, 2), GOLD)
		else: c.draw_rect(Rect2(px, roundf(p.y) + 22, 2, 2), D.tc(Color(0.3, 0.3, 0.4, 0.7)))
