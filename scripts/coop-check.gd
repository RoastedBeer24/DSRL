# 코옵 점검: 방장과 게스트의 런을 한 프로그램에서 이어(통신처럼 사본을 주고받는다) 모든 캐릭터를 양쪽 자리에 앉혀 돌린다. 스크립트 오류가 없어야 한다.
#   godot --headless --path . -s scripts/coop-check.gd -- <나눌 몫 0~3 | 캐릭터 id,… | rush>
# 카드는 상점 카드까지 전부(변형은 전용 상점 카드만) 양쪽에 같이 달고, 이동·저속·대시·버스트를 무작위로 넣는다. 끝에서 두 화면의 보스 체력과 목숨이 같은지 본다
# rush: 보스 러시를 끝까지 간 뒤 이어서 12단계까지. 보스는 4초씩 싸우고 쓰러뜨린다. 단계마다 구역·보스·받은 카드가 같은지 본다
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")
const Deck = preload("res://game/content/deck.gd")
const IDLE := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}

class FakeApp:
	var assets
	var dbg := {"god": false, "hitbox": false}

var app := FakeApp.new()
var rng := RandomNumberGenerator.new()
var bad := 0

func _initialize() -> void:
	app.assets = preload("res://game/core/assets.gd").new()
	app.assets.load_all()
	var defs: Array = Content.characters()
	for ch in defs: app.assets.load_char(ch.id, ch.asset)
	for w in Content.all_worlds():
		for bid in Content.boss_ids(w): app.assets.load_boss(bid)
	var a := OS.get_cmdline_user_args()
	var ids: Array = defs.map(func(d): return d.id) + ["marin#2", "fa01#2"]
	if a.size() > 0 and a[0] == "rush":
		_rush()
		Content.release()
		quit()
		return
	var n := 0
	for i in ids.size():
		if a.size() > 0:
			if a[0].is_valid_int():
				if i % 4 != int(a[0]): continue
			elif not a[0].split(",").has(ids[i]): continue
		_pair(ids[i], ids[(i + 7) % ids.size()], 300 + i)
		n += 1
	print("코옵 %d쌍  ·  어긋남 %d" % [n, bad])
	Content.release()
	quit()

func _rush() -> void:
	var chs := [Content.character("kohaku"), Content.character("celes")]
	var hs = Run.new(app, chs, 91, "host", 0, [], [], true, {})
	var gs = Run.new(app, chs, 91, "guest", 1, [], [], true, {})
	hs.god = true; gs.god = true
	rng.seed = 5
	var c: Dictionary = IDLE.duplicate()
	var ft := 0.0
	var n := 0
	var steps := 0
	while hs.deep_n < 13 and steps < 60 * 900:
		steps += 1
		if steps % 30 == 0:
			c.ax = rng.randi_range(-1, 1); c.ay = rng.randi_range(-1, 1)
		c.burst = steps % 600 == 0
		hs.update(C.STEP, c)
		gs.update(C.STEP, c)
		if hs.boss != null and hs.boss.state == "fight":
			ft += C.STEP
			if ft > 4.0:
				ft = 0.0
				hs.kill(hs.boss)
		if hs.ended == "midPick": hs.resume_mid()
		elif hs.ended == "won" or hs.ended == "zoneClear":
			n += 1
			if hs.ended == "won": hs.deep_on = true
			hs.next_zone("rift_scifi" if hs.zone == C.ZONES - 1 and hs.deep_n == 0 else "")
		for e in _copy(hs.out): gs.apply_event(e)
		hs.out.clear()
		for r in _copy(gs.req): hs.apply_request(1, r)
		gs.req.clear()
		if steps % 2 == 0:
			gs.apply_snapshot(_copy(hs.snapshot()))
			hs.apply_guest_state(1, _copy(gs.guest_state()))
		if n > 0 and hs.pt < C.STEP * 1.5 and hs.phase == "intro":
			for i in 2:
				if hs.players[i].picked != gs.players[i].picked or hs.world.id != gs.world.id or hs.zone_boss.id != gs.zone_boss.id or hs.deep_n != gs.deep_n or hs.zone != gs.zone or hs.is_final != gs.is_final:
					bad += 1
					print("어긋남 단계 %d: 방장 %s %s %s / 게스트 %s %s %s" % [n, hs.world.id, hs.zone_boss.id, hs.players[i].picked, gs.world.id, gs.zone_boss.id, gs.players[i].picked])
	print("러시 %d단계(이어서 %d)  ·  받은 카드 %s  ·  어긋남 %d" % [n, hs.deep_n, hs.me.picked, bad])

func _copy(v): return bytes_to_var(var_to_bytes(v))

func _pair(h: String, q: String, seed_: int) -> void:
	rng.seed = seed_
	var opt := {"all": true}
	var hs = Run.new(app, [Content.character(h), Content.character(q)], seed_, "host", 0, [], [], false, opt)
	var gs = Run.new(app, [Content.character(h), Content.character(q)], seed_, "guest", 1, [], [], false, opt)
	for r in [hs, gs]:
		r.god = true
		for p in r.players:
			for u in Deck.every(p.def):
				var own: bool = u.get("shop", false)
				if u.has("evo") or u.get("instant", false) or (String(u.branch).contains("변형") and not own): continue
				for k in u.get("max", 1): r.apply_upgrade(p, u.id)
	hs.mid_done = true
	hs.queue.clear()
	hs.phase = "waves"
	hs.wave_t = -9.0
	var cs := [IDLE.duplicate(), IDLE.duplicate()]
	for f in 60 * 26:
		for i in 2:
			var c: Dictionary = cs[i]
			c.dash = false
			c.burst = false
			if f % 24 == 0:
				c.ax = rng.randi_range(-1, 1)
				c.ay = rng.randi_range(-1, 1)
				c.focus = rng.randf() < 0.4
			if rng.randf() < 0.012:
				c.dash = true
				c.dash_dir = Vector2.from_angle(rng.randf() * TAU)
			if f % 500 == 250:
				c.burst = true
				hs.players[i].gauge = 100.0
				gs.players[i].gauge = 100.0
		hs.update(C.STEP, cs[0])
		gs.update(C.STEP, cs[1])
		for e in _copy(hs.out): gs.apply_event(e)
		hs.out.clear()
		for r in _copy(gs.req): hs.apply_request(1, r)
		gs.req.clear()
		if f % 2 == 0:
			gs.apply_snapshot(_copy(hs.snapshot()))
			hs.apply_guest_state(1, _copy(gs.guest_state()))
		if f % 6 == 0:
			for r in [hs, gs]:
				if r.boss and r.boss.state == "fight": r.boss.hp = r.boss.mx * 0.9
	var same: bool = hs.phase == gs.phase and hs.lives == gs.lives and (hs.boss == null) == (gs.boss == null)
	if not same:
		bad += 1
		print("어긋남 %s+%s: 방장 %s %d %s / 게스트 %s %d %s" % [h, q, hs.phase, hs.lives, hs.boss != null, gs.phase, gs.lives, gs.boss != null])
