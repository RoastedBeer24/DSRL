# 구역 환경 기믹: 웨이브와 보스전(중간보스 포함)에 구역마다 하나씩, 움직임에 변화를 주는 것이 나온다.
# 보스전에서는 간격이 길고 보스에 맞게 조금 다르다(cfg.gd ENV_BOSS). 등장·페이즈 전환·쓰러짐 동안은 멈추고, 보스 패턴과 겹치는 페이즈는 쉰다(REST).
# 보스 러시·연습·/tb 에서는 보스전 기믹만 나온다. 도감 미리보기(g.no_env)에는 없다. 최종·히든 구역은 보스전뿐이라 저마다 제 기믹이 있다.
# 수치는 cfg.gd 의 ENV (모두 임시값). 상태는 g.env = { id 기믹, k 수치, t, next, on, boss, items, n, ht 안내가 뜬 뒤 흐른 시간 }.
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
#   forest 포자 주머니 쏘면 터져 둘레의 적이 느려진다. 보스전에서는 탄이 느려지는 안개가 남는다
#   rift 틈새 문 (니힐)  한쪽으로 들어가면 맞은편으로 나온다. 니힐이 차원을 열면 그 차원의 기믹으로 바뀐다
#   rift_youkai 흑백 등롱 지나가면 둘레에서 등롱과 같은 색의 탄이 사라진다
#   rift_scifi 정지 구역  켜지면 안에 든 탄이 잠깐 멈춘다
#   rift_dragon 삼킨 자리 적 탄을 삼키지만 기체도 끌린다
#   rift_forest 예지 깃털 주우면 잠깐 탄이 갈 길이 보인다
#   high_shelf 우러르는 자리 서 있으면 버스트가 차지만 겨눈 탄이 온다
#   desire_sky 감로 방울  받으면 버스트가 차지만 그 자리에 곧 가시가 터진다
#   wakamo_garden 지지 않는 꽃 지나가면 피어나 탄을 막는다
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
	"rift": ["틈새 문", "들어가면 맞은편으로 나온다"],
	"rift_youkai": ["흑백 등롱", "지나가면 같은 색 탄을 지운다"],
	"rift_scifi": ["정지 구역", "안에 든 탄이 잠깐 멈춘다"],
	"rift_dragon": ["삼킨 자리", "탄을 삼키지만 기체도 끌린다"],
	"rift_forest": ["예지 깃털", "주우면 탄이 갈 길이 보인다"],
	"high_shelf": ["우러르는 자리", "버스트가 차지만 탄이 겨눈다"],
	"desire_sky": ["감로 방울", "버스트가 차지만 가시가 터진다"],
	"wakamo_garden": ["지지 않는 꽃", "지나가면 피어나 탄을 막는다"],
}
# 보스전에서 글이 다른 것
const TEXT_BOSS := {
	"underworld": ["떠도는 혼", "보스를 때리면 나온다. 주우면 버스트가 찬다"],
	"forest": ["포자 주머니", "쏘아 터뜨리면 안개가 탄을 늦춘다"],
	"dragon": ["용암 분출", "솟는 자리를 피하자"],
}
const HAZARD := ["scifi", "desert", "dragon"]
# 보스 패턴이 같은 일을 하거나 피할 자리가 없어 기믹이 쉬는 페이즈 {보스 id: [페이즈]}. 모래 폭풍·일식·차오르는 용암은 정의(sand·dark·lava)를 보고 쉰다
const REST := {"sandspirit": [1], "kriemhild": [2]}

## 지금 기믹 안내 [글, 색, 진하기]. 구역 입장, 웨이브 첫머리, 보스전에서 기믹이 처음 켜질 때 (hud.gd)
static func hint(g) -> Array:
	var id: String = g.env.get("id", "")
	if not TEXT.has(id): return []
	var a := 0.0
	if g.phase == "intro":
		if g.is_final or g.rush or g.test_tb or not C.ENV.has(g.world.id): return []
		a = clampf(g.pt / 0.3, 0.0, 1.0)
	elif g.env.on: a = clampf((4.5 - g.env.ht) / 0.6, 0.0, 1.0)
	if a <= 0.0: return []
	var tx: Array = TEXT_BOSS.get(id, TEXT[id]) if g.env.boss else TEXT[id]
	return ["%s · %s" % tx, Color("ffb07a") if HAZARD.has(id) else Color("a8f0d8"), a]

static func enter(g) -> void:
	var id: String = g.world.id if g.world else ""
	g.env = {"id": id, "k": C.ENV.get(id, {}), "t": 0.0, "next": 0.0, "on": false, "boss": false, "items": [], "n": 0, "ht": 0.0, "seen": ""}
	g.env_wind = 0.0
	g.env_slow = []
	g.env_pull = []
	for p in g.players: _drop_buffs(p)

## 지금 나와야 할 기믹의 id (없으면 빈 문자열). 보스 상태·페이즈·열린 차원으로만 정하므로 게스트도 같은 답을 낸다
static func _want(g) -> String:
	if g.no_env or g.ended != "" or g.dead or g.world == null: return ""
	var b = g.boss
	if b == null:
		if g.phase != "waves" or g.is_final or g.rush or g.test_tb: return ""
		return g.world.id if C.ENV.has(g.world.id) else ""
	if b.state != "fight": return ""
	var id: String = g.world.id
	if id == "rift": id = g.dim_id if TEXT.has(g.dim_id) and C.ENV_BOSS.has(g.dim_id) and not g.dim_id.contains("_") else "rift"   # 니힐: 연 차원의 기믹, 없으면 틈새 문
	if not C.ENV.has(id): return ""
	if REST.get(b.def.id, []).has(b.phase): return ""
	if id == "desert" and (b.def.get("sand", []).has(b.phase) or b.def.get("dark", []).has(b.phase)): return ""
	if id == "dragon" and b.def.get("lava", []).has(b.phase): return ""
	return id

static func _drop_buffs(p) -> void:
	p.bub = false
	if p.env_fast > 0.0:
		p.env_fast = 0.0
		p.mods.rate /= C.ENV.fantasy.rate

static func update(g) -> void:
	var en: Dictionary = g.env
	if not en.has("k"):   # 구역 입장 없이 시작한 판 (연습·/tb·시험)
		enter(g)
		en = g.env
	g.env_wind = 0.0
	g.env_pull = []
	var w := _want(g)
	var bs: bool = g.boss != null
	if en.on and (w != en.id or bs != en.boss): _off(g)
	if w == "": return
	if not en.on:
		en.on = true
		en.id = w
		en.boss = bs
		en.k = C.ENV[w].duplicate()
		if bs: en.k.merge(C.ENV_BOSS.get(w, {}), true)
		en.next = en.k.first
		en.bhp = g.boss.hp if bs else 0.0
		var sn: String = w + (g.boss.def.id if bs else "")   # 같은 보스의 같은 기믹은 한 번만 알린다
		if en.seen != sn: en.ht = 0.0
		en.seen = sn
	if g.frozen: return
	var k: Dictionary = en.k
	en.t += g.dt
	en.ht += g.dt
	en.sight = maxf(0.0, en.get("sight", 0.0) - g.dt)
	if g.auth:
		en.next -= g.dt
		if en.next <= 0.0:
			en.next = k.every
			_make(g, en.id, k)
		if bs and w == "underworld":   # 보스에게 피해를 줄 때마다 혼이 떠오른다
			for i in 3:
				if en.bhp - g.boss.hp < g.boss.mx * k.part: break
				en.bhp -= g.boss.mx * k.part
				_new(g, {"k": "soul", "x": clampf(g.boss.x + (g.rng.randf() - 0.5) * 90.0, 20.0, g.W - 20.0), "y": g.boss.y + 26.0, "vy": k.sp, "life": k.life})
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

## 웨이브가 끝났거나 보스가 싸움을 멈췄다: 남은 물건을 거둔다 (양쪽에서 각자)
static func _off(g) -> void:
	g.env.on = false
	g.env.items = []
	g.env.sight = 0.0
	g.env_slow = []
	g.env_pull = []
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
			g.beam(x, g.H, -PI / 2.0, {"deny": "wind", "pa": -PI / 2.0, "push": k.push, "warn": k.warn, "life": k.life, "width": k.w, "near": k.get("top", 0.0), "style": "x-env-draft", "noflash": true})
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
		"rift":
			var y1: float = 250.0 + g.rng.randf() * 150.0
			_new(g, {"k": "gate", "x": 26.0, "y": y1, "x2": W - 26.0, "y2": 650.0 - y1, "life": k.life})
		"rift_youkai":   # 지금 맞는 쪽(반대 빛깔)의 등롱이 더 자주 나온다
			var pol: int = -g.polar if g.polar != 0 and g.rng.randf() < 0.7 else (1 if g.rng.randf() < 0.5 else -1)
			_new(g, {"k": "ylantern", "pol": pol, "x": _free_x(g, 34.0, W - 34.0), "y": 170.0 + g.rng.randf() * 60.0, "vy": k.sp})
		"rift_scifi": _new(g, {"k": "stasis", "x": k.w / 2.0 + 6.0 + g.rng.randf() * (W - k.w - 12.0), "y": 250.0 + g.rng.randf() * 110.0, "life": k.warn + k.hold + 0.3})
		"rift_dragon": _new(g, {"k": "maw", "x": 50.0 + g.rng.randf() * (W - 100.0), "y": 230.0 + g.rng.randf() * 110.0, "life": k.life})
		"rift_forest": _new(g, {"k": "plume", "x": _free_x(g, 34.0, W - 34.0), "y": 120.0, "vy": k.sp})
		"high_shelf": _new(g, {"k": "dais", "x": 44.0 + g.rng.randf() * (W - 88.0), "y": 320.0 + g.rng.randf() * 80.0, "life": k.life, "st": 0.0})
		"desire_sky": _new(g, {"k": "dew", "x": _free_x(g, 34.0, W - 34.0), "y": 130.0, "vy": k.sp})
		"wakamo_garden": _new(g, {"k": "bud", "x": _free_x(g, 40.0, W - 40.0), "y": 250.0 + g.rng.randf() * 110.0, "life": k.life})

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
				var busy: bool = g.env.boss and g.beams.any(func(b): return not b.dead and b.deny == "")   # 보스가 광선을 겨누거나 쏘는 동안은 쉰다
				it.see = maxf(0.0, it.see + (g.dt if not busy and _near(g, it, k.r - 3.0) != null else -g.dt * 1.5))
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

		"gate":
			var p4 = g.me
			var q := Vector2(p4.x, p4.y)
			var g1 := Vector2(it.x, it.y)
			var g2 := Vector2(it.x2, it.y2)
			var dn: float = minf(q.distance_to(g1), q.distance_to(g2))
			if dn > k.touch + 8.0: it.used = false   # 나온 문에서 한 번 벗어나야 다시 들어갈 수 있다
			elif dn < k.touch and it.t > 0.6 and it.life - it.t > 0.4 and not it.get("used", false) and p4.dash_t <= 0.0 and not p4.gone:
				it.used = true
				var to: Vector2 = g2 if q.distance_to(g1) < q.distance_to(g2) else g1
				g.add_fx("efx-rift-bloom", q.x, q.y)
				p4.x = to.x; p4.y = to.y
				p4.trail.clear()
				p4.inv = maxf(p4.inv, k.inv)
				g.add_fx("efx-rift-bloom", to.x, to.y)
				g.sfx("dash", 0.05, 0.6)
		"ylantern":
			if it.has("lit"):
				it.lit += g.dt
				if it.lit > k.lit: it.dead = true
			else:
				if it.y > g.H + 20.0: it.dead = true
				if g.auth and it.t > 0.4 and _near(g, it, k.touch) != null:
					_ev(g, it, "ylit")
					for b in g.bul:
						if not b.dead and b.pol == it.pol and Vector2(b.x - it.x, b.y - it.y).length() < k.r: g.clear_bullet(b, -2)
		"stasis": if it.t > k.warn and it.t < k.warn + k.hold: g.env_slow.append([Rect2(it.x - k.w / 2.0, it.y - k.h / 2.0, k.w, k.h), 0.0])
		"maw":
			if it.t > 0.5 and it.life - it.t > 0.4:
				g.env_pull.append([Vector2(it.x, it.y), k.pr, k.pull])
				if g.auth:
					for b in g.bul:
						if not b.dead and b.t >= b.ghost and Vector2(b.x - it.x, b.y - it.y).length() < k.r + b.b.r: g.clear_bullet(b, -2)
		"plume":
			it.x += sin(it.t * 1.7 + it.id) * 26.0 * g.dt
			if it.y > g.H + 16.0: it.dead = true
			if g.auth and it.t > 0.4 and _near(g, it, k.touch) != null: _ev(g, it, "sight")
		"dais":
			if it.t < 0.5 or it.life - it.t < 0.3: return
			var on := false
			for p5 in g.players:
				if p5.gone or Vector2(p5.x - it.x, (p5.y - it.y) / 0.7).length() > k.r: continue
				on = true
				if g.auth: g.gain(p5, k.gauge * g.dt)
			it.on = on
			if not g.auth: return
			it.st = it.st + g.dt if on else maxf(0.0, it.st - g.dt * 0.5)
			if it.st >= k.shot and g.boss:
				it.st = 0.0
				var a2 := atan2(it.y - g.boss.y, it.x - g.boss.x)
				for i in int(k.n): g.shoot(g.boss.x, g.boss.y, a2 + (i - (k.n - 1) / 2.0) * k.spread, k.sp, "star:gold")
				g.sfx("shot", 0.1, 0.4, true)
		"dew":
			it.x += sin(it.t * 1.4 + it.id) * 18.0 * g.dt
			if it.y > g.H + 16.0: it.dead = true
			if g.auth and it.t > 0.4:
				var p6 = _near(g, it, k.touch)
				if p6:
					_ev(g, it, "dew", p6.idx)
					_new(g, {"k": "thorn", "x": it.x, "y": it.y, "life": k.wait + 0.1})
		"thorn":
			if it.t >= k.wait and not it.get("shot", false):
				it.shot = true
				g._efx_local("ps-black-bloom", it.x, it.y, {"sc": 1.2})
				if g.auth:
					for i in int(k.n): g.shoot(it.x, it.y, (i + 0.5) * TAU / k.n, k.tsp, "psthorn:dark")
		"bud":
			if not it.has("lit"):
				if g.auth and it.t > 0.5 and _near(g, it, k.touch) != null: _ev(g, it, "bloom")
				return
			it.lit += g.dt
			if g.auth and it.lit > 0.15:
				for b in g.bul:
					if not b.dead and b.t >= b.ghost and Vector2(b.x - it.x, b.y - it.y).length() < k.r + b.b.r: g.clear_bullet(b, -2)
		"mist": if it.t > 0.3: g.env_slow.append([Rect2(it.x - k.mist_r * 0.85, it.y - k.mist_r * 0.85, k.mist_r * 1.7, k.mist_r * 1.7), k.mist_slow])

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
		g.emit("bub", q)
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
	var k: Dictionary = g.env.k
	match op:
		"ylit":
			it.lit = 0.0
			it.vy = 0.0
			g._efx_local("efx-youkai-foxfire-ring", it.x, it.y, {"sc": k.r / 48.0, "col": "ffffff" if it.pol > 0 else "8a5ae0"})
			g.sfx("ready", 0.1, 0.5)
		"sight":
			it.dead = true
			g.env.sight = k.time
			g._efx_local("vedr-eye-gold", it.x, it.y, {"sc": 0.7})
			g.sfx("powerup", 0.1, 0.5)
		"dew":
			it.dead = true
			var p7 = g.players[int(d)]
			g.add_fx("ps-nectar", p7.x, p7.y - 6.0)
			g.sfx("select", 0.06, 0.6)
			if g.auth: g.gain(p7, k.gauge)
		"bloom":
			it.lit = 0.0
			it.life = it.t + k.time
			g._efx_local("wk-bloom", it.x, it.y, {"sc": 1.6})
			g.sfx("ready", 0.1, 0.5)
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
	var k: Dictionary = g.env.k
	if g.rng.randf() < k.chance and e.y > 0.0: _new(g, {"k": "soul", "x": clampf(e.x, 12.0, g.W - 12.0), "y": e.y, "vy": k.sp, "life": k.life})

## 쏘아 맞히는 물건이 깨졌다 (호스트)
static func broke(g, e, owner: int) -> void:
	if e.key == "envpod":
		var k: Dictionary = C.ENV.forest.merged(C.ENV_BOSS.forest, true)
		g.efx("efx-pop-green", e.x, e.y, {"sc": 1.8, "a": 1.0})
		for i in 5: g.efx("efx-forest-spore", e.x + cos(i * TAU / 5.0) * 34.0, e.y + sin(i * TAU / 5.0) * 34.0, {"sc": 1.4, "a": 1.0})
		g.sfx("pop", 0.05, 0.9, true)
		if g.env.boss and g.env.on: _new(g, {"k": "mist", "x": e.x, "y": e.y, "life": k.mist_t})
		for f in g.foes:
			if f.dead or f.boss or f.def.get("env", false) or Vector2(f.x - e.x, f.y - e.y).length() > k.r: continue
			g.slow(f, k.time, k.slow)
			g.hurt(f, k.dmg * (1.0 + g.zone * C.ZONE_HP_SCALE), owner)
		return
	var kd: Dictionary = g.env.k if g.env.on and g.env.id == "dokkaebi" else C.ENV.dokkaebi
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
	var k: Dictionary = g.env.k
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
				if g.env.boss: D.halo(g, Vector2(it.x - k.w / 2.0, it.y), 0.0, k.w, k.h * 1.9, Color("4ad8ff"), 0.45 * a)   # 보스의 책(붉은 기운)과 헷갈리지 않게 푸른 빛
				var dmg: float = 1.0 - it.n / float(k.n)
				var s7: Dictionary = g.A.fx["env-shelf"]
				D.fx_frame(c, s7, clampi(int(dmg * s7.n), 0, s7.n - 1), it.x + (sin(g.time * 90.0) if it.hit > 0.0 else 0.0), it.y + sin(g.time * 1.4 + it.id) * 1.5, 1.0, Color(1.4, 1.4, 1.4, a) if it.hit > 0.0 else Color(1, 1, 1, a))

			"gate":
				var s8: Dictionary = g.A.fx["env-gate"]
				var op: float = clampf(it.t / 0.6, 0.0, 1.0) * clampf((it.life - it.t) / 0.5, 0.0, 1.0)
				for q in [Vector2(it.x, it.y), Vector2(it.x2, it.y2)]:
					D.light(g, q, 34.0, Color("9a5aff"), 0.6 * op)
					D.fx_frame(c, s8, D.loop_frame(g, s8), q.x, q.y, 1.0, Color(1, 1, 1, op * (0.5 if it.get("used", false) else 1.0)))
			"ylantern":
				var s9: Dictionary = g.A.fx["env-lantern-white" if it.pol > 0 else "env-lantern-dark"]
				var lt: bool = it.has("lit")
				var yc := Color("f4f8ff") if it.pol > 0 else Color("a06aff")
				if lt: a *= clampf((k.lit - it.lit) / 0.5, 0.0, 1.0)
				var yy: float = it.y + sin(g.time * 1.8 + it.id) * 1.5
				D.light(g, Vector2(it.x, yy), 34.0, yc, (0.7 if lt else 0.32) * a)
				D.fx_frame(c, s9, 1 + int(g.time * 10.0) % (s9.n - 1), it.x, yy, 1.0, Color(1, 1, 1, a))
				if lt: D.ring(c, Vector2(it.x, yy), k.r * clampf(it.lit / 0.3, 0.0, 1.0), yc, 0.8 * a, 0.0, TAU, 1.5)
				else: D.ring(c, Vector2(it.x, yy), k.touch, yc, 0.45 * a, 0.0, TAU, 1.0)
			"stasis":
				var s10: Dictionary = g.A.fx["env-stasis"]
				var hot: bool = it.t > k.warn and it.t < k.warn + k.hold
				D.fx_frame(c, s10, D.loop_frame(g, s10), it.x, it.y, 1.0, Color(1, 1, 1, a * (1.0 if hot else 0.35 + 0.25 * sin(it.t * 16.0))))
				if hot: c.draw_rect(Rect2(it.x - k.w / 2.0, it.y + k.h / 2.0 + 2.0, k.w * (1.0 - (it.t - k.warn) / k.hold), 2.0), Color(0.54, 0.94, 1.0, 0.9 * a))
			"maw":
				var s11: Dictionary = g.A.fx["env-maw"]
				D.light(g, Vector2(it.x, it.y), 46.0, Color("7a3ae0"), 0.5 * a)
				D.ring(c, Vector2(it.x, it.y), k.pr, Color("9a5af0"), 0.35 * a, 0.0, TAU, 1.0)
				D.fx_frame(c, s11, D.loop_frame(g, s11), it.x, it.y, 0.6 + 0.4 * a, Color(1, 1, 1, a))
			"plume":
				var s12: Dictionary = g.A.fx["env-plume"]
				D.light(g, Vector2(it.x, it.y), 24.0, Color("ffd870"), 0.45 * a)
				D.fx_frame(c, s12, D.loop_frame(g, s12, it.id * 4), it.x, it.y, 1.0, Color(1, 1, 1, a))
			"dais":
				var s13: Dictionary = g.A.fx["env-dais"]
				var used: bool = it.get("on", false)
				if used: D.light(g, Vector2(it.x, it.y), 44.0, Color("ffd870"), 0.55 * a)
				D.fx_frame(c, s13, D.loop_frame(g, s13), it.x, it.y, 1.0, Color(1, 1, 1, a * (1.0 if used else 0.8)))
			"dew":
				var s14: Dictionary = g.A.fx["env-dew"]
				D.light(g, Vector2(it.x, it.y), 24.0, Color("ffc040"), 0.5 * a)
				D.fx_frame(c, s14, D.loop_frame(g, s14), it.x, it.y, 1.0, Color(1, 1, 1, a))
			"thorn":
				var u: float = clampf(it.t / k.wait, 0.0, 1.0)
				if u < 1.0:
					c.draw_circle(Vector2(it.x, it.y), 15.0, Color(0.55, 0.05, 0.2, 0.16 + 0.2 * u))
					D.ring(c, Vector2(it.x, it.y), 15.0, Color("ff4a7a"), 0.7, 0.0, TAU, 1.2)
					D.ring(c, Vector2(it.x, it.y), lerpf(34.0, 15.0, u), Color("ffb0c8"), 0.4 + 0.6 * u, 0.0, TAU, 1.5)
			"bud":
				var s15: Dictionary = g.A.fx["env-bud"]
				var op2: bool = it.has("lit")
				if op2: D.light(g, Vector2(it.x, it.y), 40.0, Color("ff9ac8"), 0.45 * a)
				else: D.ring(c, Vector2(it.x, it.y), k.touch, Color("ffb8d4"), 0.4 * a, 0.0, TAU, 1.0)
				D.fx_frame(c, s15, 1 + int(it.lit * 10.0) % (s15.n - 1) if op2 else 0, it.x, it.y, (0.4 + 0.6 * clampf(it.lit / 0.2, 0.0, 1.0)) if op2 else 1.0, Color(1, 1, 1, a * (0.92 if op2 else 1.0)))
			"mist":
				var s16: Dictionary = g.A.fx["env-mist"]
				D.fx_frame(c, s16, D.loop_frame(g, s16, it.id * 3), it.x, it.y, k.mist_r / 41.0, Color(1, 1, 1, a))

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
	if g.env.get("sight", 0.0) > 0.0: _sight(c, g)
	if g.env.get("id", "") != "desert" or not g.env.on: return
	var k: Dictionary = g.env.k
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

## 예지: 적 탄이 곧 지나갈 길. 지금 방향·빠르기로 이은 선이라 도중에 꺾이는 탄은 꺾이기 전까지만 맞다
static func _sight(c: CanvasItem, g) -> void:
	var a: float = clampf(g.env.sight / 0.5, 0.0, 1.0) * clampf((g.env.k.time - g.env.sight) / 0.3, 0.0, 1.0)
	var ln := PackedVector2Array()
	for b in g.bul:
		if b.dead or b.sp < 4.0: continue
		var q := Vector2(b.x, b.y)
		ln.append(q)
		ln.append(q + (Vector2.from_angle(b.ang) * b.sp + Vector2(b.wx, 0.0)) * g.env.k.ahead)
	if ln.size() > 1: c.draw_multiline(ln, Color(1.0, 0.88, 0.5, 0.42 * a), 1.0)
	c.draw_rect(Rect2(0, 0, g.W, g.H), Color(1.0, 0.85, 0.5, 0.05 * a))
