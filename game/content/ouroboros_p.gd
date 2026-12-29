# 우로보로스 — 용왕. 용암 용의 둥지 서열 1위. 서양 드래곤이고, 균열과 상관없이 순수하게 강하다. 느긋하고 여유로운 한량.
# 꽁꽁 싸맨 북방 귀족 차림(털모자, 검정·금 긴 외투). 상징은 '제 꼬리를 문 뱀'.
# 키트: 고리뱀(제 꼬리를 문 작은 뱀 고리가 양옆에서 번갈아 굴러 나가 적을 쫓아가 물고, 주인에게 돌아온다) /
#       용왕의 숨결(느긋하게 내쉬는 금빛 숨결 덩이가 곧게 올라가며 적을 꿰뚫는다. 가까울수록 셈) /
#       고유 구조 '여유'(멈춰 있을 때만 차고, 움직이면 평소든 저속이든 천천히 준다. 대시하면 다 쏟는다. 찰수록 숨결이 크고 진해진다.
#       기체 둘레의 뱀 고리가 여유만큼 이어지고, 가득 차면 제 꼬리를 문다) /
#       날갯짓 도약(검은 날개를 한 번 치고 뛰어오른다. 날갯짓 바람이 떠난 자리 둘레의 적을 친다) /
#       버스트 '순환의 종점'(검은 비늘의 뱀 고리가 기체 둘레에서 넓어지며 닿는 투사체를 전부 삼킨다: 적 탄, 제 탄, 아군의 탄.
#       삼킬수록 고리가 굵어지고 꼬리부터 금빛이 차오른다. 마지막에 용의 턱이 위아래에서 닫혀 화면째 삼키고,
#       한 박자 뒤 제 꼬리를 문 금빛 고리가 번쩍이며 화면의 적 모두에게 삼킨 만큼 돌려준다. 최소 피해는 없다).
# 담뱃대·연기·금화는 쓰지 않는다(사용자 확정). 용의 숨결·발톱·날개(바람)·꼬리·꼬리 문 뱀 고리만 쓴다.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 탄과 평소 이펙트는 코드로 그리고 터짐은 공용 efx-pop-gold 를 쓴다.
# 버스트는 도트(assets/characters/ouroboros-maw-*.png, scripts/make-ouro-art.py 가 만든다)와 pixelfx 시트(fx/dsrl/ouro-*.js)로 그린다.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·취약은 g.hurt·g.vuln 이 호스트에서만 준다. 탄을 지우는 것은 g.block_bullet.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
# 버스트 '순환의 종점'의 도트 그림 (scripts/make-ouro-art.py 가 만든다. 2배 밀도)
const T_SCALE = preload("res://assets/characters/ouroboros-maw-scale.png")   # 24×48: 위 칸 검은 비늘, 아래 칸 금빛 비늘
const T_HEAD = preload("res://assets/characters/ouroboros-maw-head.png")     # 70×116: 위 칸 검은 머리, 아래 칸 금빛 머리 (오른쪽을 본다)
const T_RING = preload("res://assets/characters/ouroboros-maw-ring.png")     # 336×336: 제 꼬리를 문 금빛 고리
const T_UPPER = preload("res://assets/characters/ouroboros-maw-upper.png")   # 540×600: 위턱
const T_LOWER = preload("res://assets/characters/ouroboros-maw-lower.png")   # 540×600: 아래턱
const GOLD := Color("ffd45a")        # 외투의 금, 숨결 본색
const PALE := Color("fff2c0")        # 달아오른 흰 금
const AMBER := Color("ff9a2e")       # 숨결 가장자리
const INK := Color("15101c")         # 검은 비늘
const EYE := Color("ff5a3a")         # 뱀의 눈

var id := "ouroboros"
var name := "우로보로스"
var title := "용왕"
var asset := "ouroboros"       # assets/characters/ouroboros-sheet.png (없으면 임시 실루엣)
var color := Color("e8b84a")
var unlock := true
var unlock_all := ["igna", "aurelia", "turtle", "phoenix"]   # 용의 둥지 보스 전부를 각 한 번 이상 쓰러뜨리면 해금 (index.gd 의 unlock_left)
var burst_name := "순환의 종점"
# 대시: 날갯짓 도약 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "leap"}

# ── 기본: 고리뱀. gap 초마다 양옆(dx, dy)에서 번갈아 하나씩. sp0 으로 바깥으로 구르다 hot 초 뒤 acc 로 sp 까지, turn0 → turn 으로 쫓는다.
#    처음 방향은 위에서 바깥으로 kick(저속이면 focus). 문 뒤에는 판정 없는 고리가 back_sp 로 주인에게 돌아온다(보기용) (임시값)
const RING := {"gap": 0.25, "dmg": 7.7, "sp0": 150.0, "sp": 460.0, "acc": 1700.0, "turn0": 1.6, "turn": 7.0, "hot": 0.09,
	"kick": 0.55, "focus": 0.14, "range": 340.0, "life": 2.2, "dx": 12.0, "dy": -6.0, "r": 4.0, "back_sp": 400.0, "back_t": 0.7}
# ── 보조: 용왕의 숨결. gap 초마다 입(mouth 위)에서 숨결 덩이 하나가 sp 로 곧게 올라간다(좌우로 sway 만큼 살랑인다).
#    곧게 가되 가까운 적(range) 쪽으로 turn 만큼 느긋하게 휜다. 적 pen+1 명을 꿰뚫는다(적마다 한 번). 피해는 날아간 거리 d0 까지 near, d1 부터 near × far (가까울수록 셈). 덩이는 날아가며 grow 배까지 커진다(처음 크기는 r_max 까지) (임시값)
const BREATH := {"gap": 0.24, "near": 8.4, "far": 0.74, "d0": 100.0, "d1": 280.0, "sp": 300.0, "r": 4.4, "grow": 0.4, "life": 1.45,
	"pen": 3, "mouth": 17.0, "sway": 0.045, "turn": 1.2, "range": 320.0, "r_max": 8.5}
# ── 고유 구조 '여유' (0~1, 사용자 확정 규칙). 멈춰 있을 때(빠르기 still 아래)만 fill 초에 가득 차고, 움직이면 평소 이동이든
#    저속 이동이든 같은 빠르기로 drain 초에 걸쳐 준다. 대시를 쓰면 0 이 된다(용왕의 여유가 걸려 있으면 그대로).
#    가득 찼을 때 숨결 피해 +dmg, 크기 +size (수치는 임시값)
const EASE := {"fill": 1.0, "drain": 3.0, "still": 6.0, "dmg": 0.35, "size": 0.4, "start": 0.5}
# ── 대시: 날갯짓 도약. 떠나는 자리 둘레 r 안의 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const FLAP := {"dmg": 26.0, "r": 30.0}
# ── 버스트 '순환의 종점' (전부 임시값)
#   ① 고리: 검은 비늘의 뱀이 제 꼬리를 문 채 기체 둘레를 돈다. 반지름 r0 → r1 로 넓어진다(dur × grow 초에 다 넓어지고, 그 뒤로는 그대로 돈다).
#      고리(굵기의 절반 + band)에 닿은 것을 전부 삼킨다: 적 탄(하나에 per), 제 탄과 아군의 탄(그 탄의 피해를 그대로 품는다).
#      고리에 닿은 적에게는 초당 touch 의 약한 피해(tick 초마다). 삼킬수록 고리가 굵어지고(w0 → w1) 꼬리부터 금빛이 차오른다.
#   ② 한입: dur 초 뒤 용의 턱이 위아래에서 닫힌다(close 초). 닫히는 순간 남은 적 탄을 지우고(삼킨 양에는 안 들어간다),
#      dark 초 뒤 꼬리를 문 금빛 고리가 번쩍이며 화면의 적 모두에게 '삼킨 적 탄 × per (cap 까지) + 품은 탄 피해 × own_k'.
#   최소 피해는 없다: 아무것도 못 삼키면 품은 제 탄만 돌아온다. after 는 번쩍임이 사라지는 시간, inv 는 그 뒤의 무적 여유.
const BU := {"dur": 2.4, "grow": 0.75, "r0": 18.0, "r1": 64.0, "band": 3.0, "w0": 11.0, "w1": 20.0, "spin": 2.3, "touch": 12.0, "tick": 0.2,
	"per": 21.0, "cap": 600.0, "own_k": 1.1, "close": 0.34, "dark": 0.3, "after": 0.85, "inv": 0.5}
const MOTE_T := 0.45   # 삼킨 빛이 고리로 빨려드는 시간 (보기용)

# ── 고유 강화 수치 (임시값)
const JOR := {"gap": 0.5, "dmg": 18.8, "pen": 2, "r": 7.0, "sc": 1.9, "sp": 400.0, "turn": 5.5}             # 세계뱀: 큰 고리 하나가 꿰뚫는다
const COIL := {"n": 3, "iv": 0.11, "k": 0.08}                                                              # 똬리: 문 적을 감아 n 번 더 조인다
const FANG := {"max": 5, "t": 2.5, "k": [0.03, 0.045]}                                                       # 이빨 자국: 같은 적을 물수록 고리 피해가 는다
const LONG := {"size": 1.2, "far": 0.84, "gap": 0.92}                                                      # 긴 숨
const GALE := {"r": 1.5, "dmg": 1.15, "pen": 6}                                                              # 날개바람: 넓게 번지는 숨결
const KING := {"sp": 1.7, "far": 0.92, "dmg": 1.0, "r": 0.8}                                                  # 용왕의 불: 좁고 빠르고 멀어도 거의 약해지지 않는다
const CLAW := {"gap": 0.7, "dmg": 3.0, "range": 100.0, "t": 2.0, "k": 0.04}                                  # 발톱: 가까운 적을 할퀸다
const HUN := {"cap": 1.25, "dur": 1.25}                                                                                    # 끝없는 허기: 삼킬 수 있는 적 탄의 상한이 늘고, 고리가 더 오래 돈다
const ROAR := {"r": 1.2, "grow": 0.55, "touch": 2.0}                                                         # 포효: 고리가 더 넓게, 더 빨리 퍼진다
const MAJ := {"t0": 2.0, "t": 9.0, "k": 0.78}                                                                # 용왕의 여유: 한입 뒤 삼킨 양만큼(t0~t 초) 여유가 가득
const TAIL := {"r": 34.0, "dmg": 22.0, "t": 0.26}                                                            # 꼬리 후리기
const GUST := {"r": 1.4, "cd": 0.8}                                                                          # 돌풍
const VENOM := {"k": 0.05}                                                                                   # 진화 맹독 숨결: 숨결도 이빨 자국을 남기고, 자국 하나마다 숨결 피해 +k (임시값)
# ── 상점 카드 (extras, 임시값)
# 굴렁쇠: 고리뱀 대신 gap 초마다 고리 하나(dmg). 문 고리는 튕겨 올랐다 떨어지고(옆으로 vx 까지, 떨어지는 빠르기 fall 까지),
#    catch 안에서 몸으로 받으면 바로 다시 던진다(re, 다시 던진 고리는 떨어지지 않는다). 한 번에 n 개까지 떨어진다
const HOOP := {"gap": 0.5, "dmg": 12.5, "re": 13.0, "sc": 1.35, "vx": 34.0, "up": 70.0, "g": 190.0, "fall": 175.0, "catch": 17.0, "n": 8}
# 새끼 뱀: 여유가 full 이상 찬 채 대시하면 떠난 자리에서 고리뱀 n 마리(하나 dmg)
const BROOD := {"full": 0.95, "n": 6, "dmg": 5.0}

var stats := {"speed": 148.0, "focus_speed": 66.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"음, 끝났나. 서두를 것 없다고 했잖나. 자, 돌아가서 한숨 자야겠군.\"", "lose": "\"허, 이거 참. 오랜만에 몸을 썼더니…… 조금만 누웠다 가지.\""}
var info := {
	"world": "용암 용의 둥지 하늘",
	"intro": "용의 둥지 서열 1위, 용왕. 제 꼬리를 문 뱀을 상징으로 삼는 오래된 용이다. 털모자와 검정·금 긴 외투로 꽁꽁 싸맨 채 좀처럼 모습을 드러내지 않고, 서열 다툼조차 느긋하게 내려다보기만 한다. 균열의 힘 따위는 빌린 적이 없다. 그저 강할 뿐이다. 무엇을 먹어도 맛을 느끼지 못하고 끝없이 허기만 진다. 균열이 계속 퍼지는 것이 걱정되어 모처럼 자리에서 일어났다.",
	"trait": "제 꼬리를 문 뱀 고리가 적을 쫓아가 물고 돌아온다. 멈춰 있으면 '여유'가 차 숨결이 크고 진해진다. 움직이면 천천히 줄고, 대시하면 다 쏟는다.",
	"skills": [
		["기본 공격", "고리뱀. 제 꼬리를 문 작은 뱀 고리가 양옆에서 번갈아 굴러 나가 적을 쫓아가 물고, 주인에게 돌아온다."],
		["보조", "용왕의 숨결. 느긋하게 내쉬는 금빛 숨결이 곧게 올라가며 적을 꿰뚫는다. 가까울수록 세다. 멈춰 있으면 '여유'가 차서 숨결이 크고 진해진다(움직이면 천천히 줄고, 대시하면 다 쏟는다)."],
		["버스트", "순환의 종점. 검은 뱀 고리가 둘레로 넓어지며 닿는 탄을 전부 삼킨다. 적의 탄도, 제 탄도, 아군의 탄도. 삼킬수록 고리에 금빛이 차오르고, 마지막에 용의 턱이 화면째 삼킨 뒤 삼킨 만큼 화면의 적 모두에게 돌려준다. 삼킨 것이 없으면 피해도 없다."],
		["대시", "날갯짓 도약. 검은 날개를 한 번 치고 뛰어오른다. 날갯짓 바람이 떠난 자리 둘레의 적을 친다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "jormun", "branch": "기본 · 변형", "name": "세계뱀", "max": 1, "cat": "atk", "excl": ["coil", "ouroboros_hoop"],
			"desc": func(_lv): return "고리뱀 대신 %.1f초마다 큰 뱀 고리 하나(피해 %.1f, 적 %d명 꿰뚫음)가 적을 쫓는다." % [JOR.gap, JOR.dmg, JOR.pen + 1]},
		{"id": "coil", "branch": "기본 · 변형", "name": "똬리", "max": 1, "cat": "atk", "excl": ["jormun", "ouroboros_hoop"],
			"desc": func(_lv): return "고리뱀이 문 적을 한 바퀴 감아 %d번 더 조인 뒤 돌아온다(한 번 피해 %d%%)." % [COIL.n, roundi(COIL.k * 100.0)]},
		{"id": "fang", "branch": "기본", "name": "이빨 자국", "max": 2, "cat": "atk",
			"desc": func(lv): return "고리뱀이 문 적에게 이빨 자국이 남는다(%d개까지, %.1f초). 자국 하나마다 그 적이 받는 고리뱀 피해 +%d%%." % [FANG.max, FANG.t, roundi(FANG.k[mini(lv, 2) - 1] * 100.0)]},
		{"id": "longbreath", "branch": "보조", "name": "긴 숨", "max": 2, "cat": "atk",
			"desc": func(lv): return ("숨결이 %d%% 커지고, 멀어도 덜 약해진다(먼 곳 피해 %d%% → %d%%)." % [roundi((LONG.size - 1.0) * 100.0), roundi(BREATH.far * 100.0), roundi(LONG.far * 100.0)]) if lv == 1 \
				else "숨결을 %d%% 더 자주 내쉰다." % roundi((1.0 / LONG.gap - 1.0) * 100.0)},
		{"id": "claw", "branch": "보조", "name": "발톱", "max": 2, "cat": "atk",
			"desc": func(lv): return ("가까운 적(거리 %d)을 %.1f초마다 발톱으로 할퀸다(피해 %d)." % [CLAW.range, CLAW.gap, CLAW.dmg]) if lv == 1 \
				else "할퀸 적은 %d초 동안 받는 피해 +%d%%." % [CLAW.t, roundi(CLAW.k * 100.0)]},
		{"id": "gale", "branch": "보조 · 변형", "name": "날개바람", "max": 1, "cat": "atk", "excl": ["kingfire"],
			"desc": func(_lv): return "날개바람에 실린 숨결이 넓게 번진다: 크기 %d%%, 피해 +%d%%, 적 %d명 꿰뚫음." % [roundi(GALE.r * 100.0), roundi((GALE.dmg - 1.0) * 100.0), GALE.pen + 1]},
		{"id": "kingfire", "branch": "보조 · 변형", "name": "용왕의 불", "max": 1, "cat": "atk", "excl": ["gale"],
			"desc": func(_lv): return "숨결이 가늘고 흰 불줄기가 된다: %d%% 빠르고, 멀어도 거의 약해지지 않는다(먼 곳 피해 %d%%)." % [roundi((KING.sp - 1.0) * 100.0), roundi(KING.far * 100.0)]},
		{"id": "hunger", "branch": "버스트 · 변형", "name": "끝없는 허기", "max": 1, "cat": "atk", "excl": ["roar"],
			"desc": func(_lv): return "삼키는 고리가 %d%% 더 오래 돌고, 한입에 담을 수 있는 적 탄이 %d%% 는다(피해 상한 %d → %d)." % [roundi((HUN.dur - 1.0) * 100.0), roundi((HUN.cap - 1.0) * 100.0), roundi(BU.cap), roundi(BU.cap * HUN.cap)]},
		{"id": "roar", "branch": "버스트 · 변형", "name": "포효", "max": 1, "cat": "atk", "excl": ["hunger"],
			"desc": func(_lv): return "삼키는 고리가 %d%% 더 넓게, 더 빨리 퍼진다. 고리에 닿은 적이 받는 피해 %d배." % [roundi((ROAR.r - 1.0) * 100.0), roundi(ROAR.touch)]},
		{"id": "majesty", "branch": "버스트", "name": "용왕의 여유", "max": 2, "cat": "atk",
			"desc": func(lv): return ("한입 뒤 삼킨 양만큼(%d~%d초) '여유'가 가득 찬 채로 줄지 않는다." % [MAJ.t0, MAJ.t]) if lv == 1 \
				else "그동안 고리뱀도 %d%% 더 자주 나간다." % roundi((1.0 / MAJ.k - 1.0) * 100.0)},
		{"id": "tailsweep", "branch": "대시 · 변형", "name": "꼬리 후리기", "max": 1, "cat": "atk",
			"desc": func(_lv): return "내려앉으며 꼬리로 둘레(반지름 %d)를 한 바퀴 후려친다(피해 %d, 닿은 적 탄 지움)." % [TAIL.r, TAIL.dmg]},
		{"id": "gust", "branch": "대시", "name": "돌풍", "max": 2, "cat": "util",
			"desc": func(lv): return ("날갯짓 바람이 %d%% 넓어지고, 그 안의 적 탄을 날려 지운다(피한 것으로 센다)." % roundi((GUST.r - 1.0) * 100.0)) if lv == 1 \
				else "대시 대기 시간 -%d%%." % roundi((1.0 - GUST.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= GUST.cd},
		# 진화: 이빨 자국 + 긴 숨을 모두 최대로 모으면 나온다
		{"id": "evo_ouroboros", "branch": "진화", "name": "맹독 숨결", "max": 1, "cat": "atk", "evo": ["fang", "longbreath"],
			"desc": func(_lv): return "숨결도 이빨 자국을 남긴다. 자국 하나마다 그 적이 받는 숨결 피해 +%d%%." % roundi(VENOM.k * 100.0)},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "ouroboros_hoop", "branch": "기본 · 변형", "name": "굴렁쇠", "max": 1, "cat": "atk", "excl": ["jormun", "coil"],
			"desc": func(_lv): return "%.1f초마다 고리 하나(피해 %.1f). 문 고리가 튕겨 떨어지고, 몸으로 받으면 바로 다시 던진다(피해 %d)." % [HOOP.gap, HOOP.dmg, HOOP.re]},
		{"id": "ouroboros_brood", "branch": "대시", "name": "새끼 뱀", "max": 1, "cat": "atk",
			"desc": func(_lv): return "여유가 가득 찬 채 대시하면 떠난 자리에 새끼 뱀 %d마리가 풀려나 적을 쫓는다(피해 %d)." % [BROOD.n, BROOD.dmg]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "br_cd": 0.2, "bn": 0, "ease": EASE.start, "spd": 0.0, "last": Vector2(p.x, p.y), "full_t": 9.0,
		"fang": {}, "coils": [], "claw_cd": 0.3, "slashes": [], "maj_t": 0.0, "flap": {}, "tail": {}, "bu": {}, "last_bite": {},
		"drops": [], "dn": 0}
	var k: Dictionary = p.kit
	k.draw_ring = func(c, s): _draw_ring(c, g, s)
	k.draw_puff = func(c, s): _draw_puff(c, g, s)
	k.draw_sheet = func(c, s):
		var sh = g.A.fx.get(s.fx)
		if sh == null: return
		D.fx_frame(c, sh, int(s.t * sh.fps * s.get("spd", 1.0)), s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.ring_hit = func(s, e): _ring_hit(g, p, s, e)
	k.breath_hit = func(s, e): _breath_hit(g, p, s, e)
	g.on("kill", func(e, _o): k.fang.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE, spd := 1.0) -> void:
	var sh = g.A.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps / spd, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "spd": spd, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

## 섬광을 써도 되는가 (설정의 번쩍임 끄기를 따른다)
func _flash_ok(g, p) -> bool:
	return p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash

# ══ 고유 구조: 여유
func _update_ease(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var pos := Vector2(p.x, p.y)
	var inst: float = pos.distance_to(k.last) / max(dt, 0.0001)
	k.last = pos
	k.full_t += dt
	if p.dash_t > 0.0:
		# 대시 중에는 그대로 둔다 (도약으로 여유가 깨지지 않는다)
		k.spd = 0.0
		return
	k.spd = lerp(k.spd, inst, min(1.0, dt * 10.0))
	var was: float = k.ease
	if k.maj_t > 0.0: k.ease = 1.0
	elif k.spd <= EASE.still: k.ease = min(1.0, k.ease + dt / EASE.fill)
	else: k.ease = max(0.0, k.ease - dt / EASE.drain)
	if k.ease >= 1.0 and was < 1.0: k.full_t = 0.0   # 고리가 제 꼬리를 무는 순간 (반짝임)

# ══ 기본 공격: 고리뱀
func _ring(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": RING.sp0, "dmg": RING.dmg, "base": RING.dmg, "r": RING.r, "turn": RING.turn0, "range": RING.range,
		"life": RING.life, "trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "main", "rg": true, "draw": k.draw_ring, "on_hit": k.ring_hit}
	s.merge(o, true)
	s.base = s.dmg
	g.add_shot(s)
	return s

## 문 뒤 주인에게 돌아오는 고리 (보기용, 판정 없음)
func _ring_back(g, p, x: float, y: float, sc := 1.0) -> void:
	if g.shots.size() > 300: return
	var k: Dictionary = p.kit
	var a: float = atan2(p.y - y, p.x - x) + (0.9 if k.n % 2 == 0 else -0.9)
	g.add_shot({"x": x, "y": y, "ang": a, "sp": RING.back_sp, "dmg": 0.0, "r": -999.0, "life": RING.back_t, "owner": -1, "ret": p.idx,
		"seed": k.n % 8, "sc": sc, "trail_len": 2, "draw": k.draw_ring})

func _ring_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	var big: bool = s.get("big", false)
	# 이빨 자국: 같은 적을 물수록 그 적이 받는 고리뱀 피해가 는다 (엔진이 이 뒤에 s.dmg 로 피해를 준다)
	if p.up.fang > 0 and s.get("src", "") == "main":
		var f: Dictionary = k.fang.get(e.id, {"n": 0, "t": 0.0, "e": e})
		s.dmg = s.base * (1.0 + f.n * FANG.k[mini(p.up.fang, 2) - 1])
		f.n = mini(FANG.max, f.n + 1)
		f.t = FANG.t
		k.fang[e.id] = f
	if (k.n % 3 == 0 or big) and g.shots.size() < 320: _vfx(g, p, "efx-pop-gold", s.x, s.y, 0.75 if big else 0.4, Color.WHITE, 1.4)
	if p.up.coil > 0 and not big and not s.get("child", false) and k.coils.size() < 24:
		# 똬리: 문 적을 한 바퀴 감아 조인 뒤 돌아온다
		k.coils.append({"e": e, "t": 0.0, "n": 0, "dmg": s.base * COIL.k, "a0": s.ang + PI, "dir": 1.0 if k.n % 2 == 0 else -1.0})
	elif s.get("hoop", false) and k.drops.size() < HOOP.n:
		# 굴렁쇠: 문 고리가 튕겨 떨어진다 (좌우로 번갈아)
		k.dn += 1
		k.drops.append({"x": s.x, "y": s.y, "vx": sin(k.dn * 2.4) * HOOP.vx, "vy": -HOOP.up, "t": 0.0, "sd": k.dn % 8})
	elif s.get("pen", 0) <= 0: _ring_back(g, p, s.x, s.y, s.get("sc", 1.0))

func _update_rings(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for s in g.shots:
		if s.dead: continue
		if s.get("rg", false) and s.owner == p.idx:
			# 바깥으로 구르다 빨라지며 세게 꺾여 쫓는다
			if s.t >= RING.hot:
				s.sp = min(s.get("spmax", RING.sp), s.sp + RING.acc * dt)
				s.turn = s.get("turn1", RING.turn)
		elif s.get("ret", -1) == p.idx:
			# 돌아오는 고리: 주인 쪽으로 감겨 들어와 품에서 사라진다
			var to := Vector2(p.x - s.x, p.y - s.y)
			if to.length() < 12.0:
				s.dead = true
				continue
			s.ang = rotate_toward(s.ang, to.angle(), 11.0 * dt)
	# 똬리: 감은 고리가 iv 초마다 조인다
	for cl in k.coils:
		cl.t += dt
		if cl.e.dead: continue
		while cl.n < COIL.n and cl.t >= (cl.n + 1) * COIL.iv:
			cl.n += 1
			g.hurt(cl.e, cl.dmg, p.idx, "main")
	var keep: Array = []
	for cl in k.coils:
		if not cl.e.dead and cl.t < COIL.n * COIL.iv + 0.04: keep.append(cl)
		elif not cl.e.dead:
			var q: Vector2 = _coil_pos(cl)
			_ring_back(g, p, q.x, q.y)
	k.coils = keep
	# 이빨 자국: 시간이 지나면 아문다
	for eid in k.fang.keys():
		var f: Dictionary = k.fang[eid]
		f.t -= dt
		if f.e.dead or f.t <= 0.0: k.fang.erase(eid)

## 굴렁쇠: 떨어지는 고리. 받았는지는 자기 기체에서 정해 상대에게 알린다
func _update_drops(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.drops.is_empty(): return
	var me := Vector2(p.x, p.y - 4.0)
	for i in range(k.drops.size() - 1, -1, -1):
		var d: Dictionary = k.drops[i]
		d.t += dt
		d.vy = minf(HOOP.fall, d.vy + HOOP.g * dt)
		d.x += d.vx * dt
		d.y += d.vy * dt
		if d.x < 8.0 or d.x > C.W - 8.0:
			d.x = clampf(d.x, 8.0, C.W - 8.0)
			d.vx = -d.vx
		if d.y > C.H + 12.0:
			k.drops.remove_at(i)
			continue
		if p.local and not p.gone and d.t > 0.2 and me.distance_to(Vector2(d.x, d.y)) < HOOP.catch:
			k.drops.remove_at(i)
			_catch(g, p, d.x, d.y)
			g.kit_tell(p, ["c", d.x, d.y])

## 받은 고리를 다시 던진다
func _catch(g, p, x: float, y: float) -> void:
	p.kit.side = -p.kit.side
	_ring(g, p, x, y - 6.0, UP + p.kit.side * 0.25, {"dmg": HOOP.re, "sc": HOOP.sc})
	_vfx(g, p, "efx-pop-gold", x, y, 0.6, Color.WHITE, 1.4)
	_sfx(g, "tick", 0.08, 0.5)

func _coil_pos(cl: Dictionary) -> Vector2:
	var u: float = cl.t / (COIL.n * COIL.iv)
	return Vector2(cl.e.x, cl.e.y) + Vector2.from_angle(cl.a0 + cl.dir * u * TAU) * (cl.e.r + 3.0)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.maj_t = max(0.0, k.maj_t - dt)
	_update_ease(g, p, dt)
	# ── 기본: 고리뱀 (양옆에서 번갈아. 세계뱀이면 큰 고리 하나)
	var rate: float = p.mods.rate * (MAJ.k if k.maj_t > 0.0 and p.up.majesty >= 2 else 1.0)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.side = -k.side
		var kick: float = lerp(RING.kick, RING.focus, p.focus)
		if p.up.jormun > 0:
			k.fire_cd += JOR.gap * rate
			_ring(g, p, p.x + k.side * 7.0, p.y - 12.0, UP + k.side * kick * 0.5, {"dmg": JOR.dmg, "pen": JOR.pen, "r": JOR.r, "sc": JOR.sc, "big": true,
				"spmax": JOR.sp, "turn1": JOR.turn, "trail_len": 4})
		elif p.up.ouroboros_hoop > 0:
			k.fire_cd += HOOP.gap * rate
			_ring(g, p, p.x + k.side * RING.dx, p.y + RING.dy, UP + k.side * kick, {"dmg": HOOP.dmg, "sc": HOOP.sc, "r": 5.5, "hoop": true})
		else:
			k.fire_cd += RING.gap * rate
			_ring(g, p, p.x + k.side * RING.dx, p.y + RING.dy, UP + k.side * kick * [0.8, 1.0, 1.2][k.n % 3])
	_update_rings(g, p, dt)
	_update_drops(g, p, dt)
	# ── 보조: 용왕의 숨결
	_update_breath(g, p, dt)
	_update_claw(g, p, dt)
	_update_dash_fx(g, p, dt)
	_update_burst(g, p, dt)

# ══ 보조: 용왕의 숨결
func _mouth(p) -> Vector2:
	return Vector2(p.x, p.y - BREATH.mouth)

func _update_breath(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 숨결 덩이: 날아간 거리에 따라 피해가 줄고(가까울수록 셈) 몸이 커진다
	for s in g.shots:
		if s.dead or not s.get("br", false) or s.owner != p.idx: continue
		var d: float = s.t * s.sp
		s.dmg = _breath_dmg(s)
		s.r = s.r0 * (1.0 + BREATH.grow * clamp(d / 200.0, 0.0, 1.0))
	k.br_cd -= dt
	if not p.firing:
		k.br_cd = max(k.br_cd, 0.08)
		return
	if k.br_cd > 0.0: return
	k.br_cd += BREATH.gap * (LONG.gap if p.up.longbreath >= 2 else 1.0)
	k.bn += 1
	var ez: float = k.ease
	var r: float = BREATH.r * (1.0 + EASE.size * ez) * (LONG.size if p.up.longbreath > 0 else 1.0)
	var dmg: float = BREATH.near * (1.0 + EASE.dmg * ez)
	var far: float = LONG.far if p.up.longbreath > 0 else BREATH.far
	var sp: float = BREATH.sp
	var pen: int = BREATH.pen
	var kind := 0
	if p.up.gale > 0:
		r *= GALE.r
		dmg *= GALE.dmg
		pen = GALE.pen
		kind = 1
	elif p.up.kingfire > 0:
		r *= KING.r
		dmg *= KING.dmg
		sp *= KING.sp
		far = max(far, KING.far)
		kind = 2
	r = min(r, BREATH.r_max)   # 강화가 겹쳐도 적 탄을 가릴 만큼 커지지 않게
	var m: Vector2 = _mouth(p)
	var puff := {"x": m.x, "y": m.y, "ang": UP + sin(k.bn * 1.7) * BREATH.sway * (0.4 if kind == 2 else 1.0), "sp": sp, "dmg": dmg, "d0": dmg, "far": far,
		"r": r, "r0": r, "pen": pen, "turn": BREATH.turn, "range": BREATH.range, "life": BREATH.life * BREATH.sp / sp, "owner": p.idx, "src": "sub", "br": true, "heat": ez, "kind": kind,
		"seed": k.bn % 8, "draw": k.draw_puff}
	if p.up.get("evo_ouroboros", 0) > 0: puff.on_hit = k.breath_hit
	g.add_shot(puff)

## 숨결 덩이의 피해: 날아간 거리 d0 까지 그대로, d1 에서 far 배 (가까울수록 셈)
func _breath_dmg(s: Dictionary) -> float:
	var d: float = s.t * s.sp
	return s.d0 * lerp(1.0, s.far, clamp((d - BREATH.d0) / (BREATH.d1 - BREATH.d0), 0.0, 1.0))

## 진화 맹독 숨결: 그 적의 이빨 자국만큼 숨결이 세지고, 숨결도 자국을 남긴다 (엔진이 이 뒤에 s.dmg 로 피해를 준다)
func _breath_hit(_g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	var f: Dictionary = k.fang.get(e.id, {"n": 0, "t": 0.0, "e": e})
	s.dmg = _breath_dmg(s) * (1.0 + f.n * VENOM.k)
	f.n = mini(FANG.max, f.n + 1)
	f.t = FANG.t
	k.fang[e.id] = f

# ══ 발톱 (보조 강화): 가까운 적을 할퀸다
func _update_claw(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for sl in k.slashes: sl.t += dt
	k.slashes = k.slashes.filter(func(sl): return sl.t < 0.24)
	if p.up.claw <= 0: return
	k.claw_cd -= dt
	if not p.firing:
		k.claw_cd = max(k.claw_cd, 0.1)
		return
	if k.claw_cd > 0.0: return
	var best = null
	var bd := 1e9
	for e in g.foes:
		if e.dead or e.y < -4.0 or (e.boss and g.boss_invuln(e)): continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length() - e.r
		if d < CLAW.range and d < bd:
			bd = d
			best = e
	if best == null:
		k.claw_cd = 0.1
		return
	k.claw_cd += CLAW.gap
	g.hurt(best, CLAW.dmg, p.idx, "sub")
	if p.up.claw >= 2: g.vuln(best, CLAW.t, CLAW.k)
	# 할퀸 자리: 적의 몸에서 기체 쪽 가장자리
	var dir: Vector2 = Vector2(p.x - best.x, p.y - best.y).normalized()
	var q: Vector2 = Vector2(best.x, best.y) + dir * best.r * 0.5
	k.slashes.append({"x": q.x, "y": q.y, "t": 0.0, "flip": 1.0 if k.bn % 2 == 0 else -1.0, "sc": clamp(best.r / 12.0, 0.8, 1.6)})
	_sfx(g, "tick", 0.2, 0.3)

# ══ 대시: 날갯짓 도약
func on_dash(g, p) -> void:
	# 새끼 뱀: 가득 찬 여유를 쏟아 고리뱀을 푼다 (여유를 비우기 전에 본다)
	if p.up.ouroboros_brood > 0 and p.kit.ease >= BROOD.full:
		for i in BROOD.n:
			_ring(g, p, p.dash_from.x, p.dash_from.y - 4.0, UP + (i - (BROOD.n - 1) / 2.0) * 0.75, {"dmg": BROOD.dmg, "src": "dash", "child": true, "sc": 0.85, "sp0": 190.0})
		_vfx(g, p, "efx-pop-gold", p.dash_from.x, p.dash_from.y, 1.2, Color.WHITE, 1.2)
	# 여유: 대시하면 다 쏟는다 (용왕의 여유가 걸려 있는 동안은 그대로)
	if p.kit.get("maj_t", 0.0) <= 0.0: p.kit.ease = 0.0
	var k: Dictionary = p.kit
	var at: Vector2 = p.dash_from
	var wide: bool = p.up.gust > 0
	var r: float = FLAP.r * (GUST.r if wide else 1.0)
	k.flap = {"x": at.x, "y": at.y, "t": 0.0, "r": r}
	k.tail = {}
	# 날갯짓 바람: 떠나는 자리 둘레의 적을 친다. 돌풍이면 그 안의 적 탄도 날려 지운다
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < r + e.r: g.hurt(e, FLAP.dmg, p.idx, "dash")
	if wide:
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
	g.shake = max(g.shake, 0.05)
	_sfx(g, "dash", 0.1, 0.5)

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.tailsweep <= 0: return
	# 꼬리 후리기: 내려앉으며 둘레를 한 바퀴 후려친다
	var q := Vector2(p.x, p.y)
	k.tail = {"x": p.x, "y": p.y, "t": 0.0, "a0": (p.dash_to - p.dash_from).angle() + PI}
	for e in g.foes:
		if not e.dead and q.distance_to(Vector2(e.x, e.y)) < TAIL.r + e.r: g.hurt(e, TAIL.dmg, p.idx, "dash")
	for b in g.bul:
		if not b.dead and q.distance_to(Vector2(b.x, b.y)) < TAIL.r + b.b.r: g.block_bullet(b)
	g.shake = max(g.shake, 0.08)
	_sfx(g, "pop", 0.1, 0.4)

func _update_dash_fx(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if not k.flap.is_empty():
		k.flap.t += dt
		if k.flap.t > 0.45: k.flap = {}
	if not k.tail.is_empty():
		k.tail.t += dt
		if k.tail.t > TAIL.t + 0.15: k.tail = {}

# ══ 버스트: 순환의 종점
func _cap(p) -> float:
	return BU.cap * (HUN.cap if p.up.hunger > 0 else 1.0)

func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var wide: bool = p.up.roar > 0
	var dur: float = BU.dur * p.mods.bdur * (HUN.dur if p.up.hunger > 0 else 1.0)
	k.bu = {"t": 0.0, "dur": dur, "snap": dur + BU.close, "bite": dur + BU.close + BU.dark, "end": dur + BU.close + BU.dark + BU.after,
		"r1": BU.r1 * (ROAR.r if wide else 1.0), "grow": BU.grow * (ROAR.grow if wide else 1.0), "touch": BU.touch * (ROAR.touch if wide else 1.0),
		"n": 0, "nb": 0, "gold": 0.0, "own": 0.0, "dealt": 0.0, "tick": 0.0, "snapped": false, "bitten": false, "first": true,
		"pulse": 0.0, "gulp_t": 0.0, "fill": 0.0, "show": 0.0, "motes": [], "hits": [], "seed": k.n}
	# 화면이 닫혀 있는 동안에도 맞지 않게 (공용 버스트 무적 3초보다 길다)
	p.inv = max(p.inv, k.bu.bite + BU.inv)
	g.shake = max(g.shake, 0.16)
	_sfx(g, "ouro-roar", 0.3, 0.55)
	_sfx(g, "powerup", 0.1, 0.6)

## 고리의 중심(기체)과 지금 반지름
func _ring_c(p) -> Vector2:
	return Vector2(p.x, p.y - 2.0)

func _ring_r(bu: Dictionary) -> float:
	var u: float = clamp(bu.t / (bu.dur * bu.grow), 0.0, 1.0)
	return lerp(BU.r0, bu.r1, 1.0 - (1.0 - u) * (1.0 - u))

## 삼킨 양 0~1 (고리의 굵기와 금빛)
func _fill(p, bu: Dictionary) -> float:
	return clamp((min(bu.gold, _cap(p)) + bu.own * BU.own_k) / BU.cap, 0.0, 1.5)

## 고리 몸의 굵기 (화면 픽셀). 삼킬수록 굵어지고, 삼킨 순간 잠깐 부푼다
func _ring_w(bu: Dictionary) -> float:
	return BU.w0 + (BU.w1 - BU.w0) * min(1.0, bu.show) + 2.2 * bu.pulse

## 하나 삼켰다: 양을 쌓고 그 자리에 반짝임과 빨려드는 빛
func _gulp(g, p, bu: Dictionary, x: float, y: float, gold: float, own: float) -> void:
	bu.n += 1
	if gold > 0.0: bu.nb += 1
	bu.gold += gold
	bu.own += own
	bu.pulse = min(1.0, bu.pulse + 0.3)
	if bu.motes.size() < 70:
		var c: Vector2 = _ring_c(p)
		bu.motes.append({"a": atan2(y - c.y, x - c.x), "t": 0.0, "own": own > 0.0, "sd": bu.n})
	if bu.n % 2 == 0 and g.shots.size() < 380: _vfx(g, p, "ouro-gulp", x, y, 1.0 if gold > 0.0 else 0.7, Color.WHITE, 1.0)
	if bu.gulp_t <= 0.0:
		bu.gulp_t = 0.11
		_sfx(g, "ouro-gulp", 0.09, 0.5 if gold > 0.0 else 0.25)

func _swallow(g, p, bu: Dictionary) -> void:
	var c: Vector2 = _ring_c(p)
	var r: float = _ring_r(bu)
	var band: float = BU.band + _ring_w(bu) * 0.5
	for b in g.bul:
		if b.dead: continue
		var d: float = Vector2(b.x - c.x, b.y - c.y).length()
		if absf(d - r) < band + b.b.r or (bu.first and d < r):
			_gulp(g, p, bu, b.x, b.y, BU.per, 0.0)
			g.block_bullet(b)
	# 제 탄과 아군의 탄도 가리지 않고 삼킨다 (피해는 품었다가 마지막 한입에 돌려준다). 보기용 탄(판정 없음)과 머무는 장판(pierce)은 지나친다
	for s in g.shots:
		if s.dead or s.get("pierce", false) or s.get("owner", -1) < 0: continue
		var sr: float = s.get("r", 0.0)
		var sd: float = s.get("dmg", 0.0)
		if sr <= 0.0 or sd <= 0.0: continue
		if absf(Vector2(s.x - c.x, s.y - c.y).length() - r) < band + sr:
			_gulp(g, p, bu, s.x, s.y, 0.0, sd)
			s.dead = true
	bu.first = false

## 한입의 피해: 삼킨 적 탄(상한까지) + 품어 둔 제 탄·아군 탄
func _bite_dmg(p, bu: Dictionary) -> float:
	return min(bu.gold, _cap(p)) + bu.own * BU.own_k

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var bu: Dictionary = k.bu
	if bu.is_empty(): return
	bu.t += dt
	var t: float = bu.t
	bu.pulse = max(0.0, bu.pulse - dt * 3.0)
	bu.gulp_t -= dt
	bu.fill = _fill(p, bu)
	bu.show = move_toward(bu.show, bu.fill, dt * 1.6)
	for m in bu.motes: m.t += dt
	bu.motes = bu.motes.filter(func(m): return m.t < MOTE_T)
	for h in bu.hits: h.t += dt
	if not bu.snapped:
		_swallow(g, p, bu)
		# 고리에 닿은 적: 약한 지속 피해
		bu.tick -= dt
		if bu.tick <= 0.0:
			bu.tick += BU.tick
			var c: Vector2 = _ring_c(p)
			var r: float = _ring_r(bu)
			var band: float = BU.band + _ring_w(bu) * 0.5
			for e in g.foes:
				if e.dead or absf(Vector2(e.x - c.x, e.y - c.y).length() - r) > band + e.r: continue
				g.hurt(e, bu.touch * BU.tick, p.idx, "burst")
				bu.dealt += bu.touch * BU.tick
		if t >= bu.dur and not bu.get("closing", false):
			# 턱이 닫히기 시작한다
			bu.closing = true
			_sfx(g, "shift", 0.1, 0.35)
			# 빨려드는 빛(보기용): 남은 적 탄의 자리와 화면 곳곳에서 닫히는 턱 사이로
			bu.suck = []
			for b in g.bul:
				if bu.suck.size() >= 26: break
				if not b.dead: bu.suck.append({"x": b.x, "y": b.y, "dl": g.vrng.randf() * 0.12, "ox": g.vrng.randf_range(-70.0, 70.0), "sd": bu.suck.size()})
			while bu.suck.size() < 34:
				bu.suck.append({"x": g.vrng.randf_range(0.0, C.W), "y": g.vrng.randf_range(0.0, C.H), "dl": g.vrng.randf() * 0.16, "ox": g.vrng.randf_range(-90.0, 90.0), "sd": bu.suck.size()})
	# 턱이 닫혔다: 남은 탄을 지운다 (이때 지운 탄은 삼킨 양에 넣지 않는다)
	if not bu.snapped and t >= bu.snap:
		bu.snapped = true
		for b in g.bul:
			if not b.dead: g.block_bullet(b)
		g.shake = max(g.shake, 0.3)
		_sfx(g, "ouro-snap", 0.2, 1.0)
	# 한 박자 뒤, 꼬리를 문 금빛 고리가 번쩍이며 화면의 적을 모두 친다
	if not bu.bitten and t >= bu.bite:
		bu.bitten = true
		var dmg: float = _bite_dmg(p, bu)
		bu.total = dmg
		bu.fill = _fill(p, bu)
		bu.show = bu.fill
		for e in g.foes:
			if e.dead or e.y < -10.0 or e.y > C.H + 10.0 or e.x < -10.0 or e.x > C.W + 10.0: continue
			bu.hits.append({"x": e.x, "y": e.y, "t": 0.0, "big": e.boss})
			if dmg > 0.0: g.hurt(e, dmg, p.idx, "burst")
		for b in g.bul:
			if not b.dead: g.block_bullet(b)
		g.shake = max(g.shake, 0.25 + 0.3 * min(1.0, bu.fill))
		if _flash_ok(g, p): g.flash = max(g.flash, 0.03 + 0.07 * min(1.0, bu.fill))
		_sfx(g, "ouro-roar", 0.2, 0.6 + 0.4 * min(1.0, bu.fill))
		_sfx(g, "boom", 0.1, 0.4 + 0.4 * min(1.0, bu.fill))
		k.last_bite = {"n": bu.nb, "gold": min(bu.gold, _cap(p)), "own": bu.own, "total": dmg, "touch": bu.dealt}
		# 용왕의 여유: 삼킨 양만큼 여유가 가득 찬 채로 남는다
		if p.up.majesty > 0: k.maj_t = (MAJ.t0 + (MAJ.t - MAJ.t0) * min(1.0, bu.fill)) * p.mods.bdur
		if g.auth: g.kit_event(p, ["bite", bu.fill])
	if t >= bu.end: k.bu = {}

## 게스트: 호스트가 센 삼킨 양으로 맞춘다 (탄을 지운 시점이 조금씩 달라 세는 수가 다를 수 있다)
func on_kit(g, p, data) -> void:
	var k: Dictionary = p.kit
	# 굴렁쇠: 상대가 고리를 받았다. 이쪽에서 가장 가까운 떨어지는 고리를 거두고 같은 고리를 던진다
	if data is Array and data.size() >= 3 and data[0] == "c":
		var bi := -1
		var bd := 60.0
		for i in k.drops.size():
			var d: float = Vector2(k.drops[i].x - data[1], k.drops[i].y - data[2]).length()
			if d < bd:
				bd = d
				bi = i
		if bi >= 0: k.drops.remove_at(bi)
		_catch(g, p, data[1], data[2])
		return
	if not (data is Array) or data.size() < 2 or data[0] != "bite": return
	var f: float = float(data[1])
	if not k.bu.is_empty():
		k.bu.fill = f
		k.bu.show = f
	if p.up.majesty > 0: k.maj_t = (MAJ.t0 + (MAJ.t - MAJ.t0) * min(1.0, f)) * p.mods.bdur

# ══ 그리기
## 제 꼬리를 문 뱀 고리: 금 테를 두른 검은 몸이 구르고, 머리(금빛 점)가 꼬리를 물고 있다
func _snake_ring(c: CanvasItem, q: Vector2, r: float, rot: float, a: float, arc := 1.0, w := 0.0) -> void:
	var a1: float = rot + TAU * clamp(arc, 0.02, 1.0)
	var n: int = maxi(6, int((20.0 + r * 1.5) * arc))
	if w <= 0.0: w = max(1.6, r * 0.62)
	c.draw_arc(q, r, rot, a1, n, Color(GOLD, 0.95 * a), w + 1.2, true)
	c.draw_arc(q, r, rot + 0.12, a1 - 0.12, n, Color(INK, a), w - 0.2, true)
	var h: Vector2 = q + Vector2.from_angle(a1) * r
	c.draw_circle(h, w * 0.62, Color(PALE, a))
	c.draw_circle(h, w * 0.28, Color(EYE, a))

func _draw_ring(c: CanvasItem, g, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	var sc: float = s.get("sc", 1.0)
	var a := 1.0
	if s.has("ret"): a = clamp((s.life - s.t) / 0.25, 0.0, 1.0) * 0.75
	var tr: Array = s.get("trail", [])
	if tr.size() > 1: D.streak(c, tr[tr.size() - 1], q, GOLD, 0.5 * a, 1.4 * sc)
	_snake_ring(c, q, 4.0 * sc, s.t * 14.0 * (1.0 if s.seed % 2 == 0 else -1.0) + s.seed, a)
	if not s.has("ret"):
		var gp: Vector2 = q + D.off
		var gr: float = 7.0 * sc
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_circle(gp, gr, Color(0.12, 0.1, 0.03))
			c2.draw_circle(gp, gr * 0.6, Color(0.14, 0.11, 0.04)))

## 숨결 덩이: 앞이 뾰족한 용 비늘이 줄지어 난다. 여유(heat)가 찰수록 진하고 크다
func _draw_puff(c: CanvasItem, g, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	var dir := Vector2.from_angle(s.ang)
	var nr := Vector2(-dir.y, dir.x)
	var r: float = s.r
	var heat: float = s.get("heat", 0.0)
	var kind: int = s.get("kind", 0)
	var a: float = clamp((s.life - s.t) / 0.2, 0.0, 1.0)
	# 용 비늘 세 장이 줄지어 나는 숨결. 여유가 찰수록 진하고 커진다 (그림은 반지름 10 기준)
	var sh: Dictionary = g.A.fx["ouro-breath-pale" if kind == 2 else "ouro-breath"]
	D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color(1, 1, 1, (0.72 + 0.28 * heat) * a), r / 10.0 * (0.92 + 0.12 * heat))
	if kind == 1:
		# 날개바람: 양옆으로 번지는 바람결
		for sd in [-1.0, 1.0]:
			var w0: Vector2 = q + nr * sd * r * 1.1
			D.streak(c, w0 - dir * r * 1.6 + nr * sd * r * 0.5, w0, PALE, 0.45 * a, 1.0)
	if heat > 0.6 and s.seed % 2 == 0:
		# 여유가 찬 숨결: 곁에 불티가 인다
		var sp: Vector2 = q - dir * r * (1.0 + fposmod(g.time * 3.0 + s.seed * 0.37, 1.0) * 1.5) + nr * sin(g.time * 9.0 + s.seed) * r
		D.dot(c, Rect2(sp.x, sp.y, 1, 1), PALE, 0.5 * a)

## 박쥐 날개 한 장: 어깨 sh 에서 뼈대 넷이 base 각(위에서 바깥으로)부터 open 간격으로 펼쳐지고, 뼈 사이에 막이 걸린다. sd 는 -1 왼쪽 / 1 오른쪽
func _wing(c: CanvasItem, sh: Vector2, sd: float, L: float, base: float, open: float, a: float) -> void:
	if a <= 0.01: return
	var lens := [1.0, 0.94, 0.78, 0.52]
	var tips: Array = []
	for j in 4:
		var ang: float = UP + sd * (base + j * open)
		tips.append(sh + Vector2.from_angle(ang) * L * lens[j])
	var pts := PackedVector2Array([sh, tips[0]])
	for j in 3:
		# 막의 가장자리는 뼈 끝 사이에서 안으로 휜다
		pts.append(((tips[j] + tips[j + 1]) * 0.5).lerp(sh, 0.24))
		pts.append(tips[j + 1])
	c.draw_colored_polygon(pts, Color(INK, 0.78 * a))
	var edge := PackedVector2Array(pts.slice(1))
	c.draw_polyline(edge, Color(GOLD, 0.55 * a), 1.0, true)
	for j in 4: c.draw_line(sh, tips[j], Color(GOLD, (0.6 if j == 0 else 0.3) * a), 1.5 if j == 0 else 1.0, true)

# ── 버스트 '순환의 종점' 그리기
## 비늘 띠로 그린 뱀 고리: 머리(각도 ha)가 시계 방향으로 돌고, 몸은 그 뒤로 한 바퀴 이어져 꼬리 끝이 머리의 입가에 닿는다.
## w 굵기, grow 몸이 뻗어 나온 정도(0~1), gold 금빛이 꼬리부터 차오른 정도(0~1), bumps 삼킨 것이 몸을 타고 넘어가는 자리 [머리에서의 거리, 세기]
func _serpent(c: CanvasItem, ctr: Vector2, r: float, w: float, ha: float, grow: float, gold: float, a: float, bumps: Array = []) -> void:
	if a <= 0.01 or r < 4.0: return
	var total: float = TAU * r - w * 0.9
	var vis: float = total * clamp(grow, 0.0, 1.0)
	var step: float = w * 0.5
	var n: int = int(ceil(vis / step))
	var gl: float = gold * total            # 꼬리 끝에서 이만큼이 금빛
	var po := PackedVector2Array()
	var pi_ := PackedVector2Array()
	var ga := PackedFloat32Array()
	for i in n + 1:
		var sd: float = min(i * step, vis)
		var td: float = total - sd          # 꼬리 끝까지 남은 길이
		var wv: float = w * clamp(0.14 + 0.86 * pow(clamp(td / (w * 3.6), 0.0, 1.0), 0.8), 0.0, 1.0)
		var bk := 0.0                        # 불룩함은 겹쳐도 가장 큰 것 하나만큼만
		for b in bumps:
			var dd: float = (sd - b[0]) / (w * 0.75)
			if absf(dd) < 2.0: bk = max(bk, b[1] * exp(-dd * dd))
		wv *= 1.0 + 0.45 * bk
		var dir := Vector2.from_angle(ha - sd / r)
		po.append(ctr + dir * (r + wv * 0.5))
		pi_.append(ctr + dir * (r - wv * 0.5))
		ga.append(clamp((gl - td) / (w * 1.2) + 0.5, 0.0, 1.0) if gold > 0.0 else 0.0)
	var col := Color(1, 1, 1, a)
	for i in n:
		# 비늘 한 칸(24픽셀)을 반씩 나눠 휜 사각형 둘로 그린다 (작은 고리에서도 무늬가 덜 일그러진다)
		var u0: float = 1.0 - (i % 2) * 0.5
		var u1: float = u0 - 0.5
		var pts := PackedVector2Array([po[i], po[i + 1], pi_[i + 1], pi_[i]])
		c.draw_polygon(pts, PackedColorArray([col, col, col, col]), PackedVector2Array([Vector2(u0, 0.011), Vector2(u1, 0.011), Vector2(u1, 0.489), Vector2(u0, 0.489)]), T_SCALE)
		if ga[i] > 0.01 or ga[i + 1] > 0.01:
			var c0 := Color(1, 1, 1, a * ga[i])
			var c1 := Color(1, 1, 1, a * ga[i + 1])
			c.draw_polygon(pts, PackedColorArray([c0, c1, c1, c0]), PackedVector2Array([Vector2(u0, 0.511), Vector2(u1, 0.511), Vector2(u1, 0.989), Vector2(u0, 0.989)]), T_SCALE)
	# 머리: 몸보다 조금 크다. 금빛은 가장 마지막에 머리까지 닿는다
	var hs: float = w / 24.0 * 1.2
	var hp: Vector2 = ctr + Vector2.from_angle(ha) * r
	var hg: float = clamp((gold - 0.86) / 0.14, 0.0, 1.0)
	c.draw_set_transform(hp + D.off, ha + PI / 2.0, Vector2(hs, hs))
	c.draw_texture_rect_region(T_HEAD, Rect2(-30, -29, 70, 58), Rect2(0, 0, 70, 58), col)
	if hg > 0.0: c.draw_texture_rect_region(T_HEAD, Rect2(-30, -29, 70, 58), Rect2(0, 58, 70, 58), Color(1, 1, 1, a * hg))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	# 금빛이 찬 만큼 둘레가 빛난다
	if gold > 0.02:
		var gp: Vector2 = ctr + D.off
		var gk: float = 0.3 * a * min(1.0, gold)
		var a1: float = ha - vis / r
		var a0: float = a1 + min(gl, vis) / r
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_arc(gp, r, a1, a0, 40, Color(GOLD.r * gk * 0.5, GOLD.g * gk * 0.5, GOLD.b * gk * 0.5), w + 8.0)
			c2.draw_arc(gp, r, a1, a0, 40, Color(GOLD.r * gk, GOLD.g * gk, GOLD.b * gk), w + 2.0))

## 고리 머리의 각도 (시계 방향으로 돈다. 삼킬수록 조금 빨라진다)
func _head_ang(bu: Dictionary) -> float:
	return UP + bu.seed * 0.7 + bu.t * BU.spin * (1.0 + 0.3 * min(1.0, bu.show))

## 기체 둘레를 도는 삼키는 고리 (턱이 닫히면 어둠에 묻힌다)
func _draw_maw_ring(c: CanvasItem, g, p, bu: Dictionary) -> void:
	if bu.snapped: return
	var ctr: Vector2 = _ring_c(p)
	var r: float = _ring_r(bu)
	var w: float = _ring_w(bu)
	var ha: float = _head_ang(bu)
	var grow: float = clamp(bu.t / 0.28, 0.0, 1.0)
	var a: float = clamp(bu.t / 0.1, 0.0, 1.0) * (1.0 if p.local else 0.8)
	# 삼킨 것이 몸을 타고 꼬리 쪽으로 넘어간다 (불룩한 자리와 그 안의 빛)
	var bumps: Array = []
	var sh = g.A.fx.get("ouro-mote")
	for m in bu.motes:
		var u: float = m.t / MOTE_T
		var sd: float = fposmod(ha - m.a, TAU) * r + 150.0 * m.t
		if sd > TAU * r - w * 3.0: continue
		if bumps.size() < 20: bumps.append([sd, 1.0 - u])
	_serpent(c, ctr, r, w, ha, grow, min(1.0, bu.show), a, bumps)
	if sh != null:
		for b in bumps:
			var ang: float = ha - b[0] / r
			var q: Vector2 = ctr + Vector2.from_angle(ang) * r
			D.fx_rot(c, sh, D.loop_frame(g, sh), ang - PI / 2.0, q.x, q.y, Color(1, 1, 1, 0.9 * b[1]), 0.5 + 0.2 * b[1])

## 탄 위에 그리는 것: 화면을 삼키는 용의 턱, 어둠, 제 꼬리를 문 금빛 고리, 물린 자국.
## 코옵에서 남의 버스트는 화면을 가리지 않게 옅게 그린다(자기는 무적이지만 상대는 아니다)
func draw_over(c: CanvasItem, g, p) -> void:
	var bu: Dictionary = p.kit.bu
	if bu.is_empty() or bu.t < bu.dur: return
	var va: float = 1.0 if p.local else 0.4
	var tb: float = bu.t - bu.dur                    # 턱이 닫히기 시작한 뒤
	var close: float = BU.close
	var tc: float = bu.t - bu.bite                   # 번쩍인 뒤 (음수면 아직)
	var seam := Vector2(C.W * 0.5, 227.0)
	var mote = g.A.fx.get("ouro-mote")
	# 닫히는 정도 0~1 (점점 빨라지며 닫힌다). 번쩍인 뒤에는 빠르게 다시 열리며 사라진다
	var k: float = pow(clamp(tb / close, 0.0, 1.0), 2.6)
	var ja := 1.0
	var lit := 1.0
	var dark: float = 0.9 * k * k
	if tb >= close:
		dark = 1.0
		lit = 1.0 - clamp((tb - close - 0.07) / 0.12, 0.0, 1.0)     # 맞물린 이빨이 잠깐 보였다가 어둠에 잠긴다
	if tc >= 0.0:
		var o: float = clamp(tc / 0.3, 0.0, 1.0)
		k = 1.0 - (1.0 - (1.0 - o) * (1.0 - o)) * 0.75
		ja = 1.0 - o
		dark = 1.0 - clamp(tc / 0.26, 0.0, 1.0)
		lit = 0.3
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), Color(0.02, 0.012, 0.03, dark * va))
	# 빨려드는 빛: 화면 곳곳(남은 탄의 자리)에서 닫히는 턱 사이로
	if tb < close and mote != null:
		for sk in bu.get("suck", []):
			var u: float = clamp((tb - sk.dl) / max(0.05, close - sk.dl), 0.0, 1.0)
			if u <= 0.0 or u >= 1.0: continue
			var from := Vector2(sk.x, sk.y)
			var q: Vector2 = from.lerp(seam + Vector2(sk.ox, 0.0), u * u)
			D.fx_rot(c, mote, D.loop_frame(g, mote, sk.sd), (seam - from).angle(), q.x, q.y, Color(1, 1, 1, va * min(1.0, u * 4.0)), 0.7 + 0.9 * u)
	# 턱: 위에서 내려오고 아래에서 올라와 맞물린다 (닫힌 자리는 위턱 -30, 아래턱 184. 닫히는 순간 살짝 튄다)
	var bounce: float = 0.0
	if tb >= close and tc < 0.0: bounce = 3.0 * exp(-(tb - close) * 26.0) * cos((tb - close) * 60.0)
	var uy: float = lerp(-322.0, -30.0, k) + bounce
	var ly: float = lerp(486.0, 184.0, k) - bounce
	var jm := Color(lit, lit, lit, ja * va)
	if ja > 0.01:
		c.draw_texture_rect(T_LOWER, Rect2(0, roundf(ly * 2.0) / 2.0, 270, 300), false, jm)
		c.draw_texture_rect(T_UPPER, Rect2(0, roundf(uy * 2.0) / 2.0, 270, 300), false, jm)
	# 닫히는 순간: 맞물린 틈의 섬광
	var snap = g.A.fx.get("ouro-snap")
	if snap != null and tb >= close and (tb - close) * snap.fps < snap.n:
		D.fx_frame(c, snap, int((tb - close) * snap.fps), seam.x, seam.y, 1.0, Color(1, 1, 1, va))
	# 제 꼬리를 문 금빛 고리: 어둠 속에서 머리부터 한 바퀴 불이 붙고, 다 이어지는 순간 번쩍인다. 삼킨 만큼 크다
	var f: float = min(1.0, bu.show)
	var es: float = lerp(0.5, 1.0, f)
	var ec := Vector2(C.W * 0.5, 214.0)
	var ig: float = clamp((tb - close - (BU.dark - 0.17)) / 0.17, 0.0, 1.0)
	if ig > 0.0:
		var ea := 1.0
		var esc: float = es
		var em := Color(0.62, 0.5, 0.36)
		if tc >= 0.0:
			esc = es * (1.0 + 0.1 * (1.0 - exp(-tc * 7.0)))
			ea = 1.0 - clamp((tc - 0.3) / (BU.after - 0.3), 0.0, 1.0)
			em = Color.WHITE
		_emblem(c, ec, 168.0 * esc, ig, Color(em, ea))
		var fl = g.A.fx.get("ouro-flash")
		if tc >= 0.0 and fl != null and tc * fl.fps < fl.n: D.fx_frame(c, fl, int(tc * fl.fps), ec.x, ec.y, esc)
		if tc >= 0.0:
			var gk: float = 0.5 * ea * (0.4 + 0.6 * f)
			var gr: float = 58.0 * esc
			var gp: Vector2 = ec + D.off
			D.glow.append(func(c2: CanvasItem):
				c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				c2.draw_arc(gp, gr, 0.0, TAU, 48, Color(GOLD.r * gk * 0.5, GOLD.g * gk * 0.5, GOLD.b * gk * 0.5), 26.0)
				c2.draw_arc(gp, gr, 0.0, TAU, 48, Color(GOLD.r * gk, GOLD.g * gk, GOLD.b * gk), 12.0))
	# 물린 자국: 화면의 적마다 이빨이 맞물린다
	var ch = g.A.fx.get("ouro-chomp")
	if ch != null:
		for h in bu.hits:
			if h.t * ch.fps < ch.n: D.fx_frame(c, ch, int(h.t * ch.fps), h.x, h.y, 1.7 if h.big else 1.0)

## 금빛 고리 그림을 머리(맨 위)에서부터 몸을 따라 sweep(0~1)만큼만 드러낸다 (부채꼴로 잘라 그린다)
func _emblem(c: CanvasItem, ctr: Vector2, size: float, sweep: float, mod: Color) -> void:
	if mod.a <= 0.01: return
	if sweep >= 0.999:
		c.draw_texture_rect(T_RING, Rect2(ctr - Vector2(size, size) * 0.5, Vector2(size, size)), false, mod)
		return
	# 머리는 통째로 먼저 보이게 조금 앞(오른쪽)에서 시작해 반시계로 돈다
	var a0: float = UP + 0.42
	var n: int = maxi(4, int(48.0 * sweep))
	var i := 0
	while i < n:   # 볼록한 조각(90도 이하)으로 나눠 그린다
		var j: int = mini(n, i + 8)
		var pts := PackedVector2Array([ctr])
		var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
		for q in range(i, j + 1):
			var d := Vector2.from_angle(a0 - (TAU * sweep) * q / n) * 0.7
			pts.append(ctr + d * size)
			uvs.append(Vector2(0.5, 0.5) + d)
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(mod)
		c.draw_polygon(pts, cols, uvs, T_RING)
		i = j

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var o := Vector2(p.x, p.y - p.hop)
	# 이빨 자국: 적 머리 위에 금빛 송곳니 자국이 쌓인다
	if p.up.fang > 0:
		for eid in k.fang:
			var f: Dictionary = k.fang[eid]
			var e = f.e
			if e.dead or f.n <= 0: continue
			var fa: float = clamp(f.t / 0.4, 0.0, 1.0)
			for i in f.n:
				var fx: float = e.x + (i - (f.n - 1) * 0.5) * 4.0
				var fy: float = e.y - e.r - 5.0
				c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 1.2, fy), Vector2(fx + 1.2, fy), Vector2(fx, fy + 3.2)]), Color(PALE if f.n >= FANG.max else GOLD, fa))
	# 굴렁쇠: 튕겨 떨어지는 고리. 받을 수 있는 높이에 오면 둘레가 밝아진다
	for d in k.drops:
		var dq := Vector2(d.x, d.y)
		# 적 탄과 헷갈리지 않게 떨어지는 동안은 흐리고 꼬리가 길다
		D.streak(c, dq - Vector2(d.vx, d.vy).normalized() * 20.0, dq, GOLD, 0.35, 2.4)
		_snake_ring(c, dq, 4.0 * HOOP.sc, d.t * 11.0 + d.sd, 0.6)
		D.ring(c, dq, 9.0, PALE, 0.1 + 0.7 * clamp(1.0 - absf(p.y - d.y) / 120.0, 0.0, 1.0), 0.0, TAU, 1.0)
	# 똬리: 적을 감아 도는 고리
	for cl in k.coils:
		if cl.e.dead: continue
		var q: Vector2 = _coil_pos(cl)
		var ha: float = cl.a0 + cl.dir * (cl.t / (COIL.n * COIL.iv)) * TAU
		D.ring(c, Vector2(cl.e.x, cl.e.y), cl.e.r + 3.0, GOLD, 0.35, min(ha, ha - cl.dir * 1.6), max(ha, ha - cl.dir * 1.6), 1.0)
		_snake_ring(c, q, 3.6, cl.t * 20.0, 1.0)
	# 발톱: 세 줄 할퀸 자국
	for sl in k.slashes:
		var u: float = sl.t / 0.24
		var grow: float = clamp(u / 0.35, 0.0, 1.0)
		var sa: float = 1.0 - u * u
		for j in 3:
			var off: float = (j - 1) * 4.5 * sl.sc
			var a0: Vector2 = Vector2(sl.x + off - sl.flip * 7.0 * sl.sc, sl.y - 9.0 * sl.sc + absf(j - 1.0) * 2.0)
			var a1: Vector2 = Vector2(sl.x + off + sl.flip * 7.0 * sl.sc, sl.y + 9.0 * sl.sc - absf(j - 1.0) * 2.0)
			D.streak(c, a0, a0.lerp(a1, grow), PALE, sa, 1.6)
	# 날갯짓: 떠난 자리에서 날개가 내리쳐지고 바람 고리가 퍼진다
	if not k.flap.is_empty():
		var fl: Dictionary = k.flap
		var u2: float = fl.t / 0.45
		var fo := Vector2(fl.x, fl.y)
		D.ring(c, fo, fl.r * (0.35 + 0.65 * sqrt(u2)), PALE, 0.8 * (1.0 - u2), 0.0, TAU, 1.5)
		D.ring(c, fo, fl.r * (0.2 + 0.5 * sqrt(u2)), GOLD, 0.4 * (1.0 - u2), 0.0, TAU, 1.0)
		for j in 6:
			# 바람결: 바깥으로 밀려 나가는 짧은 줄
			var wa: float = j * TAU / 6.0 + 0.4
			var w0: Vector2 = fo + Vector2.from_angle(wa) * fl.r * (0.3 + 0.5 * u2)
			D.streak(c, w0, w0 + Vector2.from_angle(wa + 0.5) * 7.0, PALE, 0.5 * (1.0 - u2), 1.0)
	# 도약 중: 기체의 검은 날개가 위에서 아래로 한 번 친다
	if p.dash_t > 0.0:
		var dk: float = g.dash_k(p)
		for sd in [-1.0, 1.0]:
			_wing(c, o + Vector2(sd * 3.0, -6.0), sd, 26.0, 0.35 + 1.25 * dk, 0.3, 0.9 * (1.0 - dk * dk * 0.6))
	# 꼬리 후리기: 내려앉은 자리를 한 바퀴 도는 꼬리
	if not k.tail.is_empty():
		var tl: Dictionary = k.tail
		var u3: float = clamp(tl.t / TAIL.t, 0.0, 1.0)
		var ta: float = 1.0 - clamp((tl.t - TAIL.t) / 0.15, 0.0, 1.0)
		var to := Vector2(tl.x, tl.y)
		var hd: float = tl.a0 + u3 * TAU
		var tn: int = 14
		var tp := PackedVector2Array()
		for i in tn + 1:
			var w1: float = float(i) / tn
			tp.append(to + Vector2.from_angle(hd - (1.0 - w1) * 2.2 * min(1.0, u3 * 3.0)) * TAIL.r * (0.55 + 0.45 * w1))
		c.draw_polyline(tp, Color(GOLD, 0.8 * ta), 4.4, true)
		c.draw_polyline(tp, Color(INK, ta), 3.0, true)
		D.ring(c, to, TAIL.r, PALE, 0.6 * ta, hd - 1.2, hd, 1.5)
	# 여유: 기체 둘레의 뱀 고리가 여유만큼 이어지고, 가득 차면 제 꼬리를 문다
	if not g.dead and not p.gone and (k.bu.is_empty() or k.bu.bitten):
		var ez: float = k.ease
		if ez > 0.03:
			var full: bool = ez >= 1.0
			var ra: float = (0.75 if full else 0.5) * (1.0 if p.local else 0.6)
			_snake_ring(c, o + Vector2(0, 2.0), 14.0, UP + g.time * (0.9 if full else 0.0), ra, ez, 1.8)
			if full and k.full_t < 0.35:
				D.ring(c, o + Vector2(0, 2.0), 14.0 + k.full_t * 26.0, PALE, 0.9 * (1.0 - k.full_t / 0.35), 0.0, TAU, 1.5)
	# 버스트: 기체 둘레를 도는 삼키는 고리
	if not k.bu.is_empty(): _draw_maw_ring(c, g, p, k.bu)
