# 유물: 보스 전리품 카드와 공용 진화 카드가 붙이는 효과 (수치는 모두 임시값).
# 카드의 apply 가 add(p, {kind, ...}) 로 효과를 붙이고, run.gd 가 매 프레임 update, 피해 뒤 after_hurt, 사건(kill·dash·ward·playerHit·burst)을 넘긴다.
# 그리기는 draw.gd 가 draw() 를 부른다.
# 코옵: 모든 기체의 유물이 양쪽에서 같이 돈다(탄·궤도는 그림과 판정이 같게). 피해·상태는 hurt() 가 그렇듯 호스트만 준다.
#
# 효과 종류 (kind)
#   orbit     기체 둘레를 도는 구슬 n 개. 닿은 적에게 초당 dps.               {n, r, dps, sz, col, spin}
#   volley    every 초마다 가까운 적에게 유도탄 n 발.                         {every, n, dmg, sp, sz, col, pen?, up?}
#   drone     기체 옆을 따라다니며 every 초마다 위로 곧게 쏜다.              {every, dmg, col}
#   onhit     기본 공격(src main)이 맞히면 chance 확률로 상태.                 {chance, st: slow·vuln·stun, dur, k}
#   chain     기본 공격이 every 번 맞힐 때마다 번개가 jumps 명에게 옮아간다(없으면 보스에게 한 번 더).   {every, dmg, jumps, col}
#   killburst 내가 잡은 적 자리에서 터진다.                                   {r, dmg, col}
#   killshard 내가 잡은 적 자리에서 혼 조각이 다음 적에게 날아간다.            {dmg, col}
#   heartkill 일반 적을 every 마리 잡을 때마다 하트가 떨어진다.                {every}
#   dashtrail 대시하는 길에 불을 남긴다.                                      {dps, life, col}
#   dashnova  대시가 끝나면 둘레에 피해, 적을 느리게.                          {r, dmg, slow, col}
#   dashshot  대시를 시작한 자리에 잔상이 남아 유도탄 n 발.                    {n, dmg, col}
#   graze     탄을 every 번 스칠 때마다 조각 n 발.                            {every, n, dmg, col}
#   hitguard  맞거나 결계가 막으면 화면의 적 탄이 t 초 느려진다.               {dur, k}
#   mark      every 초마다 보스에게 표식: t 초 동안 받는 피해 +k.             {every, dur, k, col}
#   execute   일반 적의 체력이 th 아래로 떨어지면 바로 쓰러진다.               {th}
#   aura      둘레 r 안의 적을 느리게 하고 초당 dps.                          {r, slow, dps, col}
#   mine      every 초마다 기체 자리에 별을 놓는다. 적이 다가오면 터진다.      {every, r, dmg, max, col}
#   refund    버스트를 쓰면 게이지를 v 만큼 돌려받는다.                        {v}
#   gazegain  스칠 때 버스트 게이지 배율 +v.                                   {v}
#   bx        보스 카드의 고유 기술 (bossfx.gd).                                 {id}
#   (공용 진화) vulnsub 보조 공격이 맞힌 적을 취약 / hunt 대시 끝에 보스 표식 / gust 대시 뒤 연사 / counter 맞을 때 반격
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const BX = preload("res://game/content/bossfx.gd")

## 카드의 apply 에서 부른다
static func add(p, r: Dictionary) -> void:
	var x := r.duplicate(true)
	x.t = 0.0
	x.n_ = 0
	x.list = []
	p.relics.append(x)

static func _has(p, kind: String):
	for r in p.relics:
		if r.kind == kind: return r
	return null

static func _col(r: Dictionary) -> Color:
	return Color(r.get("col", "ffffff"))

## 런을 만들 때 한 번: 사건 손잡이
static func init(g) -> void:
	g.on("kill", func(e, owner): _on_kill(g, e, owner))
	g.on("dash", func(p, _b): _on_dash(g, p))
	g.on("burst", func(p, _b): _on_burst(g, p))
	g.on("playerHit", func(p, _b):
		_on_guard(g, p)
		if p != null:
			for r in p.relics:
				if r.kind == "bx": BX.on_player_hit(r))
	g.on("ward", func(p, _b): _on_guard(g, p))

static func _on_kill(g, e, owner) -> void:
	if owner == null or owner < 0 or owner >= g.players.size(): return
	var p = g.players[owner]
	for r in p.relics:
		match r.kind:
			"killburst":
				r.list.append({"x": e.x, "y": e.y, "t": 0.0, "r": r.r})
				if g.auth:
					for f in g.foes:
						if not f.dead and f != e and Vector2(f.x - e.x, f.y - e.y).length() < r.r + f.r: g.hurt(f, r.dmg, p.idx, "relic")
			"killshard": BX._tell(g, p, r, ["shard", e.x, e.y])
			"bx": BX.on_kill(g, p, r, e)
			"heartkill":
				if e.boss or e.move == "hold": continue
				r.n_ += 1
				if r.n_ >= r.every and g.auth:
					r.n_ = 0
					g._drop_heart(e.x, e.y)

static func _on_dash(_g, p) -> void:
	if p == null: return
	for r in p.relics:
		if r.kind == "dashshot": r.list.append({"x": p.x, "y": p.y, "t": 0.0, "fired": false})

static func _on_burst(_g, p) -> void:
	if p == null: return
	var r = _has(p, "refund")
	if r != null: p.gauge = minf(100.0, p.gauge + r.v)
	for x in p.relics:
		if x.kind == "bx": BX.on_burst(x)

## 호스트가 알린 유물 장면 (run.gd "rl")
static func on_net(g, p, i: int, d: Array) -> void:
	if i < 0 or i >= p.relics.size(): return
	show(g, p, p.relics[i], d)

static func show(g, p, r: Dictionary, d: Array) -> void:
	if r.kind == "killshard": _shard(g, p, d[1], d[2], -PI / 2.0, r.dmg, _col(r), 260.0)
	elif r.kind == "bx": BX.on_net(g, p, r, d)

static func _on_guard(g, p) -> void:
	if p == null: return
	for r in p.relics:
		if r.kind == "hitguard" or r.kind == "counter": g.slow_bullets(r.dur, r.k)
		if r.kind == "counter" and g.auth:
			var n := 0
			for f in g.foes:
				if f.dead or n >= r.n: continue
				if Vector2(f.x - p.x, f.y - p.y).length() < r.r:
					g.hurt(f, r.dmg, p.idx, "relic")
					n += 1
			r.list.append({"x": p.x, "y": p.y, "t": 0.0, "r": r.r})

## 대시가 끝날 때 (run.gd _dash_tick)
static func dash_end(g, p) -> void:
	for r in p.relics:
		match r.kind:
			"dashnova":
				r.list.append({"x": p.x, "y": p.y, "t": 0.0, "r": r.r})
				if g.auth:
					for f in g.foes:
						if not f.dead and Vector2(f.x - p.x, f.y - p.y).length() < r.r + f.r:
							g.hurt(f, r.dmg, p.idx, "relic")
							g.slow(f, 1.5, r.slow)
			"hunt":
				if g.auth and g.boss != null and not g.boss.dead and g.boss.state == "fight": g.vuln(g.boss, r.dur, r.k)
			"gust":
				r.gt = r.time

## 맞힌 뒤 (hurt 에서, 호스트만). 쓰러뜨리기 전에 불린다. dmg 들어간 피해, base 강화 배율을 곱하기 전
static func after_hurt(g, e, p, src: String, dmg := 0.0, base := 0.0) -> void:
	for r in p.relics:
		match r.kind:
			"bx": BX.after_hurt(g, e, p, r, src, dmg, base)
			"killshard":   # 보스전: 피해를 채울 때마다 한 번 쓰러뜨린 것으로 친다
				if not e.boss: continue
				r.n_ += dmg
				if r.n_ >= BX._kill_need(g):
					r.n_ = 0.0
					BX._tell(g, p, r, ["shard", e.x, e.y])
			"onhit":
				if src == "main" and g.rng.randf() < r.chance:
					match r.st:
						"slow": g.slow(e, r.dur, r.k)
						"vuln": g.vuln(e, r.dur, r.k)
						"stun": g.stun(e, r.dur)
			"vulnsub":
				if src == "sub": g.vuln(e, r.dur, r.k)
			"execute":
				if not e.boss and e.hp > 0.0 and e.hp < e.mx * r.th:
					e.hp = 0.0
			"chain":
				if src != "main": continue
				r.n_ += 1
				if r.n_ < r.every: continue
				r.n_ = 0
				var from = e
				var hit := {e.id: true}
				for i in r.jumps:
					var best = null
					var bd := 120.0
					for f in g.foes:
						if f.dead or hit.has(f.id): continue
						var d: float = Vector2(f.x - from.x, f.y - from.y).length()
						if d < bd:
							bd = d; best = f
					if best == null:
						if i == 0 and e.boss:   # 옮아갈 적이 없으면 보스에게 한 번 더
							r.list.append({"x": e.x + 16.0, "y": e.y - 34.0, "x2": e.x, "y2": e.y, "t": 0.0})
							g.hurt(e, r.solo, p.idx, "relic")
						break
					hit[best.id] = true
					r.list.append({"x": from.x, "y": from.y, "x2": best.x, "y2": best.y, "t": 0.0})
					g.hurt(best, r.dmg, p.idx, "relic")
					from = best

## 매 프레임 (모든 기체, 양쪽)
static func update(g, p, dt: float) -> void:
	if p.relics.is_empty(): return
	for r in p.relics:
		r.t += dt
		for x in r.list: x.t += dt
		r.list = r.list.filter(func(x): return x.t < x.get("life", 0.4))
		match r.kind:
			"bx": BX.update(g, p, r, dt)
			"orbit":
				if g.auth:
					for i in r.n:
						var o: Vector2 = _orb(g, p, r, i)
						for f in g.foes:
							if not f.dead and Vector2(f.x - o.x, f.y - o.y).length() < f.r + r.sz:
								g.hurt(f, r.dps * dt, p.idx, "relic")
			"aura":
				if g.auth:
					for f in g.foes:
						if not f.dead and Vector2(f.x - p.x, f.y - p.y).length() < r.r + f.r:
							g.hurt(f, r.dps * dt, p.idx, "relic")
							if r.t > 0.5: g.slow(f, 0.6, r.slow)
					if r.t > 0.5: r.t = 0.0
			"volley":
				if r.t >= r.every and p.firing and g.nearest(p.x, p.y, 300.0) != null:
					r.t = 0.0
					for i in r.n:
						var a: float = -PI / 2.0 + (i - (r.n - 1) / 2.0) * 0.35
						var s: Dictionary = _shard(g, p, p.x, p.y - 10.0, a, r.dmg, _col(r), r.sp, r.get("sz", 3.0))
						if r.get("pen", 0) > 0: s.pen = r.pen
						if r.get("up", false): s.erase("turn")
			"drone":
				var dx: float = p.x + 18.0
				var dy: float = p.y + 6.0
				r.dx = lerpf(r.get("dx", dx), dx, minf(1.0, dt * 8.0))
				r.dy = lerpf(r.get("dy", dy), dy, minf(1.0, dt * 8.0))
				if r.t >= r.every and p.firing:
					r.t = 0.0
					var col: Color = _col(r)
					g.add_shot({"x": r.dx, "y": r.dy - 6.0, "ang": -PI / 2.0, "sp": 420.0, "dmg": r.dmg, "r": 3.0, "owner": p.idx, "src": "relic",
						"draw": func(c, s): _draw_bolt(c, s, col)})
			"dashtrail":
				if p.dash_t > 0.0 and r.t > 0.03:
					r.t = 0.0
					r.list.append({"x": p.x, "y": p.y, "t": 0.0, "life": r.life})
				if g.auth:
					for x in r.list:
						for f in g.foes:
							if not f.dead and Vector2(f.x - x.x, f.y - x.y).length() < f.r + 9.0:
								g.hurt(f, r.dps * dt / 3.0, p.idx, "relic")
			"dashshot":
				for x in r.list:
					if not x.fired and x.t > 0.25:
						x.fired = true
						for i in r.n:
							_shard(g, p, x.x, x.y, -PI / 2.0 + (i - (r.n - 1) / 2.0) * 0.5, r.dmg, _col(r), 300.0)
					x.life = 0.5
			"graze":
				var gn: int = p.graze_n
				if r.get("g0", -1) < 0: r.g0 = gn
				if gn - r.g0 >= r.every:
					r.g0 = gn
					for i in r.n:
						_shard(g, p, p.x, p.y, -PI / 2.0 + (i - (r.n - 1) / 2.0) * 0.6, r.dmg, _col(r), 320.0)
			"mark":
				if r.t >= r.every and g.boss != null and not g.boss.dead and g.boss.state == "fight":
					r.t = 0.0
					if g.auth: g.vuln(g.boss, r.dur, r.k)
					r.list.append({"x": g.boss.x, "y": g.boss.y, "t": 0.0, "life": 0.8})
			"mine":
				if r.t >= r.every and p.firing:
					r.t = 0.0
					var ms: Array = r.list.filter(func(x): return x.get("mine", false))
					if ms.size() >= r.max: r.list.erase(ms[0])
					r.list.append({"x": p.x, "y": p.y - 14.0, "t": 0.0, "life": 12.0, "mine": true})
				for x in r.list:
					if not x.get("mine", false): continue
					for f in g.foes:
						if not f.dead and Vector2(f.x - x.x, f.y - x.y).length() < f.r + 16.0:
							x.mine = false
							x.t = 0.0
							x.life = 0.35
							x.boom = true
							g.add_fx("pop", x.x, x.y)
							if g.auth:
								for f2 in g.foes:
									if not f2.dead and Vector2(f2.x - x.x, f2.y - x.y).length() < r.r + f2.r: g.hurt(f2, r.dmg, p.idx, "relic")
							break
			"gust":
				# 대시가 끝난 뒤 time 초 동안 기본 공격 간격 × k (mods.rate 를 잠시 바꿨다가 되돌린다)
				r.gt = maxf(0.0, r.get("gt", 0.0) - dt)
				var on: bool = r.gt > 0.0
				if on and not r.get("on", false):
					r.on = true
					p.mods.rate *= r.k
				elif not on and r.get("on", false):
					r.on = false
					p.mods.rate /= r.k

static func _orb(g, p, r: Dictionary, i: int) -> Vector2:
	var a: float = g.time * r.get("spin", 3.0) + TAU * i / float(r.n)
	return Vector2(p.x + cos(a) * r.r, p.y - 4.0 + sin(a) * r.r * 0.8)

static func _shard(g, p, x: float, y: float, ang: float, dmg: float, col: Color, sp: float, sz := 3.0) -> Dictionary:
	return g.add_shot({"x": x, "y": y, "ang": ang, "sp": sp, "dmg": dmg, "r": sz + 1.0, "turn": 7.0, "range": 320.0, "life": 2.2,
		"owner": p.idx, "src": "relic", "sz": sz, "draw": func(c, s): _draw_orb(c, Vector2(s.x, s.y), s.sz, col)})

# ══ 그리기
static func _draw_orb(c: CanvasItem, at: Vector2, sz: float, col: Color) -> void:
	c.draw_circle(at, sz + 2.0, Color(col.r, col.g, col.b, 0.25))
	c.draw_circle(at, sz, col)
	c.draw_circle(at, maxf(1.0, sz * 0.45), Color(1, 1, 1, 0.95))

static func _draw_bolt(c: CanvasItem, s: Dictionary, col: Color) -> void:
	c.draw_line(Vector2(s.x, s.y + 5.0), Vector2(s.x, s.y - 3.0), col, 2.0)
	c.draw_line(Vector2(s.x, s.y + 2.0), Vector2(s.x, s.y - 2.0), Color.WHITE, 1.0)

## 적 그림 아래에 까는 것 (보스를 가리지 않게)
static func draw_under(c: CanvasItem, g) -> void:
	for p in g.players:
		if p.gone: continue
		for r in p.relics:
			if r.kind == "bx": BX.draw_under(c, g, p, r)

static func draw(c: CanvasItem, g) -> void:
	for p in g.players:
		if p.gone: continue
		for r in p.relics:
			var col: Color = _col(r)
			match r.kind:
				"bx": BX.draw(c, g, p, r)
				"orbit":
					for i in r.n: _draw_orb(c, _orb(g, p, r, i), r.sz, col)
				"aura":
					c.draw_arc(Vector2(p.x, p.y), r.r, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.35), 1.0)
				"drone":
					var at: Vector2 = Vector2(r.get("dx", p.x), r.get("dy", p.y))
					c.draw_rect(Rect2(at - Vector2(3, 2), Vector2(6, 4)), col)
					c.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
				"dashtrail":
					for x in r.list:
						var a: float = 1.0 - x.t / x.life
						_draw_orb(c, Vector2(x.x, x.y + sin(x.t * 20.0) * 1.5), 2.0 + 2.0 * a, Color(col.r, col.g, col.b, a))
				"dashshot":
					for x in r.list:
						c.draw_circle(Vector2(x.x, x.y), 8.0, Color(col.r, col.g, col.b, 0.4 * (1.0 - x.t / 0.5)))
				"mine":
					for x in r.list:
						if x.get("mine", false):
							var tw: float = 0.6 + 0.4 * sin(g.time * 6.0 + x.x)
							c.draw_polyline(PackedVector2Array([Vector2(x.x, x.y - 5), Vector2(x.x + 2, x.y - 1), Vector2(x.x + 5, x.y), Vector2(x.x + 2, x.y + 1),
								Vector2(x.x, x.y + 5), Vector2(x.x - 2, x.y + 1), Vector2(x.x - 5, x.y), Vector2(x.x - 2, x.y - 1), Vector2(x.x, x.y - 5)]), Color(col.r, col.g, col.b, tw), 1.0)
						elif x.get("boom", false):
							c.draw_arc(Vector2(x.x, x.y), r.r * (0.4 + x.t / x.life), 0.0, TAU, 32, Color(col.r, col.g, col.b, 1.0 - x.t / x.life), 2.0)
				"chain":
					for x in r.list:
						var a: float = 1.0 - x.t / 0.4
						var m: Vector2 = Vector2((x.x + x.x2) / 2.0 + sin(x.t * 50.0) * 6.0, (x.y + x.y2) / 2.0)
						c.draw_polyline(PackedVector2Array([Vector2(x.x, x.y), m, Vector2(x.x2, x.y2)]), Color(col.r, col.g, col.b, a), 2.0)
						c.draw_polyline(PackedVector2Array([Vector2(x.x, x.y), m, Vector2(x.x2, x.y2)]), Color(1, 1, 1, a), 1.0)
				"mark":
					for x in r.list:
						var a: float = 1.0 - x.t / 0.8
						var rr: float = 26.0 - 10.0 * x.t / 0.8
						c.draw_arc(Vector2(x.x, x.y), rr, 0.0, TAU, 32, Color(col.r, col.g, col.b, a), 1.5)
						c.draw_line(Vector2(x.x - rr - 4.0, x.y), Vector2(x.x + rr + 4.0, x.y), Color(col.r, col.g, col.b, a), 1.0)
						c.draw_line(Vector2(x.x, x.y - rr - 4.0), Vector2(x.x, x.y + rr + 4.0), Color(col.r, col.g, col.b, a), 1.0)
				"killburst", "dashnova", "counter":
					for x in r.list:
						var a: float = 1.0 - x.t / 0.4
						c.draw_arc(Vector2(x.x, x.y), x.r * (0.3 + 0.7 * x.t / 0.4), 0.0, TAU, 32, Color(col.r, col.g, col.b, a), 2.0)
