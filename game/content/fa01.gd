# FA-01 — 감정을 가진 후속 기체. FA-00의 짝. 전투 수치는 초안·임시다.
# 포가 저절로 충전되고, 다 차면 굵은 빔을 쏜다. 탄에 스치면 충전이 빨라진다. 빔 사이에는 작은 펄스탄이 나간다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/fa01-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const AMBER := Color("ffb347")
const HOT := Color("fff4d0")
const CHARGE_TIME := 1.5

var id := "fa01"
var name := "FA-01"
var title := "버려진 후속기"
var asset := "fa01"
var color := Color("ffa040")
# 대시: 뒤로 펄스탄을 산탄처럼 쏘며 도약 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "leap"}
# 도약 산탄: 뛰어오를 때 n 발, 정점에서 n-1 발, 진행 반대 방향 부채꼴(fan 라디안), 한 발 피해 dmg, 사거리 life 초 (임시값).
# 일곱 발이 한 적에게 다 맞으면 약 52
const LEAP_SHOT := {"n": 4, "fan": 0.9, "dmg": 7.5, "sp": 380.0, "life": 0.45}
# 기본 성능 (임시값). 펄스탄은 원거리 화력 기준(65±10%)에 맞춰 2.2
const PULSE := {"dmg": 2.2, "every": 0.16, "n": 2}
const BEAM := {"dps": 150.0, "t": 0.7, "w": 12.0, "focus": 1.35}
# 강화 수치 (임시값)
const PRISM := {"tilt": 0.21, "w": 6.0, "k": 0.45}   # 양옆 줄의 피해 배율 (가운데는 그대로)
const RAIL := {"dmg": 75.0, "w": 10.0, "flash": 0.14}
const TRACK := {"max": 0.61, "turn": 1.22, "k": 0.9}
const HEAT := {"r": 30.0, "end_r": 40.0, "end_dmg": 50.0}
const FEED := {"per_hit": [0.02, 0.04], "dmg2": 1.25}
const MISSILE := {"every": 0.6, "n": 4, "dmg": 6.0, "r": 14.0}
const FULL := {"every": 0.18}
const OVERDRIVE := {"t": 8.0, "w": 0.8, "k": 1.2}
const ORBIT := {"t": 2.2, "n": 3, "w": 20.0, "dps": 300.0}
const VENT := {"per": 0.35, "extra": 2}
const OVERLOAD := {"step": 0.08, "cap": 0.8, "k": 1.2}
const SEEKER := {"turn": 6.0, "extra": 2, "life": 1.2}
# ── 상점 카드 (extras)
# 가변 출력: 버스트 기둥의 반폭과 초당 피해. 저속이면 가늘고 세게, 놓으면 넓고 약하게 (기본은 23·420)
const VARY := {"half": [34.0, 10.0], "dps": [330.0, 530.0]}
# 반동 포격: 아래쪽(기울기 down 넘게)으로 뛰면 위로 굵은 관통탄 한 발. 피해 dmg(단계별)
const RECOIL := {"down": 0.5, "dmg": [40.0, 65.0], "sp": 520.0, "pen": 3}
# 진화 '열폭주'(피드백 회로 + 과부하): 빔에 닿은 적에 열이 쌓이고(최대 cap 초), 빔이 끝나면 터진다.
# 닿은 1초당 피해 per, 터지는 자리 반지름 r 안의 탄을 지운다 (임시값)
const MELT := {"per": 38.0, "cap": 1.5, "r": 18.0}
var stats := {"speed": 162.0, "focus_speed": 74.0, "max_hp": 3, "hit_r": 1.6}
var form_name := "자동 충전"   # 첫 번째 전투 방식의 이름 (두 번째는 fa01_b.gd)
var quotes := {"win": "\"해냈어…! 나, 실패작 아니지?\"", "lose": "\"미안해… 조금만 쉬었다가, 다시 일어날게.\""}
# 타이틀 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "폐허 도시의 하늘",
	"intro": "FA-00이 감정을 덜어 내 강해졌다고 판단해, 반대로 감정 모듈을 더해 만든 후속기. 지나치게 강하면서 감정까지 가진 채 태어나, 빅 브라더와 시안의 합작으로 폐기되어 버려졌다. 고철로 제 몸을 고쳐 가며 살아남았고, 언니라 부르는 FA-00을 구하고 균열도 막으러 나섰다.",
	"trait": "빔을 맞히면 가장 세다. 탄을 스칠수록 빔이 빨리 찬다.",
	"skills": [
		["기본 공격", "충전 빔. 저절로 충전되어 굵은 빔이 곧게 나간다. 저속 중에는 가늘고 세진다."],
		["보조", "펄스탄. 빔을 쏘지 않는 동안 나가며 적을 따라간다."],
		["버스트", "최대 출력. 2.2초 동안 굵은 빔을 쏘며 기둥 안의 탄을 지운다."],
		["대시", "도약. 뛰어오르며 진행 반대 방향으로 펄스탄을 산탄처럼 두 번 흩뿌린다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "prism", "branch": "기본 · 변형", "cat": "atk", "name": "분광 빔", "max": 1, "excl": ["railgun", "tracking"],
			"desc": func(_lv): return "빔 양옆(±12°)으로 가는 빔 두 줄이 더 나간다. 곁줄의 피해 0.45배."},
		{"id": "railgun", "branch": "기본 · 변형", "cat": "atk", "name": "레일건", "max": 1, "excl": ["prism", "tracking"],
			"desc": func(_lv): return "충전이 차면 빔 대신 순간 관통탄 한 발(피해 %d). 지나는 길의 탄을 지운다." % RAIL.dmg},
		{"id": "tracking", "branch": "기본 · 변형", "cat": "atk", "name": "추적 빔", "max": 1, "excl": ["prism", "railgun"],
			"desc": func(_lv): return "빔이 가까운 적 쪽으로 기울어 따라간다(최대 ±35°). 피해 0.9배."},
		{"id": "heatsink", "branch": "기본", "cat": "util", "name": "방열 충격", "max": 2,
			"desc": func(lv): return "빔이 나가는 순간 포구 둘레의 탄을 지운다." + (" 빔이 끝날 때 방열 폭발: 둘레 탄을 지우고 적에게 %d." % HEAT.end_dmg if lv >= 2 else "")},
		{"id": "feedback", "branch": "보조", "cat": "atk", "name": "피드백 회로", "max": 2,
			"desc": func(lv): return "펄스탄이 적에 맞을 때마다 빔 충전 +%d%%." % roundi(FEED.per_hit[lv - 1] * 100.0) + (" 펄스탄 피해 +25%." if lv >= 2 else "")},
		{"id": "missile", "branch": "보조 · 변형", "cat": "atk", "name": "소형 미사일", "max": 1, "excl": ["fullfire"],
			"desc": func(_lv): return "펄스탄 대신 0.6초마다 미사일 4발. 옆으로 퍼졌다 적에게 꺾여 들어가 작게 터진다(발당 %d)." % MISSILE.dmg},
		{"id": "fullfire", "branch": "보조 · 변형", "cat": "atk", "name": "동시 사격", "max": 1, "excl": ["missile"],
			"desc": func(_lv): return "빔을 쏘는 동안에도 펄스탄이 쉬지 않고 나간다. 대신 펄스 간격이 조금 길어진다."},
		{"id": "overdrive", "branch": "버스트 · 변형", "cat": "atk", "name": "오버드라이브", "max": 1, "excl": ["orbital", "fa01_vary"],
			"desc": func(_lv): return "버스트를 쓰면 8초 동안 빔이 쉬지 않고 나간다(폭 0.8배, 피해 1.2배)."},
		{"id": "orbital", "branch": "버스트 · 변형", "cat": "atk", "name": "궤도 포격", "max": 1, "excl": ["overdrive", "fa01_vary"],
			"desc": func(_lv): return "버스트가 위성 빔 세 줄이 되어 화면을 왼쪽에서 오른쪽으로 쓸어 간다. 닿은 탄은 사라진다."},
		{"id": "ventjump", "branch": "대시", "cat": "util", "name": "배기 대시", "max": 2,
			"desc": func(lv): return "대시할 때마다 빔 충전 +%d%%." % roundi(VENT.per * 100.0 * lv) + (" 도약 산탄 +%d발." % VENT.extra if lv >= 2 else "")},
		{"id": "seeker", "branch": "대시 · 변형", "cat": "atk", "name": "추진 유도탄", "max": 1,
			"desc": func(_lv): return "도약 산탄이 적을 쫓는 유도탄이 되고, 한 번에 2발씩 더 나간다."},
		{"id": "overload", "branch": "특성", "cat": "atk", "name": "과부하", "max": 2,
			"desc": func(lv): return "빔을 쏘는 동안 탄을 스치면 빔이 더 오래 나간다(최대 +0.8초)." + (" 늘어난 동안 빔이 붉어지고 피해 1.2배·폭 +4." if lv >= 2 else "")},
		# 진화: 피드백 회로와 과부하를 모두 최대로 모으면 나온다
		{"id": "evo_fa01", "branch": "진화", "cat": "atk", "name": "열폭주", "max": 1, "evo": ["feedback", "overload"],
			"desc": func(_lv): return "빔에 닿은 적이 달아올라 빔이 끝날 때 터진다. 닿은 1초당 피해 %d, 둘레 탄을 지운다." % MELT.per},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "fa01_vary", "branch": "버스트 · 변형", "cat": "atk", "name": "가변 출력", "max": 1, "excl": ["overdrive", "orbital"],
			"desc": func(_lv): return "버스트 빔이 저속 중에는 가늘고 세지며(초당 %d), 놓으면 넓게 퍼져 탄을 더 많이 지운다(초당 %d)." % [VARY.dps[1], VARY.dps[0]]},
		{"id": "fa01_recoil", "branch": "대시", "cat": "atk", "name": "반동 포격", "max": 2,
			"desc": func(lv): return "아래쪽으로 뛰면 떠난 자리에서 위로 굵은 관통탄이 나간다(피해 %d)." % RECOIL.dmg[lv - 1]},
	]

func init(g, p) -> void:
	p.kit = {"charge": 0.0, "beam_t": 0.0, "burst_t": 0.0, "pulse_cd": 0.0, "over": 0.0, "od_t": 0.0, "orb_t": 0.0,
		"ang": 0.0, "rail_t": 0.0, "rail_x": 0.0, "fire_cd": 0.0, "msl_cd": 0.0, "heat": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_pulse = func(c, s): D.fx_rot(c, fxs["fa01-pulse"], D.loop_frame(g, fxs["fa01-pulse"]), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_spark = func(c, s): D.fx_frame(c, fxs["fa01-spark"], D.loop_frame(g, fxs["fa01-spark"]), s.x, s.y)
	# 소형 미사일: 맞으면 작게 터진다 (피해는 호스트만)
	k.missile_hit = func(s, e):
		g.add_fx("fa01-spark", s.x, s.y, p.fx)
		for f in g.foes:
			if not f.dead and f != e and Vector2(f.x - s.x, f.y - s.y).length() < MISSILE.r + f.r: g.hurt(f, _missile_dmg() * 0.5, p.idx, "sub")
	k.pulse_hit = func(_s, _e):
		if p.up.feedback > 0 and k.beam_t <= 0.0 and k.burst_t <= 0.0: k.charge = min(1.0, k.charge + FEED.per_hit[p.up.feedback - 1])
	# 스침: 충전이 빨라진다. 양쪽 화면에서 같은 플레이어의 스침이 모두 이 사건으로 온다.
	g.on("graze", func(q, _b):
		if q == p: _on_graze(g, p))

func _on_graze(_g, p) -> void:
	var k: Dictionary = p.kit
	if k.beam_t > 0.0:
		if p.up.overload > 0 and k.over < OVERLOAD.cap:
			k.beam_t += OVERLOAD.step
			k.over += OVERLOAD.step
	elif k.burst_t <= 0.0: k.charge = min(1.0, k.charge + 0.1)

func _width(p) -> float:
	var w: float = BEAM.w * (0.65 if p.focus_in else 1.0)
	if p.up.overload >= 2 and p.kit.over > 0.0: w += 4.0
	if p.kit.od_t > 0.0: w *= OVERDRIVE.w
	return w

## 포구에서 각도 a(0 = 위) 쪽으로 뻗은 기둥 안의 적을 태운다.
func _burn(g, p, half: float, dps: float, a := 0.0, src := "main") -> void:
	var o := Vector2(p.x, p.y - 16.0)
	var dir := Vector2(sin(a), -cos(a))
	for e in g.foes:
		if e.dead: continue
		var rel := Vector2(e.x, e.y) - o
		var along: float = rel.dot(dir)
		if along < 0.0: continue
		if absf(rel.cross(dir)) < half + e.r: g.hurt(e, dps * g.dt, p.idx, src)

## 지금 빔 한 줄의 피해
func _beam_dps(p) -> float:
	var d: float = BEAM.dps * (BEAM.focus if p.focus_in else 1.0)
	if p.up.tracking > 0: d *= TRACK.k
	if p.up.overload >= 2 and p.kit.over > 0.0: d *= OVERLOAD.k
	if p.kit.od_t > 0.0: d *= OVERDRIVE.k
	return d

func _beam_angles(p) -> Array:
	if p.up.prism > 0: return [-PRISM.tilt, 0.0, PRISM.tilt]
	return [p.kit.ang]

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.rail_t = max(0.0, k.rail_t - dt)
	if k.orb_t > 0.0: _orbital(g, p, dt)
	if k.burst_t > 0.0:
		_burst_tick(g, p, dt)
		return
	_track(g, p, dt)
	var beaming: bool = k.beam_t > 0.0 or k.od_t > 0.0
	if not beaming and not k.heat.is_empty(): _melt(g, p)
	if k.od_t > 0.0:
		k.od_t -= dt
		if p.firing:
			_beams(g, p)
	elif k.beam_t > 0.0:
		if p.firing:
			k.beam_t -= dt
			_beams(g, p)
			if k.beam_t <= 0.0:
				if p.up.heatsink >= 2: _vent_blast(g, p)
				# 과부하로 늘어난 만큼 다음 충전이 빨리 시작된다
				if p.up.overload >= 2: k.charge = min(0.9, k.over)
	else:
		k.charge = min(1.0, k.charge + dt / CHARGE_TIME)
		if k.charge >= 1.0 and p.firing:
			k.charge = 0.0
			k.over = 0.0
			if p.up.heatsink > 0: _purge(g, p, HEAT.r)
			if p.up.railgun > 0: _rail(g, p)
			else: k.beam_t = BEAM.t
	# 펄스탄(또는 미사일): 빔을 쏘지 않는 동안의 기본 사격. 동시 사격이면 빔 중에도
	if beaming and p.up.fullfire == 0: return
	_side(g, p, dt)

## 버스트: 최대 출력. 기둥 안의 탄을 계속 지운다
func _burst_tick(g, p, dt: float) -> void:
	p.kit.burst_t -= dt
	var half: float = _burst_half(p)
	_burn(g, p, half, 420.0 if p.up.fa01_vary <= 0 else lerpf(VARY.dps[0], VARY.dps[1], p.focus), 0.0, "burst")
	for b in g.bul:
		if not b.dead and b.y < p.y and abs(b.x - p.x) < half + b.b.r: g.block_bullet(b)

## 버스트 기둥의 반폭 (가변 출력이면 저속에 따라 달라진다)
func _burst_half(p) -> float:
	return 23.0 if p.up.fa01_vary <= 0 else lerpf(VARY.half[0], VARY.half[1], p.focus)

## 추적 빔: 가까운 적 쪽으로 기운다
func _track(g, p, dt: float) -> void:
	if p.up.tracking <= 0: return
	var t = g.nearest(p.x, p.y - 40.0, 400.0)
	var want := 0.0
	if t and t.y < p.y: want = clamp(atan2(t.x - p.x, p.y - t.y), -TRACK.max, TRACK.max)
	p.kit.ang = move_toward(p.kit.ang, want, TRACK.turn * dt)

## 펄스탄이 꿰뚫는 적 수와 크기 (두 번째 방식의 잔열이 바꾼다)
func _pulse_pen(_p) -> int:
	return 0

func _pulse_sc(_p) -> float:
	return 1.0

func _missile_dmg() -> float:
	return MISSILE.dmg

## 펄스탄 한 발의 피해
func _pulse_dmg(p) -> float:
	return PULSE.dmg * (FEED.dmg2 if p.up.feedback >= 2 else 1.0)

## 펄스탄 또는 소형 미사일
func _side(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if p.up.missile > 0:
		k.msl_cd -= dt
		if not p.firing: k.msl_cd = max(k.msl_cd, 0.0)
		elif k.msl_cd <= 0.0:
			k.msl_cd += MISSILE.every * p.mods.rate
			for i in MISSILE.n:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				g.add_shot({"x": p.x + side * 6.0, "y": p.y - 8.0, "ang": UP + side * (0.9 + 0.25 * (i / 2)), "sp": 260.0, "dmg": _missile_dmg(), "r": 4.0,
					"turn": 5.5, "range": 400.0, "life": 2.0, "sc": 1.2, "owner": p.idx, "src": "sub", "on_hit": k.missile_hit, "draw": k.draw_pulse})
		return
	k.pulse_cd -= dt
	if not p.firing: k.pulse_cd = max(k.pulse_cd, 0.0)
	elif k.pulse_cd <= 0.0:
		k.pulse_cd += (FULL.every if p.up.fullfire > 0 else PULSE.every) * p.mods.rate
		var n: int = PULSE.n
		var dm: float = _pulse_dmg(p)
		for i in n:
			var o: float = i - (n - 1) / 2.0
			g.add_shot({"x": p.x + o * 6.0, "y": p.y - 12.0, "ang": UP + o * (0.03 if p.focus_in else 0.1), "sp": 400.0, "dmg": dm, "r": 3.5,
				"turn": 1.7, "range": 260.0, "pen": _pulse_pen(p), "sc": _pulse_sc(p), "owner": p.idx, "src": "main", "on_hit": k.pulse_hit, "draw": k.draw_pulse})

## 빔 (분광 빔이면 가운데는 그대로, 양옆 줄은 가늘고 약하다)
func _beams(g, p) -> void:
	for a in _beam_angles(p):
		var side: bool = p.up.prism > 0 and a != 0.0
		_burn(g, p, (PRISM.w if side else _width(p)) / 2.0, _beam_dps(p) * (PRISM.k if side else 1.0), a)
	# 열폭주: 빔(가운데 줄)에 닿은 시간만큼 열이 쌓인다. 적의 자리는 양쪽 화면이 같아 열도 같게 쌓인다
	if p.up.get("evo_fa01", 0) > 0:
		var a0: float = 0.0 if p.up.prism > 0 else p.kit.ang
		var o := Vector2(p.x, p.y - 16.0)
		var dir := Vector2(sin(a0), -cos(a0))
		for e in g.foes:
			if e.dead: continue
			var rel := Vector2(e.x, e.y) - o
			if rel.dot(dir) < 0.0 or absf(rel.cross(dir)) >= _width(p) / 2.0 + e.r: continue
			var h: Dictionary = p.kit.heat.get(e.id, {"e": e, "t": 0.0})
			h.t = min(MELT.cap, h.t + g.dt)
			p.kit.heat[e.id] = h

## 열폭주: 빔이 끝나면 달아오른 적이 터진다
func _melt(g, p) -> void:
	for id in p.kit.heat:
		var h: Dictionary = p.kit.heat[id]
		var e = h.e
		if e.dead: continue
		g.add_fx("fa01-spark", e.x, e.y, p.fx)
		if g.fx.size() < 60: g.add_fx("pop", e.x, e.y, p.fx)
		for b in g.bul:
			if not b.dead and Vector2(b.x - e.x, b.y - e.y).length() < MELT.r + b.b.r: g.block_bullet(b)
		g.hurt(e, MELT.per * h.t, p.idx, "main")
	p.kit.heat = {}

## 방열 충격: 포구 둘레의 탄을 지운다
func _purge(g, p, r: float) -> void:
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - (p.y - 20.0)).length() < r: g.block_bullet(b)

func _vent_blast(g, p) -> void:
	_purge(g, p, HEAT.end_r)
	g.add_fx("fa01-spark", p.x, p.y - 20.0, p.fx)
	for e in g.foes:
		if not e.dead and Vector2(e.x - p.x, e.y - (p.y - 20.0)).length() < HEAT.end_r + e.r: g.hurt(e, HEAT.end_dmg, p.idx, "main")

## 레일건: 위로 곧게 순간 관통. 기둥 안의 적 모두에게 한 번, 탄은 지운다
func _rail(g, p) -> void:
	var k: Dictionary = p.kit
	k.rail_t = RAIL.flash
	k.rail_x = p.x
	g.shake = max(g.shake, 0.12)
	for e in g.foes:
		if not e.dead and e.y < p.y and abs(e.x - p.x) < RAIL.w / 2.0 + e.r: g.hurt(e, RAIL.dmg, p.idx, "main")
	for b in g.bul:
		if not b.dead and b.y < p.y and abs(b.x - p.x) < RAIL.w / 2.0 + b.b.r: g.block_bullet(b)

## 궤도 포격: 위성 빔 세 줄이 왼쪽에서 오른쪽으로 쓸어 간다
func _orbit_xs(p) -> Array:
	var k: float = 1.0 - p.kit.orb_t / (ORBIT.t * p.mods.bdur)
	var xs: Array = []
	for i in ORBIT.n: xs.append(-30.0 + (C.W + 60.0) * clamp(k * 1.6 - i * 0.3, 0.0, 1.0))
	return xs

func _orbital(g, p, dt: float) -> void:
	p.kit.orb_t -= dt
	for x in _orbit_xs(p):
		for e in g.foes:
			if not e.dead and abs(e.x - x) < ORBIT.w / 2.0 + e.r: g.hurt(e, ORBIT.dps * dt, p.idx, "burst")
		for b in g.bul:
			if not b.dead and abs(b.x - x) < ORBIT.w / 2.0 + b.b.r: g.block_bullet(b)

## 버스트: 최대 출력. 굵은 빔을 2.2초 동안 내쏘며 기둥 안의 탄을 지운다. (변형: 오버드라이브, 궤도 포격)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 520.0, 0.35)
	g.shake = 0.4
	k.beam_t = 0.0
	if p.up.overdrive > 0:
		k.od_t = OVERDRIVE.t * p.mods.bdur
		return
	if p.up.orbital > 0:
		k.orb_t = ORBIT.t * p.mods.bdur
		return
	k.burst_t = 2.2 * p.mods.bdur

## 대시: 도약. 뛰어오르는 순간과 정점에서 진행 반대 방향으로 펄스탄 산탄을 쏜다.
## 양쪽 화면에서 불리고 방향은 출발·도착점으로 정해져 똑같다(무작위 없음). 피해는 g.hurt 가 호스트에서만 준다.
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.leap_n = 1
	_leap_volley(g, p, p.dash_from, _leap_n(p))
	if p.up.fa01_recoil > 0 and (p.dash_to - p.dash_from).normalized().y > RECOIL.down:
		g.add_shot({"x": p.dash_from.x, "y": p.dash_from.y - 14.0, "ang": UP, "sp": RECOIL.sp, "dmg": RECOIL.dmg[p.up.fa01_recoil - 1], "r": 8.0,
			"pen": RECOIL.pen, "life": 1.0, "sc": 2.4, "owner": p.idx, "src": "dash", "draw": k.draw_pulse})
	if p.up.ventjump > 0 and k.beam_t <= 0.0 and k.burst_t <= 0.0: k.charge = min(1.0, k.charge + VENT.per * p.up.ventjump)

func _leap_n(p) -> int:
	return LEAP_SHOT.n + (VENT.extra if p.up.ventjump >= 2 else 0) + (SEEKER.extra if p.up.seeker > 0 else 0)

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and p.kit.get("leap_n", 2) < 2:
		p.kit.leap_n = 2
		_leap_volley(g, p, p.dash_from.lerp(p.dash_to, 0.5), _leap_n(p) - 1)

## 진행 반대 방향 부채꼴. 두 번째는 한 발 적게 쏴서 첫 번째의 빈틈 사이로 나간다
func _leap_volley(g, p, at: Vector2, n: int) -> void:
	var back: float = (p.dash_from - p.dash_to).angle()
	var step: float = LEAP_SHOT.fan / (LEAP_SHOT.n - 1)
	for i in n:
		var o: float = (i - (n - 1) / 2.0) * step
		var s := {"x": at.x, "y": at.y, "ang": back + o, "sp": LEAP_SHOT.sp, "dmg": LEAP_SHOT.dmg, "r": 4.0,
			"life": LEAP_SHOT.life, "sc": 1.3, "owner": p.idx, "src": "dash", "draw": p.kit.draw_pulse}
		if p.up.seeker > 0:
			s.turn = SEEKER.turn
			s.range = 400.0
			s.life = SEEKER.life
		g.add_shot(s)
	g.add_fx("fa01-spark", at.x, at.y, p.fx)

## 빔 기둥: 빛결이 흐르는 띠(D.beam)를 포구에서 위로 세운다. a 만큼 기울여 그린다(0 = 위). w 는 보이는 폭.
## 버스트의 넓은 기둥은 화면을 오래 덮으므로 흰 심지를 옅게 해 눈부시지 않게 한다
func _column(c: CanvasItem, g, p, w: float, wide: bool, a := 0.0, tint_in := Color(-1, 0, 0)) -> void:
	var o := Vector2(roundf(p.x), roundf(p.y) - 16.0)
	var col: Color = Color(1.0, 0.62, 0.2) if tint_in.r < 0.0 else Color(1.0, 0.62, 0.2) * tint_in
	col = Color(col.r * 1.25, col.g * 1.25, col.b * 1.25)   # 넓은 몸통이 갈색으로 가라앉지 않게
	D.beam(c, g, o, UP + a, 560.0, w, col, 1.0, true, 0.62 if wide else 0.95)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 궤도 포격: 하늘에서 내리꽂히는 기둥 세 줄 (화면 전체 높이)
	if k.orb_t > 0.0:
		for x in _orbit_xs(p):
			var fake := {"x": x, "y": C.H + 40.0}
			_column(c, g, fake, ORBIT.w, false, 0.0, Color(1.0, 0.85, 0.7))
	if k.rail_t > 0.0:
		var rk: float = k.rail_t / RAIL.flash
		D.beam(c, g, Vector2(k.rail_x, p.y - 16.0), UP, 560.0, RAIL.w * rk, Color(1.0, 0.86, 0.5), rk)
	if k.burst_t > 0.0: _column(c, g, p, 2.0 * _burst_half(p) * min(1.0, k.burst_t * 4.0), true)
	elif (k.beam_t > 0.0 or k.od_t > 0.0) and p.firing:
		for a in _beam_angles(p): _column(c, g, p, PRISM.w if p.up.prism > 0 and a != 0.0 else _width(p), false, a, _beam_tint(p))
	if k.beam_t <= 0.0 and k.burst_t <= 0.0 and k.od_t <= 0.0: _draw_charge(c, g, p)

## 빔의 빛깔 (r < 0 이면 기본)
func _beam_tint(p) -> Color:
	return Color(1.0, 0.6, 0.5) if p.up.overload >= 2 and p.kit.over > 0.0 else Color(-1, 0, 0)

func _draw_charge(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 충전: 다 차 가면 빛 알갱이가 모이고, 발밑의 막대가 밝아진다
	if k.charge > 0.55:
		var ch: Dictionary = p.fx["fa01-charge"]
		D.fx_frame(c, ch, D.loop_frame(g, ch), p.x, p.y - 6.0, 1.0, Color(1, 1, 1, (k.charge - 0.55) / 0.45))
	var x: float = roundf(p.x)
	var y: float = roundf(p.y) + 22.0
	c.draw_rect(Rect2(x - 8, y, 16, 2), D.tc(Color(0.25, 0.2, 0.15, 0.8)))
	D.dot(c, Rect2(x - 8, y, roundf(16.0 * k.charge), 2), HOT if k.charge > 0.85 else AMBER, 0.25)
