# 더 깊은 균열(cfg DEEPER) 난이도 재기: 끝까지 간 판의 강화(출발 카드 + 여섯 번 고르기)를 받고 1층부터 쓰러질 때까지 봇이 내려간다.
#   godot --headless --path . -s scripts/deeper-sim.gd -- <캐릭터 id,…> <씨앗 수> [씨앗 시작] [심도] [free]
#   free: 목숨을 줄이지 않고 9층까지 내려보내 층마다 맞는 수를 잰다 (실력별로 어디서 끝나는지는 이 수에 비율을 곱해 셈한다)
# 층마다: 걸린 시간, 맞은 수, 보스. 봇은 balance-sim 의 것 (탄을 0.6초 앞까지 보고 피한다. 버스트는 가득 차면 쓴다)
extends "res://scripts/balance-sim.gd"

func _initialize() -> void:
	app.assets = preload("res://game/core/assets.gd").new()
	app.assets.load_all()
	for ch in Content.characters(): app.assets.load_char(ch.id, ch.asset)
	for w in Content.all_worlds():
		for bid in Content.boss_ids(w): app.assets.load_boss(bid)
	for i in 8: dirs.append(Vector2.from_angle(i * TAU / 8.0))
	dirs.append(Vector2.ZERO)
	var a := OS.get_cmdline_user_args()
	var n: int = int(a[1]) if a.size() > 1 else 2
	var s0: int = int(a[2]) if a.size() > 2 else 0
	for id in a[0].split(","):
		for s in n: _deep_run(id, 500 + (s0 + s) * 13, int(a[3]) if a.size() > 3 else 0, a.size() > 4)
	Content.release()
	quit()

func _deep_run(id: String, seed_: int, depth: int, free: bool) -> void:
	var g = Run.new(app, [_char(id)], seed_, "solo", 0, [], [], false, {"depth": depth})
	var p = g.me
	var sc: Array = g.roll_start(p, 3)
	g.apply_upgrade(p, sc[g.rng.randi() % sc.size()].id)
	for k in 6:
		g.pick_n = k
		g.zone = k / 2
		_pick(g, p, "" if k % 2 == 0 else Content.zone_bosses(Content.worlds()[g.rng.randi() % 12])[0].id)
	g.last_final = Content.final_world().id
	g.zone = C.ZONES
	g.is_final = true
	g.deep_on = true
	g.lives = g.max_lives
	g.next_zone()
	var S := {"hits": 0}
	g.on("playerHit", func(_a, _b): S.hits += 1)
	var t := 0.0
	var t0 := 0.0
	var line := ""
	while t < 3000.0 and g.deep_n <= (9 if free else 15):
		if free: g.lives = g.max_lives
		if g.ended == "zoneClear":
			line += "  %d:%s %.0f초 맞음%d" % [g.deep_n, g.zone_boss.id if not g.is_final else g.world.boss.id, t - t0, S.hits]
			printerr("층 %s %d 목숨%d %s" % [id, g.deep_n, g.max_lives if free else g.lives, line.get_slice("  ", line.get_slice_count("  ") - 1)])
			S.hits = 0
			t0 = t
			_pick(g, p, "" if g.is_final else g.zone_boss.id)
			if g.is_final:
				var cu: String = g.deal_curse(p)
				if cu != "": g.add_curse(p, cu)
			g.next_zone()
		elif g.ended != "": break
		g.update(C.STEP, _bot(g, p))
		g.out.clear()
		t += C.STEP
	print("%s 씨앗%d 심도%d: %d층에서 쓰러짐 (%s, 맞음%d)%s" % [id, seed_, depth, g.deep_n, g.boss.def.id if g.boss else "웨이브", S.hits, line])

func _pick(g, p, loot: String) -> void:
	var ch3: Array = g.roll_upgrades(p, 3, 0, loot)
	if ch3.is_empty(): g.apply_upgrade(p, "ev:rest" if g.lives < g.max_lives else "ev:full")
	else: g.apply_upgrade(p, ch3[g.rng.randi() % ch3.size()].id)
