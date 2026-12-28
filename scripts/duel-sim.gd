# 보스 맡기 측정: 화면 없이 봇 도전자 대 봇 보스를 돌려 체력(cfg DUEL.hp)을 맞춘다.
# 쓰는 법: godot --headless --path . -s scripts/duel-sim.gd -- [보스 id,...|all] [캐릭터 id,...] [시드 수]
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Assets = preload("res://game/core/assets.gd")
const Run = preload("res://game/run/run.gd")
const Bot = preload("res://game/run/bot.gd")
const Duel = preload("res://game/content/duel.gd")

class FakeApp:
	var assets
	var dbg := {"god": false, "hitbox": false}

func _init() -> void:
	var app := FakeApp.new()
	app.assets = Assets.new()
	app.assets.load_all()
	var a := OS.get_cmdline_user_args()
	var bs: Array = Duel.BOSSES.keys() if a.is_empty() or a[0] == "all" else Array(a[0].split(","))
	var cs: Array = Array(a[1].split(",")) if a.size() > 1 else ["kohaku", "celes", "marin"]
	for c in cs: app.assets.load_char(c, Content.character(c).asset)
	for b in bs:
		app.assets.load_boss(b)
		for c in cs:
			for s in (int(a[2]) if a.size() > 2 else 1): _one(app, b, c, s)
	Content.release()
	quit()

func _one(app, b: String, c: String, s: int) -> void:
	# 도전자는 사람 쪽(조작을 늦춘 봇), 보스는 duel.gd ai
	var g = Run.new(app, [Content.character(c)], 100 + s, "solo", 0, [], [], false, {"duel": {"boss": b, "side": "ch", "solo": true, "cards": Duel.pick_cards(100 + s)}})
	var hits := {"n": 0}
	g.on("playerHit", func(_x, _y): hits.n += 1)
	var used := [0, 0, 0]
	var hz := 0
	var last := -1
	var lh := 0.0
	var n := 0
	var cmd := {}
	while g.ended == "" and n < 60 * 200:
		if n % 7 == 0: cmd = Bot.decide(g, g.me)
		else:
			cmd.dash = false
			cmd.burst = false
		g.update(C.STEP, Duel.control(g, cmd))
		g.out.clear()
		if g.duel.act != last:
			if g.duel.act >= 0: used[g.duel.act] += 1
			last = g.duel.act
		if g.duel.hz > lh + 1.0: hz += 1
		lh = g.duel.hz
		n += 1
	var r: Dictionary = g.duel.res
	print("%-8s %-10s %s dmg %3d%% t %5.1f 맞음 %d 기술 %s 기믹 %d (전체 %.0f초)" % [b, c, "격파" if r.get("down") else "버팀", r.get("dmg", 0) * 100.0, r.get("t", 0), hits.n, used, hz, n / 60.0])
