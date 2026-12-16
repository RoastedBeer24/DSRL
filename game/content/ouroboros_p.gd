# 우로보로스 — 용왕. 용암 용의 둥지 서열 1위. 서양 드래곤이고, 균열과 상관없이 순수하게 강하다. 느긋하고 여유로운 한량.
# 꽁꽁 싸맨 북방 귀족 차림(털모자, 검정·금 긴 외투). 상징은 '제 꼬리를 문 뱀'.
# 키트: 고리뱀(제 꼬리를 문 작은 뱀 고리가 양옆에서 번갈아 굴러 나가 적을 쫓아가 물고, 주인에게 돌아온다) /
#       용왕의 숨결(느긋하게 내쉬는 금빛 숨결 덩이가 곧게 올라가며 적을 꿰뚫는다. 가까울수록 셈) /
#       고유 구조 '여유'(천천히 움직이거나 서 있으면 차고, 빠르게 움직이면 천천히 준다. 찰수록 숨결이 크고 진해진다.
#       기체 둘레의 뱀 고리가 여유만큼 이어지고, 가득 차면 제 꼬리를 문다) /
#       날갯짓 도약(검은 날개를 한 번 치고 뛰어오른다. 날갯짓 바람이 떠난 자리 둘레의 적을 친다) /
#       버스트 '꼬리를 문 용'(잠깐 본모습을 드러낸다: 등 뒤로 거대한 날개와 뿔 달린 머리가 떠오르고 굵은 숨결 기둥을 위로 뿜는다.
#       그동안 거대한 뱀의 용이 화면 가장자리를 따라 한 바퀴 돌며 몸에 닿은 적 탄을 삼키고, 제 꼬리를 무는 순간 화면의 적을 모두 친다).
# 담뱃대·연기·금화는 쓰지 않는다(사용자 확정). 용의 숨결·발톱·날개(바람)·꼬리·꼬리 문 뱀 고리만 쓴다.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 탄과 이펙트는 코드로 그리고, 터짐만 공용 efx-pop-gold 를 쓴다.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·취약은 g.hurt·g.vuln 이 호스트에서만 준다. 탄을 지우는 것은 g.block_bullet.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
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
var price := 0
var burst_name := "꼬리를 문 용"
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
# ── 고유 구조 '여유' (0~1). 움직이는 빠르기가 저속 빠르기 × slow 아래면(서 있거나 저속 이동) fill 초에 가득 차고,
#    그보다 빠르면 drain 초에 걸쳐 천천히 준다(대시 중에는 그대로). 가득 찼을 때 숨결 피해 +dmg, 크기 +size (임시값)
const EASE := {"fill": 1.0, "drain": 2.2, "slow": 1.25, "dmg": 0.35, "size": 0.4, "start": 0.5}
# ── 대시: 날갯짓 도약. 떠나는 자리 둘레 r 안의 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const FLAP := {"dmg": 26.0, "r": 30.0}
# ── 버스트 '꼬리를 문 용' (임시값)
#   wind 초 동안 본모습(거대한 날개·머리)이 떠오르고 화면이 어두워진다. 그 뒤 lap 초(버스트 지속 배율) 동안:
#   ① 숨결 기둥: 기체 위로 폭 col_w 의 굵은 숨결. 기둥 안의 적에게 초당 col_dps, 기둥에 닿은 적 탄을 지운다.
#   ② 뱀의 용: 화면 가장자리 타원 길(LOOP)을 아래에서 시작해 한 바퀴 돈다. 머리(head_r)에 닿은 적에게 bite(적마다 한 번),
#      지나온 몸(body_r)에 닿은 적 탄을 삼키고 몸에 닿은 적에게 초당 body_dps.
#   한 바퀴를 다 돌아 제 꼬리를 물면: 화면의 적 모두 fin, 남은 탄 모두 지움. 고리는 적장 쪽으로 조여 들며 사라진다(after 초, 보기용)
const BU := {"wind": 0.45, "lap": 2.2, "col_w": 44.0, "col_dps": 55.0, "tick": 0.1, "head_r": 20.0, "bite": 50.0, "body_r": 9.0, "body_dps": 30.0,
	"fin": 235.0, "after": 0.55, "veil": 0.42}
const LOOP := {"cx": 135.0, "cy": 218.0, "rx": 112.0, "ry": 172.0, "a0": PI / 2.0}

# ── 고유 강화 수치 (임시값)
const JOR := {"gap": 0.5, "dmg": 18.8, "pen": 2, "r": 7.0, "sc": 1.9, "sp": 400.0, "turn": 5.5}             # 세계뱀: 큰 고리 하나가 꿰뚫는다
const COIL := {"n": 3, "iv": 0.11, "k": 0.08}                                                              # 똬리: 문 적을 감아 n 번 더 조인다
const FANG := {"max": 5, "t": 2.5, "k": [0.03, 0.045]}                                                       # 이빨 자국: 같은 적을 물수록 고리 피해가 는다
const LONG := {"size": 1.2, "far": 0.84, "gap": 0.92}                                                      # 긴 숨
const GALE := {"r": 1.5, "dmg": 1.15, "pen": 6}                                                              # 날개바람: 넓게 번지는 숨결
const KING := {"sp": 1.7, "far": 0.92, "dmg": 1.0, "r": 0.8}                                                  # 용왕의 불: 좁고 빠르고 멀어도 거의 약해지지 않는다
const CLAW := {"gap": 0.7, "dmg": 3.0, "range": 100.0, "t": 2.0, "k": 0.04}                                  # 발톱: 가까운 적을 할퀸다
const REB := {"max": 30, "dmg": 5.0}                                                                         # 윤회: 삼킨 탄을 고리뱀으로 되돌린다
const ROAR := {"w": 1.8, "dps": 1.25}                                                                        # 포효: 숨결 기둥이 넓고 뜨거워진다
const MAJ := {"t": 8.0, "k": 0.78}                                                                           # 용왕의 여유
const TAIL := {"r": 34.0, "dmg": 22.0, "t": 0.26}                                                            # 꼬리 후리기
const GUST := {"r": 1.4, "cd": 0.8}                                                                          # 돌풍

var stats := {"speed": 148.0, "focus_speed": 66.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"음, 끝났나. 서두를 것 없다고 했잖나. 자, 돌아가서 한숨 자야겠군.\"", "lose": "\"허, 이거 참. 오랜만에 몸을 썼더니…… 조금만 누웠다 가지.\""}
var info := {
	"world": "용암 용의 둥지 하늘",
	"intro": "용의 둥지 서열 1위, 용왕. 제 꼬리를 문 뱀을 상징으로 삼는 오래된 용이다. 털모자와 검정·금 긴 외투로 꽁꽁 싸맨 채 좀처럼 모습을 드러내지 않고, 서열 다툼조차 느긋하게 내려다보기만 한다. 균열의 힘 따위는 빌린 적이 없다. 그저 강할 뿐이다. 둥지가 시끄러워져 낮잠을 설쳤다며, 산책 삼아 하늘로 나왔다.",
	"trait": "제 꼬리를 문 뱀 고리가 적을 쫓아가 물고 돌아온다. 서두르지 않을수록(서 있거나 저속 이동) '여유'가 차 숨결이 크고 진해진다.",
	"skills": [
		["기본 공격", "고리뱀. 제 꼬리를 문 작은 뱀 고리가 양옆에서 번갈아 굴러 나가 적을 쫓아가 물고, 주인에게 돌아온다."],
		["보조", "용왕의 숨결. 느긋하게 내쉬는 금빛 숨결이 곧게 올라가며 적을 꿰뚫는다. 가까울수록 세다. 천천히 움직이거나 서 있으면 '여유'가 차서 숨결이 크고 진해진다(빠르게 움직이면 천천히 준다)."],
		["버스트", "꼬리를 문 용. 잠깐 본모습을 드러낸다. 굵은 숨결 기둥을 위로 뿜고, 거대한 뱀의 용이 화면을 한 바퀴 돌며 적 탄을 삼킨다. 제 꼬리를 무는 순간 화면의 적을 모두 친다."],
		["대시", "날갯짓 도약. 검은 날개를 한 번 치고 뛰어오른다. 날갯짓 바람이 떠난 자리 둘레의 적을 친다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "jormun", "branch": "기본 · 변형", "name": "세계뱀", "max": 1, "cat": "atk", "excl": ["coil"],
			"desc": func(_lv): return "고리뱀 대신 %.1f초마다 큰 뱀 고리 하나(피해 %.1f, 적 %d명 꿰뚫음)가 적을 쫓는다." % [JOR.gap, JOR.dmg, JOR.pen + 1]},
		{"id": "coil", "branch": "기본 · 변형", "name": "똬리", "max": 1, "cat": "atk", "excl": ["jormun"],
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
		{"id": "rebirth", "branch": "버스트 · 변형", "name": "윤회", "max": 1, "cat": "atk", "excl": ["roar"],
			"desc": func(_lv): return "삼킨 적 탄을 품었다가, 꼬리를 무는 순간 고리뱀으로 되돌려 적을 쫓게 한다(최대 %d마리, 피해 %d)." % [REB.max, REB.dmg]},
		{"id": "roar", "branch": "버스트 · 변형", "name": "포효", "max": 1, "cat": "atk", "excl": ["rebirth"],
			"desc": func(_lv): return "숨결 기둥이 %d%% 넓어지고 피해 +%d%%." % [roundi((ROAR.w - 1.0) * 100.0), roundi((ROAR.dps - 1.0) * 100.0)]},
		{"id": "majesty", "branch": "버스트", "name": "용왕의 여유", "max": 2, "cat": "atk",
			"desc": func(lv): return ("버스트 뒤 %d초 동안 '여유'가 가득 찬 채로 줄지 않는다." % MAJ.t) if lv == 1 \
				else "그동안 고리뱀도 %d%% 더 자주 나간다." % roundi((1.0 / MAJ.k - 1.0) * 100.0)},
		{"id": "tailsweep", "branch": "대시 · 변형", "name": "꼬리 후리기", "max": 1, "cat": "atk",
			"desc": func(_lv): return "내려앉으며 꼬리로 둘레(반지름 %d)를 한 바퀴 후려친다(피해 %d, 닿은 적 탄 지움)." % [TAIL.r, TAIL.dmg]},
		{"id": "gust", "branch": "대시", "name": "돌풍", "max": 2, "cat": "util",
			"desc": func(lv): return ("날갯짓 바람이 %d%% 넓어지고, 그 안의 적 탄을 날려 지운다(피한 것으로 센다)." % roundi((GUST.r - 1.0) * 100.0)) if lv == 1 \
				else "대시 대기 시간 -%d%%." % roundi((1.0 - GUST.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= GUST.cd},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "br_cd": 0.2, "bn": 0, "ease": EASE.start, "spd": 0.0, "last": Vector2(p.x, p.y), "full_t": 9.0,
		"fang": {}, "coils": [], "claw_cd": 0.3, "slashes": [], "maj_t": 0.0, "flap": {}, "tail": {}, "bu": {}}
	var k: Dictionary = p.kit
	k.draw_ring = func(c, s): _draw_ring(c, g, s)
	k.draw_puff = func(c, s): _draw_puff(c, g, s)
	k.draw_sheet = func(c, s):
		var sh = g.A.fx.get(s.fx)
		if sh == null: return
		D.fx_frame(c, sh, int(s.t * sh.fps * s.get("spd", 1.0)), s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.ring_hit = func(s, e): _ring_hit(g, p, s, e)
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
	elif k.spd <= p.def.stats.focus_speed * EASE.slow: k.ease = min(1.0, k.ease + dt / EASE.fill)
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
		else:
			k.fire_cd += RING.gap * rate
			_ring(g, p, p.x + k.side * RING.dx, p.y + RING.dy, UP + k.side * kick * [0.8, 1.0, 1.2][k.n % 3])
	_update_rings(g, p, dt)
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
		s.dmg = s.d0 * lerp(1.0, s.far, clamp((d - BREATH.d0) / (BREATH.d1 - BREATH.d0), 0.0, 1.0))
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
	g.add_shot({"x": m.x, "y": m.y, "ang": UP + sin(k.bn * 1.7) * BREATH.sway * (0.4 if kind == 2 else 1.0), "sp": sp, "dmg": dmg, "d0": dmg, "far": far,
		"r": r, "r0": r, "pen": pen, "turn": BREATH.turn, "range": BREATH.range, "life": BREATH.life * BREATH.sp / sp, "owner": p.idx, "src": "sub", "br": true, "heat": ez, "kind": kind,
		"seed": k.bn % 8, "draw": k.draw_puff})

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

# ══ 버스트: 꼬리를 문 용
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var lap: float = BU.lap * p.mods.bdur
	k.bu = {"t": 0.0, "wind": BU.wind, "lap": lap, "shut": BU.wind + lap, "end": BU.wind + lap + BU.after, "closed": false,
		"col_tick": 0.0, "body_tick": 0.0, "bit": {}, "eaten": [], "tx": LOOP.cx, "ty": 110.0}
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = max(g.shake, 0.18)
	_sfx(g, "powerup", 0.1, 0.9)
	_sfx(g, "shift", 0.1, 0.5)
	if p.up.majesty > 0: k.maj_t = MAJ.t * p.mods.bdur + BU.wind + lap

## 뱀의 용이 도는 타원 길 위의 점 (a 는 타원 매개 각)
func _loop_pt(a: float) -> Vector2:
	return Vector2(LOOP.cx + cos(a) * LOOP.rx, LOOP.cy + sin(a) * LOOP.ry)

## 한 바퀴 진행도 0~1
func _lap_u(bu: Dictionary) -> float:
	return clamp((bu.t - bu.wind) / bu.lap, 0.0, 1.0)

## q 가 지금까지 지나온 몸(진행도 u 까지)에 pad 안으로 닿았는가
func _on_body(q: Vector2, u: float, pad: float) -> bool:
	var a: float = atan2((q.y - LOOP.cy) / LOOP.ry, (q.x - LOOP.cx) / LOOP.rx)
	if fposmod(a - LOOP.a0, TAU) > u * TAU: return false
	return q.distance_to(_loop_pt(a)) < pad

func _col_w(p) -> float:
	return BU.col_w * (ROAR.w if p.up.roar > 0 else 1.0)

func _eat(g, p, bu: Dictionary, b) -> void:
	if p.up.rebirth > 0 and bu.eaten.size() < REB.max: bu.eaten.append(Vector2(b.x, b.y))
	g.block_bullet(b)

func _strongest(g):
	var best = null
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > C.H or (e.boss and g.foe_away(e)): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var bu: Dictionary = k.bu
	if bu.is_empty(): return
	bu.t += dt
	var t: float = bu.t
	if t >= bu.wind and not bu.closed:
		var u: float = _lap_u(bu)
		var head: Vector2 = _loop_pt(LOOP.a0 + u * TAU)
		var hw: float = _col_w(p) * 0.5
		# 삼키기: 숨결 기둥과 지나온 몸에 닿은 적 탄
		for b in g.bul:
			if b.dead: continue
			var q := Vector2(b.x, b.y)
			if (absf(b.x - p.x) < hw + b.b.r and b.y < p.y - 12.0) or _on_body(q, u, BU.body_r + b.b.r) or q.distance_to(head) < BU.head_r + b.b.r:
				_eat(g, p, bu, b)
		# 머리: 닿은 적을 한 번 문다
		for e in g.foes:
			if e.dead or bu.bit.has(e.id) or head.distance_to(Vector2(e.x, e.y)) > BU.head_r + e.r: continue
			bu.bit[e.id] = true
			g.hurt(e, BU.bite, p.idx, "burst")
			_vfx(g, p, "efx-pop-gold", e.x, e.y, 1.0)
		# 숨결 기둥
		bu.col_tick -= dt
		if bu.col_tick <= 0.0:
			bu.col_tick += BU.tick
			var dps: float = BU.col_dps * (ROAR.dps if p.up.roar > 0 else 1.0)
			for e in g.foes:
				if not e.dead and absf(e.x - p.x) < hw + e.r and e.y < p.y - 8.0: g.hurt(e, dps * BU.tick, p.idx, "burst")
		# 몸에 닿은 적
		bu.body_tick -= dt
		if bu.body_tick <= 0.0:
			bu.body_tick += 0.2
			for e in g.foes:
				if not e.dead and _on_body(Vector2(e.x, e.y), u, BU.body_r + e.r): g.hurt(e, BU.body_dps * 0.2, p.idx, "burst")
	# 제 꼬리를 문다: 화면의 적을 모두 치고 남은 탄을 지운다
	if not bu.closed and t >= bu.shut:
		bu.closed = true
		var tgt = _strongest(g)
		if tgt:
			bu.tx = tgt.x
			bu.ty = tgt.y
		g.shake = max(g.shake, 0.4)
		if _flash_ok(g, p): g.flash = max(g.flash, 0.08)
		_sfx(g, "boom", 0.1, 0.8)
		_sfx(g, "clear", 0.1, 0.8)
		for e in g.foes:
			if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
			g.hurt(e, BU.fin, p.idx, "burst")
			_vfx(g, p, "efx-pop-gold", e.x, e.y, 1.6 if e.boss else 1.0)
		for b in g.bul: _eat(g, p, bu, b)
		# 윤회: 삼킨 탄이 고리뱀으로 돌아와 적을 쫓는다
		for i in bu.eaten.size():
			var q: Vector2 = bu.eaten[i]
			_ring(g, p, q.x, q.y, UP + sin(i * 2.3) * 1.2, {"dmg": REB.dmg, "src": "burst", "child": true, "range": 520.0, "life": 2.6, "sc": 0.8})
	if t >= bu.end: k.bu = {}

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

## 숨결 덩이: 앞이 둥글고 뒤로 가늘어지는 불꽃 (흰 심지 → 흰 금 → 금 → 호박빛 테). 여유(heat)가 찰수록 진하고 심지가 크다
func _draw_puff(c: CanvasItem, g, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	var dir := Vector2.from_angle(s.ang)
	var nr := Vector2(-dir.y, dir.x)
	var r: float = s.r
	var heat: float = s.get("heat", 0.0)
	var kind: int = s.get("kind", 0)
	var a: float = clamp((s.life - s.t) / 0.2, 0.0, 1.0)
	var fl: float = 1.0 + 0.12 * sin(g.time * 26.0 + s.seed * 1.9)
	var tail: float = r * (3.4 if kind == 2 else 2.5) * fl
	var wid: float = r * (0.8 if kind == 2 else 1.0)
	var rim: Color = PALE.lerp(Color("bfe8ff"), 0.5) if kind == 2 else AMBER
	var body: Color = Color.WHITE.lerp(PALE, 0.5) if kind == 2 else GOLD
	# 바깥 테 → 본색 → 심지 차례로 겹쳐 매끈한 불꽃 모양
	var layers := [[1.2, Color(rim, (0.22 + 0.2 * heat) * a)], [0.92, Color(body, (0.6 + 0.3 * heat) * a)], [0.62, Color(PALE, (0.8 + 0.2 * heat) * a)], [0.3 + 0.14 * heat, Color(1, 1, 1, a)]]
	for l in layers:
		var rr: float = wid * l[0]
		var tip: Vector2 = q - dir * tail * l[0]
		# 둥근 머리(반원) + 뒤로 가늘어지는 꼬리를 한 다각형으로 (겹쳐 칠하면 반투명 테가 이중으로 진해진다)
		var pts := PackedVector2Array()
		for j in 9: pts.append(q + Vector2.from_angle(s.ang - PI / 2.0 + j * PI / 8.0) * rr)
		pts.append(tip)
		c.draw_colored_polygon(pts, l[1])
	if kind == 1:
		# 날개바람: 양옆으로 번지는 바람결
		for sd in [-1.0, 1.0]:
			var w0: Vector2 = q + nr * sd * r * 1.1
			D.streak(c, w0 - dir * r * 1.6 + nr * sd * r * 0.5, w0, PALE, 0.45 * a, 1.0)
	if heat > 0.6 and s.seed % 2 == 0:
		# 여유가 찬 숨결: 곁에 불티가 인다
		var sp: Vector2 = q - dir * r * (1.0 + fposmod(g.time * 3.0 + s.seed * 0.37, 1.0) * 1.5) + nr * sin(g.time * 9.0 + s.seed) * r
		D.dot(c, Rect2(sp.x, sp.y, 1, 1), PALE, 0.5 * a)
	var gp: Vector2 = q + D.off
	var gk: float = (0.1 + 0.08 * heat) * a
	var gr: float = r * 1.5
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(gp, gr * 1.7, Color(GOLD.r * gk * 0.5, GOLD.g * gk * 0.5, GOLD.b * gk * 0.5))
		c2.draw_circle(gp, gr * 1.25, Color(GOLD.r * gk, GOLD.g * gk, GOLD.b * gk))
		c2.draw_circle(gp, gr * 0.8, Color(GOLD.r * gk, GOLD.g * gk, GOLD.b * gk)))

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

## 본모습의 머리: 위를 보는 뿔 달린 용 머리 (어두운 윤곽 + 금빛 눈)
func _dragon_head(c: CanvasItem, h: Vector2, sc: float, a: float, lit := true) -> void:
	var pts := PackedVector2Array()
	for v in [Vector2(-9, 8), Vector2(-13, -2), Vector2(-7, -13), Vector2(-3, -22), Vector2(3, -22), Vector2(7, -13), Vector2(13, -2), Vector2(9, 8)]: pts.append(h + v * sc)
	c.draw_colored_polygon(pts, Color(INK, 0.85 * a))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(GOLD, 0.6 * a), 1.0, true)
	for sd in [-1.0, 1.0]:
		# 뒤로 휘어 뻗은 뿔
		var b0: Vector2 = h + Vector2(sd * 7.0, 3.0) * sc
		var b1: Vector2 = h + Vector2(sd * 12.5, 13.0) * sc
		var b2: Vector2 = h + Vector2(sd * 10.0, 26.0) * sc
		c.draw_polyline(PackedVector2Array([b0, b1, b2]), Color(GOLD, 0.7 * a), 3.4 * sc, true)
		c.draw_polyline(PackedVector2Array([b0, b1, b2]), Color(INK, a), 2.0 * sc, true)
		var ey: Vector2 = h + Vector2(sd * 5.5, -7.0) * sc
		if lit: D.dot(c, Rect2(ey.x - 1.5, ey.y - 1.0, 3, 2), Color(GOLD, a), 0.7 * a)
		else: c.draw_rect(Rect2(ey.x - 1.5, ey.y - 1.0, 3, 2), Color(GOLD, a))
		c.draw_rect(Rect2(ey.x - 0.5, ey.y - 1.0, 1, 2), Color(INK, a))

## 버스트의 밝기 0~1 (떠오르고 사라진다)
func _bu_alpha(bu: Dictionary) -> float:
	return clamp(bu.t / 0.3, 0.0, 1.0) * clamp((bu.end - bu.t) / 0.4, 0.0, 1.0)

## 적 아래: 버스트의 어두운 하늘, 본모습(날개·머리), 화면을 도는 뱀의 용 (보스를 가리지 않게)
func draw_back(c: CanvasItem, g, p) -> void:
	var bu: Dictionary = p.kit.bu
	if bu.is_empty(): return
	var a: float = _bu_alpha(bu)
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), Color(INK, BU.veil * a))
	# 본모습: 등 뒤로 거대한 날개가 펼쳐지고(느릿하게 친다) 뿔 달린 머리가 떠오른다
	var rise: float = clamp(bu.t / bu.wind, 0.0, 1.0)
	var o := Vector2(p.x, p.y - 6.0)
	var flap: float = sin(g.time * 2.6) * 0.07
	for sd in [-1.0, 1.0]:
		_wing(c, o + Vector2(sd * 7.0, -4.0), sd, 132.0 * (0.4 + 0.6 * rise), 0.5 + flap - 0.3 * (1.0 - rise), 0.36 + flap * 0.6, a)
	var h: Vector2 = o + Vector2(0, -34.0 * rise)
	c.draw_line(o, h, Color(INK, 0.85 * a), 15.0)
	_dragon_head(c, h, 1.5, a)
	_draw_loop(c, g, bu, a)

## 화면을 도는 뱀의 용: 금 테를 두른 검은 몸, 안쪽 배 비늘, 뿔 달린 머리. 제 꼬리를 물면 흰 금으로 달아올라 적장 쪽으로 조여 든다
func _draw_loop(c: CanvasItem, g, bu: Dictionary, a: float) -> void:
	if bu.t < bu.wind: return
	var u: float = _lap_u(bu)
	var n: int = maxi(2, int(u * 90.0))
	var k := 1.0          # 조여 드는 배율
	var heat := 0.0
	var ctr := Vector2(LOOP.cx, LOOP.cy)
	if bu.closed:
		var v: float = clamp((bu.t - bu.shut) / BU.after, 0.0, 1.0)
		k = 1.0 - 0.93 * v * v
		heat = 1.0
		ctr = ctr.lerp(Vector2(bu.tx, bu.ty), v)
		a *= 1.0 - v * v
	var pts := PackedVector2Array()
	for i in n + 1:
		var q: Vector2 = _loop_pt(LOOP.a0 + u * TAU * i / n)
		pts.append(ctr + (q - Vector2(LOOP.cx, LOOP.cy)) * k)
	var w: float = 11.0 * max(k, 0.45)
	var bodyc: Color = INK.lerp(PALE, heat * 0.85)
	c.draw_polyline(pts, Color(GOLD, 0.8 * a), w + 2.4, false)
	c.draw_polyline(pts, Color(bodyc, 0.95 * a), w, false)
	# 배 비늘: 안쪽(가운데 쪽)으로 짧은 금빛 눈금이 몸을 따라 흐른다
	var ph: int = int(g.time * 14.0)
	for i in range(1, n):
		if (i + ph) % 3 != 0: continue
		var inw: Vector2 = (ctr - pts[i]).normalized()
		c.draw_line(pts[i] + inw * w * 0.1, pts[i] + inw * w * 0.48, Color(GOLD, 0.7 * a), 1.0)
	# 꼬리 끝
	c.draw_circle(pts[0], w * 0.35, Color(GOLD, 0.8 * a))
	# 머리: 길의 접선 쪽을 본다
	var hd: Vector2 = pts[n]
	var dir: Vector2 = (pts[n] - pts[n - 1]).normalized()
	if dir == Vector2.ZERO: dir = Vector2.LEFT
	c.draw_set_transform(hd + D.off, dir.angle() + PI / 2.0, Vector2.ONE * max(k, 0.5))
	_dragon_head(c, Vector2(0, -6), 1.35, a, false)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	if bu.closed:
		var gp := PackedVector2Array()
		for q in pts: gp.append(q + D.off)
		var gk: float = 0.5 * a
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_polyline(gp, Color(GOLD.r * gk, GOLD.g * gk, GOLD.b * gk), w + 10.0, false))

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
	if not g.dead and not p.gone:
		var ez: float = k.ease
		if ez > 0.03:
			var full: bool = ez >= 1.0
			var ra: float = (0.75 if full else 0.5) * (1.0 if p.local else 0.6)
			_snake_ring(c, o + Vector2(0, 2.0), 14.0, UP + g.time * (0.9 if full else 0.0), ra, ez, 1.8)
			if full and k.full_t < 0.35:
				D.ring(c, o + Vector2(0, 2.0), 14.0 + k.full_t * 26.0, PALE, 0.9 * (1.0 - k.full_t / 0.35), 0.0, TAU, 1.5)
	# 버스트: 숨결 기둥과 꼬리를 무는 순간의 물결
	var bu: Dictionary = k.bu
	if not bu.is_empty(): _draw_column(c, g, p, bu)

## 본모습의 숨결 기둥: 기체 위로 화면 끝까지. 가장자리 호박빛 → 금 → 흰 심지, 위로 흐르는 결
func _draw_column(c: CanvasItem, g, p, bu: Dictionary) -> void:
	var t: float = bu.t
	if bu.closed:
		var v: float = t - bu.shut
		if v < 0.4:
			var q := Vector2(bu.tx, bu.ty)
			D.ring(c, q, 20.0 + v * 700.0, PALE, 1.0 - v / 0.4, 0.0, TAU, 3.0)
			D.ring(c, q, 10.0 + v * 480.0, GOLD, 0.7 * (1.0 - v / 0.4), 0.0, TAU, 2.0)
		return
	if t < bu.wind:
		# 숨을 들이쉰다: 입가로 빛이 모인다
		var u: float = t / bu.wind
		D.ring(c, Vector2(p.x, p.y - 26.0), 22.0 * (1.0 - u) + 3.0, PALE, 0.8 * u, 0.0, TAU, 1.5)
		return
	var open: float = clamp((t - bu.wind) / 0.15, 0.0, 1.0) * clamp((bu.shut - t) / 0.12, 0.0, 1.0)
	var hw: float = _col_w(p) * 0.5 * open
	var y1: float = p.y - 40.0
	var x: float = p.x
	var fl: float = 1.0 + 0.06 * sin(g.time * 31.0)
	for l in [[1.0, Color(AMBER, 0.28)], [0.78, Color(GOLD, 0.55)], [0.5, Color(PALE, 0.8)], [0.24, Color(1, 1, 1, 0.95)]]:
		var w: float = hw * l[0] * fl
		# 입가에서 벌어져 올라가는 기둥
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.25, y1), Vector2(x - w, y1 - 26.0), Vector2(x - w, -8.0), Vector2(x + w, -8.0), Vector2(x + w, y1 - 26.0), Vector2(x + w * 0.25, y1)]), l[1])
	# 위로 흐르는 결
	for i in 9:
		var sx: float = x + (fposmod(i * 0.37 + 0.11, 1.0) * 2.0 - 1.0) * hw * 0.8
		var sy: float = y1 - 20.0 - fposmod(g.time * (260.0 + i * 31.0) + i * 67.0, max(40.0, y1))
		c.draw_line(Vector2(sx, sy), Vector2(sx, sy - 14.0), Color(1, 1, 1, 0.5 * open), 1.0)
	var gx: float = x + D.off.x
	var gk: float = 0.3 * open
	var gw: float = hw + 8.0
	var gy: float = y1 + D.off.y
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_rect(Rect2(gx - gw, -8.0, gw * 2.0, gy + 8.0), Color(GOLD.r * gk, GOLD.g * gk, GOLD.b * gk)))
