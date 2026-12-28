# 구역 환경 기믹: 구역마다 이득이 되는 것 하나와 손해가 되는 것 하나가 웨이브와 보스전(중간보스 포함)에 번갈아 나온다(SIDE).
# 웨이브는 이득·손해·이득·손해, 보스전은 이득·손해·이득의 되풀이라 손해가 더 드물다. 손해는 늘 먼저 알리고, 피할 자리가 있고, 거꾸로 써먹을 길이 하나씩 있다.
# 보스전에서는 간격이 길고 보스에 맞게 조금 다르다(cfg.gd ENV_BOSS). 등장·페이즈 전환·쓰러짐 동안은 멈추고, 보스 패턴과 겹치는 페이즈(REST)나 보스가 광선을 쏘는 동안에는 손해만 쉰다.
# 보스 러시·연습·/tb 에서는 보스전 기믹만 나온다. 도감 미리보기(g.no_env)에는 없다. 최종·히든 구역은 보스전뿐이라 저마다 제 기믹 하나가 있다.
# 수치는 cfg.gd 의 ENV (모두 임시값). 상태는 g.env = { id 구역, ks {기믹: 수치}, t, next 다음 것까지, turn 몇 번째, on, boss, items, n, seen 이미 알린 것, tip 알리는 중인 기믹, ht 알린 뒤 흐른 시간 }.
# 물건(it)은 k 모양, g 기믹, z 구역, id 번호를 지닌다.
# 코옵: 호스트가 물건을 내고(put → "vs") 닿음·깨짐을 정한다(apply → "ve"). 물건의 움직임, 바람, 탄·기체가 느려지는 자리는 양쪽이 각자 똑같이 계산한다.
#
#   구역        이득                                       손해 (→ 거꾸로 써먹기)
#   youkai     youkai 등롱: 둘레의 탄을 한 번 지운다          web 거미줄: 걸리면 느려진다 → 대시로 끊는다. 일반 적도 걸린다
#   fantasy    fantasy 마법 고리: 공격이 빨라진다             rune 폭주 마법진: 여섯 갈래로 터진다 → 먼저 지나가면 꺼지고 버스트가 찬다
#   scifi      pad 충전 발판: 대시가 바로 차고 빨리 찬다        scifi 탐조등: 머물면 겨눠 쏜다 → 끌고 다니다 벗어난다
#   temple     temple 물거품: 탄 하나를 대신 맞는다           tide 밀물: 아래쪽에서 느려진다 → 적 탄도 느려진다
#   clockwork  clockwork 상승 기류: 위로 밀리고 탄이 느려진다  cog 구르는 톱니: 닿으면 맞는다 → 적 탄을 막고 적도 치인다
#   underworld underworld 떠도는 혼: 주우면 버스트가 찬다      wraith 매달리는 원혼: 버스트가 샌다 → 대시로 떼면 덤까지 돌려받는다
#   desert     mirage 신기루: 가짜 기체가 겨눈 탄을 끈다       desert 옆바람: 옆으로 밀린다 → 탄도 밀린다
#   dokkaebi   dokkaebi 복주머니: 쏘면 보상                 cracker 폭죽 상자: 심지가 타면 터진다 → 먼저 쏘면 적이 다친다
#   aurora     aurora 오로라 장막: 적 탄이 느려진다           ice 얼음길: 미끄러진다 → 이동이 빨라진다
#   dragon     updraft 용의 숨길: 안에서는 공격이 세진다       dragon 용암 분출: 닿으면 맞는다 → 적도 다친다
#   library    library 책장: 적 탄을 막아 준다              tome 펼쳐진 금서: 가까우면 글자 탄 → 대시로 덮으면 글자가 사라진다
#   forest     forest 포자 주머니: 쏘면 적이 느려진다          briar 가시덩굴: 양옆을 좁힌다 → 꽃을 쏘면 물러난다. 적 탄을 막는다
#
#   rift 틈새 문 (니힐)  한쪽으로 들어가면 맞은편으로 나온다. 니힐이 차원을 열면 그 차원의 짝으로 바뀐다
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
	"envcrate": {"fx": "env-crate", "hp": 110.0, "r": 13.0, "score": 0, "env": true, "nocontact": true},
	"envbriar": {"fx": "env-briar", "hp": 30.0, "r": 13.0, "score": 0, "env": true, "nocontact": true, "nohome": true},
}
# 구역마다 [이득, 손해]
const SIDE := {
	"youkai": ["youkai", "web"], "fantasy": ["fantasy", "rune"], "scifi": ["pad", "scifi"], "temple": ["temple", "tide"],
	"clockwork": ["clockwork", "cog"], "underworld": ["underworld", "wraith"], "desert": ["mirage", "desert"], "dokkaebi": ["dokkaebi", "cracker"],
	"aurora": ["aurora", "ice"], "dragon": ["updraft", "dragon"], "library": ["library", "tome"], "forest": ["forest", "briar"],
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
	"web": ["거미줄", "걸리면 느려진다. 대시로 끊자"],
	"rune": ["폭주 마법진", "지나가면 꺼진다. 두면 터진다"],
	"pad": ["충전 발판", "잠깐 서 있으면 대시가 빨리 찬다"],
	"tide": ["밀물", "아래쪽이 잠겨 기체도 탄도 느려진다"],
	"cog": ["구르는 톱니", "닿으면 다친다. 적 탄은 막아 준다"],
	"wraith": ["매달리는 원혼", "버스트가 샌다. 대시로 떼자"],
	"mirage": ["신기루", "가짜 기체가 겨눈 탄을 끌어간다"],
	"cracker": ["폭죽 상자", "심지가 타기 전에 쏘면 적이 다친다"],
	"ice": ["얼음길", "빨라지지만 미끄러진다"],
	"updraft": ["용의 숨길", "안에 있으면 공격이 세진다"],
	"tome": ["펼쳐진 금서", "가까우면 글자 탄. 대시로 덮자"],
	"briar": ["가시덩굴", "양옆을 좁힌다. 꽃을 쏘면 물러난다"],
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
const HAZARD := ["web", "rune", "scifi", "tide", "cog", "wraith", "desert", "cracker", "ice", "dragon", "tome", "briar"]
# 보스 패턴이 같은 일을 하거나 피할 자리가 없어 손해 기믹이 쉬는 페이즈 {보스 id: [페이즈]}. 모래 폭풍·일식·차오르는 용암은 정의(sand·dark·lava)를 보고 쉰다
const REST := {"sandspirit": [1], "kriemhild": [2], "tsuzura": [1, 2], "scarlet": [1], "valerie": [1], "sigri": [1], "loki": [2], "silva": [1], "melissa": [2], "astrea": [2]}

const GOOD_COL := Color("a8f0d8")
const HARM_COL := Color("ffb07a")

## 구역의 기믹들 [[이름, 설명, 색], …] (구역 고르기·입장 안내). 이득, 손해 순
static func texts(id: String) -> Array:
	return SIDE.get(id, [id]).filter(func(q): return TEXT.has(q)).map(func(q): return [TEXT[q][0], TEXT[q][1], HARM_COL if HAZARD.has(q) else GOOD_COL])

## 지금 기믹 안내 [[글, 색, 진하기], …]. 구역에 들어설 때 둘 다, 그 뒤로는 저마다 처음 나올 때 한 줄 (hud.gd)
static func hint(g) -> Array:
	if g.phase == "intro":
		if g.is_final or g.rush or g.test_tb or not SIDE.has(g.world.id): return []
		var a: float = clampf(g.pt / 0.3, 0.0, 1.0)
		return texts(g.world.id).map(func(q): return ["%s · %s" % [q[0], q[1]], q[2], a])
	var key: String = g.env.get("tip", "")
	if key == "" or not g.env.on: return []
	var a2: float = clampf((4.5 - g.env.ht) / 0.6, 0.0, 1.0)
	if a2 <= 0.0: return []
	var tx: Array = TEXT_BOSS.get(key, TEXT[key]) if g.env.boss else TEXT[key]
	return [["%s · %s" % tx, HARM_COL if HAZARD.has(key) else GOOD_COL, a2]]

## 이 기믹이 (이 보스에게서) 처음 나왔으면 한 줄로 알린다 (양쪽)
static func _tip(g, key: String) -> void:
	var sn: String = key + (g.boss.def.id if g.env.boss and g.boss else "")
	if g.env.seen.has(sn): return
	g.env.seen[sn] = true
	g.env.tip = key
	g.env.ht = 0.0

static func enter(g) -> void:
	var id: String = g.world.id if g.world else ""
	g.env = {"id": id, "ks": {}, "t": 0.0, "next": 0.0, "turn": 0, "wait": 0.0, "who": "", "on": false, "boss": false, "items": [], "n": 0, "ht": 0.0, "tip": "", "seen": {}}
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
	if id == "rift" and SIDE.has(g.dim_id): id = g.dim_id   # 니힐: 연 차원의 짝, 없으면 틈새 문
	return id if C.ENV.has(id) else ""

## 손해 기믹을 내도 되는 때인가 (호스트). 0 된다, 1 잠깐 미룬다, 2 이 페이즈에는 쉰다
static func _harm(g, id: String) -> int:
	var b = g.boss
	if b == null: return 0
	if REST.get(b.def.id, []).has(b.phase): return 2
	if id == "desert" and (b.def.get("sand", []).has(b.phase) or b.def.get("dark", []).has(b.phase)): return 2
	if id == "dragon" and b.def.get("lava", []).has(b.phase): return 2
	return 1 if g.beams.any(func(q): return not q.dead and q.deny != "wind") else 0

static func _drop_buffs(p) -> void:
	p.bub = false
	p.env_dash = 0.0
	p.env_hot = false
	if p.env_fast > 0.0:
		p.env_fast = 0.0
		p.mods.rate /= C.ENV.fantasy.rate

static func update(g) -> void:
	var en: Dictionary = g.env
	if not en.has("ks"):   # 구역 입장 없이 시작한 판 (연습·/tb·시험)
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
		en.ks = {}
		for q in SIDE.get(w, [w]):
			en.ks[q] = C.ENV[q].duplicate()
			if bs: en.ks[q].merge(C.ENV_BOSS.get(q, {}), true)
		var who: String = w + (g.boss.def.id if bs else "")
		if en.who != who: en.turn = 0   # 새 상대·새 구역이면 이득부터
		en.who = who
		en.wait = 0.0
		en.next = en.ks[_turn_key(en)].first
		en.bhp = g.boss.hp if bs else 0.0
	if g.frozen: return
	en.t += g.dt
	en.ht += g.dt
	en.sight = maxf(0.0, en.get("sight", 0.0) - g.dt)
	if g.auth:
		en.next -= g.dt
		if en.next <= 0.0 and g.duel.is_empty(): _turn(g)   # 보스 맡기에서는 보스를 맡은 사람이 놓는다
		if bs and w == "underworld" and g.duel.is_empty():   # 보스에게 피해를 줄 때마다 혼이 떠오른다
			var k: Dictionary = en.ks.underworld
			for i in 3:
				if en.bhp - g.boss.hp < g.boss.mx * k.part: break
				en.bhp -= g.boss.mx * k.part
				_new(g, {"k": "soul", "x": clampf(g.boss.x + (g.rng.randf() - 0.5) * 90.0, 20.0, g.W - 20.0), "y": g.boss.y + 26.0, "vy": k.sp, "life": k.life}, "underworld")
	g.env_slow = []
	for p in g.players: p.env_hot = false
	for it in en.items:
		it.t += g.dt
		_step(g, it, en.ks[it.g])
	en.items = en.items.filter(func(i): return not i.get("dead", false))
	for p in g.players:
		p.env_dash = maxf(0.0, p.env_dash - g.dt)
		if p.env_fast > 0.0:
			p.env_fast -= g.dt
			if p.env_fast <= 0.0:
				p.env_fast = 0.001
				_drop_buffs(p)

## 이번 차례의 기믹. 웨이브는 이득·손해, 보스전은 이득·손해·이득
static func _turn_key(en: Dictionary) -> String:
	var sd: Array = SIDE.get(en.id, [en.id])
	if sd.size() < 2: return sd[0]
	return sd[1 if en.turn % (3 if en.boss else 2) == 1 else 0]

## 차례가 됐다 (호스트): 하나를 내고 다음 차례를 잡는다
static func _turn(g) -> void:
	var en: Dictionary = g.env
	var key := _turn_key(en)
	if HAZARD.has(key):
		var h := _harm(g, en.id)
		if h == 1 and en.wait < 4.0:   # 보스의 광선이 끝날 때까지 조금 미루고, 너무 길면 건너뛴다
			en.wait += 0.5
			en.next = 0.5
			return
		if h > 0:
			en.turn += 1
			key = _turn_key(en)
	en.wait = 0.0
	en.turn += 1
	en.next = en.ks[key].every
	_make(g, key, en.ks[key])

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
static func _new(g, it: Dictionary, key: String) -> void:
	g.env.n += 1
	it.g = key
	it.id = g.env.n
	it.z = g.env.id
	it.t = 0.0
	g.out.append(["vs", it.duplicate()])
	put(g, it)

static func put(g, it: Dictionary) -> void:
	if not g.env.has("items") or g.env.id != it.z or not g.env.ks.has(it.g): return
	g.env.items.append(it.duplicate())
	_tip(g, it.g)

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

## at 을 주면 그 자리에 낸다 (보스 맡기의 손해 기믹. 자리가 없는 밀물은 그대로, 옆바람은 그쪽으로 분다)
static func _make(g, id: String, k: Dictionary, at = null) -> void:
	var W: float = g.W
	match id:
		"youkai": _new(g, {"k": "lantern", "x": _free_x(g, 34.0, W - 34.0), "y": 150.0 + g.rng.randf() * 50.0, "vy": k.sp}, id)
		"fantasy":
			var s: float = 1.0 if g.rng.randf() < 0.5 else -1.0
			_new(g, {"k": "ring", "x": W / 2.0 - s * (30.0 + g.rng.randf() * 60.0), "y": 270.0 + g.rng.randf() * 100.0, "vx": s * 12.0, "life": k.life}, id)
		"scifi": _new(g, {"k": "spot", "x": at.x if at else W / 2.0, "y": at.y if at else 330.0, "cx": at.x if at else W / 2.0, "cy": at.y if at else 330.0, "rg": 0.42 if at else 1.0, "q": 0.0 if at else g.rng.randf() * 10.0, "st": 0.0, "see": 0.0, "lock": -1.0, "life": k.life}, id)
		"temple": _new(g, {"k": "bubble", "x": _free_x(g, 34.0, W - 34.0), "y": g.H + 16.0, "vy": -k.sp}, id)
		"clockwork":
			var x: float = k.w / 2.0 + 14.0 + g.rng.randf() * (W - k.w - 28.0)
			g.beam(x, g.H, -PI / 2.0, {"deny": "wind", "pa": -PI / 2.0, "push": k.push, "warn": k.warn, "life": k.life, "width": k.w, "near": k.get("top", 0.0), "style": "x-env-draft", "noflash": true})
			_new(g, {"k": "draft", "x": x, "life": k.warn + k.life}, id)
		"desert":
			_new(g, {"k": "wind", "s": 1.0 if (at.x > W / 2.0 if at else g.rng.randf() < 0.5) else -1.0, "life": k.warn + k.blow}, id)
			g.sfx("warn", 0.2, 0.5, true)
		"dokkaebi", "forest":
			var s2: float = 1.0 if g.rng.randf() < 0.5 else -1.0
			var e = g.spawn_enemy("envpouch" if id == "dokkaebi" else "envpod", W / 2.0 - s2 * (W / 2.0 + 16.0), 150.0 + g.rng.randf() * 70.0, "wv", "", false)
			e.v = {"wv": {"m": "line", "x0": e.x, "y0": e.y, "vx": s2 * k.sp, "vy": 0.0, "amp": 10.0, "w": 1.3}}
			g.announce_enemy(e)
			_new(g, {"k": "tip", "life": 0.0}, id)
		"aurora": _new(g, {"k": "veil", "x": W / 2.0, "y": 170.0 + g.rng.randf() * 110.0, "life": k.life}, id)
		"dragon":
			var xs: Array = [clampf(g.players[g.rng.randi() % g.players.size()].x, 26.0, W - 26.0)]
			for i in 12:
				if xs.size() >= 2 + g.zone / 2: break
				var x2: float = 26.0 + g.rng.randf() * (W - 52.0)
				if xs.all(func(q): return absf(q - x2) > 62.0): xs.append(x2)
			if at: xs = [clampf(at.x - 38.0, 20.0, W - 20.0), clampf(at.x + 38.0, 20.0, W - 20.0)]   # 고른 자리의 양옆
			for x3 in xs:
				g.beam(x3, g.H + 4.0, -PI / 2.0, {"style": "fire", "warn": k.warn, "life": k.life, "width": k.w, "color": "ff7a2a", "noflash": true})
				_new(g, {"k": "vent", "x": x3, "life": k.warn + k.life + 0.3}, id)
		"library":
			var s3: float = 1.0 if int(g.env.n) % 2 else -1.0
			_new(g, {"k": "shelf", "x": W / 2.0 - s3 * (W / 2.0 + 34.0), "y": 250.0 + g.rng.randf() * 80.0, "vx": s3 * k.sp, "n": int(k.n)}, id)
		"rift":
			var y1: float = 250.0 + g.rng.randf() * 150.0
			_new(g, {"k": "gate", "x": 26.0, "y": y1, "x2": W - 26.0, "y2": 650.0 - y1, "life": k.life}, id)
		"rift_youkai":   # 지금 맞는 쪽(반대 빛깔)의 등롱이 더 자주 나온다
			var pol: int = -g.polar if g.polar != 0 and g.rng.randf() < 0.7 else (1 if g.rng.randf() < 0.5 else -1)
			_new(g, {"k": "ylantern", "pol": pol, "x": _free_x(g, 34.0, W - 34.0), "y": 170.0 + g.rng.randf() * 60.0, "vy": k.sp}, id)
		"rift_scifi": _new(g, {"k": "stasis", "x": k.w / 2.0 + 6.0 + g.rng.randf() * (W - k.w - 12.0), "y": 250.0 + g.rng.randf() * 110.0, "life": k.warn + k.hold + 0.3}, id)
		"rift_dragon": _new(g, {"k": "maw", "x": 50.0 + g.rng.randf() * (W - 100.0), "y": 230.0 + g.rng.randf() * 110.0, "life": k.life}, id)
		"rift_forest": _new(g, {"k": "plume", "x": _free_x(g, 34.0, W - 34.0), "y": 120.0, "vy": k.sp}, id)
		"high_shelf": _new(g, {"k": "dais", "x": 44.0 + g.rng.randf() * (W - 88.0), "y": 320.0 + g.rng.randf() * 80.0, "life": k.life, "st": 0.0}, id)
		"desire_sky": _new(g, {"k": "dew", "x": _free_x(g, 34.0, W - 34.0), "y": 130.0, "vy": k.sp}, id)
		"wakamo_garden": _new(g, {"k": "bud", "x": _free_x(g, 40.0, W - 40.0), "y": 250.0 + g.rng.randf() * 110.0, "life": k.life}, id)
		"web":
			var q1: Vector2 = at if at else _far(g, 46.0, 190.0, 380.0, 52.0)
			_new(g, {"k": "web", "x": q1.x, "y": q1.y, "life": k.life, "rot": g.rng.randf() * TAU}, id)
		"rune":
			var q2: Vector2 = at if at else _far(g, 44.0, 170.0, 330.0, k.far)
			_new(g, {"k": "rune", "x": q2.x, "y": q2.y, "life": k.wait + 0.1, "a": g.rng.randf() * TAU}, id)
			g.sfx("warn", 0.1, 0.35, true)
		"pad": _new(g, {"k": "pad", "x": _free_x(g, 46.0, W - 46.0), "y": 280.0 + g.rng.randf() * 110.0, "life": k.life, "st": 0.0}, id)
		"tide":
			_new(g, {"k": "tide", "x": W / 2.0, "y": k.y, "life": k.warn + k.hold}, id)
			g.sfx("warn", 0.2, 0.4, true)
		"cog":
			var s4: float = 1.0 if g.rng.randf() < 0.5 else -1.0
			var y4: float = clampf(g.players[g.rng.randi() % g.players.size()].y + (g.rng.randf() - 0.5) * 40.0, 230.0, 440.0)
			_new(g, {"k": "cog", "x": W / 2.0 - s4 * (W / 2.0 + k.r + 4.0), "y": y4, "s": s4, "life": k.warn + (W + k.r * 2.0 + 8.0) / k.sp}, id)
			g.sfx("warn", 0.1, 0.45, true)
		"wraith": _new(g, {"k": "wraith", "x": at.x if at else 20.0 if g.rng.randf() < 0.5 else W - 20.0, "y": minf(at.y, 190.0) if at else 110.0 + g.rng.randf() * 80.0, "life": k.life, "on": -1, "got": 0.0}, id)
		"mirage": _new(g, {"k": "mirage", "x": _free_x(g, 36.0, W - 36.0), "y": 250.0 + g.rng.randf() * 120.0, "life": k.life, "who": -1}, id)
		"cracker":
			var c5 = g.spawn_enemy("envcrate", _free_x(g, 46.0, W - 46.0), -14.0, "wv", "", false)
			c5.v = {"wv": {"m": "line", "x0": c5.x, "y0": c5.y, "vx": 0.0, "vy": k.sp}}
			g.announce_enemy(c5)
			_new(g, {"k": "fuse", "fid": c5.id, "x": c5.x, "y": c5.y, "life": k.fuse + 0.5}, id)
		"ice": _new(g, {"k": "ice", "x": W / 2.0, "y": 310.0 + g.rng.randf() * 100.0, "life": k.life}, id)
		"updraft": _new(g, {"k": "updraft", "x": k.w / 2.0 + 14.0 + g.rng.randf() * (W - k.w - 28.0), "life": k.life}, id)
		"tome":
			var q6: Vector2 = at if at else _far(g, 56.0, 190.0, 300.0, k.r)
			_new(g, {"k": "tome", "x": q6.x, "y": q6.y, "life": k.life, "st": 0.0}, id)
		"briar":
			for s7 in [-1.0, 1.0]:
				var b7 = g.spawn_enemy("envbriar", W / 2.0 + s7 * W / 2.0, k.top, "wv", "", false)
				b7.v = {"wv": {"m": "line", "x0": b7.x, "y0": b7.y, "vx": 0.0, "vy": 0.0, "amp": 1.5, "w": 2.0}}
				g.announce_enemy(b7)
				_new(g, {"k": "briar", "s": s7, "fid": b7.id, "life": k.life}, id)

## 기체들에게서 far 보다 멀고 다른 물건과도 떨어진 자리 (없으면 가장 먼 곳)
static func _far(g, mx: float, y0: float, y1: float, far: float) -> Vector2:
	var best := Vector2(g.W / 2.0, y0)
	var bd := -1.0
	for i in 8:
		var q := Vector2(mx + g.rng.randf() * (g.W - mx * 2.0), y0 + g.rng.randf() * (y1 - y0))
		var d := 999.0
		for p in g.players:
			if not p.gone: d = minf(d, q.distance_to(Vector2(p.x, p.y)))
		for it in g.env.items: d = minf(d, q.distance_to(Vector2(it.get("x", -999.0), it.get("y", -999.0))) * 1.4)
		if d > bd: bd = d; best = q
		if d > far * 1.5: break
	return best

## 물건이 부리는 적(폭죽 상자·덩굴의 꽃)을 소리 없이 거둔다 (호스트)
static func _drop_foe(g, fid: int) -> void:
	var e = g._foe_by_id.get(fid)
	if e == null or e.dead: return
	e.dead = true
	g._foe_by_id.erase(fid)
	g.out.append(["g", fid])

## 덩굴이 지금 덮은 폭
static func _briar_w(it: Dictionary, k: Dictionary) -> float:
	var w: float = 9.0 * clampf(it.t / k.warn, 0.0, 1.0)
	if it.t > k.warn: w = lerpf(9.0, k.w, smoothstep(0.0, 1.0, clampf((it.t - k.warn) / k.grow, 0.0, 1.0)))
	return w * clampf((it.life - it.t) / k.back, 0.0, 1.0)

## 대시로 스치고 지나간 기체 (순간이동처럼 건너뛰어도 지나온 길로 본다)
static func _dashed(g, it: Dictionary, r: float):
	for p in g.players:
		if p.gone or p.dash_t <= 0.0: continue
		var q := Vector2(it.x, it.y)
		if Geometry2D.get_closest_point_to_segment(q, p.dash_from, Vector2(p.x, p.y)).distance_to(q) < r: return p
	return null

## 켜져 있는 동안 (알림이 끝나고, 사라지기 직전까지)
static func _hot(it: Dictionary, k: Dictionary) -> bool:
	return it.t > k.get("warn", 0.4) and it.life - it.t > 0.25

## 기체의 움직임을 바꾸는 것: 거미줄·밀물·얼음길 (각자 자기 기체만. run.gd _ctrl_zone)
static func ctrl(g, p) -> void:
	p.env_ice = 0.0
	if not g.env.get("on", false): return
	for it in g.env.items:
		match it.k:
			"web": if _hot(it, g.env.ks.web) and Vector2(p.x - it.x, p.y - it.y).length() < g.env.ks.web.r: p.zone_sp = minf(p.zone_sp, g.env.ks.web.slow)
			"tide": if _hot(it, g.env.ks.tide) and p.y > it.y + 4.0: p.zone_sp = minf(p.zone_sp, g.env.ks.tide.slow)
			"ice":
				if _hot(it, g.env.ks.ice) and absf(p.y - it.y) < g.env.ks.ice.h / 2.0:
					p.env_ice = g.env.ks.ice.ice
					p.zone_sp *= g.env.ks.ice.fast

## 회피 봇이 볼 위험: 닿으면 맞는 물건 (bot.gd)
static func danger(g, pos: Vector2, hr: float) -> float:
	if not g.env.get("on", false): return 0.0
	var d := 0.0
	for it in g.env.items:
		if it.k == "cog":
			var k: Dictionary = g.env.ks.cog
			var dy: float = absf(pos.y - it.y)
			if dy < k.hit + hr + 6.0: d += 30.0
			for u in [0.0, 0.15, 0.35]:
				if it.t > k.warn - 0.3 and Vector2(it.x + it.s * k.sp * u - pos.x, dy).length() < k.hit + hr + 5.0: d += 100.0
		elif it.k == "briar":
			var kb: Dictionary = g.env.ks.briar
			var ed: float = pos.x if it.s < 0.0 else g.W - pos.x
			var over: float = ed - _briar_w(it, kb) - hr   # 덩굴까지 남은 거리: 가까울수록 미리 피한다
			if pos.y > kb.top - 12.0 and over < 44.0: d += 200.0 if over < 10.0 else 44.0 - over
	return d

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
			it.x = it.cx + sin(it.q * 0.62) * 98.0 * it.rg
			it.y = it.cy + sin(it.q * 0.97 + 1.0) * 76.0 * it.rg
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
					_new(g, {"k": "thorn", "x": it.x, "y": it.y, "life": k.wait + 0.1}, it.g)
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

		"tip": it.dead = true   # 적으로 나오는 물건(복주머니·포자 주머니)의 안내만 띄운다
		"web":
			if not g.auth or not _hot(it, k): return
			if _dashed(g, it, k.r * 0.8) != null:
				_ev(g, it, "cut")
				return
			for e in g.foes:
				if not e.dead and not e.boss and e.slow_t <= 0.1 and not e.def.get("env", false) and Vector2(e.x - it.x, e.y - it.y).length() < k.r: g.slow(e, 0.6, k.foe)
		"rune":
			if it.get("shot", false): return
			if it.t >= k.wait:
				it.shot = true
				it.dead = true
				g._efx_local("efx-fantasy-star-burst-pink", it.x, it.y, {"sc": 1.3})
				g.sfx("pop", 0.1, 0.7)
				if g.auth:
					for i in int(k.arms):
						for j in int(k.n): g.shoot(it.x, it.y, it.a + i * TAU / k.arms, k.sp + j * k.gap, "star:pink")
			elif g.auth and it.t > 0.4:
				var p8 = _near(g, it, k.touch)
				if p8: _ev(g, it, "calm", p8.idx)
		"pad":
			var on2 = null
			if it.t > 0.4:
				for p9 in g.players:
					if not p9.gone and Vector2(p9.x - it.x, (p9.y - it.y) / 0.72).length() < k.r: on2 = p9
			it.st = it.st + g.dt if on2 else maxf(0.0, it.st - g.dt * 0.7)
			if g.auth and on2 and it.st >= k.stand: _ev(g, it, "charge", on2.idx)
		"tide": if _hot(it, k): g.env_slow.append([Rect2(-20.0, it.y, g.W + 40.0, g.H - it.y + 20.0), k.bul])
		"cog":
			if it.t <= k.warn: return
			it.vx = it.s * k.sp
			var gm = g.me
			if not gm.gone and gm.contact_t <= 0.0 and Vector2(gm.x - it.x, gm.y - it.y).length() < k.hit + 1.0: g._local_hit(0, "body")
			if g.auth:
				for b in g.bul:
					if not b.dead and b.t >= b.ghost and Vector2(b.x - it.x, b.y - it.y).length() < k.r + b.b.r: g.clear_bullet(b, -2)
				for e in g.foes:
					if not e.dead and not e.boss and not e.def.get("env", false) and Vector2(e.x - it.x, e.y - it.y).length() < k.r + e.r * 0.6: g.hurt(e, k.dps * (1.0 + g.zone * C.ZONE_HP_SCALE) * g.dt)
		"wraith":
			if it.on >= 0:   # 매달렸다: 게이지를 빼먹는다
				var h = g.players[int(it.on)]
				it.x = h.x + 7.0 * sin(it.t * 3.0)
				it.y = h.y - 6.0
				if not g.auth: return
				if h.dash_t > 0.0:
					_ev(g, it, "free", [h.idx, it.got])
					return
				var tk: float = minf(h.gauge, k.drain * g.dt)
				h.gauge -= tk
				it.got += tk
				it.held = it.get("held", 0.0) + g.dt
				if h.gone or it.held > k.cap / k.drain: _ev(g, it, "leave")
				return
			var near = null
			var nd := 1e9
			for q2 in g.players:
				var d2 := Vector2(q2.x - it.x, q2.y - it.y).length()
				if not q2.gone and d2 < nd: nd = d2; near = q2
			if near == null or it.t < 0.8: return
			var to2: Vector2 = Vector2(near.x - it.x, near.y - it.y).normalized() * k.sp * g.dt
			it.x += to2.x + sin(it.t * 2.6 + it.id) * 12.0 * g.dt
			it.y += to2.y
			if g.auth and it.life - it.t > 0.4:
				var dp = _dashed(g, it, k.cut)
				if dp: _ev(g, it, "free", [dp.idx, 0.0])
				elif nd < k.touch and near.inv <= 0.0: _ev(g, it, "stick", near.idx)
		"mirage": if g.auth and it.who < 0 and it.t > 0.4:
			var pm = _near(g, it, k.touch)
			if pm: _ev(g, it, "decoy", [pm.idx, pm.x, pm.y])
		"fuse":
			var cr = g._foe_by_id.get(int(it.fid))
			if cr == null or cr.dead:
				if it.t > 0.5: it.dead = true
				return
			it.x = cr.x; it.y = cr.y
			if g.auth and it.t >= k.fuse:
				_drop_foe(g, cr.id)
				for i in int(k.n): g.shoot(cr.x, cr.y, (i + 0.5) * TAU / k.n, k.bsp, "star:gold" if i % 2 else "star:pink")
				g.efx("efx-dokkaebi-poof-gold", cr.x, cr.y, {"sc": 1.2})
				g.sfx("boom", 0.1, 0.5, true)
		"updraft": if _hot(it, k):
			for q3 in g.players:
				if not q3.gone and absf(q3.x - it.x) < k.w / 2.0: q3.env_hot = true
		"tome":
			if not g.auth or not _hot(it, k): return
			if _dashed(g, it, k.cut) != null:
				_ev(g, it, "shut")
				for b in g.bul:
					if not b.dead and b.tag == "tome": g.clear_bullet(b, -2)
				return
			var rd = _near(g, it, k.r)
			it.st = it.st + g.dt if rd else 0.0
			if rd and it.st >= k.shot:
				it.st = 0.0
				var at := atan2(rd.y - it.y, rd.x - it.x)
				for i in int(k.n): g.shoot(it.x, it.y, at + (i - (k.n - 1) / 2.0) * k.spread, k.sp, "glyph:violet", {"tag": "tome"})
				_ev(g, it, "read")
		"briar":
			var bw := _briar_w(it, k)
			var side := func(x: float) -> float: return x if it.s < 0.0 else g.W - x   # 제 쪽 가장자리에서의 거리
			var m2 = g.me
			if bw > 6.0 and not m2.gone and m2.contact_t <= 0.0 and m2.y > k.top + 2.0 and side.call(m2.x) < bw - 3.0: g._local_hit(0, "body")
			if not g.auth: return
			var fl = g._foe_by_id.get(int(it.fid))
			if fl != null and not fl.dead:
				if it.life - it.t < k.back: _drop_foe(g, fl.id)
				else: fl.v.wv.x0 = bw if it.s < 0.0 else g.W - bw
			for b in g.bul:
				if not b.dead and b.t >= b.ghost and b.y > k.top and side.call(b.x) < bw + b.b.r - 2.0: g.clear_bullet(b, -2)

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
	var k: Dictionary = g.env.ks[it.g]
	match op:
		"cut":
			it.dead = true
			g._efx_local("efx-youkai-spark", it.x, it.y, {"sc": 1.2, "col": "d8e4ff"})
			g.sfx("pop", 0.1, 0.6)
		"calm":
			it.dead = true
			g._efx_local("efx-fantasy-star-burst-blue", it.x, it.y, {"sc": 0.8})
			g.sfx("powerup", 0.1, 0.5)
			if g.auth: g.gain(g.players[int(d)], k.gauge)
		"charge":
			it.dead = true
			var pc = g.players[int(d)]
			pc.dash_cd = 0.0
			pc.env_dash = k.time
			g._efx_local("efx-scifi-pulse", it.x, it.y, {"sc": 0.7, "col": "5af0d8"})
			g.sfx("ready", 0.05, 0.7)
		"stick":
			it.on = int(d)
			it.got = 0.0
			it.life = it.t + 60.0
			g._efx_local("efx-underworld-hand", it.x, it.y, {"sc": 0.6, "col": "ff6a8a"})
			g.sfx("danger", 0.1, 0.45)
		"free":
			it.dead = true
			var pf = g.players[int(d[0])]
			g.add_fx("shiorip-soulburst", it.x, it.y)
			g.sfx("powerup", 0.08, 0.6)
			if g.auth:
				pf.gauge = minf(100.0, pf.gauge + d[1])
				g.gain(pf, k.bonus)
		"leave":
			it.dead = true
			g._efx_local("efx-underworld-soulfire", it.x, it.y, {"sc": 0.6, "col": "d84066"})
		"decoy":
			it.who = int(d[0])
			it.x = d[1]; it.y = d[2]
			it.life = it.t + k.time
			if g.auth: g.add_decoy(it.x, it.y, k.time)
			g._efx_local("efx-desert-dust", it.x, it.y, {"sc": 0.7})
			g.sfx("shift", 0.05, 0.5)
		"read": it.read = 0.35
		"shut":
			it.dead = true
			g._efx_local("efx-library-quill-gold", it.x, it.y, {"sc": 0.9})
			g.sfx("select", 0.05, 0.8)
		"wilt":
			it.life = minf(it.life, it.t + k.back)
			g._efx_local("efx-forest-petals", d[0], d[1], {"sc": 0.9})
			g.sfx("pop", 0.05, 0.8)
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
	var k: Dictionary = g.env.ks.underworld
	if g.rng.randf() < k.chance and e.y > 0.0: _new(g, {"k": "soul", "x": clampf(e.x, 12.0, g.W - 12.0), "y": e.y, "vy": k.sp, "life": k.life}, "underworld")

## 쏘아 맞히는 물건이 깨졌다 (호스트)
static func broke(g, e, owner: int) -> void:
	if e.key == "envbriar":   # 꽃이 졌다: 그쪽 덩굴이 물러난다
		for it in g.env.get("items", []):
			if it.k == "briar" and it.fid == e.id: _ev(g, it, "wilt", [e.x, e.y])
		return
	if e.key == "envcrate":   # 먼저 쏜 폭죽: 위로 치솟아 적을 다치게 한다
		var kc: Dictionary = C.ENV.cracker
		var top: float = e.y - kc.up
		g.efx("efx-dokkaebi-poof-gold", e.x, e.y, {"sc": 0.7})
		for i in 5: g.efx(["efx-pop-gold", "efx-pop-pink", "efx-pop-cyan"][i % 3], e.x + cos(i * TAU / 5.0 - 1.57) * 34.0 * minf(i, 1.0), top + sin(i * TAU / 5.0 - 1.57) * 30.0 * minf(i, 1.0), {"sc": 1.7, "a": 1.0})
		g.sfx("boom", 0.15, 0.6, true)
		for f in g.foes:
			if not f.dead and not f.def.get("env", false) and Vector2(f.x - e.x, f.y - top).length() < kc.r + f.r: g.hurt(f, kc.dmg * (1.0 + g.zone * C.ZONE_HP_SCALE), owner)
		return
	if e.key == "envpod":
		var k: Dictionary = C.ENV.forest.merged(C.ENV_BOSS.forest, true)
		g.efx("efx-pop-green", e.x, e.y, {"sc": 1.8, "a": 1.0})
		for i in 5: g.efx("efx-forest-spore", e.x + cos(i * TAU / 5.0) * 34.0, e.y + sin(i * TAU / 5.0) * 34.0, {"sc": 1.4, "a": 1.0})
		g.sfx("pop", 0.05, 0.9, true)
		if g.env.boss and g.env.on: _new(g, {"k": "mist", "x": e.x, "y": e.y, "life": k.mist_t}, "forest")
		for f in g.foes:
			if f.dead or f.boss or f.def.get("env", false) or Vector2(f.x - e.x, f.y - e.y).length() > k.r: continue
			g.slow(f, k.time, k.slow)
			g.hurt(f, k.dmg * (1.0 + g.zone * C.ZONE_HP_SCALE), owner)
		return
	var kd: Dictionary = g.env.ks.dokkaebi if g.env.on and g.env.id == "dokkaebi" else C.ENV.dokkaebi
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
	for it in g.env.items:
		var k: Dictionary = g.env.ks[it.g]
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

			"web":
				var t1: Dictionary = g.A.fx["env-web"]
				var gr1: float = clampf(it.t / k.warn, 0.0, 1.0)   # 가운데에서 바깥으로 쳐진다
				if gr1 < 1.0: D.ring(c, Vector2(it.x, it.y), k.r, Color("a8bce8"), 0.5, 0.0, TAU, 1.0)
				D.fx_rot(c, t1, D.loop_frame(g, t1, it.id * 3), it.rot, it.x, it.y, Color(1, 1, 1, a * (0.35 + 0.65 * gr1)), k.r / 35.0 * (0.2 + 0.8 * smoothstep(0.0, 1.0, gr1)))
			"rune":
				var t2: Dictionary = g.A.fx["env-rune"]
				var u2: float = clampf(it.t / k.wait, 0.0, 1.0)
				var q2 := Vector2(it.x, it.y)
				for i in int(k.arms):   # 별이 뻗을 여섯 갈래
					var dv := Vector2.from_angle(it.a + i * TAU / k.arms)
					D.streak(c, q2 + dv * 26.0, q2 + dv * (26.0 + 46.0 * u2), Color("ff7ab0"), (0.25 + 0.55 * u2) * a, 1.3)
				D.light(g, q2, 34.0 + 14.0 * u2, Color("ff3a8a"), (0.3 + 0.5 * u2) * a)
				D.fx_rot(c, t2, D.loop_frame(g, t2), it.a + it.t * it.t * 0.9, it.x, it.y, Color(1.0 + 0.5 * u2, 1.0 + 0.4 * u2, 1.0 + 0.4 * u2, a), 1.0 + 0.07 * sin(it.t * (8.0 + 22.0 * u2)))
				D.ring(c, q2, lerpf(44.0, 24.0, u2), Color("ffd0e4"), 0.35 + 0.6 * u2, 0.0, TAU, 1.5)
			"pad":
				var t3: Dictionary = g.A.fx["env-pad"]
				var pu: float = clampf(it.st / k.stand, 0.0, 1.0)
				D.light(g, Vector2(it.x, it.y), 30.0 + 14.0 * pu, Color("2ae0c8"), (0.3 + 0.5 * pu) * a)
				D.fx_frame(c, t3, D.loop_frame(g, t3), it.x, it.y, 1.0, Color(1.0 + 0.4 * pu, 1.0 + 0.4 * pu, 1.0 + 0.4 * pu, a))
				if pu > 0.0: D.ring(c, Vector2(it.x, it.y), 28.0, Color("a8fff0"), 1.0, -PI / 2.0, -PI / 2.0 + TAU * pu, 2.0)
			"tide":
				var t4: Dictionary = g.A.fx["strip-tide"]
				var rise: float = smoothstep(0.0, 1.0, clampf((it.t - k.warn * 0.55) / (k.warn * 0.45), 0.0, 1.0)) * smoothstep(0.0, 1.0, clampf((it.life - it.t) / 0.5, 0.0, 1.0))
				if it.t < k.warn:   # 어디까지 찰지 먼저 보인다
					c.draw_rect(Rect2(0.0, it.y, g.W, g.H - it.y), Color(0.2, 0.6, 0.95, 0.10 + 0.07 * sin(it.t * 9.0)))
					for i in 14: c.draw_line(Vector2(i * 20.0 + 3.0, it.y), Vector2(i * 20.0 + 14.0, it.y), Color(0.6, 0.92, 1.0, 0.8), 1.0)
				if rise > 0.0:
					var ty: float = lerpf(g.H + 12.0, it.y - 8.0, rise)
					# 물결 그림은 제 크기로 앞머리에만, 그 아래는 고른 물빛 (탄이 또렷하게)
					for i in 8: c.draw_rect(Rect2(0.0, ty + 14.0 + i * 5.0, g.W, 5.0 if i < 7 else g.H), Color(0.08, 0.36, 0.66, 0.05 * (i + 1)))
					D.strip(c, t4, Vector2(0.0, ty), 0.0, g.W, 64.0, g.time * 26.0, Color(1, 1, 1, 0.62), true)
			"cog":
				var cq := Vector2(it.x, it.y)
				if it.t < k.warn + 0.5:   # 굴러올 길
					var la: float = (0.5 + 0.25 * sin(it.t * 12.0)) * clampf((k.warn + 0.5 - it.t) / 0.5, 0.0, 1.0)
					D.strip(c, g.A.fx["strip-lane"], Vector2(0.0 if it.s > 0.0 else g.W, it.y), 0.0 if it.s > 0.0 else PI, g.W, k.r * 2.0, it.t * 150.0, Color(1.0, 0.72, 0.3, la))
					c.draw_rect(Rect2(0.0, it.y - k.hit, g.W, k.hit * 2.0), Color(1.0, 0.45, 0.15, 0.22 * la))
					for i in 2: D.streak(c, Vector2(0.0, it.y + (i * 2 - 1) * k.hit), Vector2(g.W, it.y + (i * 2 - 1) * k.hit), Color("ffb050"), 1.1 * la, 1.6)
				D.light(g, cq, 32.0, Color("ff8a3a"), 0.5)
				D.fx_rot(c, g.A.fx["env-cog"], 0, it.x / k.r + it.t * it.s * 1.5, it.x, it.y, Color.WHITE)
				if it.t > k.warn:
					for i in 3: D.streak(c, cq + Vector2(-it.s * (12.0 + i * 5.0), 17.0 - i * 3.0), cq + Vector2(-it.s * (24.0 + i * 9.0), 11.0 - i * 8.0 - fmod(it.t * 40.0 + i * 5.0, 8.0)), Color("ffd070"), 0.8, 1.2)
			"wraith":
				if it.on < 0:
					var t6: Dictionary = g.A.fx["env-wraith"]
					D.light(g, Vector2(it.x, it.y), 24.0, Color("d8305a"), 0.45 * a)
					D.fx_frame(c, t6, D.loop_frame(g, t6, it.id * 3), it.x, it.y, 1.0, Color(1, 1, 1, a))
			"mirage":
				if it.who < 0:
					var t7: Dictionary = g.A.fx["env-mirage"]
					D.light(g, Vector2(it.x, it.y), 28.0, Color("ffc860"), 0.35 * a)
					D.fx_frame(c, t7, D.loop_frame(g, t7), it.x, it.y, 1.0, Color(1, 1, 1, a))
				else: _ghost(c, g, it, a)
			"ice":
				var wi: float = clampf(it.t / k.warn, 0.0, 1.0)   # 왼쪽 끝부터 얼어 간다
				D.strip(c, g.A.fx["strip-ice"], Vector2(0.0, it.y), 0.0, g.W * wi, k.h, 0.0, Color(1, 1, 1, 0.8 * a))
				if wi < 1.0: D.light(g, Vector2(g.W * wi, it.y), 34.0, Color("9adcff"), 0.8)
			"updraft":
				var ua: float = a * (0.9 + 0.1 * sin(g.time * 5.0))
				D.halo(g, Vector2(it.x, g.H), -PI / 2.0, g.H, k.w * 1.25, Color("ff7a2a"), 0.3 * ua)
				for i in 6: c.draw_rect(Rect2(it.x - k.w / 2.0 + i * k.w / 12.0, 0.0, k.w - i * k.w / 6.0, g.H), Color(1.0, 0.5, 0.15, 0.045 * ua))
				for i in 2: D.strip(c, g.A.fx["strip-updraft"], Vector2(it.x, g.H), -PI / 2.0, g.H, k.w, g.time * (110.0 + i * 50.0) + i * 57.0, Color(1.35, 1.25, 1.1, ua * (1.0 - i * 0.35)))
			"tome":
				var t8: Dictionary = g.A.fx["env-tome"]
				it.read = maxf(0.0, it.get("read", 0.0) - g.dt)
				var tq := Vector2(it.x, it.y)
				for i in 12: D.ring(c, tq, k.r, Color("ff6a7a"), (0.3 + it.read) * a, i * TAU / 12.0 + g.time * 0.25, i * TAU / 12.0 + g.time * 0.25 + 0.3, 1.2)
				D.light(g, tq, 30.0 + it.read * 40.0, Color("e02a50"), (0.4 + it.read) * a)
				D.fx_frame(c, t8, D.loop_frame(g, t8), it.x, it.y + sin(g.time * 1.7) * 1.5, 1.0, Color(1.0 + it.read, 1.0 + it.read, 1.0 + it.read, a))
			"briar":
				var bw := _briar_w(it, k)
				if it.t < k.warn + 0.4:   # 어디까지 자랄지
					var ex: float = k.w if it.s < 0.0 else g.W - k.w
					for i in 12: c.draw_line(Vector2(ex, k.top + i * 21.0), Vector2(ex, k.top + i * 21.0 + 12.0), Color(1.0, 0.45, 0.6, 0.55 + 0.25 * sin(it.t * 11.0)), 1.0)
				if bw > 0.5:
					var vx: float = bw - 28.0 if it.s < 0.0 else g.W - bw + 28.0
					D.strip(c, g.A.fx["strip-vine"], Vector2(vx, k.top), PI / 2.0, g.H - k.top, 60.0, 0.0, Color.WHITE)

## 신기루: 금빛으로 일렁이는 가짜 기체 (그 사람의 기체 그림을 빌려 쓴다)
static func _ghost(c: CanvasItem, g, it: Dictionary, a: float) -> void:
	var p = g.players[int(it.who)]
	var sheet: Dictionary = g.A.chars[p.look].sheet
	var src: Rect2 = g.A.char_src(sheet, g.player_frame(p))
	D.light(g, Vector2(it.x, it.y), 30.0, Color("ffc860"), 0.4 * a)
	c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, it.x + sin(g.time * 9.0), it.y), src, Color(1.0, 0.85, 0.45, 0.55 * a))
	D.ring(c, Vector2(it.x, it.y), 22.0, Color("ffd878"), 0.7 * a, 0.0, TAU, 1.0)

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
		if p.env_dash > 0.0: D.ring(c, Vector2(p.x, p.y), 23.0, Color("5af0d8"), 0.9, -PI / 2.0, -PI / 2.0 + TAU * p.env_dash / C.ENV.pad.time, 1.5)
		if p.env_hot:   # 더운 바람을 탄 기운
			for i in 5:
				var hu: float = fmod(g.time * 1.8 + i * 0.21, 1.0)
				var hx: float = p.x + sin(i * 2.4) * 12.0
				D.streak(c, Vector2(hx, p.y + 14.0 - hu * 30.0), Vector2(hx, p.y + 8.0 - hu * 30.0), Color("ffb050"), 0.8 * (1.0 - hu), 1.3)
	if g.env.get("sight", 0.0) > 0.0: _sight(c, g)
	if not g.env.get("on", false): return
	for it in g.env.items:
		var k: Dictionary = g.env.ks[it.g]
		if it.k == "wraith" and it.on >= 0:
			var tw: Dictionary = g.A.fx["env-wraith"]
			D.light(g, Vector2(it.x, it.y), 22.0, Color("d8305a"), 0.5)
			D.fx_frame(c, tw, D.loop_frame(g, tw), it.x, it.y, 0.85, Color(1, 1, 1, 0.85))
		elif it.k == "fuse":   # 심지: 줄어드는 고리와 불꽃
			var fu: float = clampf(it.t / k.fuse, 0.0, 1.0)
			var fq := Vector2(it.x + 9.0, it.y - 13.0 + 6.0 * fu)
			D.ring(c, Vector2(it.x, it.y), 22.0, Color("ffb050") if fu < 0.7 else Color("ff5a4a"), 0.9, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - fu), 1.5)
			c.draw_line(Vector2(it.x + 9.0, it.y - 5.0), fq, Color("e8d0a0"), 1.0)
			D.light(g, fq, 9.0 + 4.0 * sin(g.time * 31.0), Color("ffd070"), 1.0)
			for i in 4: D.streak(c, fq, fq + Vector2.from_angle(g.time * 17.0 + i * 1.7) * (4.0 + i % 2 * 3.0), Color("ffe8a0"), 0.9, 1.0)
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
	var a: float = clampf(g.env.sight / 0.5, 0.0, 1.0) * clampf((g.env.ks.rift_forest.time - g.env.sight) / 0.3, 0.0, 1.0)
	var ln := PackedVector2Array()
	for b in g.bul:
		if b.dead or b.sp < 4.0: continue
		var q := Vector2(b.x, b.y)
		ln.append(q)
		ln.append(q + (Vector2.from_angle(b.ang) * b.sp + Vector2(b.wx, 0.0)) * g.env.ks.rift_forest.ahead)
	if ln.size() > 1: c.draw_multiline(ln, Color(1.0, 0.88, 0.5, 0.42 * a), 1.0)
	c.draw_rect(Rect2(0, 0, g.W, g.H), Color(1.0, 0.85, 0.5, 0.05 * a))
