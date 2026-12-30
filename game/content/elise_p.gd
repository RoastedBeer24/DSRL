# 엘리제 — 태엽 박사 (보스였던 캐릭터, GDD 3.5·3.8). 태엽 공중 도시의 시계 장인. 해금 캐릭터. 전투 수치는 전부 임시값이다.
# 키트: 따라가는 놋쇠 톱니(기본, 유도) / 등의 태엽 팔이 늘어나 내지르는 주먹(보조, 가까울수록 이득) /
#       증기 돌진(대시) / 버스트 '시간 정지' — 보스 때 쓰던 시간 정지를 이번엔 엘리제가 쓴다.
#       세상이 잿빛으로 멈춘 동안 엘리제만 움직여 초침이 똑딱일 때마다 적 둘레에 시곗바늘을 꽂고, 쏜 톱니는 공중에 멈춰 쌓이고,
#       주먹은 맞힌 만큼 피해를 쌓아 둔다. 시간이 다시 흐르면 시계판이 깨지며 바늘·톱니·쌓인 피해가 한꺼번에 터진다.
#       멈춘 적 탄은 흐려져 닿아도 맞지 않고(공정하게), 시간이 흐르는 순간 모두 부서진다.
# 엔진: run.gd 의 time_stop_player(p, hold) (적 시전자 없는 시간 정지, tstop.pc). 화면 회색·시계 소리·브금 멈춤은 엔진이 그대로 한다.
# 이펙트: fx/dsrl/elisep-*.js → assets/fx/. 코옵: update·burst·on_dash 는 양쪽에서 돌고, 피해는 g.hurt 가 호스트에서만 준다.
# 멈춘 시간에는 draw_under 가 잿빛 위 층(tstop_post 의 _player)에서 한 번 더 불려 엘리제의 것(시계판·바늘·톱니)이 색 그대로 보인다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const GOLD := Color("ffd27a")
const BRASS := Color("e0a03a")
const COPPER := Color("c8582a")
const COPPER_D := Color("6a2a12")
const STEAM := Color("f2ece0")

var id := "elise"
var name := "엘리제"
var title := "태엽 박사"
var asset := "elise"                 # assets/characters/elise-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/elise-portrait-*)
var color := Color("ffb347")
var unlock := true
var unlock_boss := "elise"           # 보스 엘리제를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "elise"               # 혼자 할 때 보스 엘리제가 나오지 않는다 (태엽 도시는 리베타 등 다른 구역 보스가 나온다)
# 보스 초상화는 base·smug·flustered 셋뿐이라 대본이 쓰는 다른 표정을 이어 준다 (자신만만 → smug, 당황·슬픔·화 → flustered)
var face_alias := {"smile": "smug", "laugh": "smug", "grin": "smug", "smirk": "smug", "soft": "base", "serious": "base", "resolute": "base",
	"sad": "flustered", "teary": "flustered", "cry": "flustered", "shock": "flustered", "surprised": "flustered", "angry": "flustered",
	"pout": "flustered", "damaged": "flustered"}
# 대시: 증기 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "charge"}

# ── 기본 공격: 놋쇠 톱니. gap 초마다 등의 위쪽 팔 둘이 번갈아 한 개, 개당 dmg. 돌며 적을 쫓는다 (임시값. balance-sim dps 로 맞춘다)
const GEAR := {"gap": 0.1, "dmg": 6.6, "sp": 330.0, "turn": 4.6, "range": 320.0, "life": 1.6, "spin": 16.0}
# ── 보조: 태엽 팔 주먹. 사거리 reach 안에 적이 있으면 gap 초마다 등의 팔 넷이 차례로 늘어나 내지른다.
# out 초에 다 뻗어 맞히고(피해 dmg, 주먹 둘레 splash 안 적 모두), hold 초 버틴 뒤 back 초에 접힌다 (임시값)
const PUNCH := {"gap": 0.5, "dmg": 8.6, "reach": 125.0, "out": 0.08, "hold": 0.06, "back": 0.16, "splash": 10.0, "cone": 1.25}
# 팔 넷이 달린 자리 (기체 중심에서). 위쪽 둘, 아래쪽 둘
const ARMS := [Vector2(-9, -7), Vector2(9, -7), Vector2(-11, 1), Vector2(11, 1)]
# ── 대시: 증기 돌진. 진행도 step 마다 김 한 줌
const STEAMDASH := {"step": 0.16}
# ── 버스트: 시간 정지. hold 멈춰 있는 초(버스트 지속 배율을 받는다), vol 초침 한 칸(바늘을 꽂는 간격, 엔진의 똑딱 소리와 같다),
# hands 한 번에 꽂는 바늘 수, hand_dmg 바늘 하나, shock 다시 흐를 때 화면의 모든 적에게, glide 멈춘 시간에 쏜 톱니가 미끄러지다 서는 초,
# ring 바늘이 서는 거리(적 반지름 바깥), alt_hold 이미 다른 시간 정지가 걸려 있을 때(멈추지 못하고 바늘만 꽂는다) (임시값)
const BURST := {"hold": 3.0, "vol": 0.5, "hands": 6, "hand_dmg": 14.0, "hand_sp": 160.0, "hand_acc": 1400.0, "hand_max": 560.0,
	"shock": 24.0, "glide": 0.3, "ring": 16.0, "fly": 0.2, "alt_hold": 1.5, "clear_r": 56.0}

# ── 고유 강화 수치 (전부 임시값)
const MESH := {"n": 2, "k": 0.14}                                   # 맞물린 톱니: 맞으면 작은 톱니 n 개가 튄다 (피해 k 배)
const BIGCOG := {"gap": 0.4, "dmg": 17.0, "grind": 0.6, "dps": 24.0}  # 회전 톱날: gap 초마다 큰 톱날, 박혀서 grind 초 동안 초당 dps
const PREC := {"sp": 1.25, "turn": 1.6, "dmg": 1.1, "need": 14, "spring": 24.0}   # 정밀 가공: 1단계 속도·유도·피해, 2단계 태엽 감기
const PISTON := {"r": 22.0, "dmg": 6.0, "gap": 0.75}               # 증기 피스톤: 1단계 증기 폭발, 2단계 주먹 간격 배율
const ROCKET := {"gap": 1.0, "dmg": 14.0, "sp": 260.0}             # 로켓 주먹: 사거리 밖이면 주먹을 날린다
const FOUR := {"k": 0.7}                                           # 네 팔 연타: 두 번째 주먹 피해 배율
const HEAT := {"t": 2.0, "k": 0.15, "clear": 18.0}                 # 과열 증기: 취약, 2단계 주먹 둘레 탄 지우기
const OVERT := {"more": 1.5}                                       # 멈춘 1초: 멈춘 시간 +more 초
const HASTE := {"t": 5.0, "rate": 0.6}                              # 시간 가속: 다시 흐른 뒤 t 초 동안 공격 간격 배율
const RAIN := {"more": 3, "max": 40, "dmg": 5.0}                   # 시곗바늘 비: 1단계 바늘 +more, 2단계 멈춘 적 탄이 톱니 조각으로
const BLAST := {"r": 28.0, "dmg": 34.0}                            # 증기 폭발: 돌진 끝 폭발
const VEIL := {"cd": 0.8, "t": 0.9, "r": 10.0}                     # 증기 장막: 1단계 대시 대기 배율, 2단계 길의 증기가 탄을 지운다
const EVO := {"k": 1.5, "r": 26.0, "splash": 0.5, "cog": 2}        # 진화 '태엽 해머': 주먹이 감긴 태엽을 단숨에 푼다(피해 k 배), 둘레 r 에 splash 배 증기. 회전 톱날은 cog 번 감는다

# 상점 카드 (deck.gd). '태엽 집게': 주먹 대신 집게가 적을 물고 주먹 간격마다 조인다. 피해는 from 배에서 조일 때마다 +step, 최대 max 배. 사거리 leave 배를 벗어나면 풀린다.
# '증기 압력': need 초 동안 대시하지 않으면 압력이 차고, 찬 채로 돌진이 끝나면 주먹 n 개가 날아간다(하나 dmg) (임시값)
const CLAMP := {"from": 0.5, "step": 0.3, "max": 1.8, "leave": 1.1}
const PRESS := {"need": 4.0, "n": 4, "dmg": [11.0, 16.0]}

# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"계산대로군! 오차는 0.01초 이내!\"", "lose": "\"서, 설계 오류야! 태엽만 다시 감으면… 다시…!\""}
# 타이틀 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "태엽 공중 도시의 하늘",
	"intro": "메르제니아 제국의 특수 마도공학자. 네지를 만든 장본인으로, 오일 냄새와 시끄러운 공방을 사랑하는 못 말리는 발명가다. 도시의 시간을 1초 멈춰 구금됐다가 영감이 떠올랐다며 탈출했다. 하늘에 열린 균열이 궁금해서 견디지 못하고, 직접 들여다보러 나섰다. 등의 태엽 팔 넷과 손수 만든 회중시계로 시간까지 멈춰 세운다.",
	"trait": "톱니가 알아서 적을 쫓는다. 가까이 붙으면 등의 태엽 팔이 늘어나 주먹을 내지른다. 버스트로 시간을 멈추고 그 사이 공격을 쌓아 한꺼번에 터뜨린다.",
	"skills": [
		["기본 공격", "놋쇠 톱니. 등의 팔에서 번갈아 쏘아 올린 톱니가 돌며 적을 쫓는다."],
		["보조", "태엽 팔 주먹. 가까운 적에게 등의 팔 넷이 차례로 늘어나 주먹을 내지른다. 맞은 자리에서 증기가 뿜어진다."],
		["버스트", "시간 정지. 세상이 잿빛으로 멈추고 엘리제만 움직인다. 초침이 똑딱일 때마다 적 둘레에 시곗바늘을 꽂고, 쏜 톱니는 공중에 멈춰 쌓이며, 주먹은 피해를 쌓아 둔다. 시간이 다시 흐르면 시계판이 깨지며 한꺼번에 터진다. 멈춘 적 탄은 닿아도 맞지 않고, 시간이 흐르는 순간 부서진다."],
		["대시", "증기 돌진. 등의 배관에서 증기를 뿜으며 빠르게 돌진한다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "meshgear", "branch": "기본 · 변형", "name": "맞물린 톱니", "max": 1, "cat": "atk", "excl": ["bigcog"],
			"desc": func(_lv): return "톱니가 맞으면 작은 톱니 %d개가 튀어 다른 적을 쫓는다(피해 %d%%)." % [MESH.n, roundi(MESH.k * 100.0)]},
		{"id": "bigcog", "branch": "기본 · 변형", "name": "회전 톱날", "max": 1, "cat": "atk", "excl": ["meshgear"],
			"desc": func(_lv): return "톱니 대신 %.1f초마다 큰 톱날(피해 %d). 적에 박혀 %.1f초 동안 갈아 낸다(초당 %d)." % [BIGCOG.gap, BIGCOG.dmg, BIGCOG.grind, BIGCOG.dps]},
		{"id": "precision", "branch": "기본", "name": "정밀 가공", "max": 2, "cat": "atk",
			"desc": func(lv): return "톱니가 %d%% 빠르고 더 잘 꺾이며, 피해 +%d%%." % [roundi((PREC.sp - 1.0) * 100.0), roundi((PREC.dmg - 1.0) * 100.0)] if lv == 1 \
				else "톱니가 맞은 적에 태엽이 감긴다. %d번 감기면 풀리며 피해 %d." % [PREC.need, PREC.spring]},
		{"id": "piston", "branch": "보조", "name": "증기 피스톤", "max": 2, "cat": "atk",
			"desc": func(lv): return "주먹이 맞은 자리에서 증기가 터진다(반지름 %d, 피해 %d)." % [PISTON.r, PISTON.dmg] if lv == 1 \
				else "주먹을 %d%% 더 자주 내지른다." % roundi((1.0 / PISTON.gap - 1.0) * 100.0)},
		{"id": "rocketfist", "branch": "보조 · 변형", "name": "로켓 주먹", "max": 1, "cat": "atk", "excl": ["fourarms", "elise_clamp"],
			"desc": func(_lv): return "팔이 닿지 않는 적에게는 %.1f초마다 주먹을 날린다(피해 %d)." % [ROCKET.gap, ROCKET.dmg]},
		{"id": "fourarms", "branch": "보조 · 변형", "name": "네 팔 연타", "max": 1, "cat": "atk", "excl": ["rocketfist", "elise_clamp"],
			"desc": func(_lv): return "팔 둘이 함께 내지른다 (두 번째 주먹 피해 %d%%)." % roundi(FOUR.k * 100.0)},
		{"id": "overheat", "branch": "보조", "name": "과열 증기", "max": 2, "cat": "atk",
			"desc": func(lv): return "주먹에 맞은 적이 %d초 동안 받는 피해 +%d%%." % [HEAT.t, roundi(HEAT.k * 100.0)] if lv == 1 \
				else "주먹 둘레(반지름 %d)의 적 탄을 지운다." % HEAT.clear},
		{"id": "overtime", "branch": "버스트 · 변형", "name": "멈춘 1초", "max": 1, "cat": "util", "excl": ["haste"],
			"desc": func(_lv): return "시간이 %.1f초 더 멈춰 있다 (바늘을 %d번 더 꽂는다)." % [OVERT.more, roundi(OVERT.more / BURST.vol)]},
		{"id": "haste", "branch": "버스트 · 변형", "name": "시간 가속", "max": 1, "cat": "atk", "excl": ["overtime"],
			"desc": func(_lv): return "시간이 다시 흐른 뒤 %d초 동안 엘리제의 시간만 빨라진다: 톱니와 주먹 간격 %d%%." % [HASTE.t, roundi(HASTE.rate * 100.0)]},
		{"id": "handrain", "branch": "버스트", "name": "시곗바늘 비", "max": 2, "cat": "atk",
			"desc": func(lv): return "초침이 한 칸 갈 때마다 바늘을 %d개 더 꽂는다." % RAIN.more if lv == 1 \
				else "시간이 다시 흐를 때 멈춰 있던 적 탄(최대 %d)이 톱니 조각이 되어 적에게 날아간다(피해 %d)." % [RAIN.max, RAIN.dmg]},
		{"id": "steamblast", "branch": "대시 · 변형", "name": "증기 폭발", "max": 1, "cat": "atk",
			"desc": func(_lv): return "돌진이 끝나는 자리에서 증기가 터진다: 둘레(반지름 %d) 적에게 %d, 탄을 지운다." % [BLAST.r, BLAST.dmg]},
		{"id": "steamveil", "branch": "대시", "name": "증기 장막", "max": 2, "cat": "util",
			"apply": func(_g, p, lv): if lv == 1: p.mods.dash_cd *= VEIL.cd,
			"desc": func(lv): return "대시 대기 시간 -%d%%." % roundi((1.0 - VEIL.cd) * 100.0) if lv == 1 \
				else "지나간 길에 증기가 %.1f초 남아 닿는 적 탄을 지운다." % VEIL.t},
		{"id": "evo_elise", "branch": "진화", "name": "태엽 해머", "max": 1, "cat": "atk", "evo": ["precision", "piston"],
			"desc": func(_lv): return "주먹이 감긴 태엽을 단숨에 푼다(피해 %.1f배, 둘레에 절반). 회전 톱날도 태엽을 감는다." % EVO.k},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "elise_clamp", "branch": "보조 · 변형", "name": "태엽 집게", "max": 1, "cat": "atk", "excl": ["rocketfist", "fourarms"],
			"desc": func(_lv): return "주먹 대신 집게로 적을 문다. 떨어지지 않고 붙어 있을수록 세게 조인다(주먹의 %.1f배까지)." % CLAMP.max},
		{"id": "elise_pressure", "branch": "대시", "name": "증기 압력", "max": 2, "cat": "atk",
			"desc": func(lv): return "%d초 동안 대시하지 않으면 압력이 찬다. 압력이 찬 돌진 끝에 주먹 %d개가 날아간다(피해 %d)." % [PRESS.need, PRESS.n, PRESS.dmg[lv - 1]]},
	]

## 런 시작 때 한 번. 상태는 전부 p.kit 에 둔다 (같은 캐릭터를 둘이 골라도 섞이지 않게)
func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "punch_cd": 0.3, "rocket_cd": 0.5, "arm_i": 0, "punches": [], "grinds": [], "wind": {},
		"bs": {}, "hands": [], "slots": {}, "stored": {}, "haste_t": 0.0, "dk": 0.0, "veils": [], "shat": -1.0, "shat_x": 0.0, "shat_y": 0.0,
		"clamp": {}, "press": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 톱니: 시트는 2배 밀도라 0.5배로 돌려 그린다. 돌기는 g.time 으로 (멈춘 시간에도 엘리제의 톱니는 돈다)
	k.draw_gear = func(c, s):
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), BRASS, 0.35, 1.0)
		var sh: Dictionary = fxs["elisep-gear"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), g.time * GEAR.spin * s.get("dir", 1.0) + s.seed, s.x, s.y, Color.WHITE, 0.5 * s.get("sc", 1.0))
	k.draw_hand = func(c, s):
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), GOLD, 0.6, 1.2)
		var sh: Dictionary = fxs["elisep-hand"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, 0.5)
	k.draw_rocket = func(c, s):
		var tr: Array = s.get("trail", [])
		for i in range(1, tr.size()):
			var u: float = float(i) / tr.size()
			c.draw_circle(tr[i], 1.5 + 2.5 * u, D.tc(Color(STEAM, 0.35 * (1.0 - u))))
		D.fx_rot(c, fxs["elisep-fist"], D.loop_frame(g, fxs["elisep-fist"]), s.ang, s.x, s.y, Color.WHITE, 0.6)
	# 시트 이펙트 한 번 재생 (돌리기·키우기)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.gear_hit = func(s, e): _gear_hit(g, p, s, e)
	k.cog_hit = func(s, e):
		k.grinds.append({"e": e, "t": BIGCOG.grind, "ox": s.x - e.x, "oy": s.y - e.y, "seed": s.seed})
		# 진화 태엽 해머: 회전 톱날도 태엽을 감는다 (톱니 여러 개 몫)
		if p.up.get("evo_elise", 0) > 0 and p.up.precision >= 2: _wind(g, p, e, EVO.cog)
		_vfx(g, p, "elisep-gear-hit", s.x, s.y, 0.0, 1.2)
	k.hand_hit = func(s, _e):
		_vfx(g, p, "elisep-gear-hit", s.x, s.y, 0.0, 1.1)
		_vfx(g, p, "elisep-punch", s.x, s.y, s.ang, 0.45)
	k.rocket_hit = func(s, e):
		_vfx(g, p, "elisep-punch", s.x, s.y, s.ang, 0.8)
		_punch_extra(g, p, e, Vector2(s.x, s.y))
	k.shard_hit = func(s, _e): _vfx(g, p, "elisep-gear-hit", s.x, s.y, 0.0, 0.7)
	g.on("kill", func(e, _owner):
		k.wind.erase(e.id)
		k.stored.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음). rot 이 0 이 아니면 돌려 그린다
func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE) -> void:
	var sh: Dictionary = p.fx[fx_name]
	if g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

func _sfx(g, nm: String, vol := 1.0) -> void:
	var a = g.app
	if a != null and a.get("snd") != null: a.snd.play(nm, 0.05, vol)

## 지금 엘리제(p)가 건 시간 정지로 세상이 멈춰 있나
func _my_freeze(g, p) -> bool:
	return g.frozen and int(g.tstop.get("pc", -1)) == p.idx

## 피해: 엘리제가 멈춘 시간 안에서는 바로 주지 않고 쌓아 두었다가 시간이 흐를 때 한꺼번에 준다
func _hit(g, p, e, dmg: float, src: String) -> void:
	if e.dead: return
	if _my_freeze(g, p):
		var st: Dictionary = p.kit.stored.get(e.id, {"e": e, "dmg": 0.0, "src": src, "fl": 0.0})
		st.dmg += dmg
		st.fl = 0.2
		p.kit.stored[e.id] = st
		return
	g.hurt(e, dmg, p.idx, src)

# ══ 기본 공격: 놋쇠 톱니
func _gear(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var pr: bool = p.up.precision > 0
	var s := {"x": x, "y": y, "ang": ang, "sp": GEAR.sp * (PREC.sp if pr else 1.0), "dmg": GEAR.dmg * (PREC.dmg if pr else 1.0), "r": 4.0,
		"turn": GEAR.turn * (PREC.turn if pr else 1.0), "range": GEAR.range, "life": GEAR.life, "trail_len": 3, "seed": k.n % 8,
		"dir": 1.0 if k.n % 2 == 0 else -1.0, "owner": p.idx, "src": "main", "gear": true, "draw": k.draw_gear, "on_hit": k.gear_hit}
	s.merge(o, true)
	# 멈춘 시간에 쏜 톱니는 잠깐 미끄러지다 공중에 선다 (_update_glide)
	if _my_freeze(g, p): s.gl = 0.0
	g.add_shot(s)
	return s

func _gear_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("big", false)) and g.shots.size() < 320: _vfx(g, p, "elisep-gear-hit", s.x, s.y, 0.0, 1.2 if s.get("big", false) else 0.8)
	if s.get("child", false): return
	# 맞물린 톱니: 작은 톱니가 튀어 다른 적을 쫓는다
	if p.up.meshgear > 0:
		for i in MESH.n:
			var other = null
			for f in g.foes:
				if not f.dead and f != e and f.y > -4.0:
					other = f
					break
			var a: float = s.ang + PI + (i - 0.5) * 1.6
			var ex: Dictionary = {"dmg": s.dmg * MESH.k, "sc": 0.6, "child": true, "sp": 220.0, "turn": 7.0, "life": 1.0, "r": 3.0}
			if other: ex.lock = other.id
			_gear(g, p, s.x, s.y, a, ex)
	# 정밀 가공 2단계: 태엽 감기
	if p.up.precision >= 2: _wind(g, p, e, 1)

## 정밀 가공 2단계: 적에 태엽을 n 번 감는다. 다 감기면 풀리며 피해
func _wind(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var w: Dictionary = k.wind.get(e.id, {"e": e, "n": 0, "fl": 0.0})
	w.n += n
	k.wind[e.id] = w
	if w.n >= PREC.need:
		w.n = 0
		w.fl = 0.3
		_vfx(g, p, "elisep-punch", e.x, e.y + 4.0, UP, 0.7)
		_vfx(g, p, "elisep-gear-hit", e.x, e.y, 0.0, 1.6)
		_hit(g, p, e, PREC.spring, "main")

func _fire_main(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var rate: float = p.mods.rate * (HASTE.rate if k.haste_t > 0.0 else 1.0)
	var gap: float = (BIGCOG.gap if p.up.bigcog > 0 else GEAR.gap) * rate
	k.fire_cd -= dt
	if not p.firing:
		k.fire_cd = max(k.fire_cd, 0.0)
		return
	if k.fire_cd > 0.0: return
	k.fire_cd += gap
	k.side = -k.side
	var o: Vector2 = ARMS[0 if k.side < 0.0 else 1]
	var spread: float = 0.12 if p.focus_in else 0.38
	if p.up.bigcog > 0:
		_gear(g, p, p.x, p.y - 12.0, UP, {"big": true, "dmg": BIGCOG.dmg, "sc": 1.7, "r": 7.0, "sp": 250.0, "turn": 3.2, "on_hit": k.cog_hit})
	else:
		_gear(g, p, p.x + o.x, p.y + o.y - 4.0, UP + k.side * spread)

## 멈춘 시간에 쏜 톱니: 엔진이 내 탄을 멈춰 두므로, 여기서 glide 초 동안 미끄러지다 서게 한다 (양쪽에서 같다)
func _update_glide(g, p, dt: float) -> void:
	if not g.frozen: return
	for s in g.shots:
		if s.dead or s.owner != p.idx or not s.has("gl"): continue
		var u: float = clamp(s.gl / BURST.glide, 0.0, 1.0)
		if u >= 1.0: continue
		s.gl += dt
		var v: float = s.sp * pow(1.0 - u, 2.0)
		s.x += cos(s.ang) * v * dt
		s.y += sin(s.ang) * v * dt
		if s.has("trail"):
			s.trail.push_front(Vector2(s.x, s.y))
			if s.trail.size() > 3: s.trail.pop_back()

# ══ 보조: 태엽 팔 주먹
## 주먹이 닿는 적: 위쪽 cone 안, reach 안에서 가장 가까운 적 (skip 은 빼고)
func _punch_target(g, p, skip = null):
	var best = null
	var bd: float = PUNCH.reach
	for e in g.foes:
		if e.dead or e.y < -4.0 or e == skip or _away(g, e): continue
		var rel := Vector2(e.x - p.x, e.y - (p.y - 8.0))
		if absf(angle_difference(rel.angle(), UP)) > PUNCH.cone: continue
		var d: float = rel.length() - e.r
		if d < bd:
			bd = d
			best = e
	return best

func _update_punch(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var rate: float = (PISTON.gap if p.up.piston >= 2 else 1.0) * (HASTE.rate if k.haste_t > 0.0 else 1.0)
	k.punch_cd -= dt
	k.rocket_cd -= dt
	if p.up.elise_clamp > 0:
		_update_clamp(g, p, rate)
	elif not p.firing:
		k.punch_cd = max(k.punch_cd, 0.05)
	elif k.punch_cd <= 0.0:
		var e = _punch_target(g, p)
		if e:
			k.punch_cd = PUNCH.gap * rate
			_punch(g, p, e, 1.0)
			if p.up.fourarms > 0:
				var e2 = _punch_target(g, p, e)
				_punch(g, p, e2 if e2 else e, FOUR.k)
		elif p.up.rocketfist > 0 and k.rocket_cd <= 0.0:
			var t = g.nearest(p.x, p.y)
			if t:
				k.rocket_cd = ROCKET.gap * rate
				k.punch_cd = 0.15
				_rocket(g, p, t)
	# 뻗고 접는 팔: 다 뻗는 순간 맞힌다
	for i in range(k.punches.size() - 1, -1, -1):
		var pu: Dictionary = k.punches[i]
		pu.t += dt
		if pu.e and not pu.e.dead: pu.tgt = Vector2(pu.e.x, pu.e.y + pu.e.r * 0.3)
		if not pu.hit and pu.t >= PUNCH.out:
			pu.hit = true
			_punch_land(g, p, pu)
		if pu.t >= PUNCH.out + PUNCH.hold + PUNCH.back: k.punches.remove_at(i)

## 태엽 집게: 가까운 적을 물고 놓지 않는다. 주먹 간격마다 조이고, 조일 때마다 세진다
func _update_clamp(g, p, rate: float) -> void:
	var k: Dictionary = p.kit
	var cl: Dictionary = k.clamp
	if not cl.is_empty():
		var e = cl.e
		if e.dead or not g.foes.has(e) or _away(g, e) or Vector2(e.x - p.x, e.y - (p.y - 8.0)).length() - e.r > PUNCH.reach * CLAMP.leave:
			k.clamp = {}
			k.punch_cd = maxf(k.punch_cd, 0.2)
			return
		cl.tgt = Vector2(e.x, e.y + e.r * 0.3)
		cl.t = minf(cl.t + g.dt, PUNCH.out)
		if k.punch_cd > 0.0 or not p.firing: return
		k.punch_cd += PUNCH.gap * rate
		_punch_land(g, p, cl)
		cl.mul = minf(CLAMP.max, cl.mul + CLAMP.step)
		return
	if not p.firing or k.punch_cd > 0.0: return
	var n = _punch_target(g, p)
	if n == null: return
	_punch(g, p, n, CLAMP.from)
	k.clamp = k.punches.pop_back()
	k.punch_cd = PUNCH.out

func _punch(g, p, e, mul: float) -> void:
	var k: Dictionary = p.kit
	var ai: int = k.arm_i % 4
	k.arm_i += 1
	# 표적 쪽 팔을 고른다: 왼쪽 적이면 왼팔
	var left: bool = e.x < p.x
	var o: Vector2 = ARMS[(0 if left else 1) + (2 if ai >= 2 else 0)]
	k.punches.append({"o": o, "tgt": Vector2(e.x, e.y + e.r * 0.3), "e": e, "t": 0.0, "hit": false, "mul": mul})
	if g.shots.size() < 360: _vfx(g, p, "elisep-steam", p.x + o.x * 1.3, p.y + o.y, 0.0, 0.55)

## 팔 끝 자리 (진행도에 따라 뻗었다 접힌다)
func _arm_tip(p, pu: Dictionary) -> Vector2:
	var root: Vector2 = Vector2(p.x, p.y) + pu.o
	var t: float = pu.t
	var ext: float
	if t < PUNCH.out: ext = 1.0 - pow(1.0 - t / PUNCH.out, 3.0)
	elif t < PUNCH.out + PUNCH.hold: ext = 1.0
	else: ext = 1.0 - (t - PUNCH.out - PUNCH.hold) / PUNCH.back
	var to: Vector2 = pu.tgt
	return root.lerp(to, clampf(ext, 0.0, 1.0))

func _punch_land(g, p, pu: Dictionary) -> void:
	var tip: Vector2 = pu.tgt
	var root: Vector2 = Vector2(p.x, p.y) + pu.o
	var ang: float = (tip - root).angle()
	_vfx(g, p, "elisep-punch", tip.x, tip.y, ang, 1.15)
	g.shake = max(g.shake, 0.04)
	var dmg: float = PUNCH.dmg * pu.mul
	var hit_any := false
	for e in g.foes:
		if e.dead: continue
		if e == pu.e or Vector2(e.x - tip.x, e.y - tip.y).length() < PUNCH.splash + e.r:
			_hit(g, p, e, dmg, "sub")
			_punch_extra(g, p, e, tip)
			hit_any = true
	if not hit_any: return
	if p.up.get("evo_elise", 0) > 0 and pu.e and not pu.e.dead: _evo_unwind(g, p, pu.e)
	if p.up.piston > 0:
		_vfx(g, p, "elisep-steam", tip.x, tip.y, 0.0, 1.2)
		for f in g.foes:
			if not f.dead and f != pu.e and Vector2(f.x - tip.x, f.y - tip.y).length() < PISTON.r + f.r: _hit(g, p, f, PISTON.dmg, "sub")
	if p.up.overheat >= 2:
		for b in g.bul:
			if not b.dead and Vector2(b.x - tip.x, b.y - tip.y).length() < HEAT.clear + b.b.r: g.block_bullet(b)

## 진화 태엽 해머: 톱니가 감아 둔 태엽(정밀 가공 2단계)을 주먹이 한꺼번에 푼다
func _evo_unwind(g, p, e) -> void:
	var k: Dictionary = p.kit
	var w = k.wind.get(e.id)
	if w == null or w.n <= 0: return
	var dmg: float = PREC.spring * float(w.n) / PREC.need * EVO.k
	w.n = 0
	w.fl = 0.3
	_vfx(g, p, "elisep-gear-hit", e.x, e.y, 0.0, 1.4)
	_hit(g, p, e, dmg, "sub")
	for f in g.foes:
		if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < EVO.r + f.r: _hit(g, p, f, dmg * EVO.splash, "sub")

func _punch_extra(g, p, e, _at: Vector2) -> void:
	if p.up.overheat > 0: g.vuln(e, HEAT.t, HEAT.k)

## 로켓 주먹: 손목에서 떨어져 나가 증기 꼬리를 끌며 쫓아간다
func _rocket(g, p, e, x := {}) -> void:
	var k: Dictionary = p.kit
	var o: Vector2 = ARMS[k.arm_i % 2]
	k.arm_i += 1
	var a: float = atan2(e.y - (p.y + o.y), e.x - (p.x + o.x))
	var s := {"x": p.x + o.x, "y": p.y + o.y, "ang": a + x.get("fan", 0.0), "sp": ROCKET.sp, "dmg": ROCKET.dmg, "r": 6.0, "turn": 5.0, "range": 500.0, "life": 2.0,
		"lock": e.id, "trail_len": 6, "owner": p.idx, "src": "sub", "draw": k.draw_rocket, "on_hit": k.rocket_hit}
	s.merge(x, true)
	g.add_shot(s)
	_vfx(g, p, "elisep-steam", p.x + o.x, p.y + o.y, 0.0, 0.8)

# ══ 갱신
func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.haste_t > 0.0: k.haste_t -= dt
	if p.up.elise_pressure > 0 and k.press < PRESS.need:
		k.press += dt
		if k.press >= PRESS.need:
			_vfx(g, p, "elisep-steam", p.x, p.y + 4.0, 0.0, 1.2)
			if p.local: _sfx(g, "ready", 0.5)
	_fire_main(g, p, dt)
	_update_punch(g, p, dt)
	_update_glide(g, p, dt)
	# 회전 톱날: 박힌 채 갈아 낸다
	for i in range(k.grinds.size() - 1, -1, -1):
		var gr: Dictionary = k.grinds[i]
		if not g.frozen: gr.t -= dt
		if gr.t <= 0.0 or gr.e.dead:
			k.grinds.remove_at(i)
			continue
		if not g.frozen or _my_freeze(g, p): _hit(g, p, gr.e, BIGCOG.dps * dt, "main")
	for eid in k.wind.keys():
		var w: Dictionary = k.wind[eid]
		w.fl = max(0.0, w.fl - dt)
		if w.e.dead: k.wind.erase(eid)
	for eid in k.stored.keys():
		k.stored[eid].fl = max(0.0, k.stored[eid].fl - dt)
	# 증기 장막
	for i in range(k.veils.size() - 1, -1, -1):
		var v: Dictionary = k.veils[i]
		v.t -= dt
		if v.t <= 0.0:
			k.veils.remove_at(i)
			continue
		for b in g.bul:
			if not b.dead and Vector2(b.x - v.x, b.y - v.y).length() < VEIL.r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
	# 시곗바늘 칼날의 가속 (다시 흐른 뒤)
	for s in g.shots:
		if s.has("hacc") and not s.dead and not g.frozen: s.sp = min(BURST.hand_max, s.sp + BURST.hand_acc * dt)
	_update_burst(g, p, dt)

# ══ 버스트: 시간 정지
func _hold(p) -> float:
	return BURST.hold * p.mods.bdur + (OVERT.more if p.up.overtime > 0 else 0.0)

func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var hold: float = _hold(p)
	# 이미 다른 시간 정지(보스 엘리제 등)가 걸려 있으면 세상을 멈추지 못하고 바늘만 꽂는다
	var freeze: bool = g.tstop.is_empty()
	if freeze: g.time_stop_player(p, hold)
	else: hold = BURST.alt_hold
	var ti: float = C.TSTOP.in if freeze else 0.15
	k.bs = {"t": 0.0, "hold": hold, "ti": ti, "freeze": freeze, "vol": 0, "res": false, "x": p.x, "y": p.y}
	k.hands = []
	k.slots = {}
	k.stored = {}
	k.shat = -1.0
	# 멈춰 있는 동안과 색이 돌아오는 동안은 아무도 다치지 않는다 (탄은 흐려지고 다시 흐를 때 부서진다)
	for pl in g.players: pl.inv = max(pl.inv, ti + hold + 0.35)
	g.clear_ring(p.x, p.y, 420.0, 0.14)     # 몸 둘레는 바로 지운다 (세상이 다 멈추기 전에 맞지 않게)
	g.shake = max(g.shake, 0.15)
	_sfx(g, "shift", 0.7)

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.shat >= 0.0:
		k.shat += dt
		if k.shat > 0.8: k.shat = -1.0
	var bs: Dictionary = k.bs
	if bs.is_empty(): return
	bs.t += dt
	var ti: float = bs.ti
	var end: float = ti + bs.hold
	if not bs.res:
		# 멈춘 적 탄은 흐리게: 닿아도 맞지 않고 스치지도 않는다 (멈춘 동안 b.t 가 흐르지 않으므로 그대로 흐린 채 있다)
		if _my_freeze(g, p):
			for b in g.bul:
				if not b.dead: b.ghost = max(b.ghost, b.t + 0.6)
		# 초침이 한 칸 갈 때마다 바늘을 꽂는다 (엔진의 똑딱 소리와 같은 박자)
		while bs.t >= ti + BURST.vol * (bs.vol + 1) and ti + BURST.vol * (bs.vol + 1) < end - 0.05:
			bs.vol += 1
			_volley(g, p)
	# 바늘이 날아가 자리에 선다
	for h in k.hands:
		h.t += dt
		var u: float = clampf(h.t / BURST.fly, 0.0, 1.0)
		var q: Vector2 = h.from.lerp(h.slot, 1.0 - pow(1.0 - u, 3.0))
		h.x = q.x
		h.y = q.y
		var e = h.e
		if e != null and not e.dead: h.ang = atan2(e.y - h.y, e.x - h.x)
		if u >= 1.0 and not h.landed:
			h.landed = true
			if g.shots.size() < 380: _vfx(g, p, "elisep-gear-hit", h.x, h.y, 0.0, 0.45)
	if not bs.res and bs.t >= end:
		bs.res = true
		_resume(g, p)
	if bs.res and bs.t >= end + 0.5: k.bs = {}

## 표적: 보스가 먼저, 그다음 체력이 많은 적 (화면 안, 최대 4)
func _targets(g) -> Array:
	var l: Array = []
	for e in g.foes:
		if not e.dead and e.y > -4.0 and e.y < C.H - 10.0 and not _away(g, e): l.append(e)
	l.sort_custom(func(a, b): return (a.boss and not b.boss) or (a.boss == b.boss and a.hp > b.hp))
	return l.slice(0, 4)

## 화면 밖으로 날아가 무적인 보스(리베타)는 표적에서 뺀다
func _away(g, e) -> bool:
	return e.boss and g.has_method("foe_away") and g.foe_away(e)

## 바늘 한 무더기: 엘리제 둘레에서 날아가 표적 둘레 고리 자리에 선다 (자리마다 황금각으로 돌아가며)
func _volley(g, p) -> void:
	var k: Dictionary = p.kit
	var n: int = BURST.hands + (RAIN.more if p.up.handrain > 0 else 0)
	var tg: Array = _targets(g)
	for i in n:
		var from := Vector2(p.x, p.y - 6.0) + Vector2.from_angle(UP + (i - (n - 1) / 2.0) * 0.5) * 10.0
		var slot: Vector2
		var e = null
		if tg.is_empty():
			slot = Vector2(p.x, p.y) + Vector2.from_angle(UP + (i - (n - 1) / 2.0) * 0.32) * (60.0 + 14.0 * (k.bs.vol % 3))
		else:
			e = tg[i % tg.size()]
			var m: int = k.slots.get(e.id, 0)
			k.slots[e.id] = m + 1
			var a: float = UP + PI + m * 2.39996         # 첫 바늘은 아래(엘리제 쪽)에서, 다음부터 황금각으로 돌아간다
			var d: float = e.r + BURST.ring + float(m % 3) * 5.0
			slot = Vector2(e.x, e.y) + Vector2.from_angle(a) * d
			slot.x = clampf(slot.x, 4.0, C.W - 4.0)
			slot.y = clampf(slot.y, 4.0, C.H - 4.0)
		k.hands.append({"from": from, "slot": slot, "x": from.x, "y": from.y, "t": -i * 0.025, "e": e, "ang": (slot - from).angle(),
			"landed": false, "seed": (k.bs.vol * 7 + i) % 8})
	if g.shots.size() < 380: _vfx(g, p, "elisep-steam", p.x, p.y - 4.0, 0.0, 0.7)

## 시간이 다시 흐른다: 시계판이 깨지고, 바늘이 날아들고, 쌓인 피해가 터지고, 멈춰 있던 적 탄이 부서진다
func _resume(g, p) -> void:
	var k: Dictionary = p.kit
	var bs: Dictionary = k.bs
	k.shat = 0.0
	k.shat_x = p.x
	k.shat_y = p.y
	g.shake = max(g.shake, 0.35)
	_sfx(g, "boom", 0.6)
	# 바늘 → 칼날 탄
	for h in k.hands:
		var e = h.e
		var o := {"x": h.x, "y": h.y, "ang": h.ang, "sp": BURST.hand_sp, "hacc": true, "dmg": BURST.hand_dmg, "r": 4.0, "turn": 9.0,
			"range": 600.0, "life": 1.4, "trail_len": 3, "seed": h.seed, "owner": p.idx, "src": "burst", "draw": k.draw_hand, "on_hit": k.hand_hit}
		if e != null and not e.dead: o.lock = e.id
		g.add_shot(o)
	k.hands = []
	# 쌓아 둔 피해
	for eid in k.stored:
		var st: Dictionary = k.stored[eid]
		if st.e.dead: continue
		g.hurt(st.e, st.dmg, p.idx, st.src)
		_vfx(g, p, "elisep-punch", st.e.x, st.e.y, UP, 1.1)
	k.stored = {}
	# 화면의 모든 적이 한 번 휘청인다
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > C.H or _away(g, e): continue
		g.hurt(e, BURST.shock, p.idx, "burst")
		if g.shots.size() < 380: _vfx(g, p, "elisep-gear-hit", e.x, e.y, 0.0, 1.4)
	# 멈춰 있던 적 탄: 부서진다 (시곗바늘 비 2단계면 톱니 조각이 되어 적에게)
	if bs.freeze:
		var nshard := 0
		var nfx := 0
		for b in g.bul:
			if b.dead: continue
			if p.up.handrain >= 2 and nshard < RAIN.max:
				nshard += 1
				g.add_shot({"x": b.x, "y": b.y, "ang": UP + float(nshard % 7 - 3) * 0.3, "sp": 200.0, "dmg": RAIN.dmg, "r": 3.0, "turn": 6.0, "range": 600.0,
					"life": 1.8, "seed": nshard % 8, "sc": 0.55, "dir": 1.0, "owner": p.idx, "src": "burst", "draw": k.draw_gear, "on_hit": k.shard_hit})
			elif nfx < 24 and g.shots.size() < 380:
				nfx += 1
				_vfx(g, p, "elisep-gear-hit", b.x, b.y, 0.0, 0.5)
			g.block_bullet(b)
	if p.up.haste > 0: k.haste_t = HASTE.t * p.mods.bdur

# ══ 대시: 증기 돌진
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dk = 0.0
	var back: Vector2 = (p.dash_from - p.dash_to).normalized()
	_vfx(g, p, "elisep-steam", p.dash_from.x + back.x * 6.0, p.dash_from.y + back.y * 6.0, 0.0, 1.4)
	_vfx(g, p, "elisep-punch", p.dash_from.x, p.dash_from.y, (-back).angle(), 0.6)
	if p.up.steamveil >= 2: k.veils.append({"x": p.dash_from.x, "y": p.dash_from.y, "t": VEIL.t})

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	while k.dk + STEAMDASH.step <= kk:
		k.dk += STEAMDASH.step
		var q: Vector2 = g.dash_at(p, k.dk)
		_vfx(g, p, "elisep-steam", q.x + sin(k.dk * 40.0) * 3.0, q.y + 4.0, 0.0, 0.8 + 0.4 * k.dk)
		if p.up.steamveil >= 2: k.veils.append({"x": q.x, "y": q.y, "t": VEIL.t})

func on_dash_end(g, p) -> void:
	_vfx(g, p, "elisep-steam", p.x, p.y + 2.0, 0.0, 1.1)
	if p.up.steamveil >= 2: p.kit.veils.append({"x": p.x, "y": p.y, "t": VEIL.t})
	# 증기 압력: 찬 압력으로 주먹을 한꺼번에 쏜다. 덜 찼으면 그대로 샌다
	if p.up.elise_pressure > 0:
		var pe = g.nearest(p.x, p.y)
		if p.kit.press >= PRESS.need and pe:
			for i in PRESS.n: _rocket(g, p, pe, {"fan": (i - (PRESS.n - 1) / 2.0) * 0.5, "dmg": PRESS.dmg[p.up.elise_pressure - 1], "src": "dash"})
			_vfx(g, p, "elisep-steam", p.x, p.y, 0.0, 1.8)
			g.shake = max(g.shake, 0.08)
		p.kit.press = 0.0
	if p.up.steamblast <= 0: return
	_vfx(g, p, "elisep-punch", p.x, p.y, UP, 1.4)
	_vfx(g, p, "elisep-steam", p.x - 8.0, p.y, 0.0, 1.6)
	_vfx(g, p, "elisep-steam", p.x + 8.0, p.y, 0.0, 1.6)
	g.shake = max(g.shake, 0.1)
	for e in g.foes:
		if not e.dead and Vector2(e.x - p.x, e.y - p.y).length() < BLAST.r + e.r: _hit(g, p, e, BLAST.dmg, "dash")
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < BLAST.r + b.b.r:
			g.dash_dodge(p, b)
			g.block_bullet(b)

# ══ 그리기 (플레이어 스프라이트 바로 아래). 멈춘 시간에는 잿빛 위 층에서 한 번 더 불린다
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	_draw_burst(c, g, p)
	# 멈춘 시간: 엘리제가 쏘아 둔 톱니도 색 그대로 (잿빛 위 층에서도 보이게 다시 그린다)
	if _my_freeze(g, p) or (not k.bs.is_empty() and not k.bs.res and g.frozen):
		for s in g.shots:
			if not s.dead and s.owner == p.idx and s.has("gear"): s.draw.call(c, s)
	# 태엽 팔: 등에서 늘어나는 놋쇠 피스톤 팔과 주먹
	for pu in k.punches: _draw_arm(c, g, p, pu)
	# 태엽 집게: 양팔이 문 채로 있고, 세질수록 문 자리의 고리가 조여든다
	if not k.clamp.is_empty():
		for sx in [-1.0, 1.0]:
			_draw_arm(c, g, p, {"o": Vector2(sx * 9.0, -7.0), "tgt": k.clamp.tgt + Vector2(sx * 5.0, 0.0), "t": k.clamp.t, "hit": true})
		var cu: float = (k.clamp.mul - CLAMP.from) / (CLAMP.max - CLAMP.from)
		D.ring(c, k.clamp.tgt, 14.0 - 6.0 * cu, GOLD, 0.3 + 0.5 * cu, 0.0, TAU, 1.0)
	# 증기 압력: 등 뒤에 차오르는 눈금
	if p.up.elise_pressure > 0:
		var pk: float = clampf(k.press / PRESS.need, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y + 20.0), 4.0, GOLD if pk >= 1.0 else BRASS, 0.8 if pk >= 1.0 else 0.45, UP, UP + TAU * pk, 1.2)
	# 회전 톱날 (박혀 갈아 내는 중)
	var sh: Dictionary = fxs["elisep-gear"]
	for gr in k.grinds:
		var e = gr.e
		var q := Vector2(e.x + gr.ox * 0.6, e.y + gr.oy * 0.6)
		D.fx_rot(c, sh, D.loop_frame(g, sh, gr.seed), g.time * 30.0, q.x, q.y, Color.WHITE, 0.85)
		if int(g.time * 30.0) % 2 == 0: D.dot(c, Rect2(roundf(q.x + g.vrng.randf_range(-5, 5)), roundf(q.y + g.vrng.randf_range(-5, 5)), 1, 1), GOLD, 0.6)
	# 태엽 감기 표시: 적 아래 작은 호가 차오른다
	for eid in k.wind:
		var w: Dictionary = k.wind[eid]
		var e2 = w.e
		if e2.dead or w.n <= 0: continue
		var r: float = e2.r + 5.0
		D.ring(c, Vector2(e2.x, e2.y), r, BRASS, 0.5, UP, UP + TAU * float(w.n) / PREC.need, 1.0)
		if w.n >= PREC.need - 2: D.ring(c, Vector2(e2.x, e2.y), r + 2.0, GOLD, 0.3 + 0.3 * sin(g.time * 20.0), 0.0, TAU, 1.0)
	# 증기 장막
	for v in k.veils:
		var a: float = clampf(v.t / 0.3, 0.0, 1.0)
		c.draw_circle(Vector2(v.x, v.y), VEIL.r, D.tc(Color(STEAM, 0.16 * a)))
	# 무적 깜빡임으로 몸이 숨는 순간에도 멈춘 시간 속 엘리제는 보이게 (조금 옅게)
	if not k.bs.is_empty() and not k.bs.res and p.inv > 0.0 and p.dash_t <= 0.0 and int(g.time * 15.0) % 2 == 0 and not p.gone:
		var sheet: Dictionary = g.A.chars[p.look].sheet
		c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, p.x, p.y - p.hop), g.A.char_src(sheet, g.player_frame(p)), Color(1, 1, 1, 0.75))

## 등에서 뻗는 팔: 구리 어깨 → 겹친 놋쇠 통 세 마디(피스톤) → 주먹. 늘어날수록 마디 사이가 벌어진다
func _draw_arm(c: CanvasItem, g, p, pu: Dictionary) -> void:
	var root: Vector2 = Vector2(p.x, p.y) + pu.o
	var tip: Vector2 = _arm_tip(p, pu)
	var dir: Vector2 = tip - root
	var ln: float = dir.length()
	var ang: float = dir.angle() if ln > 0.5 else UP
	var u: Vector2 = Vector2.from_angle(ang)
	c.draw_circle(root, 3.0, D.tc(COPPER_D))
	c.draw_circle(root, 2.0, D.tc(COPPER))
	# 마디: 뒤쪽이 굵다
	var segs := [[0.0, 0.42, 3.4], [0.36, 0.74, 2.6], [0.68, 1.0, 2.0]]
	for sg in segs:
		var a0: Vector2 = root + u * ln * sg[0]
		var a1: Vector2 = root + u * ln * sg[1]
		c.draw_line(a0, a1, D.tc(COPPER_D), sg[2] + 1.0)
		c.draw_line(a0, a1, D.tc(BRASS), sg[2])
		c.draw_line(a0 + u.orthogonal() * (sg[2] * 0.3), a1 + u.orthogonal() * (sg[2] * 0.3), D.tc(GOLD), 1.0)
		c.draw_circle(a1, sg[2] * 0.55, D.tc(COPPER))
	var sh: Dictionary = p.fx["elisep-fist"]
	D.fx_rot(c, sh, D.loop_frame(g, sh), ang, tip.x, tip.y, Color.WHITE, 0.6)
	# 뻗는 순간의 속도선
	if pu.t < PUNCH.out + 0.03: D.streak(c, root + u * ln * 0.3, tip - u * 4.0, GOLD, 0.5, 1.0)

## 시간 정지: 시전(시계판이 들어섬) → 멈춘 동안 떠 있는 시계판과 똑딱이는 바늘 → 꽂힌 시곗바늘 → 다시 흐를 때 깨짐.
## 이펙트를 여기서 직접 그려(엔진 이펙트는 멈춘 동안 서 버린다) 엘리제를 따라다니고 잿빛 위에 색 그대로 보인다
func _draw_burst(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	var bs: Dictionary = k.bs
	if not bs.is_empty() and not bs.res:
		var t: float = bs.t
		var ti: float = bs.ti
		var cp := Vector2(p.x, p.y - 4.0)
		# 시전: elisep-stop 한 번
		var st: Dictionary = fxs["elisep-stop"]
		var sf := int(t * st.fps)
		if sf < st.n: D.fx_frame(c, st, sf, cp.x, cp.y)
		# 떠 있는 시계판 (시전 끝 무렵부터 서서히)
		var da: float = clampf((t - ti * 0.8) / 0.2, 0.0, 1.0) * (0.55 + 0.1 * sin(g.time * 3.0))
		if da > 0.0:
			var dl: Dictionary = fxs["elisep-dial"]
			D.fx_frame(c, dl, D.loop_frame(g, dl), cp.x, cp.y, 1.0, Color(1, 1, 1, da))
			# 초침: 0.5초마다 한 칸 똑딱 (멈춘 동안), 분침: 12시에 멈춰 있다
			var steps: float = floor(maxf(t - ti, 0.0) / BURST.vol)
			var sa: float = UP + steps * TAU / 12.0
			var hs: Dictionary = fxs["elisep-hand"]
			D.fx_rot(c, hs, D.loop_frame(g, hs), UP, cp.x, cp.y - 15.0, Color(1, 1, 1, da), 0.75)
			var sec_k: float = 1.0 + 0.25 * clampf(1.0 - (t - ti - steps * BURST.vol) / 0.08, 0.0, 1.0)   # 똑딱하는 순간 살짝 커진다
			D.fx_rot(c, hs, D.loop_frame(g, hs), sa, cp.x + cos(sa) * 22.0, cp.y + sin(sa) * 22.0, Color(1.3, 1.3, 1.3, minf(1.0, da * 1.6)), 0.95 * sec_k)
			c.draw_circle(cp, 2.5, D.tc(Color(GOLD, da * 1.5)))
			# 남은 시간: 테를 따라 줄어드는 금빛 호
			var left: float = clampf(1.0 - (t - ti) / bs.hold, 0.0, 1.0)
			if t >= ti: D.ring(c, cp, 64.0, GOLD, 0.7 * da / 0.6, UP, UP + TAU * left, 1.2)
		# 쌓아 둔 피해: 적 위에 작은 시계 표시가 맥동한다
		for eid in k.stored:
			var s2: Dictionary = k.stored[eid]
			var e = s2.e
			if e.dead: continue
			var pr: float = 1.0 + s2.fl * 2.0
			D.ring(c, Vector2(e.x, e.y), (e.r + 7.0) * pr, GOLD, 0.6, 0.0, TAU, 1.0)
			var ha: float = UP + float(s2.dmg) * 0.2   # 쌓인 피해만큼 바늘이 돌아가 있다
			c.draw_line(Vector2(e.x, e.y), Vector2(e.x, e.y) + Vector2.from_angle(ha) * (e.r + 4.0), D.tc(Color(GOLD, 0.8)), 1.0)
	# 꽂힌 시곗바늘 (멈춘 동안 떨린다)
	var hsh: Dictionary = fxs["elisep-hand"]
	for h in k.hands:
		if h.t < 0.0: continue
		var j: float = sin(g.time * 70.0 + h.seed) * 0.04 if h.landed else 0.0
		if not h.landed: D.streak(c, h.from.lerp(Vector2(h.x, h.y), 0.6), Vector2(h.x, h.y), GOLD, 0.5, 1.0)
		D.fx_rot(c, hsh, D.loop_frame(g, hsh, h.seed), h.ang + j, h.x, h.y, Color.WHITE, 0.5)
	# 다시 흐를 때: 시계판이 깨진다
	if k.shat >= 0.0:
		var ss: Dictionary = fxs["elisep-shatter"]
		var f2 := int(k.shat * ss.fps)
		if f2 < ss.n: D.fx_frame(c, ss, f2, k.shat_x, k.shat_y - 4.0)
