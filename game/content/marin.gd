# 마린 — 산호의 인어 기사. 리라의 소꿉친구 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 가까이 붙을수록 센 산탄 작살을 쏘는 근접 화력형. 저속 중에는 산탄이 모이고 멀리서도 덜 약해진다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/marin-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0

var id := "marin"
var name := "마린"
var title := "산호의 인어 기사"
var asset := "marin"
var color := Color("4fd0e8")
var unlock := true          # 차원석으로 해금
var stats := {"speed": 152.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"끝났다. ……리라에게 들려줄 이야기가 하나 늘었군.\"", "lose": "\"……아직이다. 파도는 다시 온다.\""}
var info := {
	"world": "가라앉은 신전의 하늘",
	"intro": "바다 신전을 지키던 인어 기사. 무뚝뚝하지만 성실하다. 소꿉친구 리라가 무대에서 내려오지 않자 그녀를 데리러 나섰다.",
	"trait": "가까이 붙을수록 작살이 세다. 위험을 무릅쓰는 만큼 빨리 끝낸다.",
	"skills": [
		["메인 샷", "산탄 작살. 부채꼴로 퍼지며, 가까운 적일수록 큰 피해를 준다. 저속 중에는 모인다."],
		["서브웨폰", "꿰뚫는 작살. 일정 간격으로 굵은 작살이 곧게 나가 적을 꿰뚫는다."],
		["버스트", "해일. 화면 아래에서 거대한 파도가 밀려 올라가며 탄을 쓸어 낸다."],
		["대시", "순간 이동. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "spread", "branch": "작살", "name": "작살 한 갈래 더", "max": 3,
			"desc": func(lv): return "한 번에 작살 %d발." % (5 + lv)},
		{"id": "close", "branch": "작살", "name": "물밑 일격", "max": 2,
			"desc": func(lv): return "가까운 적에게 주는 피해 +%d%%." % (30 * lv)},
		{"id": "reach", "branch": "작살", "name": "긴 자루", "max": 2,
			"desc": func(lv): return "작살이 %d%% 더 멀리 날아가고, 멀리서도 덜 약해진다." % (25 * lv)},
		{"id": "rapid", "branch": "작살", "name": "물살 연타", "max": 2,
			"desc": func(lv): return "작살을 %d%% 더 빨리 던진다." % (15 * lv)},
		{"id": "lance", "branch": "꿰뚫는 작살", "name": "무거운 작살", "max": 3,
			"desc": func(lv): return "꿰뚫는 작살 피해 +%d%%, %.1f초마다." % [35 * lv, 1.0 - 0.15 * lv]},
		{"id": "twin", "branch": "꿰뚫는 작살", "name": "쌍작살", "max": 1,
			"desc": func(_lv): return "꿰뚫는 작살이 두 개씩 나간다."},
		{"id": "bubble", "branch": "꿰뚫는 작살", "name": "물거품", "max": 2,
			"desc": func(lv): return "꿰뚫는 작살이 지나간 자리에 물거품 %d개가 남아 닿는 탄을 지운다." % (2 * lv)},
		{"id": "riptide", "branch": "스침", "name": "역류", "max": 2,
			"desc": func(lv): return "탄에 스치면 다음 산탄 %d발이 두 배 피해." % (2 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "tide", "branch": "버스트", "name": "밀물", "max": 1,
			"desc": func(_lv): return "해일이 한 번 더 밀려온다."},
		{"id": "dive", "branch": "대시", "name": "잠수 돌격", "max": 2,
			"desc": func(lv): return "대시한 끝에서 작살 %d발이 사방으로 튄다." % (6 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "lance_cd": 0.0, "n": 0, "power": 0, "waves": []}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_harpoon = func(c, s): D.fx_rot(c, fxs["marin-harpoon"], D.loop_frame(g, fxs["marin-harpoon"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_bubble = func(c, s):
		D.ring(c, Vector2(s.x, s.y), 2.6, Color(0.55, 0.95, 1.0, 0.75), 0.5, 0.0, TAU, 1.0)
		D.dot(c, Rect2(roundf(s.x) - 2.0, roundf(s.y) - 2.0, 1, 1), Color(1, 1, 1, 0.9))
	# 가까울수록 센 산탄: 날아간 거리로 피해를 정한다
	k.harpoon_hit = func(s, _e):
		var dist: float = Vector2(s.x - s.x0, s.y - s.y0).length()
		var far: float = 150.0 * (1.0 + 0.25 * p.up.reach)
		var mul: float = lerp(1.0 + 0.3 * p.up.close + 0.7, 0.45 + 0.15 * p.up.reach, clamp(dist / far, 0.0, 1.0))
		s.dmg *= mul
		if g.fx.size() < 60 and k.n % 3 == 0: g.add_fx("hit", s.x, s.y)
	g.on("graze", func(q, _b):
		if q == p and p.up.riptide > 0: k.power = min(k.power + 2 * p.up.riptide, 12))

func _harpoon(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "x0": x, "y0": y, "ang": ang, "sp": 400.0, "dmg": 3.2, "r": 4.0, "seed": k.n % 4,
		"life": 0.42 * (1.0 + 0.25 * p.up.reach), "owner": p.idx, "draw": k.draw_harpoon, "on_hit": k.harpoon_hit}
	s.merge(o, true)
	return s

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 메인 샷: 산탄 작살
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += 0.15 / (1.0 + 0.15 * p.up.rapid)
		var n: int = 5 + p.up.spread
		var fan: float = lerp(0.85, 0.28, p.focus)
		for i in n:
			var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
			var s := _harpoon(g, p, p.x + o * 4.0, p.y - 14.0, UP + o * fan * 0.5)
			if p.focus_in: s.life *= 1.35
			if k.power > 0:
				k.power -= 1
				s.dmg *= 2.0
			g.add_shot(s)
	# 서브웨폰: 꿰뚫는 작살
	k.lance_cd -= dt
	if p.firing and k.lance_cd <= 0.0:
		k.lance_cd = 1.0 - 0.15 * p.up.lance
		var xs: Array = [p.x - 6.0, p.x + 6.0] if p.up.twin > 0 else [p.x]
		for x in xs:
			g.add_shot({"x": x, "y": p.y - 18.0, "ang": UP, "sp": 520.0, "dmg": 60.0 * (1.0 + 0.35 * p.up.lance), "r": 6.0,
				"pierce": true, "sc": 2.0, "seed": 0, "owner": p.idx, "draw": k.draw_harpoon})
			# 물거품: 지나갈 길에 미리 남겨 두고, 잠시 뒤 나타나게 한다
			for j in 2 * p.up.bubble:
				g.add_shot({"x": x + g.vrng.randf_range(-8.0, 8.0), "y": p.y - 40.0 - j * 34.0, "ang": UP, "sp": 14.0, "dmg": 0.0, "r": -999.0,
					"clear": 7.0, "life": 2.5, "owner": p.idx, "draw": k.draw_bubble})
	# 버스트 해일: 화면 아래에서 위로
	for w in k.waves:
		w.t += dt
		if w.t < 0.0: continue
		w.y -= 300.0 * dt
		if g.auth:
			for b in g.bul:
				if not b.dead and b.y > w.y - 6.0 and b.y < w.y + 26.0: g.clear_bullet(b)
		for e in g.foes:
			if not e.dead and abs(e.y - (w.y + 10.0)) < 18.0 + e.r: g.hurt(e, 420.0 * dt, p.idx)
	k.waves = k.waves.filter(func(w): return w.y > -60.0)

## 버스트: 해일. 화면 폭 전체의 파도가 아래에서 밀려 올라가며 탄을 쓸어 내고 적을 친다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.35
	k.waves.append({"y": g.H + 20.0, "t": 0.0})
	if p.up.tide > 0: k.waves.append({"y": g.H + 20.0, "t": -1.1})

## 대시: '잠수 돌격'이 있으면 대시 끝에서 작살이 사방으로 튄다.
func on_dash(g, p) -> void:
	var n: int = 6 * p.up.dive
	for i in n:
		g.add_shot(_harpoon(g, p, p.dash_to.x, p.dash_to.y, TAU * i / n, {"dmg": 6.0, "life": 0.35}))

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var wv: Dictionary = g.A.fx["marin-wave"]
	for w in k.waves:
		if w.t < 0.0: continue
		var f: int = D.loop_frame(g, wv)
		var x := -24.0 + fmod(g.time * 40.0, 48.0) - 48.0
		while x < g.W + 24.0:
			D.fx_frame(c, wv, f, x + 24.0, w.y)
			x += 48.0
	# 역류: 강해진 작살이 남아 있으면 발밑에 물빛 점
	for i in min(k.power, 6):
		D.dot(c, Rect2(roundf(p.x) - 5.0 + i * 2.0, roundf(p.y) + 14.0, 1, 1), Color(0.5, 0.95, 1.0, 0.9))
