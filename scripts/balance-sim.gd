# 밸런스 측정: 화면 없이 런을 끝까지 돌려 본다. 봇이 탄을 피하며(가끔 대시) 보스 밑에서 싸우고,
# 게이지가 차면 버스트를 쓰고, 구역이 끝나면 강화를 무작위로 고른다. 죽어도 체력을 채우고 계속해서
# 몇 번 맞았는지 센다.
# 쓰는 법: godot --headless --path . -s scripts/balance-sim.gd -- [캐릭터 id,...] [시드 수] [dash|dps|dpsmax|dps6]
#   dps 의 play: 멀리서 좌우로 달리며 고유 손놀림을 쓴다 (네지 포탑 쳐 보내기, 토비 달리다 멈춰 쏟기, 엘리·셀레스·페이지. 다른 캐릭터는 그냥 달린다)
#   dps1: 공격 카드 하나씩(최대 단계) 고른 화력을 기본과 견준다 (버스트 카드 제외)
#         뒤에 [잴 방식들] [카드 id,...] 를 붙일 수 있다 (예: dps1 focus,fdash javelin,triple. 방식은 _measure 의 설명)
#   audit [보스 id,...] [구역 0~2, 기본 1]: 보스 페이즈마다 24초씩(피해 없이) 봇을 세워 패턴을 잰다 (맞음·대시 없이 맞음·궁지·기습탄·탄 수·광선 예고). 환경 변수 DSRL_NOENV=1 이면 환경 기믹 없이
#   mid: 중간보스 24명을 하나씩 첫 구역에서 상대한다 (걸린 시간·맞은 수)
#   relic [카드 id 일부,...]: 보스 카드·진화 카드를 하나씩(진화는 재료 최대 포함) 고른 화력과, 제시에 꼭 들어가는지 본다 (전부 재면 오래 걸리니 나눠 돌린다)
#   dps6: 강화 6번(한 판 몫)을 실제 제시 규칙으로 뽑아, 보인 카드 중 공격 카드를 무작위로 고른 화력. 시드 수만큼 평균
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Assets = preload("res://game/core/assets.gd")
const Run = preload("res://game/run/run.gd")
const Bot = preload("res://game/run/bot.gd")

class FakeApp:
	var assets
	var dbg := {"god": false, "hitbox": false}   # 콘솔 /god·/hitbox (런이 본다)

var app := FakeApp.new()
var dash_farm := false     # 세 번째 인자 dash: 대시가 준비되면 탄 사이로 적극적으로 대시한다 (게이지 측정용)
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
		audit_zone = int(args[4]) if args.size() > 4 else 1
		_audit(ids[0], args[3] if args.size() > 3 else "")
		Content.release()
		quit()
		return
	if args.size() > 2 and args[2] == "mid":
		for id in ids: _mid(id, args[3] if args.size() > 3 else "")
		Content.release()
		quit()
		return
	if args.size() > 2 and args[2] == "relic":
		for id in ids: _relic(id, args[3].split(",") if args.size() > 3 else [])
		Content.release()
		quit()
		return
	if args.size() > 2 and args[2].begins_with("dps"):
		for id in ids:
			if args[2] == "dps6": _dps6(id, seeds)
			elif args[2] == "dps1": _dps1(id, args[3].split(",") if args.size() > 3 else ["far", "near"], args[4] if args.size() > 4 else "")
			else: _dps(id, args[2] == "dpsmax")
		Content.release()
		quit()
		return
	for id in ids:
		for s in seeds: _run(id, 1000 + s * 17)
	Content.release()
	quit()

func _run(id: String, seed_: int) -> void:
	var ch = null
	ch = _char(id)
	var g = Run.new(app, [ch], seed_)
	var p = g.me
	var sc: Array = g.roll_start(p, int(g.dep.cards))   # 출발 카드
	if not sc.is_empty(): g.apply_upgrade(p, sc[g.rng.randi() % sc.size()].id)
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
var audit_zone := 1   # audit 의 구역 번호 0~2 (보스 패턴 겹 수가 따라 바뀐다). 다섯 번째 인자

func _audit(id: String, only: String) -> void:
	var ch = _char(id)
	var specs: Array = []
	for w in Content.all_worlds():
		var bdef: Dictionary = w.boss
		var n: int = bdef.phases.size()
		if w.final and bdef.has("dims"):
			for i in n:
				if i == 0 or i == n - 1: specs.append([w, -1, i, false, "", bdef])
			specs.append([w, -1, n - 1, true, "", bdef])
			for w2 in Content.worlds(): for i2 in [1, 2]: specs.append([w, -1, i2, false, w2.id, bdef])
		else:   # 구역 보스, 히든 보스
			for zd in Content.zone_bosses(w):
				for i in zd.phases.size(): specs.append([w, -1, i, false, "", zd])
				specs.append([w, -1, zd.phases.size() - 1, true, "", zd])
			var ms = w.get("midbosses")
			if ms != null:
				for mi in ms.size():
					for i in ms[mi].phases.size(): specs.append([w, mi, i, false, ""])
	print("%-22s %4s %4s %5s %4s %5s %4s %5s %5s" % ["패턴", "맞음", "무대시", "궁지%", "기습", "평균탄", "최대", "탄속", "광선예고"])
	for sp in specs:
		var w = sp[0]
		var def: Dictionary = w.midbosses[sp[1]] if sp[1] >= 0 else sp[5]
		var tag: String = "%s-%d%s%s" % [def.id, sp[2] + 1, "L" if sp[3] else "", ("·" + sp[4]) if sp[4] != "" else ""]
		if only != "" and not Array(only.split(",")).any(func(o): return tag.begins_with(o + "-")): continue
		var r1 := _audit_one(ch, w, sp, true)
		var r2 := _audit_one(ch, w, sp, false)
		print("%-22s %4d %4d %5.0f %4d %5.0f %4d %5.0f %5s" % [tag, r1.hits, r2.hits, r1.cramp * 100.0, r1.surprise, r1.avg, r1.max, r1.vmax, ("%.2f" % r1.warn) if r1.warn < 99.0 else "-"])

func _audit_one(ch, w, sp: Array, use_dash: bool) -> Dictionary:
	var g = Run.new(app, [ch], 4242)
	g.no_env = OS.get_environment("DSRL_NOENV") != ""
	var p = g.me
	g.world = w
	g.queue = []
	g.mid_done = true
	g.zone = audit_zone
	g.diff = 1.0 + g.zone * C.DIFF_SCALE
	g.spawn_boss(sp[1], sp[5] if sp[1] < 0 and sp.size() > 5 else {})
	g.phase = "mid" if sp[1] >= 0 else "boss"
	var e = g.boss
	if sp[4] != "": e.dims = [sp[4]]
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
	ch = _char(id)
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

func _danger(g, pos: Vector2, hr: float) -> float:
	return Bot.danger(g, pos, hr)

func _bot(g, p) -> Dictionary:
	return Bot.decide(g, p, {"dash_farm": dash_farm})

# 순수 화력 (dps: 강화 없음, dpsmax: 모든 강화 최대): 무적으로 첫 보스 밑(멀리 y 400, 가까이 보스+110, focus·dash·ndash·fdash 는 _measure 안의 설명)에 서서 20초 동안 준 피해. 강화 없음.
# 보스 체력은 매 갱신 되돌려 페이즈가 바뀌지 않게 한다.
func _dps(id: String, maxed := false) -> void:
	var line := "%-9s" % id
	for mode in ["far", "near", "nfocus", "focus", "dash", "ndash", "fdash", "play"]:
		var picks: Array = []
		if maxed:
			var g0 = Run.new(app, [_char(id)], 1000)
			for u in g0.me.upgrades:
				for i in u.get("max", 1): picks.append(u.id)
		line += "  %s %5.1f" % [mode, _measure(id, mode, picks, 1000)]
	print(line)

## "marin#2" 처럼 쓰면 두 번째 전투 방식
func _char(id: String):
	return Content.character(id)

## 한 판 몫(6번) 강화를 제시 규칙대로 뽑아 공격 카드를 고르고 화력을 잰다. 고른 카드도 찍는다
func _dps1(id: String, modes: Array, only: String) -> void:
	var base := {}
	for mode in modes: base[mode] = _measure(id, mode, [], 1000)
	var g0 = Run.new(app, [_char(id)], 1000, "solo", 0, [], [], false, {"all": true})
	for u in g0.me.upgrades:
		if only != "" and not only.split(",").has(u.id): continue
		if only == "" and (u.get("cat", "atk") != "atk" or str(u.get("branch", "")).begins_with("버스트")): continue
		var picks: Array = []
		for i in u.get("max", 1): picks.append(u.id)
		var line := "  %-9s %-14s" % [id, u.id + "x" + str(u.get("max", 1))]
		for mode in modes:
			var v: float = _measure(id, mode, picks, 1000)
			line += "  %s %5.1f (%+4.0f%%)" % [mode, v, (v / base[mode] - 1.0) * 100.0]
		print(line)

func _relic(id: String, only = []) -> void:
	var b: float = _measure(id, "far", [], 1000)
	var g0 = Run.new(app, [_char(id)], 1000)
	for u in g0.me.upgrades:
		if not (u.has("evo") or u.has("loot")): continue
		if only.size() > 0 and not Array(only).any(func(x): return String(u.id).contains(x)): continue
		var picks: Array = []
		for m in u.get("evo", []):
			for i in g0._up_def(g0.me, m).get("max", 1): picks.append(m)
		var mb: float = _measure(id, "far", picks, 1000) if picks.size() > 0 else b
		picks.append(u.id)
		var f: float = _measure(id, "far", picks, 1000)
		var n: float = _measure(id, "near", picks, 1000)
		# 제시 확인: 진화는 재료를 채운 뒤, 보스 카드는 그 보스 이름으로 뽑는다
		var g1 = Run.new(app, [_char(id)], 1000)
		for pid in picks.slice(0, picks.size() - 1): g1.apply_upgrade(g1.me, pid)
		# 보스 카드는 셋 가운데 하나라 다시 뽑기 세 번이면 다 나온다
		var ok := false
		for sl in (3 if u.has("loot") else 1):
			for r in g1.roll_upgrades(g1.me, 3, sl, u.get("loot", "")): ok = ok or r.id == u.id
		print("  %-9s %-16s far %5.1f (%+4.0f%% 재료 대비)  near %5.1f  제시 %s" % [id, u.id, f, (f / max(mb, 0.01) - 1.0) * 100.0, n, "O" if ok else "X"])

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

## 그 캐릭터의 고유 손놀림(멀리서). 네지: 좌우로 달리며 포탑을 놓고, 곁에 포탑이 있으면 위로 대시해 쳐 보낸다.
## 토비: 좌우로 달리다 기세가 가득하면 저속으로 멈춰 쏟는다. 엘리: 멀리서 저속으로 당겨 다 차면 바로 푼다.
## 셀레스: 보스 가까이서 저속으로 막다가 빛이 차면 돌진. 페이지: 멀리서 저속으로 덫을 써 두고 다가가 순간이동, 다시 물러난다
## 마린 외줄 작살: 멀리서 버티다 줄이 다 팽팽해지면 옆으로 대시. FA-01 한계 출력: 멀리서 달구다 넘치기 직전에 대시로 뿜는다
func _play(p, c: Dictionary, t: float, boss) -> void:
	if p.def.get("form") == 2:
		var d2 := Vector2(boss.x - p.x, 400.0 - p.y)
		if d2.length() > 2.0: c.ax = d2.normalized().x; c.ay = d2.normalized().y
		c.dash_dir = Vector2.LEFT if p.x > 135.0 else Vector2.RIGHT
		if p.kit.has("rope"): c.dash = p.kit.rope.ten >= 1.0 and p.dash_cd <= 0.0
		else:
			c.focus = p.kit.lock <= 0.0 and p.kit.hot < 0.94
			c.dash = p.kit.hot >= 0.9 and p.dash_cd <= 0.0 and p.kit.lock <= 0.0
		return
	if p.def.id in ["elly", "celes", "page"]:
		var wy := 400.0
		if p.def.id == "elly": c.focus = p.kit.pull < 1.0 or p.kit.moon > 0.0 and p.kit.held <= 0.0
		elif p.def.id == "celes":
			wy = boss.y + 95.0
			c.focus = p.kit.light < 3
			c.dash = not c.focus and p.dash_cd <= 0.0 and absf(p.y - wy) < 12.0
		else:
			var u: float = fmod(t, 6.0)
			c.focus = u < 3.6 and p.y > 380.0
			if u >= 3.6 and u < 5.2:
				wy = boss.y + 90.0
				c.dash = p.y < boss.y + 170.0 and p.dash_cd <= 0.0
		var d := Vector2(boss.x - p.x, wy - p.y)
		if d.length() > 2.0: c.ax = d.normalized().x; c.ay = d.normalized().y
		return
	c.ax = 1.0 if fmod(t, 2.0) < 1.0 else -1.0
	c.ay = clamp((400.0 - p.y) / 8.0, -1.0, 1.0)
	if p.kit.has("turrets") and p.dash_cd <= 0.0:
		for tr in p.kit.turrets:
			if tr.send <= 0.0 and Vector2(tr.x - p.x, tr.y - p.y).length() < 14.0: c.dash = true
	if p.kit.has("mom"): c.focus = p.kit.full or p.kit.slide > 0.0

func _measure(id: String, mode: String, picks: Array, seed_: int) -> float:
		var g = Run.new(app, [_char(id)], seed_, "solo", 0, [], [], false, {"all": true})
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
				var wy: float = 400.0 if mode in ["far", "focus", "dash"] else g.boss.y + (62.0 if mode in ["ndash", "fdash"] else 110.0)
				var wx: float = g.boss.x + (30.0 * sin(t * 2.0) if mode == "sway" else 0.0)
				var d := Vector2(wx - p.x, wy - p.y)
				if d.length() > 2.0: c.ax = d.normalized().x; c.ay = d.normalized().y
			# focus: 멀리서 저속 1.6초 → 0.2초 풀기를 되풀이. dash: 멀리서 2초마다 좌우로 대시.
			# ndash·fdash: 보스 바로 밑(+62)에서 2초마다 보스 쪽으로 대시하고 물러난다 (fdash 는 대시할 때 저속)
			if mode in ["focus", "nfocus"]: c.focus = fmod(t, 1.8) < 1.6   # nfocus: 가까이서 같은 리듬
			elif mode in ["dash", "ndash", "fdash"] and g.boss:
				c.dash_dir = Vector2.UP if mode != "dash" else (Vector2.LEFT if int(t / 2.0) % 2 == 0 else Vector2.RIGHT)
				c.focus = mode == "fdash" and fmod(t, 2.0) > 1.8
				c.dash = fmod(t, 2.0) > 2.0 - C.STEP * 1.5
			elif mode == "play" and g.boss: _play(p, c, t, g.boss)
			var before: float = g.boss.hp if g.boss else 0.0
			g.update(C.STEP, c)
			g.out.clear()
			if g.boss and g.boss.state == "fight":
				dealt += before - g.boss.hp
				ft += C.STEP
				g.boss.hp = g.boss.mx
			t += C.STEP
		return dealt / max(ft, 0.01)
