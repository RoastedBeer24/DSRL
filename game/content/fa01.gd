# FA-01 — 감정을 가진 후속 기체. FA-00의 짝. 전투 수치는 초안·임시다.
# 포가 저절로 충전되고, 다 차면 굵은 빔을 쏜다. 탄에 스치면 충전이 빨라진다. 빔 사이에는 작은 펄스탄이 나간다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/fa01-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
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
var stats := {"speed": 162.0, "focus_speed": 74.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"해냈어…! 나, 실패작 아니지?\"", "lose": "\"미안해… 조금만 쉬었다가, 다시 일어날게.\""}
# 제목 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "폐허 도시의 하늘",
	"intro": "FA-00의 후속기. 감정이 너무 많다는 이유로 버려졌다. 스스로 몸을 고쳐 가며 떠돌고, FA-00을 언니라 부른다.",
	"trait": "빔을 맞히면 가장 세다. 탄을 스칠수록 빔이 빨리 찬다.",
	"skills": [
		["메인 샷", "충전 빔. 저절로 충전되어 굵은 빔이 곧게 나간다. 저속 중에는 가늘고 세진다."],
		["서브웨폰", "펄스탄. 빔을 쏘지 않는 동안 나가며 적을 따라간다."],
		["버스트", "최대 출력. 2.2초 동안 굵은 빔을 쏘며 기둥 안의 탄을 지운다."],
		["대시", "도약. 뛰어오르며 진행 반대 방향으로 펄스탄을 산탄처럼 두 번 흩뿌린다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "cap", "branch": "빔", "name": "대용량 축전기", "max": 3,
			"desc": func(lv): return "빔이 %.2f초 동안 나간다." % (0.7 + 0.2 * lv)},
		{"id": "coil", "branch": "빔", "name": "가속 코일", "max": 2,
			"desc": func(lv): return "충전이 %d%% 빨라진다." % (15 * lv)},
		{"id": "lens", "branch": "빔", "name": "확산 렌즈", "max": 2,
			"desc": func(lv): return "빔 폭 +%d." % (5 * lv)},
		{"id": "melt", "branch": "빔", "name": "용해 출력", "max": 2,
			"desc": func(lv): return "빔 피해 +%d%%." % (18 * lv)},
		{"id": "purge", "branch": "빔", "name": "방열 충격", "max": 1,
			"desc": func(_lv): return "빔이 나가는 순간 포구 주변의 탄을 지운다."},
		{"id": "pulse", "branch": "펄스", "name": "보조 포문", "max": 3,
			"desc": func(lv): return "한 번에 나가는 펄스탄 %d발." % (2 + lv)},
		{"id": "seek", "branch": "펄스", "name": "추적 펄스", "max": 2,
			"desc": func(lv): return "펄스탄이 적을 %s 쫓아간다." % ("더 잘" if lv == 1 else "끈질기게")},
		{"id": "spark", "branch": "스침", "name": "스파크", "max": 2,
			"desc": func(lv): return "탄에 스칠 때마다 가까운 적에게 불꽃이 튄다. 피해 %d." % (9 * lv)},
		{"id": "over", "branch": "스침", "name": "과부하", "max": 1,
			"desc": func(_lv): return "빔을 쏘는 동안 탄에 스치면 빔이 더 오래 나간다."},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "after", "branch": "버스트", "name": "잔열", "max": 1,
			"desc": func(_lv): return "버스트를 쓴 뒤 7초 동안 포가 두 배로 빨리 충전된다."},
		{"id": "vent", "branch": "대시", "name": "배기 대시", "max": 2,
			"desc": func(lv): return "대시할 때마다 포가 %d%% 충전된다." % (30 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"charge": 0.0, "beam_t": 0.0, "burst_t": 0.0, "pulse_cd": 0.0, "after": 0.0, "over": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_pulse = func(c, s): D.fx_rot(c, fxs["fa01-pulse"], D.loop_frame(g, fxs["fa01-pulse"]), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_spark = func(c, s): D.fx_frame(c, fxs["fa01-spark"], D.loop_frame(g, fxs["fa01-spark"]), s.x, s.y)
	# 스침: 충전이 빨라진다. 양쪽 화면에서 같은 플레이어의 스침이 모두 이 사건으로 온다.
	g.on("graze", func(q, _b):
		if q != p: return
		if k.beam_t > 0.0:
			if p.up.over > 0 and k.over < 0.8:
				k.beam_t += 0.08
				k.over += 0.08
		elif k.burst_t <= 0.0: k.charge = min(1.0, k.charge + 0.1)
		if p.up.spark > 0:
			g.add_shot({"x": p.x, "y": p.y - 10.0, "ang": UP, "sp": 360.0, "dmg": 9.0 * p.up.spark, "r": 4.0, "turn": 8.0, "range": 400.0, "life": 1.5, "owner": p.idx, "draw": k.draw_spark}))

func _width(p) -> float:
	return (12.0 + 5.0 * p.up.lens) * (0.65 if p.focus_in else 1.0)

## 기체 위쪽 기둥 안의 적을 태운다.
func _burn(g, p, half: float, dps: float, owner: int) -> void:
	for e in g.foes:
		if not e.dead and e.y < p.y - 8.0 and abs(e.x - p.x) < half + e.r: g.hurt(e, dps * g.dt, owner)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.after = max(0.0, k.after - dt)
	if k.burst_t > 0.0:
		# 버스트: 최대 출력. 기둥 안의 탄을 계속 지운다
		k.burst_t -= dt
		_burn(g, p, 23.0, 420.0, -1)
		for b in g.bul:
			if not b.dead and b.y < p.y and abs(b.x - p.x) < 23.0 + b.b.r: g.block_bullet(b)
		return
	if k.beam_t > 0.0:
		if p.firing:
			k.beam_t -= dt
			# 저속 중에는 빔이 가늘어지고 그만큼 세진다
			_burn(g, p, _width(p) / 2.0, 150.0 * (1.0 + 0.18 * p.up.melt) * (1.35 if p.focus_in else 1.0), p.idx)
	else:
		k.charge = min(1.0, k.charge + dt / CHARGE_TIME * (1.0 + 0.15 * p.up.coil) * (2.0 if k.after > 0.0 and p.up.after > 0 else 1.0))
		if k.charge >= 1.0 and p.firing:
			k.charge = 0.0
			k.over = 0.0
			k.beam_t = 0.7 + 0.2 * p.up.cap
			if p.up.purge > 0:
				for b in g.bul:
					if not b.dead and Vector2(b.x - p.x, b.y - (p.y - 20.0)).length() < 30.0: g.block_bullet(b)
		# 펄스탄: 빔을 쏘지 않는 동안의 기본 사격
		k.pulse_cd -= dt
		if not p.firing: k.pulse_cd = max(k.pulse_cd, 0.0)
		elif k.pulse_cd <= 0.0:
			k.pulse_cd += 0.16
			var n: int = 2 + p.up.pulse
			for i in n:
				var o: float = i - (n - 1) / 2.0
				var s := {"x": p.x + o * 6.0, "y": p.y - 12.0, "ang": UP + o * (0.03 if p.focus_in else 0.1), "sp": 400.0, "dmg": 2.4, "r": 3.5,
					"turn": 1.7 + 1.5 * p.up.seek, "range": 260.0 + 50.0 * p.up.seek, "owner": p.idx, "draw": k.draw_pulse}
				g.add_shot(s)

## 버스트: 최대 출력. 굵은 빔을 2.2초 동안 내쏘며 기둥 안의 탄을 지운다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 520.0, 0.35)
	g.shake = 0.4
	k.burst_t = 2.2
	k.beam_t = 0.0
	k.after = 7.0

## 대시: 도약. 뛰어오르는 순간과 정점에서 진행 반대 방향으로 펄스탄 산탄을 쏜다.
## 양쪽 화면에서 불리고 방향은 출발·도착점으로 정해져 똑같다(무작위 없음). 피해는 g.hurt 가 호스트에서만 준다.
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.leap_n = 1
	_leap_volley(g, p, p.dash_from, LEAP_SHOT.n)
	if p.up.vent > 0 and k.beam_t <= 0.0 and k.burst_t <= 0.0: k.charge = min(1.0, k.charge + 0.3 * p.up.vent)

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and p.kit.get("leap_n", 2) < 2:
		p.kit.leap_n = 2
		_leap_volley(g, p, p.dash_from.lerp(p.dash_to, 0.5), LEAP_SHOT.n - 1)

## 진행 반대 방향 부채꼴. 두 번째는 한 발 적게 쏴서 첫 번째의 빈틈 사이로 나간다
func _leap_volley(g, p, at: Vector2, n: int) -> void:
	var back: float = (p.dash_from - p.dash_to).angle()
	var step: float = LEAP_SHOT.fan / (LEAP_SHOT.n - 1)
	for i in n:
		var o: float = (i - (n - 1) / 2.0) * step
		g.add_shot({"x": at.x, "y": at.y, "ang": back + o, "sp": LEAP_SHOT.sp, "dmg": LEAP_SHOT.dmg, "r": 4.0,
			"life": LEAP_SHOT.life, "sc": 1.3, "owner": p.idx, "draw": p.kit.draw_pulse})
	g.add_fx("fa01-spark", at.x, at.y)

## 빔 기둥: 몸통 조각을 위로 이어 붙이고, 포구를 섬광으로 가린다.
## 평소 빔은 16×32 조각을 폭에 맞게 늘리고, 버스트는 폭 48로 그린 넓은 조각(56×32)을 쓴다.
func _column(c: CanvasItem, g, p, w: float, wide: bool) -> void:
	var beam: Dictionary = g.A.fx["fa01-beam-wide" if wide else "fa01-beam"]
	var mz: Dictionary = g.A.fx["fa01-muzzle-wide" if wide else "fa01-muzzle"]
	var src: Rect2 = beam.frames[D.loop_frame(g, beam)]
	var dw: float = roundf(w * 56.0 / 46.0) if wide else roundf(w)   # 넓은 조각은 가장자리 여백까지 56
	var x: float = roundf(p.x - dw / 2.0)
	var y: float = roundf(p.y) - 16.0
	# 넓은 기둥은 화면을 오래 덮으므로 흰 심지를 따뜻한 색으로 눌러 눈부시지 않게 한다
	var tint := Color(0.96, 0.8, 0.62) if wide else Color(1.0, 0.92, 0.82)
	while y > -4.0:
		y -= 32.0
		c.draw_texture_rect_region(beam.tex, Rect2(x, y, dw, 32.0), src, tint)
	# 빛 번짐: 기둥 둘레에 넓고 옅은 띠 두 겹 (조각마다 번짐을 붙이면 이음매가 겹쳐 보인다)
	var gx: float = p.x + D.off.x
	var gy: float = roundf(p.y) - 16.0 + D.off.y
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_rect(Rect2(gx - dw / 2.0 - 10.0, 0, dw + 20.0, gy), Color(0.28, 0.12, 0.03))
		c2.draw_rect(Rect2(gx - dw / 2.0 - 4.0, 0, dw + 8.0, gy), Color(0.34, 0.18, 0.06)))
	D.fx_frame(c, mz, D.loop_frame(g, mz), p.x, p.y - 16.0, 1.0 if wide or w < 24.0 else 2.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if k.burst_t > 0.0: _column(c, g, p, 46.0 * min(1.0, k.burst_t * 4.0), true)
	elif k.beam_t > 0.0 and p.firing: _column(c, g, p, _width(p), false)
	else:
		# 충전: 다 차 가면 빛 알갱이가 모이고, 발밑의 막대가 밝아진다
		if k.charge > 0.55:
			var ch: Dictionary = g.A.fx["fa01-charge"]
			D.fx_frame(c, ch, D.loop_frame(g, ch), p.x, p.y - 6.0, 1.0, Color(1, 1, 1, (k.charge - 0.55) / 0.45))
		var x: float = roundf(p.x)
		var y: float = roundf(p.y) + 22.0
		c.draw_rect(Rect2(x - 8, y, 16, 2), Color(0.25, 0.2, 0.15, 0.8))
		D.dot(c, Rect2(x - 8, y, roundf(16.0 * k.charge), 2), HOT if k.charge > 0.85 else AMBER, 0.25)
