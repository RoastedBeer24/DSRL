# 히든 구역: 흔들리는 갈래의 틈 (요괴의 산 하늘이 흔들린 갈래). 히든 보스 균열의 코하쿠.
# 그 갈래에서는 쿠로하가 균열을 닫다 죽었고, 코하쿠가 그 자리를 대신 닫으며 마음이 부서졌다. 쿠로하의 힘을 삼킨 코하쿠는
# 원래의 코하쿠보다 재능이 크다. 웃는 얼굴로 차갑다 (docs/STORY.md 7장).
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open).
# 패턴: 1 백야의 부적(코하쿠 자신의 흰 부적) · 2 빼앗은 흑염(쿠로하의 검은 여우불) · 3 갈래의 틈(공허 할퀴기) · 4 흑백 윤무.
# 모든 공격은 먼저 보인다(멈춰 겨누는 부적, 맺히는 표식, 광선 예고, 흐리게 맺히는 고리). 수치는 모두 임시값.
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

var id := "rift_youkai"
var name := "흔들리는 갈래의 틈"
var final := true
# 히든 세계: after 보스를 한 번 쓰러뜨렸고, 이번 판에 sway 세계를 지나오지 않았으면 갈림길에 나온다 (코옵은 조건 없이)
var hidden := {"after": "nihil", "sway": "youkai"}
var music := "boss-kohaku_rift"   # 웨이브 없이 바로 보스라 처음부터 보스 곡
var bg := ["140812", "22101e", "34182c", "ffc0d8"]
var enemies := {}
# 갈림길 카드 글 (아직 만나지 않았으면 hint, 만난 뒤에는 hint_known)
var fork := {"name": "흔들리는 갈래의 틈", "col": "ff6a9a",
	"hint": "지나오지 않은 하늘 하나가 흔들린다. 틈 너머에서 흰 여우불과 검은 여우불이 함께 일렁인다.",
	"hint_known": "부서진 갈래의 무녀가 웃으며 기다린다. 흰 불과 검은 불을 함께 쥐고."}

const PINK := "ff6a9a"
const VIO := "b47aff"

const K := {
	# 1) 백야의 부적: 부채(장 수, 폭, 속도, 멈추는 시각, 멈춰 있는 시간 → 그 자리에서 기체를 겨눠 다시 출발), 흰 조각 고리
	"fan_iv": 2.2, "fan_first": 0.9, "fan_n": 11, "fan_spread": 1.7, "fan_sp": 132.0, "fan_halt": 0.42, "fan_hold": 0.6,
	"ring_iv": 1.6, "ring_n": 16, "ring_sp": 60.0,
	# 2) 빼앗은 흑염: 둘레를 도는 검은 여우불 넷(반지름, 도는 빠르기, 한 마리씩 차례로 쏘는 간격, 갈래, 폭, 탄속),
	#    떨어지는 여우불(표식 시간, 터질 때 고리 수·속도), 쫓아오는 검은 부적
	"wp_r": 34.0, "wp_w": 1.1, "wp_iv": 0.45, "wp_n": 3, "wp_spread": 0.34, "wp_sp": 96.0,
	"drop_iv": 3.2, "drop_first": 1.6, "drop_t": 1.0, "drop_n": 14, "drop_sp": 64.0,
	"hm_iv": 4.0, "hm_first": 3.4, "hm_n": 3, "hm_sp": 112.0, "hm_turn": 2.6, "hm_t": 0.9,
	# 3) 갈래의 틈: 세 줄 할퀴기(줄 간격, 예고, 광선 시간, 폭), 가운데 틈에서 쏟아지는 조각(간격, 속도), 공허 고리, 노리는 흰 부적
	"cl_iv": 3.6, "cl_first": 0.8, "cl_gap": 36.0, "cl_warn": 1.05, "cl_life": 0.35, "cl_w": 8.0, "cl_step": 26.0, "cl_sp": 34.0,
	"vr_iv": 2.4, "vr_n": 12, "vr_sp": 46.0, "wf_iv": 1.3, "wf_sp": 118.0,
	# 4) 흑백 윤무: 서로 반대로 감기는 흰 부적·검은 여우불 나선(간격, 회전, 속도, 휨), 흑백 모아 쏘는 고리(맺힘)
	"sp_iv": 0.2, "sp_rot": 0.29, "sp_sp": 78.0, "sp_av": 0.18, "cr_iv": 3.6, "cr_n": 10, "cr_sp": 70.0, "cr_t": 0.7,
	# 바닥(체력 12% 아래) 그 밤의 봉인: 바깥에서 조여 드는 고리(반지름, 수, 기체 쪽 빈칸 수, 속도), 사이사이 퍼지는 흰 부적 고리
	"seal_iv": 1.3, "seal_r": 210.0, "seal_n": 34, "seal_gap": 4, "seal_sp": 46.0, "seal_ghost": 0.6, "seal_fuse": 2.3, "out_n": 20, "out_sp": 66.0, "fin_iv": 0.3, "fin_sp": 60.0,
}

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

# ══ 1) 백야의 부적
## 흰 부적이 부채로 퍼졌다가 허공에 멈추고, 그 자리에서 기체를 겨눠 다시 날아간다
static func white_fan(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var a: float = P.aim(g, e)
	P.fan(g, e, a, K.fan_n, K.fan_spread, K.fan_sp, "ofuda:white", {"halt": K.fan_halt, "hold": K.fan_hold, "halt_aim": true, "target": tp.idx})
	g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.4, "col": "ffffff"})   # 이펙트: 소매를 휘두른 붓질
	g.sfx("shift", 0.2, 0.35)

# ══ 2) 빼앗은 흑염
## 검은 여우불 i 의 자리 (보기와 판정이 같은 식: 호스트 e.pt, 게스트 e.st)
static func wisp_at(e, i: int, tm: float) -> Vector2:
	var a: float = tm * K.wp_w + i * TAU / 4.0
	return Vector2(e.x + cos(a) * K.wp_r, e.y + sin(a) * K.wp_r * 0.7)

static func wisp_fire(g, e) -> void:
	e.v.wi = (int(e.v.get("wi", -1)) + 1) % 4
	var q: Vector2 = wisp_at(e, e.v.wi, e.pt)
	var tp = g.target_for(q.x, q.y)
	var a: float = atan2(tp.y - q.y, tp.x - q.x)
	for j in K.wp_n:
		g.shoot(q.x, q.y, a + (j - (K.wp_n - 1) / 2.0) * K.wp_spread, K.wp_sp, "flame:dark")
	g.efx("kuroha-wisp-pop", q.x, q.y, {"sc": 0.6})

## 여우불 하나가 기체 자리에 표식을 남기고 떨어져, 검은 불꽃 고리로 터진다
static func wisp_drop(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var x: float = clampf(tp.x, 24.0, g.W - 24.0)
	var y: float = clampf(tp.y - 10.0, 120.0, g.H - 40.0)
	P.mark(g, x, y, K.drop_t, "flame:dark", func(g2, x2, y2):
		P.ring_at(g2, x2, y2, K.drop_n, K.drop_sp, g2.rng.randf() * TAU, "flame:dark", {"acc": 0.5, "max": 110.0, "ghost": 0.12})
		g2.efx("kuroha-curse", x2, y2, {"sc": 1.2}))

static func homing(g, e) -> void:
	g.efx("efx-youkai-seal", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 쫓아오는 부적을 띄우는 먹 인장
	for i in K.hm_n:
		g.shoot(e.x + (i - 1) * 16.0, e.y - 6.0, -PI / 2 + (i - 1) * 0.6, K.hm_sp, "ofuda:dark", {"home": K.hm_turn, "home_t": K.hm_t, "target": g.target_for(e.x, e.y).idx})

# ══ 3) 갈래의 틈
## 보라 손톱으로 하늘을 세 줄 할퀸다 (예고 띠 → 공허의 광선). 광선이 지나간 가운데 틈에서 조각이 양옆으로 쏟아진다
static func claw(g, e) -> void:
	g.boss_attack(e)
	e.v.cs = -int(e.v.get("cs", 1))
	var tp = g.target_for(e.x, e.y)
	var a: float = PI / 2 + e.v.cs * (0.5 + g.rng.randf() * 0.15)
	var d := Vector2(cos(a), sin(a))
	var nrm := Vector2(-d.y, d.x)
	var mid := Vector2(clampf(tp.x + (g.rng.randf() - 0.5) * 40.0, 30.0, g.W - 30.0), tp.y - 30.0)
	for k in 3:
		var q: Vector2 = mid + nrm * (k - 1) * K.cl_gap
		var s0: Vector2 = q - d * 600.0
		g.beam(s0.x, s0.y, a, {"warn": K.cl_warn, "life": K.cl_life, "width": K.cl_w, "color": VIO, "len": 1200.0})
		g.efx("efx-rift-tear", q.x, q.y, {"rot": a, "sc": 1.3, "sp": 0.6, "col": "ffc0e0"})
	P.later(g, e, K.cl_warn + K.cl_life * 0.5, func(g2, _e2):
		var n := int(900.0 / K.cl_step)
		for i in n:
			var q2: Vector2 = mid + d * (i - n / 2) * K.cl_step
			if q2.x < 4.0 or q2.x > g2.W - 4.0 or q2.y < 4.0 or q2.y > g2.H - 4.0: continue
			for s in [-1.0, 1.0]:
				g2.shoot(q2.x, q2.y, atan2(nrm.y * s, nrm.x * s), K.cl_sp, "shard:violet", {"acc": 1.6, "max": 104.0, "ghost": 0.3}))

# ══ 4) 흑백 윤무 + 바닥 그 밤의 봉인
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 96.0)
	# 느리게 도는 흰 부적 한 줄기 (봉인의 실)
	if P.tick(g, e, "fn", K.fin_iv):
		e.v.fa = e.v.get("fa", 0.0) + 0.43
		g.shoot(e.x, e.y, e.v.fa, K.fin_sp, "ofuda:white")
	if P.tick(g, e, "fs", K.seal_iv):
		g.boss_attack(e)
		e.v.fk = int(e.v.get("fk", 0)) + 1
		if e.v.fk % 2:
			# 바깥에서 조여 드는 공허 조각 고리. 기체 쪽에 빈칸이 있다 (흐리게 맺힌 뒤 움직인다)
			var tp = g.target_for(e.x, e.y)
			var ta: float = atan2(tp.y - e.y, tp.x - e.x)
			var step: float = TAU / K.seal_n
			for i in K.seal_n:
				var a: float = ta + (i + 0.5) * step
				if i >= K.seal_n - K.seal_gap / 2 or i < K.seal_gap / 2: continue
				var q := Vector2(e.x + cos(a) * K.seal_r, e.y + sin(a) * K.seal_r)
				g.shoot(q.x, q.y, a + PI, K.seal_sp, "shard:white", {"acc": 0.7, "max": 96.0, "ghost": K.seal_ghost, "fuse": K.seal_fuse})
			g.efx("efx-rift-inhale", 0.0, 0.0, {"follow": e.id, "under": true, "a": 0.9})
		else:
			P.charged_ring(g, e.x, e.y, K.out_n, K.out_sp, g.rng.randf() * TAU, "ofuda:white", 0.5)
			g.efx("efx-rift-bloom-white", e.x, e.y, {"sc": 0.9})
	return true

var boss := {
	"id": "kohaku_rift", "name": "균열의 코하쿠", "title": "균열을 삼킨 무녀", "color": PINK, "music": "boss-kohaku_rift",
	"music_phase": {3: "boss-kohaku_rift-2"},   # 흑백 윤무부터 마지막 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐과 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 16.0, "score": 30000,
	"phase_names": ["백야의 부적", "빼앗은 흑염", "갈래의 틈", "흑백 윤무"],
	"phases": [
		# 1) 백야의 부적: 멈췄다 겨누는 흰 부적 부채 + 흰 조각 고리
		func(g, e):
			if e.pt > K.fan_first and P.tick(g, e, "f", K.fan_iv): white_fan(g, e)
			if P.tick(g, e, "r", K.ring_iv):
				e.v.a = e.v.get("a", 0.0) + 0.37
				P.ring(g, e, K.ring_n, K.ring_sp, e.v.a, "shard:white"),
		# 2) 빼앗은 흑염: 도는 검은 여우불 넷이 차례로 쏘고, 하나씩 떨어져 터지고, 검은 부적이 쫓아온다
		func(g, e):
			P.run_later(g, e)
			if P.tick(g, e, "w", K.wp_iv): wisp_fire(g, e)
			if e.pt > K.drop_first and P.tick(g, e, "d", K.drop_iv): wisp_drop(g, e)
			if e.pt > K.hm_first and P.tick(g, e, "h", K.hm_iv): homing(g, e),
		# 3) 갈래의 틈: 세 줄 할퀴기 + 공허 고리 + 노리는 흰 부적
		func(g, e):
			P.run_later(g, e)
			if e.pt > K.cl_first and P.tick(g, e, "c", K.cl_iv): claw(g, e)
			if P.tick(g, e, "v", K.vr_iv): P.ring(g, e, K.vr_n, K.vr_sp, e.pt, "void:violet")
			if P.tick(g, e, "o", K.wf_iv): P.fan(g, e, P.aim(g, e), 3, 0.22, K.wf_sp, "ofuda:white"),
		# 4) 흑백 윤무: 흰 부적과 검은 여우불이 서로 반대로 감기고, 흑백 고리가 맺혔다 퍼진다. 바닥은 그 밤의 봉인
		func(g, e):
			if finale(g, e): return
			if P.tick(g, e, "s", K.sp_iv):
				e.v.a = e.v.get("a", 0.0) + K.sp_rot
				g.shoot(e.x, e.y, e.v.a, K.sp_sp, "ofuda:white", {"av": K.sp_av})
				g.shoot(e.x, e.y, -e.v.a + PI, K.sp_sp, "flame:dark", {"av": -K.sp_av})
			if P.tick(g, e, "c", K.cr_iv):
				g.boss_attack(e)
				var off: float = g.rng.randf() * TAU
				P.charged_ring(g, e.x, e.y, K.cr_n, K.cr_sp, off, "ofuda:white", K.cr_t)
				P.charged_ring(g, e.x, e.y, K.cr_n, K.cr_sp, off + PI / K.cr_n, "flame:dark", K.cr_t)
				g.efx("efx-youkai-foxfire-ring", e.x, e.y, {"sc": 1.1}),
	],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출: 다음 페이즈의 힘이 피어오른다 (한 번씩)
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	match e.phase:
		1:   # 빼앗은 흑염: 검은 여우불이 피어오른다
			g.efx("efx-youkai-foxfire-ring-violet", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
			g.efx("kuroha-curse", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
		2:   # 갈래의 틈: 하늘에 금이 간다
			for i in 3:
				g.efx("efx-rift-tear", e.x + (i - 1) * 46.0, e.y + 30.0 + (i % 2) * 20.0, {"rot": 1.1 + i * 0.25, "sc": 1.6, "sp": 0.5, "col": "ffc0e0"})
		3:   # 흑백 윤무: 흰 빛과 공허가 함께 핀다
			g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.2})
			g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "sc": 0.8})

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
## 탄 그림 하나를 키워 그린다 (빛 번짐 포함)
static func _spr(c: CanvasItem, g, q: Vector2, kind: String, sc: float, ang: float, a: float) -> void:
	var d: Dictionary = g.A.bullets[kind]
	var t: Texture2D = d.tex
	var half := Vector2(t.get_width() / 2.0, t.get_height() / 2.0)
	var pos: Vector2 = q + D.off
	c.draw_set_transform(pos, ang, Vector2(sc, sc))
	c.draw_texture(t, -half, Color(1, 1, 1, a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	if d.glow: D.glow.append([d.glow, Rect2(Vector2.ZERO, d.glow.get_size()), Rect2(-half - Vector2(D.PAD, D.PAD), d.glow.get_size()), Transform2D(ang, Vector2(sc, sc), 0.0, pos), Color(a, a, a)])

static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state != "fight": return
	var tm: float = _tm(g, e)
	var k: float = clampf(tm / 0.6, 0.0, 1.0)
	match e.phase:
		0:   # 머리 위를 천천히 도는 흰 부적 여섯 장 (후광)
			for i in 6:
				var a: float = tm * 0.8 + i * TAU / 6.0
				var q := Vector2(e.x + cos(a) * 26.0, e.y - 18.0 + sin(a) * 8.0)
				_spr(c, g, q, "ofuda:white", 0.9, a + PI / 2.0, 0.7 * k * (0.6 + 0.4 * sin(a)))
		1:   # 빼앗은 검은 여우불 넷 (쏘는 자리와 같다)
			for i in 4:
				var q: Vector2 = wisp_at(e, i, tm)
				_spr(c, g, q, "flame:dark", 1.7 + 0.2 * sin(g.time * 10.0 + i * 2.0), -PI / 2.0 + 0.2 * sin(g.time * 6.0 + i), k)
		3:   # 흑백 윤무: 흰 부적과 검은 여우불이 번갈아 도는 고리
			D.ring(c, Vector2(e.x, e.y), 30.0, Color("ffd0e0"), 0.3 * k, 0.0, TAU, 1.0)
			for i in 8:
				var a: float = (tm * 1.4 if i % 2 else -tm * 1.4) + i * TAU / 8.0
				var q := Vector2(e.x + cos(a) * 30.0, e.y + sin(a) * 30.0)
				if i % 2: _spr(c, g, q, "flame:dark", 1.2, -PI / 2.0, 0.85 * k)
				else: _spr(c, g, q, "ofuda:white", 0.9, a + PI / 2.0, 0.85 * k)
