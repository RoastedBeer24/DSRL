# 히든 구역: 지워진 갈래의 틈 (폐허 도시가 흔들린 갈래). 히든 보스 균열의 시안.
# 원래의 시안은 FA-00 이 네 시간 동안 서 있던 로그를 끝내 지우지 못했다. 이 갈래의 시안은 그 로그를 지웠다.
# 지울 수 있게 되자 지우지 못할 것이 없어졌고, 균열의 힘으로 폐허 도시의 모든 기계와 감시망, 현실의 '권한'까지 쥔 최고 권한자가 됐다.
# 장난스럽던 성격이 나쁜 쪽으로 자라, 아무렇지 않게 잔혹하다.
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open).
# 패턴은 '현실을 해킹하는 최고 권한자 + 균열': 원본 시안(cyan.gd)의 기술을 어레인지했다.
# 1 감시망(감시 드론 포착 사격 + 오류 창 쏟아붓기) · 2 루트 권한: 삭제(격자 칸 삭제 + 복사-붙여넣기·되감기 글리치) ·
# 3 드래그 앤 드롭(커서가 탄 덩어리를 끌어다 놓음 + 커서 왕관) · 4 관리자 방화벽(세 겹 방화벽 + 드론 + 지워진 데이터 고리) ·
# 바닥 강제 종료(위에서부터 한 줄씩 지워 내려오는 삭제 띠 + 오류 창 바둑판 + 균열 조각 나선 + 드론).
# 모든 공격은 먼저 보인다(드론 조준선·조준경, 삭제 칸 진행 막대, 흐린 사본, 깜빡임, 끌어다 놓을 자리 미리보기, 포트 표시).
# 색은 검정·진홍·분홍·청록 + 균열 보라. 효과음은 예고음(삭제 경고)과 드문 큰 타격만. 수치는 모두 임시값.
# 그림은 보스가 직접 그리는 것이 많다: "x-" 모양 광선(x-lock 조준선, x-erase 삭제 칸, x-drag 끌기 미리보기)과 태그가 붙은 탄(끌리는 덩어리)을
# 보고 그리므로, 게스트도 같은 그림을 그린다 (ARCHITECTURE '코옵').
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const CY = preload("res://game/content/worlds/cyan.gd")
const RY = preload("res://game/content/worlds/rift_youkai.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")
const IC_DASH = preload("res://assets/ui/icon-dash.png")     # HUD·모바일 버튼과 같은 아이콘이라 무엇이 막혔는지 바로 읽힌다
const IC_FOCUS = preload("res://assets/ui/icon-focus.png")

var id := "rift_scifi"
var name := "지워진 갈래의 틈"
var final := true
# 히든 세계: after 보스를 한 번 쓰러뜨렸고, 이번 판에 sway 세계를 지나오지 않았으면 갈림길에 나온다 (코옵은 조건 없이)
var hidden := {"after": "nihil", "sway": "scifi"}
var music := "boss-cyan_rift"   # 웨이브 없이 바로 보스라 처음부터 보스 곡
var bg := ["08040a", "160812", "26102a", "ff4a6a"]
var enemies := {}
# 갈림길 카드 글 (아직 만나지 않았으면 hint, 만난 뒤에는 hint_known). orbs: 틈 둘레를 도는 두 빛의 색
var fork := {"name": "지워진 갈래의 틈", "col": "ff3a5a", "orbs": ["ff2a4a", "4af0e8"],
	"hint": "지나오지 않은 도시 하나가 흔들린다. 틈 너머에서 빨간 눈의 드론들이 이쪽을 내려다본다.",
	"hint_known": "모든 권한을 쥔 해커가 큐브 왕좌에 다리를 꼬고 기다린다. 지울 것이 하나 남았다면서."}

const RED := "ff2a4a"     # 진홍 (보스 색, 권한)
const PINK := "ff5fc8"
const CYAN := "4af0e8"
const VIO := "b47aff"

const K := {
	# 감시 드론: 화면에 떠 있는 셋. 차례로 기체를 '포착'(조준선 + 조여 드는 조준경 lk_t 초) → 그 길로 진홍 데이터 탄 lk_n 발
	"lk_iv": 0.75, "lk_first": 0.9, "lk_t": 0.85, "lk_n": 5, "lk_gap": 0.06, "lk_sp": 170.0,
	# 1) 감시망: 빨간 오류 창이 열리며 아래로 예고 띠 → 지워진 데이터 탄이 쏟아진다(좌우 번갈아). 권한 고리(맺혔다 퍼지는 분홍 고리)
	"dp_iv": 2.5, "dp_first": 1.8, "dp_open": 0.7, "dp_rows": 5, "dp_gap": 0.13, "dp_cols": 4, "dp_dx": 11.0, "dp_sp": 92.0,
	"rg_iv": 2.2, "rg_n": 16, "rg_sp": 62.0, "rg_t": 0.45,
	# 2) 루트 권한: 삭제. 아래쪽 화면을 cell 칸 격자로 보고(위 gy0 부터 6열×7행), 칸들이 er_warn 초 동안 지워지다(진행 막대) er_life 초 판정.
	#    차례: 바둑판(기체 칸 포함) → 열(기체 곁 두 열만 남김) → 바둑판 → 행(기체 위나 아래 두 행만 남김). 기체 둘레 er_rows 행만
	"cell": 45.0, "gy0": 165.0, "er_iv": 2.8, "er_first": 1.2, "er_warn": 1.15, "er_life": 0.45, "er_rows": 2,
	#    복사-붙여넣기 부채(날아가다 깜빡이면 옆자리에 흐린 사본 → 사본도 같이 날아간다)와 되감기 고리(깜빡인 뒤 왔던 길로 되돌아온다)를 번갈아
	"cp_iv": 2.0, "cp_first": 0.5, "cp_n": 9, "cp_spread": 1.1, "cp_sp": 76.0, "cp_fly": 0.8, "cp_warn": 0.5, "cp_dx": 46.0,
	"rw_n": 20, "rw_sp": 62.0, "rw_fly": 1.4, "rw_warn": 0.5,
	#    다른 페이즈에 겹치는 것: 1페이즈 되감기 고리(rw1_iv), 3페이즈 드론 포착(lk3_iv)과 복사-붙여넣기 부채(cp3_iv)
	"rw1_iv": 3.6, "lk3_iv": 2.6, "cp3_iv": 3.8,
	# 3) 드래그 앤 드롭: 진홍 탄 덩어리(dg_cols×dg_rows)가 맺히고, 큰 커서가 선택 상자를 끌어 그린다(dg_sel) → 놓을 자리(그때의 기체 자리)와
	#    끌 길이 미리 보이고(dg_aim) → 덩어리째 끌려가(dg_move) → 잠깐 놓였다가(dg_hold) 바깥으로 흩어진다
	"dg_iv": 2.8, "dg_first": 0.8, "dg_cols": 5, "dg_rows": 3, "dg_dx": 11.0, "dg_sel": 0.7, "dg_aim": 0.7, "dg_move": 0.9, "dg_hold": 0.35, "dg_out": 58.0, "dg_reach": 230.0, "dg_above": 50.0,
	#    밑바탕: 맺혔다 퍼지는 청록 데이터 고리
	"r3_iv": 2.1, "r3_n": 18, "r3_sp": 52.0,
	#    커서 왕관: 머리 위 커서 다섯이 차례로 '딸깍' 하고 맺혔다가 기체를 쫓는다
	"cr_iv": 0.7, "cr_first": 1.4, "cr_t": 0.45, "cr_sp": 78.0, "cr_home": 1.3, "cr_home_t": 1.9,
	# 4) 관리자 방화벽: 화면 끝에 포트가 표시된 진홍 레이저 벽 세 겹(포트 높이가 계단으로 어긋남), 다음은 반대쪽에서.
	#    드론 포착(lk4_iv 마다), 맺혔다 퍼지는 지워진 데이터 고리
	"fw_iv": 12.4, "fw_first": 0.8, "fw_warn": 1.0, "fw_sp": 72.0, "fw_h": 26.0, "fw_gap": 96.0, "fw_step": 26.0, "fw_w": 6.0, "fw_n": 3,
	"lk4_iv": 2.2, "r4_iv": 2.3, "r4_n": 16, "r4_sp": 50.0,
	# 바닥(체력 12% 아래) 강제 종료: 위에서부터 한 줄씩 지워 내려오는 삭제 띠(빈칸 하나가 굽이친다) + 균열 조각과 진홍 데이터의 나선 + 드론
	"sd_iv": 0.95, "sd_warn": 1.3, "sd_life": 0.45, "fn_iv": 0.4, "fn_sp": 66.0, "lkf_iv": 2.4,
	#    오류 창 바둑판(원본 시안의 시스템 다운): 3×2 자리 중 한 색 칸에 빨간 오류 창이 열려 지워진 데이터 탄 고리
	"ew_iv": 3.0, "ew_open": 0.7, "ew_n": 8, "ew_sp": 50.0,
	# 회피(3페이즈부터, 플레이어블 FA-00 의 잔상 돌진을 키운 것): 지난 회피 뒤 체력의 dv_dmg 만큼 맞고 dv_iv 초가 지났으면,
	#    dv_warn 초 동안 몸이 지직거리고 갈 자리에 윤곽이 뜬 뒤 → dv_move 초 동안 옆으로 dv_dist 만큼 미끄러진다(그동안 무적, 잔상 dv_n 개)
	#    → 잔상은 dv_ghost 초 동안 깜빡이다 깨지며 진홍 데이터 탄을 하나씩 기체로 쏜다(dv_sp). 4페이즈는 연달아 두 번(dv_hops).
	#    회피한 자리에 dv_stay 초 머문 뒤 제자리로 돌아간다 (전부 임시값)
	"dv_first": 3.0, "dv_iv": 3.5, "dv_dmg": 0.02, "dv_warn": 0.3, "dv_move": 0.25, "dv_dist": 84.0, "dv_n": 5,
	"dv_ghost": 0.6, "dv_sp": 82.0, "dv_stay": 1.4, "dv_hops": [1, 2], "dv_k": 20.0,
	# 권한 박탈 구역(3페이즈부터, 패턴 사이에 끼운다): 화면을 세로로 가른 구역 안에서 조작 권한을 뺏는다. 판정은 없다(run.gd Beam.deny).
	#    대시 금지(진홍): 안에서 대시를 시작할 수 없다. 저속 금지(청록): 안에서 저속이 안 되고 이동 속도가 zn_sp 배.
	#    zn_warn 초 예고(위에서부터 채워진다) → zn_life 초 유지. 3페이즈: 화면 전체에 한 종류(무작위).
	#    4페이즈: 화면 전체에 두 종류가 함께(zn4_life). 바닥: 3페이즈 방식, 더 자주 (전부 임시값)
	"zn_first": 3.0, "zn_iv": 7.5, "zn_warn": 1.3, "zn_life": 4.6, "zn_sp": 1.5,
	#    4페이즈는 방화벽 세 겹이 다 지나간 뒤에만 건다: 방화벽 fw_iv 초마다(처음 fw_first), 권한 박탈도 같은 간격(처음 zn4_first)
	"zn4_first": 7.6, "zn4_iv": 12.4, "zn4_life": 4.6, "znf_iv": 6.4, "znf_life": 3.8,
}
# 감시 드론 자리 (화면 좌표, 조금씩 흔들린다)
const DRONES := [Vector2(44.0, 120.0), Vector2(135.0, 36.0), Vector2(226.0, 120.0)]
# 커서 왕관에서 쏘는 차례 (가운데부터)
const CROWN := [2, 1, 3, 0, 4]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

## 드론 i 의 자리. 쏘는 자리는 흔들림 없는 기준 자리(DRONES)라 조준선과 탄이 어긋나지 않는다 (그림만 1~2픽셀 흔들린다)
static func drone_at(g, i: int) -> Vector2:
	var q: Vector2 = DRONES[i]
	return q + Vector2(sin(g.time * 1.3 + i * 2.0) * 1.5, sin(g.time * 2.1 + i) * 1.5)

## 보이기만 하는 표시 광선 (맞지 않는다. 보스 그리기가 모양을 보고 그린다)
static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": RED, "style": style}.merged(o, true))

# ══ 감시 드론 포착
## 다음 드론이 기체를 포착한다: 드론에서 기체까지 조준선, 기체 자리에 조여 드는 조준경(lk_t 초) → 그 길로 진홍 데이터 탄 lk_n 발
static func lock(g, e) -> void:
	e.v.di = (int(e.v.get("di", -1)) + 1) % DRONES.size()
	var q: Vector2 = DRONES[e.v.di]
	var tp = g.target_for(q.x, q.y)
	var a: float = atan2(tp.y - q.y, tp.x - q.x)
	var L: float = Vector2(tp.x - q.x, tp.y - q.y).length()
	_marker(g, q.x, q.y, a, K.lk_t, "x-lock", {"len": L, "width": 2.0})
	P.later(g, e, K.lk_t, func(g2, e2):
		for i in K.lk_n:
			P.later(g2, e2, i * K.lk_gap, func(g3, _e3): g3.shoot(q.x, q.y, a, K.lk_sp, "packet:red")))

# ══ 1) 감시망
## 빨간 오류 창이 열리고(창 아래로 예고 띠) 지워진 데이터 탄이 쏟아진다. 좌우 번갈아, 조금씩 다른 자리
static func dump(g, e) -> void:
	g.boss_attack(e)
	e.v.dk = int(e.v.get("dk", 0)) + 1
	var sd: float = 1.0 if e.v.dk % 2 else -1.0
	var x: float = clampf(g.W / 2 + sd * (58.0 + g.rng.randf() * 40.0), 34.0, g.W - 34.0)
	var y: float = 150.0 + g.rng.randf() * 30.0
	CY._window(g, x, y, K.dp_open, "-err")
	P.warn_line(g, x, y + 14.0, P.DOWN, K.dp_open, 34.0, RED)
	P.later(g, e, K.dp_open, func(g2, e2):
		for r in K.dp_rows:
			P.later(g2, e2, r * K.dp_gap, func(g3, _e3):
				for c in K.dp_cols: g3.shoot(x + (c - (K.dp_cols - 1) / 2.0) * K.dp_dx, y + 14.0, P.DOWN, K.dp_sp, "packet:dark")))

# ══ 2) 루트 권한: 삭제
## 격자 칸 (c 열, r 행) 하나를 지운다: warn 초 동안 진행 막대처럼 지워지다가 life 초 동안 판정
static func erase_cell(g, c: int, r: int, warn: float, life: float) -> void:
	var x: float = c * K.cell + K.cell / 2.0
	var y: float = K.gy0 + r * K.cell + 1.0
	g.beam(x, y, P.DOWN, {"warn": warn, "life": life, "width": K.cell - 2.0, "len": K.cell - 2.0, "color": RED, "style": "x-erase", "noflash": true})

static func _cols() -> int:
	return 6

static func _rows() -> int:
	return 7

## 기체가 있는 칸 (위로 벗어나 있으면 맨 윗줄로 본다)
static func cell_of(x: float, y: float) -> Vector2i:
	return Vector2i(clampi(int(x / K.cell), 0, _cols() - 1), clampi(int(floor((y - K.gy0) / K.cell)), 0, _rows() - 1))

## 삭제 한 번. 차례대로 바둑판 → 열 → 바둑판 → 행. 기체 칸 둘레 er_rows 행 안에서만 지운다. 언제나 바로 곁(한 칸)에 남는 칸이 있다
static func erase(g, e) -> void:
	g.boss_attack(e)
	e.v.ek = int(e.v.get("ek", -1)) + 1
	var tp = g.target_for(e.x, e.y)
	var pc: Vector2i = cell_of(tp.x, tp.y)
	var r0: int = maxi(0, pc.y - K.er_rows)
	var r1: int = mini(_rows() - 1, pc.y + K.er_rows)
	var kind: int = e.v.ek % 4
	var keep := {}
	match kind:
		1:   # 열: 기체 열 바로 옆 두 열만 남는다
			var sc: int = pc.x + 1 if pc.x + 2 < _cols() and (pc.x < 1 or g.rng.randf() < 0.5) else pc.x - 2
			for c in [sc, sc + 1]: keep["c%d" % c] = true
		3:   # 행: 기체 행 바로 위나 아래 두 행만 남는다
			var sr: int = pc.y + 1 if pc.y + 2 <= r1 and (pc.y - 2 < r0 or g.rng.randf() < 0.5) else pc.y - 2
			for r in [sr, sr + 1]: keep["r%d" % r] = true
	var par: int = (pc.x + pc.y) % 2
	for r in range(r0, r1 + 1):
		for c in _cols():
			match kind:
				0, 2:
					if (c + r) % 2 != par: continue
				1:
					if keep.has("c%d" % c): continue
				3:
					if keep.has("r%d" % r): continue
			erase_cell(g, c, r, K.er_warn, K.er_life)
	g.sfx("warn", 0.2, 0.35, true)   # 예고음 (삭제 경고만)

## 복사-붙여넣기: 날아가던 태그 탄들이 깜빡이고, 옆으로 shift 만큼 옮긴 자리에 흐린 사본이 맺혔다가 같이 날아간다 (원본은 그대로)
static func _paste(g, tag: String, shift: Vector2, kind: String, warn: float) -> void:
	g.morph(tag, {"blink": warn})
	var n := 0
	for b in g.bul:
		if b.dead or b.tag != tag: continue
		var q: Vector2 = Vector2(b.x, b.y) + Vector2(cos(b.ang), sin(b.ang)) * b.sp * warn + shift
		if q.x < -6.0 or q.x > g.W + 6.0 or q.y < -6.0 or q.y > g.H + 6.0: continue
		P.charged(g, q.x, q.y, b.ang, b.sp / (1.0 + g.dep.bspd), kind, warn, {"no_fx": true})
		if n % 2 == 0: g.efx("cyan-glitch", q.x, q.y, {"sp": 0.55 / warn})
		n += 1

static func copy_fan(g, e) -> void:
	g.boss_attack(e)
	e.v.ck = int(e.v.get("ck", 0)) + 1
	var tag := "Rcp%d" % e.v.ck
	var sd: float = 1.0 if (e.v.ck / 2) % 2 else -1.0
	P.charged_fan(g, e, P.aim(g, e), K.cp_n, K.cp_spread, K.cp_sp, "packet:cyan", 0.35, {"tag": tag})
	P.later(g, e, 0.35 + K.cp_fly, func(g2, _e2): _paste(g2, tag, Vector2(sd * K.cp_dx, 0.0), "packet:pink", K.cp_warn))

## 되감기: 분홍 고리가 퍼지다 깜빡이고, 검게 지워지며 왔던 길로 되돌아온다
static func rewind_ring(g, e) -> void:
	e.v.ck = int(e.v.get("ck", 0)) + 1
	var tag := "Rrw%d" % e.v.ck
	P.charged_ring(g, e.x, e.y, K.rw_n, K.rw_sp, g.rng.randf() * TAU, "packet:pink", 0.4, {"tag": tag})
	P.later(g, e, 0.4 + K.rw_fly - K.rw_warn, func(g2, _e2): g2.morph(tag, {"blink": K.rw_warn}))
	P.later(g, e, 0.4 + K.rw_fly, func(g2, e2):
		g2.morph(tag, {"dang": PI, "kind": "packet:dark"})
		g2.efx("cyan-band", g2.W / 2, e2.y + 90.0, {"a": 0.8}))

# ══ 3) 드래그 앤 드롭
## 덩어리 하나: 맺힌 뒤 선택 → 놓을 자리 미리보기 → 끌기 → 놓기 → 흩어짐. 덩어리 탄은 놓은 뒤 저마다 덩어리 가운데에서 바깥쪽으로 흩어진다
## (흩어지는 방향은 쏠 때 정한 자기 자리라 호스트·게스트가 같다). 그리기는 태그 "Rdg" 탄의 자리와 나이(b.t)를 본다
static func drag_block(g, e) -> void:
	g.boss_attack(e)
	e.v.gk = int(e.v.get("gk", 0)) + 1
	var tag := "Rdg%d" % e.v.gk
	var sd: float = 1.0 if e.v.gk % 2 else -1.0
	var cx: float = clampf(g.W / 2 + sd * (56.0 + g.rng.randf() * 30.0), 40.0, g.W - 40.0)
	var cy: float = 136.0 + g.rng.randf() * 24.0
	var rel: float = K.dg_sel + K.dg_aim + K.dg_move + K.dg_hold
	for i in K.dg_cols:
		for j in K.dg_rows:
			var ox: float = (i - (K.dg_cols - 1) / 2.0) * K.dg_dx
			var oy: float = (j - (K.dg_rows - 1) / 2.0) * K.dg_dx
			var oa: float = atan2(oy, ox) if absf(ox) + absf(oy) > 0.1 else P.DOWN
			g.shoot(cx + ox, cy + oy, 0.0, 0.0, "packet:red", {"tag": tag, "ghost": 0.45, "fuse": rel, "nopop": true, "on_fuse": func(g2, b):
				g2.shoot(b.x, b.y, oa, K.dg_out, "packet:pink", {"acc": 0.5, "max": 104.0, "ghost": 0.12})})
	g.efx("efx-gather-red", cx, cy, {"sc": 1.4})
	P.later(g, e, K.dg_sel, func(g2, e2):
		# 놓을 자리: 지금 기체 바로 위 (dg_above). 너무 멀면 기체 쪽으로 dg_reach 까지만 끈다
		var tp = g2.target_for(cx, cy)
		var tx: float = clampf(tp.x, 30.0, g2.W - 30.0)
		var ty: float = clampf(tp.y - K.dg_above, 180.0, g2.H - 40.0)
		var a: float = atan2(ty - cy, tx - cx)
		var L: float = minf(Vector2(tx - cx, ty - cy).length(), K.dg_reach)
		tx = cx + cos(a) * L
		ty = cy + sin(a) * L
		_marker(g2, cx, cy, a, K.dg_aim + K.dg_move, "x-drag", {"len": L, "width": (K.dg_rows - 1) * K.dg_dx + 12.0})
		P.later(g2, e2, K.dg_aim, func(g3, e3):
			g3.morph(tag, {"ang": a, "sp": L / K.dg_move})
			P.later(g3, e3, K.dg_move, func(g4, _e4):
				g4.morph(tag, {"stop": true})
				g4.efx("cyan-click", tx + 18.0, ty - 14.0, {"sc": 1.2}))))

## 커서 왕관의 커서 i 자리 (머리 위 호)
static func crown_at(e, i: int) -> Vector2:
	return Vector2(e.x + (i - 2) * 15.0, e.y - 34.0 - (2 - absi(i - 2)) * 5.0)

static func crown_fire(g, e, k: int) -> void:
	var i: int = CROWN[k % CROWN.size()]
	var q: Vector2 = crown_at(e, i)
	var tp = g.target_for(q.x, q.y)
	g.efx("cyan-click", q.x, q.y, {"sp": 0.5 / K.cr_t})
	P.charged(g, q.x, q.y, atan2(tp.y - q.y, tp.x - q.x), K.cr_sp, "cursor:red", K.cr_t,
		{"home": K.cr_home, "home_t": K.cr_t + K.cr_home_t, "target": tp.idx, "no_fx": true})

# ══ 4) 관리자 방화벽
## 벽 하나 (원본 시안의 방화벽을 진홍으로): 화면 끝에 포트를 비운 예고선과 포트 표시 → 레이저 벽이 가로질러 온다
static func _wall(g, e, sd: float, py: float, delay: float) -> void:
	P.later(g, e, delay, func(g2, e2):
		var x0: float = 3.0 if sd > 0 else g2.W - 3.0
		var segs := [[-4.0, py - K.fw_h], [py + K.fw_h, g2.H + 4.0]]
		for s in segs: P.warn_line(g2, x0, s[0], P.DOWN, K.fw_warn, K.fw_w, RED, s[1] - s[0])
		g2.efx("cyan-port", x0 + sd * 16.0, py, {"sp": 1.0 / K.fw_warn, "flip": sd < 0, "over": true})
		P.later(g2, e2, K.fw_warn, func(g3, _e3):
			var t0 := 0.25
			var life: float = (g3.W + 10.0) / K.fw_sp
			for s in segs:
				g3.beam(x0 - sd * K.fw_sp * t0, s[0], P.DOWN, {"warn": t0, "life": life, "width": K.fw_w, "color": RED, "len": s[1] - s[0], "vx": sd * K.fw_sp})))

## 세 겹 방화벽: fw_gap 간격으로 같은 쪽에서. 포트는 계단처럼 fw_step 씩 한쪽으로 어긋난다(위로든 아래로든 끝까지). 다음은 반대쪽에서
static func firewall(g, e) -> void:
	g.boss_attack(e)
	e.v.fk = int(e.v.get("fk", 0)) + 1
	var sd: float = 1.0 if e.v.fk % 2 else -1.0
	var tp = g.target_for(e.x, e.y)
	var lo := 170.0
	var hi: float = g.H - 50.0
	var span: float = K.fw_step * (K.fw_n - 1)
	# 가운데 포트가 대략 지금 기체 높이에 오게 (계단은 기체 높이를 가운데 두고 위아래로)
	var up: bool = g.rng.randf() < 0.5
	var dy: float = -K.fw_step if up else K.fw_step
	var y1: float = clampf(tp.y - dy * (K.fw_n - 1) / 2.0 + (g.rng.randf() - 0.5) * 24.0, lo + (span if up else 0.0), hi - (0.0 if up else span))
	for i in K.fw_n: _wall(g, e, sd, y1 + dy * i, i * K.fw_gap / K.fw_sp)

## 오류 창 바둑판 (바닥. 원본 시안의 시스템 다운): 3×2 자리 중 한 색 칸에 빨간 오류 창이 열리고, 다 열리면 지워진 데이터 탄 고리. 기체 곁 칸은 건너뛴다
const ERR_X := [52.0, 135.0, 218.0]
const ERR_Y := [150.0, 236.0]

static func err_grid(g, e) -> void:
	e.v.ep = 1 - int(e.v.get("ep", 0))
	var tp = g.target_for(e.x, e.y)
	var off: float = 0.0 if e.v.ep == 0 else PI / K.ew_n
	for r in ERR_Y.size():
		for c in ERR_X.size():
			if (r + c) % 2 != e.v.ep: continue
			var x: float = ERR_X[c]
			var y: float = ERR_Y[r]
			if Vector2(tp.x - x, tp.y - y).length() < 60.0: continue
			CY._window(g, x, y, K.ew_open, "-err")
			P.later(g, e, K.ew_open, func(g2, _e2): P.ring_at(g2, x, y, K.ew_n, K.ew_sp, off, "packet:dark", {"ghost": 0.15}))

# ══ 바닥 강제 종료
## 삭제 띠 한 줄: 위에서부터 한 행씩, 빈칸 하나(옆으로 한 칸씩 굽이친다)만 남기고 지운다
static func sweep_row(g, e) -> void:
	var r: int = int(e.v.get("sr", -1)) + 1
	if r >= _rows(): r = 0
	e.v.sr = r
	var gc: int = int(e.v.get("sg", 2))
	if r > 0: gc = clampi(gc + (1 if g.rng.randf() < 0.5 else -1), 0, _cols() - 1)
	else: gc = cell_of(g.target_for(e.x, e.y).x, 0.0).x
	e.v.sg = gc
	for c in _cols():
		if c != gc: erase_cell(g, c, r, K.sd_warn, K.sd_life)

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 72.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		# 이펙트: 'SYSTEM DOWN' 판이 펼쳐졌다 부서지고, 화면 띠가 찢어진다. 기체 쪽 시스템을 끈다는 뜻 (원본 시안의 바닥을 뒤집었다)
		g.efx("cyan-crash", g.W / 2, 220.0, {"over": true, "a": 1.0})
		for i in 3: g.efx("cyan-band", g.W / 2, 140.0 + i * 110.0 + g.vrng.randf() * 30.0)
		g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.2})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["sd"] = 1.4
		e.cd["fn"] = 1.6
		e.cd["lk"] = 2.2
		e.cd["ew"] = 2.0
		e.v.sr = -1
	if P.tick(g, e, "sd", K.sd_iv): sweep_row(g, e)
	# 균열 조각과 진홍 데이터가 서로 반대로 감기는 나선
	if P.tick(g, e, "fn", K.fn_iv):
		e.v.fa = e.v.get("fa", 0.0) + 0.37
		g.shoot(e.x, e.y, e.v.fa, K.fn_sp, "shard:violet", {"av": 0.25})
		g.shoot(e.x, e.y, -e.v.fa + PI, K.fn_sp, "packet:red", {"av": -0.25})
	if P.tick(g, e, "lk", K.lkf_iv): lock(g, e)
	if P.tick(g, e, "ew", K.ew_iv): err_grid(g, e)
	zone_step(g, e, 2)
	return true

# ══ 권한 박탈 구역 (3페이즈부터)
## 세로 구역 하나: 왼쪽 끝 x0 에서 폭 w. kind 는 "dash"(대시 금지) / "focus"(저속 금지·가속). vx 로 가로로 움직인다
static func deny_zone(g, kind: String, x0: float, w: float, life: float, vx := 0.0) -> void:
	g.beam(x0 + w / 2.0, 0.0, P.DOWN, {"warn": K.zn_warn, "life": life, "width": w, "len": g.H, "vx": vx, "noflash": true,
		"color": RED if kind == "dash" else CYAN, "style": "x-deny", "deny": kind, "speed": 1.0 if kind == "dash" else K.zn_sp})

## 매 갱신 부른다. mode 0: 3페이즈(화면 전체에 한 종류, 무작위), 1: 4페이즈(화면 전체에 두 종류를 함께), 2: 바닥(3페이즈 방식, 더 자주)
static func zone_step(g, e, mode: int) -> void:
	if not e.cd.has("z"): e.cd["z"] = K.zn4_first if mode == 1 else K.zn_first
	if not P.tick(g, e, "z", [K.zn_iv, K.zn4_iv, K.znf_iv][mode]): return
	g.sfx("warn", 0.2, 0.4, true)
	g.efx("cyan-band", g.W / 2, 150.0 + g.vrng.randf() * 120.0)
	if mode == 1:
		deny_zone(g, "dash", 0.0, g.W, K.zn4_life)
		deny_zone(g, "focus", 0.0, g.W, K.zn4_life)
		return
	deny_zone(g, "dash" if g.rng.randf() < 0.5 else "focus", 0.0, g.W, K.zn_life if mode == 0 else K.znf_life)

## 구역 바탕(탄 아래). 화면을 다 덮는 구역이라 가운데는 비워 두고(탄이 잘 보이게) 가장자리 띠에만 빛·무늬를 그린다.
## 대시 금지는 바깥 띠에 진홍 빗금, 저속 금지는 그 안쪽 띠에 아래로 흐르는 청록 속도선. 무엇이 막혔는지는 기체 곁 작은 금지 아이콘이 알린다
static func _draw_deny_back(c: CanvasItem, g, b) -> void:
	var dash: bool = b.deny == "dash"
	var col: Color = b.col
	var on: bool = b.t >= b.warn
	var kw: float = clampf(b.t / b.warn, 0.0, 1.0)
	var out: float = clampf((b.warn + b.life - b.t) / 0.35, 0.0, 1.0)
	var h: float = g.H * (1.0 if on else kw)          # 예고: 위에서부터 채워진다
	var a: float = (1.0 if on else 0.5 + 0.2 * sin(b.t * 13.0)) * out
	var bw := 11.0
	var x0: float = b.x - b.width / 2.0
	for sd in 2:
		var bx: float = (x0 + (0.0 if dash else bw)) if sd == 0 else (x0 + b.width - bw * (1.0 if dash else 2.0))
		c.draw_rect(Rect2(Vector2(bx, 0.0) + D.off, Vector2(bw, h)), Color(col, (0.26 if dash else 0.13) * a))
		if dash:
			var y: float = -bw + fmod(g.time * 6.0, 10.0)
			while y + bw < h:
				if y > 0.0: c.draw_line(Vector2(bx, y + bw) + D.off, Vector2(bx + bw, y) + D.off, Color(col, 0.7 * a), 2.0)
				y += 10.0
		else:
			for i in 6:
				var sy: float = fmod(g.time * 190.0 + i * (g.H + 40.0) / 6.0, g.H + 40.0) - 40.0
				if sy < h: c.draw_line(Vector2(bx + bw / 2.0, maxf(sy, 0.0)) + D.off, Vector2(bx + bw / 2.0, minf(sy + 26.0, h)) + D.off, Color(col, 0.75 * a), 1.5)
	# 기체 곁: 막힌 조작 아이콘에 빨간 금지 표시 (대시 왼쪽, 저속 오른쪽)
	var ic: Texture2D = IC_DASH if dash else IC_FOCUS
	var isz: Vector2 = ic.get_size() * 0.62
	for p in g.players:
		if p.gone or not p.local: continue
		var q := Vector2(p.x + (-24.0 if dash else 24.0), p.y + 10.0) + D.off
		var ia: float = 0.8 * a
		c.draw_circle(q, 9.0, Color(0.04, 0.02, 0.06, 0.5 * a))
		c.draw_texture_rect(ic, Rect2(q - isz / 2.0, isz), false, Color(1, 1, 1, ia))
		c.draw_arc(q, 9.0, 0.0, TAU, 24, Color(Color(RED), ia), 1.5, true)
		c.draw_line(q + Vector2(-6.4, -6.4), q + Vector2(6.4, 6.4), Color(Color(RED), ia), 1.5, true)

## 구역 테두리와 이름표(탄 위): 양옆 세로 테두리, '대시 금지' / '저속 금지 · 가속' 이름표
static func _draw_deny_front(c: CanvasItem, g, b) -> void:
	var dash: bool = b.deny == "dash"
	var col: Color = b.col
	var on: bool = b.t >= b.warn
	var out: float = clampf((b.warn + b.life - b.t) / 0.35, 0.0, 1.0)
	var blink: bool = not on and int(b.t * 9.0) % 2 == 0
	var a: float = (0.35 if blink else 0.95) * out
	var x0: float = b.x - b.width / 2.0
	var x1: float = b.x + b.width / 2.0
	for x in [x0, x1]:
		if x <= 1.0 or x >= g.W - 1.0: continue
		if on: c.draw_line(Vector2(x, 0.0) + D.off, Vector2(x, g.H) + D.off, Color(col, 0.75 * a), 1.0)
		else: _dash(c, Vector2(x, 0.0) + D.off, Vector2(x, g.H) + D.off, Color(col, a), 1.0, 5.0, 4.0, g.time * 30.0)
	# 이름표: 아래에 하나. 예고 중에는 '곧'을 붙여 깜빡인다
	var txt: String = ("대시 금지" if dash else "저속 금지 · 가속") if on else ("곧 대시 금지" if dash else "곧 저속 금지")
	var sz := 10
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var bw: float = minf(tw + 10.0, b.width)
	var cx: float = clampf(b.x, bw / 2.0, g.W - bw / 2.0)
	var dy: float = (0.0 if dash else 16.0) if b.width >= g.W - 1.0 else 0.0
	for ty0 in [418.0 if b.width >= g.W - 1.0 else 434.0]:
		var ty: float = ty0 + dy
		var r := Rect2(Vector2(cx - bw / 2.0, ty - 7.0) + D.off, Vector2(bw, 14.0))
		c.draw_rect(r, Color(0.04, 0.02, 0.06, 0.88 * out))
		c.draw_rect(r, Color(col, a), false, 1.0)
		c.draw_string(FONT, Vector2(cx - tw / 2.0, ty + 3.5) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(col.lightened(0.35), a))

# ══ 회피 (3페이즈부터)
## 매 갱신 부른다(페이즈 패턴 맨 끝에서: 패턴이 둔 e.v.pos 를 회피 중에만 덮어쓴다). hi 는 K.dv_hops 의 칸(3페이즈 0, 4페이즈 1).
## 무적은 e.v.dodge(그 시각까지, run.gd boss_invuln), 게스트에게는 표시 광선 "x-dodge" 로 알린다(잔상·윤곽은 그 광선을 보고 그린다)
static func dodge_step(g, e, hi: int) -> void:
	if not e.v.has("dv_hp"):
		e.v.dv_hp = e.hp
		e.v.dv_cd = K.dv_first
	e.v.dv_cd -= g.dt
	if not e.v.has("dv"):
		if e.v.dv_cd > 0.0 or e.v.dv_hp - e.hp < K.dv_dmg * e.mx: return
		e.v.dv = {"t": 0.0, "hop": 0, "hops": K.dv_hops[hi], "to": Vector2(e.x, e.y), "moved": false, "had": e.v.has("pos")}
		_dodge_aim(g, e)
	var d: Dictionary = e.v.dv
	d.t += g.dt
	if d.t < K.dv_warn:
		e.v.pos = d.from          # 예고: 제자리에서 지직거린다 (아직 맞는다)
	elif d.t < K.dv_warn + K.dv_move + K.dv_stay or d.hop + 1 < d.hops:
		if not d.moved:
			d.moved = true
			e.v.dodge = e.t + K.dv_move
			e.v.move_k = K.dv_k
			g.sfx("dash", 0.35, 0.3, true)
			_dodge_shatter(g, e, d.from, d.to)
		e.v.pos = d.to
		if d.t >= K.dv_warn + K.dv_move:
			e.v.move_k = 3.0
			if d.hop + 1 < d.hops:   # 연달아 한 번 더 (예고부터 다시)
				d.hop += 1
				d.t = 0.0
				d.moved = false
				_dodge_aim(g, e)
	else:
		# 끝: 제자리로 돌아간다 (패턴이 자리를 정해 두지 않았으면 기본 흔들림으로)
		if not d.had: e.v.erase("pos")
		e.v.erase("move_k")
		e.v.erase("dv")
		e.v.dv_hp = e.hp
		e.v.dv_cd = K.dv_iv

## 갈 자리: 기체의 반대쪽 옆으로 dv_dist (화면 밖이면 반대로). 연달아 뛸 때는 조금 내려왔다 올라간다
static func _dodge_aim(g, e) -> void:
	var d: Dictionary = e.v.dv
	var from: Vector2 = d.to
	var tp = g.target_for(from.x, from.y)
	var sd: float = -1.0 if tp.x > from.x else 1.0
	if d.hop > 0: sd = -d.sd
	var x: float = from.x + sd * K.dv_dist
	if x < 36.0 or x > g.W - 36.0:
		sd = -sd
		x = from.x + sd * K.dv_dist
	d.sd = sd
	d.from = from
	d.to = Vector2(clampf(x, 36.0, g.W - 36.0), clampf(from.y + g.rng.randf_range(-10.0, 16.0), 62.0, 104.0))
	var v: Vector2 = d.to - d.from
	_marker(g, d.from.x, d.from.y, v.angle(), K.dv_warn + K.dv_move + K.dv_ghost, "x-dodge", {"len": v.length()})
	g.efx("cyan-band", from.x, from.y, {"a": 0.8, "sc": 0.5})

## 잔상 i 의 자리 (지나온 길 위에 고르게. 도착한 자리에는 두지 않는다)
static func _ghost_at(a: Vector2, b: Vector2, i: int) -> Vector2:
	return a.lerp(b, float(i) / K.dv_n)

## 잔상이 깨지며 한 발씩 쏜다 (잔상이 깜빡이는 dv_ghost 초가 예고)
static func _dodge_shatter(g, e, a: Vector2, b: Vector2) -> void:
	P.later(g, e, K.dv_move + K.dv_ghost, func(g2, _e2):
		for i in K.dv_n:
			var q: Vector2 = _ghost_at(a, b, i)
			var tp = g2.target_for(q.x, q.y)
			g2.shoot(q.x, q.y, atan2(tp.y - q.y, tp.x - q.x), K.dv_sp, "packet:red")
			g2.efx("efx-flash-red", q.x, q.y, {"sc": 0.45})
		g2.sfx("pop", 0.3, 0.3, true))

## 회피 그리기 (표시 광선 "x-dodge": x,y 떠난 자리, ang·len 갈 자리, t 지난 시간). 몸 뒤에 그린다
static func _draw_dodge(c: CanvasItem, g, e, b) -> void:
	var B: Dictionary = g.A.bosses[e.def.id].sheet
	var src: Rect2 = g.A.boss_src(B, g.boss_frame(e))
	var ds: Vector2 = g.A.boss_size(B)
	var a0 := Vector2(b.x, b.y)
	var a1: Vector2 = a0 + Vector2.from_angle(b.ang) * b.len
	var n := 6   # 가로 줄로 잘라 어긋나게 (지직거림)
	var slices := func(q: Vector2, col: Color, jit: float, seed: float):
		for s in n:
			var jx: float = sin(g.time * 31.0 + s * 2.3 + seed) * jit
			var sr := Rect2(src.position + Vector2(0.0, src.size.y * s / n), Vector2(src.size.x, src.size.y / n))
			var dr := Rect2(q + D.off - ds / 2.0 + Vector2(jx, ds.y * s / n), Vector2(ds.x, ds.y / n))
			c.draw_texture_rect_region(B.white, dr, sr, col)
	if b.t < K.dv_warn:
		# 예고: 몸 위로 청록·진홍 어긋난 그림자, 갈 자리에 깜빡이는 윤곽과 점선
		var k: float = b.t / K.dv_warn
		slices.call(a0 + Vector2(-2.0, 0.0), Color(Color(CYAN), 0.35 + 0.3 * k), 3.0, 0.0)
		slices.call(a0 + Vector2(2.0, 0.0), Color(Color(RED), 0.35 + 0.3 * k), 3.0, 1.7)
		_dash(c, a0, a1, Color(1.0, 0.6, 0.7, 0.3 + 0.5 * k), 1.0, 3.0, 3.0, -b.t * 60.0)
		if int(b.t * 24.0) % 2 == 0: slices.call(a1, Color(Color(RED), 0.25 + 0.35 * k), 1.0, 3.1)
		return
	var tg: float = b.t - K.dv_warn
	var left: float = K.dv_warn + K.dv_move + K.dv_ghost - b.t
	for i in K.dv_n:
		if tg < K.dv_move * float(i) / K.dv_n: continue   # 지나간 자리부터 차례로 남는다
		var q: Vector2 = _ghost_at(a0, a1, i)
		var al: float = 0.5
		var jit := 0.8
		if left < 0.25:   # 깨지기 직전: 빠르게 깜빡이며 하얗게
			al = 0.85 if int(b.t * 30.0) % 2 == 0 else 0.25
			jit = 3.0
		var col: Color = Color(CYAN) if i % 2 == 0 else Color(RED)
		if left < 0.25: col = col.lerp(Color.WHITE, 0.6)
		slices.call(q, Color(col, al), jit, i * 1.3)
		var gk: float = al * 0.5
		D.glow.append([B.white, src, Rect2(-ds / 2.0, ds), Transform2D(0.0, q + D.off), Color(col.r * gk, col.g * gk, col.b * gk)])

var boss := {
	"id": "cyan_rift", "name": "균열의 시안", "title": "최고 권한자", "color": RED, "music": "boss-cyan_rift",
	"music_phase": {2: "boss-cyan_rift-2"},   # 드래그 앤 드롭부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐·균열의 코하쿠와 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000, "rim": "ff3a5a",
	"phase_names": ["감시망", "루트 권한: 삭제", "드래그 앤 드롭", "관리자 방화벽"],
	"phases": [
		# 1) 감시망: 드론 포착 사격 + 오류 창 쏟아붓기 + 권한 고리
		func(g, e):
			P.run_later(g, e)
			if not e.cd.has("l"): e.cd["l"] = K.lk_first
			if P.tick(g, e, "l", K.lk_iv): lock(g, e)
			if not e.cd.has("d"): e.cd["d"] = K.dp_first
			if P.tick(g, e, "d", K.dp_iv): dump(g, e)
			if P.tick(g, e, "r", K.rg_iv):
				e.v.ro = e.v.get("ro", 0.0) + 0.37
				P.charged_ring(g, e.x, e.y, K.rg_n, K.rg_sp, e.v.ro, "packet:pink", K.rg_t)
			if P.tick(g, e, "rw", K.rw1_iv): rewind_ring(g, e),
		# 2) 루트 권한: 삭제 — 격자 칸 삭제 + 복사-붙여넣기 부채·되감기 고리 (번갈아). 보스는 위 가운데에 앉아 있다
		func(g, e):
			P.run_later(g, e)
			e.v.pos = Vector2(g.W / 2, 74.0)
			if not e.cd.has("e"): e.cd["e"] = K.er_first
			if P.tick(g, e, "e", K.er_iv): erase(g, e)
			if not e.cd.has("c"): e.cd["c"] = K.cp_first
			if P.tick(g, e, "c", K.cp_iv):
				if int(e.v.get("ck", 0)) % 2 == 0: copy_fan(g, e)
				else: rewind_ring(g, e),
		# 3) 드래그 앤 드롭: 탄 덩어리를 끌어다 놓는다 + 커서 왕관
		func(g, e):
			P.run_later(g, e)
			if not e.cd.has("g"): e.cd["g"] = K.dg_first
			if P.tick(g, e, "g", K.dg_iv): drag_block(g, e)
			if P.tick(g, e, "r", K.r3_iv):
				e.v.ro = e.v.get("ro", 0.0) + PI / K.r3_n
				P.charged_ring(g, e.x, e.y, K.r3_n, K.r3_sp, e.v.ro, "packet:cyan", 0.4)
			var nk: int = int(e.v.get("cn", 0))
			if e.pt >= K.cr_first + nk * K.cr_iv:
				e.v.cn = nk + 1
				crown_fire(g, e, nk)
			if P.tick(g, e, "l3", K.lk3_iv): lock(g, e)
			if P.tick(g, e, "c3", K.cp3_iv): copy_fan(g, e)
			zone_step(g, e, 0)
			dodge_step(g, e, 0),
		# 4) 관리자 방화벽: 세 겹 방화벽 + 드론 포착 + 지워진 데이터 고리. 바닥은 강제 종료
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			e.v.pos = Vector2(g.W / 2, 72.0)
			if not e.cd.has("w"): e.cd["w"] = K.fw_first
			if P.tick(g, e, "w", K.fw_iv): firewall(g, e)
			if P.tick(g, e, "r", K.r4_iv):
				e.v.ro = e.v.get("ro", 0.0) + PI / K.r4_n
				P.charged_ring(g, e.x, e.y, K.r4_n, K.r4_sp, e.v.ro, "packet:dark", 0.45)
			if not e.cd.has("l"): e.cd["l"] = K.lk_first + 0.6
			if P.tick(g, e, "l", K.lk4_iv): lock(g, e)
			zone_step(g, e, 1)
			dodge_step(g, e, 1),
	],
	"draw_back": func(c, g, e): draw_rift(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출: 다음 권한이 열린다 (한 번씩). 뒤의 균열은 draw_rift 가 벌린다
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("efx-flash-red", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
	for i in 2: g.efx("cyan-band", g.W / 2, 110.0 + i * 140.0 + g.vrng.randf() * 40.0, {"a": 0.9})
	match e.phase:
		1:   # 삭제: 오류 창이 겹겹이 뜨고 균열이 찢어진다
			for i in 3: CY._window(g, 60.0 + i * 75.0, 170.0 + (i % 2) * 40.0, 0.5, "-err")
			g.efx("efx-rift-tear", e.x, e.y + 30.0, {"rot": 1.2, "sc": 1.4, "sp": 0.5, "col": "ffb0c0"})
		2:   # 드래그 앤 드롭: 커서가 딸깍
			g.efx("cyan-click", 0.0, 0.0, {"follow": e.id, "sc": 2.4})
			g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.0})
		3:   # 관리자 방화벽: 양쪽 포트가 열린다
			for sd in [-1.0, 1.0]: g.efx("cyan-port", g.W / 2 + sd * 110.0, 260.0, {"flip": sd < 0, "sc": 1.4})
			g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "sc": 0.9})

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
## 점선 (phase 만큼 흘러간다)
static func _dash(c: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1.0, on := 3.0, gap := 2.0, phase := 0.0) -> void:
	var L: float = a.distance_to(b)
	if L < 0.5: return
	var d: Vector2 = (b - a) / L
	var s: float = fposmod(phase, on + gap) - (on + gap)
	while s < L:
		var s0: float = maxf(s, 0.0)
		var s1: float = minf(s + on, L)
		if s1 > s0: c.draw_line(a + d * s0 + D.off, a + d * s1 + D.off, col, w)
		s += on + gap

## 큰 커서 (끝이 (0,0), 왼쪽 위를 가리키는 화살표). 진홍 몸에 검은 테, 흰 모서리
static func _cursor(c: CanvasItem, q: Vector2, sc: float, a: float) -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 13), Vector2(3.2, 10), Vector2(5.6, 15), Vector2(7.6, 14), Vector2(5.2, 9), Vector2(9.2, 9)])
	var out := PackedVector2Array()
	for p in pts: out.append(q + D.off + p * sc)
	var ol := out.duplicate()
	ol.append(out[0])
	c.draw_colored_polygon(out, Color(Color(RED), a))
	c.draw_polyline(ol, Color(0.04, 0.0, 0.02, a), 1.6)
	c.draw_line(out[0], out[1], Color(1.0, 0.85, 0.9, a), 1.0)
	var gc := Color(0.4 * a, 0.03 * a, 0.08 * a)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_colored_polygon(out, gc))

## 감시 드론: 검은 몸, 진홍 테, 빨간 눈 (lit 이면 포착 중이라 눈이 커지고 빛난다)
static func _drone(c: CanvasItem, g, q: Vector2, lit: float, a: float) -> void:
	var p: Vector2 = q + D.off
	var body := PackedVector2Array()
	for i in 16:
		var t: float = i * TAU / 16.0
		body.append(p + Vector2(cos(t) * 8.0, sin(t) * 4.6))
	c.draw_colored_polygon(body, Color(0.05, 0.02, 0.05, a))
	var ol := body.duplicate()
	ol.append(body[0])
	c.draw_polyline(ol, Color(Color(RED).darkened(0.1), 0.9 * a), 1.0)
	# 날개(회전익): 좌우로 깜빡이는 짧은 선
	var fl: float = 0.5 + 0.5 * sin(g.time * 40.0 + q.x)
	for sd in [-1.0, 1.0]:
		c.draw_line(p + Vector2(sd * 5.0, -5.0), p + Vector2(sd * (5.0 + 5.0 * fl), -5.5), Color(1.0, 0.8, 0.85, 0.6 * a), 1.0)
		c.draw_line(p + Vector2(sd * 4.0, -3.5), p + Vector2(sd * 5.0, -5.0), Color(0.3, 0.1, 0.15, a), 1.0)
	var er: float = 2.0 + 1.0 * lit
	c.draw_circle(p, er, Color(Color(RED), a))
	c.draw_circle(p, 0.9 + 0.4 * lit, Color(1, 1, 1, a))
	var gk: float = (0.25 + 0.45 * lit) * a
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(p, 5.0 + 3.0 * lit, Color(gk, gk * 0.1, gk * 0.18), true, -1.0, true))

## 조준선과 조준경 (x-lock): 드론에서 기체 자리로 점선, 끝에 네 꺾쇠가 돌며 조여 든다. 다 조이면 선이 또렷해진다
static func _draw_lock(c: CanvasItem, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var a0 := Vector2(b.x, b.y)
	var d: Vector2 = Vector2.from_angle(b.ang)
	var tgt: Vector2 = a0 + d * b.len
	var col := Color(RED)
	if k > 0.82:
		c.draw_line(a0 + D.off, tgt + d * 600.0 + D.off, Color(col, 0.35 + 0.4 * sin(g.time * 50.0) * 0.5 + 0.2), 1.0)
		c.draw_line(a0 + D.off, tgt + D.off, Color(1.0, 0.7, 0.75, 0.9), 1.0)
	else:
		_dash(c, a0, tgt, Color(col, 0.35 + 0.45 * k), 1.0, 3.0, 2.0, -b.t * 40.0)
		_dash(c, tgt, tgt + d * 600.0, Color(col, 0.15 + 0.15 * k), 1.0, 2.0, 4.0, -b.t * 40.0)
	var s: float = lerpf(16.0, 6.0, ease(k, 0.6))
	var rot: float = (1.0 - k) * PI / 2.0
	for i in 4:
		var ang: float = rot + PI / 4.0 + i * PI / 2.0
		var cq: Vector2 = tgt + Vector2.from_angle(ang) * s * 1.2
		var u: Vector2 = Vector2.from_angle(ang + PI * 0.75) * 4.0
		var v: Vector2 = Vector2.from_angle(ang - PI * 0.75) * 4.0
		c.draw_line(cq + D.off, cq + u + D.off, Color(col, 0.6 + 0.4 * k), 1.0)
		c.draw_line(cq + D.off, cq + v + D.off, Color(col, 0.6 + 0.4 * k), 1.0)
	if int(b.t * 12.0) % 2 == 0: c.draw_rect(Rect2(tgt.x - 0.5 + D.off.x, tgt.y - 0.5 + D.off.y, 1.0, 1.0), Color(1, 1, 1, 0.9))

## 삭제 칸 (x-erase): 예고 동안은 진홍 테 안이 위에서부터 진행 막대처럼 지워지고(훑는 선), 판정 동안은 진홍 격자가 박힌 검은 칸.
## 색수차(청록·분홍)로 흔들린다
static func _draw_erase(c: CanvasItem, g, b) -> void:
	var hw: float = b.width / 2.0
	var r := Rect2(b.x - hw + D.off.x, b.y + D.off.y, b.width, b.len)
	var col := Color(RED)
	if b.t < b.warn:
		var k: float = b.t / b.warn
		c.draw_rect(r, Color(col, 0.05 + 0.05 * k))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * k)), Color(col, 0.1 + 0.16 * k))
		var sy: float = r.position.y + r.size.y * k
		c.draw_line(Vector2(r.position.x, sy), Vector2(r.end.x, sy), Color(1.0, 0.6, 0.7, 0.9), 1.0)
		var blink: float = 0.55 + 0.45 * sin(b.t * (12.0 + 30.0 * k))
		c.draw_rect(r, Color(col, (0.35 + 0.5 * k) * blink), false, 1.0)
		# 귀퉁이 꺾쇠
		for q in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			var sx: float = 1.0 if q.x < r.get_center().x else -1.0
			var sy2: float = 1.0 if q.y < r.get_center().y else -1.0
			c.draw_line(q, q + Vector2(sx * 6.0, 0.0), Color(1.0, 0.75, 0.8, 0.8), 1.0)
			c.draw_line(q, q + Vector2(0.0, sy2 * 6.0), Color(1.0, 0.75, 0.8, 0.8), 1.0)
		if b.warn - b.t < 0.1: c.draw_rect(r, Color(1.0, 0.85, 0.9, 0.35))
		return
	var k2: float = (b.t - b.warn) / b.life
	var a: float = clampf((1.0 - k2) / 0.35, 0.0, 1.0)
	var j: float = (sin(g.time * 70.0 + b.x) * 1.0)
	c.draw_rect(r, Color(0.06, 0.0, 0.03, 0.9 * a))
	var step: float = r.size.x / 5.0
	for i in range(1, 5):
		c.draw_line(Vector2(r.position.x + i * step, r.position.y), Vector2(r.position.x + i * step, r.end.y), Color(col, 0.45 * a), 1.0)
		c.draw_line(Vector2(r.position.x, r.position.y + i * step), Vector2(r.end.x, r.position.y + i * step), Color(col, 0.45 * a), 1.0)
	c.draw_rect(Rect2(r.position + Vector2(-1.0 + j, 0.0), r.size), Color(Color(CYAN), 0.45 * a), false, 1.0)
	c.draw_rect(Rect2(r.position + Vector2(1.0 - j, 0.0), r.size), Color(Color(PINK), 0.45 * a), false, 1.0)
	c.draw_rect(r, Color(1.0, 0.35, 0.45, a), false, 1.5)
	if b.t - b.warn < 0.08: c.draw_rect(r, Color(1.0, 0.75, 0.82, 0.45))   # 지워지는 순간 번쩍
	var gr: Rect2 = r
	var gk: float = 0.35 * a
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_rect(gr.grow(2.0), Color(gk, gk * 0.08, gk * 0.15), false, 4.0))

## 끌기 미리보기 (x-drag): 덩어리가 지나갈 띠(흐르는 꺾쇠)와 놓일 자리의 점선 상자
static func _draw_drag(c: CanvasItem, g, b) -> void:
	var k: float = clampf(b.t / (K.dg_aim * 0.6), 0.0, 1.0)
	var a0 := Vector2(b.x, b.y)
	var d: Vector2 = Vector2.from_angle(b.ang)
	var n := Vector2(-d.y, d.x)
	var tgt: Vector2 = a0 + d * b.len
	var hw: float = b.width / 2.0
	var col := Color(RED)
	var pulse: float = 0.5 + 0.5 * sin(b.t * 14.0)
	var band := PackedVector2Array([a0 + n * hw + D.off, tgt + n * hw + D.off, tgt - n * hw + D.off, a0 - n * hw + D.off])
	c.draw_colored_polygon(band, Color(col, (0.06 + 0.05 * pulse) * k))
	_dash(c, a0 + n * hw, tgt + n * hw, Color(col, 0.5 * k), 1.0, 3.0, 3.0, b.t * 30.0)
	_dash(c, a0 - n * hw, tgt - n * hw, Color(col, 0.5 * k), 1.0, 3.0, 3.0, b.t * 30.0)
	# 흐르는 꺾쇠 (끌려갈 방향)
	var s: float = fmod(b.t * 60.0, 14.0)
	while s < b.len:
		var q: Vector2 = a0 + d * s
		c.draw_line(q - d * 3.0 + n * 3.0 + D.off, q + D.off, Color(1.0, 0.6, 0.7, 0.55 * k), 1.0)
		c.draw_line(q - d * 3.0 - n * 3.0 + D.off, q + D.off, Color(1.0, 0.6, 0.7, 0.55 * k), 1.0)
		s += 14.0
	# 놓일 자리: 덩어리 크기의 점선 상자
	var bw: float = (K.dg_cols - 1) * K.dg_dx + 12.0
	var bh: float = (K.dg_rows - 1) * K.dg_dx + 12.0
	var rr := Rect2(tgt - Vector2(bw, bh) / 2.0, Vector2(bw, bh))
	c.draw_rect(Rect2(rr.position + D.off, rr.size), Color(col, (0.12 + 0.1 * pulse) * k))
	var ph: float = b.t * 20.0
	_dash(c, rr.position, Vector2(rr.end.x, rr.position.y), Color(1.0, 0.7, 0.78, k), 1.0, 3.0, 2.0, ph)
	_dash(c, Vector2(rr.end.x, rr.position.y), rr.end, Color(1.0, 0.7, 0.78, k), 1.0, 3.0, 2.0, ph)
	_dash(c, rr.end, Vector2(rr.position.x, rr.end.y), Color(1.0, 0.7, 0.78, k), 1.0, 3.0, 2.0, ph)
	_dash(c, Vector2(rr.position.x, rr.end.y), rr.position, Color(1.0, 0.7, 0.78, k), 1.0, 3.0, 2.0, ph)

## 끌리는 덩어리: 태그 "Rdg" 탄들을 묶어, 나이(b.t)에 따라 선택 상자를 끌어 그리고(커서가 귀퉁이를 끈다) → 커서가 상자를 잡고 끌고 → 놓는다
static func _draw_blocks(c: CanvasItem, g) -> void:
	var gs := {}
	for b in g.bul:
		if b.dead or not b.tag.begins_with("Rdg"): continue
		if not gs.has(b.tag): gs[b.tag] = {"lo": Vector2(b.x, b.y), "hi": Vector2(b.x, b.y), "t": b.t}
		var gg: Dictionary = gs[b.tag]
		gg.lo = Vector2(minf(gg.lo.x, b.x), minf(gg.lo.y, b.y))
		gg.hi = Vector2(maxf(gg.hi.x, b.x), maxf(gg.hi.y, b.y))
	for tg in gs:
		var gg: Dictionary = gs[tg]
		var rr := Rect2(gg.lo - Vector2(6, 6), gg.hi - gg.lo + Vector2(12, 12))
		var t: float = gg.t
		var col := Color(1.0, 0.7, 0.78)
		if t < K.dg_sel:
			# 선택 상자를 왼쪽 위에서 오른쪽 아래로 끌어 그린다
			var k: float = ease(clampf(t / (K.dg_sel * 0.85), 0.0, 1.0), 0.5)
			var end: Vector2 = rr.position + rr.size * k
			var r2 := Rect2(rr.position, end - rr.position)
			c.draw_rect(Rect2(r2.position + D.off, r2.size), Color(Color(RED), 0.12))
			c.draw_rect(Rect2(r2.position + D.off, r2.size), Color(col, 0.8), false, 1.0)
			_cursor(c, end, 1.0, 1.0)
			continue
		var ph: float = g.time * 16.0
		c.draw_rect(Rect2(rr.position + D.off, rr.size), Color(Color(RED), 0.1))
		_dash(c, rr.position, Vector2(rr.end.x, rr.position.y), col, 1.0, 3.0, 2.0, ph)
		_dash(c, Vector2(rr.end.x, rr.position.y), rr.end, col, 1.0, 3.0, 2.0, ph)
		_dash(c, rr.end, Vector2(rr.position.x, rr.end.y), col, 1.0, 3.0, 2.0, ph)
		_dash(c, Vector2(rr.position.x, rr.end.y), rr.position, col, 1.0, 3.0, 2.0, ph)
		var held: float = K.dg_sel + K.dg_aim + K.dg_move
		if t < held + 0.12:
			# 커서가 상자 오른쪽 아래 귀퉁이를 잡고 있다 (끄는 동안 같이 움직인다. 탄에 가리지 않게 상자 밖으로)
			_cursor(c, rr.end - Vector2(2.0, 2.0), 1.15, 1.0)

## 표시 광선(조준선·삭제 칸·끌기 미리보기)과 끌리는 덩어리. 포착 중인 드론 자리 → 정도를 돌려준다 (니힐의 바닥 nihil_floor.gd 도 부른다)
static func marks(c: CanvasItem, g) -> Dictionary:
	var locking := {}
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-lock":
				_draw_lock(c, g, b)
				locking[Vector2(b.x, b.y)] = clampf(b.t / b.warn, 0.0, 1.0)
			"x-erase": _draw_erase(c, g, b)
			"x-drag": _draw_drag(c, g, b)
			"x-deny": _draw_deny_front(c, g, b)
	_draw_blocks(c, g)
	return locking

static func draw_fx(c: CanvasItem, g, e) -> void:
	var locking := marks(c, g)
	if e.state == "enter" or e.state == "leave": return
	var fade: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.8)
	# 감시 드론 (포착 중인 드론은 눈이 커진다)
	for i in DRONES.size():
		var lit: float = locking.get(DRONES[i], 0.0)
		var on: float = 1.0 if e.phase == 0 or e.phase == 3 else 0.35
		_drone(c, g, drone_at(g, i), lit, fade * maxf(on, lit))
	if e.state != "fight": return
	var tm: float = _tm(g, e)
	var kin: float = clampf(tm / 0.6, 0.0, 1.0)
	if e.phase == 2:
		# 커서 왕관: 막 쏜 커서는 잠깐 비었다가 다시 돋는다
		var kn: int = int(floor((tm - K.cr_first) / K.cr_iv))
		for slot in CROWN.size():
			var i: int = CROWN[slot]
			var since := 99.0
			if kn >= 0:
				var kl: int = kn - posmod(kn - slot, CROWN.size())
				if kl >= 0: since = tm - (K.cr_first + kl * K.cr_iv)
			var a: float = kin * clampf((since - 0.35) / 0.5, 0.0, 1.0)
			if a <= 0.0: continue
			var q: Vector2 = crown_at(e, i) + Vector2(0.0, sin(g.time * 3.0 + i) * 1.0)
			RY._spr(c, g, q, "cursor:red", 1.2, P.DOWN + (i - 2) * 0.22, a)

## 뒤에 그리는 것: 보라 균열(페이즈마다 벌어진다)과 진홍 회로 줄기, 둘레를 도는 작은 오류 창
static func draw_rift(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	for b in g.beams:
		if b.dead: continue
		if b.style == "x-dodge": _draw_dodge(c, g, e, b)
		elif b.style == "x-deny": _draw_deny_back(c, g, b)
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	var ctr := Vector2(e.x, e.y + 6.0)
	var w: float = [1.0, 2.0, 3.2, 4.6][clampi(e.phase, 0, 3)]
	if e.phase == 3 and e.hp / e.mx < 0.12: w = 7.0
	if e.state == "shift": w += sin(e.st * 6.0) * 1.5 + e.st * 1.2
	# 진홍 회로: 몸에서 바깥으로 꺾여 뻗는 줄 (천천히 빛이 흐른다)
	for i in 6:
		var ang: float = -PI / 2.0 + (i - 2.5) * 0.55
		var p0: Vector2 = ctr + Vector2.from_angle(ang) * 18.0
		var p1: Vector2 = p0 + Vector2.from_angle(ang) * 22.0
		var p2: Vector2 = p1 + Vector2(signf(cos(ang)) * 14.0, 0.0)
		var col := Color(Color(RED), 0.3 * a)
		c.draw_line(p0 + D.off, p1 + D.off, col, 1.0)
		c.draw_line(p1 + D.off, p2 + D.off, col, 1.0)
		var u: float = fposmod(g.time * 0.8 + i * 0.37, 1.0)
		var q: Vector2 = p0.lerp(p1, u * 2.0) if u < 0.5 else p1.lerp(p2, (u - 0.5) * 2.0)
		c.draw_rect(Rect2(q.x - 0.5 + D.off.x, q.y - 0.5 + D.off.y, 1.5, 1.5), Color(1.0, 0.6, 0.7, 0.8 * a))
	# 보라 균열: 비스듬히 갈라진 금. 속은 어둡고 테는 보라 + 흰 심지
	var dir := Vector2(cos(-1.15), sin(-1.15))
	var nrm := Vector2(-dir.y, dir.x)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 11:
		var t: float = -1.0 + 2.0 * i / 10.0
		var jig: float = (3.0 if i % 2 else -3.0) * (0.5 + 0.5 * sin(i * 1.9))
		var hw: float = w * sqrt(maxf(0.0, 1.0 - t * t)) + 0.4
		var base: Vector2 = ctr + dir * t * 58.0 + nrm * jig + D.off
		left.append(base + nrm * hw)
		right.append(base - nrm * hw)
	var poly := left.duplicate()
	for i in range(10, -1, -1): poly.append(right[i])
	c.draw_colored_polygon(poly, Color(0.05, 0.0, 0.1, 0.85 * a))
	var vc := Color(Color(VIO), (0.6 + 0.15 * sin(g.time * 3.0)) * a)
	c.draw_polyline(left, vc, 1.5)
	c.draw_polyline(right, vc, 1.5)
	c.draw_polyline(left, Color(1.0, 0.9, 1.0, 0.5 * a), 0.6)
	var gk: float = 0.35 * a
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(left, Color(gk * 0.7, gk * 0.4, gk), 5.0)
		c2.draw_polyline(right, Color(gk * 0.7, gk * 0.4, gk), 5.0))
	# 둘레를 도는 작은 빨간 오류 창 셋 (보기용)
	for i in 3:
		var t2: float = g.time * 0.45 + i * TAU / 3.0
		var q2 := Vector2(e.x + cos(t2) * 52.0, e.y + 10.0 + sin(t2) * 18.0)
		var za: float = (0.35 + 0.25 * sin(t2)) * a
		var r := Rect2(q2.x - 7.0 + D.off.x, q2.y - 5.0 + D.off.y, 14.0, 10.0)
		c.draw_rect(r, Color(0.12, 0.02, 0.05, za))
		c.draw_rect(Rect2(r.position, Vector2(14.0, 2.0)), Color(Color(RED), za * 1.4))
		c.draw_rect(r, Color(1.0, 0.5, 0.6, za * 1.2), false, 1.0)
		c.draw_line(Vector2(r.position.x + 3.0, r.position.y + 5.0), Vector2(r.position.x + 11.0, r.position.y + 5.0), Color(1.0, 0.7, 0.75, za), 1.0)
