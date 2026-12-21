# 플레이 장면: 런을 굴리고, 소리·이야기·코옵 통신을 잇고, HUD 를 그린다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Bg = preload("res://game/run/bg.gd")
const D = preload("res://game/run/draw.gd")
const Story = preload("res://game/core/story.gd")
const Hud = preload("res://game/scenes/hud.gd")
const Cutin = preload("res://game/scenes/cutin.gd")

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
var zone_talk := false    # 이 구역의 입장 한마디가 대화 장면으로 나온다 (HUD 는 한마디 상자를 그리지 않는다)
var handled_end := false
var host_paused := false   # 게스트: 방장이 일시정지했다 (둘 다 멈춘다)
var snap_t := 0
var no_story := false     # 시험용: 이야기 대화를 띄우지 않는다
var track := false        # 시험용: 기체가 보스(없으면 가장 가까운 적)의 x 를 따라간다
var ending_done := false  # 후일담을 이미 띄웠다
var cutin := {}           # 버스트 컷인 (cutin.gd). 내 버스트일 때만, 비어 있으면 없음. t 는 tick 이 센다

func _init(a, run) -> void:
	app = a
	g = run
	coop = g.players.size() > 1
	var snd = app.snd
	snd.duck(false)
	g.on("zoneStart", func(w, _b): _on_zone(w))
	g.on("bossWarn", func(_a, _b):
		snd.music("")
		snd.play("warn"))
	g.on("midWarn", func(_a, _b): snd.play("warn"))
	g.on("bossSpawn", func(e, _b):
		_codex(e.def.id, "met")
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
		g.add_fx("burst", e.x, e.y)
		if coop: return
		var ls: Array = Story.lines(g.me.def.id, e.def.id, "shift%d" % idx)
		if ls.size() > 0:
			banner = {"lines": ls, "i": -1, "t": 0.0, "boss": e.def}
			_banner_next())
	g.on("bossDown", func(e, _b):
		_codex(e.def.id, "down")
		snd.play("boom")
		if not e.def.get("mid", false): snd.music("")
		if _queue_story(e, "defeat", func(): g.story_hold = false; g.boss_leave()): g.story_hold = true)
	g.on("bossGone", func(e, _b): g.add_fx("pop", e.x, e.y))
	g.on("kill", func(_e, _b): snd.play("pop", 0.06))
	g.on("zoneClear", func(_a, _b): snd.play("clear"))
	g.on("playerHit", func(_p, _b): snd.play("hurt"))
	g.on("ward", func(_p, _b): snd.play("powerup"))
	g.on("playerDown", func(_a, _b):
		snd.play("boom")
		snd.music(""))
	g.on("burst", func(p, _b):
		snd.play("burst")
		# 컷인은 내 화면에서 내 버스트에만 (코옵의 상대 버스트는 소리만)
		if p.local:
			cutin = Cutin.make(app, p)
			if not cutin.is_empty(): snd.play("cutin"))
	g.on("dash", func(p, _b): if p.local: snd.play("dash"))
	g.on("deny", func(p, _b): if p.local: snd.play("tick"))
	g.on("gaugeFull", func(_a, _b): snd.play("ready"))
	g.on("upgrade", func(_u, p): if p.local: snd.play("powerup"))
	g.on("heal", func(_p, _b): snd.play("powerup"))
	g.on("sfx", func(n, o): snd.play(n, o[0], o[1]))
	g.on("timeStop", func(_a, _b):
		snd.play("timestop")
		tick_t = C.TSTOP.in)
	g.on("timeResume", func(_a, _b):
		snd.play("timeresume")
		g.shake = maxf(g.shake, 0.2))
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
		dim_bg = Bg.new(preload("res://game/content/index.gd").world(dim_bg_id), 7) if dim_bg_id != "" else null
		dim_a = 0.0
	dim_a = move_toward(dim_a, 0.85, dt * 0.9)
	dim_old_a = move_toward(dim_old_a, 0.0, dt * 1.2)

func _on_zone(w) -> void:
	bg = Bg.new(w, g.zone + 1)
	app.backdrop = Color(w.bg[1])
	app.queue_redraw()
	app.snd.music(w.music)
	# 구역 보스 곡은 미리 불러 둔다 (바뀌는 순간 끊기지 않게)
	var zb: Dictionary = g.zone_boss if not g.zone_boss.is_empty() else w.boss
	load("res://assets/audio/music-%s.ogg" % zb.get("music", "boss-" + zb.id))
	banner = null
	mid_card = null
	handled_end = false
	# 구역 입장 대화 (대본의 _zones 가 줄 배열일 때). 코옵에서는 나오지 않는다
	zone_talk = false
	if not coop and not no_story and not g.test_tb and not g.rush:
		var zls: Array = _speakers(Story.zone_lines(g.me.def.id, w.id), {})
		if not zls.is_empty():
			zone_talk = true
			if not (app.save.d.dialogue.skip_seen and zls.all(func(l): return app.save.d.seen.has(l.id))):
				story_q = {"t": C.ZONE_TALK_DELAY, "lines": zls, "boss": {}, "done": Callable()}

## 도감 기록: 보스를 만났다(met) / 쓰러뜨렸다(down, 쓰러뜨린 내 캐릭터도 적는다). 코옵에서도 각자 자기 기기에 적는다
func _codex(id: String, kind: String) -> void:
	if g.test_tb or g.rush: return   # 콘솔 테스트 전투와 보스 러시는 도감·격파(해금 조건)에 적지 않는다
	var cx: Dictionary = app.save.d.codex
	if not cx.has(id): cx[id] = {"met": 0, "down": 0, "by": []}
	var r: Dictionary = cx[id]
	r[kind] = int(r.get(kind, 0)) + 1
	if kind == "down":
		var by: Array = r.get("by", [])
		if not by.has(g.me.def.id): by.append(g.me.def.id)
		r.by = by
	app.save.flush()

## 이야기 대화를 예약한다. 코옵에서는 나오지 않는다. 예약했으면 true.
func _queue_story(e, kind: String, done: Callable) -> bool:
	if coop or no_story: return false
	var ls: Array = Story.lines(g.me.def.id, e.def.id, kind)
	if ls.is_empty(): return false
	if app.save.d.dialogue.skip_seen and ls.all(func(l): return app.save.d.seen.has(l.id)): return false
	story_q = {"t": C.STORY_DELAY, "lines": _speakers(ls, e.def), "boss": e.def, "done": done}
	return true

## 줄마다 말하는 이(sp: { id, name, color })를 붙인다. who 가 "boss" 면 그 장면의 보스, 그 밖의 id 면 그 인물(보스·중간보스·캐릭터)
func _speakers(ls: Array, boss_def: Dictionary) -> Array:
	var Index = load("res://game/content/index.gd")
	var out: Array = []
	for l in ls:
		if l.who == "me": out.append(l); continue
		var sp: Dictionary = boss_def
		if l.who != "boss":
			var b = Index.find_boss(l.who)
			var ch = Index.character(l.who)
			if b != null: sp = {"id": b.id, "name": b.name, "color": b.color}
			elif ch != null: sp = {"id": ch.id, "name": ch.name, "color": ch.color}
			else: continue   # 모르는 인물의 줄은 뺀다
			if not (app.assets.bosses.has(sp.id) or app.assets.chars.has(sp.id)): continue
		l.sp = {"id": sp.id, "name": sp.name, "color": sp.color}
		out.append(l)
	return out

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
		app.push(load("res://game/scenes/pause.gd").new(app, self))
		return
	tick(dt, c)

## 한 걸음. 코옵에서는 메뉴가 떠 있어도 계속 불린다 (조작만 빈 값).
func tick(dt: float, c: Dictionary) -> void:
	t += dt
	notice_t = max(0.0, notice_t - dt)
	if not cutin.is_empty():
		cutin.t += dt
		if cutin.t >= C.CUTIN.time: cutin = {}
	app.buttons_on = true
	app.burst_fill = g.me.gauge / 100.0
	app.burst_icon = "icon-burst-" + g.me.def.id
	if host_paused:   # 방장이 멈췄다: 아무것도 움직이지 않는다
		app.buttons_on = false
		return
	pump_in()
	if g.world == null:
		pump_out()
		return
	if track:
		var tgt = g.boss if g.boss else g.nearest(g.me.x, g.me.y)
		if tgt: g.me.x = clamp(tgt.x, 8.0, C.W - 8.0)
	g.update(dt, c)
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
			app.push(load("res://game/scenes/dialogue.gd").new(app, g.me.def, q.boss, q.lines, q.done, g.me.look))
	if g.ended != "" and not handled_end:
		handled_end = true
		if g.ended == "zoneClear": app.push(load("res://game/scenes/upgrade.gd").new(app, self))
		elif g.ended == "midPick": app.push(load("res://game/scenes/upgrade.gd").new(app, self, true))
		else: _finish()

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
	if g.test_tb:   # 콘솔 테스트 전투: 보상 없이 제목 화면으로
		leave()
		var tt = load("res://game/scenes/title.gd").new(app)
		tt._say("테스트 전투 %s" % ("승리" if g.ended == "test" else "패배"))
		app.replace(tt)
		return
	# 후일담: 혼자서 니힐을 쓰러뜨렸을 때, 결과 화면 앞에 고향 하늘에서
	if g.ended == "won" and not coop and not no_story and not g.rush and g.route == "" and not ending_done:
		ending_done = true
		var els: Array = _speakers(Story.ending(g.me.def.id), {})
		if not els.is_empty() and not (app.save.d.dialogue.skip_seen and els.all(func(l): return app.save.d.seen.has(l.id))):
			var Index = load("res://game/content/index.gd")
			var hw = Index.world(Story.home(g.me.def.id))
			var opt := {"caption": "그 뒤"}
			if hw != null:
				opt.backdrop = Bg.new(hw, 3)
				app.snd.music(hw.music)
			app.push(load("res://game/scenes/dialogue.gd").new(app, g.me.def, {}, els, _finish, g.me.look, opt))
			return
	var won: bool = g.ended == "won"
	var s: Dictionary = app.save.d
	var stones := int(g.zone * C.STONES.per_zone + g.score * C.STONES.per_score + (C.STONES.clear if won else 0))
	if g.rush: stones = int(stones * C.RUSH.stones)
	var best: bool = g.score > int(s.best) and not g.rush
	s.stones = int(s.stones) + stones
	if not g.rush: s.best = max(int(s.best), g.score)
	app.save.flush()
	# 코옵은 연결을 끊지 않는다: 결과 화면에서 둘 다 방으로 돌아가 다시 시작할 수 있다
	leave()
	var who: Array = []
	for p in g.players: who.append({"name": p.name if p.name != "" else p.def.name, "color": p.def.color, "me": p.local})
	app.replace(load("res://game/scenes/result.gd").new(app, {"won": won, "score": g.score, "best": best, "zone": g.zone, "final": g.is_final, "stones": stones, "char": g.me.def, "look": g.me.look, "picked": g.me.picked, "coop": coop, "rush": g.rush, "stats": g.stats(), "who": who}))

func draw(c: CanvasItem) -> void:
	if bg == null:
		app.ui.text("연결 중…", C.W / 2, 220, {"align": "center"})
		return
	var sh := Vector2.ZERO
	if g.shake > 0.0 and app.save.d.display.shake: sh = Vector2(randi_range(-2, 2), randi_range(-2, 2))
	# 배경은 맨 아래 층에 그린다 (빛 번짐 층이 배경과 본체 사이에 끼도록)
	var bgt: float = bg_t
	_dim_bg()
	var db = dim_bg; var da := dim_a; var dob = dim_old; var doa := dim_old_a
	app.ui.under.append(func(c2: CanvasItem):
		c2.draw_set_transform(sh, 0.0, Vector2.ONE)
		bg.draw(c2, bgt)
		if dob and doa > 0.0: dob.draw(c2, bgt, doa)
		if db and da > 0.0:
			db.draw(c2, bgt, da)
			# 균열의 보랏빛이 옅게 남는다
			c2.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.42, 0.18, 0.62, 0.12 * da))
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	D.off = sh
	c.draw_set_transform(sh, 0.0, Vector2.ONE)
	D.field(c, g)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	D.off = Vector2.ZERO
	if g.flash > 0.0 and app.save.d.display.flash: c.draw_rect(Rect2(0, 0, C.W, C.H), Color(1, 1, 1, g.flash * 2.0))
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
	_draw_cutin(c)
	if host_paused:
		app.ui.dim(0.55)
		app.ui.text("일시정지", C.W / 2, 200, {"size": "l", "align": "center"})
		app.ui.text("방장이 게임을 멈췄습니다", C.W / 2, 232, {"size": "s", "align": "center", "color": Color("ffb8a0")})

## 컷인은 HUD 위에. 고정 간격 시간에 남은 조각(app.acc)을 더해 화면 주사율로 부드럽게 (맨 위 장면일 때만: 일시정지 중에는 선다)
func _draw_cutin(c: CanvasItem) -> void:
	if cutin.is_empty(): return
	Cutin.draw(c, app, cutin, cutin.t + (app.acc if app.ui.top else 0.0))

func test(cmd: String) -> void:
	if cmd == "nostory":
		no_story = true
		return
	if cmd.begins_with("dims-"):   # 최종보스가 열 차원 순서를 정한다 (예: dims-desert-scifi-youkai)
		if g.boss: g.boss.dims = Array(cmd.substr(5).split("-"))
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
			g.queue = preload("res://game/content/index.gd").pick_waves(g.rng, g.zone, C.WAVES_PER_ZONE)
			g.mid_done = false
			g._enter_zone()
		return
	if cmd.begins_with("layers"):   # 보스 패턴 겹 수를 정한다 (예: layers2). layers- 는 구역대로
		g.layer_force = int(cmd.substr(6)) if cmd.length() > 6 and cmd.substr(6) != "-" else -1
		return
	if cmd.begins_with("zb-"):   # 그 구역 보스로 바로 (예: zb-tsuzura). 세계는 그 보스의 세계
		for w in preload("res://game/content/index.gd").worlds() + [preload("res://game/content/index.gd").final_world()]:
			for d in preload("res://game/content/index.gd").zone_bosses(w):
				if d.id != cmd.substr(3): continue
				g.world = w
				g.zone_boss = d
				g.queue.clear()
				g.wave_t = -9.0
				g.mid_done = true
				for e in g.foes: e.dead = true
		return
	if cmd.begins_with("up-"):   # 강화 하나 고르기 (예: up-split). 여러 번 부르면 단계가 오른다
		g.apply_upgrade(g.me, cmd.substr(3))
		return
	match cmd:
		"god": g.god = true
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
