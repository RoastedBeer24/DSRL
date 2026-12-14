# 밸런스 측정: 화면 없이 런을 끝까지 돌려 본다. 봇이 탄을 피하며(가끔 대시) 보스 밑에서 싸우고,
# 게이지가 차면 버스트를 쓰고, 구역이 끝나면 강화를 무작위로 고른다. 죽어도 체력을 채우고 계속해서
# 몇 번 맞았는지 센다.
# 쓰는 법: godot --headless --path . -s scripts/balance-sim.gd -- [캐릭터 id,...] [시드 수] [dash|dps|dpsmax|dps6]
#   dps1: 공격 카드 하나씩(최대 단계) 고른 화력을 기본과 견준다 (버스트 카드 제외)
#   audit: 보스 페이즈마다 24초씩(피해 없이) 봇을 세워 패턴을 잰다 (맞음·대시 없이 맞음·궁지·기습탄·탄 수·광선 예고)
#   mid: 중간보스 24명을 하나씩 첫 구역에서 상대한다 (걸린 시간·맞은 수)
#   dps6: 강화 6번(한 판 몫)을 실제 제시 규칙으로 뽑아, 보인 카드 중 공격 카드를 무작위로 고른 화력. 시드 수만큼 평균
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Assets = preload("res://game/core/assets.gd")
const Run = preload("res://game/run/run.gd")

class FakeApp:
	var assets

var app := FakeApp.new()
var dash_farm := false     # 세 번째 인자 dash: 대시가 준비되면 탄 사이로 적극적으로 대시한다 (게이지 측정용)
const STYLE := {"marin": {"dy": 125.0}, "saha": {"dy": 110.0}, "neji": {"sway": 30.0},
	"luka": {"dy": 115.0}, "page": {"dy": 125.0}, "tobi": {"sway": 40.0}}
var dirs: Array = []

func _init() -> void:
	app.assets = Assets.new()
	app.assets.load_all()
	for ch in Content.characters(): app.assets.load_char(ch.id, ch.asset)
	for w in Content.all_worlds():
		for bid in Content.boss_ids(w): app.assets.load_boss(bid)
	for i in 8: dirs.append(Vector2.from_angle(i * TAU / 8.0))
	dirs.append(Vector2.ZERO)
	var args := OS.get_cmdline_user_args()
	var ids: Array = []
	if args.size() > 0 and args[0] != "all": ids = Array(args[0].split(","))
	else: ids = Content.characters().map(func(c): return c.id)
	var seeds: int = int(args[1]) if args.size() > 1 else 3
	dash_farm = args.size() > 2 and args[2] == "dash"
	if args.size() > 2 and args[2] == "audit":
		_audit(ids[0], args[3] if args.size() > 3 else "")
		quit()
		return
	if args.size() > 2 and args[2] == "mid":
		for id in ids: _mid(id, args[3] if args.size() > 3 else "")
		quit()
		return
	if args.size() > 2 and args[2].begins_with("dps"):
		for id in ids:
			if args[2] == "dps6": _dps6(id, seeds)
			elif args[2] == "dps1": _dps1(id)
			else: _dps(id, args[2] == "dpsmax")
		quit()
		return
	for id in ids:
		for s in seeds: _run(id, 1000 + s * 17)
	quit()

func _run(id: String, seed_: int) -> void:
	var ch = null
	for c in Content.characters():
		if c.id == id: ch = c
	var g = Run.new(app, [ch], seed_)
	var p = g.me
	var t := 0.0
	# 람다는 지역 변수를 복사해 가므로 기록은 사전 하나에 모은다
	var S := {"t": 0.0, "hits": 0, "wave_hits": 0, "cur": {}, "log": []}
	g.on("playerHit", func(_a, _b):
		S.hits += 1
		if g.boss and not S.cur.is_empty(): S.cur.hits += 1
		else: S.wave_hits += 1)
	g.on("kill", func(e, _b): if e and not e.boss: S.kills = S.get("kills", 0) + 1)
	g.on("burst", func(_a, _b): if g.boss and not S.cur.is_empty(): S.cur.bursts += 1)
	g.on("bossSpawn", func(e, _b): S.cur = {"boss": e.def.id, "zone": g.zone, "t0": S.t, "hits": 0, "bursts": 0, "dodge": 0})
	g.on("bossDown", func(e, _b):
		if S.cur.is_empty() or not e.boss: return
		S.cur.time = S.t - S.cur.t0
		S.log.append(S.cur)
		S.cur = {})
	var dash_dodge := 0
	var last_n := 0
	while t < 1500.0:
		if g.ended == "zoneClear" or g.ended == "midPick":
			var ch3: Array = g.roll_upgrades(p, 3)
			if ch3.size() > 0: g.apply_upgrade(p, ch3[g.rng.randi() % ch3.size()].id)
			if g.ended == "midPick": g.resume_mid()
			else: g.next_zone()
		elif g.ended != "": break
		if g.dead:
			g.dead = false
			g.lives = g.max_lives
			if g.phase == "dying": g.phase = ("mid" if g.boss.def.get("mid", false) else "boss") if g.boss else "waves"
		var ctrl := _bot(g, p)
		g.update(C.STEP, ctrl)
		if p.dodge_n > last_n and not S.cur.is_empty(): S.cur.dodge += p.dodge_n - last_n
		last_n = p.dodge_n
		for m in g.out:
			if m[0] == "hs": S.hearts = S.get("hearts", 0) + 1
		g.out.clear()
		t += C.STEP
		S.t = t
	var res := "%s seed %d  결과 %s  %.0f초  맞음 %d (웨이브 %d)  최대체력 %d  처치 %d  하트 %d" % [id, seed_, g.ended, t, S.hits, S.wave_hits, g.max_lives, S.get("kills", 0), S.get("hearts", 0)]
	print(res)
	for b in S.log:
		print("   %-8s 구역%d  %5.1f초  맞음 %2d  버스트 %d  대시회피 %3d" % [b.boss, b.zone, b.get("time", -1.0), b.hits, b.bursts, b.dodge])

## 패턴 점검. 표의 항목: 맞음(봇, 대시 씀) / 대시없이 맞음 / 궁지(어디로 가도 위험한 시간 %) / 기습(기체 36px 안에 예고 없이 생긴 탄) /
## 평균·최대 탄 / 최고 탄속 / 가장 짧은 광선 예고(초). only 는 보스 id 일부
func _audit(id: String, only: String) -> void:
	var ch = _char(id)
	var specs: Array = []
	for w in Content.all_worlds():
		var bdef: Dictionary = w.boss
		var n: int = bdef.phases.size()
		if w.final:
			for i in n:
				if i == 0 or i == n - 1: specs.append([w, -1, i, false, ""])
			specs.append([w, -1, n - 1, true, ""])
			for w2 in Content.worlds(): specs.append([w, -1, 1, false, w2.id])
		else:
			for i in n: specs.append([w, -1, i, false, ""])
			specs.append([w, -1, n - 1, true, ""])
			var ms = w.get("midbosses")
			if ms != null:
				for mi in ms.size():
					for i in ms[mi].phases.size(): specs.append([w, mi, i, false, ""])
	print("%-22s %4s %4s %5s %4s %5s %4s %5s %5s" % ["패턴", "맞음", "무대시", "궁지%", "기습", "평균탄", "최대", "탄속", "광선예고"])
	for sp in specs:
		var w = sp[0]
		var def: Dictionary = w.midbosses[sp[1]] if sp[1] >= 0 else w.boss
		var tag: String = "%s-%d%s%s" % [def.id, sp[2] + 1, "L" if sp[3] else "", ("·" + sp[4]) if sp[4] != "" else ""]
		if only != "" and tag.find(only) < 0: continue
		var r1 := _audit_one(ch, w, sp, true)
		var r2 := _audit_one(ch, w, sp, false)
		print("%-22s %4d %4d %5.0f %4d %5.0f %4d %5.0f %5s" % [tag, r1.hits, r2.hits, r1.cramp * 100.0, r1.surprise, r1.avg, r1.max, r1.vmax, ("%.2f" % r1.warn) if r1.warn < 99.0 else "-"])

func _audit_one(ch, w, sp: Array, use_dash: bool) -> Dictionary:
	var g = Run.new(app, [ch], 4242)
	var p = g.me
	g.world = w
	g.queue = []
	g.mid_done = true
	g.zone = 1
	g.diff = 1.0 + g.zone * C.DIFF_SCALE
	g.spawn_boss(sp[1])
	g.phase = "mid" if sp[1] >= 0 else "boss"
	var e = g.boss
	if sp[4] != "": e.dims = [sp[4], sp[4], sp[4]]
	var mk: Array = g.phase_marks(e.def)
	var R := {"hits": 0, "cramp": 0.0, "surprise": 0, "avg": 0.0, "max": 0, "vmax": 0.0, "warn": 99.0}
	g.on("playerHit", func(_a, _b): R.hits += 1)
	# 그 페이즈까지 넘긴다 (전환 연출 동안은 재지 않는다)
	var guard := 0
	while (e.state != "fight" or e.phase != sp[2]) and guard < 1200:
		if e.state == "fight" and e.phase < sp[2]: e.hp = e.mx * (1.0 - mk[sp[2]] - 0.002)
		g.update(C.STEP, {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false})
		g.out.clear()
		guard += 1
	if sp[3]: e.hp = e.mx * 0.08
	g.boss_hold = true
	g.god = false
	R.hits = 0
	var seen := {}
	var steps := int(24.0 / C.STEP)
	var cramped := 0
	for k in steps:
		if g.dead:
			g.dead = false
			g.lives = g.max_lives
			g.phase = "mid" if sp[1] >= 0 else "boss"
		if not use_dash: p.dash_cd = 9.0
		var c := _bot(g, p)
		# 궁지: 지금 자리와 둘레 모든 칸이 위험
		var hr: float = p.def.stats.hit_r
		var worst := 1e18
		for dv in dirs:
			var np: Vector2 = Vector2(p.x, p.y) + dv * p.def.stats.speed * 0.15
			np.x = clamp(np.x, 8.0, C.W - 8.0); np.y = clamp(np.y, 20.0, C.H - 14.0)
			worst = min(worst, _danger(g, np, hr))
		if worst >= 100.0: cramped += 1
		g.update(C.STEP, c)
		g.out.clear()
		var n := 0
		for b in g.bul:
			if b.dead: continue
			n += 1
			R.vmax = max(R.vmax, b.sp)
			if not seen.has(b):
				seen[b] = true
				if b.ghost <= 0.0 and Vector2(b.x - p.x, b.y - p.y).length() < 36.0: R.surprise += 1
		R.avg += n
		R.max = max(R.max, n)
		for bm in g.beams:
			if bm.t < C.STEP * 1.5 and bm.life > 0.0: R.warn = min(R.warn, bm.warn)
	R.avg /= steps
	R.cramp = float(cramped) / steps
	return R

## 중간보스만: 세계마다 둘을 첫 구역 조건(강화 없음)으로 하나씩 상대한다. only 가 있으면 그 id 만
func _mid(id: String, only: String) -> void:
	var ch = null
	for c in Content.characters():
		if c.id == id: ch = c
	for w in Content.worlds():
		var ms = w.get("midbosses")
		if ms == null: continue
		for i in ms.size():
			if only != "" and ms[i].id != only: continue
			var g = Run.new(app, [ch], 77 + i)
			var p = g.me
			g.world = w
			g.queue = []
			g.mid_done = true
			g.spawn_boss(i)
			g.phase = "mid"
			var S := {"hits": 0, "t": 0.0, "max": 0}
			g.on("playerHit", func(_a, _b): S.hits += 1)
			while g.boss != null and S.t < 240.0:
				if g.dead:
					g.dead = false
					g.lives = g.max_lives
					g.phase = "mid"
				g.update(C.STEP, _bot(g, p))
				g.out.clear()
				S.t += C.STEP
				S.max = max(S.max, g.bul.size())
			print("%-8s %-10s %-11s %5.1f초  맞음 %2d  최대 탄 %d" % [id, w.id, ms[i].id, S.t, S.hits, S.max])

# 다음 0.3초 동안 기체가 그 방향으로 움직인다고 보고, 가까이 올 탄의 위험을 더한다
func _danger(g, pos: Vector2, hr: float) -> float:
	var d := 0.0
	for b in g.bul:
		if b.dead: continue
		var v: Vector2 = Vector2.from_angle(b.ang) * (0.0 if (b.halt > 0.0 and b.t >= b.halt) else b.sp)
		var bp: Vector2 = Vector2(b.x, b.y)
		var rel: Vector2 = bp - pos
		if rel.length() > 90.0: continue
		var rr: float = b.b.r + hr + 3.0
		for k in [0.0, 0.08, 0.16, 0.28]:
			var q: Vector2 = rel + v * k
			var dist: float = q.length()
			if dist < rr: d += 100.0 / (1.0 + k * 6.0)
			elif dist < rr + 10.0: d += 4.0
	for bm in g.beams:
		var dir: Vector2 = Vector2.from_angle(bm.ang)
		var rel2: Vector2 = pos - Vector2(bm.x, bm.y)
		var along: float = rel2.dot(dir)
		var side: float = abs(rel2.cross(dir))
		if along > 0.0 and side < bm.width / 2.0 + hr + 6.0: d += 300.0 if bm.t > bm.warn - 0.35 else 40.0
	return d

func _bot(g, p) -> Dictionary:
	var c := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}
	if p.dash_t > 0.0: return c
	var st: Dictionary = p.def.stats
	var hr: float = st.hit_r
	var tgt = g.boss if g.boss else g.nearest(p.x, p.y)
	# 캐릭터마다 사람이 할 법한 자리: 마린·루카는 사거리가 짧은 보조 무기를 쓰려고 보스에게 붙고, 페이지는 글자 덫이 닿게 다가가고,
	# 네지는 포탑을 깔려고, 토비는 기세를 올리려고 좌우로 움직인다
	var want := Vector2(tgt.x if tgt else C.W / 2.0, 400.0)
	var style: Dictionary = STYLE.get(p.def.id, {})
	if tgt and style.has("dy"): want.y = clamp(tgt.y + style.dy, 200.0, 420.0)
	if style.has("sway"): want.x = clamp(want.x + style.sway * sin(g.time * 1.3), 12.0, C.W - 12.0)
	var best := 1e18
	var pick := Vector2.ZERO
	var pick_focus := false
	var here := _danger(g, Vector2(p.x, p.y), hr)
	for f in [false, true]:
		var sp: float = st.focus_speed if f else st.speed
		for dv in dirs:
			var np: Vector2 = Vector2(p.x, p.y) + dv * sp * 0.15
			np.x = clamp(np.x, 8.0, C.W - 8.0); np.y = clamp(np.y, 20.0, C.H - 14.0)
			var score: float = _danger(g, np, hr) + np.distance_to(want) * 0.15 + (0.5 if f else 0.0)
			if score < best:
				best = score; pick = dv; pick_focus = f
	c.ax = pick.x; c.ay = pick.y; c.focus = pick_focus
	# 피할 곳이 없으면 대시 (위험이 가장 낮은 쪽으로)
	if best >= 100.0 and here >= 100.0 and p.dash_cd <= 0.0:
		var bd := Vector2.UP
		var bs := 1e18
		for dv in dirs:
			if dv == Vector2.ZERO: continue
			var np: Vector2 = Vector2(p.x, p.y) + dv * C.DASH.dist
			if np.x < 8 or np.x > C.W - 8 or np.y < 20 or np.y > C.H - 14: continue
			var s2: float = _danger(g, np, hr)
			if s2 < bs: bs = s2; bd = dv
		c.dash = true; c.dash_dir = bd
	# 적극적인 대시: 지나가는 길에 탄이 둘 이상 있고 내릴 자리가 안전하면 뚫고 지나간다
	if dash_farm and not c.dash and p.dash_cd <= 0.0 and g.boss:
		var bd2 := Vector2.ZERO
		var bn := 1
		for dv in dirs:
			if dv == Vector2.ZERO: continue
			var a0 := Vector2(p.x, p.y)
			var a1: Vector2 = a0 + dv * C.DASH.dist
			if a1.x < 8 or a1.x > C.W - 8 or a1.y < 120 or a1.y > C.H - 14: continue
			if _danger(g, a1, hr) >= 100.0: continue
			var n := 0
			for b in g.bul:
				if b.dead: continue
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.y), a0, a1)
				if q.distance_to(Vector2(b.x, b.y)) < b.b.r + C.DODGE.r: n += 1
			if n > bn: bn = n; bd2 = dv
		if bd2 != Vector2.ZERO: c.dash = true; c.dash_dir = bd2
	if p.gauge >= 100.0 and g.boss and g.boss.state == "fight": c.burst = true
	return c

# 순수 화력 (dps: 강화 없음, dpsmax: 모든 강화 최대): 무적으로 첫 보스 밑(멀리 y 400, 가까이 보스+110)에 서서 20초 동안 준 피해. 강화 없음.
# 보스 체력은 매 갱신 되돌려 페이즈가 바뀌지 않게 한다.
func _dps(id: String, maxed := false) -> void:
	var line := "%-9s" % id
	for mode in ["far", "near", "sway"]:
		var picks: Array = []
		if maxed:
			var g0 = Run.new(app, [_char(id)], 1000)
			for u in g0.me.upgrades:
				for i in u.get("max", 1): picks.append(u.id)
		line += "  %s %5.1f" % [mode, _measure(id, mode, picks, 1000)]
	print(line)

func _char(id: String):
	for c in Content.characters():
		if c.id == id: return c
	return null

## 한 판 몫(6번) 강화를 제시 규칙대로 뽑아 공격 카드를 고르고 화력을 잰다. 고른 카드도 찍는다
func _dps1(id: String) -> void:
	var base := {}
	for mode in ["far", "near"]: base[mode] = _measure(id, mode, [], 1000)
	var g0 = Run.new(app, [_char(id)], 1000)
	for u in g0.me.upgrades:
		if u.get("cat", "atk") != "atk" or str(u.get("branch", "")).begins_with("버스트"): continue
		var picks: Array = []
		for i in u.get("max", 1): picks.append(u.id)
		var f: float = _measure(id, "far", picks, 1000)
		var n: float = _measure(id, "near", picks, 1000)
		print("  %-9s %-14s far %5.1f (%+4.0f%%)  near %5.1f (%+4.0f%%)" % [id, u.id + "x" + str(u.get("max", 1)), f, (f / base.far - 1.0) * 100.0, n, (n / base.near - 1.0) * 100.0])

func _dps6(id: String, seeds: int) -> void:
	var sum := {"far": 0.0, "near": 0.0, "sway": 0.0}
	var mx := {"far": 0.0, "near": 0.0, "sway": 0.0}
	for sd in seeds:
		var g0 = Run.new(app, [_char(id)], 2000 + sd * 31)
		var p0 = g0.me
		var picks: Array = []
		for k in 6:
			g0.pick_n = k
			g0.zone = k / 2
			var ch3: Array = g0.roll_upgrades(p0, 3)
			# 이 측정은 버스트를 쓰지 않으므로 버스트 카드는 고르지 않는다 (버스트 카드는 따로 계산으로 본다)
			var atk: Array = ch3.filter(func(u): return u.get("cat", "atk") == "atk" and not str(u.get("branch", "")).begins_with("버스트"))
			var pool: Array = atk if not atk.is_empty() else ch3
			if pool.is_empty(): continue
			var u = pool[g0.rng.randi() % pool.size()]
			g0.apply_upgrade(p0, u.id)
			picks.append(u.id)
		var line := "   %s" % ", ".join(picks)
		for mode in ["far", "near", "sway"]:
			var v := _measure(id, mode, picks, 1000)
			sum[mode] += v
			mx[mode] = max(mx[mode], v)
			line += "  %s %.0f" % [mode, v]
		print(line)
	print("%-9s 평균  far %5.1f  near %5.1f  sway %5.1f   (최고 far %.0f near %.0f)" % [id, sum.far / seeds, sum.near / seeds, sum.sway / seeds, mx.far, mx.near])

func _measure(id: String, mode: String, picks: Array, seed_: int) -> float:
		var g = Run.new(app, [_char(id)], seed_)
		g.god = true
		var p = g.me
		for pid in picks: g.apply_upgrade(p, pid)
		g.mid_done = true
		g.queue.clear()
		g.phase = "waves"
		g.wave_t = -9.0
		var dealt := 0.0
		var ft := 0.0
		var t := 0.0
		while t < 120.0 and ft < 20.0:
			var c := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}
			if g.boss:
				var wy: float = 400.0 if mode == "far" else g.boss.y + 110.0
				var wx: float = g.boss.x + (30.0 * sin(t * 2.0) if mode == "sway" else 0.0)
				var d := Vector2(wx - p.x, wy - p.y)
				if d.length() > 2.0: c.ax = d.normalized().x; c.ay = d.normalized().y
			var before: float = g.boss.hp if g.boss else 0.0
			g.update(C.STEP, c)
			g.out.clear()
			if g.boss and g.boss.state == "fight":
				dealt += before - g.boss.hp
				ft += C.STEP
				g.boss.hp = g.boss.mx
			t += C.STEP
		return dealt / max(ft, 0.01)
