# 히든 구역: 흔들리는 갈래의 틈 (요괴의 산 하늘이 흔들린 갈래). 히든 보스 균열의 코하쿠.
# 그 갈래에서는 쿠로하가 균열을 닫다 죽었고, 코하쿠가 그 자리를 대신 닫으며 마음이 부서졌다. 쿠로하의 힘을 삼킨 코하쿠는
# 원래의 코하쿠보다 재능이 크다. 웃는 얼굴로 차갑다 (docs/STORY.md 7장).
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open).
# 패턴은 균열 + 음양의 무녀: 코하쿠의 기술(부적, 갈래 부적, 봉인 부적, 여우불 행렬과 불줄, 구미, 벚꽃 순간이동)을 흑백으로 어레인지했다.
# 1 음양 부적 · 2 음양 반전 · 3 팔괘진 · 4 음양 윤무 · 바닥 깨진 태극. 뒤에는 균열이 간 태극이 돌고, 페이즈마다 금이 벌어진다.
# 고유 장치 둘:
#   음양 상태: 싸우는 내내 기체가 양(흰)이나 음(검은)이다(g.polar, 둘이 함께). 같은 빛깔 탄은 맞지 않고 지나가고, 반대 빛깔만 맞는다.
#     pl_iv 초마다 뒤집히며, pl_cue 초 전에 기체 둘레에 다음 빛깔이 깜빡이고 '음양 반전'이 뜬다.
#     탄막은 흑백을 번갈아 섞지 않고 빛깔별 덩어리(반쪽 장막·구간·벽)로 쏜다: 내 빛깔 덩어리 속이 길이고, 뒤집히면 길이 바뀐다.
#     내리칠 때·터질 때의 빛깔은 그때의 음양을 미리 셈해(pol_at) 정한다.
#   구미 추격: 아홉 꼬리가 기체가 지나온 길을 오래된 자리부터 차례로 내리친다(자리에 표식이 먼저 맺힌다). 멈추거나 맴돌면 맞는다.
# 모든 공격은 먼저 보인다(멈춰 도는 부적, 맺히는 표식, 뒤집히기 전 태극이 반 바퀴 돎, 괘 글자, 멈췄다 겨누는 꼬리). 수치는 모두 임시값.
# 효과음은 따로 내지 않는다(브금과 페이즈 전환 소리만).
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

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
const WHITE := Color(0.96, 0.94, 1.0)
const INK := Color(0.03, 0.0, 0.03)

const K := {
	# 음양 상태: 뒤집히는 간격(페이즈 1~4, 바닥), 예고
	"pl_iv": [7.0, 6.0, 5.5, 5.0], "pl_fin": 4.0, "pl_cue": 1.1,
	# 구미 추격: 기체 자리를 tl_rec 초마다 적어 두고, tl_iv 초마다 tl_n 꼬리가 tl_back 초 전부터 지금 쪽으로의 자리를 tl_gap 간격으로 내리친다.
	#    꼬리마다 표식 tl_warn 초 → 그 자리에 tl_hold 초 머무는 불기둥 + 흑백 구슬 tl_rn 발
	"tl_rec": 0.1, "tl_n": 9, "tl_back": 1.8, "tl_gap": 0.13, "tl_warn": 0.6, "tl_hold": 0.4, "tl_rn": 6, "tl_rsp": 52.0,
	# 1) 음양 부적: 흰 부적·검은 부적이 반 바퀴 어긋나 함께 감기는 두 갈래(태극의 두 쉼표. 간격, 회전, 속도, 휨),
	#    갈래 부적(태극 구슬이 기체 쪽으로 가다 멈춰 돌고, 갈라져 흑백 구슬 고리가 된다)
	#    태극 장막: tw_iv 초마다 tw_n 발 고리, 반은 흰·반은 검은(경계가 tw_rot 씩 돌며 휜다 tw_av) → 흑백 반쪽이 소용돌이로 퍼진다.
	#    3페이즈는 tw3_n 발로 가볍게. 갈래 부적 고리는 ch_n 발을 ch_q 덩이로 흑백 나눔
	"tw_iv": 0.4, "tw_rot": 0.16, "tw_sp": 70.0, "tw_av": 0.35, "tw_n": 16, "tw3_n": 10, "pr_iv": 1.3, "pr_sp": 104.0,
	"ch_iv": 1.9, "ch_first": 1.0, "ch_sp": 92.0, "ch_halt": 0.9, "ch_hold": 0.5, "ch_n": 24, "ch_q": 4, "ch_rsp": 58.0,
	# 2) 음양 반전: 여우불 행렬(흰 불 둘·검은 불 둘이 돌며 차례로 쏜다), 반전 고리(흰 구슬 고리가 한쪽으로 휘며 퍼지다
	#    태극이 반 바퀴 돌면 검은 구슬로 뒤집혀 반대로 휜다), 봉인 부적(기체 자리에 표식 → 흑백 고리)
	"wp_r": 36.0, "wp_w": 1.0, "wp_iv": 0.38, "wp_n": 5, "wp_spread": 0.14, "wp_sp": 92.0,
	#    반전 고리는 뒤집힐 때(inv_fuse) 내 빛깔의 반대가 되게 맺힌다: 처음엔 안에 있어도 되지만 뒤집히기 전에 빠져나와야 한다.
	#    봉인 부적 고리는 터질 때 내 빛깔의 반대 한 빛깔
	"inv_first": 1.0, "inv_iv": 2.8, "inv_fuse": 1.5, "inv_n": 30, "inv_sp": 64.0, "inv_av": 0.55,
	"sl_iv": 3.2, "sl_first": 2.0, "tl2_iv": 4.2, "tl2_first": 3.0, "sl_t": 1.0, "sl_n": 16, "sl_sp": 58.0,
	# 3) 팔괘진: 괘 하나를 글자로 먼저 보이고(cue), 위에서부터 효 셋이 차례로 틈 없는 탄 벽(tg_n 발)이 되어 내려온다.
	#    양효는 옆쪽 좁은 구간(tg_yang_w)만 흰 탄·나머지 검은 탄, 음효는 가운데 넓은 구간(tg_yin_w)만 검은 탄·나머지 흰 탄.
	#    내 빛깔 구간이 지나갈 길이다. 사이사이 내 빛깔의 반대로 겨누는 부적
	"tg_iv": 4.3, "tg_first": 0.6, "tg_cue": 0.9, "tg_gap": 0.95, "tg_sp": 64.0, "tg_n": 23,
	"tg_side": 62.0, "tg_yang_w": 54.0, "tg_yin_w": 70.0, "of_iv": 1.5, "of_sp": 112.0, "of_spread": 0.3, "tw3_iv": 0.6,
	# 4) 음양 윤무: 양 구슬·음 구슬이 둘레를 돌며 서로 반대로 감기는 탄(반지름, 도는 빠르기, 간격, 속도),
	#    구미(아홉 꼬리 여우불이 위로 퍼져 멈췄다가 기체를 겨눠 모인다), 벚꽃 순간이동(자리 바꿈)
	#    구미 추격 꼬리·아홉 꼬리 여우불은 내리칠 때 내 빛깔의 반대. 윤무 구슬은 두 줄 띠(ob_band)
	"ob_r": 44.0, "ob_w": 1.3, "ob_iv": 0.13, "ob_sp": 62.0, "ob_spin": 0.9, "ob_band": 0.14,
	"nt_iv": 3.8, "nt_first": 1.6, "nt_sp": 150.0, "nt_halt": 0.4, "nt_hold": 0.6, "tp_iv": 4.4, "tp_first": 3.6, "tl4_iv": 3.0, "tl4_first": 2.4,
	# 바닥(체력 12% 아래) 깨진 태극: 바깥에서 조여 드는 조각 고리(틈 없음. 기체 쪽 seal_gap 칸만 닿을 때 내 빛깔, 나머지는 반대),
	#    흑백 반쪽 구슬 고리, 봉인의 실(내 빛깔의 반대). seal_eta 는 고리가 닿는 대략의 시각
	"seal_iv": 1.1, "tlf_iv": 2.6, "seal_r": 210.0, "seal_n": 40, "seal_gap": 6, "seal_eta": 2.6, "seal_sp": 46.0, "seal_ghost": 0.6, "seal_fuse": 2.3,
	"out_n": 20, "out_sp": 64.0, "fin_iv": 0.32, "fin_sp": 60.0,
}
# 팔괘 차례 (비트 j 가 1 이면 위에서 j 번째 효가 양효). 호스트·게스트가 같은 순서로 그린다
const TRI := [7, 0, 5, 2, 4, 3, 6, 1]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

## 흑백을 번갈아: i 가 짝수면 양(흰), 홀수면 음(검은)
static func _yy(i: int) -> String:
	return "yang:white" if i % 2 == 0 else "yin:dark"

## 양(1)이면 흰 구슬, 음(-1)이면 검은 구슬. base 를 주면 그 모양의 흰/검은 탄
static func _pk(pol: int, base := "") -> String:
	if base != "": return base + (":white" if pol > 0 else ":dark")
	return "yang:white" if pol > 0 else "yin:dark"

## 호스트: dt 초 뒤 기체의 음양 (지금 시계 plt 와 뒤집는 간격 pliv 로 셈한다)
static func pol_at(g, e, dt: float) -> int:
	var pol: int = g.polar if g.polar != 0 else 1
	var iv: float = e.v.get("pliv", 7.0)
	var n: int = int((float(e.v.get("plt", 0.0)) + dt) / iv)
	return pol if n % 2 == 0 else -pol

# ══ 1) 음양 부적
## 태극 장막: 고리 하나의 반은 흰 부적, 반은 검은 부적. 경계가 돌며 휘어 흑백 반쪽이 소용돌이로 퍼진다.
## 내 빛깔 쪽에 머물며 다가오는 반대 빛깔의 앞머리를 따라 돌고, 뒤집히면 경계를 건너야 한다
static func twin(g, e, n: int) -> void:
	e.v.ta = e.v.get("ta", 0.0) + K.tw_rot
	var off: float = e.v.ta * 0.5
	for i in n:
		var a: float = off + TAU * i / n
		var white: bool = sin(a - e.v.ta) >= 0.0
		g.shoot(e.x, e.y, a, K.tw_sp, "ofuda:white" if white else "ofuda:dark", {"av": K.tw_av})

## 겨누는 흑백 부적 한 쌍 (지금 기체의 빛깔과 반대인 쪽이 가운데: 피해야 하는 쪽이 늘 기체를 노린다)
static func pair_shot(g, e) -> void:
	var a: float = P.aim(g, e)
	var hit: String = "ofuda:dark" if g.polar > 0 else "ofuda:white"
	var pass_: String = "ofuda:white" if g.polar > 0 else "ofuda:dark"
	g.shoot(e.x, e.y + 6.0, a, K.pr_sp, hit)
	for sd in [-1.0, 1.0]:
		g.shoot(e.x, e.y + 6.0, a + sd * 0.16, K.pr_sp, pass_)
		g.shoot(e.x, e.y + 6.0, a + sd * 0.32, K.pr_sp, hit)

# ══ 음양 상태
## 보이기만 하는 표시 광선 (맞지 않는다. 그리기가 모양을 보고 그린다: 게스트도 같은 예고를 본다)
static func _marker(g, x: float, y: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, P.DOWN, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": PINK, "style": style, "noflash": true}.merged(o, true))

## 호스트: 기체의 음양을 iv 초마다 뒤집는다. pl_cue 초 전에 예고 표시(x-flip)
static func polar_tick(g, e, iv: float) -> void:
	e.v.pliv = iv
	if g.polar == 0:
		g.set_polar(1)
		e.v.plt = 0.0
	e.v.plt = float(e.v.get("plt", 0.0)) + g.dt
	if not e.v.has("plc") and e.v.plt >= iv - K.pl_cue:
		e.v.plc = true
		_marker(g, e.x, e.y, K.pl_cue, "x-flip", {"len": float(-g.polar)})
	if e.v.plt >= iv:
		e.v.plt = 0.0
		e.v.erase("plc")
		g.set_polar(-g.polar)
		g.efx("efx-flash-white", 0.0, 0.0, {"follow": e.id, "sc": 1.0})

# ══ 구미 추격
## 호스트: 기체 자리를 적어 둔다 (가장 가까운 기체)
static func trail_rec(g, e) -> void:
	if not P.tick(g, e, "tr", K.tl_rec): return
	var tp = g.target_for(e.x, e.y)
	var h: Array = e.v.get("hist", [])
	h.append(Vector2(tp.x, tp.y))
	var cap: int = int(K.tl_back / K.tl_rec) + 2
	if h.size() > cap: h = h.slice(h.size() - cap)
	e.v.hist = h

## 아홉 꼬리가 지나온 길을 오래된 자리부터 차례로 내리친다. 같은 자리에 서 있었으면 같은 자리를 거듭 친다
static func tails(g, e) -> void:
	var h: Array = e.v.get("hist", [])
	if h.size() < 4: return
	g.boss_attack(e)
	g.efx("kuroha-wisp-pop", e.x, e.y, {"sc": 1.0})
	for i in K.tl_n:
		var u: float = float(i) / (K.tl_n - 1)
		var q: Vector2 = h[clampi(int(u * (h.size() - 1)), 0, h.size() - 1)]
		# 내리칠 때 내 빛깔의 반대 (표식이 그 빛깔로 맺혀 미리 보인다)
		var pol: int = -pol_at(g, e, i * K.tl_gap + K.tl_warn)
		var kind: String = _pk(pol, "flame")
		P.later(g, e, i * K.tl_gap, func(g2, _e2):
			P.mark(g2, q.x, q.y, K.tl_warn, kind, func(g3, x3, y3):
				g3.shoot(x3, y3, P.DOWN, 0.0, _pk(pol), {"fuse": K.tl_hold, "nopop": true})
				var off: float = g3.rng.randf() * TAU
				for j in K.tl_rn:
					g3.shoot(x3, y3, off + j * TAU / K.tl_rn, K.tl_rsp, _pk(pol), {"ghost": 0.1})
				g3.efx("efx-flash-white", x3, y3, {"sc": 0.6})))

## 갈래 부적: 태극 구슬이 기체 쪽으로 날아가다 멈춰 돌고(예고), 흑백 구슬 고리로 갈라진다
static func split_charm(g, e) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	g.shoot(e.x, e.y + 6.0, a, K.ch_sp, "taiji:white", {"halt": K.ch_halt, "hold": K.ch_hold + 0.2, "fuse": K.ch_halt + K.ch_hold,
		"on_fuse": func(g2, b):
			# 흑백 덩이(ch_q 덩이)로 갈라진다: 내 빛깔 덩이 쪽으로 붙는다
			var off: float = g2.rng.randf() * TAU
			var per: int = K.ch_n / K.ch_q
			for i in K.ch_n:
				g2.shoot(b.x, b.y, off + i * TAU / K.ch_n, K.ch_rsp, _yy(i / per), {"ghost": 0.12})
			g2.efx("efx-flash-white", b.x, b.y, {"sc": 0.8})})
	g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.2, "col": "ffffff"})

# ══ 2) 음양 반전
## 여우불 i 의 자리 (짝수 흰 불, 홀수 검은 불. 보기와 쏘는 자리가 같은 식)
static func wisp_at(e, i: int, tm: float) -> Vector2:
	var a: float = tm * K.wp_w + i * TAU / 4.0
	return Vector2(e.x + cos(a) * K.wp_r, e.y + sin(a) * K.wp_r * 0.7)

static func wisp_fire(g, e) -> void:
	e.v.wi = (int(e.v.get("wi", -1)) + 1) % 4
	var q: Vector2 = wisp_at(e, e.v.wi, e.pt)
	var tp = g.target_for(q.x, q.y)
	var a: float = atan2(tp.y - q.y, tp.x - q.x)
	var kind: String = "flame:white" if e.v.wi % 2 == 0 else "flame:dark"
	for j in K.wp_n:
		g.shoot(q.x, q.y, a + (j - (K.wp_n - 1) / 2.0) * K.wp_spread, K.wp_sp, kind)

## 반전 고리: 흰 구슬이 한쪽으로 휘며 퍼지다가, 태극이 반 바퀴 돌 때 검은 구슬로 뒤집혀 반대쪽으로 휜다
static func invert_ring(g, e) -> void:
	g.boss_attack(e)
	e.v.ik = int(e.v.get("ik", 0)) + 1
	var s: float = 1.0 if e.v.ik % 2 else -1.0
	var off: float = g.rng.randf() * TAU
	# 맺힐 때는 뒤집힐 때의 내 빛깔(그 안은 아직 안전), 뒤집히면 반대 빛깔이 되어 반대로 휜다
	var pol: int = pol_at(g, e, K.inv_fuse)
	for i in K.inv_n:
		g.shoot(e.x, e.y, off + i * TAU / K.inv_n, K.inv_sp, _pk(pol), {"av": K.inv_av * s, "fuse": K.inv_fuse, "on_fuse": func(g2, b):
			g2.shoot(b.x, b.y, b.ang, K.inv_sp, _pk(-pol), {"av": -K.inv_av * s, "ghost": 0.1})})
	g.efx("efx-gather-white", e.x, e.y, {"sc": 0.8})

## 반전 예고 정도 (0~1): 고리를 쏜 뒤 뒤집히기 직전 0.5초 동안 태극이 반 바퀴 돈다. 호스트·게스트가 같은 시각표로 본다
static func invert_cue(tm: float) -> float:
	if tm < K.inv_first: return 0.0
	var c: float = fmod(tm - K.inv_first, K.inv_iv)
	return clampf(1.0 - absf(c - K.inv_fuse) / 0.5, 0.0, 1.0)

## 봉인 부적: 기체 자리에 표식이 맺혔다가 흑백 구슬 고리로 터진다
static func seal_charm(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var x: float = clampf(tp.x, 24.0, g.W - 24.0)
	var y: float = clampf(tp.y - 8.0, 130.0, g.H - 40.0)
	g.efx("efx-youkai-seal", x, y, {"sc": 0.8})
	var pol: int = -pol_at(g, e, K.sl_t)   # 터질 때 내 빛깔의 반대 한 빛깔
	P.mark(g, x, y, K.sl_t, _pk(pol, "ofuda"), func(g2, x2, y2):
		var off: float = g2.rng.randf() * TAU
		for i in K.sl_n:
			g2.shoot(x2, y2, off + i * TAU / K.sl_n, K.sl_sp, _pk(pol), {"ghost": 0.12, "acc": 0.4, "max": 96.0}))

# ══ 3) 팔괘진
## 지금 괘의 순번과 그 안의 시각 (호스트·게스트 같은 시각표)
static func tri_at(tm: float) -> Vector2:
	if tm < K.tg_first: return Vector2(-1, 0)
	var k: int = int((tm - K.tg_first) / K.tg_iv)
	return Vector2(k, tm - K.tg_first - k * K.tg_iv)

## 효 j 가 양효인가
static func tri_yang(k: int, j: int) -> bool:
	return (TRI[k % TRI.size()] >> j) & 1 == 1

## 효 하나를 틈 없는 탄 벽으로 내려보낸다. 양효는 옆쪽 좁은 구간만 흰 탄(한 괘 안에서는 같은 쪽, 괘마다 좌우가 바뀐다),
## 음효는 가운데 넓은 구간만 검은 탄. 나머지는 반대 빛깔. 내 빛깔 구간이 길이다
static func tri_bar(g, e, k: int, j: int) -> void:
	var y: float = e.y + 26.0
	var yang: bool = tri_yang(k, j)
	var side: float = 1.0 if k % 2 == 0 else -1.0
	var cx: float = g.W / 2 + side * K.tg_side if yang else g.W / 2
	var w: float = K.tg_yang_w if yang else K.tg_yin_w
	for i in K.tg_n:
		var x: float = 6.0 + (g.W - 12.0) * float(i) / (K.tg_n - 1)
		var inside: bool = absf(x - cx) < w / 2.0
		var white: bool = inside == yang
		g.shoot(x, y, PI / 2, K.tg_sp, "yang:white" if white else "yin:dark", {"ghost": 0.15})

# ══ 4) 음양 윤무
## 양 구슬(i=0)·음 구슬(i=1)의 자리
static func orb_at(e, i: int, tm: float) -> Vector2:
	var a: float = tm * K.ob_w + i * PI
	return Vector2(e.x + cos(a) * K.ob_r, e.y + 6.0 + sin(a) * K.ob_r * 0.62)

static func orb_fire(g, e) -> void:
	for i in 2:
		var q: Vector2 = orb_at(e, i, e.pt)
		var a: float = atan2(q.y - e.y, q.x - e.x) + (e.pt if i == 0 else -e.pt) * K.ob_spin
		for sd in [-1.0, 1.0]: g.shoot(q.x, q.y, a + sd * K.ob_band, K.ob_sp, _yy(i))   # 두 줄 띠

## 구미: 아홉 꼬리 여우불(흑백 번갈아)이 위로 부채처럼 퍼져 멈췄다가, 기체를 겨눠 모인다
static func nine_tails(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var kind: String = _pk(-pol_at(g, e, K.nt_halt + K.nt_hold + 0.6), "flame")   # 모여들 때 내 빛깔의 반대
	for i in 9:
		var a: float = -PI + PI * (i + 0.5) / 9.0
		g.shoot(e.x, e.y, a, K.nt_sp * 0.7, kind,
			{"halt": K.nt_halt, "hold": K.nt_hold, "halt_aim": true, "target": tp.idx, "acc": 60.0, "max": K.nt_sp})
	g.efx("efx-flash-white", e.x, e.y, {"sc": 0.9})
	g.efx("kuroha-wisp-pop", e.x, e.y, {"sc": 1.2})

## 벚꽃 순간이동: 벚꽃잎을 남기고 옆 자리로 옮겨 나타난다 (코하쿠의 대시)
static func blink(g, e) -> void:
	var xs := [g.W / 2 - 70.0, g.W / 2, g.W / 2 + 70.0]
	var cur := 0
	for i in 3:
		if absf(xs[i] - e.x) < absf(xs[cur] - e.x): cur = i
	var nx: float = xs[(cur + 1 + g.rng.randi() % 2) % 3]
	g.efx("kohaku-sakura", e.x, e.y, {"sc": 1.4})
	e.x = nx
	e.v.pos = Vector2(nx, 84.0)
	g.efx("kohaku-sakura", nx, e.y, {"sc": 1.4})

# ══ 바닥 깨진 태극
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 96.0)
	polar_tick(g, e, K.pl_fin)
	if P.tick(g, e, "tl", K.tlf_iv): tails(g, e)
	# 느리게 도는 흰 부적 한 줄기 (봉인의 실)
	if P.tick(g, e, "fn", K.fin_iv):
		e.v.fa = e.v.get("fa", 0.0) + 0.43
		g.shoot(e.x, e.y, e.v.fa, K.fin_sp, _pk(-g.polar, "ofuda"))
	if P.tick(g, e, "fs", K.seal_iv):
		g.boss_attack(e)
		e.v.fk = int(e.v.get("fk", 0)) + 1
		if e.v.fk % 2:
			# 바깥에서 조여 드는 조각 고리(틈 없음). 기체 쪽 몇 칸만 닿을 때 내 빛깔이라 그리로 지나간다 (흐리게 맺힌 뒤 움직인다)
			var tp = g.target_for(e.x, e.y)
			var ta: float = atan2(tp.y - e.y, tp.x - e.x)
			var step: float = TAU / K.seal_n
			var pol: int = pol_at(g, e, K.seal_eta)
			for i in K.seal_n:
				var a: float = ta + (i + 0.5) * step
				var way: bool = i >= K.seal_n - K.seal_gap / 2 or i < K.seal_gap / 2
				var q := Vector2(e.x + cos(a) * K.seal_r, e.y + sin(a) * K.seal_r)
				g.shoot(q.x, q.y, a + PI, K.seal_sp, _pk(pol if way else -pol), {"acc": 0.7, "max": 96.0, "ghost": K.seal_ghost, "fuse": K.seal_fuse})
			g.efx("efx-rift-inhale", 0.0, 0.0, {"follow": e.id, "under": true, "a": 0.9})
		else:
			var off: float = g.rng.randf() * TAU
			for i in K.out_n:   # 흑백 반쪽 고리
				P.charged(g, e.x, e.y, off + i * TAU / K.out_n, K.out_sp, _yy(i * 2 / K.out_n), 0.5, {"no_fx": i > 0})
			g.efx("efx-rift-bloom-white", e.x, e.y, {"sc": 0.9})
	return true

var boss := {
	"id": "kohaku_rift", "name": "균열의 코하쿠", "title": "균열을 삼킨 무녀", "color": PINK, "music": "boss-kohaku_rift",
	"music_phase": {2: "boss-kohaku_rift-2"},   # 팔괘진부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐과 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 16.0, "score": 30000,
	"phase_names": ["음양 부적", "음양 반전", "팔괘진", "음양 윤무"],
	"phases": [
		# 1) 음양 부적: 흑백 두 갈래 나선 + 갈래 부적
		func(g, e):
			P.run_later(g, e)
			polar_tick(g, e, K.pl_iv[0])
			if P.tick(g, e, "t", K.tw_iv): twin(g, e, K.tw_n)
			if e.pt > K.ch_first and P.tick(g, e, "c", K.ch_iv): split_charm(g, e)
			if P.tick(g, e, "pr", K.pr_iv): pair_shot(g, e),
		# 2) 음양 반전: 여우불 행렬 + 반전 고리 + 봉인 부적
		func(g, e):
			P.run_later(g, e)
			polar_tick(g, e, K.pl_iv[1])
			trail_rec(g, e)
			if e.pt > K.tl2_first and P.tick(g, e, "tl", K.tl2_iv): tails(g, e)
			if P.tick(g, e, "w", K.wp_iv): wisp_fire(g, e)
			if e.pt >= e.v.get("in", K.inv_first):
				e.v["in"] = e.v.get("in", K.inv_first) + K.inv_iv
				invert_ring(g, e)
			if e.pt > K.sl_first and P.tick(g, e, "s", K.sl_iv): seal_charm(g, e),
		# 3) 팔괘진: 괘 글자 → 효 셋이 차례로 탄 줄 + 양옆을 막는 흰 부적
		func(g, e):
			polar_tick(g, e, K.pl_iv[2])
			if P.tick(g, e, "t", K.tw3_iv): twin(g, e, K.tw3_n)
			var kt: Vector2 = tri_at(e.pt)
			if kt.x >= 0:
				var k: int = int(kt.x)
				for j in 3:
					var key: String = "b%d_%d" % [k, j]
					if kt.y >= K.tg_cue + j * K.tg_gap and not e.v.has(key):
						e.v[key] = true
						if j == 0: g.boss_attack(e)
						tri_bar(g, e, k, j)
			# 부적 두 장이 플레이어 양옆을 막는다: 틈에 머물면 안전하다
			if P.tick(g, e, "o", K.of_iv): P.fan(g, e, P.aim(g, e), 2, K.of_spread, K.of_sp, _pk(-g.polar, "ofuda")),
		# 4) 음양 윤무: 흑백 구슬 윤무 + 구미 + 벚꽃 순간이동. 바닥은 깨진 태극
		func(g, e):
			P.run_later(g, e)
			trail_rec(g, e)
			if finale(g, e): return
			polar_tick(g, e, K.pl_iv[3])
			if e.pt > K.tl4_first and P.tick(g, e, "tl", K.tl4_iv): tails(g, e)
			if P.tick(g, e, "o", K.ob_iv): orb_fire(g, e)
			if e.pt > K.nt_first and P.tick(g, e, "n", K.nt_iv): nine_tails(g, e)
			if e.pt > K.tp_first and P.tick(g, e, "p", K.tp_iv): blink(g, e),
	],
	"draw_back": func(c, g, e): draw_taiji(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출: 다음 페이즈의 힘이 피어오른다 (한 번씩). 태극은 draw_taiji 가 빠르게 돌린다
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("efx-flash-white", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
	match e.phase:
		1:   # 음양 반전: 흰 불과 검은 불이 피어오른다
			g.efx("efx-gather-white", 0.0, 0.0, {"follow": e.id, "sc": 1.3})
			g.efx("kuroha-curse", 0.0, 0.0, {"follow": e.id, "sc": 1.3})
		2:   # 팔괘진: 둘레에 괘가 새겨진다
			g.efx("efx-youkai-seal", 0.0, 0.0, {"follow": e.id, "sc": 1.8, "under": true})
			for i in 3:
				g.efx("efx-rift-tear", e.x + (i - 1) * 46.0, e.y + 30.0 + (i % 2) * 20.0, {"rot": 1.1 + i * 0.25, "sc": 1.4, "sp": 0.5, "col": "ffc0e0"})
		3:   # 음양 윤무: 벚꽃과 흑백의 빛이 함께 핀다
			g.efx("kohaku-sakura", 0.0, 0.0, {"follow": e.id, "sc": 2.0})
			g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.1})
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

## 반원 (지름이 세로, side 1 이면 오른쪽)
static func _half(c: CanvasItem, r: float, side: float, col: Color, cx := 0.0, cy := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		var a: float = -PI / 2 + PI * i / 24.0
		pts.append(Vector2(cx + cos(a) * r * side, cy + sin(a) * r))
	c.draw_colored_polygon(pts, col)

## 뒤에서 도는 태극. 균열 한 줄이 가로지르고 페이즈마다 금이 벌어진다. 바닥(12%)에서는 두 쪽으로 갈라진다
static func draw_taiji(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var tm: float = _tm(g, e)
	var a: float = 0.42 if e.state != "down" else maxf(0.0, 0.42 - e.st * 0.3)
	if a <= 0.0: return
	var spin: float = g.time * 0.25
	if e.state == "shift": spin = g.time * 0.25 + e.st * e.st * 6.0
	elif e.phase == 1: spin += PI * smoothstep(0.0, 1.0, invert_cue(tm)) * (1.0 if int((tm - K.inv_first) / K.inv_iv) % 2 else -1.0)
	var R := 46.0
	var crack: float = [1.0, 2.0, 3.0, 4.5][clampi(e.phase, 0, 3)]
	var split: float = 0.0
	if e.phase == 3 and e.hp / e.mx < 0.12: split = 7.0
	var ctr := Vector2(e.x, e.y + 4.0)
	var cr_dir := Vector2(cos(-0.7), sin(-0.7))   # 균열 방향 (돌지 않는다)
	var nrm := Vector2(-cr_dir.y, cr_dir.x)
	for side in [-1.0, 1.0]:
		var sh: Vector2 = nrm * side * split
		c.draw_set_transform(ctr + sh + D.off, spin, Vector2.ONE)
		# 흰 바탕 → 검은 오른쪽 반 → 위 흰 머리 · 아래 검은 머리 → 점
		c.draw_circle(Vector2.ZERO, R, Color(WHITE, a))
		_half(c, R, 1.0, Color(INK, a * 1.6))
		c.draw_circle(Vector2(0, -R / 2), R / 2, Color(WHITE, a))
		c.draw_circle(Vector2(0, R / 2), R / 2, Color(INK, a * 1.6))
		c.draw_circle(Vector2(0, -R / 2), R / 7, Color(INK, a * 1.6))
		c.draw_circle(Vector2(0, R / 2), R / 7, Color(WHITE, a))
		# 분홍 테와 S자 경계 (어두운 하늘에서 검은 쪽이 묻히지 않게)
		c.draw_arc(Vector2.ZERO, R, 0, TAU, 48, Color(Color(PINK), a * 1.6), 1.5, true)
		c.draw_arc(Vector2(0, -R / 2), R / 2, -PI / 2, PI / 2, 20, Color(Color(PINK), a * 1.3), 1.0, true)
		c.draw_arc(Vector2(0, R / 2), R / 2, PI / 2, PI * 1.5, 20, Color(Color(PINK), a * 1.3), 1.0, true)
		if split == 0.0: break
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	# 균열: 들쭉날쭉한 보라 금 (페이즈마다 굵어진다)
	var pts := PackedVector2Array()
	for i in 9:
		var t: float = -1.15 + 2.3 * i / 8.0
		var jig: float = (4.0 if i % 2 else -4.0) * (0.5 + 0.5 * sin(i * 1.7))
		pts.append(ctr + cr_dir * t * R + nrm * jig)
	c.draw_polyline(pts, Color(Color(VIO), 0.55 + 0.1 * sin(g.time * 3.0)), crack + 1.5, true)
	c.draw_polyline(pts, Color(1.0, 0.85, 1.0, 0.7), maxf(0.8, crack * 0.4), true)

## 괘 하나 (효 셋). lit 은 이미 내려보낸 효 수
static func _trigram(c: CanvasItem, pos: Vector2, rot: float, w: float, h: float, bits: int, a: float, lit := 3) -> void:
	c.draw_set_transform(pos + D.off, rot, Vector2.ONE)
	for j in 3:
		var y: float = (j - 1) * (h + h * 0.8)
		var k: float = a if j >= lit else a * 0.35
		var col := Color(WHITE, k) if (bits >> j) & 1 else Color(Color(PINK), k)
		if (bits >> j) & 1:
			c.draw_rect(Rect2(-w / 2, y - h / 2, w, h), col)
		else:
			c.draw_rect(Rect2(-w / 2, y - h / 2, w * 0.38, h), col)
			c.draw_rect(Rect2(w / 2 - w * 0.38, y - h / 2, w * 0.38, h), col)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 음양 반전 예고: 기체 둘레에 다음 빛깔 고리가 깜빡이고 머리 위에 '음양 반전'
static func _draw_flip(c: CanvasItem, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var nxt_yang: bool = b.len > 0.0
	var col: Color = WHITE if nxt_yang else INK
	var blink: bool = int(b.t * 10.0) % 2 == 0
	for p in g.players:
		if p.gone: continue
		var q := Vector2(p.x, p.y) + D.off
		var r: float = lerpf(30.0, 15.0, k)
		c.draw_arc(q, r, 0.0, TAU, 32, Color(col, 0.9 if blink else 0.4), 2.5, true)
		c.draw_arc(q, r + 1.5, 0.0, TAU, 32, Color(Color(PINK), 0.6), 1.0, true)
	var txt: String = "음양 반전 → " + ("양" if nxt_yang else "음")
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	c.draw_string(FONT, Vector2(g.W / 2.0 - tw / 2.0, 150.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Color("ffc0e0"), 0.95 if blink else 0.6))

static func draw_fx(c: CanvasItem, g, e) -> void:
	for b in g.beams:
		if not b.dead and b.style == "x-flip" and b.t < b.warn: _draw_flip(c, g, b)
	if e.state != "fight": return
	var tm: float = _tm(g, e)
	var k: float = clampf(tm / 0.6, 0.0, 1.0)
	match e.phase:
		0:   # 머리 위를 도는 흰 부적 셋·검은 부적 셋 (후광)
			for i in 6:
				var a: float = tm * 0.8 + i * TAU / 6.0
				var q := Vector2(e.x + cos(a) * 26.0, e.y - 18.0 + sin(a) * 8.0)
				_spr(c, g, q, "ofuda:white" if i % 2 == 0 else "ofuda:dark", 0.9, a + PI / 2.0, 0.75 * k * (0.6 + 0.4 * sin(a)))
		1:   # 여우불 행렬: 흰 불·검은 불이 돌고, 불과 불 사이에 불줄
			var qs := []
			for i in 4: qs.append(wisp_at(e, i, tm))
			for i in 4:
				var q0: Vector2 = qs[i]
				var q1: Vector2 = qs[(i + 1) % 4]
				c.draw_line(q0, q1, Color(Color("ffc0e0"), 0.25 * k), 1.0, true)
			for i in 4:
				_spr(c, g, qs[i], "flame:white" if i % 2 == 0 else "flame:dark", 1.6 + 0.2 * sin(g.time * 10.0 + i * 2.0), -PI / 2.0 + 0.2 * sin(g.time * 6.0 + i), k)
		2:   # 팔괘진: 둘레에 괘 여덟이 돌고, 다음에 내려올 괘가 아래에 크게 뜬다
			for i in 8:
				var a: float = tm * 0.25 + i * TAU / 8.0
				var q := Vector2(e.x + cos(a) * 54.0, e.y + 4.0 + sin(a) * 40.0)
				_trigram(c, q, a + PI / 2.0, 12.0, 2.0, TRI[i], 0.55 * k)
			var kt: Vector2 = tri_at(tm)
			if kt.x >= 0 and kt.y < K.tg_cue + 3 * K.tg_gap:
				var lit: int = clampi(int(floor((kt.y - K.tg_cue) / K.tg_gap)) + 1, 0, 3)
				var pulse: float = 0.75 + 0.25 * sin(g.time * 14.0)
				_trigram(c, Vector2(e.x, e.y + 44.0), 0.0, 44.0, 4.0, TRI[int(kt.x) % TRI.size()], pulse * k, lit)
		3:   # 음양 윤무: 양 구슬·음 구슬
			for i in 2:
				var q: Vector2 = orb_at(e, i, tm)
				_spr(c, g, q, _yy(i), 2.2, 0.0, k)
