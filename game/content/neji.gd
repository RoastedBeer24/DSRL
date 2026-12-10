# 네지 — 태엽 인형 정비공. 엘리제가 만든 소녀 인형 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 움직이면 지나간 자리에 작은 태엽 포탑을 설치한다. 포탑은 잠시 남아 가까운 적을 쏜다. 저속 중에는 설치하지 않고 본체 화력이 오른다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/neji-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0

var id := "neji"
var name := "네지"
var title := "태엽 인형 정비공"
var asset := "neji"
var color := Color("5cf0a0")
var unlock := true          # 차원석으로 해금
# 대시: 돌진 (run.gd 의 대시 방식 틀). 추가 효과는 없다
var dash := {"kind": "charge"}
# 리벳탄은 적 쪽으로 살짝 휜다(유도). 리벳탄 한 발 피해, 포탑 한 발 피해, 포탑을 놓는 움직인 거리 간격 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const RIVET_DMG := 4.4
const TURRET_DMG := 4.5
const TURRET_STEP := 110.0
# 버스트 일제 사격: 펼치는 포탑 수, 이어지는 시간, 그동안 포탑 발사 간격 배율. 너무 세서 줄였다 (임시값: 6개·3초·0.35 → 4개·2.5초·0.5)
const SALVO_N := 4
const SALVO_TIME := 2.5
const SALVO_RATE := 0.5
var stats := {"speed": 155.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"임무 완료. ……이 기분은, '기쁘다'로 기록해 둘게요.\"", "lose": "\"태엽이… 풀렸습니다. 다시 감아 주세요.\""}
var info := {
	"world": "태엽 공중 도시의 하늘",
	"intro": "엘리제 박사가 만든 소녀 인형. 차분하고 일을 잘하지만 감정은 아직 배우는 중이다. 박사의 폭주를 멈추려고 공구 가방을 챙겨 나왔다.",
	"trait": "움직이며 포탑을 깔아 화력을 보탠다. 자리를 잘 잡을수록 세다.",
	"skills": [
		["메인 샷", "리벳탄. 두 줄로 나가며 적 쪽으로 살짝 휜다. 저속 중에는 더 빨리 쏜다."],
		["서브웨폰", "태엽 포탑. 움직이면 일정 거리마다 포탑을 놓는다. 포탑은 가까운 적을 쏘다가 태엽이 풀리면 사라진다."],
		["버스트", "일제 사격. 주위에 포탑 몇 개를 한꺼번에 펼치고, 모든 포탑이 잠시 빠르게 쏜다."],
		["대시", "돌진. 짧은 거리를 빠르게 지나간다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "rivet", "branch": "리벳", "name": "리벳 한 줄 더", "max": 2,
			"desc": func(lv): return "리벳탄 %d줄." % (2 + lv)},
		{"id": "press", "branch": "리벳", "name": "압착 리벳", "max": 2,
			"desc": func(lv): return "리벳탄 피해 +%d%%." % (25 * lv)},
		{"id": "count", "branch": "포탑", "name": "포탑 하나 더", "max": 2,
			"desc": func(lv): return "포탑을 %d개까지 둔다." % (3 + lv)},
		{"id": "spring", "branch": "포탑", "name": "단단한 태엽", "max": 2,
			"desc": func(lv): return "포탑이 %.0f초 동안 남는다." % (5.0 + 2.5 * lv)},
		{"id": "gun", "branch": "포탑", "name": "연사 장치", "max": 2,
			"desc": func(lv): return "포탑이 %d%% 더 빨리 쏜다." % (20 * lv)},
		{"id": "twin", "branch": "포탑", "name": "쌍포", "max": 1,
			"desc": func(_lv): return "포탑이 두 발씩 쏜다. 한 발의 피해는 조금 줄어든다."},
		{"id": "shield", "branch": "포탑", "name": "방호판", "max": 2,
			"desc": func(lv): return "포탑이 닿은 탄을 지운다. 포탑 하나가 %d발까지." % lv},
		{"id": "scrap", "branch": "포탑", "name": "자폭 회로", "max": 1,
			"desc": func(_lv): return "태엽이 풀린 포탑이 터지며 주변 적에게 피해를 준다."},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "salvo", "branch": "버스트", "name": "긴 일제 사격", "max": 1,
			"desc": func(_lv): return "일제 사격이 1.5초 더 이어지고 포탑이 3개 더 펼쳐진다."},
		{"id": "drop", "branch": "대시", "name": "낙하 설치", "max": 1,
			"desc": func(_lv): return "대시한 끝에 포탑 하나를 바로 놓는다."},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "turrets": [], "walk": 0.0, "last": Vector2(p.x, p.y), "salvo": 0.0, "n": 0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_shot = func(c, s): D.fx_rot(c, fxs["neji-shot"], D.loop_frame(g, fxs["neji-shot"], s.seed), s.ang, s.x, s.y)

func _max_turrets(p) -> int:
	return 3 + p.up.count

func _place(g, p, x: float, y: float, life := -1.0) -> void:
	var k: Dictionary = p.kit
	var tl: Array = k.turrets
	if tl.size() >= _max_turrets(p) and life < 0.0: _expire(g, p, tl.pop_front())
	tl.append({"x": x, "y": y, "t": 0.0, "life": life if life > 0.0 else 5.0 + 2.5 * p.up.spring, "cd": 0.2, "guard": p.up.shield})
	g.add_fx("pop", x, y)

func _expire(g, p, t: Dictionary) -> void:
	if p.up.scrap > 0:
		g.add_fx("pop", t.x, t.y)
		for e in g.foes:
			if not e.dead and Vector2(e.x - t.x, e.y - t.y).length() < 26.0 + e.r: g.hurt(e, 40.0, p.idx)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.salvo = max(0.0, k.salvo - dt)
	# 메인 샷: 리벳탄
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += 0.1 if p.focus_in else 0.14
		var n: int = 2 + p.up.rivet
		for i in n:
			k.n += 1
			var o: float = i - (n - 1) / 2.0
			g.add_shot({"x": p.x + o * 6.0, "y": p.y - 14.0, "ang": UP + o * 0.03, "sp": 480.0, "turn": 2.0, "range": 420.0, "dmg": RIVET_DMG * (1.0 + 0.25 * p.up.press), "r": 3.5, "seed": k.n % 4, "owner": p.idx, "draw": k.draw_shot})
	# 포탑 설치: 저속이 아닐 때 움직인 거리가 쌓이면 지나간 자리에 놓는다
	var here := Vector2(p.x, p.y)
	if not p.focus_in and p.firing: k.walk += here.distance_to(k.last)
	k.last = here
	if k.walk >= TURRET_STEP:
		k.walk = 0.0
		_place(g, p, p.x, p.y + 6.0)
	# 포탑: 가까운 적을 쏜다. 일제 사격 중에는 쉬지 않고 쏜다
	var rate: float = (0.42 / (1.0 + 0.2 * p.up.gun)) * (SALVO_RATE if k.salvo > 0.0 else 1.0)
	for t in k.turrets:
		t.t += dt
		t.cd -= dt
		if t.cd <= 0.0:
			var tgt = g.nearest(t.x, t.y, 300.0)
			var a: float = atan2(tgt.y - t.y, tgt.x - t.x) if tgt else UP
			t.cd = rate
			for j in (2 if p.up.twin > 0 else 1):
				k.n += 1
				g.add_shot({"x": t.x, "y": t.y - 4.0, "ang": a + (j - 0.5) * 0.12 * p.up.twin, "sp": 420.0, "dmg": TURRET_DMG * (0.7 if p.up.twin > 0 else 1.0), "r": 3.5, "seed": k.n % 4, "owner": p.idx, "draw": k.draw_shot})
		if t.guard > 0 and g.auth:
			for b in g.bul:
				if not b.dead and Vector2(b.x - t.x, b.y - t.y).length() < b.b.r + 6.0:
					g.clear_bullet(b)
					t.guard -= 1
					break
	for t in k.turrets.filter(func(t): return t.t >= t.life): _expire(g, p, t)
	k.turrets = k.turrets.filter(func(t): return t.t < t.life)

## 버스트: 일제 사격. 주위에 포탑을 둥글게 펼치고 모든 포탑이 잠시 아주 빠르게 쏜다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 480.0, 0.6)
	g.shake = 0.3
	var n: int = SALVO_N + 3 * p.up.salvo
	var dur: float = SALVO_TIME + 1.5 * p.up.salvo
	for i in n:
		var a: float = UP + TAU * i / n
		_place(g, p, clamp(p.x + cos(a) * 40.0, 8.0, g.W - 8.0), clamp(p.y + sin(a) * 34.0, 8.0, g.H - 8.0), dur)
	k.salvo = dur

func on_dash(g, p) -> void:
	if p.up.drop > 0: _place(g, p, p.dash_to.x, p.dash_to.y + 6.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var tf: Dictionary = g.A.fx["neji-turret"]
	for t in k.turrets:
		# 태엽이 거의 풀리면 깜빡인다
		var left: float = t.life - t.t
		if left < 1.0 and int(g.time * 12.0) % 2 == 0: continue
		D.fx_frame(c, tf, D.loop_frame(g, tf, int(t.x) % 5), t.x, t.y)
