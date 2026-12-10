# 코하쿠 — 여우귀 무녀 (GDD 3.1). 외형은 확정, 전투 스타일과 수치는 초안·임시다.
# 캐릭터 파일 하나가 그 캐릭터의 능력치, 메인 샷, 서브웨폰, 버스트, 강화를 전부 가진다.
# 대사는 game/content/story/<id>.json 에 따로 있다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0

var id := "kohaku"
var name := "코하쿠"
var title := "여우귀 무녀"
var asset := "fox-shrine-maiden"     # assets/characters/ 파일 이름 앞부분
var color := Color("ff8ab8")
# 대시: 벚꽃잎을 남기며 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}
# 버스트 여우불이 가운데로 모이는 꺾임 (라디안/초, 임시값)
const BURST_PULL := 0.9
# 여우불이 날아드는 공격: range 기체에서 이 거리 안의 적을 노린다, go·back 날아가고 돌아오는 속도,
# dmg 한 번 들이받는 피해, rest 돌아온 뒤 다시 날아가기까지 (임시값. scripts/balance-sim.gd 의 dps near 로 맞춘다)
const FOX_SEEK := {"range": 120.0, "go": 300.0, "back": 340.0, "dmg": 8.0, "rest": 0.3}
# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 158.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"해냈다! 다 같이 유부 먹으러 가자~!\"", "lose": "\"으으… 한 판만 더 할래!\""}
# 제목 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "요괴의 하늘",
	"intro": "밝고 호기심 많은 여우귀 무녀. 처음 보는 것마다 눈을 반짝이고, 누구에게나 먼저 웃으며 다가간다. 유부를 좋아한다.",
	"trait": "부적이 적을 따라가 조준이 서툴러도 꾸준히 맞힌다. 가까이 다가온 적에게는 여우불이 날아든다.",
	"skills": [
		["메인 샷", "유도 부적. 위력은 낮지만 가까운 적을 따라간다."],
		["서브웨폰", "여우불. 주위를 돌다가 가까이 온 적에게 날아가 들이받고 돌아온다. 도는 동안 닿는 적도 태운다. 저속 중에는 앞으로 모여 집중 사격한다."],
		["버스트", "구미. 아홉 갈래의 여우불이 부채꼴로 퍼졌다가 점차 가운데로 모이며, 적을 조금 따라간다. 지나는 길의 탄을 지운다."],
		["대시", "벚꽃잎을 흩뿌리며 그 자리에서 사라졌다가 도착점에 나타난다. 대시 중에는 무적이다."],
	],
}

# 런 중 강화. desc(lv) 는 그 단계가 됐을 때의 효과.
func upgrades() -> Array:
	return [
		{"id": "tal", "branch": "부적", "name": "부적 한 장 더", "max": 3,
			"desc": func(lv): return "한 번에 날리는 부적 %d장." % (2 + lv)},
		{"id": "homing", "branch": "부적", "name": "끈질긴 부적", "max": 2,
			"desc": func(lv): return "부적이 %s 꺾이며 쫓아가고, 더 멀리서도 적을 찾는다." % ("크게" if lv == 1 else "아주 크게")},
		{"id": "split", "branch": "부적", "name": "갈라지는 부적", "max": 2,
			"desc": func(lv): return "부적이 맞으면 작은 부적 %d장으로 갈라진다." % (1 + lv)},
		{"id": "blast", "branch": "부적", "name": "터지는 큰 부적", "max": 2,
			"desc": func(lv): return "%d번째 부적마다 큰 부적이 나간다. 피해 3배, 맞으면 주변까지 터진다." % (8 - 2 * lv)},
		{"id": "fox", "branch": "여우불", "name": "여우불 하나 더", "max": 3,
			"desc": func(lv): return "곁을 도는 여우불 %d개." % (2 + lv)},
		{"id": "radius", "branch": "여우불", "name": "넓게 도는 불", "max": 2,
			"desc": func(lv): return "여우불이 도는 반지름 +%d, 태우는 피해 +%d%%." % [9 * lv, 40 * lv]},
		{"id": "ember", "branch": "여우불", "name": "옮겨붙는 불씨", "max": 2,
			"desc": func(lv): return "적을 쓰러뜨리면 불씨 %d개가 가까운 적에게 옮겨붙는다." % lv},
		{"id": "guard", "branch": "여우불", "name": "지키는 불", "max": 2,
			"desc": func(lv): return "도는 여우불이 닿은 탄을 지운다. 불 하나가 %.1f초마다 한 발." % (3.0 - lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "ret", "branch": "버스트", "name": "되돌리는 꼬리", "max": 1,
			"desc": func(_lv): return "버스트로 지운 탄이 부적이 되어 적에게 되돌아간다."},
		{"id": "emp", "branch": "버스트", "name": "타오르는 여운", "max": 1,
			"desc": func(_lv): return "버스트를 쓴 뒤 7초 동안 여우불 피해가 2.2배."},
		{"id": "dashfire", "branch": "대시", "name": "불길 걸음", "max": 2,
			"desc": func(lv): return "대시로 떠난 자리에 여우불 %d개가 남아 적을 태운다." % (1 + 2 * lv)},
	]

## 런 시작 때 한 번. 캐릭터 전용 상태는 p.kit 에 둔다.
func init(g, p) -> void:
	p.kit = {"fox_a": 0.0, "fox": [], "fire_cd": 0.0, "bolt_cd": 0.0, "emp": 0.0, "ret": 0, "hit_n": 0, "shot_n": 0, "guard_cd": [], "fs": [], "tails": [], "shown": true}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	# 탄 그리기: 부적과 여우불 화살은 이펙트 시트를 진행 방향으로 돌려 그린다. 탄마다 시작 프레임을 달리해 한꺼번에 깜빡이지 않게 한다.
	k.draw_talisman = func(c, s):
		D.fx_rot(c, fxs.talisman, D.loop_frame(g, fxs.talisman, s.seed), s.ang, s.x, s.y, Color.WHITE, 1.6 if s.get("big", false) else 1.0)
	k.draw_bolt = func(c, s): D.fx_rot(c, fxs.foxbolt, D.loop_frame(g, fxs.foxbolt, s.seed), s.ang, s.x, s.y)
	k.draw_ember = func(c, s): D.fx_frame(c, fxs.foxfire, D.loop_frame(g, fxs.foxfire), s.x, s.y + 4)
	k.draw_tail = func(c, s):
		for i in s.trail.size():
			D.fx_frame(c, fxs.foxfire, D.loop_frame(g, fxs.foxfire, i * 2), s.trail[i].x, s.trail[i].y + 4, 1.0, Color(0.85, 0.9, 1, 0.5 - i * 0.09))
		# 아홉 갈래가 겹쳐 하얗게 뭉치지 않도록 조금 어둡게
		D.fx_frame(c, fxs.foxfire, D.loop_frame(g, fxs.foxfire), s.x, s.y + 8, 2.0, Color(0.82, 0.88, 1.0))
	# 부적 명중: 번쩍임. 큰 부적은 주변까지 터지고, '갈라지는 부적'이 있으면 작은 부적으로 갈라진다.
	k.talisman_hit = func(s, e):
		k.hit_n += 1
		if (k.hit_n % 2 == 0 or s.get("big", false)) and g.fx.size() < 60: g.add_fx("talisman-hit", s.x, s.y)
		if s.get("big", false):
			g.add_fx("pop", s.x, s.y)
			for f in g.foes:
				if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < 30.0 + f.r: g.hurt(f, 10.0, p.idx)
		if p.up.split > 0 and not s.get("child", false):
			var n: int = 1 + p.up.split
			for i in n:
				var d: float = (i - (n - 1) / 2.0) * 0.6 + (0.3 if n == 2 and false else 0.0)
				g.add_shot(talisman(g, p, s.x, s.y, s.ang + PI + d, {"child": true, "sp": 300.0, "dmg": 2.0, "r": 3.0, "skip": {e.id: true}}))
	# 옮겨붙는 불씨
	g.on("kill", func(e, _b):
		if e.boss: return
		for i in p.up.ember:
			g.add_shot({"x": e.x, "y": e.y, "ang": UP + (i * 2 - (p.up.ember - 1)) * 0.5, "sp": 230.0, "dmg": 14.0, "r": 5.0, "turn": 9.0, "range": 400.0, "life": 2.0, "owner": p.idx, "draw": k.draw_ember}))
	# 되돌리는 꼬리
	g.on("bulletCleared", func(b, _b2):
		if k.ret > 0:
			k.ret -= 1
			g.add_shot(talisman(g, p, b.x, b.y, UP, {"child": true, "sp": 380.0, "dmg": 6.0})))

func talisman(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.shot_n += 1
	var s := {"x": x, "y": y, "ang": ang, "seed": k.shot_n % 8, "sp": 430.0, "dmg": 4.3, "r": 4.0,
		"turn": 1.7 + 2.4 * p.up.homing, "range": 260.0 + 70.0 * p.up.homing, "owner": p.idx,
		"draw": k.draw_talisman, "on_hit": k.talisman_hit}
	s.merge(o, true)
	return s

## 매 갱신. p.firing 이 false 면(대시 중) 직접 쏘는 공격을 멈춘다. 메인 샷은 자동 발사다.
func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.emp = max(0.0, k.emp - dt)
	# 메인 샷: 유도 부적
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += 0.13
		var n: int = 2 + p.up.tal
		k.volley = k.get("volley", 0) + 1
		var big_every: int = 8 - 2 * p.up.blast
		for i in n:
			var o: float = i - (n - 1) / 2.0
			var s := talisman(g, p, p.x + o * 7.0, p.y - 14.0, UP + o * (0.02 if p.focus_in else 0.07))
			if p.up.blast > 0 and i == 0 and k.volley % big_every == 0:
				s.big = true; s.dmg = 12.0; s.r = 6.0
			g.add_shot(s)
	# 서브웨폰: 여우불. 평소에는 주위를 돌며 닿은 적을 태우고, 범위 안에 적이 있으면 날아가 들이받고 돌아온다.
	# 저속 이동 중에는 앞에 모여 집중 사격한다. 대시 중에는 새로 날아가지 않는다(몸에 붙어 도는 것은 그대로).
	var n2: int = 2 + p.up.fox
	var R: float = 24.0 + 9.0 * p.up.radius
	var mul: float = 2.2 if k.emp > 0.0 else 1.0
	k.fox_a += 3.2 * dt
	k.fox.resize(n2)
	k.guard_cd.resize(n2)
	while k.fs.size() < n2: k.fs.append({"st": "orbit", "tgt": null, "rest": 0.0})
	for i in n2:
		var a: float = k.fox_a + float(i) / n2 * TAU
		var o2: float = i - (n2 - 1) / 2.0
		var home := Vector2(lerp(p.x + cos(a) * R, p.x + o2 * 12.0, p.focus), lerp(p.y + sin(a) * R, p.y - 30.0 + abs(o2) * 3.0, p.focus))
		var f: Dictionary = k.fs[i]
		f.rest = max(0.0, f.rest - dt)
		var pos: Vector2 = home if k.fox[i] == null else k.fox[i]
		match f.st:
			"go":
				var e = f.tgt
				if e == null or e.dead or p.focus > 0.5: f.st = "back"
				else:
					var to := Vector2(e.x, e.y)
					pos = pos.move_toward(to, FOX_SEEK.go * dt)
					if pos.distance_to(to) < e.r + 5.0:
						g.hurt(e, FOX_SEEK.dmg * mul, p.idx)
						if g.fx.size() < 60: g.add_fx("talisman-hit", pos.x, pos.y)
						f.st = "back"
			"back":
				pos = pos.move_toward(home, FOX_SEEK.back * dt)
				if pos.distance_to(home) < 4.0:
					f.st = "orbit"
					f.rest = FOX_SEEK.rest
			_:
				pos = home
				if p.firing and p.focus < 0.5 and f.rest <= 0.0:
					var e = g.nearest(p.x, p.y, FOX_SEEK.range)
					if e:
						f.st = "go"
						f.tgt = e
		k.fox[i] = pos
		var x: float = pos.x
		var y: float = pos.y
		if k.guard_cd[i] == null: k.guard_cd[i] = 0.0
		k.guard_cd[i] = max(0.0, k.guard_cd[i] - dt)
		if p.focus < 0.5 and f.st == "orbit":
			var dps: float = 34.0 * (1.0 + 0.4 * p.up.radius) * mul
			for e in g.foes:
				if not e.dead and Vector2(e.x - x, e.y - y).length() < e.r + 9.0: g.hurt(e, dps * dt, p.idx)
		# 지키는 불: 닿은 탄 하나를 지우고 잠시 쉰다
		if p.up.guard > 0 and k.guard_cd[i] <= 0.0 and g.auth:
			for b in g.bul:
				if not b.dead and Vector2(b.x - x, b.y - y).length() < b.b.r + 7.0:
					g.clear_bullet(b)
					k.guard_cd[i] = 3.0 - p.up.guard
					break
	if p.focus > 0.8 and p.firing:
		k.bolt_cd -= dt
		if k.bolt_cd <= 0.0:
			k.bolt_cd += 0.2
			for f in k.fox:
				k.shot_n += 1
				g.add_shot({"x": f.x, "y": f.y - 8.0, "ang": UP, "sp": 380.0, "dmg": 4.5 * mul, "r": 4.0, "seed": k.shot_n % 6, "owner": p.idx, "draw": k.draw_bolt})
	# 버스트 여우불: 부채꼴로 퍼졌다가 점차 가운데 줄기(쓴 자리 위쪽)로 모인다. 약한 유도는 탄의 turn 이 맡는다
	for s in k.tails:
		if s.dead or s.y < s.cy: continue
		var want: float = atan2(s.cy - s.y, s.cx - s.x)
		s.ang += clamp(angle_difference(s.ang, want), -BURST_PULL * dt, BURST_PULL * dt)
	k.tails = k.tails.filter(func(s): return not s.dead)

## 버스트: 구미(九尾). 아홉 갈래 여우불이 부채꼴로 퍼졌다가 가운데로 모이며 탄을 지우고 큰 피해를 준다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 520.0, 0.8)
	k.ret = 36 if p.up.ret > 0 else 0
	if p.up.emp > 0: k.emp = 7.0
	g.shake = 0.3
	for i in 9:
		k.tails.append(g.add_shot({"x": p.x, "y": p.y - 6.0, "ang": UP + (i - 4) * 0.3, "sp": 250.0, "dmg": 230.0, "r": 14.0, "pierce": true, "clear": 26.0,
			"turn": 0.6, "range": 220.0, "cx": p.x, "cy": p.y - 260.0, "trail_len": 5, "owner": p.idx, "draw": k.draw_tail}))

## 대시: 순간이동. 떠나는 자리에 벚꽃잎이 흩날리고, 절반이 지나면 도착점에 벚꽃잎과 함께 나타난다.
## '불길 걸음': 떠난 자리에 여우불을 남긴다.
func on_dash(g, p) -> void:
	p.kit.shown = false
	g.add_fx("kohaku-sakura", p.dash_from.x, p.dash_from.y)
	var n: int = 1 + 2 * p.up.dashfire if p.up.dashfire > 0 else 0
	for i in n:
		var q: Vector2 = p.dash_from + (Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / (n - 1)) * 12.0)
		g.add_shot({"x": q.x, "y": q.y, "ang": UP, "sp": 6.0, "dmg": 70.0, "r": 12.0, "pierce": true, "life": 1.4, "owner": p.idx, "draw": p.kit.draw_ember})

func dash_tick(g, p, k: float) -> void:
	if k >= 0.5 and not p.kit.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.shown: _appear(g, p)

func _appear(g, p) -> void:
	p.kit.shown = true
	g.add_fx("kohaku-sakura", p.dash_to.x, p.dash_to.y)

## 플레이어 스프라이트 바로 아래에 그릴 것.
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fox: Dictionary = g.A.fx.foxfire
	var big: float = 2.0 if k.emp > 0.0 else 1.0
	for i in k.fox.size():
		var f = k.fox[i]
		if f == null: continue
		var rdy: bool = p.up.guard > 0 and k.guard_cd[i] != null and k.guard_cd[i] <= 0.0
		D.fx_frame(c, fox, D.loop_frame(g, fox, i * 4), f.x, f.y + 3.0 * big, big, Color(0.8, 0.95, 1.2) if rdy else Color.WHITE)
