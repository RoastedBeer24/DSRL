# 구역 환경 기믹: 웨이브가 나오는 동안 구역마다 하나씩, 움직임에 변화를 주는 것이 나온다 (중간보스·보스가 나오면 사라진다. 보스 러시·연습·/tb 에는 없다).
# 수치는 cfg.gd 의 ENV (모두 임시값). 상태는 g.env = { id 세계, t, next, on, items, n }.
# 코옵: 호스트가 물건을 내고(put → "vs") 닿음·깨짐을 정한다(apply → "ve"). 물건의 움직임, 바람, 탄이 느려지는 자리는 양쪽이 각자 똑같이 계산한다.
#   youkai 등롱       지나가면 켜지며 둘레의 탄을 한 번 지운다
#   fantasy 마법 고리  통과하면 잠깐 공격이 빨라진다
#   scifi 탐조등      빛 안에 머물면 멈춰 겨눈 뒤 쏜다 (위험)
#   temple 물거품     들어가면 탄 하나를 대신 맞아 준다
#   clockwork 상승 기류 안에서는 위로 밀리고 적 탄이 느려진다
#   underworld 떠도는 혼 쓰러진 적의 혼을 주우면 버스트가 찬다
#   desert 옆바람     알린 뒤 기체와 탄을 옆으로 민다 (위험)
#   dokkaebi 복주머니  쏘면 터져 점수·게이지, 드물게 하트
#   aurora 오로라 장막 안의 적 탄이 느려진다
#   dragon 용암 분출   알린 뒤 솟구친다. 적도 다친다 (위험)
#   library 책장      적 탄만 막아 준다 (많이 막으면 부서진다)
#   forest 포자 주머니 쏘면 터져 둘레의 적이 느려진다
extends RefCounted

const C = preload("res://game/core/cfg.gd")

static var D = null       # draw.gd (서로 부르는 사이라 그쪽에서 넘겨준다)

# 쏘아 맞히는 물건: 적처럼 움직이지만 몸에 닿아도 맞지 않고, 처치로 세지 않는다. 유도·자동 조준은 노린다 (안 그러면 못 터뜨리는 캐릭터가 많다) (run.gd kill 의 env)
const FOES := {
	"envpouch": {"fx": "env-pouch", "hp": 14.0, "r": 13.0, "score": 0, "env": true, "nocontact": true},
	"envpod": {"fx": "env-pod", "hp": 14.0, "r": 13.0, "score": 0, "env": true, "nocontact": true},
}
# 구역에 들어설 때 보여 주는 한 줄 (이름, 설명). 위험한 것은 주황
const TEXT := {
	"youkai": ["등롱", "지나가면 켜지며 둘레의 탄을 지운다"],
	"fantasy": ["마법 고리", "통과하면 잠시 공격이 빨라진다"],
	"scifi": ["탐조등", "빛 안에 머물면 겨눠 쏜다"],
	"temple": ["물거품", "들어가면 탄 하나를 막아 준다"],
	"clockwork": ["상승 기류", "위로 밀리고 적 탄이 느려진다"],
	"underworld": ["떠도는 혼", "주우면 버스트가 찬다"],
	"desert": ["옆바람", "기체와 탄을 옆으로 민다"],
	"dokkaebi": ["복주머니", "쏘아 터뜨리면 보상이 나온다"],
	"aurora": ["오로라 장막", "안에서는 적 탄이 느려진다"],
	"dragon": ["용암 분출", "솟는 자리를 피하자. 적도 다친다"],
	"library": ["떠다니는 책장", "적 탄을 대신 막아 준다"],
	"forest": ["포자 주머니", "쏘아 터뜨리면 적이 느려진다"],
}
const HAZARD := ["scifi", "desert", "dragon"]

## 지금 구역의 기믹 안내 [글, 색, 진하기]. 구역 입장과 웨이브 첫머리에만 (hud.gd)
static func hint(g) -> Array:
	var id: String = g.env.get("id", "")
	if not TEXT.has(id) or g.is_final or g.rush or g.test_tb: return []
	var a := 0.0
	if g.phase == "intro": a = clampf(g.pt / 0.3, 0.0, 1.0)
	elif g.phase == "waves": a = clampf((4.5 - g.env.t) / 0.6, 0.0, 1.0)
	if a <= 0.0: return []
	return ["%s · %s" % TEXT[id], Color("ffb07a") if HAZARD.has(id) else Color("a8f0d8"), a]

static func enter(g) -> void:
	g.env = {"id": g.world.id if g.world else "", "t": 0.0, "next": 0.0, "on": false, "items": [], "n": 0}
	g.env_wind = 0.0
	g.env_slow = []
	for p in g.players: _drop_buffs(p)

static func _active(g) -> bool:
	return g.phase == "waves" and g.ended == "" and not g.dead and not g.is_final and not g.rush and not g.test_tb and C.ENV.has(g.env.get("id", ""))

static func _drop_buffs(p) -> void:
	p.bub = false
	if p.env_fast > 0.0:
		p.env_fast = 0.0
		p.mods.rate /= C.ENV.fantasy.rate

static func update(g) -> void:
	var en: Dictionary = g.env
	g.env_wind = 0.0
	if not _active(g):
		if en.get("on", false): _off(g)
		return
	var k: Dictionary = C.ENV[en.id]
	if not en.on:
		en.on = true
		en.next = k.first
	if g.frozen: return
	en.t += g.dt
	if g.auth:
		en.next -= g.dt
		if en.next <= 0.0:
			en.next = k.every
			_make(g, en.id, k)
	g.env_slow = []
	for it in en.items:
		it.t += g.dt
		_step(g, it, k)
	en.items = en.items.filter(func(i): return not i.get("dead", false))
	for p in g.players:
		if p.env_fast > 0.0:
			p.env_fast -= g.dt
			if p.env_fast <= 0.0:
				p.env_fast = 0.001
				_drop_buffs(p)

## 웨이브가 끝났다: 남은 물건을 거둔다 (양쪽에서 각자)
static func _off(g) -> void:
	g.env.on = false
	g.env.items = []
	g.env_slow = []
	for b in g.beams:
		if b.style == "x-env-draft": b.dead = true
	for p in g.players: _drop_buffs(p)
	if g.auth:
		for e in g.foes:
			if not e.dead and e.def.get("env", false):
				e.dead = true
				g._foe_by_id.erase(e.id)
				g.out.append(["g", e.id])

# ── 물건 내기 (호스트)
static func _new(g, it: Dictionary) -> void:
	g.env.n += 1
	it.id = g.env.n
	it.z = g.env.id
	it.t = 0.0
	g.out.append(["vs", it.duplicate()])
	put(g, it)

static func put(g, it: Dictionary) -> void:
	if g.env.has("items") and g.env.id == it.z: g.env.items.append(it.duplicate())

## 다른 물건과 겹치지 않는 가로 자리
static func _free_x(g, lo: float, hi: float) -> float:
	var best := lo
	var bd := -1.0
	for i in 4:
		var x: float = lo + g.rng.randf() * (hi - lo)
		var d := 999.0
		for it in g.env.items: d = minf(d, absf(it.get("x", -999.0) - x))
		if d > bd: bd = d; best = x
	return best

static func _make(g, id: String, k: Dictionary) -> void:
	var W: float = g.W
	match id:
		"youkai": _new(g, {"k": "lantern", "x": _free_x(g, 34.0, W - 34.0), "y": 150.0 + g.rng.randf() * 50.0, "vy": k.sp})
		"fantasy":
			var s: float = 1.0 if g.rng.randf() < 0.5 else -1.0
			_new(g, {"k": "ring", "x": W / 2.0 - s * (30.0 + g.rng.randf() * 60.0), "y": 270.0 + g.rng.randf() * 100.0, "vx": s * 12.0, "life": k.life})
		"scifi": _new(g, {"k": "spot", "x": W / 2.0, "y": 330.0, "q": g.rng.randf() * 10.0, "st": 0.0, "see": 0.0, "lock": -1.0})
		"temple": _new(g, {"k": "bubble", "x": _free_x(g, 34.0, W - 34.0), "y": g.H + 16.0, "vy": -k.sp})
		"clockwork":
			var x: float = k.w / 2.0 + 14.0 + g.rng.randf() * (W - k.w - 28.0)
			g.beam(x, g.H, -PI / 2.0, {"deny": "wind", "pa": -PI / 2.0, "push": k.push, "warn": k.warn, "life": k.life, "width": k.w, "style": "x-env-draft", "noflash": true})
			_new(g, {"k": "draft", "x": x, "life": k.warn + k.life})
		"desert":
			_new(g, {"k": "wind", "s": 1.0 if g.rng.randf() < 0.5 else -1.0, "life": k.warn + k.blow})
			g.sfx("warn", 0.2, 0.5, true)
		"dokkaebi", "forest":
			var s2: float = 1.0 if g.rng.randf() < 0.5 else -1.0
			var e = g.spawn_enemy("envpouch" if id == "dokkaebi" else "envpod", W / 2.0 - s2 * (W / 2.0 + 16.0), 150.0 + g.rng.randf() * 70.0, "wv", "", false)
			e.v = {"wv": {"m": "line", "x0": e.x, "y0": e.y, "vx": s2 * k.sp, "vy": 0.0, "amp": 10.0, "w": 1.3}}
			g.announce_enemy(e)
		"aurora": _new(g, {"k": "veil", "x": W / 2.0, "y": 170.0 + g.rng.randf() * 110.0, "life": k.life})
		"dragon":
			var xs: Array = [clampf(g.players[g.rng.randi() % g.players.size()].x, 26.0, W - 26.0)]
			for i in 12:
				if xs.size() >= 2 + g.zone / 2: break
				var x2: float = 26.0 + g.rng.randf() * (W - 52.0)
				if xs.all(func(q): return absf(q - x2) > 62.0): xs.append(x2)
			for x3 in xs:
				g.beam(x3, g.H + 4.0, -PI / 2.0, {"style": "fire", "warn": k.warn, "life": k.life, "width": k.w, "color": "ff7a2a", "noflash": true})
				_new(g, {"k": "vent", "x": x3, "life": k.warn + k.life + 0.3})
		"library":
			var s3: float = 1.0 if int(g.env.n) % 2 else -1.0
			_new(g, {"k": "shelf", "x": W / 2.0 - s3 * (W / 2.0 + 34.0), "y": 250.0 + g.rng.randf() * 80.0, "vx": s3 * k.sp, "n": int(k.n)})

static func _near(g, it: Dictionary, r: float):
	for p in g.players:
		if not p.gone and Vector2(p.x - it.x, p.y - it.y).length() < r: return p
	return null

static func _ev(g, it: Dictionary, op: String, d = null) -> void:
	g.out.append(["ve", it.id, op, d])
	apply(g, it.id, op, d)

## 물건 하나의 한 걸음 (움직임은 양쪽, 닿음은 호스트)
static func _step(g, it: Dictionary, k: Dictionary) -> void:
	it.x = it.get("x", 0.0) + it.get("vx", 0.0) * g.dt
	it.y = it.get("y", 0.0) + it.get("vy", 0.0) * g.dt
	if it.has("life") and it.t >= it.life: it.dead = true
	match it.k:
		"lantern":
			if it.has("lit"):
				it.lit += g.dt
				if it.lit > k.lit: it.dead = true
			else:
				if it.y > g.H + 20.0: it.dead = true
				if g.auth and it.t > 0.4 and _near(g, it, k.touch) != null: _ev(g, it, "lit")
		"ring":
			if g.auth and it.t > 0.4:
				var p = _near(g, it, k.touch)
				if p: _ev(g, it, "fast", p.idx)
		"spot":
			if it.lock >= 0.0:
				it.lock += g.dt
				if it.lock >= k.aim and not it.get("shot", false):
					it.shot = true
					if g.auth:
						var sx: float = _spot_src(g, it)
						var a := atan2(it.y + 6.0, it.x - sx)
						for i in int(k.n): g.shoot(sx, -6.0, a + (i / float(k.n - 1) - 0.5) * k.spread, k.sp, "orb:red")
				if it.lock >= k.aim + k.rest:
					it.lock = -1.0; it.see = 0.0; it.shot = false
				return
			it.q += g.dt
			it.x = g.W / 2.0 + sin(it.q * 0.62) * 98.0
			it.y = 330.0 + sin(it.q * 0.97 + 1.0) * 76.0
			if g.auth and it.t > 1.0:
				it.see = maxf(0.0, it.see + (g.dt if _near(g, it, k.r - 3.0) != null else -g.dt * 1.5))
				if it.see >= k.see: _ev(g, it, "lock", [it.x, it.y])
		"bubble":
			it.x += cos(it.t * 1.6 + it.id) * 14.0 * g.dt
			if it.y < 40.0: it.dead = true
			if g.auth:
				var p2 = _near(g, it, k.touch)
				if p2 and not p2.bub: _ev(g, it, "bub", p2.idx)
		"draft": if it.t > k.warn: g.env_slow.append([Rect2(it.x - k.w / 2.0, -20.0, k.w, g.H + 40.0), k.slow])
		"soul":
			it.x += sin(it.t * 2.0 + it.id) * 10.0 * g.dt
			if it.y > g.H + 12.0: it.dead = true
			var best = null
			var bd: float = k.magnet
			for p3 in g.players:
				var d := Vector2(p3.x - it.x, p3.y - it.y).length()
				if not p3.gone and d < bd: bd = d; best = p3
			if best and it.t > 0.35:
				var dir: Vector2 = Vector2(best.x - it.x, best.y - it.y).normalized() * 170.0 * g.dt
				it.x += dir.x; it.y += dir.y
				if g.auth and bd < k.pick: _ev(g, it, "soul", best.idx)
		"wind":
			var u: float = it.t - k.warn
			if u > 0.0: g.env_wind = it.s * k.push * clampf(u / 0.4, 0.0, 1.0) * clampf((k.blow - u) / 0.4, 0.0, 1.0)
		"veil": if it.t > 0.5 and it.t < it.life - 0.3: g.env_slow.append([Rect2(-20.0, it.y - k.h / 2.0, g.W + 40.0, k.h), k.slow])
		"vent":
			if g.auth and it.t > k.warn and it.t < k.warn + k.life:
				for e in g.foes:
					if not e.dead and not e.boss and absf(e.x - it.x) < k.w / 2.0 + e.r * 0.5: g.hurt(e, k.dps * (1.0 + g.zone * C.ZONE_HP_SCALE) * g.dt)
		"shelf":
			if absf(it.x - g.W / 2.0) > g.W / 2.0 + 40.0 and it.t > 3.0: it.dead = true
			if g.auth:
				for b in g.bul:
					if b.dead or b.t < b.ghost or absf(b.x - it.x) > k.w / 2.0 + b.b.r or absf(b.y - it.y) > k.h / 2.0 + b.b.r: continue
					g.clear_bullet(b, -2)
					_ev(g, it, "shelf")
					if it.n <= 0: break

static func _spot_src(g, it: Dictionary) -> float:
	return g.W - 30.0 if it.x < g.W / 2.0 else 30.0

## 물건에 일어난 일 (양쪽에서 같은 순서로). d 는 그 일의 값: 플레이어 번호 등
static func apply(g, id: int, op: String, d = null) -> void:
	if op == "bubpop":
		var q = g.players[int(d)]
		q.bub = false
		q.inv = g.inv_time(q) * 0.5
		g.shake = 0.1
		g.add_fx("lyrap-splash", q.x, q.y)
		g.sfx("pop", 0.05, 0.9)
		return
	if op == "prize":
		g._efx_local("efx-pop-gold", d[0], d[1], {"sc": 2.0, "a": 1.0})
		for i in 8:   # 엽전이 사방으로
			var ca: float = i * TAU / 8.0 + 0.3
			g.add_fx("hongranp-coin-pop", d[0] + cos(ca) * (12.0 + i % 2 * 9.0), d[1] + sin(ca) * (12.0 + i % 2 * 9.0))
		g.sfx("powerup", 0.05, 0.6)
		return
	var it = null
	for i in g.env.get("items", []):
		if i.id == id: it = i
	if it == null: return
	var k: Dictionary = C.ENV[g.env.id]
	match op:
		"lit":
			it.lit = 0.0
			it.vy = 0.0
			if g.auth: g.clear_ring(it.x, it.y, k.clear_sp, k.clear_t)
			g._efx_local("efx-youkai-foxfire-ring", it.x, it.y, {"sc": 1.25})
			g.sfx("ready", 0.1, 0.5)
		"fast":
			var p = g.players[int(d)]
			if p.env_fast <= 0.0: p.mods.rate *= k.rate
			p.env_fast = k.time
			it.dead = true
			g._efx_local("efx-fantasy-star-burst", it.x, it.y, {"sc": 0.8})
			g.sfx("powerup", 0.1, 0.6)
		"lock":
			it.x = d[0]; it.y = d[1]
			it.lock = 0.0; it.shot = false
			g._efx_local("efx-scifi-lockon", it.x, it.y, {"sc": 1.0, "col": "ff8a8a"})
			g.sfx("danger", 0.2, 0.5)
		"bub":
			g.players[int(d)].bub = true
			it.dead = true
			g._efx_local("efx-temple-splash", it.x, it.y, {"sc": 0.7})
			g.sfx("pop", 0.05, 0.8)
		"soul":
			it.dead = true
			var p2 = g.players[int(d)]
			g.add_fx("shiorip-soulburst", p2.x, p2.y - 6.0)
			g.sfx("select", 0.06, 0.5)
			if g.auth:
				g.gain(p2, k.gauge)
				g.score += int(k.score)
		"shelf":
			it.n -= 1
			it.hit = 0.12
			if it.n <= 0:
				it.dead = true
				g._efx_local("efx-library-quill", it.x, it.y, {"sc": 1.0})
				g.sfx("boom", 0.1, 0.4)

## 일반 적이 쓰러졌다 (호스트): 저승에서는 가끔 혼이 떠오른다
static func on_kill(g, e) -> void:
	if g.env.get("id", "") != "underworld" or not g.env.on: return
	var k: Dictionary = C.ENV.underworld
	if g.rng.randf() < k.chance and e.y > 0.0: _new(g, {"k": "soul", "x": clampf(e.x, 12.0, g.W - 12.0), "y": e.y, "vy": k.sp, "life": k.life})

## 쏘아 맞히는 물건이 깨졌다 (호스트)
static func broke(g, e, owner: int) -> void:
	if e.key == "envpod":
		var k: Dictionary = C.ENV.forest
		g.efx("efx-pop-green", e.x, e.y, {"sc": 1.8, "a": 1.0})
		for i in 5: g.efx("efx-forest-spore", e.x + cos(i * TAU / 5.0) * 34.0, e.y + sin(i * TAU / 5.0) * 34.0, {"sc": 1.4, "a": 1.0})
		g.sfx("pop", 0.05, 0.9, true)
		for f in g.foes:
			if f.dead or f.boss or f.def.get("env", false) or Vector2(f.x - e.x, f.y - e.y).length() > k.r: continue
			g.slow(f, k.time, k.slow)
			g.hurt(f, k.dmg * (1.0 + g.zone * C.ZONE_HP_SCALE), owner)
		return
	var kd: Dictionary = C.ENV.dokkaebi
	_reward(g, e.x, e.y, owner, kd.gauge, int(kd.score), kd.heart)

## 도망치는 돈주머니(장터 전용 배치)의 보상 (호스트): 주머니보다 후하다
static func prize(g, x: float, y: float) -> void:
	var kd: Dictionary = C.ENV.dokkaebi
	_reward(g, x, y, -1, kd.gauge * 1.5, int(kd.score) * 2, kd.heart * 3.0)

## 게이지(맞힌 사람, 없으면 모두) + 점수, 가끔 하트
static func _reward(g, x: float, y: float, owner: int, gauge: float, score: int, heart: float) -> void:
	for p in g.players:
		if not p.gone and (owner < 0 or p.idx == owner): g.gain(p, gauge)
	g.score += score
	g.out.append(["ve", 0, "prize", [x, y]])
	apply(g, 0, "prize", [x, y])
	if g.rng.randf() < heart * g.dep.heart: g._drop_heart(x, y)

# ══ 그리기
## 적과 탄 아래
static func draw_under(c: CanvasItem, g) -> void:
	if not g.env.get("on", false): return
	var k: Dictionary = C.ENV[g.env.id]
	for it in g.env.items:
		var a: float = clampf(it.t / 0.4, 0.0, 1.0)
		if it.has("life"): a *= clampf((it.life - it.t) / 0.5, 0.0, 1.0)
		match it.k:
			"lantern":
				var s: Dictionary = g.A.fx["env-lantern"]
				var lit: bool = it.has("lit")
				if lit: a *= clampf((k.lit - it.lit) / 0.5, 0.0, 1.0)
				var y: float = it.y + sin(g.time * 1.8 + it.id) * 1.5
				D.fx_frame(c, s, 1 + int(g.time * 10.0) % (s.n - 1) if lit else 0, it.x, y, 1.0, Color(1, 1, 1, a))
				if lit: D.light(g, Vector2(it.x, y), 40.0, Color("ff9a4a"), 0.5 * a)
				else: D.ring(c, Vector2(it.x, y), k.touch, Color("ffb070"), 0.28 * a, 0.0, TAU, 1.0)
			"ring":
				var s2: Dictionary = g.A.fx["env-ring"]
				D.fx_frame(c, s2, D.loop_frame(g, s2), it.x, it.y, 1.0, Color(1, 1, 1, a))
				D.light(g, Vector2(it.x, it.y), 30.0, Color("b48aff"), 0.35 * a)
			"spot": _spot(c, g, it, k, a)
			"bubble":
				var s3: Dictionary = g.A.fx["lyrap-bubble"]
				D.fx_frame(c, s3, D.loop_frame(g, s3, it.id * 5), it.x, it.y, 0.72, Color(1, 1, 1, a))
			"draft":
				var on: bool = it.t > k.warn
				var s4: Dictionary = g.A.fx["strip-draft"]
				D.strip(c, s4, Vector2(it.x, g.H), -PI / 2.0, g.H, k.w, g.time * (120.0 if on else 60.0), Color(1, 1, 1, a * (0.95 if on else 0.32 + 0.14 * sin(it.t * 12.0))))
				var gr: Dictionary = g.A.fx["elisep-gear"]
				for sd in [-1.0, 1.0]: D.fx_rot(c, gr, 0, g.time * 2.2 * sd * (1.0 if on else 0.3), it.x + sd * (k.w / 2.0 - 4.0), g.H - 8.0, Color(1, 1, 1, a), 0.8)
			"soul":
				var s5: Dictionary = g.A.fx["env-soul"]
				var bl: float = 1.0 if it.life - it.t > 2.0 else 0.6 + 0.4 * sin(it.t * 14.0)
				D.fx_frame(c, s5, D.loop_frame(g, s5, it.id * 3), it.x, it.y, 1.0, Color(1, 1, 1, a * bl))
			"veil":
				var s6: Dictionary = g.A.fx["strip-veil"]
				D.strip(c, s6, Vector2(0, it.y), 0.0, g.W, k.h, g.time * 14.0, Color(1, 1, 1, 0.62 * a))
				D.strip(c, s6, Vector2(0, it.y + 4.0), 0.0, g.W, k.h * 0.8, -g.time * 9.0 + 60.0, Color(0.8, 0.9, 1.0, 0.34 * a))
				D.halo(g, Vector2(0, it.y), 0.0, g.W, k.h * 1.2, Color("3ad8b0"), 0.16 * a)
			"vent": if it.t < k.warn: D.light(g, Vector2(it.x, g.H - 2.0), 26.0 + 20.0 * it.t / k.warn, Color("ff6a1e"), 0.7)
			"shelf":
				it.hit = maxf(0.0, it.get("hit", 0.0) - g.dt)
				var dmg: float = 1.0 - it.n / float(k.n)
				var s7: Dictionary = g.A.fx["env-shelf"]
				D.fx_frame(c, s7, clampi(int(dmg * s7.n), 0, s7.n - 1), it.x + (sin(g.time * 90.0) if it.hit > 0.0 else 0.0), it.y + sin(g.time * 1.4 + it.id) * 1.5, 1.0, Color(1.4, 1.4, 1.4, a) if it.hit > 0.0 else Color(1, 1, 1, a))

## 탐조등: 위에서 내려오는 빛기둥과 바닥의 원. 붙잡히면 붉게 바뀌고 테가 조여든다
static func _spot(c: CanvasItem, g, it: Dictionary, k: Dictionary, a: float) -> void:
	var lock: bool = it.lock >= 0.0
	var fired: bool = lock and it.lock >= k.aim
	var col := Color("ff5a6a") if lock and not fired else Color("bfe8ff")
	var q := Vector2(it.x, it.y)
	var m: float = a * (0.45 if fired else 1.0)
	D.cone(g, Vector2(_spot_src(g, it), -10.0), q, 3.0, k.r * 0.9, col, 0.30 * m)
	c.draw_circle(q, k.r, Color(col, 0.10 * m))
	D.ring(c, q, k.r, col, (0.75 + 0.25 * sin(g.time * 8.0)) * m)
	for i in 4: D.ring(c, q, k.r + 4.0, col, 0.7 * m, g.time * 0.8 + i * TAU / 4.0 - 0.25, g.time * 0.8 + i * TAU / 4.0 + 0.25, 2.0)
	if lock and not fired: D.ring(c, q, lerpf(k.r, 5.0, it.lock / k.aim), Color("ffd0c8"), 1.0, 0.0, TAU, 1.5)
	elif it.see > 0.0: D.ring(c, q, k.r - 4.0, Color("ff8a6a"), 1.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(it.see / k.see, 0.0, 1.0), 2.0)

## 기체 위: 물거품, 빨라진 기운 / 화면 전체: 옆바람
static func draw_over(c: CanvasItem, g) -> void:
	for p in g.players:
		if p.gone or g.dead: continue
		if p.bub:
			var s: Dictionary = g.A.fx["lyrap-bubble"]
			D.fx_frame(c, s, D.loop_frame(g, s), p.x, p.y, 1.45, Color(1, 1, 1, 0.75))
		if p.env_fast > 0.0:
			var u: float = p.env_fast / C.ENV.fantasy.time
			D.ring(c, Vector2(p.x, p.y), 21.0, Color("c8a0ff"), 0.9, -PI / 2.0, -PI / 2.0 + TAU * u, 1.5)
	if g.env.get("id", "") != "desert" or not g.env.on: return
	var k: Dictionary = C.ENV.desert
	for it in g.env.items:
		if it.k != "wind": continue
		var sd: float = it.s
		if it.t < k.warn:   # 알림: 바람이 불어올 쪽 가장자리에서 화살 모양 결이 흐른다
			var a: float = 0.35 + 0.5 * it.t / k.warn
			for i in 9:
				var y: float = 40.0 + i * 50.0
				for j in 3:
					var x: float = (0.0 if sd > 0.0 else g.W) + sd * (8.0 + j * 11.0 + fmod(it.t * 40.0, 11.0))
					var q := Vector2(x, y)
					var cc := Color(1.0, 0.85, 0.5, a * (1.0 - j * 0.28))
					c.draw_polyline(PackedVector2Array([q + Vector2(-5.0 * sd, -6.0), q, q + Vector2(-5.0 * sd, 6.0)]), cc, 1.5, true)
		else:
			var w: float = absf(g.env_wind) / k.push
			for i in 46:
				var sp: float = 230.0 + (i * 37 % 120)
				var x2: float = fposmod(i * 53.0 + sd * g.time * sp, g.W + 60.0) - 30.0
				var y2: float = fposmod(i * 97.0 + sin(g.time * 1.3 + i) * 10.0, g.H)
				var ln: float = 14.0 + (i % 4) * 8.0
				D.streak(c, Vector2(x2 - sd * ln, y2), Vector2(x2, y2 + 1.0), Color(1.0, 0.85, 0.55), (0.22 + (i % 3) * 0.14) * w, 1.2)
