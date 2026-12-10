# 토비 — 눈토끼 배달부. 오로라 빙하 성채를 오가는 수다쟁이 우편 토끼 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 발이 빠르다. 달리는 동안 '기세'가 올라 편지를 더 빨리 던진다. 대시하면 지나온 자리에 탄을 막는 얼음 결정이 솟는다.
# 이펙트: fx/dsrl/tobi-snow.js, tobi-crystal.js (pixelfx → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const ICE := Color("bfe8ff")

var id := "tobi"
var name := "토비"
var title := "눈토끼 배달부"
var asset := "tobi"
var color := Color("ff8a9a")
var unlock := true          # 차원석으로 해금
# 대시: 돌진. 눈보라를 일으키며 그 거리를 빠르게 달려 지나간다 (거리·시간은 cfg.gd 의 공용 값)
var dash := {"kind": "charge"}
# 눈뭉치 편지: 간격과 한 통의 피해. 기세가 가득하면 간격이 MOMENTUM 만큼 줄어든다 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const LETTER_GAP := 0.11
const LETTER_DMG := 7.0
const MOMENTUM := 0.22
# 얼음 결정: 남는 시간, 막는 탄 수
const CRYSTAL_LIFE := 4.0
const CRYSTAL_GUARD := 3
var stats := {"speed": 176.0, "focus_speed": 80.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"배달 완료~! 아, 영수증? 서명은 여기, 여기 그리고 여기!\"", "lose": "\"으앙, 편지가 다 젖었어… 다시 쓰면 되지 뭐!\""}
var info := {
	"world": "오로라 빙하 성채의 하늘",
	"intro": "빙하 성채와 아랫마을을 오가는 눈토끼 배달부. 말이 많고 발이 아주 빠르다. 성채에 틀어박힌 시그리에게 보낸 편지가 자꾸 되돌아오자 직접 배달하러 나섰다.",
	"trait": "움직일수록 편지가 빨라진다. 돌진해 지나온 자리에 얼음 결정을 세워 탄을 막는다.",
	"skills": [
		["메인 샷", "눈뭉치 편지. 쉬지 않고 던지며, 멀리 있는 적까지 따라간다. 달리는 동안에는 더 빨리 던진다."],
		["서브웨폰", "얼음 결정. 대시로 돌진하면 떠난 자리에 결정이 솟아 닿는 탄을 막는다. 결정은 잠시 뒤 녹는다."],
		["버스트", "눈사태. 큰 눈덩이들이 화면 위에서 굴러 내려오며 탄을 덮어 지우고 적을 짓누른다."],
		["대시", "돌진. 눈보라를 일으키며 짧은 거리를 빠르게 달려 지나간다. 지나는 동안 무적이고, 떠난 자리에 얼음 결정을 남긴다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "express", "branch": "편지", "name": "빠른우편", "max": 2,
			"desc": func(lv): return "편지를 %d%% 더 자주 던진다." % (12 * lv)},
		{"id": "thick", "branch": "편지", "name": "두툼한 편지", "max": 3,
			"desc": func(lv): return "편지 피해 +%d%%." % (15 * lv)},
		{"id": "parcel", "branch": "편지", "name": "소포", "max": 2,
			"desc": func(lv): return "%d번째 편지마다 큰 소포가 나간다. 피해 3배, 맞으면 눈이 터져 주변까지 덮친다." % (10 - 2 * lv)},
		{"id": "reply", "branch": "편지", "name": "답장", "max": 2,
			"desc": func(lv): return "적을 쓰러뜨리면 가까운 적에게 답장 %d통이 날아간다." % lv},
		{"id": "stride", "branch": "기세", "name": "날랜 발", "max": 2,
			"desc": func(lv): return "기세가 더 빨리 오르고, 기세가 가득하면 편지가 %d%% 더 빨리 나간다." % (22 + 8 * lv)},
		{"id": "more", "branch": "얼음 결정", "name": "결정 하나 더", "max": 2,
			"desc": func(lv): return "대시할 때마다 결정 %d개가 지나온 길에 솟는다." % (1 + lv)},
		{"id": "hard", "branch": "얼음 결정", "name": "단단한 얼음", "max": 2,
			"desc": func(lv): return "결정 하나가 탄 %d발을 막고 %.0f초 동안 남는다." % [CRYSTAL_GUARD + 2 * lv, CRYSTAL_LIFE + 1.5 * lv]},
		{"id": "frost", "branch": "얼음 결정", "name": "서릿발", "max": 2,
			"desc": func(lv): return "결정 둘레의 적이 얼어붙어 초당 %d 피해를 입는다." % (30 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "avalanche", "branch": "버스트", "name": "큰 눈사태", "max": 1,
			"desc": func(_lv): return "눈덩이가 8개 더 굴러오고 더 크다."},
		{"id": "hop", "branch": "대시", "name": "깡충", "max": 2,
			"desc": func(lv): return "대시한 뒤 %.1f초 동안 기세가 가득 찬다." % (1.0 + 0.8 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "n": 0, "vol": 0, "side": 1, "mom": 0.0, "hop": 0.0, "last": Vector2(p.x, p.y), "crystals": [], "balls": [], "spray": []}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_snow = func(c, s): D.fx_rot(c, fxs["tobi-snow"], D.loop_frame(g, fxs["tobi-snow"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	# 소포: 맞으면 눈이 터져 주변 적까지 덮친다
	k.parcel_hit = func(s, e):
		g.add_fx("pop", s.x, s.y)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < 28.0 + f.r: g.hurt(f, s.dmg * 0.5, p.idx)
	# 답장
	g.on("kill", func(e, _b):
		if p.up.reply <= 0 or e == null or e.boss: return
		for i in p.up.reply:
			g.add_shot(_letter(g, p, e.x, e.y, UP + (i - (p.up.reply - 1) / 2.0) * 0.8, {"sp": 300.0, "turn": 8.0, "range": 400.0, "life": 2.0})))

func _letter(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 470.0, "dmg": LETTER_DMG * (1.0 + 0.15 * p.up.thick), "r": 4.0, "turn": 4.5, "range": 360.0,
		"seed": k.n % 6, "owner": p.idx, "draw": k.draw_snow}
	s.merge(o, true)
	return s

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 기세: 움직인 빠르기로 오르고, 멈추면 천천히 식는다
	var here := Vector2(p.x, p.y)
	var v: float = here.distance_to(k.last) / max(dt, 0.0001)
	k.last = here
	k.hop = max(0.0, k.hop - dt)
	if p.dash_t <= 0.0:
		var want: float = clamp(v / (p.def.stats.speed * 0.6), 0.0, 1.0)
		var rise: float = 1.2 + 0.8 * p.up.stride
		k.mom = move_toward(k.mom, want, dt * (rise if want > k.mom else 0.7))
	if k.hop > 0.0: k.mom = 1.0
	# 메인 샷: 눈뭉치 편지. 양손을 번갈아 던진다
	k.fire_cd -= dt * (1.0 + (MOMENTUM + 0.08 * p.up.stride) * k.mom)
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += LETTER_GAP / (1.0 + 0.12 * p.up.express)
		k.vol += 1
		k.side = -k.side
		var s := _letter(g, p, p.x + k.side * 7.0, p.y - 12.0, UP + k.side * (0.03 if p.focus_in else 0.12))
		if p.up.parcel > 0 and k.vol % (10 - 2 * p.up.parcel) == 0:
			s.dmg *= 3.0; s.sc = 1.7; s.r = 6.0; s.on_hit = k.parcel_hit
		g.add_shot(s)
	# 얼음 결정: 닿는 탄을 막고, 서릿발이 있으면 둘레의 적을 얼린다
	for cr in k.crystals:
		cr.t += dt
		if cr.guard > 0:
			for b in g.bul:
				if b.dead or Vector2(b.x - cr.x, b.y - cr.y).length() > b.b.r + 9.0: continue
				g.block_bullet(b)
				cr.guard -= 1
				cr.flash = 0.1
				if cr.guard <= 0: break
		cr.flash = max(0.0, cr.get("flash", 0.0) - dt)
		if p.up.frost > 0:
			for e in g.foes:
				if not e.dead and Vector2(e.x - cr.x, e.y - cr.y).length() < e.r + 22.0: g.hurt(e, 30.0 * p.up.frost * dt, p.idx)
	for cr in k.crystals:
		if cr.t >= cr.life or cr.guard <= 0: g.add_fx("hit", cr.x, cr.y)
	k.crystals = k.crystals.filter(func(cr): return cr.t < cr.life and cr.guard > 0)
	# 버스트: 굴러 내려오는 눈덩이
	for bl in k.balls:
		bl.t += dt
		if bl.t < 0.0: continue
		bl.y += bl.sp * dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - bl.x, b.y - bl.y).length() < bl.r + b.b.r + 4.0: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - bl.x, e.y - bl.y).length() < bl.r + e.r: g.hurt(e, 300.0 * dt, p.idx)
	k.balls = k.balls.filter(func(bl): return bl.y < g.H + 40.0)
	# 돌진 눈보라: 그림만
	for sp in k.spray:
		sp.t += dt
		sp.x += sp.vx * dt
		sp.y += sp.vy * dt
	k.spray = k.spray.filter(func(sp): return sp.t < 0.4)

## 버스트: 눈사태. 화면 위에서 큰 눈덩이들이 차례로 굴러 내려와 지나는 길의 탄을 지우고 적을 짓누른다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.35
	var n: int = 12 + 8 * p.up.avalanche
	var big: float = 1.25 if p.up.avalanche > 0 else 1.0
	# 가로 칸을 고르게 섞어 쓴다 (칸 번호에 서로소를 곱해 차례를 섞는다: 무작위 없이 겹치지 않게)
	for i in n:
		var col: int = (i * 7) % n
		var x: float = 14.0 + (g.W - 28.0) * (col + 0.5) / n
		k.balls.append({"x": x, "y": -30.0, "t": -i * 1.6 / n, "sp": 300.0 + 40.0 * (i % 3), "r": 15.0 * big, "seed": i % 6})

## 대시: 떠난 자리부터 지나온 길에 얼음 결정을 세운다.
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	var n: int = 1 + p.up.more
	for i in n:
		var q: Vector2 = p.dash_from.lerp(p.dash_to, i / float(n) * 0.8)
		k.crystals.append({"x": q.x, "y": q.y - 4.0, "t": 0.0, "life": CRYSTAL_LIFE + 1.5 * p.up.hard, "guard": CRYSTAL_GUARD + 2 * p.up.hard, "flash": 0.0})
		g.add_fx("hit", q.x, q.y)
	if k.crystals.size() > 8: k.crystals = k.crystals.slice(k.crystals.size() - 8)
	if p.up.hop > 0: k.hop = 1.0 + 0.8 * p.up.hop

## 돌진하는 동안: 발밑에서 눈보라가 뒤로 흩날린다 (그림만, vrng)
func dash_tick(g, p, _k: float) -> void:
	var back: Vector2 = (p.dash_from - p.dash_to).normalized()
	for i in 2:
		var side: Vector2 = Vector2(-back.y, back.x) * g.vrng.randf_range(-7.0, 7.0)
		var v: Vector2 = back * g.vrng.randf_range(30.0, 90.0) + side * 3.0
		p.kit.spray.append({"x": p.x + side.x, "y": p.y + 8.0 + side.y, "vx": v.x, "vy": v.y, "t": 0.0, "seed": g.vrng.randi() % 6})
	if p.kit.spray.size() > 40: p.kit.spray = p.kit.spray.slice(p.kit.spray.size() - 40)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var snow: Dictionary = g.A.fx["tobi-snow"]
	for sp in k.spray:
		var a: float = 1.0 - sp.t / 0.4
		D.fx_frame(c, snow, sp.seed % snow.n, sp.x, sp.y, 0.5 + 0.5 * a, Color(1, 1, 1, a))
	var cf: Dictionary = g.A.fx["tobi-crystal"]
	for cr in k.crystals:
		var left: float = cr.life - cr.t
		if left < 0.8 and int(g.time * 12.0) % 2 == 0: continue
		var m := Color(1.6, 1.6, 1.6) if cr.flash > 0.0 else Color.WHITE
		D.fx_frame(c, cf, D.loop_frame(g, cf, int(cr.x) % 7), cr.x, cr.y, 1.0, m)
		if p.up.frost > 0: D.ring(c, Vector2(cr.x, cr.y), 22.0, ICE, 0.25 + 0.1 * sin(g.time * 6.0), 0.0, TAU, 1.0)
	# 눈덩이: 편지 그림을 크게 굴린다
	var sf: Dictionary = g.A.fx["tobi-snow"]
	for bl in k.balls:
		if bl.t < 0.0: continue
		D.fx_rot(c, sf, D.loop_frame(g, sf, bl.seed), PI / 2.0, bl.x, bl.y, Color.WHITE, bl.r / 4.0)
	# 기세: 발밑의 하늘빛 호
	if k.mom > 0.05:
		D.ring(c, Vector2(p.x, p.y + 2.0), 15.0, ICE, 0.25 + 0.5 * k.mom, PI * 0.25 + PI * 0.5 * (1.0 - k.mom), PI * 0.75, 1.0)
