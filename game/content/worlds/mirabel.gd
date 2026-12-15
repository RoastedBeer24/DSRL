# 마법 왕국의 두 번째 구역 보스: 거울의 마녀 미라벨 (GDD 3.8). fantasy.gd 의 more_bosses 로 이어진다. 수치·패턴은 초안
# 오만한 고딕 마녀, 차가운 완벽주의자. 거울은 늘 '완벽한 각도'로 놓인다: 반사된 길은 언제나 기체가 서 있던 자리를 지난다
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "c8a8ff"      # 보스 색 (연보라)
const BEAM := "d8c0ff"     # 반사 광선 색
const SILVER := "e6e8ff"   # 꺾이는 길 예고선 색

# 수치 (전부 임시값)
const MB := {
	"mir_sc": 1.5,   # 거울 이펙트 크기
	# 1 거울 반사: 거울 하나에 광선이 꺾여 들어오고(반사 광선), 반대쪽 거울에 쏜 조각 줄기가 꺾여 들어온다
	"p1_iv": 3.6, "p1_mx": 100.0, "p1_warn": 1.0, "p1_life": 0.3, "p1_w": 8.0,
	"p1_sh_at": 1.8, "p1_sh_n": 5, "p1_sh_gap": 0.11, "p1_sh_sp": 165.0, "p1_sh_out": 120.0,
	"p1_ring_iv": 1.9, "p1_ring_n": 12, "p1_ring_sp": 40.0,
	# 2 거울 나라의 나: 분신은 기체를 좌우로 뒤집은 자리(W - x)에 거꾸로 서서 쏜다
	"cl_y": 150.0, "cl_in": 1.0, "cl_stream": 0.5, "cl_stream_sp": 140.0,
	"cl_fan_iv": 2.4, "cl_fan_t": 0.5, "cl_fan_sp": 122.0, "mb_fan_n": 5, "mb_fan_sp": 104.0, "mb_ring_iv": 3.4,
	# 3 만화경: 둘레를 도는 거울 여섯이 탄 한 획을 여섯 겹 대칭으로 복제한다
	"k_r": 54.0, "k_w": 0.55, "k_iv": 1.35, "k_t": 0.4, "k_sp": [48.0, 62.0, 76.0],
	"k_beam_iv": 4.8, "k_beam_first": 2.6, "k_aim_iv": 2.7,
	# 바닥 깨지는 거울: 하늘에 금이 가고(예고 → 금 광선), 금을 따라 유리 조각이 떨어져 나온다
	"cr_iv": 2.7, "cr_n": 6, "cr_warn": 1.05, "cr_step": 50.0, "cr_sp": 18.0, "cr_max": 56.0, "rain_iv": 0.45,
	# 겹 1 거울 속 메아리 · 겹 2 은빛 반사 조각
	"e_iv": 4.6, "e_first": 2.2, "e_t": 1.05, "e_n": 8, "e_sp": 46.0,
	"b_iv": 5.4, "b_first": 4.6, "b_n": 3, "b_t": 0.95, "b_sp": 112.0, "b_tilt": 0.62,
}

# ── 거울 기하: m 에 놓인 거울이 a 에서 온 빛을 b 로 보내려면 거울 면이 어느 쪽을 향해야 하나 (면의 방향각)
static func _face(m: Vector2, a: Vector2, b: Vector2) -> float:
	var n: Vector2 = (a - m).normalized() + (b - m).normalized()
	if n.length() < 0.01: n = (a - m).normalized().orthogonal()
	return n.angle() + PI / 2.0

## 거울이 맺힌다 (보기용). life 초 동안 남는다 (이펙트 시트는 1.6초)
static func _mirror(g, x: float, y: float, rot: float, life: float, sc := 1.0) -> void:
	g.efx("efx-mirabel-mirror", x, y, {"rot": rot, "sp": clampf(1.6 / max(life, 0.3), 0.6, 3.0), "sc": sc * MB.mir_sc})
	g.efx("efx-mirabel-glint", x, y, {"sc": 0.7 * sc})

static func _break(g, x: float, y: float, sc := 1.0) -> void:
	g.efx("efx-mirabel-shatter", x, y, {"sc": sc})

# ══ 1페이즈 · 거울 반사
static func p1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "beam", MB.p1_iv): _p1_beam(g, e)
	if not e.cd.has("shard"): e.cd["shard"] = MB.p1_iv * 0.6 + MB.p1_sh_at
	if P.tick(g, e, "shard", MB.p1_iv): _p1_shards(g, e)
	# 바탕: 반 칸씩 엇갈리는 거울 조각 고리 (빈틈이 번갈아 옮겨 간다)
	if P.tick(g, e, "ring", MB.p1_ring_iv):
		e.v.rs = not e.v.get("rs", false)
		P.ring(g, e, MB.p1_ring_n, MB.p1_ring_sp, (0.0 if e.v.rs else PI / MB.p1_ring_n) + PI / 2.0, "mirror:violet", {"acc": 0.9, "max": 110.0})

## 반사 광선: 옆에 거울이 맺히고, 보스 → 거울 → (지금 기체 자리) 로 꺾이는 두 마디 광선이 예고 뒤 나간다
static func _p1_beam(g, e) -> void:
	g.boss_attack(e)
	e.v.side = -e.v.get("side", 1.0)
	var tp = g.target_for(e.x, e.y)
	var b := Vector2(e.x, e.y + 6.0)
	var m := Vector2(g.W / 2.0 + e.v.side * MB.p1_mx, clamp(tp.y - 150.0, 190.0, 290.0))
	var t := Vector2(tp.x, tp.y)
	var w: float = MB.p1_warn
	_mirror(g, m.x, m.y, _face(m, b, t), w + MB.p1_life + 0.25)
	g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 0.9})   # 이펙트: 주문을 거는 마법진
	var o := {"warn": w, "life": MB.p1_life, "width": MB.p1_w, "color": BEAM}
	var o1 := o.duplicate(); o1["len"] = b.distance_to(m)
	var o2 := o.duplicate(); o2["len"] = 560.0
	g.beam(b.x, b.y, (m - b).angle(), o1)
	g.beam(m.x, m.y, (t - m).angle(), o2)
	P.later(g, e, w, func(g2, _e2): g2.efx("efx-mirabel-glint", m.x, m.y, {"sc": 1.3}))   # 이펙트: 꺾이는 점의 반짝임
	P.later(g, e, w + MB.p1_life + 0.05, func(g2, _e2):
		_break(g2, m.x, m.y)   # 이펙트: 빛을 다 받아낸 거울이 깨진다
		P.ring_at(g2, m.x, m.y, 6, 38.0, g2.rng.randf() * TAU, "mirror:violet", {"ghost": 0.2, "acc": 0.6, "max": 80.0}))

## 반사 조각: 반대쪽에 거울이 맺히고, 꺾여 나갈 길이 예고선으로 먼저 보인다. 조각 줄기가 거울에 닿는 대로 그 길로 꺾인다
static func _p1_shards(g, e) -> void:
	g.boss_attack(e)
	var s: float = -e.v.get("side", 1.0)
	var tp = g.target_for(e.x, e.y)
	var b := Vector2(e.x, e.y + 6.0)
	var m := Vector2(g.W / 2.0 + s * (MB.p1_mx - 6.0), clamp(tp.y - 175.0, 170.0, 265.0))
	var t := Vector2(tp.x, tp.y)
	var ain: float = (m - b).angle()
	var aout: float = (t - m).angle()
	var fly: float = b.distance_to(m) / MB.p1_sh_sp
	var span: float = fly + MB.p1_sh_n * MB.p1_sh_gap
	_mirror(g, m.x, m.y, _face(m, b, t), span + 0.3)
	# 꺾이는 길: 들어오는 마디와 나가는 마디 모두 예고선 (맞지 않음)
	P.warn_line(g, b.x, b.y, ain, span, 3.0, SILVER, b.distance_to(m))
	P.warn_line(g, m.x, m.y, aout, span + 0.15, 4.0, SILVER, 520.0)
	# 조각마다 이름을 달아, 거울에 닿는 순간 꺾는다 (둔갑: 방향·속도·색을 바꾸고 잠깐 반짝인다)
	e.v.mk = e.v.get("mk", 0) + 1
	for i in MB.p1_sh_n:
		var tag: String = "mbr%d_%d" % [e.v.mk, i]
		P.later(g, e, i * MB.p1_sh_gap, func(g2, _e2): g2.shoot(b.x, b.y, ain, MB.p1_sh_sp, "mirror:lilac", {"tag": tag}))
		P.later(g, e, i * MB.p1_sh_gap + fly, func(g2, _e2):
			g2.efx("efx-mirabel-glint", m.x, m.y, {"sc": 0.55})   # 이펙트: 조각이 거울에 튕기는 반짝임
			g2.morph(tag, {"ang": aout, "sp": MB.p1_sh_out, "kind": "mirror:silver", "ntag": ""}))
	P.later(g, e, span + 0.2, func(g2, _e2): _break(g2, m.x, m.y, 0.8))

# ══ 2페이즈 · 거울 나라의 나
## 분신 자리: 기체를 화면 가운데 세로줄에 비춘 x, 위쪽 고정 높이 (양쪽에서 같은 식으로 구한다)
static func clone_pos(g, e) -> Vector2:
	var tp = g.target_for(e.x, e.y)
	return Vector2(clamp(g.W - tp.x, 14.0, g.W - 14.0), MB.cl_y)

static func p2(g, e) -> void:
	P.run_later(g, e)
	var tp = g.target_for(e.x, e.y)
	# 미라벨은 기체 바로 위를 천천히 따라온다. 분신은 그 반대편에 선다
	e.v.pos = Vector2(clamp(tp.x, 40.0, g.W - 40.0), 74.0)
	e.v.move_k = 1.1
	var c := clone_pos(g, e)
	if not e.v.has("cin"):
		e.v.cin = true
		_mirror(g, c.x, c.y, PI / 2.0, MB.cl_in + 0.2, 1.25)   # 이펙트: 거울이 열리고 분신이 걸어 나온다
		g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true})
	if e.pt < MB.cl_in: return
	# 분신은 비친 캐릭터의 공격을 흉내 낸다 (MIMIC). 곧은 줄기: 늘 분신 바로 아래로, 그 캐릭터의 탄으로
	var mm: Dictionary = MIMIC.get(tp.def.id, {})
	if P.tick(g, e, "cs", MB.cl_stream): g.shoot(c.x, c.y + 10.0, P.DOWN, MB.cl_stream_sp, mm.get("s", "mirror:lilac"))
	# 분신의 큰 공격: 거울이 번쩍인 뒤 그 캐릭터의 기본 공격을 거꾸로 (없으면 맺혔다 날아가는 세 갈래)
	if P.tick(g, e, "ca", MB.cl_fan_iv):
		g.efx("efx-mirabel-glint", c.x, c.y, {"sc": 0.9})
		_mimic(g, e, c, tp, mm.get("sig", ""))
	# 미라벨: 분신과 반 박자 엇갈려 맺혔다 날아가는 부채 → 두 방향에서 엇갈려 들어온다
	if not e.cd.has("mf"): e.cd["mf"] = MB.cl_fan_iv * 0.6 + MB.cl_fan_iv / 2.0
	if P.tick(g, e, "mf", MB.cl_fan_iv):
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 0.8})
		P.charged_fan(g, e, P.aim(g, e), MB.mb_fan_n, 0.95, MB.mb_fan_sp, "mirror:violet", MB.cl_fan_t, {"no_fx": true})
	if P.tick(g, e, "mr", MB.mb_ring_iv):
		e.v.rs = not e.v.get("rs", false)
		P.ring(g, e, 14, 36.0, 0.0 if e.v.rs else PI / 14.0, "mirror:violet", {"acc": 0.8, "max": 100.0})

## 거울 나라의 나: 분신이 흉내 내는 캐릭터별 공격. s 곧은 줄기의 탄, sig 큰 공격 (_mimic). 수치는 임시값
## 캐릭터를 추가하면 여기에도 넣는다 (없으면 기본 세 갈래)
const MIMIC := {
	"kohaku": {"s": "ofuda:dark", "sig": "home"},       # 따라오는 부적
	"celes": {"s": "shard:white", "sig": "blade"},      # 곧은 검기
	"fa01": {"s": "bolt:cyan", "sig": "cannon"},        # 충전 빔 + 펄스탄
	"marin": {"s": "shard:cyan", "sig": "harpoon"},     # 산탄 작살
	"neji": {"s": "gear:gold", "sig": "turret"},        # 태엽 포탑
	"lingling": {"s": "soul:blue", "sig": "soul"},      # 혼불 + 큰 혼불
	"saha": {"s": "shard:white", "sig": "boomerang"},   # 돌아오는 단검
	"ara": {"s": "flame:orange", "sig": "ember"},       # 불꽃 구슬
	"tobi": {"s": "dew:silver", "sig": "letters"},      # 연달아 던지는 편지
	"luka": {"s": "flame:orange", "sig": "lance"},      # 용의 유도 불꽃 + 창 찌르기
	"page": {"s": "pin:gold", "sig": "quill"},          # 깃펜 + 글자 덫
	"elly": {"s": "rice:green", "sig": "arrow"},        # 유도 화살 + 꿰뚫는 화살
	"kuroha": {"s": "ofuda:dark", "sig": "ink"},        # 검은 부적 + 먹물 부채
	"noel": {"s": "star:pink", "sig": "star"},          # 튕기는 별 + 물약
	"fa00": {"s": "missile:red", "sig": "missile"},     # 유도 미사일
}

## 분신의 큰 공격. 모두 맺혔다(MB.cl_fan_t) 나가거나 예고선을 먼저 긋는다. 유도는 약하고 짧다
static func _mimic(g, e, c: Vector2, tp, sig: String) -> void:
	var a: float = atan2(tp.y - c.y, tp.x - c.x)
	var t: float = MB.cl_fan_t
	var hm := {"no_fx": true, "home": 1.3, "home_t": 1.0 + t, "target": tp.idx}   # 맺히는 동안에도 유도 시간이 흐른다
	match sig:
		"home":
			for i in 3: P.charged(g, c.x, c.y, a + (i - 1) * 0.5, 96.0, "ofuda:dark", t, hm)
		"ink":
			for i in 2: P.charged(g, c.x, c.y, a + (i - 0.5) * 0.7, 92.0, "ofuda:dark", t, hm)
			for i in 5: P.charged(g, c.x, c.y, a + (i - 2) * 0.16, 128.0, "dew:violet", t, {"no_fx": true})
		"blade":
			P.warn_line(g, c.x, c.y, a, 0.7, 4.0, SILVER)
			g.beam(c.x, c.y, a, {"warn": 0.7, "life": 0.25, "width": 5.0, "color": "f0f0ff"})
		"cannon":
			g.beam(c.x, c.y, a, {"warn": 1.0, "life": 0.4, "width": 13.0, "color": "7af0ff"})
			for i in 3: P.charged(g, c.x, c.y, a + (i - 1) * 0.55, 110.0, "bolt:cyan", t, {"no_fx": true})
		"harpoon":
			for i in 7: P.charged(g, c.x, c.y, a + (i - 3) * 0.13, 132.0, "shard:cyan", t, {"no_fx": true})
		"turret":
			# 분신 양옆에 태엽 포탑(톱니)이 천천히 내려오다 멈춰, 기체를 노려 세 발
			for sx in [-26.0, 26.0]:
				g.shoot(c.x + sx, c.y, P.DOWN, 34.0, "gear:gold", {"ghost": 0.3, "fuse": 1.4, "on_fuse": func(g2, b):
					var p2 = g2.target_for(b.x, b.y)
					var a2: float = atan2(p2.y - b.y, p2.x - b.x)
					for j in 3: g2.shoot(b.x, b.y, a2 + (j - 1) * 0.22, 118.0, "rice:gold")})
		"soul":
			for i in 3: P.charged(g, c.x, c.y, a + (i - 1) * 0.35, 104.0, "soul:blue", t, {"no_fx": true})
			P.charged(g, c.x, c.y, a, 70.0, "big:cyan", t + 0.3, {"no_fx": true})
		"boomerang":
			# 단검 둘이 바깥으로 휘어 나갔다가 돌아온다 (휘기 av)
			for sd in [-1.0, 1.0]: g.shoot(c.x, c.y, a - sd * 0.9, 0.0, "shard:white", {"ghost": t, "fuse": t, "nopop": true, "on_fuse": func(g2, b):
				g2.shoot(b.x, b.y, a - sd * 0.9, 150.0, "shard:white", {"av": sd * 2.6})})
		"ember":
			P.charged(g, c.x, c.y, a, 66.0, "big:orange", t, {"no_fx": true})
			for i in 6: P.charged(g, c.x, c.y, a + PI / 6.0 + i * TAU / 6.0, 80.0, "flame:orange", t, {"no_fx": true})
		"letters":
			for i in 5: P.later(g, e, i * 0.09, func(g2, e2):
				var c2 := clone_pos(g2, e2)
				var p2 = g2.target_for(c2.x, c2.y)
				g2.shoot(c2.x, c2.y, atan2(p2.y - c2.y, p2.x - c2.x) + (g2.rng.randf() - 0.5) * 0.2, 150.0, "dew:silver"))
		"lance":
			for i in 2: P.charged(g, c.x, c.y, a + (i - 0.5) * 0.8, 90.0, "flame:orange", t, hm)
			g.beam(c.x, c.y, a, {"warn": 0.75, "life": 0.25, "width": 7.0, "color": "ffb070", "len": 110.0})
		"quill":
			for i in 2: P.charged(g, c.x, c.y, a + (i - 0.5) * 0.6, 100.0, "pin:gold", t, hm)
			for sx in [-30.0, 30.0]: g.shoot(c.x + sx, c.y + 6.0, P.DOWN, 22.0, "glyph:gold", {"ghost": 0.4, "fuse": 3.0})
		"arrow":
			for i in 3: P.charged(g, c.x, c.y, a + (i - 1) * 0.4, 112.0, "rice:green", t, hm)
			P.warn_line(g, c.x, c.y, a, 0.8, 3.0, "9aff9a")
			P.later(g, e, 0.8, func(g2, _e2): g2.shoot(c.x, c.y, a, 230.0, "shard:white"))
		"star":
			for i in 3: P.charged(g, c.x, c.y, a + (i - 1) * 0.6, 108.0, "star:pink", t, {"no_fx": true, "bounce": 1})
			g.shoot(c.x, c.y, a, 70.0, "potion:green", {"fuse": 1.1, "on_fuse": func(g2, b):
				for j in 8: g2.shoot(b.x, b.y, j * TAU / 8.0, 70.0, "orb:green")})
		"missile":
			for i in 4: P.charged(g, c.x + (i - 1.5) * 8.0, c.y, -PI / 2.0 + (i - 1.5) * 0.5, 90.0, "missile:red", t, {"no_fx": true, "home": 2.4, "home_t": 1.3 + t, "target": tp.idx})
		_:
			for i in 3: P.charged(g, c.x, c.y, a + (i - 1) * 0.3, MB.cl_fan_sp, "mirror:silver", t, {"no_fx": true})

# ══ 3페이즈 · 만화경
## 둘레를 도는 거울 여섯의 자리 (k 번째). 호스트는 e.pt, 게스트는 e.st 로 돈다
static func k_pos(g, e, k: int) -> Vector2:
	var tm: float = e.pt if g.auth else e.st
	var a: float = tm * MB.k_w + k * TAU / 6.0
	return Vector2(e.x + cos(a) * MB.k_r, e.y + sin(a) * MB.k_r)

static func p3(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12:
		shatter_floor(g, e)
		return
	e.v.pos = Vector2(g.W / 2.0, 100.0)
	e.v.move_k = 2.0
	if P.tick(g, e, "kf", 2.4): g.efx("efx-mirabel-kaleido", 0.0, 0.0, {"follow": e.id, "under": true, "dur": 2.45, "a": 0.8})   # 이펙트: 발밑 만화경 무늬
	# 한 획을 여섯 겹으로: 짝수 거울은 그대로, 홀수 거울은 비춰서(거울상) 쏜다 → 눈꽃 같은 대칭 무늬. 비낌은 매번 바뀐다
	if P.tick(g, e, "kb", MB.k_iv):
		g.boss_attack(e)
		e.v.kn = e.v.get("kn", 0) + 1
		var dl: float = [0.0, 0.32, 0.64, 0.32][e.v.kn % 4]
		var tm: float = e.pt
		for k in 6:
			var a: float = tm * MB.k_w + k * TAU / 6.0
			var q := Vector2(e.x + cos(a) * MB.k_r, e.y + sin(a) * MB.k_r)
			var d: float = a + (dl if k % 2 == 0 else -dl)
			g.efx("efx-mirabel-glint", q.x, q.y, {"sc": 0.6})   # 이펙트: 거울마다 반짝
			for j in 3: P.charged(g, q.x, q.y, d, MB.k_sp[j], "mirror:violet" if k % 2 == 0 else "mirror:lilac", MB.k_t, {"no_fx": true})
	# 만화경 섬광: 거울과 거울 사이 여섯 갈래 광선 (빈 쐐기가 넓다)
	if not e.cd.has("kl"): e.cd["kl"] = MB.k_beam_first
	if P.tick(g, e, "kl", MB.k_beam_iv):
		var a0: float = e.pt * MB.k_w + TAU / 12.0
		for k in 6: g.beam(e.x, e.y, a0 + k * TAU / 6.0, {"warn": 1.0, "life": 0.3, "width": 6.0, "color": BEAM})
	# 비추어 노리기: 세 갈래 조준 (만화경 무늬 사이에 숨지 못하게)
	if P.tick(g, e, "ka", MB.k_aim_iv):
		for i in 3: P.charged(g, e.x, e.y + 8.0, P.aim(g, e) + (i - 1) * 0.22, 118.0, "mirror:silver", 0.45)

## 바닥 (체력 12% 아래) · 깨지는 거울: 만화경의 거울이 한꺼번에 깨지고, 하늘에 금이 간다.
## 금 예고(꺾인 선) → 금 광선 → 금을 따라 유리 조각이 양옆으로 떨어져 나온다. 금 사이 쐐기는 매번 반 칸씩 비껴 선다
static func shatter_floor(g, e) -> void:
	e.v.pos = Vector2(g.W / 2.0, 92.0)
	e.v.move_k = 1.6
	if not e.v.has("broke"):
		e.v.broke = true
		for k in 6:
			var q := k_pos(g, e, k)
			_break(g, q.x, q.y)
			P.ring_at(g, q.x, q.y, 4, 34.0, k * 0.5, "mirror:silver", {"ghost": 0.25, "acc": 0.6, "max": 70.0})
		e.cd["cr"] = 0.8
	if P.tick(g, e, "cr", MB.cr_iv):
		g.boss_attack(e)
		e.v.cs = not e.v.get("cs", false)
		var n: int = MB.cr_n
		var step: float = (PI - 0.7) / (n - 1)
		var a0: float = 0.35 + (step / 2.0 if e.v.cs else 0.0) - step / 4.0
		var ex: float = e.x
		var ey: float = e.y
		g.efx("efx-mirabel-crack", ex, ey, {"sc": 1.5, "sp": 1.1 / MB.cr_warn})   # 이펙트: 하늘이 거울처럼 금 간다
		var angs: Array = []
		for i in n: angs.append(a0 + i * step + (g.rng.randf() - 0.5) * 0.08)
		for a in angs: g.beam(ex, ey, a, {"warn": MB.cr_warn, "life": 0.25, "width": 5.0, "color": "f0e6ff"})
		P.later(g, e, MB.cr_warn + 0.05, func(g2, _e2):
			for i in angs.size():
				var a: float = angs[i]
				var d := 56.0
				var j := 0
				while d < 560.0:
					var x: float = ex + cos(a) * d
					var y: float = ey + sin(a) * d
					if x < -6.0 or x > g2.W + 6.0 or y > g2.H + 6.0: break
					var side: float = 1.0 if (i + j) % 2 == 0 else -1.0
					g2.shoot(x, y, a + side * PI / 2.0, MB.cr_sp, "mirror:silver" if j % 2 == 0 else "mirror:violet", {"ghost": 0.25, "acc": 1.0, "max": MB.cr_max})
					if j % 3 == 1: g2.efx("efx-mirabel-glint", x, y, {"sc": 0.5})   # 이펙트: 떨어져 나오는 조각의 반짝임
					d += MB.cr_step
					j += 1)
	# 위에서 흩날리는 유리 가루
	if P.tick(g, e, "rain", MB.rain_iv):
		g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN + (g.rng.randf() - 0.5) * 0.3, 62.0, "mirror:lilac", {"wa": 0.25, "wf": 2.0})

# ══ 구역에 따른 패턴 겹 (2구역 겹 1, 3구역 겹 1+2). 타이머 이름은 "L…", 바닥에서는 쉰다
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 거울 속 메아리: 기체를 좌우로 비춘 자리(W - x)에 손거울이 맺혔다가 깨지며 조각 고리가 퍼진다.
## 기체가 가운데에 가까울수록 메아리도 가까이 맺힌다 (맺히는 동안 흐리고 맞지 않음)
static func mirabel_l1(g, e) -> void:
	if _lrest(e): return
	P.run_later(g, e)
	if not e.cd.has("L1e"): e.cd["L1e"] = MB.e_first
	if not P.tick(g, e, "L1e", MB.e_iv): return
	var tp = g.target_for(e.x, e.y)
	var x: float = clamp(g.W - tp.x, 16.0, g.W - 16.0)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 40.0, 150.0, g.H - 30.0)
	_mirror(g, x, y, PI / 2.0, MB.e_t + 0.1, 0.9)
	P.mark(g, x, y, MB.e_t, "mirror:silver", func(g2, mx, my):
		_break(g2, mx, my, 0.9)
		P.ring_at(g2, mx, my, MB.e_n, MB.e_sp, g2.rng.randf() * TAU, "mirror:silver", {"ghost": 0.1}), false)

## 겹 2 · 은빛 반사 조각: 위쪽에 조각 셋이 맺히고, 벽에 한 번 튕겨 꺾이는 길(두 마디 예고선)이 먼저 보인다. 방향은 매번 번갈아
static func mirabel_l2(g, e) -> void:
	if _lrest(e): return
	P.run_later(g, e)
	if not e.cd.has("L2b"): e.cd["L2b"] = MB.b_first
	if not P.tick(g, e, "L2b", MB.b_iv): return
	e.v.L2s = -e.v.get("L2s", 1.0)
	var sg: float = e.v.L2s
	var a: float = P.DOWN - sg * MB.b_tilt
	var y0 := 122.0
	var gap: float = (g.W - 60.0) / MB.b_n
	var off: float = 30.0 + g.rng.randf() * gap * 0.6
	for i in MB.b_n:
		var x0: float = off + i * gap
		var xw: float = g.W - 4.0 if sg > 0 else 4.0
		var dist: float = (xw - x0) / cos(a)
		var hit := Vector2(xw, y0 + sin(a) * dist)
		g.efx("efx-mirabel-glint", x0, y0, {"sc": 0.7})
		if hit.y < g.H:
			# 겹 예고는 연보라·가늘게, 꺾인 뒤는 짧게: 1페이즈 반사 예고(은색)와 겹쳐도 격자처럼 엉키지 않게
			P.warn_line(g, x0, y0, a, MB.b_t, 1.5, "b9a6ff", dist)
			P.warn_line(g, hit.x, hit.y, PI - a, MB.b_t, 1.5, "b9a6ff", 150.0)
			P.later(g, e, MB.b_t + dist / MB.b_sp, func(g2, _e2): g2.efx("efx-mirabel-glint", hit.x, hit.y, {"sc": 0.6}))   # 이펙트: 벽(거울)에 튕기는 반짝임
		else:
			P.warn_line(g, x0, y0, a, MB.b_t, 1.5, "b9a6ff", 520.0)
		P.charged(g, x0, y0, a, MB.b_sp, "mirror:silver", MB.b_t, {"bounce": 1, "no_fx": true})

# ══ 그리기 (보기용, 판정 없음. 양쪽에서 각자): 2페이즈 분신, 3페이즈 둘레의 거울 여섯
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state != "fight" or e.dead: return
	var tm: float = e.pt if g.auth else e.st
	if e.phase == 1: _draw_clone(c, g, e, tm)
	elif e.phase == 2 and e.hp / e.mx >= 0.12:
		for k in 6: _draw_pane(c, g, k_pos(g, e, k), tm * MB.k_w + k * TAU / 6.0 + PI / 2.0, 0.5 + 0.5 * sin(tm * 3.0 + k), 1.0)

## 작은 타원 거울 한 장 (code 로 그린다): 옅은 유리 + 은 테두리 + 반짝 점
static func _draw_pane(c: CanvasItem, g, q: Vector2, rot: float, shine: float, a: float, rx := 6.5, ry := 3.0) -> void:
	var pts := PackedVector2Array()
	for i in 16: pts.append(Vector2(cos(i * TAU / 16.0) * rx, sin(i * TAU / 16.0) * ry))
	c.draw_set_transform(q + D.off, rot, Vector2.ONE)
	c.draw_colored_polygon(pts, Color(0.55, 0.4, 0.9, 0.45 * a))
	c.draw_line(Vector2(-rx * 0.5, -ry * 0.2), Vector2(rx * 0.1, -ry * 0.75), Color(1, 1, 1, (0.4 + 0.5 * shine) * a), 1.0)
	pts.append(pts[0])
	c.draw_polyline(pts, Color(0.85, 0.87, 0.98, 0.95 * a), 1.0, true)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	if shine > 0.85: c.draw_rect(Rect2(q.x - rx * 0.4, q.y - 1.0, 1, 1), Color(1, 1, 1, a))
	var gq := q + D.off
	var gk: float = (0.18 + 0.2 * shine) * a
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(gq, rx + 3.0, Color(0.6 * gk, 0.45 * gk, 1.0 * gk), true, -1.0, true))

## 분신: 기체 그림을 좌우·위아래로 뒤집어(거울 나라에 거꾸로 선 나) 연보라로 물들이고, 타원 거울 틀 안에 그린다
static func _draw_clone(c: CanvasItem, g, e, tm: float) -> void:
	var tp = g.target_for(e.x, e.y)
	if tp == null or not g.A.chars.has(tp.def.id): return
	var q := clone_pos(g, e)
	var k: float = clampf(tm / MB.cl_in, 0.0, 1.0)
	# 거울 틀: 은 테두리 타원과 옅은 유리 (분신이 걸어 나오는 동안 열린다)
	var rx := 15.0
	var ry: float = 25.0 * (0.3 + 0.7 * k)
	var pts := PackedVector2Array()
	for i in 28: pts.append(q + Vector2(cos(i * TAU / 28.0) * rx, sin(i * TAU / 28.0) * ry))
	c.draw_colored_polygon(pts, Color(0.45, 0.32, 0.8, 0.22))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(0.88, 0.9, 1.0, 0.75), 1.0, true)
	# 반사광이 틀 안을 비스듬히 지나간다 (2초마다)
	var sw: float = fmod(tm, 2.0) / 0.6
	if sw < 1.0:
		var sx: float = lerp(-rx, rx, sw)
		c.draw_line(q + Vector2(sx - 4.0, ry * 0.6), q + Vector2(sx + 4.0, -ry * 0.6), Color(1, 1, 1, 0.35 * (1.0 - absf(sw - 0.5) * 2.0)), 2.0)
	# 거꾸로 선 나
	var sheet: Dictionary = g.A.chars[tp.def.id].sheet
	var src: Rect2 = g.A.char_src(sheet, g.player_frame(tp))
	var dst: Rect2 = g.A.char_dst(sheet, 0.0, 0.0)
	var tint := Color(0.86, 0.74, 1.0, 0.85 * k)
	c.draw_set_transform(q + D.off, 0.0, Vector2(-1.0, -1.0))
	c.draw_texture_rect_region(sheet.tex, dst, src, tint)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D.glow.append([sheet.tex, src, dst, Transform2D(0.0, Vector2(-1.0, -1.0), 0.0, q + D.off), Color(0.35 * k, 0.22 * k, 0.6 * k)])
	# 틀 위아래의 은 장식
	for s in [-1.0, 1.0]:
		D.dot(c, Rect2(q.x - 1.0, q.y + s * (ry + 1.5) - 1.0, 2, 2), Color("e6e8ff"), 0.5)

var boss := {
	"id": "mirabel", "name": "미라벨", "title": "거울의 마녀", "color": COL, "music": "boss-mirabel", "rim": "9a86c8",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 같은 세계 노엘과 같다 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["거울 반사", "거울 나라의 나", "만화경"],
	"phases": [func(g, e): p1(g, e), func(g, e): p2(g, e), func(g, e): p3(g, e)],
	# 구역에 따른 겹: 2구역 거울 속 메아리, 3구역 + 은빛 반사 조각
	"layers": [func(g, e): mirabel_l1(g, e), func(g, e): mirabel_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
}
