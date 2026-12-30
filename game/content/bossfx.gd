# 보스 카드 효과: 구역 보스의 기술을 작게 옮긴 지속 효과 (카드 목록은 loot.gd. 수치는 모두 임시값).
# relics.gd 가 kind "bx" 인 유물을 이 파일로 넘긴다. 유물 하나 r = {kind "bx", id 효과 이름, t, k 차례 수, acts 진행 중인 장면, ...효과별 값}
#
# 장면(act)은 다섯 가지다. 양쪽(코옵)에서 똑같이 돌고, 피해·상태·탄 지우기는 호스트만 한다.
#   hit   warn 초 예고 뒤 (x, y) 둘레 r 에 피해 한 번.          {warn, r, dmg, slow?, stun?, vuln?, on 붙어 다닐 적 id, pre 예고 그림, fx 터짐 그림, pool 남길 웅덩이}
#   line  warn 초 예고 뒤 (x, y)에서 ang 쪽 len 길이, 폭 w 피해 한 번. {warn, len, w, dmg, col, grow 뻗는 연출}
#   pool  life 초 남아 r 안의 적에게 초당 dps.                   {r, dps, slow?, pull?, life, col, fx}
#   body  vx·vy 로 움직이며 닿은 적마다 피해 한 번.              {r, dmg, slow?, life, look 그리는 법, after 다음 장면}
#   zone  life 초 남아 r 안의 적 탄을 지운다.                    {r, life, look}
# 때린 만큼 쌓이는 효과(피해·처치)는 호스트만 알므로 _tell() 로 양쪽에서 같은 장면을 연다.
# 무작위는 _rnd(): 시드·사람·효과·차례로 정해져 양쪽이 같다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const T_SHIP = preload("res://assets/bosses/valerie-ship.png")
const T_SEAL = preload("res://assets/bosses/valerie-seal.png")
const T_HAND = preload("res://assets/bosses/loki-hand.png")
const T_SHARD = preload("res://assets/bosses/bulgasari-shard.png")
const UP := -PI / 2.0
static var off := Vector2.ZERO   # 화면 흔들림 (relics.gd draw 가 draw.gd 의 값을 넘긴다)
static var D = null              # game/run/draw.gd (빛 고리·광선·띠 도구). draw.gd 가 그리기 전에 넣어 준다
const A := 0.8                 # 그림 불투명도: 적 탄보다 옅게
const BOSS_KILL := 100.0       # 보스에게 이만큼(×구역 배율) 주면 한 번 처치한 것으로 친다 (사용자 확정: 방향)

# ══ 카드별 수치 (임시값). every 는 되풀이 간격(초)
const N := {
	"kuroha2": {"every": 0.8, "tails": 9, "dmg": 9.0},
	"kuroha3": {"every": 6.0, "hold": 3.0, "k": 0.3, "min": 14.0, "r": 26.0},
	"tsuzura1": {"every": 7.0, "life": 4.0, "r": 46.0, "slow": 0.25, "share": 0.35, "solo": 0.2},
	"tsuzura2": {"every": 5.0, "need": 14, "auto": 2.0, "n": 9, "dmg": 7.0, "dy": 74.0},
	"tsuzura3": {"every": 8.0, "life": 4.0, "gap": 0.4, "dmg": 8.0},
	"noel1": {"every": 1.8, "dmg": 10.0, "grow": 1.5, "bounce": 3},
	"noel2": {"every": 8.0, "dmg": 80.0, "sp": 90.0},
	"noel3": {"every": 4.5, "r": 34.0, "fire": 55.0, "ice": 32.0, "star": 28.0, "n": 5, "sdmg": 6.0},
	"mirabel1": {"every": 5.0, "dmg": 52.0},
	"mirabel2": {"every": 0.3, "dmg": 3.2},
	"mirabel3": {"on": 4.0, "off": 5.0, "k": 0.7, "max": 26, "dmg": 6.0},
	"fa002": {"every": 6.0, "dmg": 60.0},
	"fa003": {"on": 2.5, "off": 4.0, "gap": 0.14, "dmg": 4.2},
	"cyan2": {"every": 6.0, "n": 8, "dmg": 8.0},
	"cyan3": {"k": 0.12, "at": 9.0, "miss": 0.5},
	"lyra1": {"every": 6.0, "hold": 2.0, "r": 40.0, "dmg": 62.0},
	"lyra2": {"need": 8, "n": 8, "dmg": 14.0},
	"lyra3": {"wait": 3.0, "k": 0.35, "min": 40.0},
	"scarlet1": {"every": 9.0, "dmg": 30.0},
	"scarlet2": {"every": 7.0, "dmg": 48.0, "r": 26.0, "pull": 60.0, "dps": 9.0},
	"scarlet3": {"every": 14.0, "life": 9.0, "need": 12, "auto": 5.0, "n": 14, "dmg": 11.0},
	"elise1": {"every": 10.0, "hold": 1.2, "k": 1.8, "n": 4, "dmg": 9.0},
	"elise2": {"every": 2.4, "dmg": 9.0, "hits": 3},
	"elise3": {"every": 25.0, "n": 12, "dmg": 22.0},
	"rivetta1": {"every": 7.0, "dmg": 9.0, "sp": 230.0},
	"rivetta2": {"every": 6.0, "n": 5, "r": 20.0, "dmg": 25.0},
	"rivetta3": {"every": 12.0, "life": 5.0, "gap": 0.5, "dmg": 5.0},
	"shiori2": {"every": 3.5, "dmg": 30.0},
	"shiori3": {"every": 9.0, "need": 120.0, "life": 6.0, "gap": 0.35, "dmg": 6.0},
	"enju1": {"need": 220.0, "dmg": 26.0, "r": 28.0, "vuln": 0.1},
	"enju2": {"every": 7.0, "dmg": 90.0, "r": 26.0, "clear": 34.0, "life": 1.5},
	"enju3": {"every": 5.0, "dmg": 54.0, "n": 3},
	"nefer1": {"every": 5.5, "dmg": 60.0},
	"nefer2": {"every": 3.0, "dmg": 14.0, "sdmg": 6.0},
	"nefer3": {"every": 10.0, "life": 4.0, "push": 40.0, "dps": 22.0},
	"maite1": {"still": 1.0, "cd": 6.0, "r": 38.0, "life": 2.5},
	"maite2": {"need": 1.6, "dmg": 24.0, "r": 22.0},
	"maite3": {"every": 8.0, "show": 3.0, "dmg": 90.0},
	"hongran1": {"need": 3, "n": 10, "gold": 4.5, "m": 5, "silver": 9.0},
	"hongran2": {"every": 7.0, "dmg": 9.0, "coins": [4, 6, 9, 14, 24], "w": [35, 65, 85, 95, 100]},
	"hongran3": {"need": 30.0, "k": 0.25},
	"meari1": {"back": 3.0, "gap": 0.3, "k": 0.14},
	"meari2": {"every": 10.0},
	"meari3": {"every": 6.0, "dmg": 8.0, "last": 45.0},
	"bulgasari1": {"need": 6, "k": 0.03, "max": 5, "pct": 3, "top": 15},
	"bulgasari2": {"every": 5.0, "dmg": 58.0, "r": 32.0},
	"bulgasari3": {"every": 7.0, "dmg": 30.0, "n": 5, "gap": 0.2, "forge": 26.0},
	"sigri1": {"every": 5.0, "dmg": 36.0, "sdmg": 5.0},
	"sigri2": {"every": 10.0, "life": 4.0, "r": 26.0, "base": 6, "max": 16, "dmg": 7.0},
	"sigri3": {"every": 8.0, "dmg": 74.0, "slow": 0.35},
	"skadi1": {"every": 4.8, "aim": 1.6, "dmg": 56.0},
	"skadi2": {"every": 9.0, "dmg": 18.0},
	"skadi3": {"every": 6.0, "r": 36.0, "dmg": 44.0, "stun": 1.2, "n": 6, "sdmg": 4.0},
	"valerie1": {"every": 9.0, "dmg": 20.0, "r": 20.0},
	"valerie2": {"every": 6.0, "dmg": 52.0, "side": 26.0},
	"valerie3": {"every": 10.0, "life": 5.0, "slow": 0.4, "bslow": 0.45, "vuln": 0.15},
	"loki1": {"every": 6.0, "dmg": 31.0},
	"loki2": {"every": 6.0, "dmg": 62.0, "r": 30.0, "stun": 0.8},
	"loki3": {"every": 9.0, "life": 3.0},
	"igna1": {"gap": 0.35, "dmg": 6.0, "r": 58.0},
	"igna2": {"every": 7.0, "life": 1.4, "len": 340.0, "dps": 100.0},
	"igna3": {"every": 6.0, "dmg": 44.0, "r": 28.0, "dps": 10.0},
	"aurelia1": {"need": 3, "life": 3.0, "clear": 14.0, "r": 46.0, "dmg": 34.0},
	"aurelia2": {"need": 260.0, "dmg": 46.0, "r": 36.0},
	"aurelia3": {"every": 9.0, "life": 6.0, "r": 30.0, "k": 0.3},
	"kriemhild1": {"dmg": 90.0, "r": 60.0, "dur": 8.0, "k": 0.25, "pct": 25},
	"kriemhild2": {"every": 7.0, "life": 4.0, "dps": 22.0, "far": 200.0, "near": 70.0, "top": 2.0},
	"kriemhild3": {"every": 9.0, "life": 4.0, "w": 24.0, "gap": 0.32, "dmg": 7.0},
	"astrea1": {"need": 70.0, "stars": 5, "dmg": 55.0, "r": 50.0},
	"astrea2": {"every": 8.0, "dps": 145.0, "sp": 160.0},
	"astrea3": {"every": 9.0, "cap": 90.0, "boss": 80.0},
	"asmo1": {"every": 6.0, "dps": 14.0, "child": 8.0},
	"asmo2": {"every": 10.0, "h": 22.0, "life": 1.2, "dps": 30.0},
	"asmo3": {"every": 6.0, "dmg": 64.0, "r": 30.0},
	"silva2": {"season": 5.0, "gap": 0.4, "dmg": 4.6, "slow": 0.25},
	"silva3": {"every": 6.0, "dmg": 40.0, "hop": 24.0, "r": 36.0},
	"melissa1": {"beat": 0.9, "dmg": 11.0},
	"melissa2": {"every": 7.0, "dmg": 24.0, "r": 34.0},
	"melissa3": {"every": 4.0, "dmg": 22.0, "step": 6.0, "max": 30.0},
	# 최종보스 카드
	"nihil1": {"every": 12.0, "dur": 1.6, "min": 5},
	"kohaku_rift1": {"turn": 6.0, "gap": 0.5, "dmg": 13.0, "r": 64.0},
	"cyan_rift1": {"every": 9.0, "n": 8, "dmg": 15.0, "r": 150.0},
	"ouroboros_rift1": {"lap": 9.0, "w": 14.0, "seg": 12, "dmg": 110.0, "r": 34.0},
	"vedrfolnir_rift1": {"cd": 14.0, "see": 9.0, "clear": 40.0, "n": 6, "dmg": 14.0},
	"siferbia1": {"k": 0.3, "pct": 30, "lo": 410.0, "hi": 240.0, "step": 7},
	"pasun1": {"need": 5, "v": 12, "fall": 46.0, "pick": 20.0, "pull": 60.0},
	"wakamo1": {"life": 5.0, "gap": 0.25, "dmg": 14.0},
}
# 종이 탈이 흉내 내는 기술 (메아리)
const MIMIC := ["noel3", "mirabel1", "fa002", "scarlet1", "rivetta2", "sigri1", "skadi2", "valerie2", "loki2", "igna3", "melissa2", "asmo3"]

static func make(id: String) -> Dictionary:
	return {"kind": "bx", "id": id, "k": 0, "acts": []}

# ══ 도구
static func _rnd(g, p, r: Dictionary, salt := 0) -> RandomNumberGenerator:
	var q := RandomNumberGenerator.new()
	q.seed = hash([g.rng.seed, p.idx, r.id, r.k, salt])
	return q

static func _kill_need(g) -> float:
	return BOSS_KILL * g.diff

## 화면 안에서 싸울 수 있는 적들
static func _foes(g) -> Array:
	var a: Array = []
	for e in g.foes:
		if e.dead or e.nohome or e.y < 0.0 or e.y > g.H or e.x < 0.0 or e.x > g.W: continue
		if e.boss and (e.state != "fight" or g.foe_away(e)): continue
		a.append(e)
	return a

static func _near(g, p):
	var e = g.nearest(p.x, p.y)
	if e == null or (e.boss and e.state != "fight"): return null
	return e

static func _id(e) -> int:
	return e.id if e != null else 0

static func _hurt(g, p, e, dmg: float) -> void:
	if g.auth and dmg > 0.0: g.hurt(e, dmg, p.idx, "relic")

static func _status(g, a: Dictionary, e) -> void:
	if a.has("slow"): g.slow(e, a.get("slow_t", 1.5), a.slow)
	if a.has("stun"): g.stun(e, a.stun)
	if a.has("vuln"): g.vuln(e, 2.0, a.vuln)

static func _act(r: Dictionary, a: Dictionary) -> Dictionary:
	a.t = 0.0
	a.dead = false
	r.acts.append(a)
	return a

static func _hit(r: Dictionary, x: float, y: float, rr: float, dmg: float, warn: float, col: String, o := {}) -> Dictionary:
	var a := {"a": "hit", "x": x, "y": y, "r": rr, "dmg": dmg, "warn": warn, "life": warn + 0.35, "col": Color(col)}
	a.merge(o, true)
	return _act(r, a)

static func _line(r: Dictionary, x: float, y: float, ang: float, ln: float, w: float, dmg: float, warn: float, col: String, o := {}) -> Dictionary:
	var a := {"a": "line", "x": x, "y": y, "ang": ang, "len": ln, "w": w, "dmg": dmg, "warn": warn, "life": warn + 0.3, "col": Color(col)}
	a.merge(o, true)
	return _act(r, a)

## 유도 조각. look: 적 탄 그림 이름("모양:색")이나 이펙트 시트 이름
static func _shard(g, p, x: float, y: float, ang: float, dmg: float, look: String, o := {}) -> Dictionary:
	var s := {"x": x, "y": y, "ang": ang, "sp": 280.0, "dmg": dmg, "r": 4.0, "turn": 7.0, "range": 420.0, "life": 2.4, "owner": p.idx, "src": "relic", "look": look, "sc": 1.0,
		"draw": func(c, q): _draw_shot(c, g, q)}
	s.merge(o, true)
	return g.add_shot(s)

static func _draw_shot(c: CanvasItem, g, s: Dictionary) -> void:
	_pic(c, g, s.look, s.x, s.y, s.ang, s.sc, A, s.t)

## 그림 한 장: 탄 그림이나 이펙트 시트를 (x, y)에. 방향 있는 그림만 돌린다
static func _pic(c: CanvasItem, g, look: String, x: float, y: float, ang := 0.0, sc := 1.0, al := A, t := 0.0, mod := Color.WHITE) -> void:
	var tex: Texture2D
	var src: Rect2
	var pv: Vector2
	if g.A.bullets.has(look):
		var b: Dictionary = g.A.bullets[look]
		tex = b.tex
		src = Rect2(Vector2.ZERO, tex.get_size())
		pv = tex.get_size() / 2.0
		if not b.rot: ang = t * b.spin
	elif g.A.fx.has(look):
		var f: Dictionary = g.A.fx[look]
		tex = f.tex
		src = f.frames[int(t * f.fps) % int(f.n)]
		pv = f.pv[int(t * f.fps) % int(f.n)]
		sc /= f.d
	else: return
	_blit(c, tex, src, pv, x, y, ang, Vector2(sc, sc), Color(mod, al))

static func _blit(c: CanvasItem, tex: Texture2D, src: Rect2, pv: Vector2, x: float, y: float, ang: float, sc: Vector2, mod: Color) -> void:
	c.draw_set_transform(Vector2(x, y) + off, ang, sc)
	c.draw_texture_rect_region(tex, Rect2(-pv, src.size), src, mod)
	c.draw_set_transform(off, 0.0, Vector2.ONE)

## 한 번 재생하는 이펙트 (양쪽에서 각자. efx 는 호스트만 부르므로 쓰지 않는다)
static func _fx(g, fx_name: String, x: float, y: float, sc := 1.0, ang := 0.0) -> void:
	g._efx_local(fx_name, x, y, {"sc": sc, "rot": ang, "a": 0.75, "my": true})

## 호스트만 아는 일(맞힘·처치)로 시작하는 장면: 양쪽에서 같은 자리에 연다
static func _tell(g, p, r: Dictionary, d: Array) -> void:
	if not g.auth: return
	load("res://game/content/relics.gd").show(g, p, r, d)
	if g.mode != "host": return
	for i in p.relics.size():
		if is_same(p.relics[i], r): g.out.append(["rl", p.idx, i, d])

# ══ 매 프레임
static func update(g, p, r: Dictionary, dt: float) -> void:
	_acts(g, p, r, dt)
	var n: Dictionary = N[r.id]
	match r.id:
		"kuroha2":
			if not p.firing or r.t < n.every: return
			if r.k >= n.tails:
				if _near(g, p) == null: return
				for i in n.tails:
					var a: float = UP + (i - 4) * 0.2
					_shard(g, p, p.x + cos(a) * 22.0, p.y - 4.0 + sin(a) * 22.0, a, n.dmg, "flame:red", {"sp": 230.0, "turn": 5.0})
				r.k = 0
			else: r.k += 1
			r.t = 0.0
		"kuroha3":
			if r.has("ink"):
				var ik: Dictionary = r.ink
				ik.t += dt
				var e = g._foe_by_id.get(ik.id)
				if e == null or e.dead: r.erase("ink")
				elif ik.t >= n.hold:
					_hit(r, e.x, e.y, n.r, maxf(n.min, ik.acc * n.k), 0.0, "ff4a6a", {"fx": "kuroha-inksplat"})
					r.erase("ink")
			elif r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0
				var s := _shard(g, p, p.x, p.y - 12.0, UP, 4.0, "kuroha-talisman", {"sp": 260.0, "life": 3.0})
				s.on_hit = func(_s, e): r.ink = {"id": e.id, "t": 0.0, "acc": 0.0}
		"tsuzura1":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_act(r, {"a": "pool", "x": e.x, "y": e.y + 8.0, "r": n.r, "dps": 0.0, "slow": n.slow, "life": n.life, "col": Color("e8e0ff"), "look": "web"})
		"tsuzura2": _koto(g, p, r, n, dt)
		"tsuzura3":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_act(r, {"a": "ally", "look": "spider", "on": e.id, "x": e.x, "y": e.y - 24.0, "life": n.life, "gap": n.gap, "s": 0.0})
			for a in r.acts:
				if a.a != "ally" or a.dead: continue
				var f = g._foe_by_id.get(a.on)
				if f == null or f.dead:
					f = _near(g, p)
					if f == null: a.dead = true; continue
					a.on = f.id
				a.x = lerpf(a.x, f.x, minf(1.0, dt * 5.0))
				a.y = lerpf(a.y, maxf(12.0, f.y - f.r - 14.0), minf(1.0, dt * 5.0))
				a.s += dt
				if a.s >= a.gap and a.t > 0.5:
					a.s = 0.0
					_shard(g, p, a.x, a.y + 4.0, PI / 2.0, n.dmg, "dew:silver", {"sp": 240.0})
		"noel1":
			if r.t >= n.every and p.firing:
				r.t = 0.0
				r.k += 1
				var s := _shard(g, p, p.x, p.y - 10.0, UP + (0.9 if r.k % 2 == 0 else -0.9), n.dmg, "star:gold", {"sp": 300.0, "life": 4.0, "b": n.bounce})
				s.erase("turn")
				r.get_or_add("mine", []).append(s)
			for s in r.get("mine", []):
				if s.dead or s.b <= 0: continue
				if s.x < 5.0 or s.x > g.W - 5.0 or s.y < 8.0:
					s.b -= 1
					s.x = clampf(s.x, 6.0, g.W - 6.0); s.y = maxf(s.y, 9.0)
					s.dmg *= n.grow; s.sc += 0.35; s.r += 1.5
					var e = g.nearest(s.x, s.y)
					s.ang = atan2(e.y - s.y, e.x - s.x) if e != null else PI - s.ang
					_fx(g, "noel-star-hit", s.x, s.y)
			if r.has("mine"): r.mine = r.mine.filter(func(s): return not s.dead)
		"noel2":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0; r.k += 1
				var d: float = 1.0 if r.k % 2 == 0 else -1.0
				_act(r, {"a": "body", "look": "cat", "x": -16.0 if d > 0.0 else g.W + 16.0, "y": clampf(e.y + 4.0, 24.0, g.H * 0.6), "vx": d * n.sp * 1.6, "vy": 0.0, "r": 13.0, "dmg": n.dmg, "life": 2.2, "col": Color("7a5ad0")})
		"noel3", "mirabel1", "fa002", "scarlet1", "rivetta2", "sigri1", "skadi2", "valerie2", "loki2", "igna3", "melissa2", "asmo3":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				cast(g, p, r, r.id)
		"mirabel2":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0
				_shard(g, p, g.W - p.x, p.y - 12.0, UP, n.dmg, "mirror:violet", {"sp": 380.0, "turn": 5.0})
		"mirabel3":
			r.on = r.t < n.on and _near(g, p) != null
			if r.t >= n.on + n.off: r.t = 0.0; r.cnt = 0
			r.mx = lerpf(r.get("mx", p.x), p.x, minf(1.0, dt * 6.0))
			r.my = lerpf(r.get("my", p.y - 56.0), p.y - 56.0, minf(1.0, dt * 6.0))
			r.idle = r.get("idle", 0.0) + dt
			if not r.on: return
			for s in g.shots:
				if s.dead or s.owner != p.idx or s.get("src", "") == "relic" or s.has("prism") or absf(s.x - r.mx) > 24.0 or absf(s.y - r.my) > 10.0: continue
				s.prism = true
				if r.get("cnt", 0) >= n.max: continue
				r.cnt = r.get("cnt", 0) + 1; r.idle = 0.0
				var dm: float = clampf(s.dmg * n.k, 2.0, 24.0) if not s.get("pierce", false) else n.dmg
				_shard(g, p, s.x, r.my - 4.0, s.ang + (0.45 if r.cnt % 2 == 0 else -0.45), dm, "shard:violet", {"sp": 340.0})
			if r.idle > 0.5 and p.firing and r.get("cnt", 0) < n.max:   # 탄을 쏘지 않는 캐릭터도 거울이 스스로 조각을 낸다
				r.idle = 0.0; r.cnt = r.get("cnt", 0) + 1
				_shard(g, p, r.mx, r.my - 4.0, UP + (0.45 if r.cnt % 2 == 0 else -0.45), n.dmg, "shard:violet", {"sp": 340.0})
		"fa003":
			if r.t >= n.on + n.off: r.t = 0.0
			r.s = r.get("s", 0.0) + dt
			var e = _near(g, p)
			if r.t < n.on and p.firing and e != null and r.s >= n.gap:
				r.s = 0.0; r.k += 1
				var x: float = p.x + (26.0 if r.k % 2 == 0 else -26.0)
				_shard(g, p, x, p.y - 6.0, atan2(e.y - p.y, e.x - x), n.dmg, "bolt:cyan", {"sp": 460.0, "turn": 2.0})
		"cyan2":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0; r.k += 1
				_act(r, {"a": "ally", "look": "window", "x": 20.0 if r.k % 2 == 0 else g.W - 20.0, "y": clampf(e.y + 20.0, 40.0, g.H * 0.6), "life": 1.8, "s": 0.0, "n": n.n})
			for a in r.acts:
				if a.a != "ally" or a.dead: continue
				a.s += dt
				if a.t > 0.4 and a.n > 0 and a.s >= 0.12:
					a.s = 0.0; a.n -= 1
					var f = g.nearest(a.x, a.y)
					var an: float = atan2(f.y - a.y, f.x - a.x) if f != null else UP
					_shard(g, p, a.x, a.y, an + sin(a.n * 1.6) * 0.35, n.dmg, "packet:cyan", {"sp": 300.0})
		"cyan3":
			for s in g.shots:
				if s.dead or s.owner != p.idx or s.get("src", "") != "main" or s.has("gl"): continue
				if s.get("pierce", false) or (s.x > -6.0 and s.x < g.W + 6.0 and s.y > -6.0): continue
				s.gl = true
				var e = _near(g, p)
				if e == null: continue
				r.k += 1
				if r.k % 2 == 0: _glitch(g, p, r, e.x, e.y, s.dmg)
		"lyra1":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				if g.auth: g.stun(e, n.hold)
				_hit(r, e.x, e.y, n.r, n.dmg, n.hold, "ff9ad8", {"on": e.id, "look": "bubble", "fx": "lyrap-splash"})
		"lyra3":
			# 버스트 피해가 끊기고 wait 초 뒤 (피해를 아는 호스트가 잰다)
			if g.auth and r.get("wait", 0.0) > 0.0:
				r.wait -= dt
				if r.wait <= 0.0:
					var fs := _foes(g)
					var sum: float = maxf(n.min, r.get("acc", 0.0) * n.k)
					_tell(g, p, r, ["song"])
					for e in fs: _hurt(g, p, e, sum / fs.size())
					r.acc = 0.0
		"scarlet2":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_hit(r, e.x, e.y, n.r, n.dmg, 0.6, "4ae0c8", {"look": "anchor", "fx": "efx-temple-splash",
					"pool": {"a": "pool", "r": 48.0, "dps": n.dps, "pull": n.pull, "life": 2.5, "col": Color("4ae0c8"), "look": "whirl"}})
		"scarlet3":
			if r.t >= n.every and _near(g, p) != null and not r.has("box"):
				r.t = 0.0; r.k += 1
				r.box = {"x": clampf(p.x + _rnd(g, p, r).randf_range(-50.0, 50.0), 24.0, g.W - 24.0), "y": maxf(90.0, p.y - 96.0), "t": 0.0, "n": 0.0}
			if r.has("box"):
				var b: Dictionary = r.box
				b.t += dt
				b.n += dt * n.need / n.auto
				for s in g.shots:
					if s.dead or s.owner != p.idx or s.get("src", "") == "relic" or s.has("box") or Vector2(s.x - b.x, s.y - b.y).length() > 13.0: continue
					s.box = true
					b.n += 1.0
				if b.n >= n.need:
					for i in n.n: _shard(g, p, b.x, b.y - 4.0, UP + (i - n.n / 2.0) * 0.18, n.dmg, "coin:gold", {"sp": 200.0 + (i % 3) * 40.0, "turn": 5.0})
					_fx(g, "aurelia-burst", b.x, b.y)
					r.erase("box")
				elif b.t > n.life: r.erase("box")
		"elise1": _clock(g, p, r, n, dt)
		"elise2":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				var a: float = r.k * PI / 2.0 + PI / 4.0
				var s := _shard(g, p, p.x + cos(a) * 16.0, p.y + sin(a) * 12.0, a, n.dmg, "elisep-gear", {"pen": n.hits - 1, "sp": 260.0, "turn": 8.0, "life": 4.0, "r": 7.0, "sc": 0.8})
				# 맞으면 튕겨 나갔다가 다시 돌아와 문다 (같은 적도 다시 맞는다)
				s.on_hit = func(q, _e):
					q.back = 0.25
					q.ang += PI + 0.5
				r.get_or_add("mine", []).append(s)
			for s in r.get("mine", []):
				if s.dead or not s.has("back"): continue
				s.back -= dt
				if s.back <= 0.0:
					s.erase("back"); s.erase("skip")
			if r.has("mine"): r.mine = r.mine.filter(func(s): return not s.dead)
		"elise3":
			var fs := _foes(g)
			if r.t >= n.every and not fs.is_empty():
				r.t = 0.0
				_act(r, {"a": "pop", "look": "dial", "x": g.W / 2.0, "y": 150.0, "life": 1.4})
				for i in n.n:
					var e = fs[i % fs.size()]
					_hit(r, e.x, e.y, 12.0, n.dmg, 0.7 + i * 0.05, "ffd24a", {"on": e.id, "look": "needle", "ang": i * TAU / n.n, "one": true})
		"rivetta1":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_act(r, {"a": "body", "look": "plane", "x": e.x, "y": g.H + 20.0, "vx": 0.0, "vy": -n.sp, "r": 14.0, "dmg": 0.0, "life": 2.4, "s": 0.0, "col": Color.WHITE})
			for a in r.acts:
				if a.get("look", "") != "plane" or a.dead: continue
				a.s += dt
				var e2 = _near(g, p)
				if e2 != null: a.x = move_toward(a.x, e2.x, 40.0 * dt)
				if a.s >= 0.1 and a.y > 30.0 and (e2 == null or a.y > e2.y + 10.0):
					a.s = 0.0; r.k += 1
					var s := _shard(g, p, a.x + (7.0 if r.k % 2 == 0 else -7.0), a.y - 10.0, UP, n.dmg * 0.6, "tracer:gold", {"sp": 480.0})
					s.erase("turn")
		"rivetta3":
			if r.t >= n.every and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				_act(r, {"a": "ally", "look": "para", "dx": 32.0 if r.k % 2 == 0 else -32.0, "x": p.x, "y": -10.0, "life": n.life + 1.0, "s": 0.0})
			for a in r.acts:
				if a.a != "ally" or a.dead: continue
				a.x = lerpf(a.x, clampf(p.x + a.dx, 12.0, g.W - 12.0), minf(1.0, dt * 4.0))
				a.y = lerpf(a.y, p.y + 4.0, minf(1.0, dt * 4.0))
				a.s += dt
				var e = _near(g, p)
				if a.t > 1.0 and a.s >= n.gap and e != null:
					a.s = 0.0
					for i in 3: _shard(g, p, a.x, a.y - 8.0, atan2(e.y - a.y, e.x - a.x) + (i - 1) * 0.16, n.dmg, "tracer:gold", {"sp": 380.0, "turn": 2.5})
		"shiori2":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				var s := _shard(g, p, p.x, p.y - 12.0, UP + (0.5 if r.k % 2 == 0 else -0.5), n.dmg, "shiorip-crescent", {"sp": 260.0, "turn": 4.0, "r": 14.0, "pen": 4, "life": 2.6})
				s.on_hit = func(q, e): q.dmg = n.dmg * (2.0 - clampf(e.hp / maxf(1.0, e.mx), 0.0, 1.0))
		"shiori3": _book(g, p, r, n, dt)
		"enju2":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0; r.k += 1
				if r.k % 2 == 1: _hit(r, e.x, e.y, n.r, n.dmg, 0.9, "ff4a3a", {"on": e.id, "look": "word", "fx": "enju-ink"})
				else: _act(r, {"a": "zone", "x": p.x, "y": maxf(40.0, p.y - 44.0), "r": n.clear, "life": n.life + 0.5, "wait": 0.5, "look": "life", "col": Color("ffd24a")})
		"enju3":
			if r.t >= n.every and p.firing:
				var l := 0.0
				var rr := 0.0
				var fs := _foes(g)
				if fs.is_empty(): return
				for e in fs:
					if e.x < g.W / 2.0: l += e.hp
					else: rr += e.hp
				r.t = 0.0
				r.tilt = -1.0 if l > rr else 1.0
				var c2 := 0
				for e in fs:
					if (e.x < g.W / 2.0) != (l > rr) or c2 >= n.n: continue
					c2 += 1
					_hit(r, e.x, e.y, 18.0, n.dmg, 0.6, "ffb04a", {"on": e.id, "look": "weight", "fx": "enju-gavel", "fsc": 0.4, "one": true})
		"nefer1":
			var e = _near(g, p)
			if r.t >= n.every and p.firing and e != null:
				r.t = 0.0
				var an: float = atan2(e.y - (p.y - 30.0), e.x - p.x)
				for i in 3: _line(r, p.x, p.y - 30.0, an + (i - 1) * 0.3, 520.0, 7.0, n.dmg, 0.35, "ffd24a")
		"nefer2":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0
				var s := _shard(g, p, p.x, p.y - 10.0, UP, n.dmg, "neferp-scarab")
				s.on_hit = func(q, e):
					for i in 3:
						var a: float = q.ang + PI + (i - 1) * 0.8
						_shard(g, p, e.x + cos(a) * (e.r + 8.0), e.y + sin(a) * (e.r + 8.0), a, n.sdmg, "scarab:gold", {"sp": 190.0, "turn": 8.0})
		"nefer3":
			if r.t >= n.every and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				r.wind = n.life
			if r.get("wind", 0.0) > 0.0:
				r.wind -= dt
				if g.auth:
					for e in _foes(g):
						_hurt(g, p, e, n.dps * dt)
						if not e.boss: _push(g, e, (1.0 if r.k % 2 == 0 else -1.0) * n.push * dt, 0.0)
		"maite1":
			var q := Vector2(p.x, p.y)
			r.still = r.get("still", 0.0) + dt if q.distance_to(r.get("at", q)) < 0.6 else 0.0
			r.at = q
			if r.still >= n.still and r.t >= n.cd:
				r.t = 0.0
				_act(r, {"a": "zone", "x": p.x, "y": p.y, "r": n.r, "life": n.life, "look": "sanct", "col": Color("ffd24a")})
		"maite2":
			var q := Vector2(p.x, p.y)
			if q.distance_to(r.get("at", q)) > 0.5: r.mv = r.get("mv", 0.0) + dt
			r.at = q
			var e = _near(g, p)
			if r.get("mv", 0.0) >= n.need and e != null:
				r.mv = 0.0
				_hit(r, e.x, e.y, n.r, n.dmg, 0.35, "ffd98a", {"on": e.id, "look": "pillar", "fx": "maite-stamp"})
		"maite3":
			if r.has("q"):
				r.q.t += dt
				if r.q.t >= n.show:
					var ok: bool = int(clampf(p.x / (g.W / 3.0), 0.0, 2.0)) == r.q.c
					if ok:
						for e in _foes(g): _hit(r, e.x, e.y, 16.0, n.dmg, 0.1, "8ad4ff", {"on": e.id, "fx": "maite-verdict", "fsc": 0.6, "one": true})
					r.erase("q")
			elif r.t >= n.every and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				r.q = {"c": _rnd(g, p, r).randi() % 3, "t": 0.0}
		"hongran2":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				var v: int = _rnd(g, p, r).randi() % 100
				var i2 := 0
				while v >= n.w[i2]: i2 += 1
				var m: int = n.coins[i2]
				_fx(g, "efx-dokkaebi-yut", p.x, p.y - 34.0, 0.7)
				for i in m:
					# 도·개는 줄, 걸은 세 갈래, 윷은 고리, 모는 폭포처럼 쏟아진다
					var an: float = UP + ((i % 3 - 1) * 0.35 if i2 == 2 else ((i % 2) * 2 - 1) * 0.12 * mini(i2, 1))
					var x: float = p.x
					var y: float = p.y - 20.0 + (i / (i2 + 1)) * 6.0
					if i2 == 3: an = i * TAU / m
					elif i2 == 4: x = 12.0 + i * (g.W - 24.0) / m; y = 4.0; an = PI / 2.0
					_shard(g, p, x, y, an, n.dmg, "coin:gold", {"sp": 240.0, "turn": 6.0})
		"hongran3":
			var bf: bool = g.boss != null and g.boss.state in ["fight", "shift"]
			if not bf:
				r.bt = 0.0
				if r.get("win", false): _bet(p, r, n, false)
			elif not r.get("win", false):
				if g.boss.state == "fight": r.bt = r.get("bt", 0.0) + dt
				if r.bt >= n.need:
					_bet(p, r, n, true)
					_fx(g, "hongranp-jackpot", p.x, p.y - 20.0)
		"meari1":
			var trail: Array = r.get_or_add("trail", [])
			trail.append([Vector2(p.x, p.y), r.get("acc", 0.0)])
			r.acc = 0.0
			var back := int(n.back / C.STEP)
			if trail.size() > back:
				var q: Array = trail.pop_front()
				r.gx = q[0]
				r.sum = r.get("sum", 0.0) + q[1] * n.k
				if r.t >= n.gap:
					r.t = 0.0
					if g.auth and r.sum > 0.5:
						_tell(g, p, r, ["echo", r.gx.x, r.gx.y, r.sum])
						r.sum = 0.0
		"meari2":
			if r.t >= n.every and p.firing and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				r.as = MIMIC[_rnd(g, p, r).randi() % MIMIC.size()]
				r.show = 1.6
				cast(g, p, r, r.as)
			r.show = maxf(0.0, r.get("show", 0.0) - dt)
		"meari3":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				for i in 4: _hit(r, e.x, e.y, 24.0 if i < 3 else 40.0, n.dmg if i < 3 else n.last, 0.6 + i * 0.3, "ffe08a", {"on": e.id, "look": "mask", "ang": UP + i * PI / 2.0, "fx": "meari-laugh"})
		"sigri2":
			if r.t >= n.every and _near(g, p) != null and not r.has("ice"):
				r.t = 0.0
				r.ice = {"x": p.x, "y": maxf(40.0, p.y - 40.0), "t": 0.0, "n": 0}
			if r.has("ice"):
				r.ice.t += dt
				if g.auth:
					for b in g.bul:
						if r.ice.n < n.max and not b.dead and b.t >= b.ghost and Vector2(b.x - r.ice.x, b.y - r.ice.y).length() < n.r:
							g.clear_bullet(b, p.idx)
							r.ice.n += 1
					if r.ice.t >= n.life or r.ice.n >= n.max: _tell(g, p, r, ["ice", r.ice.x, r.ice.y, r.ice.n])
		"sigri3":
			if r.t >= n.every and _near(g, p) != null:
				r.t = 0.0
				_act(r, {"a": "body", "look": "aurora", "x": g.W / 2.0, "y": p.y - 20.0, "vx": 0.0, "vy": -80.0, "r": 7.0, "half": g.W, "dmg": n.dmg, "slow": n.slow, "slow_t": 2.0, "life": 6.0, "col": Color("7af0c0")})
		"skadi1":
			if not r.has("lock"):
				if r.t < n.every - n.aim: return
				var best = null
				for e in _foes(g):
					if best == null or e.hp > best.hp: best = e
				if best != null: r.lock = {"id": best.id, "t": 0.0, "x": best.x, "y": best.y}
			else:
				var e = g._foe_by_id.get(r.lock.id)
				r.lock.t += dt
				if e == null or e.dead: r.erase("lock"); return
				r.lock.x = e.x; r.lock.y = e.y
				if r.lock.t >= n.aim:
					r.t = 0.0
					r.erase("lock")
					var an: float = atan2(e.y - p.y, e.x - p.x)
					_line(r, p.x, p.y - 8.0, an, Vector2(e.x - p.x, e.y - p.y).length() + 10.0, 5.0, n.dmg, 0.05, "b8e6ff")
					_fx(g, "skadi-bloom", e.x, e.y)
		"bulgasari2":   # 흑철 이빨이 적을 베어 문다. 그 자리의 적 탄도 함께 삼킨다
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_hit(r, e.x, e.y, n.r, n.dmg, 0.35, "ff5a3a", {"on": e.id, "fx": "bulgasari-bite", "fsc": 0.75})
				_act(r, {"a": "zone", "look": "", "x": e.x, "y": e.y, "r": n.r + 14.0, "wait": 0.35, "life": 0.6, "col": Color("ff5a3a")})
		"bulgasari3":   # 달군 대검을 옆에서 옆으로 휘두르고 적 자리에 꽂는다
			var e = _near(g, p)
			if r.t >= n.every and p.firing and e != null:
				r.t = 0.0; r.k += 1
				var an: float = atan2(e.y - p.y, e.x - p.x)
				var d: float = 1.0 if r.k % 2 == 0 else -1.0
				for i in int(n.n): _line(r, p.x, p.y - 10.0, an + d * (i - (n.n - 1) / 2.0) * n.gap, 330.0, 16.0, n.dmg, 0.25 + i * 0.05, "ff8a3a")
				_hit(r, e.x, e.y, 26.0, n.forge, 0.6, "ff8a3a", {"on": e.id, "fx": "bulgasari-forge", "fsc": 0.6})
		"skadi3":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_hit(r, e.x, e.y, n.r, n.dmg, 0.9, "9adcff", {"look": "trap", "stun": n.stun, "fx": "skadi-snap", "sh": [n.n, n.sdmg, "shard:cyan"]})
		"valerie1":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_act(r, {"a": "pop", "look": "ship", "x": e.x, "y": 34.0, "life": 2.6})
				for i in 6: _hit(r, e.x + (i % 3 - 1) * 15.0, e.y + (i / 3) * 6.0, n.r, n.dmg, 0.7 + i * 0.2, "ffc86a", {"on": e.id, "ox": (i % 3 - 1) * 15.0, "look": "shadow", "fx": "scarlet-blast", "fsc": 0.6})
		"valerie3":
			if r.has("ed"):
				r.ed.t += dt
				if r.ed.t >= n.life: r.erase("ed"); return
				var x0: float = r.ed.c * g.W / 3.0
				var x1: float = x0 + g.W / 3.0
				for b in g.bul:   # 그 열의 적 탄은 느려진다: 이번 걸음의 일부를 되돌린다 (양쪽이 똑같이)
					if not b.dead and b.x >= x0 and b.x < x1 and not g.frozen and (b.halt <= 0.0 or b.t < b.halt or b.t > b.halt + b.hold):
						b.x -= cos(b.ang) * b.sp * dt * n.bslow
						b.y -= sin(b.ang) * b.sp * dt * n.bslow
				r.ed.s += dt
				if g.auth and r.ed.s > 0.4:
					r.ed.s = 0.0
					for e in _foes(g):
						if e.x >= x0 and e.x < x1:
							g.slow(e, 0.6, n.slow)
							g.vuln(e, 0.6, n.vuln)
			elif r.t >= n.every:
				var e = _near(g, p)
				if e != null:
					r.t = 0.0
					r.ed = {"c": int(clampf(e.x / (g.W / 3.0), 0.0, 2.0)), "t": 0.0, "s": 0.4}
		"loki1":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0; r.k += 1
				var d: float = 1.0 if r.k % 2 == 0 else -1.0
				var o := {"a": "body", "look": "chain", "x": 0.0 if d > 0.0 else g.W, "y": e.y, "vx": d * g.W / 0.5, "vy": 0.0, "r": 9.0, "dmg": n.dmg, "life": 0.5, "col": Color("8aa0c8"), "x0": 0.0 if d > 0.0 else g.W}
				var o2 := o.duplicate()
				o2.x = g.W - o.x; o2.vx = -o.vx; o2.x0 = o2.x; o2.y = e.y + 10.0
				o.after = o2
				_act(r, o)
		"loki3":
			if r.t >= n.every and _near(g, p) != null:
				r.t = 0.0
				var x: float = clampf(g.W - p.x, 24.0, g.W - 24.0)
				if absf(x - p.x) < 60.0: x = p.x + (70.0 if p.x < g.W / 2.0 else -70.0)
				_act(r, {"a": "pop", "look": "fake", "x": x, "y": p.y, "life": n.life})
				if g.auth: g.add_decoy(x, p.y, n.life)
		"igna1":
			var an: float = g.time * 2.4
			var q := Vector2(p.x + cos(an) * n.r, p.y - 10.0 + sin(an) * n.r * 0.8)
			r.fx_ = q
			if r.t >= n.gap and p.firing and sin(an) < 0.15 and _near(g, p) != null:
				r.t = 0.0
				_shard(g, p, q.x, q.y, an, n.dmg, "flame:orange", {"sp": 260.0})
		"igna2":
			if r.has("br"):
				r.br += dt
				if r.br >= n.life: r.erase("br"); return
				var an: float = _breath_ang(r, n)
				if g.auth:
					for e in _foes(g):
						var v := Vector2(e.x - p.x, e.y - p.y + 12.0)
						if v.length() < n.len and absf(angle_difference(v.angle(), an)) < 0.26 + atan2(e.r, maxf(1.0, v.length())): _hurt(g, p, e, n.dps * dt)
			elif r.t >= n.every and p.firing:
				var e = _near(g, p)
				if e != null:
					r.t = 0.0; r.k += 1
					r.br = 0.0
					r.ba = atan2(e.y - p.y, e.x - p.x)
		"nihil1":   # 무(無)의 물결: 적 탄이 잠시 흐려져 판정이 사라진다 (탄 수는 호스트가 세고 양쪽에서 함께 흐려진다)
			if g.auth and r.t >= n.every and g.bul.size() >= n.min and not g.frozen:
				r.t = 0.0
				_tell(g, p, r, ["void"])
		"kohaku_rift1":   # 뒤집히는 음양
			if r.t >= n.turn:
				r.t = 0.0; r.k += 1; r.s = 0.0
				_fx(g, "efx-pop-violet" if r.k % 2 else "efx-pop-gold", p.x, p.y - 34.0, 0.6)
			r.s = r.get("s", 0.0) + dt
			if r.s < n.gap: return
			if r.k % 2 == 0:
				if p.firing and _near(g, p) != null:
					r.s = 0.0
					_shard(g, p, p.x, p.y - 34.0, UP + 0.6 * sin(r.t * 9.0), n.dmg, "yang:white", {"sp": 250.0})
			elif g.auth:
				var b = null
				var bd: float = n.r
				for q in g.bul:
					if q.dead or q.t < q.ghost: continue
					var d := Vector2(q.x - p.x, q.y - p.y).length()
					if d < bd: bd = d; b = q
				if b != null:
					r.s = 0.0
					_tell(g, p, r, ["yin", b.x, b.y])
					g.clear_bullet(b, p.idx)
		"cyan_rift1":   # 탄막 탈취: 가까운 적 탄부터 빼앗는다
			if g.auth and r.t >= n.every and not g.frozen and _near(g, p) != null:
				var near: Array = g.bul.filter(func(b): return not b.dead and b.t >= b.ghost and Vector2(b.x - p.x, b.y - p.y).length() < n.r)
				if near.size() < 3: return
				r.t = 0.0
				near.sort_custom(func(a, b): return Vector2(a.x - p.x, a.y - p.y).length_squared() < Vector2(b.x - p.x, b.y - p.y).length_squared())
				var at: Array = []
				for b in near.slice(0, n.n):
					at.append([b.x, b.y])
					g.clear_bullet(b, p.idx)
				_tell(g, p, r, ["jack", at])
		"ouroboros_rift1":   # 세계를 두른 뱀: 가장자리를 한 바퀴 돌 때마다 덮쳐 문다
			var e = _near(g, p)
			if r.t >= n.lap:
				if e == null: r.t = n.lap - 0.3   # 물어뜯을 적이 나올 때까지 조금 더 돈다
				else:
					r.t = 0.0
					_hit(r, e.x, e.y, n.r, n.dmg, 0.45, "9ae8d8", {"on": e.id, "fx": "ouro-chomp", "fsc": 0.9})
			if g.auth:
				var segs: Array = _snake(g, r, n)
				for b in g.bul:
					if b.dead or b.t < b.ghost or (b.x > n.w * 1.6 and b.x < g.W - n.w * 1.6 and b.y > n.w * 1.6 and b.y < g.H - n.w * 1.6): continue
					for q in segs:
						if Vector2(b.x - q.x, b.y - q.y).length() < n.w: g.clear_bullet(b, p.idx); break
		"vedrfolnir_rift1":   # 천리안: 곧 맞을 탄을 알아채고 걷어 낸다
			if g.auth and r.t >= n.cd and p.inv <= 0.0 and p.dash_t <= 0.0 and not g.frozen:
				for b in g.bul:
					if b.dead or b.t < b.ghost or Vector2(b.x - p.x, b.y - p.y).length() > n.see + b.b.r: continue
					for q in g.bul:
						if not q.dead and Vector2(q.x - p.x, q.y - p.y).length() < n.clear: g.clear_bullet(q, p.idx)
					_tell(g, p, r, ["eye"])
					break
		"siferbia1":   # 높은 자리: 위에 설수록 피해가 오른다 (단계로 끊어 곱한다)
			var lv := int(roundf(clampf((n.lo - p.y) / (n.lo - n.hi), 0.0, 1.0) * n.step))
			if lv != r.k:
				p.mods.dmg *= (1.0 + n.k * lv / n.step) / (1.0 + n.k * r.k / n.step)
				r.k = lv
		"pasun1":
			for d in r.get("dew", []):
				d.t += dt
				var v := Vector2(p.x - d.x, p.y - d.y)
				if v.length() < n.pull and not g.dead: d.x += v.normalized().x * 150.0 * dt; d.y += v.normalized().y * 150.0 * dt
				else: d.y += n.fall * dt
				if v.length() < n.pick and not g.dead:
					d.gone = true
					_fx(g, "ps-nectar", p.x, p.y, 0.5)
					if g.auth: g.gain(p, n.v, true)
				elif d.y > g.H + 10.0: d.gone = true
			if r.has("dew"): r.dew = r.dew.filter(func(d): return not d.has("gone"))
		"wakamo1":
			if r.get("tails", 0.0) > 0.0:
				r.tails -= dt
				r.s = r.get("s", 0.0) + dt
				if r.s >= n.gap and _near(g, p) != null:
					r.s = 0.0; r.k += 1
					var a: float = _tail_ang(r.k * 4 % 9, g.time)
					_shard(g, p, p.x + cos(a) * 30.0, p.y + 4.0 + sin(a) * 30.0, a, n.dmg, "kitsune:blue", {"sp": 240.0, "turn": 6.0})
		"kriemhild1":   # 앙갚음: 맞거나 버스트를 쓰면 가시가 터지고 한동안 피해가 오른다
			if r.get("go", false):
				r.go = false
				_hit(r, p.x, p.y, n.r, n.dmg, 0.05, "ff3a5c", {"on": 0, "fx": "kriemhild-bloom", "fsc": n.r / 46.0})
				if r.get("rage", 0.0) <= 0.0: p.mods.dmg *= 1.0 + n.k
				r.rage = n.dur
			elif r.get("rage", 0.0) > 0.0:
				r.rage -= dt
				if r.rage <= 0.0: p.mods.dmg /= 1.0 + n.k
		"kriemhild2":   # 놓지 않는 사슬: 체력이 가장 많은 적에게 사슬을 건다. 가까울수록 세게 조인다
			if r.has("tie"):
				var e = g._foe_by_id.get(r.tie.id)
				r.tie.t += dt
				if e == null or e.dead or r.tie.t >= n.life or (e.boss and (e.state != "fight" or g.foe_away(e))): r.erase("tie"); r.t = 0.0; return
				r.tie.x = e.x; r.tie.y = e.y
				var d: float = Vector2(e.x - p.x, e.y - p.y).length()
				r.tie.k = lerpf(n.top, 1.0, clampf((d - n.near) / (n.far - n.near), 0.0, 1.0))
				r.tie.acc += dt
				if r.tie.acc >= 0.2:
					r.tie.acc -= 0.2
					_hurt(g, p, e, n.dps * r.tie.k * 0.2)
			elif r.t >= n.every - n.life:
				var best = null
				for e in _foes(g):
					if best == null or e.hp > best.hp: best = e
				if best != null: r.tie = {"id": best.id, "t": 0.0, "x": best.x, "y": best.y, "k": 1.0, "acc": 0.0}
		"kriemhild3":   # 가시 장미 울타리: 양옆에 서서 닿은 적 탄을 지우고, 장미가 꽃잎을 날린다
			if r.has("wall"):
				r.wall.t += dt
				r.wall.s += dt
				if g.auth:
					for b in g.bul:
						if not b.dead and b.t >= b.ghost and (b.x < n.w or b.x > g.W - n.w): g.clear_bullet(b, p.idx)
				if r.wall.s >= n.gap and _near(g, p) != null:
					r.wall.s = 0.0
					r.wall.n += 1
					var sd: float = 1.0 if r.wall.n % 2 else -1.0
					var y: float = clampf(p.y - 40.0 - 46.0 * (r.wall.n % 5), 40.0, g.H)
					_shard(g, p, n.w - 6.0 if sd > 0.0 else g.W - n.w + 6.0, y, UP + sd * 1.1, n.dmg, "kpetal:red", {"sp": 230.0, "turn": 6.0})
				if r.wall.t >= n.life: r.erase("wall"); r.t = 0.0
			elif r.t >= n.every - n.life and _near(g, p) != null: r.wall = {"t": 0.0, "s": 0.0, "n": 0}
		"aurelia3":
			if r.has("lt"):
				r.lt.t += dt
				r.lt.in = Vector2(p.x - r.lt.x, (p.y - r.lt.y) * 1.5).length() < n.r
				if r.lt.t >= n.life: r.erase("lt")
			elif r.t >= n.every and _near(g, p) != null:
				r.t = 0.0; r.k += 1
				var q := _rnd(g, p, r)
				r.lt = {"x": clampf(p.x + (1.0 if q.randf() < 0.5 else -1.0) * q.randf_range(30.0, 70.0), 34.0, g.W - 34.0), "y": clampf(p.y + q.randf_range(-40.0, 30.0), 220.0, g.floor_y() - 40.0), "t": 0.0, "in": false}
		"astrea2":
			if r.t >= n.every and p.firing:
				var e = _near(g, p)
				if e != null:
					r.t = 0.0
					r.row = {"x": e.x, "y": p.y - 20.0, "t": 0.0}
			if r.has("row"):
				var w: Dictionary = r.row
				w.t += dt
				if fmod(w.t, 0.75) < 0.45: w.y -= n.sp * dt   # 쉼표마다 멈춘다
				if w.y < -10.0: r.erase("row"); return
				if g.auth:
					for e in _foes(g):
						if absf(e.y - w.y) < e.r + 5.0 and absf(e.x - w.x) < 60.0 + e.r: _hurt(g, p, e, n.dps * dt)
		"astrea3":
			if r.t >= n.every and p.firing and g.auth:
				var mob = null
				var big = null
				for e in _foes(g):
					if e.boss: big = e
					elif (mob == null or e.hp > mob.hp) and e.hp < 200.0 * g.diff: mob = e
				if mob != null:
					r.t = 0.0
					var v: float = minf(mob.hp, n.cap * g.diff)
					_tell(g, p, r, ["seal", mob.x, mob.y, v])
					g.hurt(mob, mob.hp * 4.0 + 1.0, p.idx, "relic")
				elif big != null:
					r.t = 0.0
					_tell(g, p, r, ["mark", big.x, big.y, n.boss])
		"asmo1":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_act(r, {"a": "pool", "x": e.x, "y": e.y + 4.0, "r": 24.0, "dps": n.dps, "life": 4.0, "col": Color("c040a0"), "look": "ink", "kid": 1.0})
			for a in r.acts:
				if a.has("kid") and a.t >= a.kid and not a.dead:
					a.erase("kid")
					for d in [-1.0, 1.0]:
						_act(r, {"a": "pool", "x": a.x + d * 24.0, "y": a.y + 6.0, "r": 16.0, "dps": n.child, "life": 3.0, "col": Color("ff5ac8"), "look": "ink"})
		"asmo2":
			if r.t >= n.every and g.auth and g.bul.size() > 8:
				# 탄이 가장 많은 줄
				var cnt := {}
				for b in g.bul:
					if not b.dead and b.y > 60.0 and b.y < p.y - 10.0:
						var i: int = int(b.y / n.h)
						cnt[i] = cnt.get(i, 0) + 1
				var bi := -1
				for i in cnt:
					if bi < 0 or cnt[i] > cnt[bi]: bi = i
				if bi >= 0 and cnt[bi] >= 4:
					r.t = 0.0
					_tell(g, p, r, ["tape", (bi + 0.5) * n.h])
			if r.has("tape"):
				r.tape.t += dt
				if r.tape.t >= n.life: r.erase("tape"); return
				if g.auth and r.tape.t > 0.12:
					for b in g.bul:
						if not b.dead and absf(b.y - r.tape.y) < n.h / 2.0 + 2.0: g.clear_bullet(b, p.idx)
					for e in _foes(g):
						if absf(e.y - r.tape.y) < n.h / 2.0 + e.r: _hurt(g, p, e, n.dps * dt)
		"silva2":
			r.age = r.get("age", 0.0) + dt
			var e = _near(g, p)
			if r.t >= n.gap and p.firing and e != null:
				r.t = 0.0; r.k += 1
				match int(r.age / n.season) % 4:
					0: _shard(g, p, p.x, p.y - 6.0, r.k * 0.9, n.dmg, "petal:pink", {"sp": 230.0})
					1: _shard(g, p, clampf(e.x + ((r.k * 37) % 60 - 30.0), 6.0, g.W - 6.0), maxf(4.0, e.y - 60.0), PI / 2.0, n.dmg, "leaf:green", {"sp": 220.0, "turn": 6.0})
					2: _shard(g, p, p.x + ((r.k % 2) * 2 - 1) * 14.0, p.y - 6.0, UP + ((r.k % 2) * 2 - 1) * 0.8, n.dmg, "leaf:orange", {"sp": 250.0, "turn": 5.0})
					3:
						var s := _shard(g, p, p.x, p.y - 10.0, UP, n.dmg, "flake:white", {"sp": 300.0})
						s.on_hit = func(_q, f): g.slow(f, 1.2, n.slow)
		"silva3":
			var e = _near(g, p)
			if r.t >= n.every and e != null:
				r.t = 0.0
				_hit(r, e.x, e.y, n.r, n.dmg, 1.6, "a8e06a", {"on": e.id, "look": "spore", "fx": "silvap-seed-pop", "hop": 1})
		"melissa1":
			var e = _near(g, p)
			if r.t >= n.beat and p.firing and e != null:
				r.t = 0.0; r.k += 1
				_act(r, {"a": "bee", "i": r.k % 3, "on": e.id, "life": 0.8, "x": p.x, "y": p.y, "done": false})
			for a in r.acts:
				if a.a != "bee" or a.dead: continue
				var h := _bee_home(p, a.i, g.time)
				var f = g._foe_by_id.get(a.on)
				if f != null and not f.dead: a.fx = f.x; a.fy = f.y
				if not a.has("fx"): a.dead = true; continue
				var k: float = sin(clampf(a.t / a.life, 0.0, 1.0) * PI)
				var q := h.lerp(Vector2(a.fx, a.fy), k)
				a.x = q.x; a.y = q.y
				if not a.done and a.t >= a.life * 0.5:
					a.done = true
					if f != null and not f.dead: _hurt(g, p, f, n.dmg)
		"melissa3":
			var e = _near(g, p)
			if r.t >= n.every and p.firing and e != null:
				r.t = 0.0
				if r.get("last", 0) == e.id: r.n_ = mini(int(r.get("n_", 0)) + 1, int(n.max / n.step))
				else: r.n_ = 0
				r.last = e.id
				var an: float = atan2(e.y - p.y, e.x - p.x)
				_line(r, p.x, p.y - 8.0, an, Vector2(e.x - p.x, e.y - p.y).length() + 24.0, 6.0, n.dmg + r.n_ * n.step, 0.3, "ffc23a", {"grow": true})

# ══ 한 번 쓰는 기술 (스스로 쓰거나, 종이 탈이 흉내 낸다)
static func cast(g, p, r: Dictionary, id: String) -> void:
	var n: Dictionary = N[id]
	var e = _near(g, p)
	if e == null: return
	match id:
		"noel3":
			var v: int = _rnd(g, p, r, 3).randi() % 3
			_hit(r, e.x, e.y, n.r, [n.fire, n.ice, n.star][v], 0.6, ["ff8a4a", "8ae0ff", "ffe46a"][v], {"look": "potion", "v": v, "fx": ["noel-shatter-fire", "noel-shatter-ice", "noel-shatter-bolt"][v],
				"px": p.x, "py": p.y}.merged({"slow": 0.4, "slow_t": 2.0} if v == 1 else ({"sh": [n.n, n.sdmg, "star:gold"]} if v == 2 else {})))
		"mirabel1":
			var side: float = 12.0 if e.x > g.W / 2.0 else g.W - 12.0
			var m := Vector2(side, (p.y + e.y) / 2.0)
			_act(r, {"a": "pop", "look": "mirror", "x": m.x, "y": m.y, "life": 0.9})
			var d1 := m - Vector2(p.x, p.y)
			_line(r, p.x, p.y - 6.0, d1.angle(), d1.length(), 5.0, n.dmg * 0.5, 0.4, "c8b0ff")
			_line(r, m.x, m.y, atan2(e.y - m.y, e.x - m.x), 420.0, 7.0, n.dmg, 0.5, "e0d0ff")
		"fa002":
			var xs: Array = [e.x]
			for f in _foes(g):
				if xs.size() < 3 and not xs.any(func(x): return absf(x - f.x) < 24.0): xs.append(f.x)
			while xs.size() < 3: xs.append(clampf(e.x + (36.0 if xs.size() == 1 else -36.0), 8.0, g.W - 8.0))
			for x in xs: _line(r, x, p.y - 24.0, UP, p.y, 8.0, n.dmg, 0.5, "5ff0ff")
		"scarlet1":
			var left: bool = r.k % 2 == 0
			var y0: float = clampf(e.y, 60.0, g.H * 0.6)
			_act(r, {"a": "pop", "look": "galleon", "x": 10.0 if left else g.W - 10.0, "y": y0, "left": left, "life": 2.4})
			for i in 5: _line(r, 14.0 if left else g.W - 14.0, y0 + (i - 2) * 11.0, 0.0 if left else PI, g.W, 4.0, n.dmg, 0.8 + i * 0.16, "ff5a6a", {"ball": true})
		"rivetta2":
			for i in n.n: _hit(r, clampf(e.x + (i - 2) * 20.0, 6.0, g.W - 6.0), e.y, n.r, n.dmg, 0.5 + i * 0.12, "ffb04a", {"look": "shadow", "fx": "rivetta-boom", "fsc": 0.55})
		"sigri1":
			_line(r, e.x, p.y - 10.0, UP, p.y, 8.0, n.dmg, 0.45, "9adcff", {"lance": true})
			for i in 6: _act(r, {"a": "later", "at": 0.55, "life": 0.6, "s": [e.x, e.y + 60.0 + i * 12.0 - 30.0, 0.0 if i % 2 == 0 else PI, n.sdmg, "shard:cyan"]})
		"skadi2":
			var q := _rnd(g, p, r, 5)
			for i in 3:
				var left: bool = i % 2 == 0
				var a := {"a": "body", "look": "wolf", "x": -20.0 if left else g.W + 20.0, "y": clampf(e.y + q.randf_range(-60.0, 90.0), 30.0, g.H * 0.75), "r": 11.0, "dmg": n.dmg, "life": 1.3, "wait": i * 0.3, "col": Color.WHITE}
				var v := Vector2(e.x - a.x, e.y - a.y).normalized() * 300.0
				a.vx = v.x; a.vy = v.y
				a.after = {"a": "body", "look": "wolf", "home": true, "r": 11.0, "dmg": n.dmg, "life": 1.3, "col": Color.WHITE}
				_act(r, a)
		"valerie2":
			var o := Vector2(p.x, p.y - 26.0)
			var an: float = atan2(e.y - o.y, e.x - o.x)
			_fx(g, "valerie-slam", o.x, o.y, 0.6)
			_line(r, o.x, o.y, an, 480.0, 9.0, n.dmg, 0.35, "ffd8a0", {"steam": true})
			for d in [-0.3, 0.3]: _line(r, o.x, o.y, an + d, 420.0, 8.0, n.side, 0.7, "e8b070", {"steam": true})
		"loki2":
			_hit(r, e.x, e.y, n.r, n.dmg, 0.8, "8ad8ff", {"on": e.id, "look": "hand", "fx": "loki-slam", "fsc": 0.7})
			var c2 := 0
			for f in _foes(g):
				if f == e or c2 >= 2: continue
				c2 += 1
				_hit(r, f.x, f.y, 16.0, 0.0, 0.8, "8ad8ff", {"on": f.id, "look": "ring", "stun": n.stun})
		"igna3":
			_hit(r, e.x, e.y, n.r, n.dmg, 0.6, "ff8a3a", {"look": "meteor", "fx": "ignap-blast", "fsc": 0.8, "pool": {"a": "pool", "r": 24.0, "dps": n.dps, "life": 3.0, "col": Color("ff6a2a"), "look": "lava"}})
		"melissa2":
			for i in 3: _hit(r, e.x, e.y, n.r, n.dmg, 0.6 + i * 0.35, "ffc23a", {"on": e.id, "look": "hive", "i": i, "fx": "melissa-splash"})
		"asmo3":
			_hit(r, e.x, e.y, n.r, n.dmg, 0.9, "ff5ac8", {"on": e.id, "look": "heart", "fx": "asmo-kiss"})

# ══ 장면
static func _acts(g, p, r: Dictionary, dt: float) -> void:
	if g.frozen: return
	var more: Array = []
	for a in r.acts:
		if a.dead: continue
		if a.get("wait", 0.0) > 0.0 and a.a == "body":
			a.wait -= dt
			continue
		var was: float = a.t
		a.t += dt
		match a.a:
			"hit":
				if a.has("on") and a.t < a.warn + dt:
					var e = g._foe_by_id.get(a.on)
					if e != null and not e.dead: a.x = e.x + a.get("ox", 0.0); a.y = e.y
				if was <= a.warn and a.t > a.warn and not a.has("done"):
					a.done = true
					if a.has("fx"): _fx(g, a.fx, a.x, a.y, a.get("fsc", 1.0))
					if g.auth:
						for e in _foes(g):
							if a.get("one", false) and a.has("on") and e.id != a.on: continue
							if Vector2(e.x - a.x, e.y - a.y).length() < a.r + e.r:
								_hurt(g, p, e, a.dmg)
								if not e.dead: _status(g, a, e)
					if a.has("pool"):
						var q: Dictionary = a.pool.duplicate()
						q.x = a.x; q.y = a.y; q.t = 0.0; q.dead = false
						more.append(q)
					if a.has("sh"):
						for i in a.sh[0]:
							var an: float = i * TAU / a.sh[0]
							_shard(g, p, a.x + cos(an) * 26.0, a.y + sin(an) * 26.0, an, a.sh[1], a.sh[2], {"sp": 200.0})
					if a.has("hop"):   # 숲의 포자: 옆 적 둘로 옮는다. 혼자 있으면 그 적에게 한 번 더
						var c2 := 0
						for e in _foes(g):
							if c2 < 2 and e.id != a.on and Vector2(e.x - a.x, e.y - a.y).length() < 120.0:
								c2 += 1
								more.append(_spore(e, a))
						if c2 == 0:
							var e0 = g._foe_by_id.get(a.on)
							if e0 != null and not e0.dead: more.append(_spore(e0, a))
			"line":
				if was <= a.warn and a.t > a.warn:
					if a.get("steam", false):
						for i in 4: _fx(g, "valerie-vent", a.x + cos(a.ang) * (40.0 + i * 90.0), a.y + sin(a.ang) * (40.0 + i * 90.0), 0.5)
					if g.auth:
						var d := Vector2.from_angle(a.ang)
						for e in _foes(g):
							var v := Vector2(e.x - a.x, e.y - a.y)
							var al: float = v.dot(d)
							if al < -e.r or al > a.len + e.r or absf(v.cross(d)) > a.w / 2.0 + e.r: continue
							_hurt(g, p, e, a.dmg)
			"pool":
				if g.auth and (a.dps > 0.0 or a.has("pull") or a.has("slow")):
					for e in _foes(g):
						var v := Vector2(a.x - e.x, a.y - e.y)
						if v.length() > a.r + e.r * 0.5: continue
						_hurt(g, p, e, a.dps * dt)
						if a.has("slow") and int(was * 2.0) != int(a.t * 2.0): g.slow(e, 0.8, a.slow)
						if a.has("pull") and not e.boss and v.length() > 6.0:
							var m: Vector2 = v.normalized() * a.pull * dt
							_push(g, e, m.x, m.y)
			"body":
				if a.get("home", false):   # 되돌아오는 늑대: 지금 자리에서 가장 가까운 적에게 다시
					a.erase("home")
					var e = g.nearest(a.x, a.y)
					var v := Vector2((e.x if e != null else g.W / 2.0) - a.x, (e.y if e != null else 60.0) - a.y).normalized() * 300.0
					a.vx = v.x; a.vy = v.y
				a.x += a.vx * dt
				a.y += a.vy * dt
				if g.auth and a.dmg > 0.0:
					var hit: Dictionary = a.get_or_add("hit", {})
					for e in _foes(g):
						if hit.has(e.id) or absf(e.y - a.y) > a.r + e.r or absf(e.x - a.x) > a.get("half", a.r) + e.r: continue
						hit[e.id] = true
						_hurt(g, p, e, a.dmg)
						if not e.dead: _status(g, a, e)
			"zone":
				if g.auth and a.t > a.get("wait", 0.0):
					for b in g.bul:
						if not b.dead and Vector2(b.x - a.x, b.y - a.y).length() < a.r: g.clear_bullet(b, p.idx)
			"later":
				if was < a.at and a.t >= a.at: _shard(g, p, a.s[0], a.s[1], a.s[2], a.s[3], a.s[4], {"sp": 200.0})
			"statue":
				if g.auth:
					for b in g.bul:
						if not b.dead and Vector2(b.x - a.x, b.y - a.y).length() < N.aurelia1.clear: g.clear_bullet(b, p.idx)
				if a.t >= a.life - 0.02 and not a.has("done"):
					a.done = true
					var h := _spare({"x": a.x, "y": a.y}, N.aurelia1.r, N.aurelia1.dmg, "ffd24a", "aurelia-shatter")
					h.fsc = 1.6
					more.append(h)
		if a.t >= a.life:
			a.dead = true
			if a.has("after"):
				var q: Dictionary = a.after.duplicate()
				q.t = 0.0; q.dead = false
				if not q.has("x"): q.x = a.x; q.y = a.y
				more.append(q)
	r.acts = r.acts.filter(func(a): return not a.dead)
	r.acts.append_array(more)

static func _spare(at: Dictionary, rr: float, dmg: float, col: String, fx_name: String) -> Dictionary:
	return {"a": "hit", "x": at.x, "y": at.y, "r": rr, "dmg": dmg, "warn": 0.0, "life": 0.35, "col": Color(col), "fx": fx_name, "t": 0.0, "dead": false}

static func _spore(e, a: Dictionary) -> Dictionary:
	return {"a": "hit", "x": e.x, "y": e.y, "on": e.id, "r": a.r * 0.8, "dmg": N.silva3.hop, "warn": 1.1, "life": 1.45, "col": a.col, "look": "spore", "fx": "silvap-seed-pop", "t": 0.0, "dead": false}

## 일반 적을 민다 (호스트. 움직임 방식마다 기준 자리도 같이 옮긴다)
static func _push(_g, e, dx: float, dy: float) -> void:
	if e.boss: return
	if e.v.has("bx"): e.v.bx = clampf(e.v.bx + dx, 10.0, C.W - 10.0)
	else: e.x += dx
	if e.v.has("ty"): e.v.ty += dy
	elif e.v.has("by"): e.v.by += dy
	else: e.y += dy

# ══ 효과별 덩어리
## 이슬 거문고: 가로지른 은실에 내 탄이 닿을 때마다 떨리고, 다 차면 튕겨 이슬이 쏟아진다
static func _koto(g, p, r: Dictionary, n: Dictionary, dt: float) -> void:
	r.y = lerpf(r.get("y", p.y - n.dy), maxf(60.0, p.y - n.dy), minf(1.0, dt * 3.0))
	r.sh = maxf(0.0, r.get("sh", 0.0) - dt)
	if r.t < n.every or _near(g, p) == null: return
	r.n_ = r.get("n_", 0.0) + n.auto * dt
	for s in g.shots:
		if s.dead or s.owner != p.idx or s.get("src", "") == "relic" or s.has("koto") or s.y > r.y: continue
		s.koto = true
		if s.t < 1.2: r.n_ += 1.0; r.sh = 0.12
	if r.n_ < n.need: return
	r.n_ = 0.0; r.t = 0.0; r.sh = 0.4
	for i in n.n: _shard(g, p, 24.0 + i * (g.W - 48.0) / (n.n - 1), r.y, UP, n.dmg, "dew:silver", {"sp": 260.0, "turn": 4.5})
	_fx(g, "efx-tsuzura-pluck", g.W / 2.0, r.y)

## 멈춘 회중시계: 내 탄을 잠깐 세웠다가 더 세게 한꺼번에 보낸다
static func _clock(g, p, r: Dictionary, n: Dictionary, dt: float) -> void:
	if not r.has("stop"):
		if r.t >= n.every and p.firing and _near(g, p) != null:
			r.t = 0.0
			r.stop = 0.0
			r.kept = []
		return
	r.stop += dt
	for s in g.shots:
		if s.dead or s.owner != p.idx or s.get("src", "") == "relic" or s.has("held") or not s.has("sp") or s.get("pierce", false): continue
		s.held = s.sp
		s.sp = 0.0
		if s.has("life"): s.life += n.hold + 0.1
		r.kept.append(s)
	if r.stop < n.hold: return
	for s in r.kept:
		s.sp = s.held
		s.dmg *= n.k
	var e = _near(g, p)
	for i in n.n:
		var a: float = i * TAU / n.n + 0.6
		if e != null: _shard(g, p, p.x + cos(a) * 24.0, p.y + sin(a) * 24.0, a, n.dmg, "elisep-hand", {"sp": 320.0, "sc": 0.6})
	r.erase("stop")
	r.erase("kept")

## 사신의 명부: 이름이 오른 적(보스는 피해를 채우면)을 쓰러뜨리면 큰 혼이 한동안 같이 싸운다
static func _book(g, p, r: Dictionary, n: Dictionary, dt: float) -> void:
	if r.get("soul", 0.0) > 0.0:
		r.soul -= dt
		r.s = r.get("s", 0.0) + dt
		if r.s >= n.gap and p.firing and _near(g, p) != null:
			r.s = 0.0
			_shard(g, p, p.x - 22.0, p.y - 14.0, UP - 0.4, n.dmg, "shiorip-wisp", {"sp": 280.0})
		r.t = 0.0
		return
	if r.has("name"):
		var e = g._foe_by_id.get(r.name)
		if e == null or e.dead: r.erase("name")
		return
	if r.t < n.every * 0.4: return
	var pick = null
	for e in _foes(g):
		if pick == null or (pick.boss and not e.boss) or (e.boss == pick.boss and e.hp > pick.hp): pick = e
	if pick != null: r.name = pick.id; r.acc = 0.0

static func _bet(p, r: Dictionary, n: Dictionary, on: bool) -> void:
	r.win = on
	p.mods.dmg = p.mods.dmg * (1.0 + n.k) if on else p.mods.dmg / (1.0 + n.k)

static func _glitch(g, p, r: Dictionary, x: float, y: float, dmg: float) -> void:
	var a: float = _rnd(g, p, r, int(g.time * 60.0)).randf() * TAU
	var q := Vector2(clampf(x + cos(a) * 46.0, 8.0, g.W - 8.0), maxf(8.0, y + sin(a) * 46.0))
	_fx(g, "cyan-glitch", q.x, q.y)
	_shard(g, p, q.x, q.y, atan2(y - q.y, x - q.x), dmg, "packet:pink", {"sp": 260.0})

## 화면 가장자리를 도는 뱀의 마디 자리 (머리가 먼저). 왼쪽 아래에서 위로 올라가 시계 방향으로 돈다
static func _snake(g, r: Dictionary, n: Dictionary) -> Array:
	var m := 5.0
	var w: float = g.W - m * 2.0
	var h: float = g.H - m * 2.0
	var ln := (w + h) * 2.0
	var a: Array = []
	for i in n.seg:
		var d: float = fposmod(r.t / n.lap * ln - i * 9.0, ln)
		if d < h: a.append(Vector3(m, g.H - m - d, UP))
		elif d < h + w: a.append(Vector3(m + d - h, m, 0.0))
		elif d < h * 2.0 + w: a.append(Vector3(g.W - m, m + d - h - w, PI / 2.0))
		else: a.append(Vector3(g.W - m - (d - h * 2.0 - w), g.H - m, PI))
	return a

static func _tail_ang(i: int, t: float) -> float:
	return UP + (i - 4) * 0.3 + sin(t * 3.0 + i) * 0.05

static func _breath_ang(r: Dictionary, n: Dictionary) -> float:
	var k: float = r.get("br", 0.0) / n.life * 2.0 - 1.0
	return r.ba + k * 0.5 * (1.0 if r.k % 2 == 0 else -1.0)

static func _bee_home(p, i: int, t: float) -> Vector2:
	return Vector2(p.x + (i - 1) * 16.0, p.y + 20.0 + absf(i - 1) * 5.0 + sin(t * 5.0 + i) * 2.0)

# ══ 사건
## 맞힌 뒤 (호스트만). dmg 는 실제 들어간 피해, base 는 배율을 곱하기 전
static func after_hurt(g, e, p, r: Dictionary, src: String, dmg: float, base: float) -> void:
	if src == "web": return
	var n: Dictionary = N[r.id]
	if e.boss and r.id in ["lyra2", "hongran1", "aurelia1", "bulgasari1", "pasun1"]:
		r.boss_acc = r.get("boss_acc", 0.0) + dmg
		if r.boss_acc >= _kill_need(g):
			r.boss_acc = 0.0
			on_kill(g, p, r, e)
	if src == "relic": return
	match r.id:
		"kuroha3":
			if r.has("ink") and r.ink.id == e.id: r.ink.acc += base
		"tsuzura1":
			for a in r.acts:
				if a.a != "pool" or a.dead or Vector2(e.x - a.x, e.y - a.y).length() > a.r + e.r * 0.5: continue
				var others: Array = _foes(g).filter(func(f): return f != e and Vector2(f.x - a.x, f.y - a.y).length() < a.r + f.r * 0.5)
				if others.is_empty(): e.hp = maxf(0.0, e.hp - dmg * n.solo)
				else:
					for f in others: g.hurt(f, base * n.share, p.idx, "web")
				break
		"cyan3":
			if src == "main":
				r.acc = r.get("acc", 0.0) + base * n.k
				if r.acc >= n.at:
					_tell(g, p, r, ["gl", e.x, e.y, r.acc])
					r.acc = 0.0
		"lyra3":
			if src == "burst":
				r.acc = r.get("acc", 0.0) + base
				r.wait = n.wait
		"shiori3":
			if e.boss and r.get("name", 0) == e.id:
				r.acc = r.get("acc", 0.0) + dmg
				if r.acc >= n.need * g.diff: _tell(g, p, r, ["soul", e.x, e.y])
		"enju1":
			if src == "main":
				r.acc = r.get("acc", 0.0) + base
				if r.acc >= n.need:
					r.acc = 0.0
					_tell(g, p, r, ["stamp", e.x, e.y, e.id])
		"meari1": r.acc = r.get("acc", 0.0) + base
		"aurelia2":
			r.acc = r.get("acc", 0.0) + base
			var lv := int(r.acc / n.need * 6.0)
			if r.acc >= n.need:
				r.acc = 0.0; r.lv = 0
				_tell(g, p, r, ["pile", e.x, e.y, e.id])
			elif lv != r.get("lv", 0): _tell(g, p, r, ["coin", e.id, lv])
		"astrea1":
			r.acc = r.get("acc", 0.0) + base
			if r.acc >= n.need:
				r.acc = 0.0
				_tell(g, p, r, ["star", e.x + g.rng.randf_range(-24.0, 24.0), e.y + g.rng.randf_range(-20.0, 24.0)])

## 처치 (호스트만): 내가 쓰러뜨린 적, 또는 보스에게 피해를 채운 것
static func on_kill(g, p, r: Dictionary, e) -> void:
	var n: Dictionary = N[r.id]
	match r.id:
		"lyra2": _tell(g, p, r, ["note"])
		"shiori3":
			if r.get("name", 0) == e.id: _tell(g, p, r, ["soul", e.x, e.y])
		"hongran1":
			r.cnt = r.get("cnt", 0) + 1
			if r.cnt >= n.need: r.cnt = 0; _tell(g, p, r, ["pouch", e.x, e.y, g.rng.randi() % 2])
		"pasun1":
			r.cnt = r.get("cnt", 0) + 1
			if r.cnt >= n.need: r.cnt = 0; _tell(g, p, r, ["dew", e.x, e.y])
		"bulgasari1":
			if r.get("lv", 0) >= n.max: return
			r.cnt = r.get("cnt", 0) + 1
			if r.cnt >= n.need: r.cnt = 0; _tell(g, p, r, ["link"])
		"aurelia1":
			r.cnt = r.get("cnt", 0) + 1
			if r.cnt >= n.need: r.cnt = 0; _tell(g, p, r, ["statue", e.x, e.y + (e.r + 10.0 if e.boss else 0.0)])

static func on_burst(r: Dictionary) -> void:
	if r.id == "kriemhild1": r.go = true
	if r.id == "wakamo1": r.tails = N.wakamo1.life
	if r.id == "lyra3":
		r.wait = N.lyra3.wait
		r.acc = 0.0

## 맞았다 (결계가 막은 것은 아니다): 내기를 처음부터 센다
static func on_player_hit(r: Dictionary) -> void:
	if r.id == "kriemhild1": r.go = true
	if r.id == "hongran3" and not r.get("win", false): r.bt = 0.0

## 양쪽에서 같은 장면을 연다 (_tell)
static func on_net(g, p, r: Dictionary, d: Array) -> void:
	var n: Dictionary = N[r.id]
	match d[0]:
		"gl": _glitch(g, p, r, d[1], d[2], d[3])
		"void":
			_fx(g, "efx-rift-bloom-white", p.x, p.y - 60.0, 1.3)
			for b in g.bul: b.ghost = maxf(b.ghost, b.t + n.dur)
		"yin":
			_fx(g, "efx-pop-violet", d[1], d[2], 0.5)
		"jack":
			for q in d[1]:
				_fx(g, "cyan-click", q[0], q[1], 0.7)
				_shard(g, p, q[0], q[1], UP, n.dmg, "packet:pink", {"sp": 260.0, "turn": 9.0})
		"eye":
			r.t = 0.0
			_fx(g, "vedr-eye-gold", p.x, p.y, 0.8)
			for i in n.n: _shard(g, p, p.x, p.y, UP + (i - (n.n - 1) / 2.0) * 0.35, n.dmg, "feather:gold", {"sp": 330.0, "turn": 5.0})
		"dew": r.get_or_add("dew", []).append({"x": clampf(d[1], 12.0, g.W - 12.0), "y": d[2], "t": 0.0})
		"link":   # 흑철 고리가 한 마디 자란다. 이번 판이 끝날 때까지 줄지 않는다
			var lv: int = r.get("lv", 0)
			p.mods.dmg *= (1.0 + n.k * (lv + 1)) / (1.0 + n.k * lv)
			r.lv = lv + 1
			r.pop = g.time
		"echo":
			_shard(g, p, d[1], d[2] - 10.0, UP, d[3], "soul:white", {"sp": 320.0})
		"note":
			r.cnt = r.get("cnt", 0) + 1
			if r.cnt >= n.need:
				r.cnt = 0
				_fx(g, "efx-temple-song", p.x, p.y)
				for i in n.n: _shard(g, p, p.x, p.y - 6.0, UP + (i - 3.5) * 0.35, n.dmg, ["lyrap-note", "lyrap-note-aqua", "lyrap-note-gold"][i % 3], {"sp": 220.0, "turn": 5.0})
		"soul":
			r.erase("name")
			r.soul = n.life
			_fx(g, "shiorip-soulburst", d[1], d[2])
		"song":
			for e in _foes(g): _fx(g, "efx-temple-song", e.x, e.y)
			_act(r, {"a": "pop", "look": "song", "x": p.x, "y": p.y - 60.0, "life": 0.8})
		"stamp": _hit(r, d[1], d[2], n.r, n.dmg, 0.4, "ff5a3a", {"on": d[3], "look": "stamp", "vuln": n.vuln, "fx": "enju-seal", "fsc": 0.6})
		"pouch":
			_fx(g, "efx-dokkaebi-poof-gold", d[1], d[2])
			if d[3] == 0:
				for i in n.n:
					var a: float = i * TAU / n.n
					_shard(g, p, d[1] + cos(a) * 30.0, d[2] + sin(a) * 30.0, a, n.gold, "coin:gold", {"sp": 130.0, "turn": 5.0})
			else:
				for i in n.m: _shard(g, p, d[1], d[2] + 34.0, PI / 2.0 + (i - 2) * 0.4, n.silver * 1.6, "coin:gold", {"sp": 300.0, "turn": 9.0})
		"statue": _act(r, {"a": "statue", "x": d[1], "y": d[2], "life": n.life, "look": "statue"})
		"coin": r.pid = d[1]; r.lv = d[2]
		"pile":
			r.lv = 0
			_hit(r, d[1], d[2], n.r, n.dmg, 0.25, "ffd24a", {"on": d[3], "fx": "aurelia-burst"})
		"star":
			var st: Array = r.get_or_add("stars", [])
			st.append(Vector2(d[1], d[2]))
			_fx(g, "astreap-star", d[1], d[2], 0.6)
			if st.size() >= n.stars:
				var m := Vector2.ZERO
				for q in st: m += q / st.size()
				_hit(r, m.x, m.y, n.r, n.dmg, 0.35, "c8b0ff", {"look": "net", "pts": st.duplicate()})
				st.clear()
		"ice":
			r.erase("ice")
			_fx(g, "sigrip-shatter", d[1], d[2])
			var m: int = n.base + int(d[3])
			for i in m: _shard(g, p, d[1], d[2], UP + (i - (m - 1) / 2.0) * 0.22, n.dmg, "shard:cyan", {"sp": 260.0})
		"seal":
			_act(r, {"a": "pop", "look": "tome", "x": d[1], "y": d[2], "life": 0.9})
			for i in 3: _shard(g, p, d[1], d[2], i * TAU / 3.0 + UP, d[3] / 3.0, "astreap-glyph", {"sp": 220.0})
		"mark":
			_act(r, {"a": "pop", "look": "tome", "x": p.x, "y": p.y - 34.0, "life": 0.9})
			_shard(g, p, p.x, p.y - 34.0, UP, d[3], "astreap-bookmark", {"sp": 360.0})
		"tape": r.tape = {"y": d[1], "t": 0.0}

# ══ 그리기
## 적에게 붙는 예고·표시 (다른 효과 위에)
static func _draw_marks(c: CanvasItem, g, p, r: Dictionary) -> void:
	for a in r.acts:
		if a.a == "hit" or a.a == "bee": _draw_act(c, g, p, r, a)
	var n: Dictionary = N[r.id]
	var t: float = g.time
	match r.id:
		"kuroha3":
			if r.has("ink"):
				var e = g._foe_by_id.get(r.ink.id)
				if e != null:
					_pic(c, g, "kuroha-talisman", e.x, e.y - 4.0, 0.0, 0.8, A, 0.0)
					D.ring(c, Vector2(e.x, e.y), 16.0, Color(1.0, 0.3, 0.45), 0.8, UP, UP + TAU * clampf(r.ink.t / n.hold, 0.0, 1.0), 1.875)
		"skadi1":
			if r.has("lock"): _draw_scope(c, Vector2(r.lock.x, r.lock.y), r.lock.t / n.aim)
		"aurelia2":
			var lv: int = r.get("lv", 0)
			var e = g._foe_by_id.get(r.get("pid", 0))
			if lv > 0 and e != null:
				for i in lv: _pic(c, g, "aurelia-coin", e.x + ((i % 3) - 1) * 8.0, e.y - e.r - 6.0 - (i / 3) * 6.0, 0.0, 0.4, 0.9, 0.0)
		"shiori3":
			if r.get("soul", 0.0) <= 0.0 and r.has("name"):
				var e = g._foe_by_id.get(r.name)
				if e != null:
					c.draw_rect(Rect2(e.x - 4.0, e.y - e.r - 14.0, 8.0, 10.0), Color(0.93, 0.88, 0.75, 0.85))
					for i in 3: c.draw_line(Vector2(e.x - 2.5, e.y - e.r - 11.5 + i * 2.5), Vector2(e.x + 2.5, e.y - e.r - 11.5 + i * 2.5), Color(0.5, 0.1, 0.2, 0.9), 1.0)

static func draw(c: CanvasItem, g, p, r: Dictionary) -> void:
	for a in r.acts:
		if not a.a in ["hit", "bee", "pool"]: _draw_act(c, g, p, r, a)
	var n: Dictionary = N[r.id]
	var t: float = g.time
	match r.id:
		"kohaku_rift1":
			var q := Vector2(p.x, p.y - 34.0)
			var yin: bool = r.k % 2 == 1
			_pic(c, g, "yin:dark" if yin else "yang:white", q.x, q.y, 0.0, 1.0, A, t)
			D.ring(c, q, 8.0, Color("b49aff") if yin else Color.WHITE, 0.8, UP, UP + TAU * clampf(1.0 - r.t / n.turn, 0.0, 1.0), 1.25)
			if yin: D.ring(c, Vector2(p.x, p.y), n.r, Color("b49aff"), 0.09, 0.0, TAU, 1.25)
		"ouroboros_rift1":
			var segs: Array = _snake(g, r, n)
			for i in range(segs.size() - 1, -1, -1): _pic(c, g, "serphead:cyan" if i == 0 else "serp:cyan", segs[i].x, segs[i].y, segs[i].z, 1.7 - 0.07 * i, 0.7, t)
		"vedrfolnir_rift1":
			_pic(c, g, "feather:gold", p.x + 20.0, p.y - 16.0 + sin(t * 3.0) * 1.5, UP, 0.8, 0.9 if r.t >= n.cd else 0.3, t)
			if r.t < n.cd: D.ring(c, Vector2(p.x + 20.0, p.y - 16.0), 7.0, Color("ffe08a"), 0.6, UP, UP + TAU * r.t / n.cd, 1.25)
		"siferbia1":
			var k: float = r.k / float(n.step)
			if k > 0.0:
				var q := Vector2(p.x, p.y - 30.0)
				var cc := Color("ffb04a").lerp(Color("fff0b8"), k)
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(-7, 3), q + Vector2(-8, -4), q + Vector2(-3.5, -0.5), q + Vector2(0, -6), q + Vector2(3.5, -0.5), q + Vector2(8, -4), q + Vector2(7, 3)]), Color(cc, 0.3 + 0.6 * k))
				D.light(g, q, 16.0 + 8.0 * k, Color("ffb04a"), 0.5 * k)
		"pasun1":
			for d in r.get("dew", []):
				D.light(g, Vector2(d.x, d.y), 16.0, Color("ffd98a"), 0.5)
				_pic(c, g, "psdew:gold", d.x, d.y + sin(d.t * 5.0), 0.0, 1.3, 0.95, t)
		"wakamo1":
			var tl: float = r.get("tails", 0.0)
			if tl > 0.0:
				var al: float = clampf(minf(tl * 3.0, (n.life - tl) * 5.0), 0.0, 1.0)
				for i in 9:
					var a: float = _tail_ang(i, t)
					var q := Vector2(p.x, p.y + 4.0)
					var e := q + Vector2.from_angle(a) * 30.0 * al
					c.draw_polyline(PackedVector2Array([q, q + Vector2.from_angle(a - 0.16) * 17.0 * al, e]), Color(0.86, 0.9, 1.0, 0.5 * al), 3.5)
					_pic(c, g, "wk-foxfire", e.x, e.y, 0.0, 0.5, A * al, t + i * 0.1)
		"kuroha2":
			for i in r.k:
				var a: float = UP + (i - 4) * 0.2 + sin(t * 3.0 + i) * 0.03
				var q := Vector2(p.x, p.y + 4.0)
				var m := q + Vector2.from_angle(a - 0.12) * 14.0
				var e := q + Vector2.from_angle(a) * 24.0
				c.draw_polyline(PackedVector2Array([q, m, e]), Color(0.16, 0.05, 0.2, 0.75), 3.0)
				_pic(c, g, "kuroha-wisp", e.x, e.y, 0.0, 0.45, A, t + i * 0.1)
		"bulgasari1":   # 등 뒤의 흑철 고리: 먹은 만큼 가시 마디가 늘어난다
			var lv: int = r.get("lv", 0)
			var q := Vector2(p.x, p.y - 2.0)
			var hot: float = maxf(0.0, 1.0 - (t - r.get("pop", -9.0)) / 0.6)
			for i in range(-lv, lv + 1):
				var a: float = UP + i * 0.42
				var sz: Vector2 = T_SHARD.get_size() * (0.27 + 0.05 * hot)
				c.draw_set_transform(q + Vector2.from_angle(a) * (27.0 + 2.0 * hot) + D.off, a + PI / 2.0, Vector2.ONE)
				c.draw_texture_rect(T_SHARD, Rect2(-sz / 2.0, sz), false, Color(1.0 + 0.9 * hot, 1.0 + 0.2 * hot, 1.0, 0.95))
			c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		"tsuzura2":
			var y: float = r.get("y", p.y - n.dy)
			var sh: float = r.get("sh", 0.0)
			var ready: bool = r.t >= n.every
			var pts := PackedVector2Array()
			for i in 19: pts.append(Vector2(i * g.W / 18.0, y + sin(i * PI / 6.0) * sin(t * 60.0) * sh * 14.0))
			c.draw_polyline(pts, Color(0.92, 0.9, 1.0, 0.55 if ready else 0.18), 1.0)
			if ready:
				for i in int(n.n * clampf(r.get("n_", 0.0) / n.need, 0.0, 1.0)): c.draw_circle(Vector2(24.0 + i * (g.W - 48.0) / (n.n - 1), y + 2.0), 1.8, Color(0.75, 0.95, 1.0, 0.8))
		"mirabel2":
			var sheet: Dictionary = g.A.chars[p.look].sheet
			var src: Rect2 = g.A.char_src(sheet, g.player_frame(p))
			var dst: Rect2 = g.A.char_dst(sheet, g.W - p.x, p.y)
			c.draw_texture_rect_region(sheet.tex, dst, src, Color(0.8, 0.7, 1.0, 0.38))
			D.ring(c, dst.get_center(), 22.0, Color(0.85, 0.8, 1.0), 0.3, 0.0, TAU, 1.25)
		"mirabel3":
			if r.get("on", false): _pic(c, g, "efx-mirabel-kaleido", r.mx, r.my, 0.0, 0.45, 0.7, t)
		"fa003":
			for d in [-26.0, 26.0]: _pic(c, g, "fa00p-drone", p.x + d, p.y - 2.0 + sin(t * 4.0 + d) * 1.5, UP, 1.0, A if r.t < n.on else 0.4, t)
		"lyra2":
			for i in r.get("cnt", 0): _pic(c, g, ["lyrap-note", "lyrap-note-aqua", "lyrap-note-gold"][i % 3], p.x + (i - 3.5) * 8.0, p.y + 24.0 + sin(t * 5.0 + i) * 2.0, 0.0, 0.7, A, t)
		"scarlet3":
			if r.has("box"):
				var im: Texture2D = g.A.enemies["mimic"].tex
				c.draw_texture(im, Vector2(roundf(r.box.x - im.get_width() / 2.0), roundf(r.box.y - im.get_height() / 2.0 + sin(t * 3.0) * 2.0)), Color(1, 1, 1, 0.9))
				D.ring(c, Vector2(r.box.x, r.box.y), 15.0, Color(1.0, 0.85, 0.35), 0.8, UP, UP + TAU * clampf(r.box.n / n.need, 0.0, 1.0), 1.875)
		"elise1":
			if r.has("stop"):
				_pic(c, g, "elisep-dial", p.x, p.y, 0.0, 0.5, 0.55, t)
				for s in r.kept:
					if not s.dead: D.ring(c, Vector2(s.x, s.y), 4.0, Color(1.0, 0.85, 0.4), 0.5, 0.0, TAU, 1.25)
		"elise2":
			for i in 4:
				var a: float = t * 1.4 + i * PI / 2.0
				var e := Vector2(p.x + cos(a) * 18.0, p.y + sin(a) * 14.0)
				c.draw_line(Vector2(p.x, p.y), e, Color(0.65, 0.48, 0.25, 0.7), 2.0)
				_pic(c, g, "elisep-gear", e.x, e.y, 0.0, 0.4, A, t)
		"shiori3":
			if r.get("soul", 0.0) > 0.0: _pic(c, g, "shiorip-wisp", p.x - 22.0, p.y - 12.0 + sin(t * 4.0) * 3.0, UP, 1.5, A, t)
		"enju3":
			var tl: float = r.get("tilt", 0.0) * 5.0 * clampf(1.5 - r.t, 0.0, 1.0)
			var o := Vector2(p.x, p.y - 32.0)
			c.draw_line(o + Vector2(-13.0, -tl), o + Vector2(13.0, tl), Color(1.0, 0.82, 0.4, 0.75), 1.5)
			c.draw_line(o, o + Vector2(0, 8), Color(1.0, 0.82, 0.4, 0.75), 1.5)
			for d in [-1.0, 1.0]: D.ring(c, o + Vector2(13.0 * d, tl * d + 3.0), 4.0, Color(1.0, 0.82, 0.4), 0.75, 0.0, PI, 1.875)
		"nefer1":
			var k: float = clampf(r.t / n.every, 0.0, 1.0)
			_orb(c, g, Vector2(p.x, p.y - 30.0), 4.0 + 2.0 * k, Color(1.0, 0.75 + 0.2 * k, 0.3), 0.3 + 0.6 * k)
			D.ring(c, Vector2(p.x, p.y - 30.0), 8.0, Color(1.0, 0.85, 0.4), 0.8, UP, UP + TAU * k, 1.25)
		"nefer3":
			if r.get("wind", 0.0) > 0.0:
				var d: float = 1.0 if r.k % 2 == 0 else -1.0
				var al: float = 0.35 * clampf(minf(r.wind, n.life - r.wind) * 2.0, 0.0, 1.0)
				for i in 40:
					var y: float = fmod(i * 53.7, g.H * 0.62) + 20.0
					var x: float = fposmod(i * 91.3 + d * t * (140.0 + i % 5 * 30.0), g.W + 40.0) - 20.0
					c.draw_line(Vector2(x, y), Vector2(x - d * 9.0, y + 1.0), Color(0.95, 0.78, 0.45, al), 1.0)
		"maite3":
			if r.has("q"):
				var x0: float = r.q.c * g.W / 3.0
				var k: float = r.q.t / n.show
				var y: float = g.H * 0.6
				D.lane(c, g, Vector2(x0 + g.W / 6.0, g.H), -PI / 2.0, g.H - y, g.W / 3.0 - 4.0, Color(0.45, 0.8, 1.0), 0.3 + 0.25 * k, t)
				_pic(c, g, "maite-rise", x0 + g.W / 6.0, y - 4.0, 0.0, 0.6, A, 0.3)
				c.draw_rect(Rect2(x0 + 12.0, y + 16.0, (g.W / 3.0 - 24.0) * k, 2.0), Color(0.6, 0.9, 1.0, 0.8))
		"hongran3":
			if g.boss != null and g.boss.state in ["fight", "shift"]:
				var won: bool = r.get("win", false)
				_pic(c, g, "hongranp-coin", p.x + 20.0, p.y - 18.0, 0.0, 1.0, A if won else 0.6, t)
				if not won: D.ring(c, Vector2(p.x + 20.0, p.y - 18.0), 7.0, Color(1.0, 0.85, 0.35), 0.8, UP, UP + TAU * clampf(r.get("bt", 0.0) / n.need, 0.0, 1.0), 1.25)
		"meari1":
			if r.has("gx"):
				var sheet: Dictionary = g.A.chars[p.look].sheet
				c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, r.gx.x, r.gx.y), g.A.char_src(sheet, g.player_frame(p)), Color(1, 1, 1, 0.22))
				var tr: Array = r.trail
				for i in range(0, tr.size(), 30): _pic(c, g, "print:white", tr[i][0].x, tr[i][0].y + 14.0, UP, 0.7, 0.3, 0.0)
		"meari2":
			_pic(c, g, "meari-mask", p.x + 20.0, p.y - 20.0 + sin(t * 3.0) * 2.0, 0.0, 0.7 if r.get("show", 0.0) <= 0.0 else 0.95, A, t)
		"sigri2":
			if r.has("ice"):
				var q := Vector2(r.ice.x, r.ice.y)
				var k: float = float(r.ice.n) / n.max
				for i in 6:
					var a: float = i * TAU / 6.0 + t * 0.3
					var e: Vector2 = q + Vector2.from_angle(a) * (n.r - 6.0)
					var s := Vector2.from_angle(a + PI / 2.0) * 4.0
					var ax := Vector2.from_angle(a)
					c.draw_colored_polygon(PackedVector2Array([e + s, e + ax * 9.0, e - ax * 6.0]), Color(0.85, 0.97, 1.0, 0.45 + 0.4 * k))
					c.draw_colored_polygon(PackedVector2Array([e - s, e + ax * 9.0, e - ax * 6.0]), Color(0.42, 0.74, 1.0, 0.45 + 0.4 * k))
				D.ring(c, q, n.r, Color(0.75, 0.95, 1.0), 0.45, 0.0, TAU, 1.25)
		"valerie3":
			if r.has("ed"):
				var x0: float = r.ed.c * g.W / 3.0
				var al: float = clampf(minf(r.ed.t * 3.0, (n.life - r.ed.t) * 3.0), 0.0, 1.0)
				c.draw_rect(Rect2(x0, 0.0, g.W / 3.0, g.H), Color(0.85, 0.6, 0.3, 0.07 * al))
				for x in [x0, x0 + g.W / 3.0]: c.draw_line(Vector2(x, 0), Vector2(x, g.H), Color(0.95, 0.75, 0.4, 0.35 * al), 1.0)
				var sz: Vector2 = T_SEAL.get_size()
				_blit(c, T_SEAL, Rect2(Vector2.ZERO, sz), sz / 2.0, x0 + g.W / 6.0, 70.0, 0.0, Vector2(0.5, 0.5), Color(1, 1, 1, 0.5 * al))
		"igna1":
			if r.has("fx_"): _pic(c, g, "ignap-meteor", r.fx_.x, r.fx_.y, t * 2.4 + PI / 2.0, 0.55, A, t)
		"aurelia3":
			if r.has("lt"):
				var q := Vector2(r.lt.x, r.lt.y)
				var al: float = clampf(minf(r.lt.t * 3.0, (n.life - r.lt.t) * 2.0), 0.0, 1.0) * (1.0 if r.lt.in else 0.6)
				var gc := Color(1.0, 0.9, 0.55)
				D.cone(g, Vector2(q.x, -30.0), q + Vector2(0, 26.0), 14.0, n.r * 2.5, gc, 0.8 * al)
				D.cone(g, Vector2(q.x, -30.0), q + Vector2(0, 26.0), 5.0, n.r * 1.1, Color.WHITE, 0.16 * al)
				D.light(g, q, n.r * 1.25, gc, 0.55 * al)
				var el := PackedVector2Array()
				for i in 41: el.append(q + Vector2(cos(i * TAU / 40.0), sin(i * TAU / 40.0) / 1.5) * n.r)
				c.draw_polyline(el, Color(gc, 0.75 * al), 1.6, true)
		"astrea1":
			for q in r.get("stars", []): _pic(c, g, "star:gold", q.x, q.y, 0.0, 0.8, 0.75, t)
		"astrea2":
			if r.has("row"):
				for i in 9:
					if i != 4: _pic(c, g, "glyph:gold", r.row.x + (i - 4) * 13.0, r.row.y, 0.0, 1.0, 0.75, t)
		"melissa1":
			for i in 3:
				if r.acts.any(func(a): return a.a == "bee" and a.i == i): continue
				var q := _bee_home(p, i, t)
				_pic(c, g, "melissa-bee", q.x, q.y, 0.0, 0.6, A, t + i * 0.1)
	_draw_marks(c, g, p, r)

## 적 그림 아래에 까는 것: 웅덩이·불길·검열 띠
static func draw_under(c: CanvasItem, g, p, r: Dictionary) -> void:
	for a in r.acts:
		if a.a == "pool": _draw_act(c, g, p, r, a)
	var n: Dictionary = N[r.id]
	match r.id:
		"kriemhild1":
			if r.get("rage", 0.0) > 0.0:   # 발밑에 가시 고리가 남은 시간만큼 둘러진다
				var k: float = clampf(r.rage / n.dur, 0.0, 1.0)
				D.light(g, Vector2(p.x, p.y), 34.0, Color("ff3a5c"), 0.35)
				for i in int(ceil(12.0 * k)):
					var a: float = UP + i * TAU / 12.0
					var d := Vector2.from_angle(a)
					D.streak(c, Vector2(p.x, p.y) + d.rotated(0.18) * 19.0, Vector2(p.x, p.y) + d * 26.0, Color("ff6a80"), 0.8, 1.5)
				D.ring(c, Vector2(p.x, p.y), 19.0, Color("8a1838"), 0.8, UP, UP + TAU * k, 1.5)
		"kriemhild2":
			if r.has("tie"):
				var a := Vector2(p.x, p.y - 8.0)
				var b := Vector2(r.tie.x, r.tie.y)
				var u: float = clampf(r.tie.t / 0.15, 0.0, 1.0)
				var al: float = 0.8 * clampf((n.life - r.tie.t) * 4.0, 0.0, 1.0)
				var q := a.lerp(b, u)
				D.strip(c, g.A.fx["strip-chain"], a, (q - a).angle(), a.distance_to(q), 7.0, 0.0, Color(1, 1, 1, al))
				D.halo(g, a, (q - a).angle(), a.distance_to(q), 16.0, Color("ff3a5c"), 0.2 + 0.35 * (r.tie.k - 1.0))
				_pic(c, g, "kriemhild-hook", q.x, q.y, (q - a).angle(), 0.6, al, g.time)
		"kriemhild3":
			if r.has("wall"):
				var u: float = clampf(r.wall.t / 0.25, 0.0, 1.0) * clampf((n.life - r.wall.t) / 0.3, 0.0, 1.0)
				for sd in 2: D.strip(c, g.A.fx["strip-thorn"], Vector2(-n.w * 0.6 + n.w * u if sd == 0 else g.W + n.w * 0.6 - n.w * u, -2.0), PI / 2.0, g.H + 4.0, n.w * 1.25, 0.0, Color(1, 1, 1, 0.75), false, 0.7)
		"igna2":
			if r.has("br"): _pic(c, g, "ignap-breath", p.x, p.y - 12.0, _breath_ang(r, n), n.len / 132.0, 0.3, g.time)
		"asmo2":
			if r.has("tape"):
				var k: float = clampf(r.tape.t / 0.15, 0.0, 1.0)
				var al: float = clampf((n.life - r.tape.t) * 4.0, 0.0, 1.0)
				c.draw_rect(Rect2(0.0, r.tape.y - n.h / 2.0, g.W * k, n.h), Color(0.05, 0.02, 0.06, 0.5 * al))
				c.draw_rect(Rect2(0.0, r.tape.y - n.h / 2.0, g.W * k, n.h), Color(1.0, 0.35, 0.75, 0.6 * al), false, 1.0)

## 저격 조준경: 바깥 고리가 조여 들고, 다 조이면 붉어진다
static func _draw_scope(c: CanvasItem, q: Vector2, k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	var col := Color("b8e6ff").lerp(Color("ff5a6a"), clampf((k - 0.7) / 0.3, 0.0, 1.0))
	var rr: float = lerpf(44.0, 14.0, k * (2.0 - k))
	for i in 4: D.ring(c, q, rr, col, 0.85, i * PI / 2.0 + 0.25 + k, i * PI / 2.0 + PI / 2.0 - 0.25 + k, 1.875)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		c.draw_line(q + d * 4.0, q + d * (rr + 6.0), Color(col, 0.6), 1.0)
	c.draw_circle(q, 1.5, Color(col, 0.95))

## 빛 구슬: 색을 입힌 몸 + 흰 심지 + 번짐 (strip-orb 의 두 칸). relics.gd 도 쓴다
static func _orb(c: CanvasItem, g, at: Vector2, sz: float, col: Color, al := 1.0) -> void:
	var s: Dictionary = g.A.fx["strip-orb"]
	var R := Vector2(sz, sz) * 1.2
	var n: float = s.tex.get_height()
	c.draw_texture_rect_region(s.tex, Rect2(at - R, R * 2.0), Rect2(0, 0, n, n), Color(col.r, col.g, col.b, al))
	c.draw_texture_rect_region(s.tex, Rect2(at - R, R * 2.0), Rect2(n, 0, n, n), Color(1, 1, 1, al))
	D.light(g, at, sz * 3.0 + 3.0, col, 0.5 * al)

static func _draw_grad(c: CanvasItem, q: Rect2, top: Color, bot: Color) -> void:
	c.draw_polygon(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), PackedColorArray([top, top, bot, bot]))

static func _draw_act(c: CanvasItem, g, p, r: Dictionary, a: Dictionary) -> void:
	if a.has("wait") and a.a == "body" and a.wait > 0.0: return
	var q := Vector2(a.get("x", 0.0), a.get("y", 0.0))
	var look: String = a.get("look", "")
	match a.a:
		"hit":
			var k: float = clampf(a.t / maxf(a.warn, 0.01), 0.0, 1.0)
			if a.t > a.warn:
				var f: float = clampf((a.t - a.warn) / 0.35, 0.0, 1.0)
				if a.dmg > 0.0: D.ring(c, q, a.r * (0.5 + 0.5 * f), a.col, 0.7 * (1.0 - f), 0.0, TAU, 2.5)
				if look == "net": _draw_net(c, a, 1.0 - f, 1.5)
				return
			match look:
				"bubble": _pic(c, g, "lyrap-bubble", q.x, q.y, 0.0, 1.0 + 0.2 * k, 0.7, a.t)
				"anchor": _pic(c, g, "anchor:cyan", q.x, lerpf(-20.0, q.y, k * k), PI / 2.0, 1.6, A, 0.0)
				"needle":
					var d := Vector2.from_angle(a.ang)
					var s := q + d * lerpf(60.0, 6.0, k * k * k)
					_pic(c, g, "elisep-hand", s.x, s.y, a.ang + PI, 0.5, A * minf(1.0, a.t * 4.0), 0.0)
				"potion":
					var s := Vector2(a.px, a.py).lerp(q, k) - Vector2(0, sin(k * PI) * 60.0)
					_pic(c, g, ["noel-potion-fire", "noel-potion-ice", "noel-potion-bolt"][a.v], s.x, s.y, a.t * 9.0, 1.0, 0.95, 0.0)
				"shadow":
					c.draw_circle(q, a.r * k, Color(0, 0, 0, 0.28))
					D.ring(c, q, a.r, a.col, 0.4 * k, 0.0, TAU, 1.25)
				"stamp":
					var s: float = lerpf(1.5, 0.6, k)
					_pic(c, g, "seal:red", q.x, q.y - 40.0 * (1.0 - k * k), 0.0, 4.0 * s, A * k, 0.0)
				"word": _draw_word(c, q, k, false, Color(0.95, 0.2, 0.15, 0.9))
				"weight": _pic(c, g, "weight:gold", q.x, lerpf(0.0, q.y, k * k), 0.0, 1.4, A, 0.0)
				"pillar": _pic(c, g, "strip-pillar", q.x, lerpf(-44.0, q.y - 20.0, k * k), 0.0, 1.0, 0.9, 0.0)
				"mask":
					var s := q + Vector2.from_angle(a.ang) * 26.0
					_pic(c, g, "meari-mask", s.x, s.y, 0.0, 0.5, A * minf(1.0, a.t * 5.0), a.t)
				"trap":
					_pic(c, g, "skadi-trap", q.x, q.y, 0.0, 1.2, A, 0.0)
					D.ring(c, q, a.r, a.col, 0.35, 0.0, TAU, 1.25)
				"hand":
					c.draw_circle(q, a.r * (0.5 + 0.5 * k), Color(0.02, 0.05, 0.12, 0.35 * k))
					var sz: Vector2 = T_HAND.get_size()
					if k > 0.6: _blit(c, T_HAND, Rect2(Vector2.ZERO, sz), sz / 2.0, q.x, q.y - 80.0 * (1.0 - (k - 0.6) / 0.4), 0.0, Vector2(0.5, 0.5), Color(1, 1, 1, 0.75))
				"ring":
					for i in 6: D.ring(c, q, a.r, a.col, 0.6, i * TAU / 6.0 + a.t, i * TAU / 6.0 + a.t + 0.6, 1.25)
				"meteor":
					D.ring(c, q, a.r, a.col, 0.4 * k, 0.0, TAU, 1.25)
					var s := q + Vector2(50.0, -150.0) * (1.0 - k)
					_pic(c, g, "ignap-meteor", s.x, s.y, atan2(150.0, -50.0), 0.9, A, a.t)
				"hive":
					for i in 7:
						var o := Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 6.0) * 17.0
						_hex(c, q + o, 9.5, Color(1.0, 0.76, 0.23, 0.55), Color(1.0, 0.7, 0.15, 0.35 * k if i % 3 == a.i else 0.0))
				"heart":
					var sc: float = lerpf(1.0, 0.15, clampf((k - 0.65) / 0.35, 0.0, 1.0))
					for i in int(24.0 * clampf(k / 0.6, 0.0, 1.0)):
						var u: float = i * TAU / 24.0
						var h := Vector2(16.0 * pow(sin(u), 3.0), -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u))) * 2.1 * sc
						_pic(c, g, "heart:pink", q.x + h.x, q.y + h.y, 0.0, 0.7, A, 0.0)
				"spore": 
					_pic(c, g, "spore:gold", q.x, q.y - 4.0, 0.0, 1.0 + 1.4 * k + 0.12 * sin(a.t * 20.0), 0.95, a.t, Color(0.7, 1.0, 0.6))
					for i in 5: c.draw_circle(q + Vector2(0, -4) + Vector2.from_angle(a.t * 3.0 + i * TAU / 5.0) * (8.0 + 6.0 * k), 1.2, Color(a.col, 0.9))
				"net": _draw_net(c, a, 0.4 + 0.6 * k, 1.0)
		"line":
			var d := Vector2.from_angle(a.ang)
			if a.t <= a.warn:
				var k: float = a.t / maxf(a.warn, 0.01)
				D.streak(c, q, q + d * a.len * (k if a.get("grow", false) else 1.0), a.col, 0.15 + 0.3 * k, 1.2)
				return
			var f: float = clampf((a.t - a.warn) / 0.3, 0.0, 1.0)
			if a.get("ball", false):
				var s: Vector2 = q + d * a.len * f
				_pic(c, g, "cannon:red", s.x, s.y, 0.0, 1.3, A, 0.0)
				D.trail(c, g, [q, q.lerp(s, 0.5), s], a.w * 0.2, a.w * 0.7, 0.0, 0.5 * (1.0 - f), [a.col], 0.3)
				return
			if a.get("lance", false):
				var s: Vector2 = q + d * a.len * f
				_pic(c, g, "sigrip-lance", s.x, s.y, a.ang, 0.8, A, a.t)
			var hw: float = a.w * (1.0 - f)
			D.beam(c, g, q, a.ang, a.len, hw * 1.3 + 1.0, a.col, 0.75 * (1.0 - f), false, 0.7)
		"pool":
			var al: float = clampf(minf(a.t * 4.0, (a.life - a.t) * 3.0), 0.0, 1.0)
			match look:
				"web": _pic(c, g, "efx-tsuzura-web", q.x, q.y, 0.0, a.r / 60.0, 0.6 * al, 0.5)
				"whirl": _pic(c, g, "scarlet-maelstrom", q.x, q.y, 0.0, a.r / 42.0, 0.6 * al, a.t)
				_:
					var br: float = 1.0 + 0.03 * sin(a.t * 4.0)
					_pic(c, g, "strip-pool", q.x, q.y, 0.0, a.r / 37.0 * br, 0.72 * al, 0.0, Color(a.col.r, a.col.g, a.col.b).lerp(Color.WHITE, 0.15))
					D.light(g, q, a.r * 1.3, a.col, 0.22 * al)
					for i in 3:
						var bt: float = fmod(a.t * 0.9 + i * 0.33, 1.0)
						c.draw_circle(q + Vector2(cos(i * 2.4) * a.r * 0.5, sin(i * 2.4) * a.r * 0.35 - bt * 5.0), 1.8 * (1.0 - bt), Color(a.col, 0.8 * al))
		"body":
			match look:
				"cat": _draw_cat(c, g, q, a)
				"plane":
					var sheet: Dictionary = g.A.chars["rivetta"].sheet
					c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, q.x, q.y), g.A.char_src(sheet, 0), Color(1, 1, 1, 0.8))
				"aurora":
					# 흐르는 빛의 장막 (시그리와 같은 그림). 앞선 위쪽 끝이 밝고 아래로 흘러내린다
					D.strip(c, g.A.fx["strip-aurora"], Vector2(0.0, q.y - 30.0 + 2.0 * sin(a.t * 3.0)), 0.0, g.W, 38.0, a.t * 26.0, Color(0.55, 1.0, 0.8, 0.75), true, 0.0)
					D.halo(g, Vector2(0.0, q.y - 4.0), 0.0, g.W, 34.0, Color(0.3, 0.9, 0.7), 0.3)
				"wolf":
					var v := Vector2(a.get("vx", 1.0), a.get("vy", 0.0))
					var s: Dictionary = g.A.fx["skadi-wolf"]
					_blit(c, s.tex, s.frames[int(a.t * s.fps) % int(s.n)], s.pv[int(a.t * s.fps) % int(s.n)], q.x, q.y, v.angle() if v.x >= 0.0 else v.angle() + PI, Vector2(0.75 if v.x >= 0.0 else -0.75, 0.75) / float(s.d), Color(1, 1, 1, A))
				"chain":
					var m: int = int(absf(q.x - a.x0) / 8.0)
					for i in m: _pic(c, g, "chain:cyan", a.x0 + signf(a.vx) * i * 8.0, q.y + sin(i * 0.8 + a.t * 20.0) * 3.0, 0.0, 1.0, A, 0.0)
		"zone":
			if look == "": return   # 탄만 지우는 자리 (불가사리의 한 입)
			var al: float = clampf(minf(a.t * 4.0, (a.life - a.t) * 3.0), 0.0, 1.0)
			c.draw_circle(q, a.r, Color(a.col, 0.05 * al))
			D.light(g, q, a.r * 1.15, a.col, 0.30 * al)
			D.ring(c, q, a.r, a.col, 0.7 * al, 0.0, TAU, 1.25)
			if look == "life": _draw_word(c, q, clampf(a.t / 0.5, 0.0, 1.0), true, Color(1.0, 0.82, 0.35, 0.85 * al))
			else:
				for i in 8:
					var u: float = i * TAU / 8.0 + a.t * 0.4
					D.streak(c, q + Vector2.from_angle(u) * (a.r - 6.0), q + Vector2.from_angle(u) * a.r, a.col, 0.85 * al, 1.6)
		"ally":
			var al: float = clampf(minf(a.t * 4.0, (a.life - a.t) * 4.0), 0.0, 1.0)
			match look:
				"spider":
					c.draw_line(Vector2(q.x, 0.0), q, Color(0.92, 0.9, 1.0, 0.5 * al), 1.0)
					_en(c, g, "spiderling", q, al)
				"window": _pic(c, g, "cyan-window", q.x, q.y, 0.0, 0.55, 0.8 * al, a.t)
				"para": _en(c, g, "paratrooper", q, al)
		"bee": _pic(c, g, "melissa-bee", q.x, q.y, 0.0, 0.7, A, a.t)
		"statue":
			_pic(c, g, "aurelia-idol", q.x, q.y, 0.0, 0.95, 0.95, 0.0)
			D.light(g, q, 22.0, Color(1.0, 0.8, 0.35), 0.35)
			_pic(c, g, "aurelia-glint", q.x, q.y - 6.0, 0.0, 0.5, 0.8, a.t)
			D.ring(c, q, N.aurelia1.clear, Color(1.0, 0.85, 0.4), 0.4, 0.0, TAU, 1.25)
		"pop":
			var al: float = clampf(minf(a.t * 5.0, (a.life - a.t) * 4.0), 0.0, 1.0)
			match look:
				"mirror": _pic(c, g, "efx-mirabel-mirror", q.x, q.y, PI / 2.0, 1.2, 0.9 * al, a.t)
				"dial": _pic(c, g, "elisep-dial", q.x, q.y, 0.0, 1.3, 0.35 * al, a.t)
				"song": _pic(c, g, "efx-temple-song", q.x, q.y, 0.0, 2.0, 0.6 * al, a.t)
				"tome": _pic(c, g, "astreap-tome", q.x, q.y, 0.0, 0.5, 0.85 * al, a.t)
				"galleon":
					var s: Dictionary = g.A.fx["scarlet-galleon"]
					_blit(c, s.tex, s.frames[int(a.t * s.fps) % int(s.n)], s.pv[int(a.t * s.fps) % int(s.n)], q.x, q.y, PI / 2.0, Vector2(0.45, 0.45 if a.left else -0.45) / float(s.d), Color(1, 1, 1, 0.8 * al))
				"ship":
					var sz: Vector2 = T_SHIP.get_size()
					_blit(c, T_SHIP, Rect2(Vector2.ZERO, sz), sz / 2.0, q.x, q.y - 20.0 * (1.0 - al), 0.0, Vector2(0.45, 0.45), Color(1, 1, 1, 0.75 * al))
				"fake":
					var sheet: Dictionary = g.A.chars[p.look].sheet
					c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, q.x, q.y), g.A.char_src(sheet, g.player_frame(p)), Color(0.55, 0.75, 1.0, 0.6 * al if int(a.t * 12.0) % 5 != 0 else 0.25))

static func _en(c: CanvasItem, g, id: String, q: Vector2, al: float) -> void:
	var im: Texture2D = g.A.enemies[id].tex
	c.draw_texture(im, Vector2(roundf(q.x - im.get_width() / 2.0), roundf(q.y - im.get_height() / 2.0)), Color(1, 1, 1, 0.85 * al))

static func _hex(c: CanvasItem, q: Vector2, rr: float, line: Color, fill: Color) -> void:
	var h := PackedVector2Array()
	for i in 6: h.append(q + Vector2.from_angle(i * TAU / 6.0 + PI / 6.0) * rr)
	if fill.a > 0.01: c.draw_colored_polygon(h, fill)
	h.append(h[0])
	c.draw_polyline(h, line, 1.0)

static func _draw_net(c: CanvasItem, a: Dictionary, al: float, w: float) -> void:
	var pts: Array = a.pts
	for i in pts.size():
		c.draw_line(pts[i], pts[(i + 2) % pts.size()], Color(a.col, 0.8 * al), w)
		c.draw_circle(pts[i], 2.0, Color(1, 1, 1, al))

## 그림자 고양이: 걷는 옆모습 + 지나간 발자국
static func _draw_cat(c: CanvasItem, g, q: Vector2, a: Dictionary) -> void:
	var d: float = signf(a.vx)
	var col := Color(0.24, 0.16, 0.42, 0.85)
	for i in 6: _pic(c, g, "paw:pink", q.x - d * (18.0 + i * 13.0), q.y + 10.0 + (i % 2) * 4.0, 0.0, 0.7, 0.45 - i * 0.07, 0.0)
	for i in 4:
		var x: float = q.x + d * (-9.0 + i * 6.0)
		c.draw_line(Vector2(x, q.y + 2.0), Vector2(x + sin(a.t * 14.0 + i * 1.7) * 4.0, q.y + 12.0), col, 2.5)
	c.draw_rect(Rect2(q.x - 12.0, q.y - 5.0, 24.0, 9.0), col)
	var h := Vector2(q.x + d * 14.0, q.y - 7.0)
	c.draw_circle(h, 6.0, col)
	for s in [-1.0, 1.0]: c.draw_colored_polygon(PackedVector2Array([h + Vector2(s * 5.0, -2.0), h + Vector2(s * 5.0, -10.0), h + Vector2(s * 0.5, -5.0)]), col)
	c.draw_circle(h + Vector2(d * 2.0, -1.0), 1.0, Color(1.0, 0.9, 0.4, 0.95))
	c.draw_polyline(PackedVector2Array([Vector2(q.x - d * 12.0, q.y - 3.0), Vector2(q.x - d * 18.0, q.y - 9.0), Vector2(q.x - d * 16.0 + sin(a.t * 6.0) * 3.0, q.y - 17.0)]), col, 2.5)

## 판관필 글자: 生(saeng 참) 또는 死 를 획 순서대로 k 만큼
static func _draw_word(c: CanvasItem, q: Vector2, k: float, saeng: bool, col: Color) -> void:
	var st: Array
	if saeng: st = [[-6, -12, -12, -2], [-9, -6, 9, -6], [-7, 1, 7, 1], [0, -13, 0, 9], [-12, 9, 12, 9]]
	else: st = [[-12, -10, 12, -10], [-5, -10, -11, 1], [-8, -4, 0, -4], [0, -4, -9, 11], [-7, 0, -3, 4], [10, -5, 4, -1], [4, -7, 4, 8], [4, 8, 12, 8]]
	var m: float = k * st.size()
	for i in st.size():
		var f: float = clampf(m - i, 0.0, 1.0)
		if f <= 0.0: break
		var s: Array = st[i]
		var a := q + Vector2(s[0], s[1]) * 1.4
		c.draw_line(a, a.lerp(q + Vector2(s[2], s[3]) * 1.4, f), col, 3.0)
