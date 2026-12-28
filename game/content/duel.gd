# 보스 맡기: 한 사람이 보스를 움직이고 다른 사람이 도전한다. 역할을 바꿔 두 번 싸워 보스를 더 많이 깎은 쪽이 이긴다.
# 혼자서는 회피 봇(run/bot.gd)이 도전자를, 아래 ai() 가 보스를 맡는다. 고르기·교대·결과 화면은 scenes/duel.gd, 수치는 cfg.gd DUEL.
#
# 상태는 g.duel (보통 판에서는 빈 사전):
#   boss 보스 id, side 이 기기의 몫("boss" 보스 / "ch" 도전자), solo 혼자인가, cards 공용 카드 id 넷, data 장면이 쓰는 원래 값
#   act 쓰는 중인 기술(-1 이면 없음), at 그 기술을 쓴 지 몇 초, gap 다음 기술까지, cd 기술마다 남은 대기, last 바로 전에 쓴 기술, hz 기믹의 남은 대기
#   own 지금 패턴이 보스를 직접 움직이나, t 싸운 시간, res 끝난 뒤의 결과 { dmg 깎은 비율, t 초, down 쓰러뜨렸나 }
#   tx 보스를 맡은 쪽이 원하는 가로 자리, fire 겨눈 탄을 쏘는 중, place 기믹 자리를 고르는 중
# 코옵 통신: 호스트가 모두 정한다. 게스트가 보스면 자리·쏘기는 guest_state 끝에, 기술·기믹은 요청 "dc" 로 보낸다. 상태가 바뀌면 "du" 사건
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Bot = preload("res://game/run/bot.gd")
const P = preload("res://game/run/patterns.gd")
const Envs = preload("res://game/content/envs.gd")

# 맡을 수 있는 보스: shot 겨눈 탄의 종류, names 기술 단추에 쓰는 짧은 이름 (페이즈 차례와 같다), haz 놓는 기믹
const BOSSES := {
	"kuroha": {"shot": "ofuda:dark", "names": ["먹물 부채", "여우불", "구미 그림자"], "haz": "web"},
	"noel": {"shot": "star:pink", "names": ["별 폭죽", "발자국", "빗자루"], "haz": "rune"},
	"fa00": {"shot": "rice:cyan", "names": ["정밀 사격", "미사일", "전탄 발사"], "haz": "scifi"},
	"lyra": {"shot": "note:pink", "names": ["첫 소절", "거품 무대", "앙코르"], "haz": "tide"},
	"shiori": {"shot": "soul:white", "names": ["혼 거두기", "낫의 달", "등불 끄기"], "haz": "wraith"},
	"nefer": {"shot": "grain:gold", "names": ["태양의 눈", "모래 폭풍", "일식"], "haz": "desert"},
	"igna": {"shot": "rice:red", "names": ["화염 숨결", "용암 분화", "외로운 불꽃"], "haz": "dragon"},
	"astrea": {"shot": "glyph:violet", "names": ["낭독", "별자리", "금서 개봉"], "haz": "tome"},
}

## 고를 수 있는 보스 id 들: 한 번이라도 쓰러뜨린 보스
static func open_list(save_d: Dictionary) -> Array:
	return BOSSES.keys().filter(func(id): return int(save_d.codex.get(id, {}).get("down", 0)) > 0)

## 두 판이 함께 쓸 공용 카드 (진화는 빼고 서로 다른 것으로)
static func pick_cards(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var pool: Array = load("res://game/content/index.gd").common_upgrades().filter(func(u): return not u.has("evo") and not u.has("available")).map(func(u): return u.id)
	var o: Array = []
	while o.size() < int(C.DUEL.cards) and not pool.is_empty(): o.append(pool.pop_at(r.randi() % pool.size()))
	return o

static func card_name(id: String) -> String:
	for u in load("res://game/content/index.gd").common_upgrades():
		if u.id == id: return u.name
	return id

## 어느 쪽이 더 잘했나: 1 이면 a, -1 이면 b, 0 이면 비김
static func compare(a: Dictionary, b: Dictionary) -> int:
	if bool(a.down) != bool(b.down): return 1 if a.down else -1
	if a.down:
		if absf(a.t - b.t) < 0.1: return 0
		return 1 if a.t < b.t else -1
	if absf(a.dmg - b.dmg) < 0.001: return 0
	return 1 if a.dmg > b.dmg else -1

# ══ 판 (run.gd 가 부른다)
## 판을 세운다. d.out 은 기체 없이 보스를 맡은 사람의 번호 (혼자면 -1)
static func setup(g, d: Dictionary) -> void:
	g.duel = {"boss": d.boss, "side": d.side, "solo": d.solo, "cards": d.cards, "data": d.get("data", {}),
		"act": -1, "at": 0.0, "gap": C.DUEL.first, "cd": [0.0, 0.0, 0.0], "last": -1, "hz": C.DUEL.haz_first, "own": false, "t": 0.0, "res": {},
		"tx": g.W / 2.0, "fire": false, "place": false, "shot": 0.0, "shot_n": 0, "ai_t": 0.0, "ai_x": 0.0}
	g.test_tb = true
	g.max_lives = int(C.DUEL.lives)
	g.lives = g.max_lives
	for p in g.players:
		if p.idx == int(d.get("out", -1)):
			p.gone = true
			p.x = -999.0; p.y = -999.0; p.tx = p.x; p.ty = p.y
	if not g.auth: return
	var f: Dictionary = g.find_fight(d.boss)
	g.setup_test_battle(f.def, f.world, f.mid, int(C.DUEL.zone), false)
	for p in g.players:
		if p.gone: continue
		for id in d.cards:
			g.apply_upgrade(p, id)
			g.out.append(["up", p.idx, id])
		p.ward = int(p.up.get("ward", 0))
		if p.ward > 0: g.out.append(["dw", p.idx, p.ward])

## 시계 (양쪽에서 각자 굴린다)
static func tick(g) -> void:
	var d: Dictionary = g.duel
	if g.boss == null or g.boss.state != "fight" or g.dead: return
	d.t += g.dt
	d.gap = maxf(0.0, d.gap - g.dt)
	d.hz = maxf(0.0, d.hz - g.dt)
	for i in 3: d.cd[i] = maxf(0.0, d.cd[i] - g.dt)
	if d.act >= 0: d.at += g.dt

static func left(g) -> float:
	return maxf(0.0, C.DUEL.time - g.duel.t)

## 기술 이름 (보스 이름 옆)
static func skill_name(g) -> String:
	return "" if g.duel.act < 0 else g.boss.def.phase_names[g.duel.act]

static func can_skill(g, i: int) -> bool:
	var d: Dictionary = g.duel
	return g.boss != null and g.boss.state == "fight" and d.act < 0 and d.gap <= 0.0 and d.cd[i] <= 0.0 and d.last != i and opened(g, i)

## 셋째 기술은 체력이 절반 아래일 때만
static func opened(g, i: int) -> bool:
	return i < 2 or (g.boss != null and g.boss.hp <= g.boss.mx * C.DUEL.third)

static func can_haz(g) -> bool:
	return g.boss != null and g.boss.state == "fight" and g.duel.hz <= 0.0 and Envs._harm(g, g.world.id) != 2

## 보스의 한 걸음 (호스트, run.gd _update_boss 의 "fight" 대신)
static func step(g, e) -> void:
	var d: Dictionary = g.duel
	if g.dead: return
	if d.t >= C.DUEL.time:
		g._end("time")
		return
	var own := false
	if d.act >= 0:
		if d.at >= C.DUEL.wind:
			e.pt += g.dt
			e.def.phases[d.act].call(g, e)
		own = e.v.has("pos")
		if e.pt >= C.DUEL.skill:
			own = false
			_stop(g, e)
	_shot(g, e)
	if own != d.own:
		d.own = own
		_sync(g)
	if own:
		var k: float = minf(1.0, g.dt * float(e.v.get("move_k", 3.0)))
		e.x = lerpf(e.x, e.v.pos.x, k)
		e.y = lerpf(e.y, e.v.pos.y, k)
		d.tx = e.x
	else:
		e.x = move_toward(e.x, clampf(d.tx, C.DUEL.edge, g.W - C.DUEL.edge), C.DUEL.sp * (C.DUEL.fire_slow if d.fire else 1.0) * g.dt)
		e.y = lerpf(e.y, 84.0 + sin(e.t * 0.9) * 6.0, minf(1.0, g.dt * 3.0))

static func _start(g, e, i: int) -> void:
	var d: Dictionary = g.duel
	d.act = i
	d.at = 0.0
	e.phase = i
	e.pt = 0.0; e.v = {}; e.cd = {}
	g._boss_state(e, "fight")
	_sync(g)
	g.announce(e.def.phase_names[i], String(e.def.color), 1.1)
	g.sfx("warn", 0.2, 0.6, true)
	g.efx("efx-flash", e.x, e.y)

static func _stop(g, e) -> void:
	var d: Dictionary = g.duel
	d.cd[d.act] = C.DUEL.cd
	d.last = d.act
	d.act = -1
	d.gap = C.DUEL.gap
	e.phase = 0
	e.pt = 0.0; e.v = {}; e.cd = {}
	g._boss_state(e, "fight")
	_sync(g)

static func _sync(g) -> void:
	var d: Dictionary = g.duel
	g.out.append(["du", d.act, d.at, d.gap, d.cd.duplicate(), d.last, d.hz, d.own, d.t])

## 게스트가 받은 상태
static func apply(g, e: Array) -> void:
	var d: Dictionary = g.duel
	if d.is_empty(): return
	d.act = e[1]; d.at = e[2]; d.gap = e[3]; d.cd = e[4]; d.last = e[5]; d.hz = e[6]; d.own = e[7]; d.t = e[8]
	if g.boss: g.boss.phase = maxi(0, d.act)

## 기술 사이에 쏘는 가벼운 겨눈 탄. 세 번에 한 번은 세 갈래
static func _shot(g, e) -> void:
	var d: Dictionary = g.duel
	d.shot = maxf(0.0, d.shot - g.dt)
	if not d.fire or d.shot > 0.0: return
	d.shot = C.DUEL.shot_iv if d.act < 0 else C.DUEL.shot_iv2   # 기술을 쓰는 동안에는 드문드문
	d.shot_n += 1
	P.fan(g, e, P.aim(g, e), 3 if d.shot_n % 3 == 0 else 1, 0.5, C.DUEL.shot_sp, BOSSES[d.boss].shot)

## 보스를 맡은 쪽의 명령 (호스트): "s" 기술 a 번, "h" 기믹을 (a, b) 에
static func command(g, kind: String, a: float, b: float) -> void:
	if g.duel.is_empty() or g.boss == null or g.dead: return
	match kind:
		"s":
			var i := clampi(int(a), 0, 2)
			if can_skill(g, i): _start(g, g.boss, i)
		"h":
			if not can_haz(g) or not g.env.get("on", false): return
			var key: String = BOSSES[g.duel.boss].haz
			Envs._make(g, key, g.env.ks[key], Vector2(clampf(a, 26.0, g.W - 26.0), clampf(b, 170.0, g.H - 60.0)))
			g.duel.hz = C.DUEL.haz
			_sync(g)

static func _send(g, kind: String, a := 0.0, b := 0.0) -> void:
	if g.auth: command(g, kind, a, b)
	else: g.req.append(["dc", kind, a, b])

# ══ 사람이 보스를 맡을 때의 조작
# 단추 다섯: 기술 셋, 기믹, 쏘기. PC 는 1·2·3, 4, 스페이스(누르고 있기), 패드는 X·Y·B, RB, A
static func btn(i: int) -> Rect2:
	return Rect2(4 + i * 66, C.H - 34, 64, 30) if i < 3 else Rect2(202 + (i - 3) * 33, C.H - 34, 31, 30)

static func read(app, g, c: Dictionary) -> void:
	var d: Dictionary = g.duel
	var inp = app.inp
	d.fire = false
	if g.boss == null or g.boss.state != "fight" or g.dead:
		d.place = false
		return
	if d.own: d.tx = g.boss.x
	else: d.tx = clampf(d.tx + float(c.ax) * C.DUEL.sp * (C.DUEL.fire_slow if d.fire else 1.0) * C.STEP + c.drag.x, C.DUEL.edge, g.W - C.DUEL.edge)
	d.fire = inp.down.has(KEY_SPACE) or inp.pad.has("confirm") or inp.pointers.values().any(func(q): return btn(4).has_point(q.start))
	var hit := -1
	var ph: Dictionary = inp.pad_hit
	if inp.key_hit(KEY_1) or inp.key_hit(KEY_KP_1) or (ph.has("burst") and not ph.has("back")): hit = 0
	elif inp.key_hit(KEY_2) or inp.key_hit(KEY_KP_2) or ph.has("random"): hit = 1
	elif inp.key_hit(KEY_3) or inp.key_hit(KEY_KP_3) or ph.has("back"): hit = 2
	elif inp.key_hit(KEY_4) or inp.key_hit(KEY_KP_4) or (ph.has("dash") and not ph.has("confirm")): hit = 3
	for i in 4:
		if inp.tapped(btn(i)): hit = i
	if hit >= 0 and hit < 3:
		if can_skill(g, hit): _send(g, "s", hit)
		else: app.snd.play("tick", 0.1)
	if not can_haz(g): d.place = false
	elif hit == 3:
		if d.place: _place(g, aim_at(app, g))
		d.place = not d.place
	elif d.place:
		for q in inp.taps:
			if q.y < btn(0).position.y and q.y > 40.0:
				_place(g, q)
				d.place = false
				break

static func _place(g, q: Vector2) -> void:
	_send(g, "h", q.x, q.y)

## 기믹을 놓을 자리: 마우스가 화면 위에 있으면 그곳, 아니면 도전자의 자리
static func aim_at(app, g) -> Vector2:
	var m: Vector2 = app.inp.mouse
	if not app.inp.touch_seen and m.x >= 0.0 and m.x <= g.W and m.y > 40.0 and m.y < btn(0).position.y: return m
	var p = foe(g)
	return Vector2(p.x, p.y)

## 도전자의 기체
static func foe(g):
	for p in g.players:
		if not p.gone: return p
	return g.players[0]

# ══ 혼자 할 때: 도전자 봇과 보스 봇
## 이번 걸음의 기체 조작. 혼자서 보스를 맡았으면 봇이 도전자를 몰고, 도전자면 봇이 보스를 맡는다
static func control(g, c: Dictionary) -> Dictionary:
	var d: Dictionary = g.duel
	if not d.solo: return c
	if d.side == "ch":
		ai(g)
		return c
	# 사람처럼 조금 늦게: 정한 방향을 잠깐 이어 간다
	d.ai_t -= g.dt
	if d.ai_t <= 0.0 or not d.has("bot"):
		d.ai_t = C.DUEL.bot_react
		d.bot = Bot.decide(g, g.me)
	else:
		d.bot.dash = false
		d.bot.burst = false
	return d.bot

static func ai(g) -> void:
	var d: Dictionary = g.duel
	var e = g.boss
	if e == null or e.state != "fight" or g.dead: return
	var p = foe(g)
	d.ai_t -= g.dt
	if d.ai_t <= 0.0:   # 도전자 위로 따라가되 가끔 비켜선다
		d.ai_t = 0.6 + g.rng.randf() * 0.8
		d.ai_x = p.x + (g.rng.randf() - 0.5) * 120.0
	if not d.own: d.tx = clampf(move_toward(d.tx, d.ai_x, C.DUEL.sp * 0.7 * g.dt), C.DUEL.edge, g.W - C.DUEL.edge)
	d.fire = true
	var can: Array = range(3).filter(func(i): return can_skill(g, i))
	if not can.is_empty():
		command(g, "s", can[g.rng.randi() % can.size()], 0.0)
	elif can_haz(g) and (d.act < 0 or d.at > 2.0):
		command(g, "h", p.x + (g.rng.randf() - 0.5) * 70.0, p.y - g.rng.randf() * 40.0)

# ══ 그리기 (hud.gd 가 부른다)
static func draw_boss(app, g) -> void:
	var ui = app.ui
	var d: Dictionary = g.duel
	var col := Color(g.boss.def.color) if g.boss else Color.WHITE
	var p = foe(g)
	# 도전자의 버스트가 얼마나 찼나
	var y: float = btn(0).position.y - 7.0
	ui.rect(4, y, C.W - 8.0, 4, Color("08060c"))
	ui.rect(5, y + 1, roundf((C.W - 10.0) * p.gauge / 100.0), 2, Color("ff8ab8") if p.gauge >= 100.0 else Color("5fb4ff"))
	var pc: bool = not app.inp.touch_seen
	for i in 5:
		var r := btn(i)
		var ok := false
		var wait := 0.0
		var name := ""
		var key := ""
		if i < 3:
			ok = can_skill(g, i)
			wait = maxf(d.cd[i], d.gap) if d.act != i else 0.0
			name = BOSSES[d.boss].names[i]
			key = str(i + 1)
		elif i == 3:
			ok = can_haz(g)
			wait = d.hz
			name = "기믹"
			key = "4"
		else:
			ok = true
			name = "쏘기"
			key = "Sp"
		var on: bool = (i < 3 and d.act == i) or (i == 3 and d.place) or (i == 4 and d.fire)
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else (col if ok else Color("4a4060")), Color(col.darkened(0.6), 0.9) if on else Color(0.06, 0.04, 0.1, 0.8))
		var tc := Color.WHITE if ok or on else Color("8a7a9a")
		var cx: float = r.get_center().x
		var top := key if pc else ""
		if i < 3 and not opened(g, i): top = "체력 절반"
		elif on and i < 3: top = "%.0f" % ceilf(maxf(0.0, C.DUEL.skill + C.DUEL.wind - d.at))
		elif wait > 0.0 and i < 4: top = "%.0f" % ceilf(wait)
		elif i < 3 and d.last == i and d.act < 0: top = "연달아 못 씀"
		ui.text(top, cx, r.position.y + 3, {"size": "s", "align": "center", "color": Color("ffe46a") if on else Color("b8a8c8")})
		ui.text(name, cx, r.position.y + (16 if top != "" else 10), {"size": "s", "align": "center", "color": tc})
	if d.place:
		var q := aim_at(app, g)
		ui.rect(q.x - 9, q.y, 19, 1, Color("ffb07a"))
		ui.rect(q.x, q.y - 9, 1, 19, Color("ffb07a"))
		ui.text("놓을 자리를 누르세요" if app.inp.touch_seen else "누르거나 4를 한 번 더", q.x if q.x > 60 and q.x < C.W - 60 else C.W / 2.0, q.y + 14, {"size": "s", "align": "center", "color": Color("ffb07a")})
