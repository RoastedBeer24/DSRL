# 시험장: 쓰러지지 않는 허수아비를 세우고 캐릭터와 카드를 써 보며 초당 피해를 잰다. 혼자서만 한다.
# 고르는 화면은 scenes/lab.gd, 판은 run.gd 의 practice {"lab": true, "cards": {카드 id: 단계}, "move", "shots", "mobs", "burst"} 로 연다.
# 보상·도감·기록은 없다 (보스 연습과 같은 길: test_tb).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const P = preload("res://game/run/patterns.gd")

static func def() -> Dictionary:
	return {"id": "dummy", "name": "허수아비", "title": "시험장", "color": "e0b060", "dummy": true, "nocontact": true, "r": 15.0, "score": 0,
		"phase_t": [1], "phases": [func(g, e): _step(g, e)]}

## 고른 카드를 단계까지 단다 {카드 id: 단계}. 진화는 재료 뒤에 얹는다 (보스 연습도 쓴다)
static func give(g, p, cards: Dictionary) -> void:
	var ids: Array = p.upgrades.filter(func(u): return int(cards.get(u.id, 0)) > 0)
	for evo in [false, true]:
		for u in ids:
			if u.has("evo") != evo: continue
			for i in mini(int(cards[u.id]), int(u.max)): g.apply_upgrade(p, u.id)

## 판을 세운다 (run.gd _setup_practice)
static func setup(g) -> void:
	var o: Dictionary = g.practice
	g.no_env = true
	g.queue.clear()
	g.mid_done = true
	g.phase = "lab"
	g.max_lives = maxi(g.max_lives, C.LAB.lives)
	give(g, g.me, o.get("cards", {}))
	g.lives = g.max_lives
	var e = g.Foe.new()
	g._fid += 1
	e.id = g._fid
	e.def = def()
	e.boss = true
	e.x = g.W / 2; e.y = C.LAB.y
	e.hp = C.LAB.hp; e.mx = C.LAB.hp
	e.r = e.def.r
	g.foes.append(e)
	g._foe_by_id[e.id] = e
	g.boss = e
	reset(g)

## 재기를 처음부터 다시 한다. 첫 피해가 들어간 때부터 센다
static func reset(g) -> void:
	g.lab = {"t": 0.0, "sum": 0.0, "src": {}, "log": [], "best": 0.0, "mob": 0.0, "full": 0.0, "wait": []}

## 허수아비가 받은 피해 (run.gd hurt)
static func hit(g, dmg: float, src: String) -> void:
	var l: Dictionary = g.lab
	l.sum += dmg
	var k: String = src if src in ["main", "sub", "burst", "dash"] else "etc"
	l.src[k] = float(l.src.get(k, 0.0)) + dmg
	l.log.append([l.t, dmg])

## 매 걸음 (run.gd update)
static func update(g) -> void:
	var o: Dictionary = g.practice
	var l: Dictionary = g.lab
	g.lives = g.max_lives
	if g.boss: g.boss.hp = g.boss.mx
	if l.sum > 0.0: l.t += g.dt
	while not l.log.is_empty() and l.log[0][0] < l.t - C.LAB.win: l.log.pop_front()
	if l.t >= C.LAB.win: l.best = maxf(l.best, recent(g))
	# 버스트 자동 충전: 버스트를 쓰고 C.LAB.refill 초 뒤에 가득 채운다
	if o.get("burst", false) and g.me.gauge < 100.0:
		l.full += g.dt
		if l.full >= C.LAB.refill:
			l.full = 0.0
			g.gain(g.me, 1000.0, true)
	else: l.full = 0.0
	if o.get("mobs", false): _mobs(g, l)

## 최근 C.LAB.win 초의 초당 피해. 아직 그만큼 안 지났으면 지난 만큼으로
static func recent(g) -> float:
	var s := 0.0
	for x in g.lab.log: s += x[1]
	return s / clampf(g.lab.t, 1.0, C.LAB.win)

static func average(g) -> float:
	return g.lab.sum / maxf(g.lab.t, 1.0)

static func _step(g, e) -> void:
	var o: Dictionary = g.practice
	e.v.pos = Vector2(g.W / 2 + (sin(e.t * C.LAB.sway[0]) * C.LAB.sway[1] if o.get("move", false) else 0.0), C.LAB.y)
	if o.get("shots", false):
		if P.tick(g, e, "a", C.LAB.fan_iv): P.fan(g, e, P.aim(g, e), 3, 0.5, C.LAB.sp, "grain:gold")
		if P.tick(g, e, "r", C.LAB.ring_iv): P.ring(g, e, 14, C.LAB.sp * 0.8, g.rng.randf() * TAU, "grain:gold")

## 졸개 셋: 양옆과 앞에 떠 있고, 쓰러지면 잠시 뒤 다시 나온다. 쏘지 않는다
static func _mobs(g, l: Dictionary) -> void:
	if l.wait.is_empty(): l.wait = [0.0, 0.0, 0.0]
	for i in 3:
		var on: bool = g.foes.any(func(f): return not f.dead and f.v.get("lab", -1) == i)
		if on: continue
		l.wait[i] -= g.dt
		if l.wait[i] > 0.0: continue
		l.wait[i] = C.LAB.mob_gap
		var keys: Array = g.world.enemies.keys()
		keys.sort()
		var f = g.spawn_enemy(keys[i % keys.size()], g.W / 2 + (i - 1) * C.LAB.mob_dx, C.LAB.y + (46.0 if i == 1 else 20.0), "hold")
		f.def = f.def.duplicate()
		f.def.erase("fire")
		f.def.nocontact = true
		f.v = {"by": f.y, "life": 9999.0, "lab": i}
