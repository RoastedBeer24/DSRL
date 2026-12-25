# 히든 구역: 높은 서가의 하늘. 히든 보스 오만의 악마 시페르비아.
# 마왕이 낳은 원초의 일곱 악마 가운데 '오만'. 아스모(색욕)의 언니다. 다른 히든 보스와 달리 균열에 침식된 갈래가 아니라 차원-42 의 존재다 (docs/STORY.md 7.4).
# 동생이 쓰러졌다는 것, 근원의 틈이 한 번 닫혔다는 것을 듣고 직접 손댈 가치가 있는지 보러 왔다. '무서운 녀석'(아스트레아)이 지키는 도서관 하늘에는 내려앉지 않는다.
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open): 아스모와 니힐을 각각 한 번 이상 쓰러뜨렸고, 이번 판에 별의 도서관을 지나오지 않았을 때.
# 패턴은 '오만'. 그림말은 하나다: **움직이기 귀찮다. 손짓 하나로 큰일이 난다.**
#   보스는 거의 움직이지 않고(제자리에서 숨 쉬듯 조금 흔들릴 뿐), 위에서 내려다보며 손바닥·손가락·왕좌로 일을 시킨다.
# 1 내려다보기: 거대한 손바닥 그림자가 아래쪽 세 칸 가운데 두 칸을 덮었다가 짓누른다(남는 칸은 기체가 선 칸의 옆) + 위에서 내려오는 무게 줄(흔들리는 틈) + 내려다보는 눈길
# 2 손가락 하나: 가볍게 튕긴 작은 이슬이 멈춰 서서 커지고(조여 드는 테가 터질 때를 보여 준다) 고리로 터진다 + 갈라지는 별 + 성긴 무게 줄 + 눈길
# 3 왕좌: 보이지 않는 왕좌에 앉아 기체를 천천히 끌어당긴다(deny "pull") + 끌어당기는 동안 왕좌 둘레에 금빛 기둥이 서 있다가 퍼지고 팔걸이에서 쌀알 + 틈이 오가는 왕관 고리
# 4 오만: 양팔을 펼치고 티아라·뿔이 빛난다. 티아라의 광휘(세 줄기 광선) + 손바닥·손가락·끌어당김을 섞는다
# 바닥: 천상천하(가슴의 보석에서 맞도는 두 겹 별 나선 + 손바닥)
# 모든 공격은 먼저 보인다(손바닥 그림자, 조여 드는 테, 멈춰 커지는 이슬, 끌어당김의 고리, 광선 예고).
# 색은 은백·남색·하늘빛 파랑·금. 수치는 모두 임시값.
# 그림: 손바닥(siferbia-hand)과 보이지 않는 왕좌(siferbia-throne)는 PixelLab 도트(assets/bosses). 이펙트는 전용 pixelfx(sif-*: fx/dsrl)와 공용(efx-*). 구역·광선 그림은 "x-" 모양 광선을 보고 그리므로 게스트도 같은 그림을 그린다 (ARCHITECTURE '코옵').
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

var id := "high_shelf"
var name := "높은 서가의 하늘"
var final := true
# 히든 세계: after 보스들을 각각 한 번 이상 쓰러뜨렸고, 이번 판에 sway 세계를 지나오지 않았으면 갈림길에 나온다 (코옵은 조건 없이)
var hidden := {"after": ["asmo", "nihil"], "sway": "library"}
var music := "boss-siferbia"   # 웨이브 없이 바로 보스라 처음부터 보스 곡 (곡 파일이 없으면 조용히 넘어간다)
var bg := ["05081a", "0c1534", "1c2a5a", "e8c060"]
var enemies := {}
# 갈림길 카드 글 (아직 만나지 않았으면 hint, 만난 뒤에는 hint_known). orbs: 틈 둘레를 도는 두 빛의 색
var fork := {"name": "높은 서가의 하늘", "col": "8fb8ff", "orbs": ["eef2ff", "4a78ff"],
	"hint": "지나오지 않은 도서관의 하늘이 비어 있다. 사서가 없는 꼭대기 서가에서 누가 내려다본다.",
	"hint_known": "꼭대기 서가에 은빛 머리의 악마가 앉아 있다. 내려올 생각은 없다. 올라오라는 듯이."}

const SIL := "eef2ff"     # 은백 (머리·손바닥)
const NAVY := "2a3a8a"    # 남색 (뿔·망토 안감)
const SKY := "6ab8ff"     # 하늘빛 파랑 (보석·꼬리, 보스 색)
const GOLD := "e8c060"    # 금 (소매 문양·왕좌)

const K := {
	# 자리: 가운데 위에서 거의 움직이지 않는다 (숨 쉬듯 bob 만큼)
	"y": 100.0, "bob": 3.0, "sway": 6.0,
	# 손바닥: pm_iv 초마다 아래쪽(pm_top 아래)을 세 칸으로 나눠, 두 칸을 손바닥 그림자가 pm_warn 초 덮은 뒤 pm_life 초 짓누른다.
	#    남는 칸은 기체가 선 칸의 바로 옆(지난번과 다르게). 짓누른 칸 바닥에서 여진 pm_n 발이 위로 튄다(pm_sp)
	"pm_first": 2.2, "pm_iv": 4.8, "pm_warn": 1.45, "pm_life": 0.3, "pm_top": 132.0, "pm_n": 4, "pm_sp": 44.0,
	# 무게 줄: wt_iv 초마다 위에서 무게 wt_n 개의 줄이 내려온다(점점 빨라진다). 틈(폭 wt_gap)은 좌우로 천천히 흔들린다(wt_wob)
	"wt_iv": 1.9, "wt_n": 12, "wt_gap": 52.0, "wt_sp": 32.0, "wt_acc": 0.5, "wt_max": 84.0, "wt_wob": 80.0,
	#    손바닥과 겹칠 때(1페이즈): 줄이 기체 높이를 지나고 pm_beat 초 넘게 떨어진 때에 손바닥이 떨어지게 기다렸다가 내리고, 빈 칸은 다음 줄의 틈과 가까운 쪽.
	#    wt_y0·wt_t0 은 줄이 최고 속도에 닿는 높이와 그때까지의 시간
	"pm_beat": 0.75, "wt_y0": 96.0, "wt_t0": 1.93,
	# 눈길: 눈에서 기체 쪽으로 쌀알 gz_n 발 부채
	"gz_iv": 2.9, "gz_first": 1.4, "gz_n": 5, "gz_spread": 0.55, "gz_sp": 100.0,
	# 손가락 하나: 튕긴 이슬이 느려지며 멈추고(fl_acc), fl_grow 초에 커다란 구슬이 되어 fl_burst 초에 고리 fl_n 발로 터진다(fl_bsp)
	"fl_iv": 1.5, "fl_first": 1.0, "fl_sp": 170.0, "fl_acc": -1.3, "fl_grow": 0.8, "fl_burst": 1.65, "fl_n": 14, "fl_bsp": 60.0, "fl_aim": 0.45,
	# 갈라지는 별: 별 셋을 부채로 튕기고, st_split 초 뒤 저마다 쌀알 st_n 발로 갈라진다
	"st_iv": 2.8, "st_first": 2.4, "st_sp": 118.0, "st_split": 0.62, "st_n": 4, "st_spread": 0.9, "st_ssp": 90.0,
	# 왕좌: pl_iv 초마다 pl_warn 초 예고 뒤 pl_life 초 동안 화면 전체에서 왕좌 쪽으로 초당 pl_push 만큼 끌어당긴다
	"pl_first": 1.2, "pl_iv": 7.2, "pl_warn": 1.1, "pl_life": 3.8, "pl_push": 38.0,
	#    금빛 기둥: 끌어당기기 시작하면 왕좌에서 pi_n 개가 튀어나가 pi_halt 초 만에(반지름 약 pi_sp × pi_halt) 멈춰 서고, 끝나면 바깥으로 퍼진다(pi_out)
	"pi_n": 14, "pi_sp": 150.0, "pi_halt": 0.36, "pi_out": 56.0,
	#    왕관 고리: cr_n 발 고리에서 cr_gap 발을 비운다. 틈은 기체 쪽에서 고리마다 cr_turn 씩 비껴 오간다
	"cr_iv": 0.95, "cr_n": 28, "cr_gap": 5, "cr_sp": 58.0, "cr_turn": 0.55,
	#    팔걸이의 손짓: 끌어당기는 동안 ar_iv 초마다 두 팔걸이에서 기체 쪽으로 쌀알 한 쌍
	"ar_iv": 0.38, "ar_sp": 96.0,
	# 티아라의 광휘: 티아라에서 기체 쪽과 그 양옆(ry_off)으로 광선 셋
	"ry_iv": 3.8, "ry_first": 2.0, "ry_warn": 1.1, "ry_life": 0.4, "ry_w": 9.0, "ry_off": 0.34,
	# 바닥(체력 12% 아래): 천상천하. 가슴의 보석에서 lo_arms 갈래 두 겹 나선이 맞돌고 lo_flip 초마다 도는 방향이 바뀐다 + lo_pm 초마다 손바닥
	"lo_iv": 0.21, "lo_rot": 0.24, "lo_arms": 4, "lo_sp": 66.0, "lo_flip": 3.2, "lo_pm": 4.4, "lo_pm_first": 2.0,
}

## PixelLab 그림 (2배 밀도. 처음 쓸 때 읽는다)
static var _tx := {}
static func _tex(n: String) -> Texture2D:
	if not _tx.has(n):
		var f := "res://assets/bosses/siferbia-%s.png" % n
		_tx[n] = load(f) if ResourceLoader.exists(f) else null
	return _tx[n]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

## 몸의 자리들 (시트 칸 256×256, 2배 밀도 → 화면 128×128 기준)
static func eyes(e) -> Vector2:
	return Vector2(e.x, e.y - 20.0)

static func tiara(e) -> Vector2:
	return Vector2(e.x, e.y - 25.0)

static func finger(e) -> Vector2:   # 튕기는 오른손 끝
	return Vector2(e.x + 19.0, e.y + 1.0)

static func gem(e) -> Vector2:      # 가슴의 파란 보석
	return Vector2(e.x, e.y - 8.0)

static func throne(e) -> Vector2:   # 보이지 않는 왕좌의 자리 (발치)
	return Vector2(e.x, e.y + 14.0)

## 거의 움직이지 않는다: 가운데 위에서 숨 쉬듯 조금
static func sit(g, e) -> void:
	e.v.pos = Vector2(g.W / 2 + sin(e.t * 0.35) * K.sway, K.y + sin(e.t * 0.9) * K.bob)
	e.v.move_k = 2.0

# ══ 내려다보기
## 손바닥: 아래쪽 세 칸 가운데 두 칸을 짓누른다. 남는 칸은 기체가 선 칸의 바로 옆
static func palm(g, e) -> void:
	g.boss_attack(e)
	var cw: float = g.W / 3.0
	var tp = g.target_for(e.x, e.y)
	var pc: int = clampi(int(tp.x / cw), 0, 2)
	var opts: Array = []
	for d in [-1, 1]:
		if pc + d >= 0 and pc + d < 3 and pc + d != int(e.v.get("pmg", -1)): opts.append(pc + d)
	if opts.is_empty(): opts.append(pc + 1 if pc + 1 < 3 else pc - 1)
	var gap: int = opts[g.rng.randi() % opts.size()]
	if e.phase == 0 and e.def.id == "siferbia" and opts.size() > 1:   # 무게 줄과 함께 나올 때: 짓누른 바로 다음 줄의 틈과 가까운 칸
		var gx: float = gap_x(g, e.pt + K.pm_warn + K.wt_iv / 2.0 - K.wt_t0 - (tp.y - K.wt_y0) / K.wt_max)
		if absf((opts[1 - opts.find(gap)] + 0.5) * cw - gx) < absf((gap + 0.5) * cw - gx): gap = opts[1 - opts.find(gap)]
	e.v.pmg = gap
	# 누르는 칸: 붙어 있으면 한 손바닥, 떨어져 있으면(가운데가 빔) 두 손바닥
	var spans: Array = [[0, 1]] if gap == 2 else ([[1, 2]] if gap == 0 else [[0, 0], [2, 2]])
	var top: float = K.pm_top
	for s in spans:
		var x0: float = s[0] * cw
		var w: float = (s[1] - s[0] + 1) * cw
		g.beam(x0 + w / 2.0, top, P.DOWN, {"warn": K.pm_warn, "life": K.pm_life, "width": w, "len": g.H - top + 8.0, "color": SKY, "style": "x-palm", "noflash": true})
	g.sfx("warn", 0.2, 0.35, true)
	P.later(g, e, K.pm_warn, func(g2, e2):
		g2.sfx("boom", 0.2, 0.45, true)
		g2.efx("efx-flash-blue", 0.0, 0.0, {"follow": e2.id, "sc": 0.8})
		for s in spans:
			var w2: float = (s[1] - s[0] + 1) * cw
			g2.efx("sif-slam", s[0] * cw + w2 / 2.0, g2.H - 4.0, {"sc": w2 / 92.0, "under": true})
		# 여진: 짓누른 칸 바닥에서 위로 튄다 (틈 쪽으로는 가지 않는다)
		for s in spans:
			var x0: float = s[0] * cw + 10.0
			var w: float = (s[1] - s[0] + 1) * cw - 20.0
			var n: int = K.pm_n * (s[1] - s[0] + 1)
			for i in n:
				var x: float = x0 + w * (i + 0.5) / n
				g2.shoot(x, g2.H - 6.0, -PI / 2.0 + g2.rng.randf_range(-0.12, 0.12), K.pm_sp, "dew:silver", {"ghost": 0.25}))

## 손바닥이 떨어질 때 무게 줄이 기체 높이를 지나고 있지 않은가 (줄의 틈과 빈 칸을 한꺼번에 찾게 되는 일이 없게)
static func beat_ok(g, e) -> bool:
	var tp = g.target_for(e.x, e.y)
	var at: float = K.pm_warn + K.pm_life / 2.0
	for b in g.bul:
		if not b.dead and b.tag == "wtrow" and b.y > K.wt_y0 and absf((tp.y - b.y) / K.wt_max - at) < K.pm_beat: return false
	return true

## t 초에 나온 무게 줄의 틈 자리
static func gap_x(g, t: float) -> float:
	return g.W / 2.0 + sin(t * 0.45) * K.wt_wob

## 무게 줄: 위에서 내려오며 점점 빨라진다. 틈은 좌우로 천천히 흔들린다
static func weights(g, e) -> void:
	var gx: float = gap_x(g, e.pt)
	e.v.wk = int(e.v.get("wk", 0)) + 1
	var kind: String = "weight:gold" if e.v.wk % 2 else "slab:blue"
	P.row_gap(g, -8.0, P.DOWN, K.wt_sp, K.wt_n, gx, K.wt_gap, kind, {"acc": K.wt_acc, "max": K.wt_max, "tag": "wtrow"})

## 눈길: 내려다보는 눈에서 기체 쪽으로 부채
static func gaze(g, e) -> void:
	var o: Vector2 = eyes(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = (Vector2(tp.x, tp.y) - o).angle()
	for i in K.gz_n:
		g.shoot(o.x, o.y, a + (float(i) / (K.gz_n - 1) - 0.5) * K.gz_spread, K.gz_sp, "rice:blue")

# ══ 손가락 하나
## 튕긴 이슬: 기체 쪽(조금 비껴)으로 날아가 멈추고, 커다란 구슬이 되었다가 고리로 터진다.
## 탄마다 이름(flk번호)을 붙여 그 탄만 둔갑시킨다. 조여 드는 테는 그리기가 이름을 보고 그린다(게스트도)
static func flick(g, e, off := 0.0) -> void:
	g.boss_attack(e)
	var o: Vector2 = finger(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = (Vector2(tp.x, tp.y) - o).angle() + off + g.rng.randf_range(-K.fl_aim, K.fl_aim) * 0.5
	e.v.fn = int(e.v.get("fn", 0)) + 1
	var tag: String = "flk%d" % e.v.fn
	g.shoot(o.x, o.y, a, K.fl_sp, "dew:silver", {"acc": K.fl_acc, "max": 4.0, "tag": tag})
	g.efx("sif-flick", o.x, o.y, {"sc": 1.0})
	g.sfx("tick", 0.08, 0.4, true)
	P.later(g, e, K.fl_grow, func(g2, _e2):
		g2.morph(tag, {"kind": "big:blue", "sp": 3.0}))
	P.later(g, e, K.fl_burst, func(g2, _e2):
		g2.sfx("pop", 0.08, 0.45, true)
		for b in g2.bul:
			if not b.dead and b.tag == tag: g2.efx("sif-bloom", b.x, b.y, {"sc": 0.9})
		g2.morph(tag, {"split": K.fl_n, "spread": TAU * (K.fl_n - 1) / K.fl_n, "kind": "crystal:blue", "sp": K.fl_bsp, "ntag": ""}))

## 갈라지는 별: 셋을 부채로 튕기고, 잠시 뒤 쌀알로 갈라진다
static func stars(g, e) -> void:
	g.boss_attack(e)
	var o: Vector2 = finger(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = (Vector2(tp.x, tp.y) - o).angle()
	e.v.sn = int(e.v.get("sn", 0)) + 1
	var tag: String = "sst%d" % e.v.sn
	for i in 3:
		g.shoot(o.x, o.y, a + (i - 1) * 0.42, K.st_sp, "star:gold", {"tag": tag})
	P.later(g, e, K.st_split, func(g2, _e2):
		for b in g2.bul:
			if not b.dead and b.tag == tag: g2.efx("sif-twinkle", b.x, b.y)
		g2.morph(tag, {"split": K.st_n, "spread": K.st_spread, "kind": "rice:gold", "sp": K.st_ssp, "ntag": ""}))

# ══ 왕좌
## 끌어당김: 예고 뒤 화면 전체에서 왕좌 쪽으로 끈다. 끌기 시작하면 왕좌 둘레에 금빛 기둥이 서고, 끝나면 퍼진다
static func pull(g, e, push: float, pillars := true) -> void:
	g.boss_attack(e)
	var h: Vector2 = throne(e)
	g.beam(-10.0, g.H / 2.0, 0.0, {"warn": K.pl_warn, "life": K.pl_life, "width": g.H + 20.0, "len": g.W + 20.0, "color": GOLD,
		"style": "x-pull", "noflash": true, "deny": "pull", "push": push, "to": h})
	g.sfx("warn", 0.2, 0.35, true)
	if not pillars: return
	e.v.pn = int(e.v.get("pn", 0)) + 1
	var tag: String = "pil%d" % e.v.pn
	P.later(g, e, K.pl_warn, func(g2, e2):
		g2.efx("sif-vortex", h.x - e2.x, h.y - e2.y, {"follow": e2.id, "sc": 1.1, "a": 0.85, "under": true, "dur": K.pl_life})
		g2.sfx("dash", 0.2, 0.4, true)
		var off: float = g2.rng.randf() * TAU
		for i in K.pi_n:
			var th: float = off + TAU * i / K.pi_n
			g2.shoot(h.x, h.y, th, K.pi_sp, "big:gold", {"halt": K.pi_halt, "hold": 99.0, "tag": tag}))
	P.later(g, e, K.pl_warn + K.pl_life, func(g2, _e2):
		g2.morph(tag, {"sp": K.pi_out, "ntag": ""}))

## 팔걸이의 손짓: 끌어당기는 동안(pull 광선이 켜져 있을 때) 두 팔걸이에서 기체 쪽으로
static func armrests(g, e) -> void:
	var on := false
	for b in g.beams:
		if not b.dead and b.style == "x-pull" and b.t >= b.warn: on = true
	if not on or not P.tick(g, e, "ar", K.ar_iv): return
	for sd in [-1.0, 1.0]:
		var o := Vector2(e.x + sd * 18.0, e.y + 1.0)   # 왕좌 그림의 팔걸이 끝
		var tp = g.target_for(o.x, o.y)
		g.shoot(o.x, o.y, (Vector2(tp.x, tp.y) - o).angle(), K.ar_sp, "rice:gold")

## 왕관 고리: 왕좌에서 퍼지는 고리. 몇 발을 비운 틈이 기체 쪽 둘레를 오간다
static func crown(g, e) -> void:
	var h: Vector2 = throne(e)
	var tp = g.target_for(h.x, h.y)
	var a: float = (Vector2(tp.x, tp.y) - h).angle()
	e.v.ck = int(e.v.get("ck", 0)) + 1
	# 틈은 기체 쪽에서 시작해 고리마다 cr_turn 씩 돈다 (틈을 찾아 옮겨 가야 한다)
	var off: float = a + float(e.v.ck % 5 - 2) * K.cr_turn
	var kind: String = "glyph:gold" if e.v.ck % 2 else "orb:blue"
	g.efx("sif-crown", h.x - e.x, h.y - e.y, {"follow": e.id})
	for i in K.cr_n:
		var th: float = off + TAU * i / K.cr_n
		var k: int = posmod(i + K.cr_gap / 2, K.cr_n)
		if k < K.cr_gap: continue   # 기체 쪽 틈
		g.shoot(h.x, h.y, th, K.cr_sp, kind, {"ghost": 0.1})

# ══ 오만
## 티아라의 광휘: 티아라에서 기체 쪽과 그 양옆으로 광선 셋
static func rays(g, e) -> void:
	g.boss_attack(e)
	var o: Vector2 = tiara(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = (Vector2(tp.x, tp.y) - o).angle()
	for d in [-1.0, 0.0, 1.0]:
		g.beam(o.x, o.y, a + d * K.ry_off, {"warn": K.ry_warn, "life": K.ry_life, "width": K.ry_w, "len": 640.0, "color": SKY})
	g.efx("sif-tiara", 0.0, -25.0, {"follow": e.id, "sp": 1.1 / K.ry_warn})
	g.sfx("warn", 0.2, 0.3, true)

# ══ 천상천하
## 바닥: 가슴의 보석에서 맞도는 두 겹 별 나선 + 손바닥
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	sit(g, e)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		g.efx("efx-flash-blue", 0.0, 0.0, {"follow": e.id, "sc": 2.0})
		g.efx("efx-fantasy-star-burst-blue", 0.0, -8.0, {"follow": e.id, "sc": 1.6})
		g.efx("sif-seal", 0.0, -8.0, {"follow": e.id, "sc": 1.1, "a": 0.75, "under": true, "dur": 600.0})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["pm"] = K.lo_pm_first
	var cyc: float = K.lo_flip
	var n: int = int(e.pt / cyc)
	if P.tick(g, e, "lo", K.lo_iv):
		var dir: float = 1.0 if n % 2 == 0 else -1.0
		e.v.la = float(e.v.get("la", 0.0)) + K.lo_rot * dir
		var o: Vector2 = gem(e)
		for i in K.lo_arms:
			var th: float = e.v.la + TAU * i / K.lo_arms
			var th2: float = -e.v.la + TAU * (i + 0.5) / K.lo_arms
			if sin(th) > -0.3: g.shoot(o.x, o.y, th, K.lo_sp, "star:gold")
			if sin(th2) > -0.3: g.shoot(o.x, o.y, th2, K.lo_sp * 0.85, "crystal:blue")
	if P.tick(g, e, "pm", K.lo_pm): palm(g, e)
	return true

var boss := {
	"id": "siferbia", "name": "시페르비아", "title": "오만의 악마", "color": SKY, "music": "boss-siferbia",
	"music_phase": {2: "boss-siferbia-2"},   # 왕좌부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐·다른 히든 보스와 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000,
	"phase_names": ["내려다보기", "손가락 하나", "왕좌", "오만"],
	"phases": [
		# 1) 내려다보기: 손바닥 + 무게 줄 + 눈길
		func(g, e):
			P.run_later(g, e)
			sit(g, e)
			if not e.cd.has("pm"): e.cd["pm"] = K.pm_first
			if P.tick(g, e, "pm", K.pm_iv): e.v.pmw = true
			if e.v.get("pmw", false) and beat_ok(g, e):
				e.v.pmw = false
				palm(g, e)
			if P.tick(g, e, "wt", K.wt_iv): weights(g, e)
			if not e.cd.has("gz"): e.cd["gz"] = K.gz_first
			if P.tick(g, e, "gz", K.gz_iv): gaze(g, e),
		# 2) 손가락 하나: 튕긴 이슬이 커져 터진다 + 갈라지는 별 + 성긴 무게 줄 + 눈길
		func(g, e):
			P.run_later(g, e)
			sit(g, e)
			if not e.cd.has("fl"): e.cd["fl"] = K.fl_first
			if P.tick(g, e, "fl", K.fl_iv):
				e.v.fk = int(e.v.get("fk", 0)) + 1
				flick(g, e, 0.0)
				if e.v.fk % 2 == 0: P.later(g, e, 0.25, func(g2, e2): flick(g2, e2, 0.6 if g2.rng.randf() < 0.5 else -0.6))
			if not e.cd.has("st"): e.cd["st"] = K.st_first
			if P.tick(g, e, "st", K.st_iv): stars(g, e)
			if not e.cd.has("wt"): e.cd["wt"] = 2.0
			if P.tick(g, e, "wt", K.wt_iv * 1.7): weights(g, e)
			if not e.cd.has("gz"): e.cd["gz"] = K.gz_first + 1.0
			if P.tick(g, e, "gz", K.gz_iv * 1.3): gaze(g, e),
		# 3) 왕좌: 끌어당김과 금빛 기둥 + 왕관 고리
		func(g, e):
			P.run_later(g, e)
			sit(g, e)
			if not e.cd.has("pl"): e.cd["pl"] = K.pl_first
			if P.tick(g, e, "pl", K.pl_iv): pull(g, e, K.pl_push)
			armrests(g, e)
			if not e.cd.has("cr"): e.cd["cr"] = 0.6
			if P.tick(g, e, "cr", K.cr_iv): crown(g, e)
			if not e.cd.has("gz"): e.cd["gz"] = 2.0
			if P.tick(g, e, "gz", K.gz_iv * 0.9): gaze(g, e),
		# 4) 오만: 티아라의 광휘 + 손바닥 + 손가락 + 끌어당김(기둥 없이)과 왕관 고리. 바닥은 천상천하
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			sit(g, e)
			if not e.cd.has("ry"): e.cd["ry"] = K.ry_first
			if P.tick(g, e, "ry", K.ry_iv): rays(g, e)
			if not e.cd.has("pm"): e.cd["pm"] = 4.0
			if P.tick(g, e, "pm", K.pm_iv * 1.5): palm(g, e)
			if not e.cd.has("fl"): e.cd["fl"] = 1.2
			if P.tick(g, e, "fl", K.fl_iv * 1.4): flick(g, e)
			if not e.cd.has("pl"): e.cd["pl"] = 6.0
			if P.tick(g, e, "pl", K.pl_iv * 1.3): pull(g, e, K.pl_push * 0.8, false)
			if not e.cd.has("cr"): e.cd["cr"] = 2.4
			if P.tick(g, e, "cr", K.cr_iv * 1.95): crown(g, e),
	],
	"draw_back": func(c, g, e): draw_back(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출 (한 번씩)
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("efx-flash-blue", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
	match e.phase:
		1:   # 손가락 하나: 오른손 끝이 탁 튀고 얼음꽃이 핀다
			g.efx("sif-flick", 19.0, 1.0, {"follow": e.id, "sc": 2.0})
			g.efx("sif-bloom", 19.0, 1.0, {"follow": e.id, "sc": 1.2})
			g.efx("sif-twinkle", 19.0, 1.0, {"follow": e.id, "sc": 1.6})
		2:   # 왕좌: 발치에서 금빛 소용돌이가 감기며 왕좌가 떠오른다
			g.efx("sif-vortex", 0.0, 14.0, {"follow": e.id, "sc": 1.5, "a": 0.9, "under": true, "dur": 1.4})
			g.efx("sif-crown", 0.0, 14.0, {"follow": e.id, "sc": 2.0})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
		3:   # 오만: 양팔을 펼치고 티아라·뿔이 빛난다
			g.efx("sif-tiara", 0.0, -25.0, {"follow": e.id, "sc": 2.0, "sp": 2.0})
			g.efx("efx-fantasy-star-burst-blue", 0.0, -25.0, {"follow": e.id, "sc": 1.6})
			g.efx("efx-flash-gold", 0.0, -22.0, {"follow": e.id, "sc": 2.0})
			g.efx("efx-library-star", 0.0, -25.0, {"follow": e.id, "sc": 1.4})
			g.sfx("boom", 0.3, 0.5, true)

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
static func _glow_seg(p0: Vector2, p1: Vector2, col: Color, w: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_line(p0 + D.off, p1 + D.off, col, w))

static func _glow_dot(p: Vector2, col: Color, r: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(p + D.off, r, col))

## 손 하나 (PixelLab 검은 장갑, 손가락이 아래로). ctr 은 손바닥 가운데, s 는 화면 너비. 그림이 없으면 아무것도 안 그린다
static func _hand(c: CanvasItem, ctr: Vector2, s: float, col: Color) -> void:
	var tx := _tex("hand")
	if tx == null: return
	var sz: Vector2 = tx.get_size() * (s / tx.get_width())
	c.draw_texture_rect(tx, Rect2((ctr - sz / 2.0 + D.off).round(), sz), false, col)

## 손바닥: 예고 동안 칸이 남색으로 물들고 손 그림자가 내려앉으며 커진다('곧 짓누름'). 누르는 동안 흰 번쩍임과 손바닥
static func _draw_palm(c: CanvasItem, g, b) -> void:
	var r := Rect2(b.x - b.width / 2.0, b.y, b.width, b.len)
	var ctr: Vector2 = r.get_center()
	var s: float = minf(r.size.x * 1.05, 220.0)
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		var bl: float = 0.6 if k > 0.7 and int(b.t * 16.0) % 2 == 0 else 1.0
		c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(NAVY), (0.12 + 0.26 * k * k) * bl))
		var hc: Vector2 = ctr + Vector2(0.0, lerpf(-150.0, 0.0, k * k * (3.0 - 2.0 * k)))
		var hs: float = s * lerpf(1.35, 1.0, k)
		_hand(c, hc + Vector2(0.0, 2.0), hs * 1.04, Color(1.6, 1.8, 2.4, (0.12 + 0.25 * k) * bl))   # 은빛 테 (뒤에 조금 크게)
		_hand(c, hc, hs, Color(0.3, 0.36, 0.62, (0.35 + 0.5 * k) * bl))   # 내려앉는 손 그림자 (점점 짙고 또렷하게)
		var lc := Color(Color(SIL), 0.45 + 0.45 * k)
		c.draw_line(r.position + D.off, Vector2(r.position.x, r.end.y) + D.off, lc, 1.0)
		c.draw_line(Vector2(r.end.x, r.position.y) + D.off, r.end + D.off, lc, 1.0)
		c.draw_line(r.position + D.off, Vector2(r.end.x, r.position.y) + D.off, lc, 1.0)
		var txt := "곧 짓누름"
		var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		c.draw_string(FONT, Vector2(ctr.x - tw / 2.0, r.position.y + 150.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.9, 1.0, 0.9 * bl))
		return
	var f: float = clampf((b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(NAVY), 0.55 * (1.0 - 0.5 * f)))
	_hand(c, ctr + Vector2(0.0, 6.0 * f), s, Color(1.0, 1.0, 1.0, 0.95 * (1.0 - f * f)))   # 내리찍은 손 (제 색)
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(1, 1, 1, 0.45 * (1.0 - f)))
	var gk: float = 0.35 * (1.0 - f)
	_glow_seg(Vector2(ctr.x, r.position.y), Vector2(ctr.x, r.end.y), Color(gk * 0.5, gk * 0.7, gk), r.size.x)

## 끌어당김: 왕좌 쪽으로 조여 드는 금빛 고리. 예고 동안은 점선과 '곧 끌어당김', 끄는 동안은 고리가 흐른다
static func _draw_pull(c: CanvasItem, g, b) -> void:
	var on: bool = b.t >= b.warn
	var a: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.4, 0.0, 1.0)
	var h: Vector2 = b.to
	for j in 4:
		var rad: float = 24.0 + fposmod(-g.time * (46.0 if on else 22.0) + j * 52.0, 208.0)
		var fa: float = (0.32 if on else 0.22) * a * clampf(rad / 60.0, 0.0, 1.0)
		var n: int = 48
		for i in n:
			if not on and i % 2 == 1: continue   # 예고는 점선
			var t0: float = TAU * i / n
			var t1: float = TAU * (i + 1) / n
			c.draw_line(h + Vector2.from_angle(t0) * rad + D.off, h + Vector2.from_angle(t1) * rad + D.off, Color(Color(GOLD), fa), 1.0)
	if not on:
		var txt := "곧 끌어당김"
		var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var ta: float = a * (1.0 if int(b.t * 8.0) % 2 == 0 else 0.5)
		c.draw_string(FONT, Vector2(g.W / 2.0 - tw / 2.0, 300.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Color(GOLD), 0.95 * ta))

## 보이지 않는 왕좌 (PixelLab 그림, 2배 밀도를 조금 키워): 반쯤 비치며 아른거린다 (왕좌·오만 페이즈)
const THR_SC := 0.30   # 그림 1픽셀 = 화면 0.30 (몸을 니힐 크기로 줄여 왕좌도 같이)
static func _throne(c: CanvasItem, g, e, a: float) -> void:
	var tx := _tex("throne")
	if tx == null: return
	var sh: float = 0.5 + 0.5 * sin(g.time * 2.2)
	var sz: Vector2 = tx.get_size() * THR_SC
	var ctr := Vector2(e.x, e.y - 2.0)
	c.draw_texture_rect(tx, Rect2((ctr - sz / 2.0 + D.off).round(), sz), false, Color(1.0, 1.0, 1.0, (0.5 + 0.18 * sh) * a))
	# 등받이 꼭대기의 보석
	_glow_dot(Vector2(e.x, e.y - 27.0), Color(0.1, 0.25, 0.4) * a * (0.6 + 0.4 * sh), 7.0)

## 몸 뒤: 구역 그림(손바닥·끌어당김), 보이지 않는 왕좌, 오만 페이즈의 후광
## 표시 광선 그리기 (니힐의 바닥 nihil_floor.gd 도 부른다)
static func marks(c: CanvasItem, g) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-palm": _draw_palm(c, g, b)
			"x-pull": _draw_pull(c, g, b)

static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	marks(c, g)
	if e.phase >= 2:
		var k: float = clampf(_tm(g, e) / 0.8, 0.0, 1.0) if e.state == "fight" else 1.0
		_throne(c, g, e, a * k)
	# 오만: 티아라에서 위로 퍼지는 빛살
	if e.phase == 3:
		var o: Vector2 = tiara(e)
		var n: int = 11
		for i in n:
			var u: float = float(i) / (n - 1) - 0.5
			var th: float = -PI / 2.0 + u * 2.4 + sin(g.time * 0.6 + i) * 0.03
			var ln: float = 40.0 + 10.0 * sin(g.time * 1.7 + i * 1.3)
			var col := Color(Color(GOLD if i % 2 else SIL), (0.18 + 0.08 * sin(g.time * 2.0 + i)) * a)
			c.draw_line(o + D.off, o + Vector2.from_angle(th) * ln + D.off, col, 1.0)
		_glow_dot(o, Color(0.35, 0.3, 0.15) * a, 9.0)

## 몸 앞(탄 위): 튕긴 이슬 둘레의 조여 드는 테(터질 때를 보여 준다), 튕기는 손끝의 빛
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	marks_fx(c, g)
	if e.state != "fight": return
	if e.phase == 1 or e.phase == 3:
		var h: Vector2 = finger(e)
		var pk: float = 0.5 + 0.5 * sin(g.time * 5.0)
		c.draw_circle(h + D.off, 1.2 + pk, Color(1, 1, 1, 0.8))
		_glow_dot(h, Color(0.15, 0.25, 0.4) * (0.6 + 0.4 * pk), 5.0)

## 튕긴 이슬 둘레의 조여 드는 테 (니힐의 바닥도 부른다)
static func marks_fx(c: CanvasItem, g) -> void:
	for b in g.bul:
		if b.dead or not b.tag.begins_with("flk"): continue
		var k: float = clampf(b.t / K.fl_burst, 0.0, 1.0)
		var rad: float = lerpf(26.0, 7.0, k)
		var col := Color(Color(SIL), 0.25 + 0.55 * k)
		var n: int = 24
		for i in n:
			if i % 2 == 1 and k < 0.6: continue
			var t0: float = TAU * i / n + g.time
			c.draw_line(Vector2(b.x, b.y) + Vector2.from_angle(t0) * rad + D.off, Vector2(b.x, b.y) + Vector2.from_angle(t0 + TAU / n) * rad + D.off, col, 1.0)
