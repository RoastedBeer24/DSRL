# 심도의 보스 패턴 강화 측정: 화면 없이 봇이 보스의 페이즈마다 정해진 시간을 버틴다. 강화 0·1·2 단계의 맞은 수를 견준다.
# 쓰는 법: godot --headless --path . -s scripts/deep-sim.gd -- <보스 id> [시드 수=3] [구역 1~3 =1] [페이즈마다 초=18] [심도 0 (탄 빠르기)=0]
# 페이즈마다(마지막은 바닥 패턴) '분당 맞은 수 / 궁지 % / 평균 탄 수 / 최대 탄 수'. 궁지: 제자리와 둘레 여덟 쪽이 모두 위험한 순간의 비율. 탄 빠르기는 올리지 않는다(강화만 본다)
# 봇은 0.25초마다 한 번만 판단하고 대시·버스트를 쓰지 않는다: 가끔 맞아야 견줄 수 있다
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Assets = preload("res://game/core/assets.gd")
const Run = preload("res://game/run/run.gd")
const Bot = preload("res://game/run/bot.gd")

class FakeApp:
	var assets
	var dbg := {"god": false, "hitbox": false}

func _init() -> void:
	var app := FakeApp.new()
	app.assets = Assets.new()
	app.assets.load_all()
	var a := OS.get_cmdline_user_args()
	var ch = Content.characters().filter(func(c): return c.id == "kohaku")[0]
	app.assets.load_char("kohaku", ch.asset)
	var seeds: int = int(a[1]) if a.size() > 1 else 3
	var zn: int = int(a[2]) if a.size() > 2 else 1
	var sec: float = float(a[3]) if a.size() > 3 else 18.0
	var base: int = int(a[4]) if a.size() > 4 else 0
	for w in Content.worlds():
		for d in Content.zone_bosses(w):
			if d.id != a[0]: continue
			app.assets.load_boss(d.id)
			for dp in 3:
				var n: int = d.phases.size() + 1
				var R: Array = []
				for i in n: R.append([0, 0.0, 0, 0.0])
				for s in seeds: _go(app, ch, w, d, zn, dp, 200 + s, sec, R, base)
				var t := ""
				for i in n: t += " | %s %4.1f /%4.1f /%3d /%3d" % ["바닥" if i == n - 1 else "P%d" % (i + 1), R[i][0] * 60.0 / (sec * seeds), R[i][3] * 100.0 / (sec * seeds), R[i][1] / seeds, R[i][2]]
				print("%-10s 강화 %d%s" % [d.id, dp, t])
	Content.release()
	quit()

func _go(app, ch, w, def: Dictionary, zn: int, dp: int, seed_: int, sec: float, R: Array, base := 0) -> void:
	var g = Run.new(app, [ch], seed_, "solo", 0, [], [], false, {"depth": base})
	g.setup_test_battle(def, w, -1, zn, false)
	g.deep_force = dp
	var hits := [0]
	var step := 0
	var inp := {}
	g.on("playerHit", func(_a, _b): hits[0] += 1)
	var marks: Array = Run.phase_marks(def)
	for i in R.size():
		var lo: float = 0.94 if i == R.size() - 1 else marks[i]
		var hi: float = 0.94 if i == R.size() - 1 else (marks[i + 1] if i + 1 < marks.size() else 0.86)
		var k: float = 1.0 - (lo + hi) / 2.0
		var t := 0.0
		var guard := 0.0
		hits[0] = 0
		while t < sec and guard < sec + 25.0:
			if g.boss != null: g.boss.hp = g.boss.mx * k
			if g.dead or g.phase == "dying":
				g.dead = false
				g.phase = "boss"
			g.lives = g.max_lives
			if step % 15 == 0: inp = Bot.decide(g, g.me, {"burst": false})
			inp.dash = false
			step += 1
			g.update(C.STEP, inp)
			g.out.clear()
			guard += C.STEP
			if g.boss == null or g.boss.state != "fight" or g.boss.phase != mini(i, def.phases.size() - 1):
				hits[0] = 0
				continue
			t += C.STEP
			R[i][1] += g.bul.size() * C.STEP / sec
			if step % 6 == 0:
				var worst := 1e18
				for dv in Bot.DIRS:
					worst = minf(worst, Bot.danger(g, Vector2(clampf(g.me.x + dv.x * 24.0, 8.0, C.W - 8.0), clampf(g.me.y + dv.y * 24.0, 20.0, C.H - 14.0)), g.me.def.stats.hit_r))
				if worst >= 100.0: R[i][3] += 6.0 * C.STEP
			R[i][2] = maxi(R[i][2], g.bul.size())
		R[i][0] += hits[0]
