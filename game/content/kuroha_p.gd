# 쿠로하 — 검은 여우 무녀 (보스였던 캐릭터, GDD 3.8). 코하쿠의 소꿉친구로, 차원의 균열을 막아 내다 정신이 무너져 돌아섰던 아이.
# 키트(확정): 쫓아가는 검은 부적과 쌓이면 터지는 저주 표식 / 먹물 부채 산탄(가까울수록 셈) /
#            그림자 순간이동(떠난 자리에 여우불이 남아 터짐) / 버스트 '흑월'(검은 달이 탄을 빨아들였다가 깨지며 먹물 비).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/kuroha-*.js → assets/fx/.
# 보기용 이펙트(돌리거나 키워 그리는 것)는 판정 없는 탄(dmg 0, r -999)으로 그린다: 캐릭터 update 는 양쪽 화면에서 돌므로 각자 그린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const CRIMSON := Color("ff3a5a")
const VIOLET := Color("b47aff")

var id := "kuroha"
var name := "쿠로하"
var title := "검은 여우 무녀"
var asset := "kuroha"          # assets/characters/kuroha-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/kuroha-portrait-*)
var color := Color("ff6a7a")
var unlock := true
var unlock_boss := "kuroha"    # 보스 쿠로하를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "kuroha"        # 혼자 할 때 보스 쿠로하가 나오지 않는다
# 대화 표정: 보스 초상화는 base·angry·smirk 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
var face_alias := {"smile": "smirk", "laugh": "smirk", "grin": "smirk", "smug": "smirk", "soft": "base", "sad": "base", "cry": "base",
	"teary": "base", "serious": "base", "surprised": "base", "flustered": "base", "shock": "angry", "resolute": "angry", "damaged": "angry", "pout": "angry"}
# 대시: 그림자에 가라앉았다 나타나는 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}

# ── 기본 공격: 검은 부적 gap 초마다 n 장, 장당 dmg (임시값)
const TAL := {"gap": 0.14, "n": 2, "dmg": 2.9, "sp": 420.0, "turn": 1.8, "range": 260.0}
# 저주 표식: 한 적에게 need 장이 맞으면 터진다(dmg). keep 초 동안 안 맞으면 사라진다 (임시값)
const CURSE := {"need": 6, "dmg": 10.0, "keep": 3.0}
# ── 보조: 먹물 부채. gap 초마다 방울 n 개를 앞쪽 ±spread(저속 ±focus)로. 날아간 거리에 따라 피해가 near → far 로 준다 (임시값)
const FAN := {"gap": 0.62, "n": 7, "spread": 0.42, "focus": 0.15, "sp": 320.0, "life": 0.42, "near": 6.0, "far": 2.0}
# ── 대시: 떠난 자리의 여우불. t 초 뒤 반지름 r 로 터져 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const WISP := {"t": 0.55, "r": 30.0, "dmg": 45.0}
# ── 버스트 흑월: 달의 높이 y, 떠오르는 rise 초, 빨아들이는 반경이 suck_t 초에 걸쳐 suck_r 까지, brk 초에 깨진다.
#    먹물 비: rain_t 초 동안 base 방울 + 빨아들인 탄 per 발마다 한 방울(최대 extra), 방울 dmg (임시값)
const MOON := {"y": 150.0, "rise": 0.35, "suck_t": 1.3, "suck_r": 560.0, "brk": 1.9, "rain_t": 1.0, "base": 26, "per": 2, "extra": 24, "dmg": 16.0}
# ── 고유 강화 수치 (임시값)
const ECHO := {"t": 0.45, "k": 0.3}                       # 그림자 부적: 맞은 뒤 t 초에 피해 k 배로 한 번 더
const GREAT := {"gap": 0.42, "dmg": 30.0, "marks": 3}     # 큰 흑부: 간격, 피해, 한 번에 쌓는 표식
const DEEP := {"need": 4, "vuln_t": 3.0, "vuln": 0.2, "spread_r": 36.0, "spread_n": 2}
const SPREAD := {"slow_t": 1.5, "slow": 0.3, "dot_t": 3.0, "dot": 2.0}
const CLOUD := {"t": 1.2, "r": 13.0, "dps": 9.0}
const WAVE := {"dmg": 11.0, "sp": 260.0, "life": 0.75, "pen": 3, "clear": 9.0}
const MORE := {"gap_k": 0.85, "extra": 1}
const ECLIPSE := {"more": 3.0}
const BLOOD := {"marks": 2, "cap": 80}
const CRESC := {"t": 10.0, "gap": 0.45, "dmg": 7.0}
const WISPS := {"n": 3, "sp": 210.0, "dmg": 26.0, "r": 18.0}
const STEP := {"clear_r": 24.0, "r_k": 1.6}
# 진화 '먹물 저주' (깊은 저주 + 번지는 먹): 먹이 스민 적에게 터지는 저주는 피해 +more, 터지면 둘레 r 로 먹이 튀어 k 배 피해 (임시값)
const EVO := {"more": 0.5, "r": 34.0, "k": 0.5}

# 상점 카드 (deck.gd). '품은 달': 흑월이 머리 위 dy 에 붙어 brk 초 동안 반지름 r 안의 탄만 빨아들이고, 먹물 비가 삼킨 탄마다 한 방울(최대 extra) 는다. 방울 피해는 k 배.
# '한 붓 먹': 부채 한 번의 방울 need 개가 한 적에게 맞으면 저주가 터진다 (임시값)
const CARRY := {"dy": 34.0, "brk": 5.0, "r": 84.0, "extra": 40, "k": 1.5}
const STROKE := {"need": [5, 4]}

# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"…끝났네. 생각보다 시시했어.\"", "lose": "\"하. 이 정도로 끝날 리가… 없잖아.\""}
var info := {
	"world": "요괴의 산 하늘",
	"intro": "요괴의 산 여우 신사에서 배웅과 봉인을 맡은 검은 여우 무녀. 코하쿠의 소꿉친구다. 찢어진 밤 혼자 균열을 막다 속삭임에 무너졌고, 제정신이 돌아온 지금은 앞서 간 코하쿠를 따라 균열을 막으러 간다. 깐깐하고 말이 모나게 나오는데, 그 말투를 제일 싫어하는 건 본인이다.",
	"trait": "부적이 쌓일수록 저주가 터져 오래 붙잡는 적에게 강하다. 가까이 붙으면 먹물 부채가 큰 피해를 준다.",
	"skills": [
		["기본 공격", "검은 부적. 적을 따라가 맞은 적에 저주 표식을 남기고, 표식이 차면 저주가 터진다."],
		["보조", "먹물 부채. 앞쪽으로 먹물 산탄을 흩뿌린다. 가까울수록 세다. 저속 중에는 부채가 좁아진다."],
		["버스트", "흑월. 검은 달이 떠올라 화면의 탄을 빨아들이고, 깨지며 먹물 비를 적에게 쏟는다."],
		["대시", "그림자에 가라앉았다가 도착점에서 솟아난다. 떠난 자리에 여우불이 남아 잠시 뒤 터진다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "shadowtal", "branch": "기본 · 변형", "name": "그림자 부적", "max": 1, "cat": "atk", "excl": ["greattal"],
			"desc": func(_lv): return "부적이 맞은 자리에 그림자가 남아 %.2f초 뒤 같은 적을 한 번 더 친다(%d%%)." % [ECHO.t, ECHO.k * 100]},
		{"id": "greattal", "branch": "기본 · 변형", "name": "큰 흑부", "max": 1, "cat": "atk", "excl": ["shadowtal"],
			"desc": func(_lv): return "부적을 모아 %.2f초마다 큰 흑부 한 장(피해 %d). 맞으면 표식이 %d개 쌓인다." % [GREAT.gap, GREAT.dmg, GREAT.marks]},
		{"id": "deepcurse", "branch": "기본", "name": "깊은 저주", "max": 2, "cat": "atk",
			"desc": func(lv): return "표식 %d개면 저주가 터진다." % DEEP.need if lv == 1 \
				else "터진 적은 %d초 동안 받는 피해 +%d%%, 둘레 적에게 표식 %d개가 옮는다." % [DEEP.vuln_t, DEEP.vuln * 100, DEEP.spread_n]},
		{"id": "inkspread", "branch": "보조", "name": "번지는 먹", "max": 2, "cat": "atk",
			"desc": func(lv): return "먹물에 맞은 적이 %.1f초 느려진다." % SPREAD.slow_t if lv == 1 \
				else "먹이 스며 %d초 동안 초당 %d 피해." % [SPREAD.dot_t, SPREAD.dot]},
		{"id": "evo_kuroha", "branch": "진화", "name": "먹물 저주", "max": 1, "cat": "atk", "evo": ["deepcurse", "inkspread"],
			"desc": func(_lv): return "먹이 스민 적에게는 저주 피해 +%d%%. 저주가 터지면 둘레 적에게 먹이 튀어 %d%% 피해, 먹이 스민다." % [EVO.more * 100, EVO.k * 100]},
		{"id": "inkcloud", "branch": "보조 · 변형", "name": "먹구름", "max": 1, "cat": "atk", "excl": ["inkwave"],
			"desc": func(_lv): return "먹물 방울이 멎는 자리에 먹구름이 %.1f초 머물며 닿은 적을 태운다(초당 %d)." % [CLOUD.t, CLOUD.dps]},
		{"id": "inkwave", "branch": "보조 · 변형", "name": "먹물 파도", "max": 1, "cat": "atk", "excl": ["inkcloud"],
			"desc": func(_lv): return "산탄 대신 넓은 먹 물결 하나: 멀리까지 가며 적 %d명을 꿰뚫고(피해 %d) 탄을 지운다." % [WAVE.pen, WAVE.dmg]},
		{"id": "inkmore", "branch": "보조", "name": "부채질", "max": 2, "cat": "atk",
			"desc": func(lv): return "부채를 %d%% 더 자주 휘두른다." % ((1.0 / MORE.gap_k - 1.0) * 100) if lv == 1 else "먹물 방울 %d개 더." % MORE.extra},
		{"id": "eclipse", "branch": "버스트 · 변형", "name": "일식", "max": 1, "cat": "util", "excl": ["bloodmoon", "kuroha_carry"],
			"desc": func(_lv): return "검은 달이 %d초 더 떠서 계속 탄을 빨아들인다." % ECLIPSE.more},
		{"id": "bloodmoon", "branch": "버스트 · 변형", "name": "핏빛 달", "max": 1, "cat": "atk", "excl": ["eclipse", "kuroha_carry"],
			"desc": func(_lv): return "빨아들인 탄마다 먹물 비가 한 방울씩 늘고, 방울이 표식 %d개를 쌓는다." % BLOOD.marks},
		{"id": "crescent", "branch": "버스트", "name": "남은 그믐", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 그믐달이 머리 위에서 검은 부적을 쏜다." % CRESC.t if lv == 1 else "그믐달 둘."},
		{"id": "foxwisps", "branch": "대시 · 변형", "name": "여우불 셋", "max": 1, "cat": "atk",
			"desc": func(_lv): return "떠난 자리의 여우불이 %d갈래로 나뉘어 적을 쫓아가 터진다(피해 %d)." % [WISPS.n, WISPS.dmg]},
		{"id": "shadowstep", "branch": "대시", "name": "그림자 걸음", "max": 2, "cat": "util",
			"desc": func(lv): return "나타나는 자리(반지름 %d)의 탄을 지운다." % STEP.clear_r if lv == 1 \
				else "여우불 폭발이 %.1f배 커지고, 폭발에 닿은 탄을 지운다." % STEP.r_k},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "kuroha_carry", "branch": "버스트 · 변형", "name": "품은 달", "max": 1, "cat": "atk", "excl": ["eclipse", "bloodmoon"],
			"desc": func(_lv): return "흑월이 %d초 동안 머리 위에 붙어 다니며 둘레의 탄만 삼킨다. 먹물 비 피해 %.1f배, 삼킨 탄마다 한 방울 는다(%d까지)." % [CARRY.brk, CARRY.k, CARRY.extra]},
		{"id": "kuroha_stroke", "branch": "보조", "name": "한 붓 먹", "max": 2, "cat": "atk",
			"desc": func(lv): return "부채 한 번에 먹물 방울 %d개가 한 적에게 맞으면 저주가 바로 터진다." % STROKE.need[lv - 1]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "fan_cd": 0.3, "n": 0, "marks": {}, "echo": [], "dots": {}, "clouds": [], "wisps": [], "moon": {}, "cres": [], "cres_t": 0.0, "cres_cd": 0.0, "shown": true, "stroke": 0, "stroke_n": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_tal = func(c, s):
		D.fx_rot(c, fxs["kuroha-talisman"], D.loop_frame(g, fxs["kuroha-talisman"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	# 먹물 방울: 날아갈수록 조금 줄고, 끝에서 옅어진다
	k.draw_ink = func(c, s):
		var u: float = s.t / s.life if s.has("life") else 0.0
		var a: float = clamp((1.0 - u) / 0.3, 0.0, 1.0)
		D.fx_rot(c, fxs["kuroha-ink"], D.loop_frame(g, fxs["kuroha-ink"], s.seed), s.ang, s.x, s.y, Color(1, 1, 1, a), s.get("sc", 1.0) * (1.0 - 0.25 * u))
	# 먹물 파도: 굵은 붓 자국 호 (코드로 그린다)
	k.draw_wave = func(c, s):
		var fwd := Vector2.from_angle(s.ang)
		var cp: Vector2 = Vector2(s.x, s.y) - fwd * 18.0
		var fade: float = clamp((s.life - s.t) / 0.2, 0.0, 1.0)
		c.draw_arc(cp, 20.0, s.ang - 0.8, s.ang + 0.8, 16, D.tc(Color(0.03, 0.02, 0.05, 0.9 * fade)), 5.0, true)
		D.ring(c, cp, 22.0, VIOLET, 0.8 * fade, s.ang - 0.8, s.ang + 0.8, 1.2)
		D.ring(c, cp, 18.0, CRIMSON, 0.5 * fade, s.ang - 0.5, s.ang + 0.5, 1.0)
	k.draw_drop = func(c, s):   # 먹물 비
		D.fx_rot(c, fxs["kuroha-ink"], D.loop_frame(g, fxs["kuroha-ink"], s.seed), s.ang, s.x, s.y, Color.WHITE, 1.35)
	k.draw_mote = func(c, s):   # 빨려 드는 탄의 빛줄기
		var dir := Vector2.from_angle(s.ang)
		D.streak(c, Vector2(s.x, s.y) - dir * 10.0, Vector2(s.x, s.y), VIOLET if s.seed % 2 == 0 else CRIMSON, 0.9, 1.2)
	k.draw_wisp_fly = func(c, s):
		D.fx_frame(c, fxs["kuroha-wisp"], D.loop_frame(g, fxs["kuroha-wisp"], s.seed), s.x, s.y + 4.0, 0.8)
	k.draw_none = func(_c, _s): pass
	# 시트 이펙트 한 번 재생 (돌리기·키우기 가능)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.tal_hit = func(s, e): _tal_hit(g, p, s, e)
	k.ink_hit = func(s, e): _ink_hit(g, p, s, e)
	k.drop_hit = func(s, e):
		_vfx(g, p, "kuroha-inksplat", s.x, s.y, s.ang, 1.2)
		if p.up.bloodmoon > 0: _mark(g, p, e, BLOOD.marks)
	k.wisp_hit = func(s, e):
		_vfx(g, p, "kuroha-wisp-pop", s.x, s.y, 0.0, 0.6)
		for f in g.foes:
			if not f.dead and f != e and Vector2(f.x - s.x, f.y - s.y).length() < WISPS.r + f.r: g.hurt(f, WISPS.dmg * 0.5, p.idx, "dash")
	g.on("kill", func(e, _owner):
		k.marks.erase(e.id)
		k.dots.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음). rot 이 0 이 아니면 돌려 그린다
func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE) -> void:
	var sh: Dictionary = p.fx[fx_name]
	if g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

func _tal(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "seed": k.n % 8, "sp": TAL.sp, "dmg": TAL.dmg, "r": 4.0, "turn": TAL.turn, "range": TAL.range,
		"owner": p.idx, "src": "main", "marks": 1, "draw": k.draw_tal, "on_hit": k.tal_hit}
	s.merge(o, true)
	return s

## 부적 명중: 표식을 쌓고, 그림자 부적이면 잠시 뒤 한 번 더
func _tal_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("big", false)) and g.fx.size() < 60: g.add_fx("talisman-hit", s.x, s.y, p.fx)
	if p.up.shadowtal > 0 and not s.get("child", false): k.echo.append({"e": e, "t": ECHO.t, "dmg": s.dmg * ECHO.k, "x": s.x - e.x, "y": s.y - e.y})
	_mark(g, p, e, s.get("marks", 1))

## 저주 표식을 n 개 쌓는다. 다 차면 터진다 (양쪽에서 세어 같은 장면이 보이고, 피해는 g.hurt 가 호스트에서만 준다)
func _mark(g, p, e, n: int, pop := true) -> void:
	if e.dead: return
	var k: Dictionary = p.kit
	var m: Dictionary = k.marks.get(e.id, {"n": 0, "t": 0.0, "e": e, "fl": 0.0})
	m.n += n
	m.t = CURSE.keep
	k.marks[e.id] = m
	var need: int = DEEP.need if p.up.deepcurse > 0 else CURSE.need
	if not pop or m.n < need: return
	m.n = 0
	m.fl = 0.25
	_vfx(g, p, "kuroha-curse", e.x, e.y, 0.0, 0.9 if e.boss else 0.75)
	# 진화 먹물 저주: 먹이 스민 적(번지는 먹 2단계)에게 더 세게 터지고, 둘레로 먹을 튀겨 번지게 한다
	var evo: bool = p.up.get("evo_kuroha", 0) > 0
	g.hurt(e, CURSE.dmg * (1.0 + EVO.more if evo and k.dots.has(e.id) else 1.0), p.idx, "main")
	if evo:
		if g.shots.size() < 300: _vfx(g, p, "kuroha-inksplat", e.x, e.y, UP, 1.5)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < EVO.r + f.r:
				g.hurt(f, CURSE.dmg * EVO.k, p.idx, "main")
				k.dots[f.id] = {"e": f, "t": SPREAD.dot_t}
	if p.up.deepcurse >= 2:
		g.vuln(e, DEEP.vuln_t, DEEP.vuln)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < DEEP.spread_r + f.r: _mark(g, p, f, DEEP.spread_n, false)

## 먹물 방울 명중: 튀는 먹, 번지는 먹 강화
func _ink_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if g.shots.size() < 300: _vfx(g, p, "kuroha-inksplat", s.x, s.y, s.ang, 0.8)
	# 한 붓 먹: 이번 부채의 방울이 한 적에게 몇 개 맞았나
	if p.up.kuroha_stroke > 0 and s.get("fan", false) and s.stroke == k.stroke:
		k.stroke_n[e.id] = k.stroke_n.get(e.id, 0) + 1
		if k.stroke_n[e.id] == STROKE.need[p.up.kuroha_stroke - 1]: _mark(g, p, e, CURSE.need)
	if p.up.inkspread > 0:
		g.slow(e, SPREAD.slow_t, SPREAD.slow)
		if p.up.inkspread >= 2: k.dots[e.id] = {"e": e, "t": SPREAD.dot_t}

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# ── 기본: 검은 부적 (큰 흑부면 한 장씩 느리게)
	var gap: float = (GREAT.gap if p.up.greattal > 0 else TAL.gap) * p.mods.rate
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		if p.up.greattal > 0:
			g.add_shot(_tal(g, p, p.x, p.y - 14.0, UP, {"big": true, "dmg": GREAT.dmg, "r": 7.0, "turn": 1.3, "sc": 1.6, "marks": GREAT.marks}))
		else:
			for i in TAL.n:
				var o: float = i - (TAL.n - 1) / 2.0
				g.add_shot(_tal(g, p, p.x + o * 8.0, p.y - 12.0, UP + o * (0.03 if p.focus_in else 0.12)))
	# 남은 그믐: 머리 위 그믐달이 부적을 쏜다
	if k.cres_t > 0.0:
		k.cres_t -= dt
		k.cres_cd -= dt
		if k.cres_cd <= 0.0 and p.firing:
			k.cres_cd += CRESC.gap
			for i in p.up.crescent:
				var cp: Vector2 = _cres_pos(g, p, i)
				g.add_shot(_tal(g, p, cp.x, cp.y, UP, {"dmg": CRESC.dmg, "child": true, "sc": 0.85}))
	# ── 보조: 먹물 부채
	k.fan_cd -= dt
	if not p.firing: k.fan_cd = max(k.fan_cd, 0.05)
	elif k.fan_cd <= 0.0:
		k.fan_cd += FAN.gap * (MORE.gap_k if p.up.inkmore > 0 else 1.0)
		_fan(g, p)
	# 그림자 부적 메아리
	for i in range(k.echo.size() - 1, -1, -1):
		var ec: Dictionary = k.echo[i]
		ec.t -= dt
		if ec.t > 0.0: continue
		k.echo.remove_at(i)
		if ec.e.dead: continue
		g.hurt(ec.e, ec.dmg, p.idx, "main")
		if g.shots.size() < 300: _vfx(g, p, "talisman-hit", ec.e.x + ec.x, ec.e.y + ec.y, 0.0, 0.8, Color(0.5, 0.3, 0.7))
	# 표식: 오래 안 맞으면 사라진다
	for eid in k.marks.keys():
		var m: Dictionary = k.marks[eid]
		m.t -= dt
		m.fl = max(0.0, m.fl - dt)
		if m.e.dead or m.t <= 0.0: k.marks.erase(eid)
	# 번지는 먹 2단계
	for eid in k.dots.keys():
		if not k.dots.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var d: Dictionary = k.dots[eid]
		d.t -= dt
		if d.t <= 0.0 or d.e.dead: k.dots.erase(eid)
		else: g.hurt(d.e, SPREAD.dot * dt, p.idx, "sub")
	# 먹구름
	for i in range(k.clouds.size() - 1, -1, -1):
		var cl: Dictionary = k.clouds[i]
		cl.t -= dt
		if cl.t <= 0.0:
			k.clouds.remove_at(i)
			continue
		for e in g.foes:
			if not e.dead and Vector2(e.x - cl.x, e.y - cl.y).length() < CLOUD.r + e.r: g.hurt(e, CLOUD.dps * dt, p.idx, "sub")
	_update_wisps(g, p, dt)
	_update_moon(g, p, dt)

## 먹물 부채: 부채를 휘두르는 먹 자국과 산탄. 먹물 파도면 넓은 물결 하나
func _fan(g, p) -> void:
	var k: Dictionary = p.kit
	var mx: float = p.x
	var my: float = p.y - 14.0
	if g.shots.size() < 360: _vfx(g, p, "kuroha-inkfan", mx, my + 4.0, UP, 1.3)
	if p.up.inkwave > 0:
		k.n += 1
		g.add_shot({"x": mx, "y": my, "ang": UP, "sp": WAVE.sp, "dmg": WAVE.dmg, "r": 16.0, "pen": WAVE.pen, "clear": WAVE.clear, "life": WAVE.life,
			"seed": k.n % 6, "owner": p.idx, "src": "sub", "draw": k.draw_wave, "on_hit": k.ink_hit})
		return
	k.stroke += 1
	k.stroke_n = {}
	var n: int = FAN.n + (MORE.extra if p.up.inkmore >= 2 else 0)
	var spread: float = lerp(FAN.spread, FAN.focus, p.focus)
	for i in n:
		var u: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
		k.n += 1
		# 방울마다 속도와 각도를 조금씩 달리해 손으로 뿌린 먹처럼 (보기용 편차는 번호로 정해 양쪽이 같다)
		var jit: float = float((k.n * 37) % 11) / 10.0 - 0.5
		var s := {"x": mx + u * 4.0, "y": my, "ang": UP + u * spread + jit * 0.06, "sp": FAN.sp * (1.0 + jit * 0.16), "dmg": FAN.near, "r": 3.5,
			"life": FAN.life, "seed": k.n % 6, "sc": 1.15 + (k.n % 3) * 0.12, "owner": p.idx, "src": "sub", "draw": k.draw_ink, "on_hit": k.ink_hit, "fan": true, "stroke": k.stroke}
		g.add_shot(s)

## 그림자 순간이동의 여우불
func _update_wisps(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 먹물 방울 피해 감쇠와 먹구름 (방울은 add_shot 사전이라 여기서 손본다)
	for s in g.shots:
		if s.get("fan", false) and s.owner == p.idx and not s.dead:
			var u: float = clamp(s.t / FAN.life, 0.0, 1.0)
			s.dmg = lerp(FAN.near, FAN.far, u)
			if p.up.inkcloud > 0 and s.t + dt >= FAN.life and not s.has("cl"):
				s.cl = true
				k.clouds.append({"x": s.x, "y": s.y, "t": CLOUD.t})
				_vfx(g, p, "kuroha-inksplat", s.x, s.y, s.ang, 1.4, Color(1, 1, 1, 0.8))
	for i in range(k.wisps.size() - 1, -1, -1):
		var w: Dictionary = k.wisps[i]
		w.t -= dt
		if w.t > 0.0: continue
		k.wisps.remove_at(i)
		if p.up.foxwisps > 0:
			# 세 갈래로 나뉘어 쫓아간다
			for j in WISPS.n:
				k.n += 1
				g.add_shot({"x": w.x, "y": w.y, "ang": UP + (j - 1) * 0.9, "sp": WISPS.sp, "dmg": WISPS.dmg, "r": 6.0, "turn": 5.0, "range": 400.0, "life": 2.0,
					"seed": k.n % 6, "owner": p.idx, "src": "dash", "draw": k.draw_wisp_fly, "on_hit": k.wisp_hit})
			_vfx(g, p, "kuroha-wisp-pop", w.x, w.y, 0.0, 0.6)
			continue
		var big: float = STEP.r_k if p.up.shadowstep >= 2 else 1.0
		var r: float = WISP.r * big
		_vfx(g, p, "kuroha-wisp-pop", w.x, w.y, 0.0, 0.9 * big)
		g.shake = max(g.shake, 0.08)
		for e in g.foes:
			if not e.dead and Vector2(e.x - w.x, e.y - w.y).length() < r + e.r: g.hurt(e, WISP.dmg, p.idx, "dash")
		if p.up.shadowstep >= 2:
			for b in g.bul:
				if not b.dead and Vector2(b.x - w.x, b.y - w.y).length() < r + b.b.r: g.block_bullet(b)

## 흑월: 떠오름 → 빨아들임 → 깨짐 → 먹물 비
func _update_moon(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var m: Dictionary = k.moon
	if m.is_empty(): return
	m.t += dt
	var brk: float = m.brk
	if m.t < brk:
		# 빨아들이는 반경이 점점 커져 화면 전체에 닿는다
		var rr: float = MOON.suck_r * clamp((m.t - 0.15) / MOON.suck_t, 0.0, 1.0)
		# 품은 달: 기체 머리 위를 따라다니며 둘레만 빨아들인다
		if p.up.kuroha_carry > 0:
			m.x = p.x
			m.y = p.y - CARRY.dy
			rr = CARRY.r * clampf(m.t / MOON.rise, 0.0, 1.0)
		var motes := 0
		for b in g.bul:
			if b.dead: continue
			var d := Vector2(m.x - b.x, m.y - b.y)
			if d.length() > rr: continue
			m.n += 1
			if motes < 6 and g.shots.size() < 400:
				motes += 1
				k.n += 1
				# 빨려 드는 빛줄기: 탄 자리에서 달로 0.25초 만에
				g.add_shot({"x": b.x, "y": b.y, "ang": d.angle(), "sp": d.length() / 0.25, "dmg": 0.0, "r": -999.0, "life": 0.25, "seed": k.n, "owner": -1, "draw": k.draw_mote})
			g.block_bullet(b)
		return
	if not m.broke:
		m.broke = true
		g.add_fx("kuroha-moon-break", m.x, m.y, p.fx)
		g.shake = max(g.shake, 0.35)
		var extra: int = min(BLOOD.cap, m.n) if p.up.bloodmoon > 0 else min(MOON.extra, m.n / MOON.per)
		if p.up.kuroha_carry > 0: extra = mini(CARRY.extra, m.n)
		m.left = MOON.base + extra
		m.total = m.left
		m.rain_cd = 0.0
	# 먹물 비: rain_t 초 동안 고르게. 첫 방향은 달에서 사방(위쪽에 더), 날아가며 적을 쫓는다
	m.rain_cd -= dt
	while m.left > 0 and m.rain_cd <= 0.0:
		m.rain_cd += MOON.rain_t / float(m.total)
		m.left -= 1
		var i: int = m.total - m.left
		var a: float = UP + sin(i * 2.39996) * 2.2
		k.n += 1
		g.add_shot({"x": m.x + cos(a) * 18.0, "y": m.y + sin(a) * 18.0, "ang": a, "sp": 250.0, "dmg": MOON.dmg * (CARRY.k if p.up.kuroha_carry > 0 else 1.0), "r": 5.0, "turn": 4.2, "range": 520.0, "life": 2.4,
			"seed": k.n % 6, "owner": p.idx, "src": "burst", "draw": k.draw_drop, "on_hit": k.drop_hit, "child": true})
	if m.left <= 0 and m.t > brk + 0.6: k.moon = {}

func _cres_pos(g, p, i: int) -> Vector2:
	var n: int = p.up.crescent
	var o: float = (i - (n - 1) / 2.0) * 22.0
	return Vector2(p.x + o, p.y - 30.0 + sin(g.time * 3.0 + i) * 2.0)

## 버스트 '흑월'
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var mx: float = clamp(p.x, 60.0, C.W - 60.0)
	k.moon = {"x": mx, "y": MOON.y, "t": 0.0, "n": 0, "broke": false, "brk": MOON.brk + (ECLIPSE.more if p.up.eclipse > 0 else 0.0)}
	if p.up.kuroha_carry > 0:
		k.moon.x = p.x
		k.moon.y = p.y - CARRY.dy
		k.moon.brk = CARRY.brk
	g.add_fx("kuroha-shade", p.x, p.y, p.fx)
	g.shake = 0.2
	# 몸 둘레는 바로 지운다 (달이 다 빨아들이기 전에 맞지 않게)
	g.clear_ring(p.x, p.y, 260.0, 0.25)
	if p.up.crescent > 0:
		k.cres_t = CRESC.t * p.mods.bdur
		k.cres_cd = 0.6

## 대시: 그림자에 가라앉아 사라지고, 절반이 지나면 도착점에서 솟는다. 떠난 자리에 여우불
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = false
	g.add_fx("kuroha-shade", p.dash_from.x, p.dash_from.y, p.fx)
	k.wisps.append({"x": p.dash_from.x, "y": p.dash_from.y, "t": WISP.t, "t0": WISP.t})

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and not p.kit.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.shown: _appear(g, p)

func _appear(g, p) -> void:
	p.kit.shown = true
	g.add_fx("kuroha-shade", p.dash_to.x, p.dash_to.y, p.fx)
	if p.up.shadowstep <= 0: return
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.dash_to.x, b.y - p.dash_to.y).length() < STEP.clear_r + b.b.r:
			g.dash_dodge(p, b)
			g.block_bullet(b)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 저주 표식: 적 둘레를 도는 붉은 점 (쌓인 수만큼). 터지는 순간 고리가 번쩍
	var need: int = DEEP.need if p.up.deepcurse > 0 else CURSE.need
	for eid in k.marks:
		var m: Dictionary = k.marks[eid]
		var e = m.e
		if e.dead: continue
		var rr: float = e.r + 5.0
		var cp := Vector2(e.x, e.y)
		for i in m.n:
			var a: float = g.time * 2.5 + i * TAU / need
			var q: Vector2 = cp + Vector2(cos(a), sin(a) * 0.5) * rr
			D.dot(c, Rect2(roundf(q.x) - 1, roundf(q.y) - 1, 2, 2), CRIMSON, 0.5)
		if m.n >= need - 1: D.ring(c, cp, rr + 2.0, CRIMSON, 0.4 + 0.3 * sin(g.time * 20.0), 0.0, TAU, 1.0)
	# 먹구름
	for cl in k.clouds:
		var a2: float = clamp(cl.t / 0.4, 0.0, 1.0)
		for i in 5:
			var q2: Vector2 = Vector2(cl.x, cl.y) + Vector2.from_angle(i * TAU / 5.0 + g.time * 1.5) * 6.0
			c.draw_circle(q2, 5.0, D.tc(Color(0.03, 0.02, 0.06, 0.55 * a2)))
		D.ring(c, Vector2(cl.x, cl.y), CLOUD.r, VIOLET, 0.35 * a2, 0.0, TAU, 1.0)
	# 여우불: 터질 때가 다가오면 커지며 깜빡인다
	var wf: Dictionary = fxs["kuroha-wisp"]
	for w in k.wisps:
		var u: float = 1.0 - w.t / w.t0
		var sc: float = 1.0 + 0.4 * u
		var mod := Color(1.0 + u, 1.0, 1.0) if int(g.time * (8.0 + 16.0 * u)) % 2 == 0 else Color.WHITE
		D.fx_frame(c, wf, D.loop_frame(g, wf), w.x, w.y + 4.0, sc, mod)
		D.ring(c, Vector2(w.x, w.y), WISP.r * (STEP.r_k if p.up.shadowstep >= 2 else 1.0) * (0.4 + 0.6 * u), CRIMSON, 0.25 + 0.3 * u, 0.0, TAU, 1.0)
	# 남은 그믐
	if k.cres_t > 0.0:
		for i in p.up.crescent:
			var cp2: Vector2 = _cres_pos(g, p, i)
			var fade: float = clamp(k.cres_t / 0.5, 0.0, 1.0)
			c.draw_circle(cp2, 5.0, D.tc(Color(0.02, 0.01, 0.04, 0.9 * fade)))
			D.ring(c, cp2, 5.5, CRIMSON, 0.9 * fade, -2.4, 0.8, 1.2)

## 적 아래에 그린다: 흑월이 보스를 가리지 않게
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 흑월: 떠오르며 커지고, 빨아들이는 동안 둘레에 먹 고리가 조여든다
	var mo: Dictionary = k.moon
	if not mo.is_empty() and not mo.broke:
		var rise: float = clamp(mo.t / MOON.rise, 0.0, 1.0)
		var sc2: float = lerp(0.3, 1.0, 1.0 - pow(1.0 - rise, 3.0)) * (1.0 + 0.04 * sin(g.time * 6.0))
		var mf: Dictionary = fxs["kuroha-moon"]
		var oy: float = (1.0 - rise) * 30.0
		# 품은 달: 작게 떠서 기체를 따라다니고, 빨아들이는 둘레를 고리로 보인다
		if p.up.kuroha_carry > 0:
			D.fx_frame(c, mf, D.loop_frame(g, mf), mo.x, mo.y + oy, sc2 * 0.6, Color(1, 1, 1, rise))
			D.ring(c, Vector2(mo.x, mo.y), CARRY.r * rise, CRIMSON if mo.t > mo.brk - 0.5 else VIOLET, 0.45, 0.0, TAU, 1.2)
			var qk: float = fmod(g.time * 0.9, 1.0)
			D.ring(c, Vector2(mo.x, mo.y), lerpf(CARRY.r, 16.0, qk), VIOLET, 0.4 * qk * rise, 0.0, TAU, 1.0)
			return
		D.fx_frame(c, mf, D.loop_frame(g, mf), mo.x, mo.y + oy, sc2, Color(1, 1, 1, rise))
		var sk: float = clamp((mo.t - 0.15) / MOON.suck_t, 0.0, 1.0)
		if sk < 1.0:
			var rr2: float = MOON.suck_r * sk
			D.ring(c, Vector2(mo.x, mo.y), rr2, CRIMSON, 0.5 * (1.0 - sk), 0.0, TAU, 1.5)
		for i in 3:
			var q3: float = fmod(g.time * 0.9 + i / 3.0, 1.0)
			D.ring(c, Vector2(mo.x, mo.y), lerp(70.0, 24.0, q3), VIOLET, 0.5 * q3 * rise, 0.0, TAU, 1.0)
		# 깨지기 직전: 떨림
		if mo.t > mo.brk - 0.3: D.ring(c, Vector2(mo.x, mo.y), 24.0, Color.WHITE, 0.6, 0.0, TAU, 1.0)
