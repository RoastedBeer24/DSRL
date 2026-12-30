# 플레이 장면: 런을 굴리고, 소리·이야기·코옵 통신을 잇고, HUD 를 그린다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Bg = preload("res://game/run/bg.gd")
const D = preload("res://game/run/draw.gd")
const Story = preload("res://game/core/story.gd")
const Hud = preload("res://game/scenes/hud.gd")
const Dialogue = preload("res://game/scenes/dialogue.gd")
const Cutin = preload("res://game/scenes/cutin.gd")
const Owned = preload("res://game/scenes/owned.gd")
const Duel = preload("res://game/content/duel.gd")
const Bestiary = preload("res://game/content/bestiary.gd")
const OWN_Y := 262.0        # 방장이 멈춘 동안 보유 카드가 시작하는 높이

const IDLE := {"ax": 0, "ay": 0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.ZERO, "burst": false, "pause": false}

var app
var g
var bg
var dim_bg = null          # 최종보스가 연 차원의 배경 (원래 배경 위에 스며든다)
var dim_bg_id := ""
var dim_old = null         # 바로 앞에 열렸던 차원 (사라지는 중)
var dim_a := 0.0
var dim_old_a := 0.0
var t := 0.0
var bg_t := 0.0           # 배경 시간 (시간 정지 중에는 서 있다)
var tick_t := 0.0         # 시간 정지 중 초침 소리
var coop := false
var story_q = null        # 곧 띄울 대화 { t, lines, done }
var banner = null         # 페이즈가 바뀔 때의 한마디 { lines, i, line, t, boss }. 여러 줄이면 차례로 넘어간다 (싸움은 멈추지 않는다)
var mid_card = null       # 중간보스가 나올 때 이름표 { def, t }
var notice := ""          # 화면 위쪽 알림 (코옵: 상대가 나감 등)
var notice_t := 0.0
var bonus := 0             # 아직 고르지 않은 노히트 보상 (scenes/upgrade.gd)
var heir := {}             # 방금 받은 최종보스 카드를 알리는 쪽지: { u, t }
var zone_talk := false    # 이 구역의 입장 한마디가 대화 장면으로 나온다 (HUD 는 한마디 상자를 그리지 않는다)
var handled_end := false
var host_paused := false   # 게스트: 방장이 일시정지했다 (둘 다 멈춘다)
var snap_t := 0
var settled := {}          # 끝까지 간 판의 정산 (더 깊은 균열로 내려간 뒤에도 그대로 결과 화면에 나온다)
var hist := {}             # 이번 판의 기록 줄 (내려간 층을 덧붙인다)
var deep_stones := 0       # 더 깊은 균열에서 받은 차원석
var deep_clear := 0        # 돌파한 층
var deep_new := false      # 이 캐릭터의 가장 깊은 층을 새로 썼다
var no_story := false     # 시험용: 이야기 대화를 띄우지 않는다
var track := false        # 시험용: 기체가 보스(없으면 가장 가까운 적)의 x 를 따라간다
var ending_done := false  # 후일담을 이미 띄웠다
var cutin := {}           # 버스트 컷인 (cutin.gd). 내 버스트일 때만, 비어 있으면 없음. t 는 tick 이 센다
var bf := {}              # 지금 보스전에서 내 기체의 기록 (배지): { id, hit, burst, dash }
var route_ws: Array = []  # 이번 판에 지난 세계 id 차례 (판 기록)
var hstop := 0.0          # 페이즈를 끊을 때 잠깐 멈춤 (남은 초)
var fin := {}             # 보스 격파 연출: { x, y, t } (느려지는 동안 빛 고리)
var fights: Array = []    # 이번 판의 보스전 기록 (통계): [보스 id, 걸린 초]
var last_life := false    # 마지막 목숨 경고를 울렸다
var tut = null            # 첫 플레이 안내 (tutorial.gd)
var dn: Array = []        # 피해 숫자 { x, y, v, t }
var dn_hp := {}           # 적 id → 지난번에 본 체력
var dn_t := 0.0
var foe_ids := {}         # 도감이 세는 적 그림 이름
var see_t := 0.0

func _init(a, run) -> void:
	app = a
	g = run
	coop = g.players.size() > 1
	if not g.duel.is_empty(): no_story = true   # 보스 맡기: 이야기 없음
	var snd = app.snd
	snd.duck(false)
	g.on("zoneStart", func(w, _b): _on_zone(w))
	if not coop and not g.rush and g.practice.is_empty() and not g.test_tb and not bool(app.save.d.get("tut_done", false)):
		tut = load("res://game/scenes/tutorial.gd").new(app, self)
	g.on("bossWarn", func(_a, _b):
		snd.music("")
		snd.play("warn"))
	g.on("midWarn", func(_a, _b): snd.play("warn"))
	g.on("bossSpawn", func(e, _b):
		_codex(e.def.id, "met")
		bf = {"id": e.def.id, "hit": false, "burst": false, "dash": false, "t0": g.time, "ph_hit": false, "burst_t": -99.0, "said": {}}
		# 중간보스: 전용 곡은 없다. 구역 곡을 그대로 두고 이름표를 띄운 뒤 짧은 대화
		if e.def.get("mid", false):
			mid_card = {"def": e.def, "t": 0.0}
			_queue_story(e, "meet", Callable())
			return
		snd.music(e.def.get("music", "boss-" + e.def.id))
		_queue_story(e, "meet", Callable()))
	g.on("bossShift", func(e, idx):
		snd.play("shift")
		# 페이즈에 따라 곡이 바뀌는 보스 (니힐: 3페이즈부터)
		var mp: Dictionary = e.def.get("music_phase", {})
		if mp.has(idx): snd.music(mp[idx])
		if app.save.d.display.flash: g.flash = 0.2
		g.shake = 0.4
		hstop = C.HITSTOP
		g.add_fx("burst", e.x, e.y)
		if coop or g.deep_n > 0: return
		var ls: Array = Story.lines(g.me.def.id, e.def.id, "shift%d" % idx, _downs())
		_say(e.def, ls)
		# 전환 대사 뒤에 이어지는 보스의 반응 (버스트로 끝낸 것이 먼저)
		if e.last_src == "burst" or g.time - float(bf.get("burst_t", -99.0)) < C.REACT.burst: _react(e.def, "burst")
		elif not bf.get("ph_hit", true): _react(e.def, "clean")
		bf.ph_hit = false)
	g.on("bossDown", func(e, _b):
		if bf.get("id", "") == e.def.id: fights.append([e.def.id, g.time - float(bf.get("t0", g.time))])
		# 마지막 일격: 잠깐 느려지며 빛 고리가 퍼진다 (중간보스는 짧게)
		fin = {"x": e.x, "y": e.y, "t": 0.0, "dur": C.FINISH.time * (0.5 if e.def.get("mid", false) else 1.0)}
		banner = null
		_codex(e.def.id, "down")
		# 노히트 보상: 구역 보스(최종보스도)를 맞지 않고 쓰러뜨리면 다음 강화 화면에서 다시 뽑기나 제외를 하나 더 받는다. 코옵은 각자 자기 기체 기준
		if not e.def.get("mid", false) and bf.get("id", "") == e.def.id and not bf.hit and not g.dep.noreroll and not g.test_tb: bonus += 1
		_badges(e.def.id)
		snd.play("boom")
		if not e.def.get("mid", false): snd.music("")
		if _queue_story(e, "defeat", func(): g.story_hold = false; g.boss_leave()): g.story_hold = true)
	g.on("bossGone", func(e, _b): g.add_fx("pop", e.x, e.y))
	for q in Bestiary.foe_ids(): foe_ids[q] = true
	g.on("kill", func(e, _b):
		snd.play("pop", 0.06)
		if _count_foes() and foe_ids.has(e.def.get("spr", "")): app.save.d.foes[e.def.spr] = int(app.save.d.foes.get(e.def.spr, 0)) + 1)
	g.on("zoneClear", func(_a, _b): snd.play("clear"))
	g.on("playerHit", func(p, _b):
		if p.local:
			bf.hit = true
			bf.ph_hit = true
			_vibrate(C.DANGER.vib_hit)
			if g.lives == 1 and g.boss != null and g.boss.state in ["fight", "shift"]: _react(g.boss.def, "last")
		snd.play("hurt"))
	g.on("ward", func(p, _b):
		if p.local:
			bf.hit = true
			bf.ph_hit = true
		snd.play("powerup"))
	g.on("bub", func(p, _b):
		if p.local:
			bf.hit = true
			bf.ph_hit = true)   # 물거품이 대신 맞아도 배지에서는 맞은 것 (결계와 같다)
	g.on("playerDown", func(_a, _b):
		snd.play("boom")
		snd.music(""))
	g.on("burst", func(p, _b):
		if p.local:
			bf.burst = true
			bf.burst_t = g.time
		snd.play("burst")
		# 컷인은 내 화면에서 내 버스트에만 (코옵의 상대 버스트는 소리만)
		if p.local and not boss_side():
			cutin = Cutin.make(app, p)
			if not cutin.is_empty(): snd.play("cutin"))
	g.on("dash", func(p, _b):
		if p.local:
			bf.dash = true
			snd.play("dash"))
	g.on("curse", func(_c, p): if p.local: snd.play("hurt"))
	g.on("deny", func(p, _b): if p.local: snd.play("tick"))
	g.on("gaugeFull", func(_a, _b): snd.play("ready"))
	g.on("upgrade", func(_u, p): if p.local: snd.play("powerup"))
	g.on("heal", func(_p, _b): snd.play("powerup"))
	g.on("heir", func(u, p):
		if not p.local: return
		heir = {"u": u, "t": 0.0}
		app.save.d.cards[u.id] = true
		app.save.flush()
		snd.play("powerup"))
	g.on("sfx", func(n, o): snd.play(n, o[0], o[1]))
	g.on("timeStop", func(_a, _b):
		snd.play("timestop")
		tick_t = C.TSTOP.in)
	g.on("timeResume", func(_a, _b):
		snd.play("timeresume")
		g.shake = maxf(g.shake, 0.2))
	if g.zone == 0 and g.ended == "" and g.practice.is_empty() and not g.test_tb: g.ended = "start"   # 첫 구역 앞에서 출발 카드를 고른다
	if g.world: _on_zone(g.world)
	if coop:
		app.net.lost.connect(_on_lost)
		app.net.message.connect(_on_msg)

## 최종보스가 연 차원이 바뀌면 그 세계의 배경을 새로 만들어 서서히 덮는다
func _dim_bg() -> void:
	var dt: float = 1.0 / 60.0
	if g.dim_id != dim_bg_id:
		dim_old = dim_bg; dim_old_a = dim_a
		dim_bg_id = g.dim_id
		dim_bg = Bg.new(preload("res://game/content/index.gd").world(dim_bg_id), 7, true) if dim_bg_id != "" else null
		dim_a = 0.0
	dim_a = move_toward(dim_a, 0.85, dt * 0.9)
	dim_old_a = move_toward(dim_old_a, 0.0, dt * 1.2)

func _on_zone(w) -> void:
	if g.deep_n > 0: no_story = true   # 더 깊은 균열: 이야기는 후일담에서 끝났다
	elif route_ws.is_empty() or route_ws[-1] != w.id: route_ws.append(w.id)
	# 보스 러시: 맵은 니힐 맵으로 고정. 곡은 중간보스 세계의 구역 곡 (구역 보스는 전용 곡)
	var bw = load("res://game/content/index.gd").final_world() if g.rush and not g.is_final else w
	bg = Bg.new(bw, g.zone + 1)
	app.backdrop = Color(bw.bg[1])
	app.queue_redraw()
	app.snd.music(w.music)
	# 구역 보스 곡은 미리 불러 둔다 (바뀌는 순간 끊기지 않게)
	var zb: Dictionary = g.zone_boss if not g.zone_boss.is_empty() else w.boss
	if not g.rush and not g.is_final: bg.set_boss(zb.id)
	load("res://assets/audio/music-%s.ogg" % zb.get("music", "boss-" + zb.id))
	banner = null
	mid_card = null
	handled_end = false
	# 구역 입장 대화 (대본의 _zones 가 줄 배열일 때). 코옵에서는 나오지 않는다
	zone_talk = false
	if not coop and not no_story and not g.test_tb and not g.rush:
		var zls: Array = Dialogue.speakers(app, Story.zone_lines(g.me.def.id, w.id), {})
		if not zls.is_empty():
			zone_talk = true
			if not (app.save.d.dialogue.skip_seen and zls.all(func(l): return app.save.d.seen.has(l.id))):
				story_q = {"t": C.ZONE_TALK_DELAY, "lines": zls, "boss": {}, "done": Callable()}

## 도감 기록: 보스를 만났다(met) / 쓰러뜨렸다(down, 쓰러뜨린 내 캐릭터도 적는다). 코옵에서도 각자 자기 기기에 적는다
func _codex(id: String, kind: String) -> void:
	if g.test_tb: return   # 콘솔 테스트 전투는 도감·격파(해금 조건)에 적지 않는다. 보스 러시는 적는다(배지·최고 점수·심도는 따로 뺀다)
	var cx: Dictionary = app.save.d.codex
	if not cx.has(id): cx[id] = {"met": 0, "down": 0, "by": []}
	var r: Dictionary = cx[id]
	r[kind] = int(r.get(kind, 0)) + 1
	if kind == "down":
		var by: Array = r.get("by", [])
		if not by.has(g.me.def.id): by.append(g.me.def.id)
		r.by = by
	app.save.flush()

## 적·기믹 도감에 적는 판인가 (시험장·미리보기·테스트 전투·보스 맡기는 아니다)
func _count_foes() -> bool:
	return not g.test_tb and g.lab.is_empty() and g.duel.is_empty()

## 화면에 나온 적과 기믹을 도감에 적는다 (0.5초마다. 양쪽 기기에서 각자, 저장은 다른 기록과 함께)
func _see(dt: float) -> void:
	see_t -= dt
	if see_t > 0.0 or not _count_foes(): return
	see_t = 0.5
	var d: Dictionary = app.save.d
	for e in g.foes:
		var sp: String = e.def.get("spr", "")
		if not e.dead and foe_ids.has(sp) and not d.foes.has(sp) and e.y > 0.0: d.foes[sp] = 0
	if g.env.get("tip", "") != "": d.envs[g.env.tip] = true

## 배지: 보스를 쓰러뜨렸을 때 내 기체의 이번 보스전 기록으로 (보스 러시·연습·테스트 전투는 빼고, 코옵은 넣는다).
## 같은 배지는 더 높은 심도에서 따면 심도만 갱신된다. 처음 딴 배지마다 차원석
func _badges(id: String) -> void:
	if g.test_tb or g.rush or bf.get("id", "") != id: return
	var d: Dictionary = app.save.d
	var me_id: String = g.me.def.id
	var byb: Dictionary = d.badges.get(id, {})
	var mine: Dictionary = byb.get(me_id, {})
	var got: Array = []
	var fresh := 0
	for b in C.BADGES:
		var ok: bool = b.id == "down" or (b.id == "nohit" and not bf.hit) or (b.id == "noburst" and not bf.burst) or (b.id == "nodash" and not bf.dash)
		if not ok: continue
		if not mine.has(b.id):
			fresh += 1
			got.append(b.name)
			mine[b.id] = g.depth
		elif g.depth > int(mine[b.id]):
			got.append("%s ★%d" % [b.name, g.depth])
			mine[b.id] = g.depth
	byb[me_id] = mine
	d.badges[id] = byb
	bf = {}
	if got.is_empty(): return
	d.stones = int(d.stones) + fresh * C.BADGE_STONES
	app.save.flush()
	notice = "배지: %s%s" % [", ".join(got), " (+%d 차원석)" % (fresh * C.BADGE_STONES) if fresh > 0 else ""]
	notice_t = 4.0

## 이번 판에 쓰러뜨린 보스 id 들 (대사가 달라지는 데 쓴다)
func _downs() -> Array:
	return fights.map(func(f): return f[0])

## 마지막에 쓰러뜨린 보스 (니힐 또는 갈림길에서 고른 히든 보스)
func _last_boss() -> String:
	return "nihil" if g.route == "" else str(load("res://game/content/index.gd").world(g.route).boss.id)

## 이야기 대화를 예약한다. 코옵에서는 나오지 않는다. 예약했으면 true.
func _queue_story(e, kind: String, done: Callable) -> bool:
	if coop or no_story: return false
	var ls: Array = Story.lines(g.me.def.id, e.def.id, kind, _downs())
	if ls.is_empty(): return false
	if app.save.d.dialogue.skip_seen and ls.all(func(l): return app.save.d.seen.has(l.id)): return false
	story_q = {"t": C.STORY_DELAY, "lines": Dialogue.speakers(app, ls, e.def), "boss": e.def, "done": done}
	return true

## 싸움을 멈추지 않고 지나가는 말. 이미 나오는 말이 있으면 그 뒤에 잇는다
func _say(boss: Dictionary, ls: Array) -> void:
	if ls.is_empty(): return
	if banner != null and banner.boss.id == boss.id and not str(ls[0].id).contains("-shift"):
		banner.lines = banner.lines + ls
		return
	banner = {"lines": ls, "i": -1, "t": 0.0, "boss": boss}
	_banner_next()

## 싸움 중 보스의 반응 (Story.REACTS). 한 보스전에서 상황마다 한 번. 코옵에서는 나오지 않는다
func _react(boss: Dictionary, kind: String) -> void:
	if coop or no_story or bf.get("said", {}).has(kind): return
	var ls: Array = Story.react(g.me.def.id, boss.id, kind)
	if ls.is_empty() or (app.save.d.dialogue.skip_seen and app.save.d.seen.has(ls[0].id)): return
	bf.said[kind] = true
	_say(boss, ls)

## 페이즈 전환 한마디를 다음 줄로. 다 했으면 지운다
func _banner_next() -> void:
	banner.i += 1
	if banner.i >= banner.lines.size():
		banner = null
		return
	var l: Dictionary = banner.lines[banner.i]
	banner.line = l
	banner.t = 0.0
	banner.dur = C.BANNER.base + l.text.length() * C.BANNER.per_char
	app.snd.voice(l.voice)
	app.save.d.seen[l.id] = true

## 이 장면을 떠날 때 부른다. 통신 신호와 런의 사건 연결을 끊는다 (안 끊으면 끝난 장면이 계속 반응한다).
func leave() -> void:
	if coop and app.net.lost.is_connected(_on_lost): app.net.lost.disconnect(_on_lost)
	if coop and app.net.message.is_connected(_on_msg): app.net.message.disconnect(_on_msg)
	g._handlers.clear()

## 게스트: 방장의 일시정지 알림
func _on_msg(kind: String, data) -> void:
	if kind == "pause" and g.mode == "guest": host_paused = bool(data)

## 호스트: 일시정지를 상대에게 알린다 (pause.gd 가 열고 닫을 때)
func send_pause(on: bool) -> void:
	if coop and g.mode == "host" and app.net.coop(): app.net.send("pause", on)

func _on_lost() -> void:
	host_paused = false
	if g.ended == "won" or g.ended == "lost": return   # 런이 끝나 정리하는 중
	if g.mode == "guest":
		leave()
		app.net.close()
		app.replace(load("res://game/scenes/notice.gd").new(app, "호스트와 연결이 끊어졌습니다."))
	elif not g.duel.is_empty():   # 보스 맡기: 혼자 이어 갈 수 없으니 방으로
		leave()
		app.replace(load("res://game/scenes/title.gd").new(app))
		app.push(load("res://game/scenes/lobby.gd").new(app, true))
	else:
		for p in g.players:
			if not p.local: p.gone = true
		notice = "상대가 나갔습니다. 혼자 이어 갑니다."
		notice_t = 4.0

## 통신으로 받은 것을 런에 반영한다.
func pump_in() -> void:
	if not coop: return
	var net = app.net
	if g.mode == "guest":
		for e in net.in_events: g.apply_event(e)
		net.in_events.clear()
		if net.snap != null:
			g.apply_snapshot(net.snap)
			net.snap = null
	else:
		for r in net.in_reqs:
			if r[0] == "up": g.apply_upgrade(g.players[1], r[1])
			else: g.apply_request(1, r)
		net.in_reqs.clear()
		if net.gstate != null:
			g.apply_guest_state(1, net.gstate)
			net.gstate = null

## 이번 갱신에 쌓인 것을 상대에게 보낸다.
func pump_out() -> void:
	if not coop or not app.net.coop():
		g.out.clear(); g.req.clear()
		return
	var net = app.net
	snap_t += 1
	if g.mode == "host":
		if not g.out.is_empty():
			net.send("ev", g.out.duplicate())
			g.out.clear()
		if snap_t % 2 == 0: net.send_fast("snap", g.snapshot())
	else:
		if not g.req.is_empty():
			net.send("req", g.req.duplicate())
			g.req.clear()
		if snap_t % 2 == 0: net.send_fast("gs", g.guest_state())

func update(dt: float) -> void:
	var c: Dictionary = app.inp.controls()
	# 코옵에서 방장이 멈춘 동안 게스트는 메뉴를 열 수 없다
	if c.pause and g.ended == "" and not host_paused:
		if boss_side(): g.duel.fire = false
		app.push(load("res://game/scenes/pause.gd").new(app, self))
		return
	# 멈춘 동안 보유 카드를 볼 수 있다. 방장이 이어 가면 창이 닫힌다
	if host_paused and Owned.tap(app, g.me, OWN_Y, func(dt2):
		tick(dt2, IDLE)
		if not host_paused: app.pop()): return
	if boss_side() and not host_paused:
		Duel.read(app, g, c)
		c = IDLE
	tick(dt, c)

## 보스 맡기에서 이 기기가 보스를 맡았나
func boss_side() -> bool:
	return g.duel.get("side", "") == "boss"

## 한 걸음. 코옵에서는 메뉴가 떠 있어도 계속 불린다 (조작만 빈 값).
func tick(dt: float, c: Dictionary) -> void:
	t += dt
	notice_t = max(0.0, notice_t - dt)
	if not heir.is_empty():
		heir.t += dt
		if heir.t > C.HEIR_CARD: heir = {}
	if not cutin.is_empty():
		cutin.t += dt
		if cutin.t >= C.CUTIN.time: cutin = {}
	app.buttons_on = true
	app.burst_fill = g.me.gauge / 100.0
	app.burst_icon = "icon-burst-" + g.me.def.id
	app.btn_only = ["pause"] if boss_side() else []
	if host_paused:   # 방장이 멈췄다: 아무것도 움직이지 않는다
		app.buttons_on = false
		return
	pump_in()
	if g.world == null:
		pump_out()
		return
	if hstop > 0.0:   # 페이즈를 끊는 순간 잠깐 멈춘다
		hstop -= dt
		pump_out()
		return
	# 보스 격파 연출: 처음엔 느리게, 점점 제 빠르기로
	var gdt := dt
	if not fin.is_empty():
		fin.t += dt
		var k: float = clampf(fin.t / fin.dur, 0.0, 1.0)
		gdt = dt * lerpf(C.FINISH.scale, 1.0, k * k)
		app.snd.tempo(lerpf(0.7, 1.0, k))
		if k >= 1.0:
			fin = {}
			app.snd.tempo(1.0)
	_danger()
	dt = gdt
	_dmg_numbers(dt)
	_see(dt)
	if track:
		var tgt = g.boss if g.boss else g.nearest(g.me.x, g.me.y)
		if tgt: g.me.x = clamp(tgt.x, 8.0, C.W - 8.0)
	g.update(dt, c if g.duel.is_empty() else Duel.control(g, c))
	if tut != null:
		tut.update(dt, c)
		if tut.done: tut = null
	pump_out()
	_tstop_sound(dt)
	if banner:
		banner.t += dt
		if banner.t > banner.dur: _banner_next()
	if mid_card:
		mid_card.t += dt
		if mid_card.t > C.MIDBOSS.card: mid_card = null
	if story_q:
		story_q.t -= dt
		if story_q.t <= 0.0:
			var q: Dictionary = story_q
			story_q = null
			mid_card = null   # 중간보스 이름표는 대화가 뜨면 거둔다
			app.push(Dialogue.new(app, g.me.def, q.boss, q.lines, q.done, g.me.look))
	if g.ended != "" and not handled_end:
		handled_end = true
		if g.ended == "zoneClear" and g.deep_n > 0: _deep_gain()
		if g.ended == "zoneClear": app.push(load("res://game/scenes/upgrade.gd").new(app, self))
		elif g.ended == "midPick": app.push(load("res://game/scenes/upgrade.gd").new(app, self, true))
		elif g.ended == "start": app.push(load("res://game/scenes/upgrade.gd").new(app, self, false, true))
		else: _finish()

## 피해 숫자: 일정 간격마다 적 체력이 줄어든 만큼을 띄운다 (설정에서 켠다. 게스트도 받은 체력으로 똑같이)
func _dmg_numbers(dt: float) -> void:
	for n in dn: n.t += dt
	dn = dn.filter(func(n): return n.t < C.DMGNUM.life)
	if not app.save.d.display.get("dmgnum", false): return
	dn_t += dt
	if dn_t < C.DMGNUM.gap: return
	dn_t = 0.0
	var seen := {}
	for e in g.foes:
		if e.dead: continue
		seen[e.id] = true
		var was: float = dn_hp.get(e.id, e.mx)
		if was - e.hp >= 0.5 and dn.size() < 40: dn.append({"x": e.x + randf_range(-6.0, 6.0), "y": e.y - e.r, "v": was - e.hp, "t": 0.0})
		dn_hp[e.id] = e.hp
	for id in dn_hp.keys():
		if not seen.has(id): dn_hp.erase(id)

## 시간 정지의 소리: 물결이 덮는 동안 브금이 늘어지다 멈추고, 멈춘 동안 초침이 똑딱이고, 다시 흐르면 제 빠르기로
func _tstop_sound(dt: float) -> void:
	var v: Dictionary = g.tstop_view()
	if v.is_empty():
		bg_t += dt
		app.snd.tempo(1.0)
		return
	if not g.frozen: bg_t += dt * (1.0 - clampf(v.r / 560.0, 0.0, 1.0))
	var ti: float = C.TSTOP.in
	var hold: float = g.tstop.hold
	if v.t < ti: app.snd.tempo(lerpf(1.0, C.TSTOP.pitch, v.t / ti))
	elif v.t < ti + hold:
		app.snd.tempo(0.0)
		tick_t -= dt
		if tick_t <= 0.0:
			tick_t = 0.5
			app.snd.play("tick", 0.1)
	else: app.snd.tempo(lerpf(C.TSTOP.pitch, 1.0, clampf((v.t - ti - hold) / C.TSTOP.out, 0.0, 1.0)))

func _finish() -> void:
	if not g.duel.is_empty():   # 보스 맡기: 역할 교대 또는 결과
		leave()
		load("res://game/scenes/duel.gd").after(app, g)
		return
	if not g.practice.is_empty():   # 보스 연습: 보상 없이 연습 고르기로 (다시 하기·나가기). 코옵은 방으로
		leave()
		app.replace(load("res://game/scenes/title.gd").new(app))
		if coop: app.push(load("res://game/scenes/lobby.gd").new(app, true, false, g.practice))
		else: app.push(load("res://game/scenes/practice.gd").new(app, g.practice, "승리" if g.ended == "test" else "패배"))
		return
	if g.test_tb:   # 콘솔 테스트 전투: 보상 없이 타이틀 화면으로
		leave()
		var tt = load("res://game/scenes/title.gd").new(app)
		tt._say("테스트 전투 %s" % ("승리" if g.ended == "test" else "패배"))
		app.replace(tt)
		return
	# 후일담: 혼자서 끝까지 갔을 때, 결과 화면 앞에. 히든 보스를 쓰러뜨린 판은 전용 후일담이 있으면 그것, 없으면 니힐과 같은 것
	if g.ended == "won" and not coop and not no_story and not g.rush and not ending_done:
		ending_done = true
		var els: Array = Dialogue.staged(app, Story.ending(g.me.def.id, _last_boss(), _downs()))
		if not els.is_empty() and not (app.save.d.dialogue.skip_seen and els.all(func(l): return app.save.d.seen.has(l.id))):
			app.push(Dialogue.new(app, g.me.def, {}, els, _finish, g.me.look))
			return
	if settled.is_empty(): _settle()
	# 더 깊은 균열·러시 이어 가기: 끝까지 간 판이면 마칠지 더 갈지 고른다
	if g.ended == "won":
		app.push(load("res://game/scenes/deeper.gd").new(app, self))
		return
	close_run()

## 정산: 차원석·심도·최고 점수·기록·통계를 적는다. 한 판에 한 번 (더 깊은 균열로 내려가기 전에)
func _settle() -> void:
	var won: bool = g.ended == "won"
	var s: Dictionary = app.save.d
	var stones := int(g.zone * C.STONES.per_zone + g.score * C.STONES.per_score + (C.STONES.clear if won else 0))
	if g.rush: stones = int(stones * C.RUSH.stones)
	stones = int(stones * (1.0 + C.DEPTH.stones * g.depth))
	# 심도: 지금 연 가장 깊은 단계로 끝까지 가면 다음 단계가 열린다 (처음 끝까지 가면 심도 1). 보스 러시로는 열리지 않는다
	var depth_up := 0
	if won and not g.rush and g.depth >= int(s.depth_max) and int(s.depth_max) < C.DEPTH.max:
		s.depth_max = int(s.depth_max) + 1
		depth_up = s.depth_max
	var best: bool = g.score > int(s.best) and not g.rush
	s.stones = int(s.stones) + stones
	if not g.rush: s.best = max(int(s.best), g.score)
	_history(won, stones)
	_stats(won)
	var rr := _rush_rec(won) if g.rush and not coop else {}
	app.save.flush()
	settled = {"won": won, "score": g.score, "best": best, "stones": stones, "depth_up": depth_up, "rush_rec": rr, "zone": g.zone, "final": g.is_final, "time": int(g.time)}

## 더 깊은 균열의 한 층을 돌파했다: 차원석과 기록을 바로 적는다 (그 뒤에 쓰러지거나 나가도 남는다)
func _deep_gain() -> void:
	var d: Dictionary = app.save.d
	var v := int((C.RUSH.deep_stones if g.rush else C.DEEPER.stones) * (1.0 + C.DEPTH.stones * g.depth))
	d.stones = int(d.stones) + v
	deep_stones += v
	deep_clear = g.deep_n
	hist.deep = deep_clear
	hist.stones = int(settled.stones) + deep_stones
	if g.rush:   # 러시 기록은 따로: 캐릭터·심도마다 이어 간 가장 먼 단계
		if not coop:
			var rec: Dictionary = d.rush_rec.get(g.me.def.id, {}).get(str(g.depth), {})
			if deep_clear > int(rec.get("deep", 0)):
				deep_new = true
				rec.deep = deep_clear
		app.save.flush()
		return
	d.deep.best = maxi(int(d.deep.best), deep_clear)
	var was: Dictionary = d.deep.by.get(g.me.def.id, {})
	if deep_clear > int(was.get("n", 0)):
		deep_new = true
		d.deep.by[g.me.def.id] = {"n": deep_clear, "depth": g.depth, "score": g.score, "picked": g.me.picked.duplicate(), "at": int(Time.get_unix_time_from_system())}
	app.save.flush()

## 판을 닫고 결과 화면으로
func close_run() -> void:
	# 코옵은 연결을 끊지 않는다: 결과 화면에서 둘 다 방으로 돌아가 다시 시작할 수 있다
	leave()
	var who: Array = []
	for p in g.players: who.append({"name": p.name if p.name != "" else p.def.name, "color": p.def.color, "me": p.local})
	var res := settled.duplicate()
	res.merge({"char": g.me.def, "look": g.me.look, "picked": g.me.picked, "coop": coop, "rush": g.rush, "stats": g.stats(), "who": who, "depth": g.depth, "time": int(g.time), "clear_time": int(settled.get("time", g.time)), "again": [g.me.def.id, g.depth, g.rush] if can_restart() else [],
		"deep": g.deep_n, "deep_clear": deep_clear, "deep_new": deep_new}, true)
	res.stones += deep_stones
	app.replace(load("res://game/scenes/result.gd").new(app, res))

## 위험 신호: 마지막 목숨이 되는 순간 경고음과 진동 (가장자리 붉은 빛은 draw)
func _danger() -> void:
	var on: bool = g.lives == 1 and g.ended == "" and not g.dead and not boss_side()
	if on and not last_life:
		app.snd.play("danger")
		_vibrate(C.DANGER.vib_last)
	last_life = on

## 휴대폰 진동 (설정에서 끌 수 있다)
func _vibrate(ms: int) -> void:
	if not OS.has_feature("mobile") or not bool(app.save.d.touch.get("vibrate", true)): return
	Input.vibrate_handheld(ms)

## 같은 캐릭터·심도·모드로 바로 다시 (혼자 하는 일반 판·보스 러시만)
static func restart(app, ch_id: String, depth: int, rush: bool) -> void:
	var Index = load("res://game/content/index.gd")
	var Run = load("res://game/run/run.gd")
	var ch = Index.formed(app.save.d, Index.character(ch_id))
	app.replace(load("res://game/scenes/play.gd").new(app, Run.new(app, [ch], randi(), "solo", 0, [app.save.d["name"]], [], rush, {"depth": depth})))

func can_restart() -> bool:
	return not coop and g.practice.is_empty() and not g.test_tb

## 보스 러시 기록: 캐릭터·심도마다 최고 점수와 가장 빠른 완주. 새 기록이면 사전에 표시
func _rush_rec(won: bool) -> Dictionary:
	var d: Dictionary = app.save.d
	var byc: Dictionary = d.rush_rec.get(g.me.def.id, {})
	var key := str(g.depth)
	var rec: Dictionary = byc.get(key, {})
	var out_ := {"score": int(rec.get("score", 0)), "time": int(rec.get("time", 0)), "new_score": false, "new_time": false}
	if g.score > out_.score:
		rec.score = g.score
		out_.new_score = true
	if won and (out_.time <= 0 or int(g.time) < out_.time):
		rec.time = int(g.time)
		out_.new_time = true
	byc[key] = rec
	d.rush_rec[g.me.def.id] = byc
	return out_

## 통계: 1구역 이상 돌파한 판만 (일반·코옵. 러시도 보스전 시간은 센다)
func _stats(won: bool) -> void:
	if g.zone < 1 and not won: return
	var d: Dictionary = app.save.d
	var st: Dictionary = d.stats.get(g.me.def.id, {})
	if not g.rush:
		st.runs = int(st.get("runs", 0)) + 1
		st.clears = int(st.get("clears", 0)) + (1 if won else 0)
		st.zones = int(st.get("zones", 0)) + g.zone
		st.time = int(st.get("time", 0)) + int(g.time)
	var bs: Dictionary = st.get("boss", {})
	for f in fights:
		var b: Dictionary = bs.get(f[0], {"n": 0, "sum": 0.0, "max": 0.0})
		b.n = int(b.n) + 1
		b.sum = float(b.sum) + f[1]
		b.max = maxf(float(b.max), f[1])
		bs[f[0]] = b
	st.boss = bs
	var pk: Dictionary = st.get("picks", {})
	for id in g.me.up:
		if int(g.me.up[id]) > 0: pk[id] = int(pk.get(id, 0)) + 1
	st.picks = pk
	d.stats[g.me.def.id] = st

## 판 기록: 1구역 이상 돌파한 판만 남긴다 (최근 것이 앞, C.HISTORY_MAX 개까지)
func _history(won: bool, stones: int) -> void:
	if g.zone < 1 and not won: return
	var Index = load("res://game/content/index.gd")
	var killer := ""
	if not won:
		if g.boss: killer = g.boss.def.name
		elif g.world: killer = "%s의 적" % g.world.name
	var mine: Dictionary = {}
	var st: Array = g.stats()
	if g.me.idx < st.size(): mine = st[g.me.idx].duplicate()
	mine.erase("tl")
	var mate := ""
	for p in g.players:
		if not p.local: mate = "%s (%s)" % [p.name if p.name != "" else p.def.name, p.def.name]
	var ent := {
		"at": int(Time.get_unix_time_from_system()), "mode": "rush" if g.rush else ("coop" if coop else "solo"),
		"char": g.me.def.id, "look": g.me.look, "depth": g.depth, "worlds": route_ws.duplicate(),
		"picked": g.me.picked.duplicate(), "won": won, "killer": killer, "zone": g.zone, "final": g.is_final,
		"score": g.score, "stones": stones, "time": int(g.time), "st": mine, "mate": mate,
	}
	hist = ent
	var h: Array = app.save.d.get("history", [])
	h.push_front(ent)
	while h.size() > C.HISTORY_MAX: h.pop_back()
	app.save.d.history = h

func _draw_dmg(_c: CanvasItem) -> void:
	for n in dn:
		var k: float = n.t / C.DMGNUM.life
		app.ui.text(str(int(round(n.v))), n.x, n.y - k * C.DMGNUM.rise, {"size": "s", "align": "center", "color": Color("ffe9a0"), "alpha": 1.0 - k * k})

func draw(c: CanvasItem) -> void:
	if bg == null:
		app.ui.text("연결 중…", C.W / 2, 220, {"align": "center"})
		return
	var sh := Vector2.ZERO
	if g.shake > 0.0 and app.save.d.display.shake:
		var sa: int = 1 if int(app.save.d.display.get("shake_lv", 2)) <= 1 else 2
		sh = Vector2(randi_range(-sa, sa), randi_range(-sa, sa))
	# 배경은 맨 아래 층에 그린다 (빛 번짐 층이 배경과 본체 사이에 끼도록)
	var bgt: float = bg_t
	bg.follow(g.phase, 1.0 / 60.0)
	_dim_bg()
	var db = dim_bg; var da := dim_a; var dob = dim_old; var doa := dim_old_a
	var bdim: float = clampf(float(app.save.d.display.get("dim", 0.0)), 0.0, 0.5)
	app.ui.under.append(func(c2: CanvasItem):
		c2.draw_set_transform(sh, 0.0, Vector2.ONE)
		bg.draw(c2, bgt)
		if dob and doa > 0.0: dob.draw(c2, bgt, doa)
		if db and da > 0.0:
			db.draw(c2, bgt, da)
			# 균열의 보랏빛이 옅게 남는다
			c2.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.42, 0.18, 0.62, 0.12 * da))
		if bdim > 0.0: c2.draw_rect(Rect2(-4, -4, C.W + 8, C.H + 8), Color(0, 0, 0, bdim))   # 설정: 배경 어둡게
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	D.off = sh
	c.draw_set_transform(sh, 0.0, Vector2.ONE)
	D.mine_k = clampf(float(app.save.d.display.get("mine", 1.0)), 0.2, 1.0) if g.tstop_view().is_empty() else 1.0   # 멈춘 시간에는 잿빛 화면과 겹치므로 그대로 그린다
	D.field(c, g)
	D.mine_k = 1.0
	_draw_dmg(c)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	D.off = Vector2.ZERO
	if g.flash > 0.0 and app.save.d.display.flash: c.draw_rect(Rect2(0, 0, C.W, C.H), Color(1, 1, 1, g.flash * 2.0))
	_draw_fin(c)
	_draw_danger(c)
	# 시간 정지: 화면을 잿빛으로 하고(main.gd gray), 시계판·시전자·기체·HUD 는 그 위에 색 그대로
	var tv: Dictionary = g.tstop_view()
	if not tv.is_empty() and app.ui.top:
		app.ui.gray = {"x": tv.x, "y": tv.y, "r": tv.r, "band": C.TSTOP.band}
		app.ui.post.append(func(c2: CanvasItem):
			D.off = sh
			c2.draw_set_transform(sh, 0.0, Vector2.ONE)
			D.tstop_post(c2, g, tv)
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			D.off = Vector2.ZERO
			var oc = app.ui.c
			app.ui.c = c2
			Hud.draw(app, g, self)
			_draw_cutin(c2)
			app.ui.c = oc)
		return
	Hud.draw(app, g, self)
	if tut != null: tut.draw()
	_draw_cutin(c)
	if host_paused:
		app.ui.dim(0.55)
		app.ui.text("일시정지", C.W / 2, 200, {"size": "l", "align": "center"})
		app.ui.text("방장이 게임을 멈췄습니다", C.W / 2, 232, {"size": "s", "align": "center", "color": Color("ffb8a0")})
		Owned.draw(app.ui, g.me, OWN_Y)

## 컷인은 HUD 위에. 고정 간격 시간에 남은 조각(app.acc)을 더해 화면 주사율로 부드럽게 (맨 위 장면일 때만: 일시정지 중에는 선다)
func _draw_cutin(c: CanvasItem) -> void:
	if cutin.is_empty(): return
	Cutin.draw(c, app, cutin, cutin.t + (app.acc if app.ui.top else 0.0))

func test(cmd: String) -> void:
	if cmd == "nostory":
		no_story = not no_story
		return
	if cmd.begins_with("dims-"):   # 최종보스가 열 차원 순서를 정한다 (예: dims-desert-scifi-youkai)
		if g.boss: g.boss.dims = Array(cmd.substr(5).split("-"))
		return
	if cmd.begins_with("echo-"):   # 최종보스가 그 보스의 메아리만 부른다 (예: echo-loki)
		var src: Dictionary = preload("res://game/content/worlds/rift.gd").SRC
		for wid in src:
			if g.boss and src[wid].has(cmd.substr(5)):
				g.boss.dims = [wid]
				g.boss.eord = [src[wid].find(cmd.substr(5))]
		return
	if cmd.begins_with("floor-"):   # 최종보스를 바닥으로 보내고 그 히든 보스의 하늘만 연다 (예: floor-siferbia, floor-siferbia-alt)
		var fl = preload("res://game/content/worlds/nihil_floor.gd")
		for i in fl.SRC.size():
			if g.boss and fl.SRC[i][1] == cmd.get_slice("-", 1):
				g.boss.hp = g.boss.mx * 0.1
				g.boss.v.fforce = i
				g.boss.v.falt = cmd.ends_with("-alt")
				g.boss.v.fl_low = true
				if g.boss.v.has("fl0"):   # 이미 바닥이면 곧바로 그 하늘로 넘긴다
					g.boss.v.fl0 = g.boss.pt - fl.F.calm[1]
					g.boss.v.nh_n = -1
		return
	if cmd.begins_with("mid-"):   # 그 중간보스를 바로 부른다 (예: mid-yaksha)
		for w in preload("res://game/content/index.gd").worlds():
			var ms = w.get("midbosses")
			if ms == null: continue
			for i in ms.size():
				if ms[i].id != cmd.substr(4): continue
				g.world = w
				g.queue.clear()
				g.mid_done = true
				for e in g.foes: e.dead = true
				g.boss = null
				g.clear_all()
				g.spawn_boss(i)
				g.phase = "mid"
		return
	if cmd.begins_with("zone-"):   # 그 세계로 구역을 웨이브부터 다시 시작 (예: zone-desert)
		var wz = preload("res://game/content/index.gd").world(cmd.substr(5))
		if wz:
			for e in g.foes: e.dead = true
			g.boss = null
			g.clear_all()
			g.world = wz
			g.queue = preload("res://game/content/index.gd").pick_waves(g.rng, wz.id, C.WAVES_PER_ZONE)
			g.mid_done = false
			g._enter_zone()
			g.out.append(["z", g.zone, wz.id, g.zone_boss.id if not g.zone_boss.is_empty() else ""])
		return
	if cmd.begins_with("layers"):   # 보스 패턴 겹 수를 정한다 (예: layers2). layers- 는 구역대로
		g.layer_force = int(cmd.substr(6)) if cmd.length() > 6 and cmd.substr(6) != "-" else -1
		return
	if cmd.begins_with("deep"):   # 심도의 보스 패턴 강화 단계를 정한다 (deep1, deep2). deep- 는 심도대로
		g.deep_force = int(cmd.substr(4)) if cmd.length() > 4 and cmd.substr(4) != "-" else -1
		return
	if cmd.begins_with("zb-"):   # 그 구역 보스로 바로 (예: zb-tsuzura). 세계는 그 보스의 세계
		for w in preload("res://game/content/index.gd").worlds() + [preload("res://game/content/index.gd").final_world()]:
			for d in preload("res://game/content/index.gd").zone_bosses(w):
				if d.id != cmd.substr(3): continue
				g.world = w
				g.zone_boss = d
				bg.set_boss(d.id)
				g.queue.clear()
				g.wave_t = -9.0
				g.mid_done = true
				for e in g.foes: e.dead = true
		return
	if cmd.begins_with("at-"):   # 기체를 그 자리로 (예: at-135-195). 패턴과 기체 자리를 맞춰 볼 때
		var xy := cmd.split("-")
		g.me.x = float(xy[1]); g.me.y = float(xy[2])
		return
	if cmd.begins_with("up-"):   # 강화 하나 고르기 (예: up-split). 여러 번 부르면 단계가 오른다. 구성에 없는 상점 카드도 된다
		if not g.me.upgrades.any(func(u): return u.id == cmd.substr(3)): g.me.upgrades = preload("res://game/content/deck.gd").every(g.me.def)
		g.apply_upgrade(g.me, cmd.substr(3))
		return
	match cmd:
		"god": g.god = true
		"dueltime": g.duel.t = C.DUEL.time - 1.0   # 보스 맡기의 시간을 거의 다 쓴다
		"track": track = true
		"beamhit":   # 무적을 풀고 기체 위로 세로 광선 하나 (방패가 광선을 못 막는지 확인용)
			g.god = false
			g.beam(g.me.x, -4.0, PI / 2.0, {"warn": 0.4, "life": 0.4, "width": 10.0})
		"bullethit":   # 무적을 풀고 기체 위에서 탄 하나를 떨어뜨린다
			g.god = false
			g.shoot(g.me.x, g.me.y - 120.0, PI / 2.0, 200.0, "orb:cyan")
		"boss":
			g.queue.clear()
			g.wave_t = -9.0
			for e in g.foes: e.dead = true
		"ph1", "ph2", "ph3":   # 보스 체력을 그 페이즈가 막 시작되는 곳으로 (페이즈 패턴 확인용)
			if g.boss:
				var mk: Array = g.phase_marks(g.boss.def)
				var i: int = min(int(cmd.substr(2)), mk.size() - 1)
				g.boss.hp = g.boss.mx * (1.0 - mk[i] - 0.01)
		"react-clean", "react-last", "react-burst": if g.boss: _react(g.boss.def, cmd.trim_prefix("react-"))   # 보스의 반응을 바로 띄운다
		"bosshold": g.boss_hold = true   # 보스가 피해를 입지 않는다 (페이즈 패턴을 오래 볼 때)
		"low":   # 보스 체력을 마지막 페이즈의 바닥(8%)으로
			if g.boss: g.boss.hp = g.boss.mx * 0.08
		"hurtboss":   # 화면 밖 무적(리베타)이어도 깎는다. 페이즈가 바뀌면 전환 연출이 보스를 화면 가운데로 데려온다
			if g.boss:
				if g.boss.state == "fight" and g.foe_away(g.boss): g.boss.hp = max(1.0, g.boss.hp - g.boss.mx * 0.3)
				else: g.hurt(g.boss, g.boss.mx * 0.3)
		"killboss":   # 무적(화면 밖·전환 중)과 상관없이 쓰러뜨린다. 쓰러진 보스는 화면 안으로 돌아온다(run.gd "down")
			if g.boss and g.boss.state != "down" and g.boss.state != "leave": g.kill(g.boss)
		"final":
			g.zone = C.ZONES
			g.foes.clear()
			g.boss = null
			g.begin_zone()
		var wv when wv.begins_with("wave-"):   # 이 배치만 바로 (예: wave-do_dance. 이름은 content/waves.gd)
			for e in g.foes: e.dead = true
			g.spawner = null
			g.queue.clear()
			for i in C.WAVES_PER_ZONE: g.queue.append(wv.trim_prefix("wave-"))
			g.phase = "waves"
			g.pt = 0.0
			g.wave_t = 0.0
		var wy when wy.begins_with("ways-"):   # 다음 갈림길에 이 길들만 (예: ways-forge+trade+rift)
			g.set_meta("ways", Array(wy.trim_prefix("ways-").split("+")))
		var ek when ek.begins_with("env-"):   # 지금 구역의 기믹 하나를 바로 낸다 (예: env-cog. 이름은 content/envs.gd SIDE)
			var kn: String = ek.trim_prefix("env-")
			if g.env.ks.has(kn): preload("res://game/content/envs.gd")._make(g, kn, g.env.ks[kn])
		"envtouch":   # 구역 환경의 물건들을 기체 자리로 옮긴다 (쏘아 맞히는 주머니는 바로 터뜨린다)
			for it in g.env.get("items", []):
				if it.k == "spot": preload("res://game/content/envs.gd")._ev(g, it, "lock", [g.me.x, g.me.y])
				it.x = g.me.x
				it.y = g.me.y
			for e in g.foes:
				if e.def.get("env", false) and not e.dead: g.hurt(e, 99999.0, 0)
		"won":   # 최종보스를 쓰러뜨린 것처럼 (더 깊은 균열 고르기로)
			g.zone = C.ZONES
			g.is_final = true
			g.last_final = "rift"
			g.zone_boss = preload("res://game/content/index.gd").final_world().boss
			for e in g.foes: e.dead = true
			g.boss = null
			g.clear_all()
			g._end("won")
		"bonus": bonus += 1   # 노히트 보상을 하나 (다음 강화 화면)
		"floorclear":   # 더 깊은 균열: 이 층을 바로 돌파
			for e in g.foes: e.dead = true
			g.boss = null
			g.clear_all()
			g.lives = g.max_lives if g.is_final else mini(g.max_lives, g.lives + 1)
			g._end("zoneClear")
		"allcards":   # 모든 카드를 최대로 (고를 카드가 떨어진 화면)
			for u in g.me.upgrades: g.me.up[u.id] = u.max
		"midpick":   # 구역 중간 강화 화면을 바로 (갈림길까지)
			for e in g.foes: e.dead = true
			g._end("midPick")
		var cz when cz.begins_with("curse-"): g.add_curse(g.me, cz.trim_prefix("curse-"))
		"zonepick":   # 구역을 마친 것처럼 강화를 고르고 다음 구역 고르기로
			for e in g.foes: e.dead = true
			g.boss = null
			g.clear_all()
			g._end("zoneClear")
		"fork":   # 마지막 일반 구역을 마친 것처럼 갈림길을 연다 (히든 세계는 조건 없이 전부)
			g.zone = C.ZONES - 1
			for e in g.foes: e.dead = true
			g.boss = null
			g.clear_all()
			g.ended = "zoneClear"
			handled_end = true
			app.push(load("res://game/scenes/fork.gd").new(app, self, preload("res://game/content/index.gd").hidden_worlds()))
		var hd when hd == "hidden" or hd.begins_with("hidden-"):   # 히든 세계의 최종 구역으로 바로. hidden 은 첫 히든, hidden-<세계 id 또는 보스 id> 는 그것 (예: hidden-cyan_rift)
			var hws: Array = preload("res://game/content/index.gd").hidden_worlds()
			var want: String = hd.trim_prefix("hidden").trim_prefix("-")
			var hw = hws[0]
			for w in hws:
				if w.id == want or w.boss.id == want: hw = w
			g.zone = C.ZONES
			g.route = hw.id
			g.foes.clear()
			g.boss = null
			g.begin_zone()
		"youkai", "fantasy", "scifi", "temple", "clockwork", "underworld", "desert", "dokkaebi", "aurora", "dragon", "library", "forest":   # 그 세계의 보스로 바로
			g.world = preload("res://game/content/index.gd").world(cmd)
			g.queue.clear()
			g.wave_t = -9.0
			for e in g.foes: e.dead = true
		var zb when zb.begins_with("zb-"):   # 그 구역 보스로 바로 (예: zb-maite. 세계에 구역 보스가 여럿일 때 고르기)
			var Ct = preload("res://game/content/index.gd")
			for w in Ct.all_worlds():
				for d in Ct.zone_bosses(w):
					if d.id == zb.trim_prefix("zb-"):
						g.world = w
						g.zone_boss = d
			g.queue.clear()
			g.wave_t = -9.0
			for e in g.foes: e.dead = true
		"zoneyoukai", "zonescifi":   # 그 세계로 구역을 다시 시작 (입장 대사 확인용)
			g.world = preload("res://game/content/index.gd").world(cmd.trim_prefix("zone"))
			g._enter_zone()
		"fixed":   # 같은 세계·같은 웨이브로 구역을 다시 시작 (캐릭터끼리 비교할 때)
			g.rng.seed = 7
			g.seen_worlds.clear()
			for e in g.foes: e.dead = true
			g.begin_zone()
		"dash": g._start_dash(g.me, Vector2.RIGHT)
		"dodge":   # 기체 오른쪽에 멈춘 탄 8개를 두고 오른쪽으로 대시 (대시로 피한 탄이 게이지가 되는지)
			for i in 8: g.shoot(g.me.x + 12.0 + i * 6.0, g.me.y - 4.0 + (i % 3) * 4.0, PI / 2.0, 0.0, "orb:cyan")
			g._start_dash(g.me, Vector2.RIGHT)
		"fill": g.me.gauge = 100.0
		"empty": g.me.gauge = 0.0
		"weak": g.me.mods.dmg = 0.01   # 공격이 거의 안 통한다 (적의 배치·움직임을 오래 볼 때)
		"heart": g._drop_heart(g.me.x, g.me.y - 60.0)
		"hurt":   # 체력 1 깎기 (무적은 그대로)
			g.lives = max(1, g.lives - 1)
		"allup":   # 함께 고를 수 있는 강화를 모두 한 단계씩
			for u in g.me.upgrades:
				if g.can_pick(g.me, u) and not u.get("instant", false): g.apply_upgrade(g.me, u.id)
		"die":
			g.god = false
			g.lives = 1
			g.me.inv = 0.0
			g.hit_player(g.me)

func state() -> Dictionary:
	var s: Dictionary = g.state()
	s.screen = "play"
	return s

## 보스 격파: 빛 고리 두 겹이 퍼지고 화면 가장자리가 하얗게
func _draw_fin(c: CanvasItem) -> void:
	if fin.is_empty(): return
	var k: float = clampf(fin.t / fin.dur, 0.0, 1.0)
	var at := Vector2(fin.x, fin.y)
	for i in 2:
		var kk: float = clampf(k * 1.4 - i * 0.25, 0.0, 1.0)
		if kk <= 0.0: continue
		D.ring(c, at, 12.0 + kk * 260.0, Color(1, 0.95, 0.8), (1.0 - kk) * 0.9, 0.0, TAU, 3.4 - i)
	if app.save.d.display.flash:
		var a: float = (1.0 - k) * 0.35
		for j in 6:
			var w: float = 6.0 + j * 4.0
			c.draw_rect(Rect2(0, 0, C.W, w), Color(1, 1, 1, a / 6.0))
			c.draw_rect(Rect2(0, C.H - w, C.W, w), Color(1, 1, 1, a / 6.0))

## 마지막 목숨: 화면 가장자리가 천천히 붉게 숨쉰다
func _draw_danger(c: CanvasItem) -> void:
	if not last_life: return
	var a: float = C.DANGER.alpha * (0.6 + 0.4 * sin(t * 4.0))
	for j in 8:
		var w: float = 3.0 + j * 3.0
		var col := Color(1, 0.1, 0.15, a / 8.0)
		c.draw_rect(Rect2(0, 0, C.W, w), col)
		c.draw_rect(Rect2(0, C.H - w, C.W, w), col)
		c.draw_rect(Rect2(0, 0, w, C.H), col)
		c.draw_rect(Rect2(C.W - w, 0, w, C.H), col)
