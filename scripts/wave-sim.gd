# 웨이브 측정: 화면 없이 봇이 웨이브만 상대한다 (중간보스·보스 없음, 강화 없음). 배치·구역 환경 기믹의 난이도를 볼 때 쓴다.
# 환경 변수 DSRL_REACT=0.25: 0.25초마다 한 번만 마음을 바꾸는 서툰 봇 (구역끼리 난이도를 견줄 때)
# 쓰는 법: godot --headless --path . -s scripts/wave-sim.gd -- zone <캐릭터> <시드 수> <구역 0~2> [세계 id,...] [noenv]
#            세계마다 웨이브 7무리를 통째로 (걸린 시간·맞은 수·처치·놓친 수·최대 탄)
#          godot ... -- one <캐릭터> <시드 수> <구역 0~2> [배치 이름 일부]      배치 하나씩 (체력 합·걸린 시간·맞은 수·놓친 수)
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Assets = preload("res://game/core/assets.gd")
const Run = preload("res://game/run/run.gd")
const Bot = preload("res://game/run/bot.gd")

class FakeApp:
	var assets
	var dbg := {"god": false, "hitbox": false}

var app := FakeApp.new()
var noenv := false

func _init() -> void:
	app.assets = Assets.new()
	app.assets.load_all()
	var a := OS.get_cmdline_user_args()
	noenv = a.has("noenv")
	app.assets.load_char(a[1], Content.characters().filter(func(c): return c.id == a[1])[0].asset)
	for w in Content.worlds():
		for bid in Content.boss_ids(w): app.assets.load_boss(bid)
	var seeds := int(a[2])
	var zone := int(a[3])
	var only: String = a[4] if a.size() > 4 and a[4] != "noenv" else ""
	if a[0] == "zone":
		var sum := [0.0, 0, 0]
		for w in Content.worlds():
			if only != "" and not only.split(",").has(w.id): continue
			var R := {"t": 0.0, "hits": 0, "kills": 0, "miss": 0, "max": 0}
			for s in seeds:
				var one := _go(a[1], w, zone, 100 + s, [])
				for k in R: R[k] = maxf(R[k], one[k]) if k == "max" else R[k] + one[k]
			sum[0] += R.t / seeds; sum[1] += R.hits; sum[2] += 1
			print("%-10s 구역%d  %5.1f초  맞음 %.1f  처치 %3d  놓침 %2d  최대 탄 %d" % [w.id, zone, R.t / seeds, R.hits / float(seeds), R.kills / seeds, R.miss / seeds, R.max])
		print("평균  %.1f초  맞음 %.2f" % [sum[0] / sum[2], sum[1] / float(sum[2] * seeds)])
	else: _ones(a[1], zone, seeds, only)
	Content.release()
	quit()

func _ones(ch: String, zone: int, seeds: int, only: String) -> void:
	var WV = load("res://game/content/waves.gd")
	var ids: Array = WV.COMMON.duplicate()
	for k in WV.ZONE: ids.append_array(WV.ZONE[k])
	for id in ids:
		if only != "" and not id.contains(only): continue
		var ws: Array = Content.worlds().filter(func(w): return WV.ZONE.get(w.id, []).has(id))
		if ws.is_empty(): ws = Content.worlds()
		var R := {"t": 0.0, "hits": 0, "kills": 0, "miss": 0, "max": 0, "hp": 0.0, "n": 0}
		for s in seeds:
			var one := _go(ch, ws[s % ws.size()], zone, 100 + s, [id])
			for k in R: R[k] = maxf(R[k], one[k]) if k == "max" else R[k] + one[k]
		var f := float(seeds)
		print("%-11s 적 %2d  체력 %4d  %5.1f초  맞음 %.2f  놓침 %.1f  최대 탄 %d" % [id, roundi(R.n / f), roundi(R.hp / f), R.t / f, R.hits / f, R.miss / f, R.max])

## 웨이브만 돌린다. list 가 비면 그 구역의 무리를 규칙대로 뽑는다
func _go(ch: String, w, zone: int, seed_: int, list: Array) -> Dictionary:
	var g = Run.new(app, [Content.characters().filter(func(c): return c.id == ch)[0]], seed_)
	var p = g.me
	g.world = w
	g.zone = zone
	g.is_final = false
	g.boss = null
	g.begin_zone()
	g.world = w
	g.no_env = noenv
	g.queue = list.duplicate()
	if list.is_empty(): g.queue = Content.pick_waves(g.rng, w.id, 7)
	g.mid_done = true
	g.phase = "waves"; g.pt = 0.0; g.wave_t = 0.0
	var S := {"t": 0.0, "hits": 0, "kills": 0, "miss": 0, "max": 0, "hp": 0.0, "n": 0}
	g.on("playerHit", func(_a, _b): S.hits += 1)
	g.on("kill", func(e, _b): if e and not e.boss: S.kills += 1)
	var seen := {}
	while g.phase == "waves" and S.t < 200.0:
		if g.dead:
			g.dead = false
			g.lives = g.max_lives
			if g.phase == "dying": g.phase = "waves"
		g.update(C.STEP, _bot(g, p))
		for m in g.out:
			if m[0] == "f": S.n += 1
		g.out.clear()
		S.t += C.STEP
		for e in g.foes:
			if e.boss or e.dead or seen.has(e.id) or e.def.get("env", false): continue
			seen[e.id] = true
			S.hp += e.mx
		S.max = maxi(S.max, g.bul.size())
		if g.lives < g.max_lives and g.lives <= 1: g.lives = g.max_lives
	S.miss = S.n - S.kills
	return S

## 환경 변수 DSRL_REACT=0.25 처럼 주면 그만큼(초)마다 한 번만 마음을 바꾸는 서툰 봇 (사람의 반응에 가깝다. 기본은 매 걸음)
var react := float(OS.get_environment("DSRL_REACT")) if OS.get_environment("DSRL_REACT") != "" else 0.0
var _next := 0.0
var _last := {}

func _bot(g, p) -> Dictionary:
	if react > 0.0 and g.time < _next and g.time > _next - react and not _last.is_empty():
		_last.dash = false
		return _last
	_next = g.time + react
	_last = Bot.decide(g, p)
	return _last
