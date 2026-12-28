# 별의 도서관의 두 번째 구역 보스: 금서의 악마 아스모 (색욕). library.gd 의 more_bosses 로 이어진다 (구역마다 아스트레아와 번갈아).
# 아스트레아가 지키던 금서에 봉인돼 있던 악마. 넓은 의미의 번식욕 — 자신을 이루는 것(앎·사상·생각·존재)을 남에게 퍼뜨려 닮게 만들고 싶어 한다.
# 컨셉은 '번식'과 '전파'. 페이즈마다 기믹 하나:
#   1) 번식하는 잉크: 사슬 마도서가 잉크 덩이를 던져 기체 둘레에 잉크 웅덩이가 생기고(떨어질 자리에 윤곽이 조여 든다), 웅덩이는 물보라를 튀기고
#      세포처럼 옆으로 새끼 웅덩이를 틔우며(잉크 줄기가 뻗어 나가는 예고) 바닥을 차지해 간다. 웅덩이 거품이 터지며 방울을 뱉는다.
#   2) 사상 전파: 마도서에서 금서의 책장이 날아와 펼쳐지고, 깃펜이 잉크 글자(무작위 영어 대문자)를 한 자씩 써 내려간다. 지나친 낱말은 하트로 쓰다가
#      금서가 검열 띠로 휙 덮어 버린다(개그). 문장이 다 쓰이면 책장이 흩어지며 글자가 기체 쪽으로 '확대되듯' 퍼지고(낱말 사이가 틈),
#      검열 띠는 통째로 떨어진다.
#   3) 매혹과 낙인: 기체 자리에 하트 낙인 — 하트 테두리의 하트 탄이 그려진 뒤 가운데로 끌려 들어온다(맨 위 오목한 곳이 틈). 유혹의 눈짓 하트 부채.
#   바닥(12% 아래) 금서 해방 — 전면 검열: 사슬이 끊어지고, 기체 줄·칸을 번갈아 검열 띠가 가른다(금서가 띠를 칠해 가는 예고). 띠가 걷히면
#      가려졌던 글자가 띠 양쪽으로 새어 나온다.
#   겹: 2구역 책갈피(기체 자리에 책갈피가 꽂히고 위아래 책장이 덮인다), 3구역 + 귓속말(양쪽 가장자리에서 검열된 귓속말과 하트가 지나간다).
# 색은 검정 + 보라 잉크 + 자홍. 이펙트는 fx/dsrl/asmo-*.js
#   잉크 얼룩 asmo-ink(웅덩이 물보라·마도서), 하트 낙인 asmo-brand, 입맞춤 asmo-kiss, 사슬 마도서 asmo-tome(바닥 연출·니힐 메아리).
#   웅덩이·책장·깃펜·검열 띠·책갈피는 그리기 훅이 코드로 그린다
# 탄 모양 drop(잉크 방울: violet·pink), heart(하트: pink·violet), abca…abcz(잉크 글자 A~Z: pink·violet),
# cbar(검열 띠 조각. 보이지 않는 판정이고 띠 그림은 그리기 훅이 그린다: pink). 수치는 전부 임시값
#
# 그리기 훅(draw_fx)이 표시 광선과 탄 이름(tag)을 보고 그린다 (호스트·게스트 각자. 니힐 메아리는 rift.gd 가 draw_marks 를 부른다):
#   표시 광선(판정 없음, life 0): "x-asmo-land:<던진 x>:<던진 y>" 떨어질 자리(조여 드는 윤곽 + 포물선으로 날아오는 잉크 덩이),
#     "x-asmo-pool:<씨앗>" 웅덩이 그림, "x-asmo-bud:<어미 x>:<어미 y>" 새끼 웅덩이 예고(뻗어 나가는 잉크 줄기),
#     "x-asmo-page:<번호>" 금서의 책장, "x-asmo-mark" 책갈피와 덮일 범위. 광선 자리: x = 가운데 - len/2, y = 가운데 (각도 0)
#   판정 광선: "x-asmo-hit" 웅덩이 판정(4방향 토막 넷이 둥근 판정을 이룬다. 그리지 않는다), "x-asmo-censor" 바닥 패턴의 검열 띠
#   탄 이름: "Ap<번호>" 책장의 글자(같은 낱말의 이웃 글자를 잇는 붓 획, 지금 쓰는 글자에 깃펜), "Ac<번호>"·"Aq<번호>" 검열 띠 조각 무리(길이에 맞춘 띠),
#     "Ab<번호>" 웅덩이 거품(흐린 동안 부푸는 방울), "Ah<번호>_<x>_<y>" 하트 낙인(흐린 동안 하트 탄을 잇는 자홍 선, 맨 위 틈은 잇지 않음)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

const COL := "ff5fd0"     # 자홍 (보스 색, 예고)
const INK := "a070ff"     # 보라 잉크
const DEEP := "1a0a26"    # 먹빛
const BLACK := "0c0610"   # 검열 띠
const NIHIL := "c8a0ff"   # 니힐 메아리의 보랏빛
const LTR := ["abca", "abcb", "abcc", "abcd", "abce", "abcf", "abcg", "abch", "abci", "abcj", "abck", "abcl", "abcm", "abcn", "abco", "abcp", "abcq", "abcr", "abcs", "abct", "abcu", "abcv", "abcw", "abcx", "abcy", "abcz"]
# 검열 띠 위 글자: 노골적인 영단어의 글자 순서를 섞어(애너그램) 띠마다 하나나 둘 늘어놓는다. 어차피 검열된 것이라 원래 단어로는 읽히지 않는다
const WORDS := ["FUCK", "SEX", "SEXY", "CUM", "CUMSHOT", "DICK", "COCK", "PUSSY", "TITS", "TITTIES", "BOOBS", "NIPPLES", "CLIT", "ORGASM",
	"HORNY", "DILDO", "VIBRATOR", "BONER", "PENIS", "VAGINA", "ANAL", "BLOWJOB", "HANDJOB", "RIMJOB", "THREESOME", "ORGY", "NAKED", "NUDES",
	"MILF", "KINKY", "BDSM", "FETISH", "BONDAGE", "SPANKING", "STRIPPER", "LUST", "MOAN", "THRUST", "ERECTION", "SPERM", "SEMEN", "BUTT",
	"ASS", "PORN", "HENTAI", "LEWD", "AROUSED", "CREAMPIE", "FOREPLAY", "SQUIRT", "BUTTPLUG", "DEEPTHROAT", "NSFW", "MASTURBATE", "JERKOFF",
	"CONDOM", "LINGERIE", "PANTIES", "THONG", "CLEAVAGE", "HICKEY", "BREASTS", "SEXTING", "HUMP", "WANK", "QUICKIE", "STRAPON", "BOOTYCALL"]

const K := {
	# 잉크 웅덩이 (1페이즈·니힐 메아리 공용): 잉크 덩이가 pl_fly 초 날아가는 동안 떨어질 자리에 웅덩이 윤곽이 조여 들고, 떨어지면 웅덩이.
	# 판정은 윤곽의 pl_hit 배 안쪽. 마지막 pl_dry 초는 말라 가며 판정이 없다. 웅덩이(예고 포함)가 pl_cap 개면 더 틔우지 않는다.
	# 색: 맞는 것(웅덩이·방울·글자·하트)은 자홍, 예고(떨어질 자리·잉크 줄기·책갈피 범위)는 보라로 나눈다
	"pl_fly": 0.9, "pl_hit": 0.82, "pl_dry": 0.3, "pl_cap": 5, "pl_arc": 46.0,
	# 물보라: 떨어질 때 둘레로 방울이 천천히 출발해(sp_acc 가속) 퍼진다
	"sp_sp0": 18.0, "sp_acc": 2.4,
	# 1) 번식하는 잉크: p1_iv 초마다 덩이 셋(기체 자리 + 양옆 p1_dx, 위아래로 p1_dy 안쪽)을 p1_gap 초 간격으로 던진다
	"p1_iv": 4.2, "p1_first": 1.0, "p1_r": 21.0, "p1_life": 3.6, "p1_dx": [64.0, 84.0], "p1_dy": 30.0, "p1_gap": 0.16,
	"p1_ring": 7, "p1_rsp": 64.0,
	# 번식: 떨어지고 bd_at 초 뒤 잉크 줄기가 뻗어 나가며(bd_t 초 예고) 옆에 새끼 웅덩이(bd_k 배 크기, bd_life 초, 물보라 bd_ring)
	"bd_at": 1.0, "bd_t": 0.85, "bd_k": 0.72, "bd_life": 2.6, "bd_ring": 6,
	# 거품: 떨어지고 bb_at 초 뒤 웅덩이 속에서 거품이 부풀어(bb_t) 터지며 기체 쪽으로 방울 부채
	"bb_at": 1.5, "bb_t": 0.55, "bb_n": 3, "bb_spread": 0.42, "bb_sp": 84.0,
	# 2) 사상 전파: wr_iv 초마다 책장(wr_w × wr_h)이 마도서에서 날아와 펼쳐진다(wr_app). 줄(wr_lines)마다 wr_step 간격의 칸에 낱말(wr_word 자)과
	#    한 칸 틈. 글자는 wr_dt 초에 한 자, 틈은 그 1.5배, 줄바꿈 wr_nl. 가운데 줄의 낱말 하나는 하트로 쓰다가 검열 띠(조각 간격 wr_tile)가 덮는다.
	#    다 쓰이고 wr_read 초 뒤 흩어진다: 글자는 책장 가운데보다 wr_focus 위의 점에서 멀어지는 쪽으로 (거리 × wr_k) 빠르기 = 문장이 그대로 커지며 다가온다.
	#    흩어지기 wr_solid 초 전부터 판정. 검열 띠는 wr_bar_sp 로 곧장 떨어진다
	"wr_iv": 3.3, "wr_first": 0.5, "wr_w": 132.0, "wr_h": 72.0, "wr_y": [148.0, 178.0], "wr_lines": [-20.0, 0.0, 20.0], "wr_step": 11.0,
	"wr_word": [2, 4], "wr_dt": 0.034, "wr_nl": 0.1, "wr_app": 0.35, "wr_read": 0.5, "wr_solid": 0.2, "wr_focus": 40.0, "wr_k": 1.05,
	"wr_bar_sp": 52.0, "wr_tile": 6.0,
	# 주석 베끼기: 마도서에서 보랏빛 글자 셋이 맺혔다가 기체 쪽으로
	"cp_iv": 2.6, "cp_first": 2.0, "cp_n": 3, "cp_spread": 0.32, "cp_sp": 112.0, "cp_t": 0.45,
	# 3) 매혹과 낙인: 기체 자리에 하트 낙인 — 하트 테두리를 따라 하트 탄이 맨 위 오목한 곳부터 양쪽으로 그려지고(흐림, 다 그려지면 br_t 초),
	#    한꺼번에 가운데(낙인 자리)로 끌려 들어와 지나쳐 퍼진다. 맨 위 오목한 곳(br_cleft 라디안)은 비어 있다
	"br_iv": 4.4, "br_first": 0.8, "br_n": 18, "br_s": 2.5, "br_cleft": 0.95, "br_draw": 0.6, "br_t": 1.15, "br_sp": 24.0, "br_acc": 1.5, "br_max": 120.0,
	# 유혹의 눈짓: 입맞춤과 함께 하트 부채(맺힘 wk_t)가 기체 쪽으로 살짝 끌려간다(home)
	"wk_iv": 3.4, "wk_first": 2.6, "wk_n": 5, "wk_spread": 0.7, "wk_sp": 104.0, "wk_t": 0.55, "wk_home": 0.7, "wk_home_t": 1.0,
	# 바닥(12% 아래) 금서 해방 — 전면 검열: 기체 줄(가로)·기체 칸(세로)을 번갈아 검열 띠가 가른다(예고 cs_warn 동안 금서가 띠를 칠해 간다, 켜짐 cs_life).
	#    띠에는 cs_gap 폭의 틈 하나 (기체에서 cs_away 넘게 떨어진 곳). 띠가 걷히면 cs_leak 간격으로 글자가 띠 양쪽으로 번갈아 새어 나온다(cs_lsp)
	"cs_iv": 1.75, "cs_first": 1.3, "cs_warn": 0.95, "cs_life": 0.5, "cs_w": 18.0, "cs_gap": 58.0, "cs_away": 48.0,
	"cs_leak": 22.0, "cs_lsp": 34.0, "cs_lghost": 0.3,
	"fb_iv": 2.8, "fb_first": 2.2,
	# 겹 1 책갈피(2구역부터): 기체 자리에 책갈피가 꽂히고, 위아래 L1_d 에 책장 끝(글자 줄, 폭 ±L1_hw)이 L1_t 초 맺혔다가 L1_sp 로 덮인다
	"L1_pools": 3, "L1_iv": 5.6, "L1_first": 2.6, "L1_d": 62.0, "L1_hw": 62.0, "L1_n": 11, "L1_t": 1.05, "L1_sp": 118.0,
	# 겹 2 귓속말(3구역): 기체 높이 양쪽 가장자리에서 검열된 귓속말(띠 조각 L2_bar 개 안팎)과 위아래 하트가 맺혔다(L2_t) 가로로 지나간다
	"L2_iv": 6.2, "L2_first": 4.0, "L2_t": 0.9, "L2_sp": 118.0, "L2_dy": 13.0, "L2_bar": [4, 7],
}

# 심도 강화 (g.deep. 임시값)
# 강화 1 손자 웅덩이: 새끼 웅덩이가 bd_at 초 뒤 잉크 줄기를 한 번 더 뻗어 더 작고(k 배) 짧은(life 초) 웅덩이를 틔운다. 물보라 수는 세대마다 ring (그만큼 줄인다)
# 강화 2 뒤집힌 낙인: 하트가 조여든 뒤 gap 초에 그때의 기체 둘레로 거꾸로 선 하트가 한 번 더 그려진다(틈은 맨 아래). 하트마다 n 개로 성기게, 주기는 iv 초로 늦춘다
#    세대가 이어지게 어미는 life0 초로 짧게 남고, 던지기 주기는 p1_iv 로 늦춘다 (한 번에 pl_cap 개까지는 그대로)
const AD := {"bd_at": 1.15, "k": 0.74, "life": 1.7, "ring": [6, 5, 4], "life0": 2.9, "p1_iv": 4.8, "gap": 0.3, "n": 14, "iv": 5.4}

## 마도서 자리 (그림의 사슬 마도서: 몸 왼쪽 위, 어깨 높이)
static func _book(e) -> Vector2:
	return Vector2(e.x - 15.0, e.y - 28.0)

## 얼굴(입맞춤) 자리
static func _face(e) -> Vector2:
	return Vector2(e.x + 4.0, e.y - 31.0)

static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

static func _ltr(g, col: String) -> String:
	return LTR[g.rng.randi() % LTR.size()] + ":" + col

# ══ 잉크 웅덩이 (1페이즈·니힐 메아리 공용)
## 웅덩이(떨어질 자리·새끼 예고 포함) 수
static func pool_n(g) -> int:
	var n := 0
	for bm in g.beams:
		if not bm.dead and (bm.style.begins_with("x-asmo-pool") or bm.style.begins_with("x-asmo-land") or bm.style.begins_with("x-asmo-bud")): n += 1
	return n

## 잉크 덩이 던지기: from 에서 to 로 덩이가 포물선을 그리며 pl_fly 초 날아가고(떨어질 자리에 웅덩이 윤곽이 조여 든다), 떨어지면 웅덩이.
## o: life 남는 초, ring 물보라 수, rsp 물보라 빠르기, kind 물보라·거품 탄, breed 새끼를 틔우나, bub 거품이 터지는 때(떨어진 뒤 초) 목록
static func throw_ink(g, e, from: Vector2, to: Vector2, r: float, col: String, o: Dictionary) -> void:
	g.beam(to.x - r, to.y, 0.0, {"warn": K.pl_fly, "life": 0.0, "width": r * 2.0, "len": r * 2.0, "color": o.get("wcol", INK),
		"style": "x-asmo-land:%d:%d" % [roundi(from.x), roundi(from.y)]})
	P.later(g, e, K.pl_fly, func(g2, e2): pool(g2, e2, to, r, col, o))

## 웅덩이 하나: 그림 표시 광선 + 판정 토막 넷(가운데에서 0·45·90·135도) + 물보라. 거품과 번식은 때가 되면
static func pool(g, e, c: Vector2, r: float, col: String, o: Dictionary) -> void:
	var life: float = o.get("life", K.p1_life)
	g.beam(c.x - r, c.y, 0.0, {"warn": life, "life": 0.0, "width": r * 2.0, "len": r * 2.0, "color": col, "style": "x-asmo-pool:%d" % (g.rng.randi() % 1000)})
	var hr: float = r * K.pl_hit
	for i in 4:
		var a: float = i * PI / 4.0
		var s: Vector2 = c - Vector2.from_angle(a) * hr
		g.beam(s.x, s.y, a, {"warn": 0.0, "life": life - K.pl_dry, "width": hr * 0.94, "len": hr * 2.0, "color": col, "style": "x-asmo-hit"})
	g.efx("asmo-ink", c.x, c.y, {"sc": r / 15.0, "a": 0.9, "under": true})
	var kind: String = o.get("kind", "drop:violet")
	var n: int = o.get("ring", 0)
	var a0: float = g.rng.randf() * TAU
	for i in n:
		var a: float = a0 + float(i) / n * TAU
		g.shoot(c.x + cos(a) * r * 0.55, c.y + sin(a) * r * 0.55, a, K.sp_sp0, kind, {"ghost": 0.25, "acc": K.sp_acc, "max": o.get("rsp", K.p1_rsp)})
	for bt in o.get("bub", []):
		P.later(g, e, bt, func(g2, e2): _bubble(g2, e2, c, r, kind))
	if o.get("breed", false):
		var gen: int = o.get("gen", 0)
		P.later(g, e, K.bd_at if gen < 2 else AD.bd_at, func(g2, e2): _bud(g2, e2, c, r, col, kind, o.get("wcol", INK), gen))

## 거품: 웅덩이 속 한 곳에서 거품이 부풀어 오르다(흐린 방울 = 그리기 훅의 거품) 터지며 기체 쪽으로 방울 부채
static func _bubble(g, e, c: Vector2, r: float, kind: String) -> void:
	e.v.bb = e.v.get("bb", 0) + 1
	var q: Vector2 = c + Vector2.from_angle(g.rng.randf() * TAU) * r * 0.4
	var tp = g.target_for(q.x, q.y)
	var a: float = atan2(tp.y - q.y, tp.x - q.x)
	for i in K.bb_n:
		P.charged(g, q.x, q.y, a + (float(i) / (K.bb_n - 1) - 0.5) * K.bb_spread, K.bb_sp, kind, K.bb_t, {"no_fx": true, "tag": "Ab%d" % e.v.bb})

## 번식: 웅덩이 옆(기체 쪽으로 기울어, 화면 안·다른 웅덩이와 덜 겹치는 곳)으로 잉크 줄기가 뻗고 bd_t 초 뒤 새끼 웅덩이
## gen (심도 강화 1): 0 보통, 1 틔운 새끼도 한 번 더 틔운다, 2 손자 웅덩이
static func _bud(g, e, c: Vector2, r: float, col: String, kind: String, wcol: String, gen := 0) -> void:
	if pool_n(g) >= K.pl_cap: return
	var rc: float = r * (K.bd_k if gen < 2 else AD.k)
	var tp = g.target_for(c.x, c.y)
	var to_p: float = atan2(tp.y - c.y, tp.x - c.x)
	var best := Vector2.ZERO
	var bs := -INF
	for _i in 10:
		var a: float = g.rng.randf() * TAU
		var q: Vector2 = c + Vector2.from_angle(a) * (r + rc * 0.85)
		if q.x < rc + 4.0 or q.x > g.W - rc - 4.0 or q.y < 150.0 or q.y > g.H - rc - 4.0: continue
		var sc: float = cos(angle_difference(a, to_p)) * 0.6 + g.rng.randf() * 0.5
		for bm in g.beams:
			if bm.dead or not bm.style.begins_with("x-asmo-pool"): continue
			var oc := Vector2(bm.x + bm.len / 2.0, bm.y)
			if oc.distance_to(c) < 1.0: continue
			sc -= maxf(0.0, (bm.len / 2.0 + rc) - oc.distance_to(q)) / 20.0
		if sc > bs:
			bs = sc
			best = q
	if bs == -INF: return
	g.beam(best.x - rc, best.y, 0.0, {"warn": K.bd_t, "life": 0.0, "width": rc * 2.0, "len": rc * 2.0, "color": wcol,
		"style": "x-asmo-bud:%d:%d" % [roundi(c.x), roundi(c.y)]})
	var co := {"life": K.bd_life, "ring": K.bd_ring, "kind": kind}
	if gen == 1: co.merge({"ring": AD.ring[1], "breed": true, "gen": 2, "wcol": wcol}, true)
	elif gen == 2: co.merge({"life": AD.life, "ring": AD.ring[2]}, true)
	P.later(g, e, K.bd_t, func(g2, e2): pool(g2, e2, best, rc, col, co))

## 떨어질 자리: 기체 둘레 바닥 쪽 (화면 안)
static func _spot(g, q: Vector2, r: float) -> Vector2:
	return Vector2(clampf(q.x, r + 4.0, g.W - r - 4.0), clampf(q.y, 190.0, g.H - r - 6.0))

# ══ 1) 번식하는 잉크
## 사슬 마도서가 잉크 덩이 셋을 던진다: 양옆 둘, 마지막으로 기체 자리 하나
static func _throw3(g, e) -> void:
	g.boss_attack(e)
	var bk := _book(e)
	g.efx("asmo-ink", bk.x, bk.y + 4.0, {"a": 0.9})
	var tp = g.target_for(bk.x, bk.y)
	var c0 := _spot(g, Vector2(tp.x, tp.y), K.p1_r)
	var sd: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	var spots := []
	for s in [sd, -sd]:
		var dx: float = lerpf(K.p1_dx[0], K.p1_dx[1], g.rng.randf())
		var q: Vector2 = c0 + Vector2(s * dx, (g.rng.randf() - 0.5) * 2.0 * K.p1_dy)
		# 화면 끝에 걸리면 반대쪽으로 한 번 더 벌린다
		if q.x < K.p1_r + 4.0 or q.x > g.W - K.p1_r - 4.0: q.x = c0.x - s * (dx + 40.0)
		spots.append(_spot(g, q, K.p1_r))
	spots.append(c0)
	var dp: int = g.deep(e)
	for i in spots.size():
		var q: Vector2 = spots[i]
		P.later(g, e, i * K.p1_gap, func(g2, e2):
			throw_ink(g2, e2, _book(e2), q, K.p1_r, COL,
				{"life": K.p1_life if dp < 1 else AD.life0, "ring": K.p1_ring if dp < 1 else AD.ring[0], "gen": mini(dp, 1), "rsp": K.p1_rsp, "kind": "drop:pink", "breed": true, "bub": [K.bb_at]}))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.45) * 56.0, 74.0 + sin(e.pt * 0.9) * 6.0)
	if not e.cd.has("t"): e.cd["t"] = K.p1_first
	if P.tick(g, e, "t", K.p1_iv if g.deep(e) < 1 else AD.p1_iv): _throw3(g, e)

# ══ 2) 사상 전파
## 책장 하나: 마도서에서 날아와 펼쳐지고, 깃펜이 세 줄을 한 자씩 써 내려간다. 가운데 줄의 낱말 하나는 하트로 쓰다가 검열 띠가 덮는다.
## 다 쓰이고 wr_read 초 뒤 글자가 초점에서 멀어지는 쪽으로 (거리 × wr_k) 빠르기로 흩어져, 문장이 그대로 커지며 다가온다
static func _write(g, e) -> void:
	g.boss_attack(e)
	e.v.pk = e.v.get("pk", 0) + 1
	var tag := "Ap%d" % e.v.pk
	var btag := "Ac%d" % e.v.pk
	var tp = g.target_for(e.x, e.y)
	# 책장 자리: 기체 위쪽, 번갈아 기체의 왼쪽·오른쪽으로 조금 비켜서
	var side: float = 1.0 if e.v.pk % 2 == 0 else -1.0
	var hw: float = K.wr_w / 2.0
	var pc := Vector2(clampf(tp.x + side * (20.0 + g.rng.randf() * 40.0), hw + 6.0, g.W - hw - 6.0), lerpf(K.wr_y[0], K.wr_y[1], g.rng.randf()))
	var focus: Vector2 = pc - Vector2(0.0, K.wr_focus)
	var n: int = int((K.wr_w - 22.0) / K.wr_step) + 1
	var x0: float = pc.x - (n - 1) * K.wr_step / 2.0
	# 줄마다 낱말 배치: [줄, 첫 칸, 끝 칸]
	var words: Array = []
	for li in K.wr_lines.size():
		var i: int = g.rng.randi() % 2
		while i < n:
			var wl: int = K.wr_word[0] + g.rng.randi() % (K.wr_word[1] - K.wr_word[0] + 1)
			words.append([li, i, mini(i + wl - 1, n - 1)])
			i += wl + 1
	var mids: Array = []
	for need in [2, 1]:
		for wi in words.size():
			if words[wi][0] == 1 and words[wi][2] - words[wi][1] >= need: mids.append(wi)
		if not mids.is_empty(): break
	var cw: int = mids[g.rng.randi() % mids.size()] if not mids.is_empty() else -1
	# 쓰는 때
	var st: float = K.wr_app
	var plan: Array = []   # [시각, 자리, 하트인가]
	for li in K.wr_lines.size():
		var y: float = pc.y + K.wr_lines[li]
		for s in n:
			var wi: int = -1
			for j in words.size():
				if words[j][0] == li and s >= words[j][1] and s <= words[j][2]: wi = j
			if wi < 0:
				st += K.wr_dt * 1.5
				continue
			plan.append([st, Vector2(x0 + s * K.wr_step, y + (g.rng.randf() - 0.5) * 2.0), wi == cw])
			st += K.wr_dt
		st += K.wr_nl
	var t_slap: float = st + 0.05
	var t_sc: float = st + K.wr_read
	g.beam(pc.x - hw, pc.y, 0.0, {"warn": t_sc + 0.35, "life": 0.0, "width": K.wr_h, "len": K.wr_w, "color": COL, "style": "x-asmo-page:%d" % e.v.pk})
	for pl in plan:
		var t0: float = pl[0]
		var q: Vector2 = pl[1]
		if pl[2]:
			# 지나친 낱말: 하트로 쓰다가 검열 띠가 덮으면 사라진다
			P.later(g, e, t0, func(g2, _e2):
				g2.shoot(q.x, q.y, P.DOWN, 0.0, "heart:pink", {"ghost": 99.0, "fuse": t_slap - t0, "nopop": true, "tag": tag}))
			continue
		var v: Vector2 = (q - focus) * K.wr_k
		var kind: String = _ltr(g, "pink")
		P.later(g, e, t0, func(g2, _e2):
			g2.shoot(q.x, q.y, v.angle(), v.length(), kind, {"halt": 0.001, "hold": t_sc - t0, "ghost": t_sc - K.wr_solid - t0, "tag": tag}))
	# 검열: 금서가 낱말을 휙 덮는다. 띠 길이는 낱말 길이대로
	if cw >= 0:
		var w0: float = x0 + words[cw][1] * K.wr_step - 6.0
		var w1: float = x0 + words[cw][2] * K.wr_step + 6.0
		var by: float = pc.y + K.wr_lines[1]
		P.later(g, e, t_slap, func(g2, _e2):
			var x: float = w0
			while x <= w1 + 0.1:
				g2.shoot(x, by, P.DOWN, K.wr_bar_sp, "cbar:pink", {"halt": 0.001, "hold": t_sc - t_slap, "ghost": t_sc - K.wr_solid - t_slap, "tag": btag})
				x += K.wr_tile
			g2.efx("efx-flash-pink", (w0 + w1) / 2.0, by, {"sc": 0.8, "a": 0.8})
			g2.sfx("pop", 0.08, 0.45, true))
	P.later(g, e, t_sc, func(g2, _e2):
		g2.efx("efx-pop-pink", pc.x, pc.y, {"sc": 1.8}))

## 주석 베끼기: 마도서에서 보랏빛 글자 셋이 맺혔다가 기체 쪽으로
static func _copy_shot(g, e) -> void:
	var bk := _book(e)
	var tp = g.target_for(bk.x, bk.y)
	var a: float = atan2(tp.y - bk.y, tp.x - bk.x)
	for i in K.cp_n:
		P.charged(g, bk.x, bk.y, a + (float(i) / (K.cp_n - 1) - 0.5) * K.cp_spread, K.cp_sp, _ltr(g, "pink"), K.cp_t, {"no_fx": i > 0})

static func phase2(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.35) * 40.0, 66.0)
	if not e.cd.has("p"): e.cd["p"] = K.wr_first
	if P.tick(g, e, "p", K.wr_iv): _write(g, e)
	if not e.cd.has("c"): e.cd["c"] = K.cp_first
	if P.tick(g, e, "c", K.cp_iv): _copy_shot(g, e)

# ══ 3) 매혹과 낙인
## 하트 곡선 (u 0 = 맨 위 오목한 곳, π = 아래 끝). 가운데가 대략 (0, 0)
static func _heart_pt(u: float, s: float) -> Vector2:
	var x: float = 16.0 * pow(sin(u), 3)
	var y: float = -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u)) - 1.0
	return Vector2(x, y) * s

## 하트 낙인: 기체 자리를 두른 하트 테두리에 하트 탄이 맨 위부터 양쪽으로 그려지고(흐림), 다 그려지면 한꺼번에 가운데로 끌려 들어와 지나쳐 퍼진다
## inv: 거꾸로 선 하트 (심도 강화 2의 두 번째 낙인)
static func _brand(g, e, inv := false) -> void:
	var dp: int = g.deep(e)
	g.boss_attack(e)
	e.v.hk = e.v.get("hk", 0) + 1
	var tp = g.target_for(e.x, e.y)
	var s: float = K.br_s
	var c := Vector2(clampf(tp.x, 16.0 * s + 4.0, g.W - 16.0 * s - 4.0), clampf(tp.y, 120.0, g.H - 18.0 * s))
	var tag := "Ah%d_%d_%d%s" % [e.v.hk, roundi(c.x), roundi(c.y), "_i" if inv else ""]
	var T: float = K.br_draw + K.br_t
	g.efx("asmo-brand", c.x, c.y, {"sp": 1.0 / T, "a": 1.0, "under": true} if not inv else {"sp": 1.0 / T, "a": 1.0, "under": true, "rot": PI})
	g.efx("asmo-kiss", _face(e).x, _face(e).y, {"a": 1.0})
	g.sfx("warn", 0.2, 0.45, true)
	var half: int = (K.br_n if dp < 2 else AD.n) / 2
	if dp >= 2 and not inv: P.later(g, e, T + AD.gap, func(g2, e2): _brand(g2, e2, true))
	for i in half:
		var u: float = K.br_cleft + (PI - K.br_cleft) * float(i) / (half - 1)
		var st: float = K.br_draw * float(i) / (half - 1)
		for sd in [-1.0, 1.0]:
			var q: Vector2 = c + _heart_pt(u * sd, s) * (Vector2(1, -1) if inv else Vector2.ONE)
			var a: float = (c - q).angle()
			if i == half - 1 and sd > 0.0: continue   # 아래 끝은 하나만
			P.later(g, e, st, func(g2, _e2):
				P.charged(g2, q.x, q.y, a, K.br_sp, "heart:pink", T - st, {"no_fx": true, "tag": tag, "acc": K.br_acc, "max": K.br_max}))
	P.later(g, e, T, func(g2, _e2):
		g2.efx("asmo-kiss", c.x, c.y, {"sc": 1.4, "a": 0.9})
		g2.sfx("pop", 0.08, 0.5, true))

## 유혹의 눈짓: 입맞춤과 함께 하트 부채가 맺혔다가 기체 쪽으로 살짝 끌려간다
static func _wink(g, e) -> void:
	g.boss_attack(e)
	var m := _face(e)
	g.efx("asmo-kiss", m.x, m.y - 2.0, {"a": 1.0})
	var tp = g.target_for(m.x, m.y)
	var a: float = atan2(tp.y - m.y, tp.x - m.x)
	for i in K.wk_n:
		P.charged(g, m.x, m.y, a + (float(i) / (K.wk_n - 1) - 0.5) * K.wk_spread, K.wk_sp, "heart:pink", K.wk_t,
			{"no_fx": i > 0, "home": K.wk_home, "home_t": K.wk_home_t})

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 48.0, 72.0)
	if not e.cd.has("h"): e.cd["h"] = K.br_first
	if P.tick(g, e, "h", K.br_iv if g.deep(e) < 2 else AD.iv): _brand(g, e)
	if not e.cd.has("w"): e.cd["w"] = K.wk_first
	if P.tick(g, e, "w", K.wk_iv): _wink(g, e)

# ══ 바닥(체력 12% 아래) · 금서 해방 — 전면 검열
## 검열 띠: 가로(기체 줄) 또는 세로(기체 칸)로 화면을 가르는 검은 띠. 틈 하나(cs_gap)는 기체에서 cs_away 넘게 떨어진 곳.
## 예고 동안 금서가 바깥에서 틈 쪽으로 띠를 칠해 가고(그리기 훅), 켜지면 하얗게 번쩍이며 검은 띠. 걷히면 가려졌던 글자가 양쪽으로 새어 나온다.
## 광선이라 게스트에도 가고 봇도 위험으로 본다
static func _censor(g, e, vertical: bool) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var o := {"warn": K.cs_warn, "life": K.cs_life, "width": K.cs_w, "color": COL, "style": "x-asmo-censor"}
	g.sfx("warn", 0.2, 0.4, true)
	var segs: Array = []   # [출발점, 각도, 길이]
	if not vertical:
		var y: float = clampf(tp.y, 130.0, g.H - 12.0)
		var gx: float = _gap_at(g, tp.x, 20.0, g.W - 20.0)
		segs.append([Vector2(-12.0, y), 0.0, gx - K.cs_gap / 2.0 + 12.0])
		segs.append([Vector2(g.W + 12.0, y), PI, g.W - gx - K.cs_gap / 2.0 + 12.0])
	else:
		var x: float = clampf(tp.x, 10.0, g.W - 10.0)
		var gy: float = _gap_at(g, tp.y, 150.0, g.H - 24.0)
		segs.append([Vector2(x, 96.0), P.DOWN, gy - K.cs_gap / 2.0 - 96.0])
		segs.append([Vector2(x, g.H + 12.0), -P.DOWN, g.H + 12.0 - gy - K.cs_gap / 2.0])
	for sg in segs:
		var s0: Vector2 = sg[0]
		g.beam(s0.x, s0.y, sg[1], o.merged({"len": sg[2]}))
	P.later(g, e, K.cs_warn + K.cs_life, func(g2, _e2):
		for sg in segs: _leak(g2, sg[0], sg[1], sg[2]))

## 띠가 걷히면 가려졌던 글자가 띠 양쪽으로 번갈아 새어 나온다 (틈 쪽 끝은 비운다)
static func _leak(g, s0: Vector2, ang: float, L: float) -> void:
	var d := Vector2.from_angle(ang)
	var i := 0
	var s: float = 14.0
	while s < L - 8.0:
		var q: Vector2 = s0 + d * s
		if q.x > 2.0 and q.x < g.W - 2.0 and q.y > 2.0 and q.y < g.H - 2.0:
			var sd: float = 1.0 if i % 2 == 0 else -1.0
			g.shoot(q.x, q.y, ang + sd * PI / 2.0, K.cs_lsp, _ltr(g, "pink"), {"ghost": K.cs_lghost})
		s += K.cs_leak
		i += 1

## 틈 자리: lo~hi 안에서 기체(at)로부터 cs_away 넘게 떨어진 곳
static func _gap_at(g, at: float, lo: float, hi: float) -> float:
	for _i in 8:
		var v: float = lerpf(lo + K.cs_gap / 2.0, hi - K.cs_gap / 2.0, g.rng.randf())
		if absf(v - at) > K.cs_away: return v
	return lo + K.cs_gap / 2.0 if at > (lo + hi) / 2.0 else hi - K.cs_gap / 2.0

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0, 70.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		# 이펙트: 사슬이 끊어지며 마도서가 활짝 펼쳐지고 페이지가 흩날린다. 첫 공격은 연출 뒤에
		var bk := _book(e)
		g.efx("asmo-tome", bk.x, bk.y, {"sc": 1.5, "a": 1.0})
		g.efx("asmo-ink", e.x, e.y + 30.0, {"sc": 1.8, "a": 0.9})
		g.shake = maxf(g.shake, 0.35)
		g.sfx("warn", 0.2, 0.6, true)
		e.cd["cs"] = K.cs_first
		e.cd["fb"] = K.fb_first
	if P.tick(g, e, "cs", K.cs_iv):
		e.v.cv = not e.v.get("cv", true)
		_censor(g, e, e.v.cv)
	if P.tick(g, e, "fb", K.fb_iv): _wink(g, e)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
## 겹 1 · 책갈피: 기체 자리에 책갈피가 꽂히고, 위아래 L1_d 에 책장 끝(글자 줄)이 맺혔다가 L1_t 초에 책이 덮이듯 가운데로 닫힌다.
## 덮이는 범위(좌우 ±L1_hw)는 점선으로 보인다. 옆으로 벗어나면 된다
static func asmo_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1a"): e.cd["L1a"] = K.L1_first
	# 1페이즈: 웅덩이가 바닥을 많이 차지한 동안에는 책갈피를 쉬었다가 자리가 나면 꽂는다 (비킬 곳이 남게)
	if e.phase == 0 and pool_n(g) > K.L1_pools:
		e.cd["L1a"] = maxf(e.cd["L1a"], 0.05)
	if not P.tick(g, e, "L1a", K.L1_iv): return
	e.v.lk = e.v.get("lk", 0) + 1
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clampf(tp.x, K.L1_hw + 4.0, g.W - K.L1_hw - 4.0), clampf(tp.y, 104.0 + K.L1_d, g.H - 8.0 - K.L1_d))
	var travel: float = K.L1_d / K.L1_sp
	g.beam(c.x, c.y, 0.0, {"warn": K.L1_t + travel + 0.3, "life": 0.0, "width": K.L1_d * 2.0, "len": K.L1_hw * 2.0, "color": INK, "style": "x-asmo-mark"})
	g.sfx("tick", 0.05, 0.5, true)
	var tag := "Ak%d" % e.v.lk
	for sd in [-1.0, 1.0]:
		var y: float = c.y + sd * K.L1_d
		for i in K.L1_n:
			var x: float = c.x - K.L1_hw + 2.0 + (K.L1_hw * 2.0 - 4.0) * float(i) / (K.L1_n - 1)
			g.shoot(x, y, -sd * P.DOWN, K.L1_sp, _ltr(g, "pink"), {"halt": 0.001, "hold": K.L1_t, "ghost": K.L1_t, "fuse": K.L1_t + travel, "nopop": true, "tag": tag})
	P.later(g, e, K.L1_t + travel, func(g2, _e2):
		g2.efx("efx-pop-pink", c.x, c.y, {"sc": 1.6})
		g2.sfx("pop", 0.08, 0.5, true))

## 겹 2 · 귓속말: 기체 높이 양쪽 가장자리에서 검열된 귓속말(길이가 제각각인 검열 띠)과 위아래 하트가 맺혔다가 가로로 지나간다. 위아래로 비키면 된다
static func asmo_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2w"): e.cd["L2w"] = K.L2_first
	if not P.tick(g, e, "L2w", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clampf(tp.y, 130.0, g.H - 20.0)
	for sd in [-1.0, 1.0]:
		e.v.qk = e.v.get("qk", 0) + 1
		var x: float = 12.0 if sd < 0.0 else g.W - 12.0
		var a: float = 0.0 if sd < 0.0 else PI
		g.efx("asmo-kiss", x, y, {"sc": 0.7, "a": 0.9, "flip": sd > 0.0})
		P.warn_line(g, x, y, a, K.L2_t, 2.0 * K.L2_dy + 8.0, INK, g.W)
		var nb: int = K.L2_bar[0] + g.rng.randi() % (K.L2_bar[1] - K.L2_bar[0] + 1)
		for i in nb:
			P.charged(g, x + sd * i * K.wr_tile, y, a, K.L2_sp, "cbar:pink", K.L2_t, {"no_fx": true, "tag": "Aq%d" % e.v.qk})
		for dy in [-K.L2_dy, K.L2_dy]:
			P.charged(g, x, y + dy, a, K.L2_sp, "heart:pink", K.L2_t, {"no_fx": true})
	g.sfx("tick", 0.05, 0.5, true)

# ══ 니힐 메아리 (rift.gd 의 _x_asmo): 균열 앞에 사슬 마도서가 보랏빛으로 펼쳐지고, 잉크 덩이 둘이 기체 자리와 옆에 떨어져 보랏빛 웅덩이가 된다
static func echo(g, e, at: Vector2) -> void:
	g.efx("asmo-tome", at.x, at.y + 4.0, {"col": NIHIL, "a": 0.95})
	var tp = g.target_for(at.x, at.y)
	var c0 := _spot(g, Vector2(tp.x, tp.y), 20.0)
	var sd: float = 1.0 if c0.x < g.W / 2.0 else -1.0
	var spots := [_spot(g, c0 + Vector2(sd * 72.0, -18.0), 20.0), c0]
	for i in spots.size():
		var q: Vector2 = spots[i]
		P.later(g, e, 0.3 + i * 0.18, func(g2, e2):
			throw_ink(g2, e2, at, q, 20.0, NIHIL, {"life": 2.4, "ring": 8, "rsp": 58.0, "kind": "drop:violet", "wcol": NIHIL}))

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자)
static func draw_fx(c, g, e) -> void:
	draw_marks(c, g, e)
	_draw_bubbles(c, g)
	_draw_writing(c, g)
	_draw_bars(c, g)
	_draw_hearts(c, g)

## 표시 광선으로 그리는 것: 웅덩이·떨어질 자리·새끼 예고·책장·책갈피·검열 띠 (니힐 메아리도 이것을 부른다. e 가 없으면 책장이 마도서에서 날아오지 않는다)
static func draw_marks(c, g, e = null) -> void:
	for bm in g.beams:
		if bm.dead or not bm.style.begins_with("x-asmo-"): continue
		if bm.style.begins_with("x-asmo-pool"): _draw_pool(c, g, bm)
	for bm in g.beams:
		if bm.dead or not bm.style.begins_with("x-asmo-"): continue
		var st: String = bm.style
		if st.begins_with("x-asmo-land"): _draw_land(c, g, bm)
		elif st.begins_with("x-asmo-bud"): _draw_bud(c, g, bm)
		elif st.begins_with("x-asmo-page"): _draw_page(c, g, e, bm)
		elif st == "x-asmo-mark": _draw_mark(c, g, bm)
		elif st == "x-asmo-censor": _draw_censor(c, g, bm)

## 웅덩이 둘레의 물결진 테두리 점 (씨앗마다 모양이 다르다)
static func _blob(cc: Vector2, r: float, s: float, t: float, k := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var a: float = float(i) / 32.0 * TAU
		var w: float = 1.0 + 0.07 * sin(3.0 * a + s) + 0.05 * sin(5.0 * a + s * 1.7) + 0.025 * sin(7.0 * a + t * 2.4 + s)
		pts.append(cc + Vector2(cos(a), sin(a) * 0.9) * r * w * k)
	return pts

## 잉크 웅덩이: 먹빛 물결 테두리에 빛나는 테, 속에서 도는 잉크 결, 윤기, 부풀었다 터지는 작은 거품, 둘레에 튄 방울. 떨어질 때 퍼지고 마지막엔 말라 옅어진다
static func _draw_pool(c, g, bm) -> void:
	var r: float = bm.len / 2.0
	var cc := Vector2(bm.x + r, bm.y)
	var s: float = float(bm.style.get_slice(":", 1))
	var t: float = bm.t
	var grow: float = 1.0 - pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0)
	var al: float = clampf((bm.warn - t) / K.pl_dry, 0.0, 1.0)
	var rr: float = r * (0.5 + 0.5 * grow)
	var rim := Color(bm.col)
	var pts := _blob(cc, rr, s, t)
	# 튄 방울
	for j in 5:
		var a2: float = s * 0.37 + j * 1.3
		var q: Vector2 = cc + Vector2(cos(a2), sin(a2) * 0.9) * rr * (1.2 + 0.12 * (j % 2))
		c.draw_circle(q, 1.7 - 0.4 * (j % 2), Color(Color(DEEP), 0.95 * al))
		c.draw_arc(q, 1.7 - 0.4 * (j % 2), 0.0, TAU, 8, Color(rim, 0.7 * al), 0.6, true)
	c.draw_colored_polygon(pts, Color(Color(DEEP), 0.94 * al))
	c.draw_colored_polygon(_blob(cc + Vector2(-0.8, -1.0), rr, s, t, 0.74), Color(Color("2e1048"), 0.9 * al))
	var cl := pts.duplicate()
	cl.append(pts[0])
	c.draw_polyline(cl, Color(rim, 0.95 * al), 1.0, true)
	var gp := PackedVector2Array()
	for q in cl: gp.append(q + D.off)
	var gc := Color(rim.r * 0.35 * al, rim.g * 0.35 * al, rim.b * 0.35 * al)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(gp, gc, 4.0, true))
	# 속에서 천천히 도는 잉크 결
	for j in 2:
		var a0: float = t * (0.9 - j * 1.7) + s + j * 2.0
		c.draw_arc(cc + Vector2(-0.6, -0.6), rr * (0.3 + 0.2 * j), a0, a0 + 2.2, 12, Color(rim, 0.3 * al), 1.0, true)
	# 윤기
	c.draw_arc(cc, rr * 0.62, -2.55, -1.75, 8, Color(1.0, 0.88, 0.98, 0.6 * al), 1.0, true)
	c.draw_circle(cc + Vector2.from_angle(-2.75) * rr * 0.6, 0.8, Color(1, 1, 1, 0.8 * al))
	# 거품: 부풀었다 터진다
	for j in 3:
		var ph: float = t * 0.85 + j * 0.37 + fmod(s * 0.013, 1.0)
		var f: float = fmod(ph, 1.0)
		var ba: float = s + j * 2.3 + floorf(ph) * 1.7
		var bq: Vector2 = cc + Vector2(cos(ba), sin(ba) * 0.9) * rr * (0.25 + 0.3 * fmod(floorf(ph) * 0.61 + j * 0.3, 1.0))
		if f < 0.85: c.draw_arc(bq, 0.6 + 1.9 * f / 0.85, 0.0, TAU, 10, Color(rim.lerp(Color.WHITE, 0.3), 0.75 * al), 0.7, true)
		else:
			for q2 in [Vector2(-2, -1), Vector2(2, -1.5), Vector2(0, -2.6)]:
				c.draw_circle(bq + q2 * (f - 0.6) * 2.5, 0.5, Color(rim, al))

## 떨어질 자리: 옅은 먹빛 면에 점선 윤곽이 돌고, 바깥 고리가 윤곽까지 조여 든다. 마도서에서 잉크 덩이가 포물선으로 날아와 떨어진다
static func _draw_land(c, g, bm) -> void:
	var r: float = bm.len / 2.0
	var cc := Vector2(bm.x + r, bm.y)
	var parts: PackedStringArray = bm.style.split(":")
	var from := Vector2(float(parts[1]), float(parts[2])) if parts.size() >= 3 else cc - Vector2(0, 120)
	var k: float = clampf(bm.t / maxf(bm.warn, 0.01), 0.0, 1.0)
	var rim := Color(bm.col)
	var on: bool = k < 0.65 or sin(bm.t * 20.0) > -0.3
	var al: float = (0.45 + 0.5 * k) * (1.0 if on else 0.45)
	c.draw_colored_polygon(_blob(cc, r, float(roundi(cc.x * 7.0 + cc.y)), 0.0, 0.25 + 0.75 * k), Color(Color(DEEP), 0.12 + 0.3 * k))
	for i in 14:
		var a0: float = bm.t * 1.3 + i * TAU / 14.0
		c.draw_arc(cc, r, a0, a0 + TAU / 28.0, 4, Color(rim, al), 1.0, true)
	D.ring(c, cc, lerpf(r * 2.1, r, k * k), rim, 0.25 + 0.55 * k, 0.0, TAU, 1.0)
	c.draw_line(cc - Vector2(3, 0), cc + Vector2(3, 0), Color(rim, al), 1.0)
	c.draw_line(cc - Vector2(0, 3), cc + Vector2(0, 3), Color(rim, al), 1.0)
	# 날아오는 잉크 덩이 (꼬리 방울 셋)
	for j in range(3, -1, -1):
		var kk: float = maxf(0.0, k - j * 0.045)
		var q: Vector2 = from.lerp(cc, kk) + Vector2(0.0, -sin(kk * PI) * K.pl_arc)
		var rd: float = (3.4 - j * 0.7) * (0.8 + 0.5 * kk)
		c.draw_circle(q, rd + 0.8, Color(rim, 0.9 - j * 0.18))
		c.draw_circle(q, rd, Color(Color(DEEP), 1.0))
		if j == 0:
			c.draw_circle(q + Vector2(-rd * 0.35, -rd * 0.35), maxf(0.6, rd * 0.3), Color(1, 0.9, 1, 0.9))
			D.dot(c, Rect2(q - Vector2(1, 1), Vector2(2, 2)), rim, 0.5)

## 새끼 웅덩이 예고: 어미 웅덩이에서 잉크 줄기가 뻗어 나가 끝이 부풀고, 자리에 점선 윤곽
static func _draw_bud(c, g, bm) -> void:
	var r: float = bm.len / 2.0
	var cc := Vector2(bm.x + r, bm.y)
	var parts: PackedStringArray = bm.style.split(":")
	if parts.size() < 3: return
	var pc := Vector2(float(parts[1]), float(parts[2]))
	var k: float = clampf(bm.t / maxf(bm.warn, 0.01), 0.0, 1.0)
	var rim := Color(bm.col)
	var ek: float = 1.0 - pow(1.0 - k, 2.0)
	var d: Vector2 = (cc - pc).normalized()
	var n: Vector2 = d.orthogonal()
	var tip: Vector2 = pc.lerp(cc, ek)
	var w0: float = r * 0.8
	var w1: float = r * (0.35 + 0.55 * ek)
	var body := PackedVector2Array([pc + n * w0, tip + n * w1 * 0.7, tip - n * w1 * 0.7, pc - n * w0])
	c.draw_colored_polygon(body, Color(Color(DEEP), 0.92))
	c.draw_line(pc + n * w0 + d * r * 1.1, tip + n * w1 * 0.7, Color(rim, 0.8), 1.0, true)
	c.draw_line(pc - n * w0 + d * r * 1.1, tip - n * w1 * 0.7, Color(rim, 0.8), 1.0, true)
	c.draw_circle(tip, w1, Color(Color(DEEP), 0.95))
	c.draw_arc(tip, w1, 0.0, TAU, 20, Color(rim, 0.9), 1.0, true)
	var on: bool = k < 0.65 or sin(bm.t * 20.0) > -0.3
	for i in 12:
		var a0: float = -bm.t * 1.5 + i * TAU / 12.0
		c.draw_arc(cc, r, a0, a0 + TAU / 24.0, 4, Color(rim, (0.4 + 0.5 * k) * (1.0 if on else 0.4)), 1.0, true)
	D.ring(c, cc, lerpf(r * 1.6, r, k), rim, 0.2 + 0.4 * k, 0.0, TAU, 1.0)

## 금서의 책장: 마도서에서 날아와 펼쳐진다(wr_app). 먹빛 양피지에 자홍 테, 줄 괘선, 모서리 덩굴, 가운데 하트 문장.
## 흩어지는 때(광선이 끝나기 0.35초 전) 하얗게 번쩍이고 부풀며 사라진다
static func _draw_page(c, g, e, bm) -> void:
	var w: float = bm.len
	var h: float = bm.width
	var pc := Vector2(bm.x + w / 2.0, bm.y)
	var t: float = bm.t
	var ka: float = 1.0 - pow(1.0 - clampf(t / K.wr_app, 0.0, 1.0), 3.0)
	var src: Vector2 = _book(e) if e != null else pc - Vector2(0, 40)
	var pos: Vector2 = src.lerp(pc, ka)
	var sc: float = lerpf(0.15, 1.0, ka)
	var rot: float = (1.0 - ka) * -0.9
	var u: float = t - (bm.warn - 0.35)
	var al := 1.0
	if u > 0.0:
		al = clampf(1.0 - u / 0.35, 0.0, 1.0)
		sc *= 1.0 + 0.18 * u / 0.35
	var mag := Color(INK)
	var xf := Transform2D(rot, Vector2(sc, sc), 0.0, pos + D.off)
	c.draw_set_transform_matrix(xf)
	var hw: float = w / 2.0
	var hh: float = h / 2.0
	c.draw_rect(Rect2(-hw + 3.0, -hh + 4.0, w, h), Color(0, 0, 0, 0.35 * al))
	var body := PackedVector2Array([Vector2(-hw + 2.0, -hh), Vector2(hw - 2.0, -hh), Vector2(hw + 1.0, hh), Vector2(-hw - 1.0, hh)])
	c.draw_colored_polygon(body, Color(Color("1e0c2e"), 0.93 * al))
	c.draw_rect(Rect2(-hw + 4.0, -hh + 3.0, w - 8.0, 6.0), Color(Color("3a1a52"), 0.35 * al))
	var rimp := body.duplicate()
	rimp.append(body[0])
	c.draw_polyline(rimp, Color(mag, 0.95 * al), 1.0, true)
	var ins := PackedVector2Array([Vector2(-hw + 5.0, -hh + 3.0), Vector2(hw - 5.0, -hh + 3.0), Vector2(hw - 3.0, hh - 3.0), Vector2(-hw + 3.0, hh - 3.0), Vector2(-hw + 5.0, -hh + 3.0)])
	c.draw_polyline(ins, Color(Color(INK), 0.5 * al), 0.5, true)
	# 괘선 (글자 줄 아래)
	for ly in K.wr_lines:
		c.draw_dashed_line(Vector2(-hw + 9.0, ly + 5.5), Vector2(hw - 9.0, ly + 5.5), Color(Color(INK), 0.3 * al), 0.5, 3.0)
	# 가운데 하트 문장 (옅게)
	var hp := PackedVector2Array()
	for i in 25:
		hp.append(_heart_pt(float(i) / 24.0 * TAU - PI, 1.5))
	c.draw_polyline(hp, Color(mag, 0.12 * al), 1.0, true)
	# 모서리 덩굴: 작은 말린 호
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var cq := Vector2(sx * (hw - 8.0), sy * (hh - 7.0))
			c.draw_arc(cq, 3.0, 0.0, 4.6, 10, Color(mag, 0.6 * al), 0.8, true)
			c.draw_circle(cq, 0.8, Color(mag, 0.8 * al))
	# 맨 위 가운데 자물쇠 (금서의 봉인)
	c.draw_arc(Vector2(0, -hh - 1.5), 2.6, PI, TAU, 10, Color(Color("d8c8f0"), al), 1.0, true)
	c.draw_rect(Rect2(-3.5, -hh - 1.5, 7.0, 5.5), Color(Color(INK), al))
	c.draw_rect(Rect2(-3.5, -hh - 1.5, 7.0, 5.5), Color(mag, al), false, 0.8)
	c.draw_rect(Rect2(-0.5, -hh + 0.5, 1.0, 2.0), Color(Color(DEEP), al))
	# 접힌 귀퉁이 (오른쪽 아래)
	c.draw_colored_polygon(PackedVector2Array([Vector2(hw + 1.0, hh - 9.0), Vector2(hw + 1.0, hh), Vector2(hw - 8.0, hh)]), Color(Color("4a2066"), al))
	if u > 0.0 and u < 0.12: c.draw_rect(Rect2(-hw, -hh, w, h), Color(1, 0.9, 1, 0.7 * (1.0 - u / 0.12)))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 책갈피: 기체 자리에 리본 책갈피가 떨어져 꽂히고, 덮일 범위(위아래 책장 끝 사이)를 옅은 보라 면과 양옆 점선(벗어날 경계)으로 보인다.
## 책장 끝은 글자 줄이 맺혔다가 가운데로 닫힌다
static func _draw_mark(c, g, bm) -> void:
	var cc := Vector2(bm.x, bm.y)
	var t: float = bm.t
	var hw: float = bm.len / 2.0
	var d0: float = bm.width / 2.0
	var travel: float = d0 / K.L1_sp
	var off: float = d0 - clampf(t - K.L1_t, 0.0, travel) * K.L1_sp
	var k: float = clampf(t / K.L1_t, 0.0, 1.0)
	var al: float = clampf((bm.warn - t) / 0.3, 0.0, 1.0)
	var mag := Color(INK)
	var on: bool = k < 0.7 or sin(t * 20.0) > -0.3
	if off > 0.5:
		c.draw_rect(Rect2(cc.x - hw, cc.y - off, hw * 2.0, off * 2.0), Color(Color(INK), (0.05 + 0.1 * k) * al))
		for sx in [-1.0, 1.0]:
			c.draw_dashed_line(Vector2(cc.x + sx * hw, cc.y - off), Vector2(cc.x + sx * hw, cc.y + off), Color(mag, (0.35 + 0.55 * k) * al * (1.0 if on else 0.4)), 1.0, 4.0)
		for sy in [-1.0, 1.0]:
			var y: float = cc.y + sy * off
			c.draw_line(Vector2(cc.x - hw, y), Vector2(cc.x + hw, y), Color(Color(INK), 0.55 * al), 3.0)
			c.draw_line(Vector2(cc.x - hw, y), Vector2(cc.x + hw, y), Color(mag, 0.75 * al), 1.0)
	else:
		var u: float = t - K.L1_t - travel
		c.draw_line(Vector2(cc.x - hw, cc.y), Vector2(cc.x + hw, cc.y), Color(1, 0.9, 1, al * (1.0 - u / 0.3)), 2.0)
	# 리본 책갈피 (떨어져 꽂힌다)
	var fall: float = 1.0 - pow(1.0 - clampf(t / 0.25, 0.0, 1.0), 3.0)
	var top := Vector2(cc.x + sin(t * 3.0) * 0.6, cc.y - 32.0 - (1.0 - fall) * 46.0)
	var rb := PackedVector2Array([top + Vector2(-4.0, 0), top + Vector2(4.0, 0), top + Vector2(4.0, 34.0), top + Vector2(0, 28.5), top + Vector2(-4.0, 34.0)])
	c.draw_colored_polygon(rb, Color(Color("c8268e"), fall * al))
	c.draw_line(top + Vector2(-1.8, 1), top + Vector2(-1.8, 30.0), Color(Color("ff8ae0"), fall * al), 1.0)
	var rr := rb.duplicate()
	rr.append(rb[0])
	c.draw_polyline(rr, Color(Color(DEEP), 0.9 * fall * al), 1.0, true)
	_mini_heart(c, top + Vector2(0, -2.5), 0.22, Color(1, 0.85, 0.97, fall * al))
	D.dot(c, Rect2(top + Vector2(-1, -3), Vector2(2, 2)), mag, 0.6 * fall * al)

## 바닥 패턴의 검열 띠: 예고 동안 금서가 바깥 끝에서 틈 쪽으로 띠를 칠해 간다(밝은 붓끝, 점선 테, 옅은 섞인 단어),
## 켜지면 두툼하게 내려앉으며 하얗게 번쩍이고 검은 띠(자홍 테 두 줄, 지나가는 반짝임, 섞인 단어)
static func _draw_censor(c, g, bm) -> void:
	var w: float = bm.width
	var L: float = bm.len
	var h: float = w / 2.0
	var k: float = clampf(bm.t / maxf(bm.warn, 0.01), 0.0, 1.0)
	var flip: bool = cos(bm.ang) < -0.5 or sin(bm.ang) < -0.5
	var xf := Transform2D(bm.ang, Vector2(bm.x, bm.y) + D.off)
	c.draw_set_transform_matrix(xf)
	var mag := Color(COL) if bm.t >= bm.warn else Color(INK)
	if bm.t < bm.warn:
		var on: bool = k < 0.7 or sin(bm.t * 20.0) > 0.0
		c.draw_rect(Rect2(0, -h, L, w), Color(Color(DEEP), 0.08 + 0.14 * k))
		c.draw_rect(Rect2(0, -h * 0.8, L * k, h * 1.6), Color(Color(BLACK), 0.6 + 0.25 * k))
		c.draw_line(Vector2(0, -h * 0.8), Vector2(L * k, -h * 0.8), Color(mag, 0.35), 0.5)
		c.draw_line(Vector2(0, h * 0.8), Vector2(L * k, h * 0.8), Color(mag, 0.35), 0.5)
		var o: float = fmod(bm.t * 26.0, 8.0)
		var x := -o
		while x < L:
			var x0: float = maxf(x, 0.0)
			var x1: float = minf(x + 4.0, L)
			if x1 > x0:
				for sy in [-h, h]: c.draw_line(Vector2(x0, sy), Vector2(x1, sy), Color(mag, (0.45 + 0.5 * k) * (1.0 if on else 0.35)), 1.0)
			x += 8.0
		# 칠해 가는 붓끝
		var hx: float = L * k
		c.draw_line(Vector2(hx, -h - 2.0), Vector2(hx, h + 2.0), Color(1, 0.85, 0.97, 0.9), 1.5)
		c.draw_circle(Vector2(hx, -h - 2.0), 1.0, Color(mag))
		_labels(c, xf, L, flip, Color(Color("ffd8f4"), 0.25 + 0.35 * k), _beam_seed(bm))
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		D.dot(c, Rect2(Vector2(bm.x, bm.y) + Vector2.from_angle(bm.ang) * hx - Vector2(1.5, 1.5), Vector2(3, 3)), mag, 0.7)
		return
	var u: float = bm.t - bm.warn
	var fade: float = clampf((bm.warn + bm.life - bm.t) / 0.12, 0.0, 1.0)
	var sw: float = 1.0 + 0.35 * (1.0 - clampf(u / 0.08, 0.0, 1.0))
	_band(c, xf, L, h * sw, fade, u, flip, 1.0 - clampf(u / 0.1, 0.0, 1.0), _beam_seed(bm))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 검열 띠 한 장 (지금 변환의 (0, 0)에서 +x 쪽으로 길이 L, 두께 2h): 검은 띠, 먹지 사선 결, 자홍 테 두 줄, 양끝 꺾쇠,
## 지나가는 반짝임과 반짝 별, 섞인 단어(양옆 작은 하트). u 는 켜진 뒤 초, flash 는 흰 번쩍임, seed 는 띠마다 고정된 수(글자 고르기)
static func _band(c, xf: Transform2D, L: float, h: float, al: float, u: float, flip: bool, flash := 0.0, seed := 0) -> void:
	var mag := Color(COL)
	c.draw_rect(Rect2(0, -h, L, h * 2.0), Color(Color(BLACK), 0.96 * al))
	var x := 3.0
	while x < L - 2.0:
		c.draw_line(Vector2(x, h - 1.0), Vector2(minf(x + h * 1.2, L - 1.0), -h + 1.0), Color(Color("2c1438"), 0.7 * al), 1.0)
		x += 7.0
	for sy in [-1.0, 1.0]:
		c.draw_line(Vector2(0, sy * (h - 0.75)), Vector2(L, sy * (h - 0.75)), Color(mag, al), 1.5)
		c.draw_line(Vector2(0, sy * (h - 2.6)), Vector2(L, sy * (h - 2.6)), Color(mag, 0.35 * al), 0.5)
	for ex in [0.0, L]:
		c.draw_line(Vector2(ex, -h - 1.0), Vector2(ex, h + 1.0), Color(mag, al), 1.5)
	# 지나가는 반짝임
	var sx: float = fmod(u * 150.0, L + 50.0) - 25.0
	if sx > -6.0 and sx < L + 6.0:
		var pts := PackedVector2Array([Vector2(sx, -h + 1.5), Vector2(sx + 5.0, -h + 1.5), Vector2(sx + 1.0, h - 1.5), Vector2(sx - 4.0, h - 1.5)])
		for i in pts.size(): pts[i].x = clampf(pts[i].x, 0.0, L)
		c.draw_colored_polygon(pts, Color(1, 1, 1, 0.28 * al))
	# 반짝 별 (띠 테두리 위)
	for j in 2:
		var ph: float = fmod(u * 1.6 + j * 0.5, 1.0)
		var q := Vector2(L * (0.2 + 0.6 * fmod(j * 0.618 + floorf(u * 1.6 + j * 0.5) * 0.37, 1.0)), -h if j == 0 else h)
		var s: float = sin(ph * PI) * 3.0
		c.draw_line(q - Vector2(s, 0), q + Vector2(s, 0), Color(1, 0.92, 1, al), 1.0)
		c.draw_line(q - Vector2(0, s), q + Vector2(0, s), Color(1, 0.92, 1, al), 1.0)
	_labels(c, xf, L, flip, Color(Color("ffd8f4"), al), seed)
	if flash > 0.0: c.draw_rect(Rect2(0, -h - 1.0, L, h * 2.0 + 2.0), Color(1, 1, 1, 0.85 * flash))
	var gc := Color(mag.r * 0.3 * al, mag.g * 0.3 * al, mag.b * 0.3 * al)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform_matrix(xf)
		c2.draw_rect(Rect2(0, -h, L, h * 2.0), gc, false, 4.0)
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))

## 띠 위의 글자 (70 마다 하나, 짧은 띠는 가운데 하나): 노골적인 영단어를 섞은 것. flip 이면 글자를 뒤집어 늘 바로 읽히게.
## 글자는 seed(띠마다 고정: 위치·이름에서 나온 수)로만 고르므로 프레임마다 바뀌지 않고 코옵 두 화면에서 같다
static func _labels(c, xf: Transform2D, L: float, flip: bool, col: Color, seed := 0) -> void:
	var sz := 10
	var n: int = maxi(1, int(L / 70.0))
	for i in n:
		var txt: String = _censor_text(seed + i * 7919, L / n - 4.0, sz)
		if txt == "": continue
		var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var x: float = L * (i + 0.5) / n
		c.draw_set_transform_matrix(xf * Transform2D(PI if flip else 0.0, Vector2(x, 0)))
		c.draw_string(FONT, Vector2(-tw / 2.0, 3.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		if L / n >= tw + 18.0:
			for sx in [-1.0, 1.0]: _mini_heart(c, Vector2(sx * (tw / 2.0 + 4.5), 0.0), 0.17, Color(Color(COL), col.a))
	c.draw_set_transform_matrix(xf)

## 바닥 검열 띠(광선)의 글자 seed: 위치·방향에서 (호스트·게스트가 같은 값)
static func _beam_seed(bm) -> int:
	return int(roundf(bm.x * 4.0)) * 73856093 ^ int(roundf(bm.y * 4.0)) * 19349663 ^ int(roundf(bm.ang * 100.0)) * 83492791

## 그리기 전용 섞기 수 (g.rng 를 쓰지 않는다: 그리기가 게임 무작위를 건드리면 안 되고, 같은 seed 면 같은 결과여야 한다)
static func _mix(h: int) -> int:
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = (h ^ (h >> 16)) * 0x45d9f3b
	return (h ^ (h >> 16)) & 0x7fffffff

## 단어의 글자 순서를 섞는다. 섞은 것이 원래 단어와 같으면 한 칸 돌린다
static func _anagram(w: String, h: int) -> String:
	var ch := PackedStringArray()
	for i in w.length(): ch.append(w[i])
	for i in range(ch.size() - 1, 0, -1):
		h = _mix(h + i)
		var j: int = h % (i + 1)
		var t: String = ch[i]
		ch[i] = ch[j]
		ch[j] = t
	var s := "".join(ch)
	if s == w: s = w.substr(1) + w[0]
	return s

## 띠 글자 하나: 섞은 단어 하나, 자리가 넉넉하면 가끔 둘. 폭 maxw 에 맞는 것을 고른다(못 찾으면 빈 글)
static func _censor_text(h: int, maxw: float, sz: int) -> String:
	for k in 8:
		h = _mix(h + k * 977)
		var a: String = _anagram(WORDS[h % WORDS.size()], h)
		if (h >> 9) % 3 == 0:
			var h2: int = _mix(h ^ 0x5bd1e995)
			var two: String = a + " " + _anagram(WORDS[h2 % WORDS.size()], h2)
			if FONT.get_string_size(two, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= maxw: return two
		if FONT.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= maxw: return a
	return ""

## 작은 하트 (가운데 p, 크기 s)
static func _mini_heart(c, p: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(p + _heart_pt(float(i) / 16.0 * TAU - PI, s))
	c.draw_colored_polygon(pts, col)

## 웅덩이 거품: 흐린 방울 무리 자리에서 거품이 부풀어 오른다
static func _draw_bubbles(c, g) -> void:
	var seen := {}
	for b in g.bul:
		if b.dead or not b.tag.begins_with("Ab") or b.t >= b.ghost or seen.has(b.tag): continue
		seen[b.tag] = true
		var k: float = clampf(b.t / maxf(b.ghost, 0.01), 0.0, 1.0)
		var q := Vector2(b.x, b.y)
		var r: float = 1.5 + 4.5 * k
		var col := Color(INK) if String(b.b.tex.resource_path).contains("violet") else Color(COL)
		c.draw_circle(q, r, Color(Color(DEEP), 0.6))
		D.ring(c, q, r, col, 0.4 + 0.5 * k, 0.0, TAU, 1.0)
		c.draw_circle(q + Vector2(-r * 0.4, -r * 0.4), maxf(0.6, r * 0.22), Color(1, 1, 1, 0.8))

## 책장에 쓰인 글자: 같은 낱말의 이웃 글자를 잇는 붓 획(책장 위에 있는 동안), 지금 쓰는 글자에 깃펜
static func _draw_writing(c, g) -> void:
	var groups := {}
	for b in g.bul:
		if b.dead or not b.tag.begins_with("Ap"): continue
		if not groups.has(b.tag): groups[b.tag] = []
		groups[b.tag].append(b)
	var mag := Color(COL)
	for tag in groups:
		var arr: Array = groups[tag]
		var newest = null
		for i in arr.size():
			var a = arr[i]
			if a.halt <= 0.0 and a.sp > 0.0: continue
			if newest == null or a.t < newest.t: newest = a
			if i + 1 >= arr.size(): continue
			var b2 = arr[i + 1]
			if b2.halt <= 0.0 and b2.sp > 0.0: continue
			var d: float = Vector2(b2.x - a.x, b2.y - a.y).length()
			if d > K.wr_step * 1.3 or absf(b2.y - a.y) > 4.0: continue
			var p0 := Vector2(a.x + 3.0, a.y + 3.0)
			var p1 := Vector2(b2.x - 3.0, b2.y + 3.0)
			var m: Vector2 = (p0 + p1) / 2.0 + Vector2(0, 1.5)
			c.draw_polyline(PackedVector2Array([p0, m, p1]), Color(mag, 0.45), 0.7, true)
		# 책장 위의 글자는 갓 쓴 잉크처럼 또렷하게 (흐린 탄 그림 아래에 깐다. 판정은 흩어지기 직전부터). 막 쓴 글자는 하얗게 반짝
		for a in arr:
			if a.t >= a.ghost: continue
			var tx: Texture2D = a.b.tex
			var fresh: float = clampf(1.0 - a.t / 0.15, 0.0, 1.0)
			c.draw_texture(tx, Vector2(roundf(a.x) - tx.get_width() / 2.0, roundf(a.y) - tx.get_height() / 2.0), Color(1.0 + fresh, 1.0 + fresh, 1.0 + fresh, 0.7))
		if newest != null and newest.t < 0.22: _quill(c, g, Vector2(newest.x + 2.0, newest.y + 2.0))

## 깃펜: 끝이 tip 에 닿은 먹빛 깃털 펜 (자홍 테, 흰 깃대), 펜 끝에 잉크 반짝임
static func _quill(c, g, tip: Vector2) -> void:
	var a: float = -1.0 + sin(g.time * 28.0) * 0.07
	var d := Vector2.from_angle(a)
	var n: Vector2 = d.orthogonal()
	var L := 24.0
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for j in 9:
		var s: float = float(j) / 8.0
		var q: Vector2 = tip + d * (5.0 + s * L)
		var wv: float = pow(sin(s * PI), 0.7)
		left.append(q + n * wv * 5.0)
		right.append(q - n * wv * 3.0)
	right.reverse()
	var poly := left + right
	c.draw_colored_polygon(poly, Color(Color("2a1040"), 0.95))
	var rim := poly.duplicate()
	rim.append(poly[0])
	c.draw_polyline(rim, Color(Color(COL), 0.9), 1.0, true)
	for j in 4:
		var q: Vector2 = tip + d * (10.0 + j * 4.5)
		c.draw_line(q, q + n * 3.5 + d * 2.0, Color(Color(INK), 0.8), 0.6, true)
	c.draw_line(tip, tip + d * (L + 6.0), Color(Color("f0e0ff"), 0.95), 0.8, true)
	c.draw_line(tip, tip + d * 5.0, Color(Color(DEEP)), 1.6, true)
	D.dot(c, Rect2(tip - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), Color(COL), 0.7)

## 검열 띠 조각 무리("Ac…" 책장의 검열, "Aq…" 귓속말): 조각을 이어 길이에 맞는 띠 하나로 그린다. 흐린 동안은 옅게,
## 막 생긴 0.12초 동안은 왼쪽에서 휙 덮이며 하얗게 번쩍인다. 조각이 지워져 끊기면 끊긴 대로
static func _draw_bars(c, g) -> void:
	var groups := {}
	for b in g.bul:
		if b.dead or not (b.tag.begins_with("Ac") or b.tag.begins_with("Aq")): continue
		if not groups.has(b.tag): groups[b.tag] = []
		groups[b.tag].append(b)
	for tag in groups:
		var arr: Array = groups[tag]
		arr.sort_custom(func(p, q): return p.x < q.x)
		var runs: Array = [[arr[0]]]
		for i in range(1, arr.size()):
			if arr[i].x - arr[i - 1].x > K.wr_tile * 1.6: runs.append([])
			runs[-1].append(arr[i])
		var b0 = arr[0]
		var ghost: bool = b0.t < b0.ghost
		var al: float = (0.55 + 0.3 * clampf(b0.t / maxf(b0.ghost, 0.01), 0.0, 1.0)) if ghost else 1.0
		var slap: float = clampf(b0.t / 0.12, 0.0, 1.0)
		for run in runs:
			var x0: float = run[0].x - 4.0
			var x1: float = run[-1].x + 4.0
			var y: float = 0.0
			for b in run: y += b.y
			y /= run.size()
			var L: float = (x1 - x0) * (1.0 - pow(1.0 - slap, 3.0))
			if L < 1.0: continue
			var xf := Transform2D(0.0, Vector2(x0, roundf(y)) + D.off)
			c.draw_set_transform_matrix(xf)
			_band(c, xf, L, 6.5, al, b0.t, false, 1.0 - slap, tag.hash() ^ (int(x0) * 7919))
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 하트 낙인: 흐린 동안(그려지는 중) 하트 탄을 차례로 잇는 자홍 선. 맨 위 오목한 곳은 잇지 않는다(빠져나갈 틈)
static func _draw_hearts(c, g) -> void:
	var groups := {}
	for b in g.bul:
		if b.dead or not b.tag.begins_with("Ah") or b.t >= b.ghost: continue
		if not groups.has(b.tag): groups[b.tag] = []
		groups[b.tag].append(b)
	for tag in groups:
		var parts: PackedStringArray = tag.substr(2).split("_")
		if parts.size() < 3: continue
		var cc := Vector2(float(parts[1]), float(parts[2]))
		var arr: Array = groups[tag]
		# 맨 위(오목한 곳, -π/2)에서 시계 방향 각도로 줄 세운다: 틈이 배열의 처음과 끝 사이에 온다
		# (거꾸로 선 하트는 틈이 맨 아래라 거기서부터)
		var a0: float = PI / 2.0 if parts.size() < 4 else -PI / 2.0
		arr.sort_custom(func(a, b2): return fposmod(atan2(a.y - cc.y, a.x - cc.x) + a0, TAU) < fposmod(atan2(b2.y - cc.y, b2.x - cc.x) + a0, TAU))
		var k: float = clampf(arr[0].t / maxf(arr[0].ghost, 0.01), 0.0, 1.0)
		var col := Color(Color(COL), 0.35 + 0.45 * k)
		for i in arr.size() - 1:
			c.draw_line(Vector2(arr[i].x, arr[i].y), Vector2(arr[i + 1].x, arr[i + 1].y), col, 1.0)
		# 가운데 낙인 점: 다 그려질 때가 가까울수록 빨리 깜빡인다
		if sin(g.time * (8.0 + 30.0 * k)) > 0.0: D.ring(c, cc, 3.0 + 2.0 * k, Color(COL), 0.8, 0.0, TAU, 1.0)

var boss := {
	"id": "asmo", "name": "아스모", "title": "금서의 악마", "color": COL, "music": "boss-asmo",
	# 페이즈별 체력: 같은 세계의 아스트레아와 같다 (임시값)
	"phase_t": [20, 26, 28], "r": 15.0, "score": 5000, "rim": "8a5ad8",
	"phase_names": ["번식하는 잉크", "사상 전파", "매혹과 낙인"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 책갈피, 3구역 + 귓속말
	"layers": [func(g, e): asmo_l1(g, e), func(g, e): asmo_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
}
