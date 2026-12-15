# 임시 점검(실바 버스트 변형 경로): 끝나면 지운다
extends SceneTree
const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Assets = preload("res://game/core/assets.gd")
const Run = preload("res://game/run/run.gd")
class FakeApp:
	var assets
var app := FakeApp.new()
func _init() -> void:
	app.assets = Assets.new()
	app.assets.load_all()
	for ch in Content.characters(): app.assets.load_char(ch.id, ch.asset)
	for w in Content.all_worlds():
		for bid in Content.boss_ids(w): app.assets.load_boss(bid)
	var ch = Content.character("silva")
	for picks in [["treering", "blessing", "blessing", "flytrap", "thornvine", "thornvine", "spore", "spore", "petaldance", "petaldance", "flowerpath"],
			["seasons", "goldpetal", "vinewall", "sprawl", "sprawl"]]:
		var g = Run.new(app, [ch], 1234)
		g.god = true
		var p = g.me
		for pid in picks: g.apply_upgrade(p, pid)
		g.mid_done = true
		g.queue.clear()
		g.phase = "waves"
		g.wave_t = -9.0
		var t := 0.0
		var bursts := 0
		var dealt := 0.0
		while t < 40.0:
			var c := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}
			if g.boss and g.boss.state == "fight":
				var d := Vector2(g.boss.x - p.x, g.boss.y + 110.0 - p.y)
				if d.length() > 2.0: c.ax = d.normalized().x; c.ay = d.normalized().y
				if fmod(t, 6.0) < C.STEP:
					p.gauge = 100.0
					c.burst = true
					bursts += 1
				if fmod(t, 2.0) < C.STEP: c.dash = true; c.dash_dir = Vector2.LEFT if int(t) % 4 == 0 else Vector2.RIGHT
			var before: float = g.boss.hp if g.boss else 0.0
			g.update(C.STEP, c)
			g.out.clear()
			if g.boss and g.boss.state == "fight":
				dealt += before - g.boss.hp
				g.boss.hp = g.boss.mx
			t += C.STEP
		print("PROBE ", picks[0], " bursts ", bursts, " dealt ", int(dealt), " petals ", p.kit.petals.size())
	quit()
