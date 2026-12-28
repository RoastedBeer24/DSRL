# 가라앉은 신전의 두 번째 구역 보스: 유령선 선장 스칼렛 (GDD 3.8). temple.gd 의 more_bosses 로 이어진다.
# 화면 가장자리에 유령 갤리온이 붙어 포문을 차례로 밝히고 일제 포격, 사슬 달린 닻을 내리꽂아 소용돌이를 일으키고,
# 유령 선단이 화면을 가로지르며 옆으로 포탄을 쏜다. 앵무새가 날아가 포격 자리를 찍는다.
# 색은 진홍(선장·포탄)과 청록(유령불·닻·사슬). 이펙트는 fx/dsrl/scarlet-*.js
#   갤리온 scarlet-galleon(니힐 메아리 -nihil), 작은 배 scarlet-sloop, 포구 화염 scarlet-muzzle, 포탄 폭발 scarlet-blast,
#   포격 표식 scarlet-mark, 앵무새 scarlet-parrot, 소용돌이 scarlet-maelstrom, 해적 깃발 scarlet-flag, 화약통 scarlet-keg.
# 탄 모양 cannon(포탄)·chain(닻 사슬)·anchor(닻)·skull(유령 해골). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const RED := "ff4a64"     # 진홍 (보스 색, 포격 예고)
const TEAL := "4af0d8"    # 청록 유령불 (닻·선단 예고)

const K := {
	# 1) 일제 포격: 화면 가장자리에 갤리온이 붙고(bs_in) 포문 다섯이 이물부터 차례로(bs_step) 밝아진다(예고선) → 그 줄로 포탄 셋.
	#    다음 배는 반대쪽에서. 포문 사이(bs_gap)가 비는 줄이다
	"bs_iv": 3.3, "bs_first": 0.6, "bs_in": 0.45, "bs_lamp": 0.5, "bs_fire": 1.35, "bs_step": 0.14, "bs_out": 0.5,
	"bs_sp": [150.0, 128.0, 106.0, 86.0], "bs_x": 9.0,
	"pi_iv": 2.9, "pi_first": 1.8, "pi_t": 0.6, "pi_n": 3, "pi_gap": 0.07, "pi_sp": 175.0,
	"r1_iv": 3.3, "r1_first": 2.3, "r1_n": 14, "r1_sp": 50.0, "r1_t": 0.4,
	# 2) 닻과 소용돌이: 기체 줄에 세로 예고(an_warn) → 사슬 달린 닻이 떨어져 박히고(an_sp) 소용돌이(mw_*)가 일어난다.
	#    사슬은 an_hold 초 벽이 되었다가 깜빡이고(an_blink) 감겨 올라간다
	"an_iv": 3.4, "an_first": 0.8, "an_warn": 0.9, "an_sp": 460.0, "an_hold": 2.6, "an_blink": 0.4, "an_up": 320.0, "an_link": 11.0, "an_w": 16.0,
	"mw_t": 1.5, "mw_gap": 0.2, "mw_arms": 2, "mw_sp": 62.0, "mw_av": 1.5,
	# mw_gap 0.12 → 0.2, mw_arms 3 → 2: 닻 하나에 물방울 36 → 14. 아래 절반이 청록으로 덮여 사슬 벽이 안 읽혔다.
	# an_link 9 → 11: 사슬 고리 수를 줄여도 사슬로 읽힌다 (고리 반지름 2.2 라 9 일 때도 틈은 있었다)
	# r2_iv 2.2 → 3.0, 해골 고리는 진홍(skull:red): 청록 사슬·물방울과 색을 가른다
	"r2_iv": 3.0, "r2_n": 12, "r2_sp": 52.0, "r2_av": 0.4,
	"mm_iv": 6.5, "mm_first": 2.5, "mm_cap": 2, "mm_life": 13.0, "mm_fire": 2.4, "mm_t": 0.5, "mm_n": 5, "mm_spread": 0.7, "mm_sp": 88.0,
	# 3) 유령 선단: 기체 가까운 두 뱃길(fl_dy 떨어짐)에 예고(fl_warn) → 작은 배 둘이 서로 반대로 가로지르며(fl_sp) 위아래로 포탄을 쏜다.
	#    앵무새가 날아가 기체 자리를 찍으면(pr_t) 그 자리에 포탄이 터진다
	"fl_iv": 4.6, "fl_first": 0.8, "fl_warn": 1.0, "fl_sp": 210.0, "fl_dy": 66.0, "fl_w": 18.0, "fl_len": 68.0, "fl_vol": 0.34, "fl_bsp": 66.0,
	"pr_iv": 3.7, "pr_first": 2.4, "pr_retry": 0.4, "pr_t": 1.2, "pr_r": 12.0, "pr_n": 10, "pr_sp": 62.0, "pr_n2": 5, "pr_sp2": 34.0,
	"r3_iv": 3.2, "r3_n": 10, "r3_sp": 48.0,
	# 바닥(12% 아래) 망자의 함대: 뱃길 묶음 A·B 가 번갈아 (A 사이 = B 뱃길). 배마다 예고 fx_warn, 선장의 권총·해골 고리
	"fx_iv": 2.6, "fx_warn": 1.0, "fx_sp": 175.0, "fx_y0": 196.0, "fx_dy": 62.0, "fx_pi": 2.2, "fx_pisp": 130.0, "fx_ring": 2.4, "fx_rn": 14, "fx_rsp": 44.0,
	# 마지막 발악이 3페이즈보다 빈약해(평균 18) 늘렸다: 해골 고리 3.0초 12발 → 2.4초 14발(진홍, 청록 뱃길과 구분),
	# 묶음의 맨 위·맨 아래 배는 지나가며 위아래로 포격한다. 포탄은 fx_vfuse 초 뒤 꺼진다(이웃 뱃길 너머까지만 간다)
	"fx_vfuse": 1.5,
	# 점검(사용자: "눈으로 보고 피하기엔 빡빡하지 않나"): 바닥에선 뱃길이 화면을 채워 멀리 피할 곳이 없는데, 맨 위·맨 아래 배의 포탄이
	# 이웃 쉼터(뱃길 사이, 포탄이 생기는 자리에서 24px)에 0.3초 만에 닿았다(봇도 매번 여기서 맞음). 포탄이 포문에서 fx_vhold 초
	# 흐리게 맺혔다가(맞지 않음) 나가게 해 반응 시간을 0.65초 안팎으로 늘린다
	"fx_vhold": 0.3,
	# 겹 1 앵무새 정찰(2구역부터): 앵무새가 기체 옆(L1_dx)에 화약통을 떨군다(L1_fly 뒤 떨어지기 시작, L1_boom 뒤 터짐).
	# 겹 2 해적 깃발(3구역)
	"L1_iv": 3.6, "L1_first": 2.5, "L1_dx": 54.0, "L1_fly": 0.45, "L1_boom": 1.12, "L1_n": 9, "L1_sp": 50.0,
	# 1페이즈(일제 포격)에서는 화약통을 기체·포격 줄에서 L1_bs_dy 이상 위나 아래에 떨군다 (포문 줄 사이 안전대에서 터지지 않게)
	"L1_bs_dy": 92.0,
	"L2_iv": 6.0, "L2_first": 4.0, "L2_eye": 0.55, "L2_t": 0.45, "L2_n": 7, "L2_spread": 0.8, "L2_sp": 64.0,
	# 1페이즈: 포문이 불을 뿜는 동안(앞뒤 L2_bs_pad 초) 깃발 부채를 미룬다 (L2_retry 초 뒤 다시 본다)
	"L2_bs_pad": 0.6, "L2_retry": 0.5,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 갤리온 둘이 양쪽에 함께 붙어 번갈아 포격한다. 둘째 배의 포문 줄은 첫 배의 줄 사이(반 칸)에 온다.
#   bs_lag 둘째 배가 늦게 쏘는 시간(첫 배의 포탄이 지나간 뒤), bs_iv 주기(한 척일 때의 두 배에 못 미친다), bs_sp 포문마다 셋씩 → 주기당 포탄 수는 비슷하다
# 강화 2: 닻이 감길 때 멈춰 있던 사슬이 기체 쪽으로 옆으로 쓸린 뒤 올라간다.
#   an_hold 쓸리기까지, sw_tell 깜빡임과 옆 예고선, sw_t·sw_sp 쓸리는 시간과 빠르기, sw_blink 감겨 오르기 전 깜빡임
const KD := {"bs_lag": 2.1, "bs_iv": 4.7, "bs_sp": [150.0, 128.0, 106.0],
	"an_hold": 1.7, "sw_tell": 0.8, "sw_t": 1.25, "sw_sp": 62.0, "sw_blink": 0.3}

const SHIP_L := 62.0      # 갤리온 반 길이 (scarlet-galleon 의 len)
const SHIP_B := 19.0      # 갤리온 반 폭 (beam)
const PORT_GAP := 26.0    # 포문 간격 (pgap)

## 그림 운반용 표시 광선: 맞지 않고 그려지지도 않는다(draw.gd 가 "x-" 모양은 건너뛴다). 배·앵무새를 보스 그리기(draw_fx)가
## 이 표시를 보고 그린다. 광선이라 게스트에게도 그대로 가고, 버스트로 지워지지 않는다
static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": RED, "style": style}.merged(o, true))

## 갤리온 선체 반폭 (scarlet-galleon.js 의 hw 와 같다). x 는 고물 -SHIP_L ~ 이물 SHIP_L
static func _hw(x: float) -> float:
	var u: float = (x + SHIP_L) / (2.0 * SHIP_L)
	if u < 0.5: return SHIP_B * (0.66 + 0.34 * sin(u / 0.5 * PI / 2.0))
	return SHIP_B * pow(cos((u - 0.5) / 0.5 * PI / 2.0), 0.85)

## i 번째 포문 (0 이 이물 쪽) 의 화면 자리. 배는 (x, y) 에서 ang 쪽(이물)을 본다. 포문은 우현(오른쪽 뱃전)
static func _port(ang: float, x: float, y: float, i: int) -> Vector2:
	var lx: float = 2.0 * PORT_GAP - i * PORT_GAP
	var ly: float = _hw(lx) - 1.5
	return Vector2(x + lx * cos(ang) - ly * sin(ang), y + lx * sin(ang) + ly * cos(ang))

# ══ 1) 일제 포격
## 갤리온 한 척: 왼쪽이면 이물이 위(우현이 화면 안쪽), 오른쪽이면 이물이 아래. 포문이 이물부터 차례로 밝아지며 가로 예고선 →
## 그 줄로 빠르기가 다른 포탄 셋 (줄지어 날아간다). 포문 줄 사이(26)가 안전하다
static func _broadside(g, e) -> void:
	g.boss_attack(e, "attack")
	e.v.bk = e.v.get("bk", 0) + 1
	var left: bool = e.v.bk % 2 == 1
	var tp = g.target_for(e.x, e.y)
	# 맨 아래 포문 줄(가운데 + 2 × PORT_GAP)이 아래 HUD 글자(약 y 445) 위로 지나가지 않게 가운데는 H - 100 까지 (사용자 승인 제안)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * PORT_GAP, 150.0 + SHIP_L * 0.5, g.H - 100.0)
	if g.deep(e) >= 1:
		# 심도 강화 1: 두 척이 함께 붙고, 둘째 배는 반 칸 어긋난 줄로 늦게 쏜다. 겹이 피할 시각도 둘째 포격으로 옮겨 적는다
		_ship(g, e, left, y, 0.0)
		_ship(g, e, not left, y + PORT_GAP / 2.0 * (-1.0 if y > g.H - 114.0 else 1.0), KD.bs_lag)
		e.v.bs_y = y
		e.v.bs_t0 = e.pt
		P.later(g, e, KD.bs_lag, func(_g2, e2): e2.v.bs_t0 = e2.pt)
		return
	var x: float = K.bs_x if left else g.W - K.bs_x
	var ang: float = -PI / 2.0 if left else PI / 2.0
	var ain: float = 0.0 if left else PI
	var dur: float = K.bs_fire + 4 * K.bs_step + K.bs_out + 0.5
	# 겹(화약통·깃발)이 포격 줄과 겹치지 않게 이번 포격의 높이와 시작 시각을 적어 둔다
	e.v.bs_y = y
	e.v.bs_t0 = e.pt
	_marker(g, x, y, ang, dur, "x-galleon")
	g.efx("efx-temple-splash", x + (12.0 if left else -12.0), y, {"a": 0.8})   # 이펙트: 배가 물보라를 가르며 붙는다
	for i in 5:
		var q: Vector2 = _port(ang, x, y, i)
		P.later(g, e, K.bs_lamp + i * K.bs_step, func(g2, _e2): P.warn_line(g2, q.x, q.y, ain, K.bs_fire - K.bs_lamp, 6.0, RED, g2.W))
		P.later(g, e, K.bs_fire + i * K.bs_step, func(g2, _e2):
			g2.efx("scarlet-muzzle", q.x, q.y, {"rot": ain, "a": 1.0, "over": true})
			for s in K.bs_sp: g2.shoot(q.x, q.y, ain, s, "cannon:red", {"ghost": 0.1}))   # 예고선 자리라 맺힘은 짧게

## 심도 강화 1 의 갤리온 한 척: 지금 붙고, 포격은 lag 초 늦춘다 (표시 광선의 pa 가 늦춤. 그리기가 포문 불을 거기 맞춘다)
static func _ship(g, e, left: bool, y: float, lag: float) -> void:
	var x: float = K.bs_x if left else g.W - K.bs_x
	var ang: float = -PI / 2.0 if left else PI / 2.0
	var ain: float = 0.0 if left else PI
	_marker(g, x, y, ang, lag + K.bs_fire + 4 * K.bs_step + K.bs_out + 0.5, "x-galleon", {"pa": lag})
	g.efx("efx-temple-splash", x + (12.0 if left else -12.0), y, {"a": 0.8})
	for i in 5:
		var q: Vector2 = _port(ang, x, y, i)
		P.later(g, e, lag + K.bs_lamp + i * K.bs_step, func(g2, _e2): P.warn_line(g2, q.x, q.y, ain, K.bs_fire - K.bs_lamp, 6.0, RED, g2.W))
		P.later(g, e, lag + K.bs_fire + i * K.bs_step, func(g2, _e2):
			g2.efx("scarlet-muzzle", q.x, q.y, {"rot": ain, "a": 1.0, "over": true})
			for s in KD.bs_sp: g2.shoot(q.x, q.y, ain, s, "cannon:red", {"ghost": 0.1}))

## 선장의 권총: 가는 조준 예고 → 빠른 탄 셋이 줄지어
static func _pistol(g, e, sp: float = K.pi_sp, n: int = K.pi_n) -> void:
	var x: float = e.x + 12.0
	var y: float = e.y + 2.0
	var tp = g.target_for(x, y)
	var a: float = atan2(tp.y - y, tp.x - x)
	P.warn_line(g, x, y, a, K.pi_t, 3.0, RED, 520.0)
	P.later(g, e, K.pi_t, func(g2, e2):
		g2.efx("scarlet-muzzle", x, y, {"rot": a, "a": 0.9})
		for i in n:
			P.later(g2, e2, i * K.pi_gap, func(g3, _e3): g3.shoot(x, y, a, sp, "orb:red")))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("b"): e.cd["b"] = K.bs_first
	if P.tick(g, e, "b", KD.bs_iv if g.deep(e) >= 1 else K.bs_iv): _broadside(g, e)
	if not e.cd.has("p"): e.cd["p"] = K.pi_first
	if P.tick(g, e, "p", K.pi_iv): _pistol(g, e)
	# 칼을 휘두르면 진홍 해골 고리 (포격 사이 박자)
	if not e.cd.has("r"): e.cd["r"] = K.r1_first
	if P.tick(g, e, "r", K.r1_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.r1_n
		P.charged_ring(g, e.x, e.y, K.r1_n, K.r1_sp, e.v.ro, "skull:red", K.r1_t)

# ══ 2) 닻과 소용돌이
## 닻 내리기: 기체 줄에 청록 세로 예고 → 닻이 떨어지며 사슬 고리가 뒤로 하나씩 멈춰 선다(사슬 벽).
## 닻이 박힌 자리에 소용돌이가 일어 두 갈래(mw_arms) 휘는 물방울 → 사슬이 깜빡이고 닻째 감겨 올라간다
static func _anchor(g, e) -> void:
	g.boss_attack(e, "attack2")
	e.v.ak = e.v.get("ak", 0) + 1
	var tag := "San%d" % e.v.ak
	var tp = g.target_for(e.x, e.y)
	var x: float = clamp(tp.x, 14.0, g.W - 14.0)
	var y1: float = clamp(tp.y - 64.0, 170.0, g.H - 100.0)   # 기체 바로 앞에 박힌다 (소용돌이가 기체 쪽으로 번진다)
	var y0 := -14.0
	P.warn_line(g, x, 0.0, P.DOWN, K.an_warn, K.an_w, TEAL, y1 + 10.0)
	g.efx("efx-gather-cyan", x, y1, {"sp": 0.5 / K.an_warn})
	var fall: float = (y1 - y0) / K.an_sp
	var up_at: float = K.an_warn + fall + K.an_hold
	P.later(g, e, K.an_warn, func(g2, _e2):
		# 닻과 사슬: 같은 빠르기로 떨어지다 고리마다 제자리에서 멈춘다 (멈춘 채 오래 버틴다. 감을 때 둔갑으로 풀린다)
		g2.shoot(x, y0, P.DOWN, K.an_sp, "anchor:cyan", {"tag": tag, "halt": fall, "hold": 99.0, "ghost": 0.0})
		var yy: float = y1 - 12.0
		while yy > 0.0:
			g2.shoot(x, y0, P.DOWN, K.an_sp, "chain:cyan", {"tag": tag, "halt": (yy - y0) / K.an_sp, "hold": 99.0, "ghost": 0.0})
			yy -= K.an_link)
	P.later(g, e, K.an_warn + fall, func(g2, e2):
		# 이펙트: 닻이 박히며 물보라와 소용돌이 (소용돌이는 바닥에)
		g2.efx("efx-temple-splash", x, y1, {"sc": 1.5})
		g2.efx("scarlet-maelstrom", x, y1, {"under": true, "sp": 2.4 / (K.mw_t + 0.5)})
		g2.shake = maxf(g2.shake, 0.25)
		g2.sfx("boom", 0.1, 0.4, true)
		_whirl(g2, e2, x, y1))
	if g.deep(e) >= 2:
		_chain_sweep(g, e, tag, x, y1, K.an_warn + fall + KD.an_hold)
		return
	P.later(g, e, up_at - K.an_blink, func(g2, _e2): g2.morph(tag, {"blink": K.an_blink}))
	P.later(g, e, up_at, func(g2, _e2):
		g2.morph(tag, {"ang": -PI / 2.0, "sp": K.an_up})
		g2.efx("efx-temple-splash", x, y1, {"a": 0.7}))

## 심도 강화 2 · 사슬 쓸기: 멈춰 있던 사슬 벽이 깜빡이고 옆으로 짧은 예고선이 그어진 뒤, 기체 쪽으로 쓸리고 나서 감겨 올라간다.
## 사슬은 닻 높이까지만 있으니 닻 아래로 내려가면 지나간다
static func _chain_sweep(g, e, tag: String, x: float, y1: float, at: float) -> void:
	P.later(g, e, at - KD.sw_tell, func(g2, e2):
		var tp = g2.target_for(x, y1)
		var dir: float = 1.0 if tp.x > x + 2.0 else (-1.0 if tp.x < x - 2.0 else (1.0 if x < g2.W / 2.0 else -1.0))
		var ang: float = 0.0 if dir > 0.0 else PI
		g2.morph(tag, {"blink": KD.sw_tell})
		# 예고: 쓸릴 쪽으로, 쓸릴 거리만큼의 선 (닻 높이와 그 위 셋)
		for i in 4: P.warn_line(g2, x, y1 - i * (y1 - 60.0) / 3.5, ang, KD.sw_tell, 3.0, TEAL, KD.sw_sp * KD.sw_t)
		P.later(g2, e2, KD.sw_tell, func(g3, e3):
			g3.morph(tag, {"ang": ang, "sp": KD.sw_sp})
			g3.efx("efx-temple-splash", x, y1, {"a": 0.8})
			g3.sfx("boom", 0.1, 0.25, true)
			P.later(g3, e3, KD.sw_t - KD.sw_blink, func(g4, _e4): g4.morph(tag, {"blink": KD.sw_blink}))
			P.later(g3, e3, KD.sw_t, func(g4, _e4):
				g4.morph(tag, {"ang": -PI / 2.0, "sp": K.an_up})
				g4.efx("efx-temple-splash", x + dir * KD.sw_sp * KD.sw_t, y1, {"a": 0.7}))))

## 소용돌이: 닻 둘레에서 두 갈래(mw_arms) 물방울 줄기가 돌며(휘며) 퍼진다
static func _whirl(g, e, x: float, y: float) -> void:
	var n: int = int(K.mw_t / K.mw_gap)
	var a0: float = g.rng.randf() * TAU
	var sd: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for i in n:
		P.later(g, e, i * K.mw_gap, func(g2, _e2):
			for k in K.mw_arms:
				var a: float = a0 + sd * i * 0.42 + k * TAU / K.mw_arms
				g2.shoot(x + cos(a) * 8.0, y + sin(a) * 8.0, a, K.mw_sp, "bubble:cyan", {"av": sd * K.mw_av, "ghost": 0.15}))

## 미믹 상자 부르기: 물보라와 함께 떠오른다 (살아 있는 수는 mm_cap 까지). 상자는 temple.gd 의 enemies "mimic"
static func _mimics(g, e) -> void:
	var alive := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "mimic": alive += 1
	if alive >= K.mm_cap or not g.summon_ok(): return
	e.v.ms = -e.v.get("ms", 1.0)
	var x: float = g.W / 2.0 + e.v.ms * (60.0 + g.rng.randf() * 50.0)
	var y: float = 132.0 + g.rng.randf() * 56.0
	g.efx("efx-temple-splash", x, y, {"sc": 1.2})
	g.efx("efx-dokkaebi-poof-gold", x, y)
	var f = g.spawn_enemy("mimic", x, y, "hold", "temple")
	f.v = {"by": y, "life": K.mm_life}
	f.cd["a"] = 1.0

## 미믹 상자: 뚜껑을 벌리고 금화를 모았다가(mm_t) 기체 쪽으로 금화 부채를 뱉는다. 수명이 끝나면 물속으로 가라앉는다
static func mimic(g, e) -> void:
	if e.t > e.v.get("life", K.mm_life) - 0.3:
		if not e.v.has("sink"):
			e.v.sink = true
			g.efx("efx-temple-splash", e.x, e.y)
		return
	if P.tick(g, e, "a", K.mm_fire):
		P.charged_fan(g, e, P.aim(g, e), K.mm_n, K.mm_spread, K.mm_sp, "coin:gold", K.mm_t)

static func phase2(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("a"): e.cd["a"] = K.an_first
	if P.tick(g, e, "a", K.an_iv): _anchor(g, e)
	if P.tick(g, e, "r", K.r2_iv):
		e.v.rs = -e.v.get("rs", 1.0)
		P.charged_ring(g, e.x, e.y, K.r2_n, K.r2_sp, g.rng.randf() * TAU, "skull:red", 0.4, {"av": e.v.rs * K.r2_av})
	if not e.cd.has("m"): e.cd["m"] = K.mm_first
	if P.tick(g, e, "m", K.mm_iv): _mimics(g, e)

# ══ 3) 유령 선단
## 작은 배 한 척: 뱃길 y 에 진행 방향으로 청록 예고(warn) → 배(맞는 선체)가 가로지른다. vol 이 참이면 지나가며 위아래로 포탄을 쏜다
## bhold 가 0 보다 크면 포탄이 포문 앞에서 그만큼 흐리게 맺혔다가(맞지 않음) 나간다
static func _sloop(g, e, y: float, dir: float, warn: float, sp: float, vol: bool, bfuse := 0.0, bhold := 0.0) -> void:
	var x0: float = -6.0 if dir > 0 else g.W + 6.0
	var ang: float = 0.0 if dir > 0 else PI
	var L: float = K.fl_len
	P.warn_line(g, x0, y, ang, warn, K.fl_w + 4.0, TEAL, g.W + 12.0)
	# 선체(판정): 예고 동안 화면 밖에서 다가와, 예고가 끝나는 순간 이물이 화면 끝에 닿는다
	var sx: float = ((-L - 4.0) if dir > 0 else g.W + L + 4.0) - dir * sp * warn   # 고물 자리 (광선 시작점)
	var life: float = (g.W + L + 16.0) / sp
	g.beam(sx, y, ang, {"warn": warn, "life": life, "width": K.fl_w, "len": L, "color": TEAL, "style": "x-sloop", "vx": dir * sp})
	P.later(g, e, warn, func(g2, e2):
		g2.efx("efx-temple-splash", x0, y, {"a": 0.8})
		# 배가 지나가는 동안 뱃길 표시 (그리지 않는다. 봇이 뱃길을 피하게)
		_marker(g2, x0, y, ang, life, "x-lane", {"width": K.fl_w + 4.0, "len": g2.W + 12.0})
		if not vol: return
		var k := 0
		var sx2: float = sx + dir * sp * warn
		while k * K.fl_vol < life:
			var t: float = k * K.fl_vol
			var cx: float = sx2 + dir * (L / 2.0 + sp * t)
			if cx > 14.0 and cx < g2.W - 14.0:
				var odd: bool = k % 2 == 1
				var bo := {"ghost": 0.12}
				if bfuse > 0.0: bo["fuse"] = bfuse + bhold
				if bhold > 0.0:
					bo["halt"] = 0.001; bo["hold"] = bhold; bo["ghost"] = bhold
				P.later(g2, e2, t, func(g3, _e3):
					# 포문 셋 중 번갈아 둘·하나에서 위아래로 (줄마다 틈이 엇갈린다)
					for i in 3:
						if (i == 1) == odd: continue
						var px: float = cx + (i - 1) * 18.0
						for s in [-1.0, 1.0]: g3.shoot(px, y + s * 7.0, s * P.DOWN, K.fl_bsp, "cannon:cyan", bo)
					if not odd:
						for s in [-1.0, 1.0]: g3.efx("scarlet-muzzle", cx, y + s * 8.0, {"rot": s * P.DOWN, "a": 0.8}))
			k += 1)

## 선단: 기체 가까운 뱃길과 fl_dy 떨어진 뱃길에 두 척이 서로 반대로
static func _fleet(g, e) -> void:
	g.boss_attack(e, "attack3")
	e.v.fk = e.v.get("fk", 0) + 1
	var tp = g.target_for(e.x, e.y)
	var lo := 188.0
	var hi: float = g.H - 30.0
	var y1: float = clamp(tp.y + (g.rng.randf() - 0.5) * 30.0, lo, hi)
	var y2: float = y1 - K.fl_dy if (y1 + K.fl_dy > hi or (y1 - K.fl_dy >= lo and g.rng.randf() < 0.5)) else y1 + K.fl_dy
	var dir: float = 1.0 if e.v.fk % 2 else -1.0
	g.sfx("warn", 0.2, 0.5, true)
	_sloop(g, e, y1, dir, K.fl_warn, K.fl_sp, true)
	_sloop(g, e, y2, -dir, K.fl_warn + 0.35, K.fl_sp, true)
	# 배가 다 지나갈 때까지는 앵무새 포격을 미룬다 (표식이 뱃길 위에 찍혀 고리가 쉼터로 퍼지지 않게)
	e.v.fl_until = e.pt + K.fl_warn + 0.35 + (g.W + K.fl_len) / K.fl_sp

## 앵무새 정찰: 앵무새가 선장 어깨에서 날아가 기체 자리 위를 맴돌고, 그 자리에 포격 표식(pr_t) → 포탄이 터져 두 겹 고리
static func _parrot(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var x: float = clamp(tp.x, 16.0, g.W - 16.0)
	var y: float = clamp(tp.y, 150.0, g.H - 16.0)
	# 표식 자리(pr_r 사방)는 포탄이 떨어지는 순간 맞는다: 앵무새 표시 광선이 그 판정을 겸한다 (그리지 않는다)
	_marker(g, x - K.pr_r, y, 0.0, K.pr_t, "x-parrot", {"life": 0.15, "width": 2.0 * K.pr_r, "len": 2.0 * K.pr_r})
	P.later(g, e, 0.2, func(g2, _e2): g2.efx("scarlet-mark", x, y, {"under": true, "sp": 1.0 / (K.pr_t - 0.2), "a": 1.0}))
	P.later(g, e, K.pr_t, func(g2, _e2):
		g2.efx("scarlet-blast", x, y, {"a": 1.0})
		g2.shake = maxf(g2.shake, 0.2)
		g2.sfx("boom", 0.1, 0.45, true)
		var off: float = g2.rng.randf() * TAU
		P.ring_at(g2, x, y, K.pr_n, K.pr_sp, off, "cannon:red", {"ghost": 0.15})
		P.ring_at(g2, x, y, K.pr_n2, K.pr_sp2, off + PI / K.pr_n2, "cannon:red", {"ghost": 0.15}))

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 50.0, 74.0)
	if not e.cd.has("f"): e.cd["f"] = K.fl_first
	if P.tick(g, e, "f", K.fl_iv): _fleet(g, e)
	if not e.cd.has("pr"): e.cd["pr"] = K.pr_first
	if P.tick(g, e, "pr", K.pr_iv):
		if e.pt < e.v.get("fl_until", -1.0): e.cd["pr"] = K.pr_retry   # 배가 지나가는 중이면 조금 뒤 다시
		else:
			g.boss_attack(e, "attack3")
			_parrot(g, e)
	if P.tick(g, e, "r", K.r3_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.r3_n
		P.charged_ring(g, e.x, e.y, K.r3_n, K.r3_sp, e.v.ro, "skull:red", 0.4)

# ══ 바닥(체력 12% 아래) · 망자의 함대
## 해골 깃발이 오르고, 뱃길 묶음 A(fx_dy 간격 다섯)와 B(A 사이 넷)에 번갈아 배가 줄지어 지나간다 (이웃 뱃길은 서로 반대로).
## A 가 지나간 자리 사이가 B 뱃길이라 쉬던 곳을 비켜 옮겨야 한다. 묶음의 맨 위·맨 아래 배는 지나가며 위아래로 짧게 포격한다
## (함대 위 빈 하늘에 숨어 있지 못하게). 선장은 권총과 느린 해골 고리.
## 측정에서 맞던 2~3번은 봇의 좌우 떨림(이제 고침) 때문이었다: 고친 봇으로는 세 캐릭터 모두 0번
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0, 66.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e, "attack")
		# 이펙트: 해골 깃발이 선장 뒤로 크게 오르고, 물보라가 줄지어 인다. 첫 배는 연출 뒤에
		g.efx("scarlet-flag", e.x - 34.0, e.y + 6.0, {"sc": 2.0, "a": 1.0, "under": true})
		for i in 5: g.efx("efx-temple-splash", 30.0 + i * 52.0, K.fx_y0 + (i % 2) * K.fx_dy)
		g.shake = maxf(g.shake, 0.5)
		e.cd["fs"] = 1.4
		e.cd["fp"] = 2.4
		e.cd["fr"] = 3.0
	if P.tick(g, e, "fs", K.fx_iv):
		e.v.fw = e.v.get("fw", 0) + 1
		var b: bool = e.v.fw % 2 == 0
		var n: int = 4 if b else 5
		for i in n:
			var y: float = K.fx_y0 + i * K.fx_dy + (K.fx_dy / 2.0 if b else 0.0)
			var dir: float = (1.0 if i % 2 == 0 else -1.0) * (1.0 if e.v.fw % 4 < 2 else -1.0)
			_sloop(g, e, y, dir, K.fx_warn + i * 0.06, K.fx_sp, i == 0 or i == n - 1, K.fx_vfuse, K.fx_vhold)
	if P.tick(g, e, "fp", K.fx_pi): _pistol(g, e, K.fx_pisp, 2)
	if P.tick(g, e, "fr", K.fx_ring):
		P.charged_ring(g, e.x, e.y, K.fx_rn, K.fx_rsp, g.rng.randf() * TAU, "skull:red", 0.45)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 앵무새 정찰: 앵무새가 선장 어깨에서 날아가 기체 옆(좌우 번갈아)에 불붙은 화약통을 떨군다.
## 심지가 타들어 가고 깜빡이다 터지며 포탄 고리
static func scarlet_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1k"): e.cd["L1k"] = K.L1_first
	if not P.tick(g, e, "L1k", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var x: float = tp.x + e.v.L1s * K.L1_dx
	if x < 16.0 or x > g.W - 16.0: x = tp.x - e.v.L1s * K.L1_dx
	x = clamp(x, 16.0, g.W - 16.0)
	var y: float = clamp(tp.y - 16.0, 170.0, g.H - 30.0)
	# 1페이즈: 포격 줄은 늘 기체 높이에 깔리므로 화약통은 기체에서 위아래로 떨어진 곳에 (지난 포격 줄과도 먼 쪽)
	var kind := "cannon:red"
	if e.phase == 0:
		kind = "cannon:cyan"   # 진홍 포격 줄과 구분되는 유령불 화약
		var ref: float = e.v.get("bs_y", tp.y)
		var best := -1.0
		for cy in [tp.y - K.L1_bs_dy, tp.y + K.L1_bs_dy]:
			if cy < 150.0 or cy > g.H - 24.0: continue
			var d: float = minf(abs(cy - ref), abs(cy - tp.y))
			if d > best:
				best = d
				y = cy
	_marker(g, x, y, 0.0, K.L1_fly + 0.45, "x-parrot")
	var off: float = g.rng.randf() * TAU
	P.later(g, e, K.L1_fly, func(g2, e2):
		g2.efx("scarlet-keg", x, y, {"a": 1.0})
		P.later(g2, e2, K.L1_boom, func(g3, _e3):
			g3.sfx("boom", 0.1, 0.4, true)
			P.ring_at(g3, x, y, K.L1_n, K.L1_sp, off, kind, {"ghost": 0.15})))

## 겹 2 · 해적 깃발: 기체 옆 위쪽에 해골 깃발이 오르고, 해골 눈에 청록 불이 차오르면(L2_eye) 깃발에서 흔들리는 유령 해골 부채
static func scarlet_l2(g, e) -> void:
	if _lrest(e): return
	# 2페이즈(닻과 소용돌이)는 사슬·물방울로 이미 청록이 많아 깃발은 쉰다.
	# 3페이즈(유령 선단)도 선단·앵무새·해골 고리·화약통이 이미 겹쳐 쉰다 (사용자 승인 제안)
	if e.phase == 1 or e.phase == 2: return
	if not e.cd.has("L2f"): e.cd["L2f"] = K.L2_first
	if not P.tick(g, e, "L2f", K.L2_iv): return
	# 1페이즈: 부채가 나가는 순간(L2_eye + L2_t 뒤)이 포문이 불을 뿜는 때(지금 포격 또는 다음 포격)와 겹치면 미룬다
	if e.phase == 0:
		var shot_at: float = e.pt + K.L2_eye + K.L2_t
		for t0 in [e.v.get("bs_t0", -99.0), e.pt + e.cd.get("b", 99.0)]:
			if shot_at > t0 + K.bs_fire - K.L2_bs_pad and shot_at < t0 + K.bs_fire + 4 * K.bs_step + K.L2_bs_pad:
				e.cd["L2f"] = K.L2_retry
				return
	var tp = g.target_for(e.x, e.y)
	e.v.L2s = -e.v.get("L2s", 1.0)
	var x: float = tp.x + e.v.L2s * 80.0
	if x < 30.0 or x > g.W - 30.0: x = tp.x - e.v.L2s * 80.0
	x = clamp(x, 30.0, g.W - 30.0)
	var y: float = clamp(tp.y - 150.0, 116.0, 170.0) + g.rng.randf() * 20.0
	g.efx("scarlet-flag", x, y, {"a": 1.0})
	P.later(g, e, K.L2_eye, func(g2, _e2):
		var q := Vector2(x + 14.0, y - 22.0)   # 깃발 천의 해골
		var tp2 = g2.target_for(q.x, q.y)
		var a: float = atan2(tp2.y - q.y, tp2.x - q.x)
		for i in K.L2_n:
			var aa: float = a + (float(i) / (K.L2_n - 1) - 0.5) * K.L2_spread
			P.charged(g2, q.x, q.y, aa, K.L2_sp, "skull:cyan", K.L2_t, {"wa": 0.22, "wf": 4.5, "no_fx": true}))

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자): 표시 광선("x-…")을 보고 갤리온·작은 배·앵무새를 그린다
static func draw_fx(c, g, e) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-galleon": _draw_galleon(c, g, b)
			"x-sloop": _draw_sloop(c, g, b)
			"x-parrot": _draw_parrot(c, g, e, b)

## 갤리온: 화면 밖에서 미끄러져 들어와 붙고, 포격이 끝나면 물러나며 흐려진다. 포문이 차례로 진홍빛으로 달아오른다
static func _draw_galleon(c, g, b) -> void:
	var s = g.A.fx.get("scarlet-galleon")
	if s == null: return
	var left: bool = b.ang < 0.0
	var kin: float = clampf(b.t / K.bs_in, 0.0, 1.0)
	var kout: float = clampf((b.warn - b.t) / K.bs_out, 0.0, 1.0)
	var k: float = minf(kin, kout)
	var ez: float = 1.0 - (1.0 - k) * (1.0 - k)
	var x: float = b.x + (-1.0 if left else 1.0) * 46.0 * (1.0 - ez)
	D.fx_rot(c, s, D.loop_frame(g, s), b.ang, x, b.y, Color(1, 1, 1, 0.3 + 0.7 * ez))
	for i in 5:
		var tl: float = b.pa + K.bs_lamp + i * K.bs_step   # pa: 심도 강화 1 의 둘째 배가 늦게 쏘는 시간
		var tf: float = b.pa + K.bs_fire + i * K.bs_step
		if b.t < tl or b.t > tf + 0.35: continue
		var q: Vector2 = _port(b.ang, x, b.y, i)
		var hot: float = clampf((b.t - tl) / (tf - tl), 0.0, 1.0)
		var aft: float = clampf((b.t - tf) / 0.35, 0.0, 1.0)
		var kk: float = hot * (1.0 - aft)
		D.ring(c, q, 1.5 + 2.5 * hot + 3.0 * aft, Color(RED), kk, 0.0, TAU, 1.0)
		c.draw_rect(Rect2(q.x - 1.0, q.y - 1.0, 2.0, 2.0), Color(1.0, 0.85 + 0.15 * hot, 0.8 + 0.2 * hot, kk))

## 작은 배: 표시 광선(선체 판정)의 가운데에 진행 방향으로 그린다
static func _draw_sloop(c, g, b) -> void:
	var s = g.A.fx.get("scarlet-sloop")
	if s == null: return
	var ctr := Vector2(b.x + cos(b.ang) * b.len / 2.0, b.y)
	D.fx_rot(c, s, D.loop_frame(g, s, int(b.y)), b.ang, ctr.x, ctr.y)

## 앵무새: 선장 어깨에서 표식 자리 위로 호를 그리며 날아가 맴돈다 (날아가는 쪽을 본다)
static func _draw_parrot(c, g, e, b) -> void:
	var s = g.A.fx.get("scarlet-parrot")
	if s == null: return
	if b.t >= b.warn: return
	var k: float = b.t / maxf(b.warn, 0.01)
	var st := Vector2(e.x + 12.0, e.y - 12.0)
	var spot := Vector2(b.x + b.len / 2.0, b.y - 24.0)
	var pos: Vector2
	var vx: float
	if k < 0.4:
		var f: float = k / 0.4
		var ez: float = f * f * (3.0 - 2.0 * f)
		pos = st.lerp(spot, ez) + Vector2(0.0, -26.0 * sin(f * PI))
		vx = spot.x - st.x
	else:
		var w: float = (b.t - b.warn * 0.4) * 5.5
		pos = spot + Vector2(sin(w) * 12.0, cos(w) * 3.0)
		vx = cos(w)
	# 화약통만 떨구는 정찰(판정 없는 표시)은 끝에 날아오르며 사라진다
	var al := 0.95
	if b.life <= 0.0 and k > 0.7:
		var f2: float = (k - 0.7) / 0.3
		pos += Vector2(f2 * 30.0 * (1.0 if spot.x < g.W / 2.0 else -1.0), -f2 * 40.0)
		vx = 1.0 if spot.x < g.W / 2.0 else -1.0
		al *= 1.0 - f2
	var fr: int = D.loop_frame(g, s)
	var r: Rect2 = s.frames[clampi(fr, 0, s.n - 1)]
	var sc: Vector2 = Vector2(-1.0 if vx < 0.0 else 1.0, 1.0) / float(s.d)
	c.draw_set_transform(pos.round() + D.off, 0.0, sc)
	c.draw_texture_rect_region(s.tex, Rect2(-s.pv[clampi(fr, 0, s.n - 1)], r.size), r, Color(1, 1, 1, al))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D._glow(s, clampi(fr, 0, s.n - 1), Rect2(-s.pv[clampi(fr, 0, s.n - 1)], r.size), Transform2D(0.0, sc, 0.0, pos.round() + D.off), Color(1, 1, 1, al))

var boss := {
	"id": "scarlet", "name": "스칼렛", "title": "유령선 선장", "color": RED, "music": "boss-scarlet",
	# 페이즈별 체력: 같은 세계의 리라와 같다 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["일제 포격", "닻과 소용돌이", "유령 선단"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 앵무새 정찰(화약통), 3구역 + 해적 깃발
	"layers": [func(g, e): scarlet_l1(g, e), func(g, e): scarlet_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
}
