# 엘리 — 엘프 궁수. 세계수의 숲을 지키는 침착한 사냥꾼 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 화살이 쉬지 않고 적을 따라간다. 그 사이 시위를 당겨 두었다가 굵은 관통 화살을 곧게 쏜다.
# 저속 중에는 시위가 훨씬 빨리 당겨지고, 저속을 풀면 모은 만큼 바로 쏜다. 저속이 아니어도 시위가 다 차면 저절로 나간다.
# 이펙트: fx/dsrl/elly-arrow.js, elly-bolt.js (pixelfx → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const LEAF := Color("9be86a")

var id := "elly"
var name := "엘리"
var title := "엘프 궁수"
var asset := "elly"
var color := Color("9be86a")
var unlock := true          # 차원석으로 해금
# 화살 한 발의 피해 (한 번에 1·2·3발일 때). 모아 쏘기: 다 모았을 때의 피해, 다 모으는 시간(저속 중 / 아닐 때)
# (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다. dps 측정은 저속을 쓰지 않으므로 저속 중 화력은 따로 본다)
const ARROW := [7.2, 4.3, 3.2]
const ARROW_GAP := 0.13
const BOLT_DMG := 46.0
const DRAW_FOCUS := 1.7
const DRAW_FREE := 5.0
const MIN_RELEASE := 0.35     # 저속을 풀 때 이만큼은 모여 있어야 쏜다
# 대시: 돌진하며 가까운 적에게 유도 화살을 쏜다. 화살 수와 한 발 피해 (대시 한 번에 기본 공격 약 1초치, 임시값)
const DASH_ARROWS := 3
const DASH_ARROW_DMG := 14.0
var dash := {"kind": "charge"}
var stats := {"speed": 156.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"……과녁 정중앙. 숲으로 돌아가자.\"", "lose": "\"숨을 고르자. 다음 화살은 빗나가지 않아.\""}
var info := {
	"world": "세계수의 숲 하늘",
	"intro": "세계수의 숲을 지키는 엘프 궁수. 말수가 적고 침착하며 한 번 겨눈 것은 놓치지 않는다. 숲을 덩굴로 뒤덮기 시작한 드라이어드 실바를 찾아 나섰다.",
	"trait": "화살이 알아서 적을 쫓는다. 저속 중에 시위를 당겨 굵은 화살을 꿰뚫어 쏘면 가장 세다.",
	"skills": [
		["메인 샷", "화살. 쉬지 않고 쏘며, 멀리 있는 적까지 따라간다."],
		["서브웨폰", "모아 쏘기. 시위를 당겨 굵은 화살을 곧게 쏜다. 줄지은 적을 모두 꿰뚫는다. 저속 중에는 빨리 당겨지고, 저속을 풀면 모은 만큼 쏜다."],
		["버스트", "화살비. 하늘에서 화살이 쏟아져 적을 꿰뚫고 탄을 지운다."],
		["대시", "돌진 사격. 짧게 돌진하며 가까운 적에게 따라가는 화살 세 발을 쏜다. 돌진 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "multi", "branch": "화살", "name": "화살 한 대 더", "max": 2,
			"desc": func(lv): return "한 번에 화살 %d발. 한 발의 피해는 조금 줄어든다." % (1 + lv)},
		{"id": "tip", "branch": "화살", "name": "날카로운 촉", "max": 3,
			"desc": func(lv): return "화살 피해 +%d%%." % (20 * lv)},
		{"id": "pierce", "branch": "화살", "name": "꿰뚫는 화살", "max": 1,
			"desc": func(_lv): return "화살이 적 하나를 더 꿰뚫는다."},
		{"id": "draw", "branch": "모아 쏘기", "name": "빠른 시위", "max": 2,
			"desc": func(lv): return "시위를 당기는 시간 -%d%%." % (20 * lv)},
		{"id": "heavy", "branch": "모아 쏘기", "name": "무거운 화살", "max": 2,
			"desc": func(lv): return "모아 쏜 화살 피해 +%d%%." % (35 * lv)},
		{"id": "split", "branch": "모아 쏘기", "name": "세 갈래", "max": 1,
			"desc": func(_lv): return "모아 쏜 화살이 세 갈래로 나간다. 양옆 화살은 피해가 절반."},
		{"id": "wind", "branch": "모아 쏘기", "name": "바람 가르기", "max": 1,
			"desc": func(_lv): return "모아 쏜 화살이 지나는 길의 탄을 지운다."},
		{"id": "calm", "branch": "스침", "name": "고요한 집중", "max": 2,
			"desc": func(lv): return "탄에 스칠 때마다 시위가 %d%% 더 당겨진다." % (8 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "storm", "branch": "버스트", "name": "폭우", "max": 1,
			"desc": func(_lv): return "화살비가 1.2초 더 길고 더 촘촘하다."},
		{"id": "roll", "branch": "대시", "name": "구르며 쏘기", "max": 2,
			"desc": func(lv): return "돌진하며 쏘는 화살이 %d발이 된다." % (DASH_ARROWS + 2 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "n": 0, "pull": 0.0, "was_focus": false, "rain": 0.0, "rain_cd": 0.0, "flash": 0.0, "volley": 0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_arrow = func(c, s): D.fx_rot(c, fxs["elly-arrow"], D.loop_frame(g, fxs["elly-arrow"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_bolt = func(c, s): D.fx_rot(c, fxs["elly-bolt"], D.loop_frame(g, fxs["elly-bolt"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	g.on("graze", func(q, _b):
		if q == p and p.up.calm > 0: k.pull = min(1.0, k.pull + 0.08 * p.up.calm))

func _arrow(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var n: int = 1 + p.up.multi
	var s := {"x": x, "y": y, "ang": ang, "sp": 560.0, "dmg": ARROW[n - 1] * (1.0 + 0.2 * p.up.tip), "r": 3.5, "turn": 5.0, "range": 360.0,
		"seed": k.n % 4, "owner": p.idx, "draw": k.draw_arrow}
	if p.up.pierce > 0: s.pen = 1
	s.merge(o, true)
	return s

## 모은 화살을 쏜다. pw 는 모인 정도(0~1).
func _release(g, p, pw: float) -> void:
	var k: Dictionary = p.kit
	k.pull = 0.0
	k.flash = 0.15
	var dmg: float = BOLT_DMG * pw * (1.0 + 0.35 * p.up.heavy)
	var angs: Array = [0.0, -0.18, 0.18] if p.up.split > 0 else [0.0]
	for i in angs.size():
		k.n += 1
		var s := {"x": p.x, "y": p.y - 18.0, "ang": UP + angs[i], "sp": 720.0, "dmg": dmg * (1.0 if i == 0 else 0.5), "r": 6.0, "pen": 99,
			"sc": 0.9 + 0.4 * pw, "seed": k.n % 6, "owner": p.idx, "draw": k.draw_bolt}
		if p.up.wind > 0: s.clear = 8.0
		g.add_shot(s)
	g.add_fx("hit", p.x, p.y - 20.0)

func _draw_time(p) -> float:
	return (DRAW_FOCUS if p.focus_in else DRAW_FREE) * (1.0 - 0.2 * p.up.draw)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.flash = max(0.0, k.flash - dt)
	# 메인 샷: 화살
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += ARROW_GAP
		var n: int = 1 + p.up.multi
		for i in n:
			var o: float = i - (n - 1) / 2.0
			g.add_shot(_arrow(g, p, p.x + o * 6.0, p.y - 14.0, UP + o * (0.05 if p.focus_in else 0.15)))
	# 서브웨폰: 모아 쏘기. 대시 중에는 당기지 않는다
	if p.firing:
		k.pull = min(1.0, k.pull + dt / _draw_time(p))
		if k.pull >= 1.0: _release(g, p, 1.0)
		elif k.was_focus and not p.focus_in and k.pull >= MIN_RELEASE: _release(g, p, k.pull)
	k.was_focus = p.focus_in
	# 버스트: 화살비. 하늘에서 쏟아진다 (절반은 적 머리 위를 노린다)
	if k.rain > 0.0:
		k.rain -= dt
		k.rain_cd -= dt
		var every: float = 0.035 if p.up.storm > 0 else 0.045
		while k.rain_cd <= 0.0:
			k.rain_cd += every
			var x: float = g.rng.randf_range(8.0, g.W - 8.0)
			if g.rng.randf() < 0.5 and g.foes.size() > 0:
				var e = g.foes[g.rng.randi() % g.foes.size()]
				if not e.dead and e.y > 0.0: x = clamp(e.x + g.rng.randf_range(-12.0, 12.0), 8.0, g.W - 8.0)
			k.n += 1
			g.add_shot({"x": x, "y": -16.0 - g.rng.randf() * 20.0, "ang": PI / 2.0, "sp": 640.0, "dmg": 16.0, "r": 5.0, "pen": 2,
				"clear": 7.0, "life": 0.8, "sc": 1.4, "seed": k.n % 4, "owner": p.idx, "draw": k.draw_arrow})

## 버스트: 화살비. 2.4초 동안 하늘에서 화살이 쏟아진다. 시위도 가득 당겨진다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 420.0, 0.4)
	g.shake = 0.25
	k.rain = 2.4 + 1.2 * p.up.storm
	k.rain_cd = 0.0
	k.pull = 1.0 - 0.0001

## 대시: 돌진 사격. 돌진하는 동안 고르게 나눠 가까운 적에게 화살을 쏜다.
func on_dash(_g, p) -> void:
	p.kit.volley = 0

## 돌진하는 동안: 진행도가 나눈 자리를 지날 때마다 한 발. 양쪽 화면에서 같은 수가 나가고 피해는 호스트만 준다
func dash_tick(g, p, k: float) -> void:
	var kit: Dictionary = p.kit
	var n: int = DASH_ARROWS + 2 * p.up.roll
	while kit.volley < n and k >= (kit.volley + 0.5) / n:
		kit.volley += 1
		var ang: float = UP
		var tgt = g.nearest(p.x, p.y, 320.0)
		if tgt: ang = atan2(tgt.y - p.y, tgt.x - p.x)
		g.add_shot(_arrow(g, p, p.x, p.y - 10.0, ang + (kit.volley % 2 * 2 - 1) * 0.25,
			{"dmg": DASH_ARROW_DMG * (1.0 + 0.2 * p.up.tip), "sp": 520.0, "turn": 9.0, "range": 400.0, "life": 1.5, "sc": 1.2}))
		kit.flash = 0.1

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 시위: 모이는 만큼 머리 위에 빛 화살이 길어지고, 다 차 가면 밝아진다
	if k.pull > 0.05 and p.dash_t <= 0.0:
		var ln: float = 4.0 + 18.0 * k.pull
		var base := Vector2(p.x, p.y - 22.0)
		var kk: float = 0.35 + 0.65 * k.pull
		if k.pull >= MIN_RELEASE and p.focus_in: kk += 0.25 * sin(g.time * 18.0)
		D.streak(c, base, base + Vector2(0, -ln), LEAF, kk, 1.5)
		D.ring(c, Vector2(p.x, p.y + 2.0), 15.0, LEAF, 0.3 + 0.4 * k.pull, PI * 0.25 + PI * 0.5 * (1.0 - k.pull), PI * 0.75, 1.0)
	# 돌진 사격: 활을 겨눈 채 달린다 (발밑 잎빛 호)
	if p.dash_t > 0.0: D.ring(c, Vector2(p.x, p.y + 2.0), 13.0, LEAF, 0.6, PI * 0.15, PI * 0.85, 1.0)
	if k.flash > 0.0: D.ring(c, Vector2(p.x, p.y - 18.0), 10.0 - k.flash * 30.0, LEAF, k.flash / 0.15, 0.0, TAU, 1.5)
