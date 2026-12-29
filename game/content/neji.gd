# 네지 — 태엽 인형 정비공. 엘리제가 만든 소녀 인형 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 움직이면 지나간 자리에 작은 태엽 포탑을 설치한다. 포탑은 사거리가 짧아 적 가까이에 있어야 쏜다.
# 대시로 포탑을 지나치면 스패너로 쳐서 대시한 방향으로 날려 보낸다. 적에 부딪히거나 멈춘 자리에 서고 태엽이 새로 감긴다.
# 저속 중에는 설치하지 않고 본체가 조금 더 빨리 쏜다.
# 코옵: 어느 포탑을 쳤는지는 자기 기체에서 정하고 상대에게 알린다 (on_kit). 포탑 자리는 두 화면이 조금씩 다를 수 있어 자리로 짝을 찾는다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/neji-*.js → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const GREEN := Color("5cf0a0")
const COPPER := Color("ffb06a")

var id := "neji"
var name := "네지"
var title := "태엽 인형 정비공"
var asset := "neji"
var color := Color("5cf0a0")
var unlock := true          # 차원석으로 해금
# 대시: 돌진 (run.gd 의 대시 방식 틀). 지나친 포탑을 쳐 보낸다(KICK)
var dash := {"kind": "charge"}
# 리벳탄은 적 쪽으로 살짝 휜다(유도). 리벳탄 한 발 피해, 포탑 한 발 피해, 포탑을 놓는 움직인 거리 간격 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const RIVET_DMG := 4.4
const RIVET_GAP := 0.14
const RIVET_GAP_FOCUS := 0.12
const TURRET_DMG := 6.0
const TURRET_RANGE := 140.0
const TURRET_GAP := 0.42
const TURRET_LIFE := 5.0
const TURRET_MAX := 3
const TURRET_STEP := 110.0
# 쳐 보내기: 대시한 길에서 r 안의 포탑이 dist 만큼 sp 빠르기로 날아간다. 날아가다 부딪힌 적에게 dmg (임시값)
const KICK := {"r": 26.0, "dist": 200.0, "sp": 420.0, "dmg": 18.0}
# 버스트 일제 사격: 펼치는 포탑 수, 이어지는 시간, 그동안 포탑 발사 간격 배율. 너무 세서 줄였다 (임시값: 6개·3초·0.35 → 4개·2.5초·0.5)
const SALVO_N := 4
const SALVO_TIME := 2.5
const SALVO_RATE := 0.5
# ── 고유 강화 수치 (전부 임시값)
# 자석 리벳: 리벳에 맞은 적에 t 초 표지. 포탑은 range 안의 표지 적을 먼저 노리고(꺾임 turn) 그 적에게 피해 mul 배
const MAG := {"t": 4.0, "mul": 1.4, "turn": 8.0, "range": 220.0}
# 나사 드릴: 리벳 즉시 피해 hit, 박혀서 t 초 동안 초당 dps. 한 적에 n 개 박히면 조여서 pop + 남은 피해
const DRILL := {"hit": 2.0, "t": 0.8, "dps": 3.0, "n": 10, "pop": 12.0}
# 톱니 리벳 2단계: 관통 뒤 꺾임, 갈아 지우는 반지름
const GEAR := {"turn": 6.0, "grind_r": 5.0}
# 구리선: 이을 수 있는 거리, 선에 닿은 적 초당 피해
const WIRE := {"len": 160.0, "dps": 30.0}
# 박격 포탑: 사거리, 발사 간격, 날아가는 시간, 터지는 반지름, 피해
const MORTAR := {"range": 190.0, "gap": 0.9, "fly": 0.5, "r": 18.0, "dmg": 13.0}
# 행군 포탑: 줄 간격, 수명, 한 발 피해, 사거리. 따라다니므로 쳐 보내지 않는 대신 멀리까지 쏜다
const MARCH := {"gap": 14.0, "life": 10.0, "dmg": 3.4, "range": 360.0}
# 회수 정비: 닿는 거리, 남은 수명 1초당 게이지, 2단계 터지는 반지름·피해
const RECOVER := {"r": 12.0, "gauge": 2.0, "boom_r": 28.0, "boom": 30.0}
# 총력 합체: 지속, 발사 간격, 포탄 피해(+ 회수한 포탑 하나당 per), 터지는 반지름
const BIG := {"t": 3.0, "gap": 0.12, "dmg": 9.0, "per": 2.0, "r": 14.0}
# 과부하 정비 2단계: 일제 사격이 끝난 뒤 포탑이 더 남는 시간
const OVER_KEEP := 5.0
# 스패너 돌진: 앞 반원 반지름·피해, 포탑을 치는 거리(KICK.r 대신), 친 포탑이 두 배로 쏘는 시간
const SPANNER := {"r": 24.0, "dmg": 45.0, "tune_r": 60.0, "boost": 3.0}
# 태엽 스프링: 튀어 오르기까지, 피해, 2단계 떨어진 자리 탄 지우는 반지름·맞으면 터지는 반지름
const SPRING := {"delay": 1.0, "dmg": 15.0, "clear_r": 8.0, "boom_r": 12.0}
# 정비 모드: 저속 중 정비하는 거리
const MAINT_R := 70.0
# ── 상점 카드 (extras)
# 대형 포탑: 하나만 둔다. 한 발 피해 k 배, 사거리 range, 수명 life
const HUGE := {"k": 2.0, "range": 200.0, "life": 7.0}
# 죄는 리벳: 포탑에서 r 안의 적에게 리벳 피해 +k(단계별)
const CLAMP := {"r": 90.0, "k": [0.25, 0.45]}
# 진화 '자력 회로'(자석 리벳 + 구리선 연결): 포탑마다 len 안의 가장 가까운 자석 표지 적에게 구리선을 걸어 초당 dps (임시값)
const TETHER := {"len": 170.0, "dps": 7.0}
var stats := {"speed": 155.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"임무 완료. ……이 기분은, '기쁘다'로 기록해 둘게요.\"", "lose": "\"태엽이… 풀렸습니다. 다시 감아 주세요.\""}
var info := {
	"world": "태엽 공중 도시의 하늘",
	"intro": "엘리제 박사가 만든 태엽 인형이자 박사의 유일한 억제기. 부지런하고 친절하며, 태엽으로 움직이지만 기쁨도 걱정도 사람과 다르지 않다. 폭주하는 박사를 진정시키고 균열도 막으려고 공구 가방을 챙겨 나왔다.",
	"trait": "움직이며 포탑을 깔고, 대시로 쳐서 적 곁으로 보낸다. 안전한 곳에 놓고 보낼 방향을 고른다.",
	"skills": [
		["기본 공격", "리벳탄. 두 줄로 나가며 적 쪽으로 살짝 휜다. 저속 중에는 더 빨리 쏜다."],
		["보조", "태엽 포탑. 움직이면 일정 거리마다 포탑을 놓는다. 포탑은 사거리가 짧아 곁의 적만 쏘고, 태엽이 풀리면 사라진다. 포탑 둘레의 호가 남은 태엽이다."],
		["버스트", "일제 사격. 주위에 포탑 몇 개를 한꺼번에 펼치고, 모든 포탑이 잠시 멀리까지 빠르게 쏜다."],
		["대시", "돌진. 지나는 길의 포탑을 스패너로 쳐서 대시한 방향으로 날려 보낸다. 날아간 포탑은 적에 부딪히거나 멈춘 자리에 서고, 태엽이 새로 감긴다. 대시 중에는 무적이다."],
	],
}

# 런 중 강화 (고유 12장). 효과는 p.up[id] 로 읽는다.
func upgrades() -> Array:
	return [
		{"id": "magnet_rivet", "branch": "기본 · 변형", "name": "자석 리벳", "max": 1, "cat": "atk",
			"desc": func(_lv): return "리벳에 맞은 적에 %d초 자석 표지. 포탑이 그 적을 먼저 쫓고 피해 +%d%%." % [MAG.t, roundi((MAG.mul - 1.0) * 100.0)]},
		{"id": "screw_drill", "branch": "기본 · 변형", "name": "나사 드릴", "max": 1, "cat": "atk", "excl": ["gear_rivet"],
			"desc": func(_lv): return "리벳이 박혀 %.1f초 파고든다(초당 %d). 한 적에 %d개 박히면 조여서 %d." % [DRILL.t, DRILL.dps, DRILL.n, DRILL.pop]},
		{"id": "gear_rivet", "branch": "기본", "name": "톱니 리벳", "max": 2, "cat": "atk", "excl": ["screw_drill"],
			"desc": func(lv): return "리벳이 톱니가 되어 적 하나를 꿰뚫는다." if lv == 1 \
				else "꿰뚫은 톱니가 다음 적에게 세게 휘고, 가는 길의 탄 한 발을 갈아 지운다."},
		{"id": "copper_wire", "branch": "보조 · 변형", "name": "구리선 연결", "max": 1, "cat": "atk", "excl": ["march_turret", "neji_big"],
			"desc": func(_lv): return "%d 안의 포탑끼리 구리선으로 잇는다. 선에 닿은 적 초당 %d." % [WIRE.len, WIRE.dps]},
		{"id": "mortar_turret", "branch": "보조 · 변형", "name": "박격 포탑", "max": 1, "cat": "atk",
			"desc": func(_lv): return "포탑이 %.1f초마다 조금 더 멀리 곡사 포탄. 떨어져 반경 %d 폭발, 피해 %d." % [MORTAR.gap, MORTAR.r, MORTAR.dmg]},
		{"id": "march_turret", "branch": "보조 · 변형", "name": "행군 포탑", "max": 1, "cat": "atk", "excl": ["copper_wire", "neji_big"],
			"desc": func(_lv): return "포탑이 네지 뒤를 줄지어 따라오며 멀리까지 쏜다. 쳐 보낼 수는 없다. 수명 %d초, 한 발 %.1f." % [MARCH.life, MARCH.dmg]},
		{"id": "recover", "branch": "보조", "name": "회수 정비", "max": 2, "cat": "util", "excl": ["maint_mode"],
			"desc": func(lv): return "저속 중 포탑에 닿으면 회수. 남은 1초당 버스트 게이지 +%d." % RECOVER.gauge if lv == 1 \
				else "회수할 때 터지며 반경 %d 탄을 지우고 적에게 %d." % [RECOVER.boom_r, RECOVER.boom]},
		{"id": "combine", "branch": "버스트 · 변형", "name": "총력 합체", "max": 1, "cat": "atk", "excl": ["overclock"],
			"desc": func(_lv): return "포탑이 모여 큰 포탑으로 %d초. %.2f초마다 큰 포탄(%d + 모은 포탑당 %d)." % [BIG.t, BIG.gap, BIG.dmg, BIG.per]},
		{"id": "overclock", "branch": "버스트", "name": "과부하 정비", "max": 2, "cat": "atk", "excl": ["combine"],
			"desc": func(lv): return "일제 사격 때 있던 포탑도 새것이 되어 함께 쏘고, 포탑 탄이 적 탄을 지운다." if lv == 1 \
				else "일제 사격이 끝나도 펼친 포탑이 %d초 더 남는다." % OVER_KEEP},
		{"id": "spanner", "branch": "대시 · 변형", "name": "스패너 돌진", "max": 1, "cat": "atk",
			"desc": func(_lv): return "돌진 끝에 앞을 후려친다(피해 %d). 둘레 포탑을 모두 쳐 보내고, 친 포탑은 %d초 두 배로 쏜다." % [SPANNER.dmg, SPANNER.boost]},
		{"id": "spring_drop", "branch": "대시", "name": "태엽 스프링", "max": 2, "cat": "atk",
			"desc": func(lv): return "돌진한 길에 스프링 2개. %d초 뒤 튀어 올라 적을 들이받는다(%d)." % [SPRING.delay, SPRING.dmg] if lv == 1 \
				else "스프링이 떨어진 자리의 탄을 지우고, 맞으면 반경 %d로 터진다." % SPRING.boom_r},
		{"id": "maint_mode", "branch": "특성 · 변형", "name": "정비 모드", "max": 1, "cat": "atk", "excl": ["recover"],
			"desc": func(_lv): return "저속 중 곁(%d)의 포탑은 태엽이 안 풀리고 두 배로 쏜다. 저속 연사는 없어진다." % MAINT_R},
		# 진화: 자석 리벳과 구리선 연결을 모두 모으면 나온다
		{"id": "evo_neji", "branch": "진화", "cat": "atk", "name": "자력 회로", "max": 1, "evo": ["magnet_rivet", "copper_wire"],
			"desc": func(_lv): return "포탑마다 가까운 자석 표지 적에게 구리선을 건다. 선에 닿은 적 초당 %d." % TETHER.dps},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "neji_big", "branch": "보조 · 변형", "name": "대형 포탑", "max": 1, "cat": "atk", "excl": ["copper_wire", "march_turret"],
			"desc": func(_lv): return "포탑을 하나만 둔다. 대신 %.1f배 세고 더 멀리 쏜다. 태엽이 풀리기 전에 쳐 보내야 다시 감긴다." % HUGE.k},
		{"id": "neji_clamp", "branch": "기본", "name": "죄는 리벳", "max": 2, "cat": "atk",
			"desc": func(lv): return "포탑 곁(%d 안)에 있는 적은 리벳 피해 +%d%%." % [CLAMP.r, roundi(CLAMP.k[lv - 1] * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "turrets": [], "walk": 0.0, "last": Vector2(p.x, p.y), "salvo": 0.0, "n": 0,
		"mag": {}, "drills": [], "gears": [], "wires": [], "shells": [], "big": {}, "fly": [], "springs": [], "swing": 0.0, "swing_dir": Vector2.UP}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_shot = func(c, s):
		D.fx_rot(c, fxs["neji-shot"], D.loop_frame(g, fxs["neji-shot"], s.seed), s.ang + (g.time * 20.0 if s.get("gear", false) else 0.0), s.x, s.y,
			COPPER if s.get("gear", false) else Color.WHITE, s.get("sc", 1.0))
	k.draw_spring = func(c, s):
		D.fx_rot(c, fxs["neji-shot"], 0, s.ang, s.x, s.y, Color("c8ffe0"), 1.5)
		D.ring(c, Vector2(s.x, s.y), 4.0, GREEN, 0.6, g.time * 12.0, g.time * 12.0 + PI * 1.4, 1.0)
	# 리벳 명중: 자석 표지와 드릴
	k.rivet_hit = func(s, e):
		# 죄는 리벳: 포탑 곁의 적에게 더 세다 (드릴로 박힌 뒤의 피해도)
		if p.up.neji_clamp > 0 and k.turrets.any(func(t): return Vector2(t.x - e.x, t.y - e.y).length() < CLAMP.r + e.r):
			s.clamp = 1.0 + CLAMP.k[p.up.neji_clamp - 1]
			s.dmg *= s.clamp
		if p.up.magnet_rivet > 0: k.mag[e.id] = g.time + MAG.t
		if p.up.screw_drill > 0: _drill(g, p, s, e)
	# 큰 포탄·스프링: 맞은 자리 둘레도 터진다
	k.splash = func(s, e):
		g.add_fx("pop", s.x, s.y, p.fx)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < s.splash + f.r: g.hurt(f, s.dmg, p.idx, s.src)

func _max_turrets(_p) -> int:
	return TURRET_MAX

func _place(g, p, x: float, y: float, life := -1.0) -> void:
	var k: Dictionary = p.kit
	var tl: Array = k.turrets
	var march: bool = p.up.march_turret > 0 and life < 0.0
	var huge: bool = p.up.neji_big > 0 and life < 0.0
	if huge:     # 대형 포탑은 하나뿐 (버스트로 펼친 포탑은 세지 않는다)
		for t in tl:
			if t.huge: k.fly.append({"x": t.x, "y": t.y, "t": 0.0})
		k.turrets = tl.filter(func(t): return not t.huge)
		tl = k.turrets
	elif tl.size() >= _max_turrets(p) and life < 0.0:
		var old = tl.pop_front()
		k.fly.append({"x": old.x, "y": old.y, "t": 0.0})
	var lf: float = life if life > 0.0 else (MARCH.life if march else (HUGE.life if huge else TURRET_LIFE))
	tl.append({"x": x, "y": y, "t": 0.0, "life": lf, "cd": 0.2, "boost": 0.0, "march": march, "huge": huge, "tuned": false, "idle": false, "send": 0.0, "wait": 0.0, "dir": Vector2.UP})
	g.add_fx("pop", x, y, p.fx)

## 포탑 하나를 쳐 보낸다. 태엽이 새로 감기고, 가장 새 포탑이 된다(다음 설치 때 밀려나지 않게)
func _send(g, p, t: Dictionary, dir: Vector2, wait: float) -> void:
	var k: Dictionary = p.kit
	t.t = 0.0
	if p.up.spanner > 0: t.boost = SPANNER.boost
	k.turrets.erase(t)
	k.turrets.append(t)
	if t.march: return
	t.send = KICK.dist
	t.wait = wait
	t.dir = dir
	g.add_fx("hit", t.x, t.y, p.fx)

## 대시한 길의 포탑을 친다 (자기 기체에서만 정한다)
func _kick(g, p) -> void:
	if not p.local: return
	var from: Vector2 = p.dash_from
	var to: Vector2 = p.dash_to
	var dir: Vector2 = (to - from).normalized()
	if dir == Vector2.ZERO: dir = Vector2.UP
	var r: float = SPANNER.tune_r if p.up.spanner > 0 else KICK.r
	var msg: Array = ["k", dir.x, dir.y]
	for t in p.kit.turrets.duplicate():
		if t.send > 0.0: continue
		var at := Vector2(t.x, t.y)
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(at, from, to)
		if q.distance_to(at) > r: continue
		msg.append_array([t.x, t.y])
		_send(g, p, t, dir, p.dash_time * from.distance_to(q) / max(1.0, from.distance_to(to)))
	if msg.size() > 3:
		g.kit_tell(p, msg)
		g.sfx("dash", 0.05, 0.8)

## 상대 화면의 네지가 포탑을 쳤다: 알려 온 자리에서 가장 가까운 포탑을 보낸다. 없으면 그 자리에 하나 놓고 보낸다
func on_kit(g, p, d: Array) -> void:
	if d[0] != "k": return
	var used: Array = []
	for i in range(3, d.size() - 1, 2):
		var at := Vector2(d[i], d[i + 1])
		var best = null
		var bd := 60.0
		for t in p.kit.turrets:
			var dd: float = Vector2(t.x, t.y).distance_to(at)
			if t.send <= 0.0 and not used.has(t) and dd < bd: bd = dd; best = t
		if best == null:
			_place(g, p, at.x, at.y)
			best = p.kit.turrets[-1]
		used.append(best)
		best.x = at.x; best.y = at.y
		_send(g, p, best, Vector2(d[1], d[2]), 0.0)

## 날아가는 포탑: 적에 부딪히거나 화면 끝·거리 끝에서 멈춘다
func _fly_turret(g, p, t: Dictionary, dt: float) -> void:
	if t.wait > 0.0:
		t.wait -= dt
		return
	var step: float = min(KICK.sp * dt, t.send)
	t.send -= step
	var nx: float = t.x + t.dir.x * step
	var ny: float = t.y + t.dir.y * step
	t.x = clamp(nx, 10.0, g.W - 10.0)
	t.y = clamp(ny, 30.0, g.H - 12.0)
	if t.x != nx or t.y != ny: t.send = 0.0
	for e in g.foes:
		if e.dead or Vector2(e.x - t.x, e.y - t.y).length() > e.r + 6.0: continue
		g.hurt(e, KICK.dmg, p.idx, "dash")
		t.send = 0.0
		break
	if t.send <= 0.0:
		t.cd = 0.1
		g.add_fx("pop", t.x, t.y, p.fx)

## 나사 드릴: 리벳이 적에 박힌다. 한 적에 DRILL.n 개가 모이면 조여서 한꺼번에 터진다 (남은 지속 피해도 함께)
func _drill(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	k.drills.append({"id": e.id, "t": DRILL.t, "ox": s.x - e.x, "oy": s.y - e.y, "a": s.ang, "k": s.get("clamp", 1.0)})
	var mine: Array = k.drills.filter(func(d): return d.id == e.id and d.t > 0.0)
	if mine.size() < DRILL.n: return
	var left := 0.0
	for d in mine:
		left += d.t * DRILL.dps
		d.t = 0.0
	g.add_fx("pop", e.x, e.y, p.fx)
	g.hurt(e, DRILL.pop + left, p.idx, "main")

## 포탑이 노릴 적: 자석 표지가 붙은 적이 있으면 그중 가장 가까운 적
func _turret_target(g, p, t: Dictionary):
	var k: Dictionary = p.kit
	if p.up.magnet_rivet > 0:
		var best = null
		var bd: float = max(MAG.range, _reach(p, t))
		for e in g.foes:
			if e.dead or k.mag.get(e.id, 0.0) < g.time: continue
			var d: float = Vector2(e.x - t.x, e.y - t.y).length()
			if d < bd: bd = d; best = e
		if best: return best
	return g.nearest(t.x, t.y, _reach(p, t))

## 포탑의 사거리. 일제 사격 중과 행군 포탑은 멀리까지, 박격 포탑은 조금 더 멀리
func _reach(p, t: Dictionary) -> float:
	if t.march or p.kit.salvo > 0.0: return MARCH.range
	if t.huge: return HUGE.range
	return MORTAR.range if p.up.mortar_turret > 0 else TURRET_RANGE

func _fire_turret(g, p, t: Dictionary) -> bool:
	var k: Dictionary = p.kit
	var tgt = _turret_target(g, p, t)
	t.idle = tgt == null
	if t.idle: return false      # 사거리 안에 적이 없으면 쉰다
	var src := "burst" if k.salvo > 0.0 else "sub"
	var marked: bool = p.up.magnet_rivet > 0 and k.mag.get(tgt.id, 0.0) >= g.time
	var mul: float = (MAG.mul if marked else 1.0) * (HUGE.k if t.huge else 1.0)
	if p.up.mortar_turret > 0:
		# 곡사 포탄: 쏜 순간 적의 자리로 날아가 떨어지며 터진다
		k.shells.append({"x0": t.x, "y0": t.y - 4.0, "x1": tgt.x, "y1": tgt.y, "t": 0.0, "dmg": MORTAR.dmg * mul, "src": src})
		return true
	var a: float = atan2(tgt.y - t.y, tgt.x - t.x)
	k.n += 1
	var s := {"x": t.x, "y": t.y - 4.0, "ang": a, "sp": 420.0, "dmg": (MARCH.dmg if t.march else TURRET_DMG) * mul, "r": 3.5,
		"seed": k.n % 4, "owner": p.idx, "draw": k.draw_shot, "src": src}
	if t.huge: s.sc = 1.8; s.r = 5.0
	if marked:
		s.lock = tgt.id; s.turn = MAG.turn; s.range = 400.0
	if k.salvo > 0.0 and p.up.overclock > 0: s.clear = 5.0
	g.add_shot(s)
	return true

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.salvo = max(0.0, k.salvo - dt)
	k.swing = max(0.0, k.swing - dt)
	if k.mag.size() > 40:
		for eid in k.mag.keys():
			if k.mag[eid] < g.time: k.mag.erase(eid)
	# 메인 샷: 리벳탄 (정비 모드면 저속 연사가 없다)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		var fast: bool = p.focus_in and p.up.maint_mode <= 0
		k.fire_cd += (RIVET_GAP_FOCUS if fast else RIVET_GAP) * p.mods.rate
		var drill: bool = p.up.screw_drill > 0
		var gear: int = p.up.gear_rivet
		for i in 2:
			k.n += 1
			var o: float = i - 0.5
			var s := {"x": p.x + o * 6.0, "y": p.y - 14.0, "ang": UP + o * 0.03, "sp": 480.0, "turn": 2.0, "range": 420.0,
				"dmg": DRILL.hit if drill else RIVET_DMG, "r": 3.5, "seed": k.n % 4, "owner": p.idx, "draw": k.draw_shot, "src": "main"}
			if p.up.magnet_rivet > 0 or p.up.neji_clamp > 0 or drill: s.on_hit = k.rivet_hit
			if gear > 0:
				s.pen = 1; s.gear = true; s.sc = 1.3
				if gear >= 2:
					s.grind = 1
					k.gears.append(s)
			g.add_shot(s)
	# 톱니 리벳 2단계: 꿰뚫은 뒤 세게 휘고, 가는 길의 탄 한 발을 갈아 지운다
	for s in k.gears:
		if s.dead: continue
		if s.has("skip"): s.turn = GEAR.turn; s.range = 300.0
		if s.grind > 0 and g.auth:
			for b in g.bul:
				if not b.dead and Vector2(b.x - s.x, b.y - s.y).length() < b.b.r + GEAR.grind_r:
					g.clear_bullet(b)
					s.grind = 0
					break
	k.gears = k.gears.filter(func(s): return not s.dead and s.grind > 0)
	# 나사 드릴: 박힌 동안 파고든다
	for d in k.drills:
		if d.t <= 0.0: continue
		var e = g._foe_by_id.get(d.id)
		if e == null or e.dead:
			d.t = 0.0
			continue
		d.t -= dt
		g.hurt(e, DRILL.dps * d.k * dt, p.idx, "main")
	k.drills = k.drills.filter(func(d): return d.t > 0.0)
	# 포탑 설치: 저속이 아닐 때 움직인 거리가 쌓이면 지나간 자리에 놓는다
	var here := Vector2(p.x, p.y)
	if not p.focus_in and p.firing: k.walk += here.distance_to(k.last)
	k.last = here
	if k.walk >= TURRET_STEP:
		k.walk = 0.0
		# 대형 포탑은 서 있는 동안 새로 놓지 않는다. 사라지면 바로 그 자리에 다시
		if p.up.neji_big > 0 and k.turrets.any(func(t): return t.huge): k.walk = TURRET_STEP
		else: _place(g, p, p.x, p.y + 6.0)
	# 포탑: 가까운 적을 쏜다. 일제 사격 중에는 쉬지 않고 쏜다
	var gap: float = (MORTAR.gap if p.up.mortar_turret > 0 else TURRET_GAP) * (SALVO_RATE if k.salvo > 0.0 else 1.0)
	var lead := Vector2(p.x, p.y + 8.0)
	for t in k.turrets:
		if t.send > 0.0:
			_fly_turret(g, p, t, dt)
			continue
		# 행군 포탑: 앞 포탑(첫째는 네지)을 MARCH.gap 뒤에서 따라간다
		if t.march:
			var to := Vector2(t.x - lead.x, t.y - lead.y)
			if to.length() > MARCH.gap:
				var q: Vector2 = lead + to.normalized() * MARCH.gap
				t.x = q.x; t.y = q.y
			lead = Vector2(t.x, t.y)
		# 정비 모드: 저속 중 곁의 포탑은 태엽이 안 풀리고 두 배로 쏜다
		t.tuned = p.up.maint_mode > 0 and p.focus_in and Vector2(t.x - p.x, t.y - p.y).length() < MAINT_R
		if not t.tuned: t.t += dt
		t.boost = max(0.0, t.boost - dt)
		t.cd -= dt * (2.0 if t.tuned else 1.0) * (2.0 if t.boost > 0.0 else 1.0)
		if t.cd <= 0.0:
			if _fire_turret(g, p, t): t.cd = gap
			else: t.cd = 0.0
	# 구리선: 가까운 포탑끼리 잇고, 선에 닿은 적을 지진다
	k.wires = []
	if p.up.copper_wire > 0:
		var tl: Array = k.turrets
		var deg := {}
		for i in tl.size():
			for j in range(i + 1, tl.size()):
				var a: Dictionary = tl[i]
				var b: Dictionary = tl[j]
				if deg.get(i, 0) >= 2 or deg.get(j, 0) >= 2: continue
				if Vector2(a.x - b.x, a.y - b.y).length() > WIRE.len: continue
				deg[i] = deg.get(i, 0) + 1
				deg[j] = deg.get(j, 0) + 1
				k.wires.append([Vector2(a.x, a.y), Vector2(b.x, b.y), min(a.life - a.t, b.life - b.t)])
		for w in k.wires:
			for e in g.foes:
				if e.dead: continue
				var cp: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), w[0], w[1])
				if cp.distance_to(Vector2(e.x, e.y)) < e.r + 3.0: g.hurt(e, WIRE.dps * dt, p.idx, "sub")
		# 자력 회로: 포탑에서 가장 가까운 자석 표지 적까지 선을 건다 (표지는 양쪽 화면에서 같게 붙는다)
		if p.up.get("evo_neji", 0) > 0:
			var teth: Array = []
			for t in tl:
				var best = null
				var bd: float = TETHER.len
				for e in g.foes:
					if e.dead or k.mag.get(e.id, 0.0) < g.time: continue
					var d: float = Vector2(e.x - t.x, e.y - t.y).length()
					if d < bd: bd = d; best = e
				if best: teth.append([Vector2(t.x, t.y), Vector2(best.x, best.y), t.life - t.t])
			for w in teth:
				for e in g.foes:
					if e.dead: continue
					var cp2: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), w[0], w[1])
					if cp2.distance_to(Vector2(e.x, e.y)) < e.r + 3.0: g.hurt(e, TETHER.dps * dt, p.idx, "sub")
			k.wires.append_array(teth)
	# 회수 정비: 저속 중 포탑에 닿으면 회수해 게이지로 바꾼다
	if p.up.recover > 0 and p.focus_in and p.firing:
		for t in k.turrets:
			if t.send > 0.0 or Vector2(t.x - p.x, t.y - p.y).length() > RECOVER.r: continue
			if g.auth: g.gain(p, RECOVER.gauge * max(0.0, t.life - t.t))
			t.t = t.life + 1.0
			k.fly.append({"x": t.x, "y": t.y, "t": 0.0})
			if p.up.recover >= 2:
				g.add_fx("pop", t.x, t.y, p.fx)
				for b in g.bul:
					if not b.dead and Vector2(b.x - t.x, b.y - t.y).length() < RECOVER.boom_r + b.b.r: g.block_bullet(b)
				for e in g.foes:
					if not e.dead and Vector2(e.x - t.x, e.y - t.y).length() < RECOVER.boom_r + e.r: g.hurt(e, RECOVER.boom, p.idx, "sub")
	k.turrets = k.turrets.filter(func(t): return t.t < t.life)
	# 박격 포탄: 날아가는 동안은 부딪히지 않고, 떨어지면 터진다
	for sh in k.shells:
		sh.t += dt
		if sh.t < MORTAR.fly: continue
		g.add_fx("pop", sh.x1, sh.y1, p.fx)
		for e in g.foes:
			if not e.dead and Vector2(e.x - sh.x1, e.y - sh.y1).length() < MORTAR.r + e.r: g.hurt(e, sh.dmg, p.idx, sh.src)
	k.shells = k.shells.filter(func(sh): return sh.t < MORTAR.fly)
	# 총력 합체: 큰 포탑이 네지 머리 위에서 큰 포탄을 쏜다
	if not k.big.is_empty():
		var bg: Dictionary = k.big
		bg.t -= dt
		bg.cd -= dt
		if bg.cd <= 0.0 and bg.t < bg.dur - 0.3:
			bg.cd += BIG.gap
			var tgt = g.nearest(p.x, p.y - 30.0, 480.0)
			k.n += 1
			g.add_shot({"x": p.x, "y": p.y - 34.0, "ang": atan2(tgt.y - p.y + 34.0, tgt.x - p.x) if tgt else UP, "sp": 400.0, "turn": 6.0, "range": 480.0,
				"dmg": BIG.dmg + BIG.per * bg.n, "r": 5.0, "sc": 1.8, "seed": k.n % 4, "owner": p.idx, "draw": k.draw_shot, "src": "burst",
				"clear": 6.0, "splash": BIG.r, "on_hit": k.splash})
		if bg.t <= 0.0: k.big = {}
	for f in k.fly: f.t += dt
	k.fly = k.fly.filter(func(f): return f.t < 0.3)
	# 태엽 스프링: 떨어져 있다가 튀어 올라 가까운 적에게 날아간다
	for sp in k.springs:
		sp.t += dt
		if sp.t < SPRING.delay: continue
		k.n += 1
		var s := {"x": sp.x, "y": sp.y, "ang": UP, "sp": 300.0, "turn": 6.0, "range": 300.0, "dmg": SPRING.dmg, "r": 5.0, "life": 2.0,
			"owner": p.idx, "draw": k.draw_spring, "src": "dash"}
		if p.up.spring_drop >= 2:
			s.splash = SPRING.boom_r; s.on_hit = k.splash
		g.add_shot(s)
	k.springs = k.springs.filter(func(sp): return sp.t < SPRING.delay)

## 버스트: 일제 사격. 주위에 포탑을 둥글게 펼치고 모든 포탑이 잠시 아주 빠르게 쏜다.
## 총력 합체면 대신 포탑을 모두 모아 큰 포탑 하나를 띄운다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 480.0, 0.6)
	g.shake = 0.3
	if p.up.combine > 0:
		for t in k.turrets: k.fly.append({"x": t.x, "y": t.y, "t": 0.0})
		var dur: float = BIG.t * p.mods.bdur
		k.big = {"t": dur, "dur": dur, "cd": 0.3, "n": k.turrets.size()}
		k.turrets = []
		return
	var dur2: float = SALVO_TIME * p.mods.bdur
	if p.up.overclock > 0:
		for t in k.turrets: t.t = 0.0
	var life: float = dur2 + (OVER_KEEP if p.up.overclock >= 2 else 0.0)
	for i in SALVO_N:
		var a: float = UP + TAU * i / SALVO_N
		_place(g, p, clamp(p.x + cos(a) * 40.0, 8.0, g.W - 8.0), clamp(p.y + sin(a) * 34.0, 8.0, g.H - 8.0), life)
	k.salvo = dur2

func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	_kick(g, p)
	if p.up.spring_drop <= 0: return
	# 태엽 스프링: 돌진한 길에 두 개를 떨어뜨린다
	for j in 2:
		var q: Vector2 = p.dash_from.lerp(p.dash_to, (j + 1) / 3.0)
		k.springs.append({"x": q.x, "y": q.y, "t": 0.0})
		if p.up.spring_drop >= 2:
			for b in g.bul:
				if not b.dead and Vector2(b.x - q.x, b.y - q.y).length() < SPRING.clear_r + b.b.r: g.block_bullet(b)

## 스패너 돌진: 도착한 순간 앞 반원을 후려친다 (포탑은 _kick 이 친다)
func on_dash_end(g, p) -> void:
	if p.up.spanner <= 0: return
	var k: Dictionary = p.kit
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	if dir == Vector2.ZERO: dir = Vector2.UP
	k.swing = 0.15
	k.swing_dir = dir
	var at := Vector2(p.x, p.y)
	for e in g.foes:
		if e.dead: continue
		var d := Vector2(e.x - at.x, e.y - at.y)
		if d.length() < SPANNER.r + e.r and d.dot(dir) > -e.r: g.hurt(e, SPANNER.dmg, p.idx, "dash")

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var tf: Dictionary = p.fx["neji-turret"]
	# 구리선: 지글거리는 초록 번개
	for w in k.wires:
		if w[2] < 1.0 and int(g.time * 12.0) % 2 == 0: continue
		var a: Vector2 = w[0] + Vector2(0, -3)
		var b: Vector2 = w[1] + Vector2(0, -3)
		var m: Vector2 = a.lerp(b, 0.5) + Vector2(g.vrng.randf_range(-3.0, 3.0), g.vrng.randf_range(-3.0, 3.0))
		D.streak(c, a, m, GREEN, 0.8, 1.0)
		D.streak(c, b, m, GREEN, 0.8, 1.0)
	for t in k.turrets:
		var tp := Vector2(t.x, t.y)
		# 날아가는 포탑: 빙글 돌며 꼬리를 끈다
		if t.send > 0.0 and t.wait <= 0.0:
			D.streak(c, tp - t.dir * 26.0, tp, COPPER, 0.9, 3.0)
			D.fx_rot(c, tf, D.loop_frame(g, tf), g.time * 26.0, t.x, t.y)
			continue
		# 태엽이 거의 풀리면 깜빡인다
		var left: float = t.life - t.t
		if left < 1.0 and int(g.time * 12.0) % 2 == 0: continue
		D.fx_frame(c, tf, D.loop_frame(g, tf, int(t.x) % 5), t.x, t.y, 1.6 if t.huge else 1.0, Color(0.62, 0.62, 0.7) if t.idle else Color.WHITE)
		# 남은 태엽의 호. 쏠 적이 없으면 흐리고, 두 배로 쏘는 동안은 반짝인다. 지금 대시하면 칠 수 있는 포탑은 구릿빛
		var near: bool = p.local and not t.march and p.dash_cd <= 0.0 and tp.distance_to(Vector2(p.x, p.y)) < (SPANNER.tune_r if p.up.spanner > 0 else KICK.r)
		var ak: float = 0.5 + 0.3 * sin(g.time * 14.0) if t.boost > 0.0 or t.tuned else (0.9 if near else (0.25 if t.idle else 0.5))
		D.ring(c, tp, 14.0 if t.huge else 9.0, COPPER if near else GREEN, ak, UP, UP + TAU * clamp(left / t.life, 0.0, 1.0), 1.0)
		if t.tuned: D.streak(c, Vector2(p.x, p.y), Vector2(t.x, t.y), GREEN, 0.25, 1.0)
	# 회수·합체로 빨려 드는 포탑
	for f in k.fly:
		var q: float = f.t / 0.3
		var to: Vector2 = Vector2(p.x, p.y - 30.0) if not k.big.is_empty() else Vector2(p.x, p.y)
		D.fx_frame(c, tf, 0, lerp(float(f.x), to.x, q), lerp(float(f.y), to.y, q), 1.0 - 0.5 * q, Color(1, 1, 1, 1.0 - q))
	# 큰 포탑
	if not k.big.is_empty():
		var bk: float = clamp((k.big.dur - k.big.t) / 0.3, 0.0, 1.0)
		D.fx_frame(c, tf, D.loop_frame(g, tf), p.x, p.y - 30.0, 1.0 + bk, Color(1, 1, 1, bk))
		D.ring(c, Vector2(p.x, p.y - 30.0), 14.0, GREEN, 0.4 * bk, g.time * 4.0, g.time * 4.0 + PI, 1.0)
	# 박격 포탄: 포물선 + 떨어질 자리 십자 예고
	var sh_f: Dictionary = p.fx["neji-shot"]
	for sh in k.shells:
		var q2: float = sh.t / MORTAR.fly
		var pos := Vector2(lerp(float(sh.x0), float(sh.x1), q2), lerp(float(sh.y0), float(sh.y1), q2) - sin(q2 * PI) * 40.0)
		D.fx_rot(c, sh_f, 0, -PI / 2.0 + q2 * PI, pos.x, pos.y, COPPER, 1.4)
		var cx := Vector2(sh.x1, sh.y1)
		c.draw_line(cx - Vector2(4, 0), cx + Vector2(4, 0), D.tc(Color(COPPER, 0.5 + 0.5 * q2)), 1.0)
		c.draw_line(cx - Vector2(0, 4), cx + Vector2(0, 4), D.tc(Color(COPPER, 0.5 + 0.5 * q2)), 1.0)
	# 떨어진 스프링 (튀기 직전에 눌린다)
	for sp in k.springs:
		var sq: float = 1.0 - 0.4 * clamp(sp.t / SPRING.delay, 0.0, 1.0)
		for j in 3:
			c.draw_line(Vector2(sp.x - 3, sp.y + 2 - j * 2.0 * sq), Vector2(sp.x + 3, sp.y + 1 - j * 2.0 * sq), D.tc(GREEN), 1.0)
	# 박힌 드릴: 적을 따라 붙어 돈다
	for d in k.drills:
		var e = g._foe_by_id.get(d.id)
		if e == null: continue
		var ang: float = d.a + g.time * 30.0
		var at := Vector2(e.x + d.ox * 0.6, e.y + d.oy * 0.6)
		c.draw_line(at - Vector2(cos(ang), sin(ang)) * 2.0, at + Vector2(cos(ang), sin(ang)) * 2.0, D.tc(COPPER), 1.0)
	# 자석 표지: 적 위 말굽자석 (2초 남으면 깜빡인다)
	for eid in k.mag:
		var left2: float = k.mag[eid] - g.time
		if left2 <= 0.0: continue
		if left2 < 2.0 and int(g.time * 10.0) % 2 == 0: continue
		var e2 = g._foe_by_id.get(eid)
		if e2 == null or e2.dead: continue
		var mp := Vector2(e2.x, e2.y - e2.r - 5.0)
		D.ring(c, mp, 3.0, Color("ff5a5a"), 0.8, 0.0, PI, 1.5)
	# 스패너 휘두르기
	if k.swing > 0.0:
		var a0: float = k.swing_dir.angle()
		var sk: float = 1.0 - k.swing / 0.15
		D.ring(c, Vector2(p.x, p.y), SPANNER.r, Color("e8f0ff"), 1.0 - sk, a0 - PI / 2.0, a0 - PI / 2.0 + PI * sk, 2.0)
