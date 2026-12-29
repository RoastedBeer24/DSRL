# 이그나 — 화룡 (보스였던 캐릭터). 용암 용의 둥지의 원래 보스. 오만하지만 외로움을 탄다.
# 키트: 따라가는 불꽃 비늘(어깨 양쪽에서 번갈아 흩어졌다가 적을 쫓는다) / 화염 숨결(숨을 들이쉬었다가 앞쪽 짧은 부채꼴로 불을 뿜는다, 가까울수록 셈) /
#       날개 돌진(불꽃 날개를 펼치고 돌진, 닿은 적에게 피해) / 버스트 '용화'(불꽃 날개가 펼쳐지고 하늘이 붉게 물든 뒤,
#       거대한 화룡의 그림자가 적장이 있는 줄을 가로질러 날며 포효의 불길로 쓸고, 붉은 하늘에서 운석이 적에게 떨어진다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/ignap-*.js → assets/fx/.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·취약은 g.hurt·g.vuln 이 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const AS = preload("res://game/core/assets.gd")
const UP := -PI / 2.0
const FIRE := Color("ff7a2e")        # 불꽃 본색
const HOT := Color("ffc44a")         # 달아오른 노랑
const RUBY := Color("e0283a")        # 루비·진홍
const DEEP := Color("8a1020")
const GOLD := Color("ffd870")        # 흑금 갑옷의 금
const BLUE := Color("6ad0ff")        # 청염

var id := "igna"
var name := "이그나"
var title := "화룡"
var asset := "igna"            # assets/characters/igna-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/igna-portrait-*)
var color := Color("ff6a3a")
var unlock := true
var unlock_boss := "igna"      # 보스 이그나를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "igna"          # 혼자 할 때 보스 이그나가 나오지 않는다 (용의 둥지에는 다른 구역 보스가 나온다)
var burst_name := "용화"
# 대화 표정: 보스 초상화는 base·angry·sad 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
# (슬픔·외로움·눈물 → sad, 웃음·자신만만·진지·놀람 → base, 분노·결의·충격·아픔 → angry)
var face_alias := {"sad": "sad", "soft": "sad", "cry": "sad", "teary": "sad", "lonely": "sad",
	"smile": "base", "laugh": "base", "flustered": "base",
	"grin": "base", "smug": "base", "smirk": "base", "serious": "base", "surprised": "base", "proud": "base",
	"shock": "angry", "resolute": "angry", "damaged": "angry", "pout": "angry"}
# 대시: 불꽃 날개를 펼친 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "charge"}

# ── 기본 공격: 불꽃 비늘. gap 초마다 어깨 양쪽에서 번갈아 하나씩. sp0 으로 바깥으로 흩어지다 hot 초 뒤 acc 로 sp 까지, turn0 → turn 으로 쫓는다
#    kick 바깥으로 벌어지는 각(저속 focus) (임시값)
const SCALE := {"gap": 0.1, "dmg": 7.0, "sp0": 210.0, "sp": 450.0, "acc": 1650.0, "turn0": 1.3, "turn": 6.2, "hot": 0.1,
	"kick": 0.5, "focus": 0.12, "range": 340.0, "life": 2.0}
# ── 보조: 화염 숨결. cycle 초마다 inhale 초 동안 숨을 들이쉬고(입가로 불티가 모인다) on 초 동안 앞쪽 부채꼴로 불을 뿜는다.
#    부채: 반지름 range, 반각 half. 가장 가까운 적 쪽(위에서 ±aim 까지)으로 turn 빠르기로 고개를 돌린다.
#    tick 초마다 부채 안의 적에게 피해: 입에서 d0 까지 near, range 에서 far (가까울수록 셈) (임시값)
const BREATH := {"cycle": 1.0, "inhale": 0.2, "on": 0.62, "tick": 0.1, "range": 112.0, "half": 0.42, "near": 3.0, "far": 0.8, "d0": 30.0,
	"aim": 0.7, "turn": 5.0, "mouth": 17.0}
# ── 대시: 날개 돌진. 날개 폭 r 안에 닿은 적에게 dmg (돌진 한 번에 적마다 한 번)
#    (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const RUSH := {"dmg": 32.0, "r": 14.0}
# ── 버스트 용화 (임시값)
#   wind 초 동안 불꽃 날개가 펼쳐지고 하늘이 붉게 물든다. 그 뒤 화룡의 그림자가 적장(보스, 없으면 체력이 가장 많은 적)이 있는 줄(y)을
#   한쪽 끝에서 반대쪽 끝까지 sp 로 가로지른다(번갈아 왼쪽·오른쪽에서). 줄 위아래 band 안의 적에게 dmg (적마다 한 번), clear 안의 탄을 지운다.
#   지나간 줄에는 불길이 fire_t 초 남는다(보기용). 그림자가 다 지나가면 붉은 하늘에서 운석 meteor 개(버스트 지속 배율을 받는다)가
#   iv 초 간격으로 떨어진다: 떨어질 자리에 warn 초 불빛이 모이고(적장부터 체력 순으로 겨눈다), fall 초 동안 비스듬히 떨어져
#   반지름 mr 안의 적에게 mdmg, mclear 안의 탄을 지운다.
const DRAGON := {"wind": 0.55, "sp": 520.0, "band": 30.0, "dmg": 170.0, "clear": 28.0, "fire_t": 1.0, "sc": 1.15,
	"meteor": 9, "iv": 0.13, "warn": 0.32, "fall": 0.3, "mr": 28.0, "mdmg": 30.0, "mclear": 30.0, "sky": 0.55}

# ── 고유 강화 수치 (임시값)
const REV := {"gap": 0.4, "dmg": 33.0, "pen": 2, "r": 16.0, "aoe": 9.0}                               # 역린: 큰 비늘이 꿰뚫고 터진다
const LONE := {"r": 20.0, "w": 5.2, "gap_k": 0.7, "dmg_k": 0.8, "touch": 18.0, "fan": 0.55}                     # 외로운 불꽃: 곁을 도는 불꽃에서 비늘
const EMBER := {"t": 2.0, "dps": [7.0, 16.5], "tick": 0.25, "r": 26.0, "dmg": 14.0}                 # 불씨: 타오름, 2단계 불탄 적이 쓰러지면 터진다
const DEEPB := {"range": 1.25, "half": 1.15, "on": 0.76}                                           # 깊은 숨
const BLUEF := {"half": 0.57, "range": 1.4, "dmg": 1.0, "far": 1.9}                                # 청염: 좁고 길고 센 푸른 불꽃
const SWEEP := {"arc": 0.6, "half": 1.05, "dmg": 1.4}                                            # 불길 휩쓸기: 숨결이 좌우로 크게 휩쓴다
const MELT := {"t": 1.2, "k": 0.05, "inner": 0.55}                                                  # 녹아내림: 숨결에 닿은 적 취약, 2단계 안쪽 탄을 녹인다
const STORM := {"n": 1.8, "k": 0.62, "iv": 0.6, "mr": 0.85}                                        # 운석 폭풍
const RETURN := {"k": 0.7, "dy": 46.0}                                                             # 되돌아오는 그림자: 그림자가 다른 줄로 한 번 더 가로지른다
const PRIDE := {"t": 8.0, "k": 0.75}                                                               # 용의 긍지: 버스트 뒤 더 자주 쏜다
const BLAZE := {"t": 1.6, "dps": 30.0, "tick": 0.2, "w": 10.0}                                     # 불타는 궤적: 돌진한 길이 불탄다
const DREAD := {"t": 3.0, "k": 0.15, "r": 40.0, "dmg": 20.0}                                       # 용의 위압: 찔린 적 취약, 2단계 돌진 끝 포효
const KARMA := {"k": 0.5}                                                                          # 진화 업화: 숨결이 불씨를 붙이고, 타오르는 적에게 숨결 피해 +k (임시값)
# ── 상점 카드 (extras, 임시값)
# 머금은 불: 저속 동안 숨결을 멈추고 t 초까지 머금는다. 저속을 풀면 on 초 동안, 머금은 만큼 사거리 +range 배·피해 +dmg 배·먼 곳 피해 +far 배로 뿜는다
const HOLD := {"t": 2.0, "on": 0.9, "range": 1.7, "dmg": 0.8, "far": 0.2, "min": 0.4}
# 발톱 자국: 돌진에 꿰뚫린 적에게 t 초 동안 비늘 피해 +k
const TALON := {"t": 4.0, "k": 0.28}

var stats := {"speed": 152.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"흥, 당연한 결과다. 화룡에게 덤빈 대가를 치렀을 뿐.\"", "lose": "\"……이 내가 무릎을 꿇다니. 착각하지 마라. 내 불은 아직 꺼지지 않았다.\""}
var info := {
	"world": "용암 용의 둥지 하늘",
	"intro": "용들의 협곡 서열 2위의 화룡. 모두가 용왕을 넘기를 포기했을 때 홀로 그를 꺾겠다고 단련해 온 용이다. 용기 있고 끈기 있으며, 강자와의 싸움을 즐기고 약자를 괴롭히는 꼴은 못 본다. 감히 자신의 머리와 하늘을 어지럽힌 균열을 태우러 직접 날개를 펼쳤다.",
	"trait": "불꽃 비늘이 흩어졌다가 적을 쫓는다. 화염 숨결은 가까이 붙을수록 뜨겁다.",
	"skills": [
		["기본 공격", "불꽃 비늘. 어깨 양쪽에서 번갈아 루비빛 비늘이 흩어졌다가 적을 쫓아간다."],
		["보조", "화염 숨결. 숨을 들이쉬었다가 가장 가까운 적 쪽으로 짧은 부채꼴 불길을 뿜는다. 가까울수록 뜨겁다."],
		["버스트", "용화. 불꽃 날개를 펼치고 하늘을 붉게 물들인다. 거대한 화룡의 그림자가 적장이 있는 줄을 가로질러 날며 포효의 불길로 적을 태우고 탄을 지운 뒤, 붉은 하늘에서 운석이 적에게 쏟아진다."],
		["대시", "날개 돌진. 불꽃 날개를 펼치고 돌진한다. 날개에 닿은 적에게 피해."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "reverse", "branch": "기본 · 변형", "name": "역린", "max": 1, "cat": "atk", "excl": ["loneflame"],
			"desc": func(_lv): return "%.1f초마다 거꾸로 선 큰 비늘 하나(피해 %d, 적 %d명 꿰뚫음). 맞을 때마다 작게 터진다(피해 %d)." % [REV.gap, REV.dmg, REV.pen + 1, REV.aoe]},
		{"id": "loneflame", "branch": "기본 · 변형", "name": "외로운 불꽃", "max": 1, "cat": "atk", "excl": ["reverse"],
			"desc": func(_lv): return "곁을 도는 불꽃 하나가 나선을 그리며 비늘을 흩뿌린다(%d%% 더 자주, 한 장 피해 %d%%). 불꽃에 닿은 적은 초당 %d." % [roundi((1.0 / LONE.gap_k - 1.0) * 100.0), roundi(LONE.dmg_k * 100.0), LONE.touch]},
		{"id": "ember", "branch": "기본", "name": "불씨", "max": 2, "cat": "atk",
			"desc": func(lv): return ("비늘에 맞은 적이 %d초 동안 타오른다(초당 %d)." % [EMBER.t, EMBER.dps[0]]) if lv == 1 \
				else "초당 %d로 타오르고, 타오르던 적이 쓰러지면 불꽃이 터져(반지름 %d, 피해 %d) 둘레의 적에게 옮겨붙는다." % [EMBER.dps[1], EMBER.r, EMBER.dmg]},
		{"id": "deepbreath", "branch": "보조", "name": "깊은 숨", "max": 2, "cat": "atk",
			"desc": func(lv): return "숨결이 %d%% 멀리, %d%% 넓게 뻗는다." % [roundi((DEEPB.range - 1.0) * 100.0), roundi((DEEPB.half - 1.0) * 100.0)] if lv == 1 \
				else "숨결을 %d%% 더 오래 뿜는다." % roundi((DEEPB.on / BREATH.on - 1.0) * 100.0)},
		{"id": "blueflame", "branch": "보조 · 변형", "name": "청염", "max": 1, "cat": "atk", "excl": ["firesweep", "igna_hold"],
			"desc": func(_lv): return "숨결이 푸른 불꽃이 된다. 폭은 좁지만 %d%% 멀리 뻗고, 멀어도 덜 약해진다(먼 곳 피해 %.1f배)." % [roundi((BLUEF.range - 1.0) * 100.0), BLUEF.far]},
		{"id": "firesweep", "branch": "보조 · 변형", "name": "불길 휩쓸기", "max": 1, "cat": "atk", "excl": ["blueflame", "igna_hold"],
			"desc": func(_lv): return "고개를 좌우로 크게 돌리며 숨결로 앞을 휩쓴다(폭 %d%%, 피해 +%d%%)." % [roundi(SWEEP.half * 100.0), roundi((SWEEP.dmg - 1.0) * 100.0)]},
		{"id": "melt", "branch": "보조", "name": "녹아내림", "max": 2, "cat": "atk",
			"desc": func(lv): return "숨결에 닿은 적의 갑옷이 녹는다: %.1f초 동안 받는 피해 +%d%%." % [MELT.t, roundi(MELT.k * 100.0)] if lv == 1 \
				else "숨결 안쪽(입에서 %d%%까지)에 닿은 적 탄이 녹아 사라진다." % roundi(MELT.inner * 100.0)},
		{"id": "meteorstorm", "branch": "버스트 · 변형", "name": "운석 폭풍", "max": 1, "cat": "atk", "excl": ["returnflight"],
			"desc": func(_lv): return "운석이 %d%% 많이, 더 촘촘하게 떨어진다(하나 피해 %d%%)." % [roundi((STORM.n - 1.0) * 100.0), roundi(STORM.k * 100.0)]},
		{"id": "returnflight", "branch": "버스트 · 변형", "name": "되돌아오는 그림자", "max": 1, "cat": "atk", "excl": ["meteorstorm"],
			"desc": func(_lv): return "화룡의 그림자가 몸을 돌려 다른 줄을 한 번 더 가로지른다(피해 %d%%)." % roundi(RETURN.k * 100.0)},
		{"id": "pride", "branch": "버스트", "name": "용의 긍지", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 비늘을 %d%% 더 자주 쏜다." % [PRIDE.t, roundi((1.0 / PRIDE.k - 1.0) * 100.0)] if lv == 1 \
				else "그동안 숨결도 %d%% 더 자주 뿜는다." % roundi((1.0 / PRIDE.k - 1.0) * 100.0)},
		{"id": "blazetrail", "branch": "대시 · 변형", "name": "불타는 궤적", "max": 1, "cat": "atk",
			"desc": func(_lv): return "돌진한 길이 %.1f초 동안 불탄다. 불길 위의 적에게 초당 %d." % [BLAZE.t, BLAZE.dps]},
		{"id": "dread", "branch": "대시", "name": "용의 위압", "max": 2, "cat": "atk",
			"desc": func(lv): return "돌진에 닿은 적이 겁에 질린다: %d초 동안 받는 피해 +%d%%." % [DREAD.t, roundi(DREAD.k * 100.0)] if lv == 1 \
				else "돌진 끝에 포효한다: 둘레(반지름 %d)의 적에게 피해 %d, 둘레의 적 탄을 지운다." % [DREAD.r, DREAD.dmg]},
		# 진화: 불씨 + 깊은 숨을 모두 최대로 모으면 나온다
		{"id": "evo_igna", "branch": "진화", "name": "업화", "max": 1, "cat": "atk", "evo": ["ember", "deepbreath"],
			"desc": func(_lv): return "숨결에 닿은 적에도 불씨가 붙는다. 타오르는 적은 숨결 피해 +%d%%." % roundi(KARMA.k * 100.0)},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "igna_hold", "branch": "보조 · 변형", "name": "머금은 불", "max": 1, "cat": "atk", "excl": ["blueflame", "firesweep"],
			"desc": func(_lv): return "저속 동안 숨결을 머금는다. 저속을 풀면 머금은 만큼 멀리, 세게 뿜는다(%d초에 사거리 %.1f배)." % [HOLD.t, 1.0 + HOLD.range]},
		{"id": "igna_talon", "branch": "기본", "name": "발톱 자국", "max": 1, "cat": "atk",
			"desc": func(_lv): return "돌진으로 꿰뚫은 적에게 발톱 자국이 %d초 남는다. 그 적은 비늘 피해를 %d%% 더 받는다." % [TALON.t, roundi(TALON.k * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "br_t": 0.55, "br_a": UP, "br_tick": 0.0, "br_on": false, "burn": {}, "pops": [],
		"rush_hit": {}, "dtrail": [], "ghosts": [], "gk": 0.0, "wing_t": 9.0, "wing_x": 0.0, "wing_y": 0.0, "blaze": [], "blaze_tick": 0.0,
		"dread": {}, "roar": [], "lone_a": 0.0, "lone_cd": 0.0, "lone_tick": 0.0, "dr": {}, "pride_t": 0.0, "bn": 0,
		"hold": 0.0, "hold_x": 0.0, "hold_u": 0.0, "talon": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_scale = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[1], Vector2(s.x, s.y), FIRE, 0.45, 1.2 * sc)
		var sh: Dictionary = fxs["ignap-scale"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), 0.72 * sc)
	k.draw_meteor = func(c, s):
		var sh: Dictionary = fxs["ignap-meteor"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.scale_hit = func(s, e): _scale_hit(g, p, s, e)
	g.on("kill", func(e, _owner):
		if k.burn.has(e.id):
			if p.up.ember >= 2 and k.pops.size() < 10: k.pops.append({"x": e.x, "y": e.y})
			k.burn.erase(e.id)
		k.dread.erase(e.id)
		k.talon.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

# ══ 기본 공격: 불꽃 비늘
func _scale(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": SCALE.sp0, "dmg": SCALE.dmg, "r": 4.0, "turn": SCALE.turn0, "range": SCALE.range, "life": SCALE.life,
		"trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "main", "scl": true, "draw": k.draw_scale, "on_hit": k.scale_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

func _scale_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	var big: bool = s.get("big", false)
	if (k.n % 3 == 0 or big) and g.shots.size() < 320: _vfx(g, p, "ignap-scale-pop", s.x, s.y, 0.0, 1.4 if big else 0.9)
	if big:
		# 역린: 맞을 때마다 작게 터진다 (맞은 적 말고 둘레의 적)
		var q := Vector2(s.x, s.y)
		for f in g.foes:
			if f.dead or f == e or q.distance_to(Vector2(f.x, f.y)) > REV.r + f.r: continue
			g.hurt(f, REV.aoe, p.idx, "main")
	if s.src == "main" and k.talon.has(e.id) and not s.has("tal"):
		s.tal = true
		s.dmg *= 1.0 + TALON.k
	if p.up.ember > 0 and not s.get("child", false): _ignite(p, e)

## 불씨 (기본 강화): 타오름을 붙이거나 새로 한다 (양쪽에서 같은 장면이 보이고, 피해는 호스트만)
func _ignite(p, e) -> void:
	var k: Dictionary = p.kit
	var b: Dictionary = k.burn.get(e.id, {"e": e, "t": 0.0, "tick": EMBER.tick})
	b.t = EMBER.t
	k.burn[e.id] = b

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var pride: bool = k.pride_t > 0.0
	k.pride_t -= dt
	# ── 기본: 불꽃 비늘 (어깨 양쪽에서 번갈아. 외로운 불꽃이면 곁을 도는 불꽃에서)
	var rev: bool = p.up.reverse > 0
	var lone: bool = p.up.loneflame > 0
	var gap: float = (REV.gap if rev else SCALE.gap * (LONE.gap_k if lone else 1.0)) * p.mods.rate * (PRIDE.k if pride else 1.0)
	k.lone_a += LONE.w * dt
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		k.side = -k.side
		var sd: float = k.side
		var kick: float = lerp(SCALE.kick, SCALE.focus, p.focus)
		if rev:
			_scale(g, p, p.x, p.y - 16.0, UP, {"big": true, "dmg": REV.dmg, "r": 6.0, "sc": 1.7, "sp0": 150.0, "pen": REV.pen, "trail_len": 4})
		elif lone:
			# 곁을 도는 불꽃에서 바깥(도는 방향 앞쪽)으로 흩뿌린다 → 나선
			var q: Vector2 = _lone_pos(p)
			# 위쪽 반원으로 모아(fan) 아래로 빠져나가 버리지 않게 한다
			var out: float = UP + angle_difference(UP, k.lone_a + 0.6) * LONE.fan
			_scale(g, p, q.x, q.y, out, {"dmg": SCALE.dmg * LONE.dmg_k, "sc": 0.85, "sp0": 170.0})
		else:
			_scale(g, p, p.x + sd * 8.0, p.y - 10.0, UP + sd * kick * [0.8, 1.0, 1.2][k.n % 3])
	_update_scales(g, p, dt)
	if lone: _lone_touch(g, p, dt)
	# ── 보조: 화염 숨결
	_update_breath(g, p, dt, pride)
	# 타오름·위압: 시간이 지나면 꺼진다
	_update_burn(g, p, dt)
	for eid in k.dread.keys():
		var dr: Dictionary = k.dread[eid]
		dr.t -= dt
		if dr.e.dead or dr.t <= 0.0: k.dread.erase(eid)
	for eid in k.talon.keys():
		var tl: Dictionary = k.talon[eid]
		tl.t -= dt
		if tl.e.dead or tl.t <= 0.0: k.talon.erase(eid)
	_update_dash_fx(g, p, dt)
	_update_dragon(g, p, dt)

## 비늘: 바깥으로 흩어졌다가 빨라지며 세게 꺾여 쫓는다
func _update_scales(g, p, dt: float) -> void:
	for s in g.shots:
		if s.dead or not s.get("scl", false) or s.owner != p.idx: continue
		if s.t >= SCALE.hot:
			s.sp = min(s.get("max", SCALE.sp), s.sp + SCALE.acc * dt)
			s.turn = SCALE.turn

func _lone_pos(p) -> Vector2:
	return Vector2(p.x, p.y - 6.0) + Vector2.from_angle(p.kit.lone_a) * LONE.r

## 외로운 불꽃: 곁을 도는 불꽃에 닿은 적이 탄다
func _lone_touch(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.lone_tick -= dt
	if k.lone_tick > 0.0: return
	k.lone_tick += 0.2
	var q: Vector2 = _lone_pos(p)
	for e in g.foes:
		if not e.dead and q.distance_to(Vector2(e.x, e.y)) < 6.0 + e.r: g.hurt(e, LONE.touch * 0.2, p.idx, "main")

func _update_burn(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var lv: int = mini(p.up.ember, 2) - 1
	for eid in k.burn.keys():
		if not k.burn.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var b: Dictionary = k.burn[eid]
		b.t -= dt
		if b.e.dead or b.t <= 0.0:
			k.burn.erase(eid)
			continue
		b.tick -= dt
		if b.tick <= 0.0 and lv >= 0:
			b.tick += EMBER.tick
			g.hurt(b.e, EMBER.dps[lv] * EMBER.tick, p.idx, "main")
	# 2단계: 타오르던 적이 쓰러진 자리에서 불꽃이 터져 옮겨붙는다
	for pp in k.pops:
		var q := Vector2(pp.x, pp.y)
		_vfx(g, p, "ignap-blast", pp.x, pp.y, 0.0, 0.6)
		_sfx(g, "pop", 0.08, 0.5)
		for e in g.foes:
			if e.dead or q.distance_to(Vector2(e.x, e.y)) > EMBER.r + e.r: continue
			g.hurt(e, EMBER.dmg, p.idx, "main")
			_ignite(p, e)
	k.pops = []

# ══ 보조: 화염 숨결
## 숨결의 모양: [반지름, 반각, 피해 배율, 먼 곳 배율]
func _breath_shape(p) -> Array:
	var rng: float = BREATH.range * (DEEPB.range if p.up.deepbreath > 0 else 1.0)
	var half: float = BREATH.half * (DEEPB.half if p.up.deepbreath > 0 else 1.0)
	var mul := 1.0
	var farm := 1.0
	if p.up.blueflame > 0:
		rng *= BLUEF.range
		half *= BLUEF.half
		mul = BLUEF.dmg
		farm = BLUEF.far
	elif p.up.firesweep > 0:
		half *= SWEEP.half
		mul = SWEEP.dmg
	elif p.kit.hold_x > 0.0:
		var u: float = p.kit.hold_u
		rng *= 1.0 + HOLD.range * u
		half *= 1.0 - 0.45 * u
		mul = 1.0 + HOLD.dmg * u
		farm = 1.0 + HOLD.far * u
	return [rng, half, mul, farm]

func _mouth(p) -> Vector2:
	return Vector2(p.x, p.y - BREATH.mouth)

func _update_breath(g, p, dt: float, pride: bool) -> void:
	var k: Dictionary = p.kit
	var cyc: float = BREATH.cycle * (PRIDE.k if pride and p.up.pride >= 2 else 1.0)
	var on: float = (DEEPB.on if p.up.deepbreath >= 2 else BREATH.on) * cyc / BREATH.cycle
	if not p.firing:
		# 대시 중에는 숨을 멈춘다 (다시 들이쉬는 데서 시작)
		k.br_t = min(k.br_t, -BREATH.inhale)
		k.br_on = false
		k.hold_x = 0.0
		return
	k.br_t += dt
	if k.br_t >= cyc - BREATH.inhale: k.br_t -= cyc
	if p.up.igna_hold > 0 and _update_hold(p, dt, on): return
	# br_t: 음수(-inhale~0) 들이쉼, 0~on 뿜음, on~ 쉼
	var was: bool = k.br_on
	k.br_on = k.br_t >= 0.0 and k.br_t < on
	var sh: Array = _breath_shape(p)
	var m: Vector2 = _mouth(p)
	# 고개: 가장 가까운 적 쪽 (위에서 ±aim 까지). 휩쓸기면 그 둘레를 좌우로 크게 돈다
	var want: float = UP
	var e0 = g.nearest(m.x, m.y, sh[0] + 50.0)
	if e0: want = UP + clamp(angle_difference(UP, atan2(e0.y - m.y, e0.x - m.x)), -BREATH.aim, BREATH.aim)
	if p.up.firesweep > 0 and k.br_on: want += sin(k.br_t / on * TAU) * SWEEP.arc
	k.br_a = rotate_toward(k.br_a, want, (BREATH.turn * (2.2 if p.up.firesweep > 0 else 1.0)) * dt)
	# 숨결마다 효과음은 내지 않는다 (자주 나서 거슬린다는 사용자 피드백)
	if k.br_on and not was:
		k.br_tick = 0.0
	if not k.br_on: return
	k.br_tick -= dt
	if k.br_tick > 0.0: return
	k.br_tick += BREATH.tick
	_breath_hit(g, p, m, sh)

## 머금은 불: 저속 동안 머금고(true 를 돌려주면 이번에는 뿜지 않는다), 풀면 길게 뿜는다. br_t 를 맞춰 숨결 그림을 그대로 쓴다
func _update_hold(p, dt: float, on: float) -> bool:
	var k: Dictionary = p.kit
	if k.hold_x > 0.0:
		k.hold_x -= dt
		if k.hold_x <= 0.0:
			k.hold_x = 0.0
			k.br_t = on   # 다 뿜었다: 숨을 고르고 평소 숨결로
			return false
		k.br_t = (1.0 - k.hold_x / HOLD.on) * on * 0.999
		return false
	if p.focus_in:
		k.hold = minf(HOLD.t, k.hold + dt)
		k.br_t = minf(-0.001, -BREATH.inhale * (1.0 - k.hold / HOLD.t))
		k.br_on = false
		return true
	if k.hold >= HOLD.min:
		k.hold_u = k.hold / HOLD.t
		k.hold_x = HOLD.on
		k.br_t = 0.0
	k.hold = 0.0
	return false

## 숨결 한 번의 판정: 부채 안의 적에게 거리에 따라 피해 (가까울수록 셈). 녹아내림이면 취약·안쪽 탄 녹이기
func _breath_hit(g, p, m: Vector2, sh: Array) -> void:
	var k: Dictionary = p.kit
	var rng: float = sh[0]
	var half: float = sh[1]
	for e in g.foes:
		if e.dead: continue
		var v := Vector2(e.x, e.y) - m
		var d: float = v.length()
		if d > rng + e.r: continue
		var widen: float = asin(clamp(e.r / max(d, 1.0), 0.0, 1.0))
		if d > e.r and absf(angle_difference(k.br_a, v.angle())) > half + widen: continue
		if e.boss and g.boss_invuln(e): continue
		var q: float = clamp((max(d - e.r, 0.0) - BREATH.d0) / (rng - BREATH.d0), 0.0, 1.0)
		var dmg: float = lerp(BREATH.near, BREATH.far * sh[3], q) * sh[2]
		# 진화 업화: 타오르는 적은 더 뜨겁게, 숨결이 불씨를 붙인다
		if p.up.get("evo_igna", 0) > 0:
			if k.burn.has(e.id): dmg *= 1.0 + KARMA.k
			if p.up.ember > 0: _ignite(p, e)
		g.hurt(e, dmg, p.idx, "sub")
		if p.up.melt > 0: g.vuln(e, MELT.t, MELT.k)
	if p.up.melt >= 2:
		var ir: float = rng * MELT.inner
		for b in g.bul:
			if b.dead: continue
			var bv := Vector2(b.x, b.y) - m
			if bv.length() > ir + b.b.r or absf(angle_difference(k.br_a, bv.angle())) > half: continue
			if g.shots.size() < 300 and b.id % 3 == 0: _vfx(g, p, "ignap-scale-pop", b.x, b.y, 0.0, 0.6)
			g.block_bullet(b)

# ══ 대시: 날개 돌진
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.rush_hit = {}
	k.gk = 0.0
	k.dtrail = [p.dash_from]
	k.wing_t = 0.0
	_vfx(g, p, "ignap-scale-pop", p.dash_from.x, p.dash_from.y, 0.0, 1.6)
	_sfx(g, "dash", 0.1, 0.5)

func _dash_dir(p) -> Vector2:
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	return Vector2.UP if dir == Vector2.ZERO else dir

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	var pos: Vector2 = g.dash_at(p, kk)
	var prev: Vector2 = k.dtrail[k.dtrail.size() - 1] if not k.dtrail.is_empty() else pos
	k.dtrail.append(pos)
	# 잔상: 진행도마다 불빛 그림자
	if kk - k.gk >= 0.25 or kk >= 1.0:
		k.gk = kk
		k.ghosts.append({"x": pos.x, "y": pos.y, "t": 0.0, "fr": g.player_frame(p)})
	for e in g.foes:
		if e.dead or k.rush_hit.has(e.id): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, prev, pos).distance_to(q) < RUSH.r + e.r:
			k.rush_hit[e.id] = true
			g.hurt(e, RUSH.dmg, p.idx, "dash")
			_vfx(g, p, "ignap-scale-pop", e.x, e.y, 0.0, 1.3)
			g.shake = max(g.shake, 0.08)
			if p.up.igna_talon > 0: k.talon[e.id] = {"t": TALON.t, "e": e}
			if p.up.dread > 0:
				g.vuln(e, DREAD.t, DREAD.k)
				k.dread[e.id] = {"t": DREAD.t, "e": e}

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.blazetrail > 0 and k.dtrail.size() > 1:
		k.blaze.append({"pts": k.dtrail.duplicate(), "t": BLAZE.t})
	k.dtrail = []
	if p.up.dread >= 2:
		# 포효: 둘레의 적을 치고 탄을 지운다
		var q := Vector2(p.x, p.y)
		k.roar.append({"x": p.x, "y": p.y, "t": 0.0})
		for e in g.foes:
			if e.dead or q.distance_to(Vector2(e.x, e.y)) > DREAD.r + e.r: continue
			g.hurt(e, DREAD.dmg, p.idx, "dash")
		for b in g.bul:
			if not b.dead and q.distance_to(Vector2(b.x, b.y)) < DREAD.r + b.b.r: g.block_bullet(b)
		g.shake = max(g.shake, 0.12)
		_sfx(g, "boom", 0.1, 0.45)

func _update_dash_fx(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.wing_t += dt
	for gh in k.ghosts: gh.t += dt
	k.ghosts = k.ghosts.filter(func(gh): return gh.t < 0.4)
	for r in k.roar: r.t += dt
	k.roar = k.roar.filter(func(r): return r.t < 0.4)
	# 불타는 궤적: 길 위의 적에게 tick 마다 (적마다 한 번)
	for z in k.blaze: z.t -= dt
	k.blaze = k.blaze.filter(func(z): return z.t > 0.0)
	if k.blaze.is_empty(): return
	k.blaze_tick -= dt
	if k.blaze_tick > 0.0: return
	k.blaze_tick += BLAZE.tick
	for e in g.foes:
		if e.dead: continue
		var q := Vector2(e.x, e.y)
		var hit := false
		for z in k.blaze:
			var pts: Array = z.pts
			for i in range(1, pts.size()):
				if Geometry2D.get_closest_point_to_segment(q, pts[i - 1], pts[i]).distance_to(q) < BLAZE.w + e.r:
					hit = true
					break
			if hit: break
		if hit: g.hurt(e, BLAZE.dps * BLAZE.tick, p.idx, "dash")

# ══ 버스트: 용화
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	k.bn += 1
	var tgt = _strongest(g)
	var ry: float = clamp(tgt.y if tgt else 120.0, 50.0, 300.0)
	var dirx: float = 1.0 if k.bn % 2 == 1 else -1.0
	var passes: Array = [{"y": ry, "dir": dirx, "k": 1.0}]
	if p.up.returnflight > 0:
		var ry2: float = clamp(ry + (RETURN.dy if ry < 170.0 else -RETURN.dy), 50.0, 300.0)
		passes.append({"y": ry2, "dir": -dirx, "k": RETURN.k})
	var storm: bool = p.up.meteorstorm > 0
	var n: int = int(round(DRAGON.meteor * p.mods.bdur * (STORM.n if storm else 1.0)))
	k.dr = {"t": 0.0, "passes": passes, "pi": 0, "x": -999.0, "fly": false, "hit": {}, "fires": [], "end": false,
		"m_left": n, "m_n": n, "m_cd": 0.0, "m_on": false, "meteors": [], "seed": k.bn * 7, "out": 0.0}
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = max(g.shake, 0.15)
	_sfx(g, "powerup", 0.1, 0.9)
	_vfx(g, p, "ignap-wings", p.x, p.y - 4.0, 0.0, 1.0)
	if p.up.pride > 0: k.pride_t = PRIDE.t * p.mods.bdur + DRAGON.wind

func _strongest(g):
	var best = null
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > C.H: continue
		if e.boss and g.boss_invuln(e): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

## 운석이 겨눌 적: 적장부터 체력 순 (양쪽이 같은 규칙으로 고른다. 화면 위쪽 절반 안의 적만)
func _meteor_targets(g) -> Array:
	var list: Array = []
	for e in g.foes:
		if e.dead or e.y < 10.0 or e.y > C.H * 0.75 or e.x < 0.0 or e.x > C.W: continue
		if e.boss and g.boss_invuln(e): continue
		list.append(e)
	list.sort_custom(func(a, b): return (a.boss and not b.boss) or (a.boss == b.boss and a.hp > b.hp))
	return list

func _update_dragon(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var dr: Dictionary = k.dr
	if dr.is_empty(): return
	dr.t += dt
	for f in dr.fires: f.t += dt
	dr.fires = dr.fires.filter(func(f): return f.t < DRAGON.fire_t)
	# ── 화룡의 그림자가 줄을 가로지른다
	if not dr.fly and not dr.end and dr.t >= DRAGON.wind:
		dr.fly = true
		var ps: Dictionary = dr.passes[dr.pi]
		dr.x = -96.0 if ps.dir > 0.0 else C.W + 96.0
		dr.hit = {}
		g.shake = max(g.shake, 0.3)
		_sfx(g, "boom", 0.1, 0.9)
		_sfx(g, "dash", 0.05, 1.0)
	if dr.fly:
		var ps: Dictionary = dr.passes[dr.pi]
		var x0: float = dr.x
		dr.x += ps.dir * DRAGON.sp * dt
		_dragon_sweep(g, p, x0, dr.x, ps.y, ps.k, dr.hit)
		# 지나간 줄에 불길이 남는다 (보기용)
		if dr.x > -10.0 and dr.x < C.W + 10.0: dr.fires.append({"x": dr.x - ps.dir * 40.0, "w": absf(dr.x - x0), "y": ps.y, "t": 0.0, "s": int(dr.x)})
		if (ps.dir > 0.0 and dr.x > C.W + 96.0) or (ps.dir < 0.0 and dr.x < -96.0):
			dr.fly = false
			dr.m_on = true
			dr.pi += 1
			if dr.pi >= dr.passes.size(): dr.end = true
			else: dr.t = DRAGON.wind - 0.12   # 몸을 돌려 곧 다시
	# ── 붉은 하늘에서 운석
	if dr.m_on:
		var storm: bool = p.up.meteorstorm > 0
		dr.m_cd -= dt
		while dr.m_left > 0 and dr.m_cd <= 0.0:
			dr.m_cd += DRAGON.iv * (STORM.iv if storm else 1.0)
			var i: int = dr.m_n - dr.m_left
			dr.m_left -= 1
			var ts: Array = _meteor_targets(g)
			var tx: float
			var ty: float
			if ts.is_empty():
				tx = fposmod(i * 83.0 + dr.seed * 29.0, C.W - 60.0) + 30.0
				ty = 70.0 + fposmod(i * 47.0, 140.0)
			else:
				var e = ts[i % ts.size()]
				var jit: float = 0.0 if e.boss else 1.0
				tx = e.x + sin(i * 2.3) * 6.0 * jit
				ty = e.y + cos(i * 1.7) * 4.0 * jit
			dr.meteors.append({"x": tx, "y": ty, "t": 0.0, "side": -1.0 if i % 2 == 0 else 1.0, "done": false})
	for m in dr.meteors:
		m.t += dt
		if not m.done and m.t >= DRAGON.warn + DRAGON.fall:
			m.done = true
			_meteor_land(g, p, m)
	dr.meteors = dr.meteors.filter(func(m): return m.t < DRAGON.warn + DRAGON.fall + 0.05)
	# 다 끝나면 붉은 하늘이 out 초 동안 걷힌다
	if dr.end and dr.m_left <= 0 and dr.meteors.is_empty() and dr.fires.is_empty():
		dr.out += dt
		if dr.out >= 0.4: k.dr = {}

## 그림자가 x0 → x1 을 지나며 줄(y) 위아래 band 안의 적을 한 번씩 태우고 탄을 지운다
func _dragon_sweep(g, p, x0: float, x1: float, y: float, mul: float, hit: Dictionary) -> void:
	var lo: float = min(x0, x1) - 30.0
	var hi: float = max(x0, x1) + 30.0
	for e in g.foes:
		if e.dead or hit.has(e.id): continue
		if e.x < lo or e.x > hi or absf(e.y - y) > DRAGON.band + e.r: continue
		if e.boss and g.boss_invuln(e): continue
		hit[e.id] = true
		g.hurt(e, DRAGON.dmg * mul, p.idx, "burst")
		_vfx(g, p, "ignap-blast", e.x, e.y, 0.0, 1.0 if e.boss else 0.7)
		g.shake = max(g.shake, 0.35 if e.boss else 0.15)
		_sfx(g, "boom", 0.1, 0.8 if e.boss else 0.4)
	for b in g.bul:
		if b.dead or b.x < lo or b.x > hi: continue
		if absf(b.y - y) < DRAGON.clear + b.b.r: g.block_bullet(b)

func _meteor_land(g, p, m: Dictionary) -> void:
	var storm: bool = p.up.meteorstorm > 0
	var r: float = DRAGON.mr * (STORM.mr if storm else 1.0)
	var dmg: float = DRAGON.mdmg * (STORM.k if storm else 1.0)
	var q := Vector2(m.x, m.y)
	for e in g.foes:
		if e.dead or q.distance_to(Vector2(e.x, e.y)) > r + e.r: continue
		if e.boss and g.boss_invuln(e): continue
		g.hurt(e, dmg, p.idx, "burst")
	for b in g.bul:
		if not b.dead and q.distance_to(Vector2(b.x, b.y)) < DRAGON.mclear + b.b.r: g.block_bullet(b)
	_vfx(g, p, "ignap-blast", m.x, m.y, 0.0, 0.85 if storm else 1.0)
	g.shake = max(g.shake, 0.14)
	_sfx(g, "boom", 0.06, 0.5)

## 운석이 떨어지는 길: 떨어질 자리 위 비스듬히 (side 쪽 위에서)
func _meteor_at(m: Dictionary) -> Array:
	var u: float = clamp((m.t - DRAGON.warn) / DRAGON.fall, 0.0, 1.0)
	var from := Vector2(m.x + m.side * 70.0, m.y - 170.0)
	var to := Vector2(m.x, m.y)
	return [from.lerp(to, u * u), (to - from).angle(), u]

# ══ 그리기
## 적 아래: 붉게 물드는 하늘, 화룡의 그림자와 그 불길, 불타는 궤적
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	_draw_blaze(c, g, p)
	var dr: Dictionary = k.dr
	if dr.is_empty(): return
	var fxs: Dictionary = p.fx
	var t: float = dr.t
	# 붉은 하늘: 바람 동안 짙어지고 운석이 다 떨어지면 걷힌다
	var a: float = clamp(t / 0.4, 0.0, 1.0)
	a *= 1.0 - dr.out / 0.4
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), D.tc(Color(0.35, 0.02, 0.0, 0.22 * a)))
	# 하늘 위쪽의 붉은 노을 띠 (운석이 떨어지는 하늘)
	for i in 6:
		var y: float = i * 14.0
		c.draw_rect(Rect2(-8, y - 8, C.W + 16, 14), D.tc(Color(0.9, 0.18 + i * 0.03, 0.02, DRAGON.sky * 0.18 * a * (1.0 - i / 6.0))))
	# 그림자가 지나간 줄: 위아래로 흐려지는 불빛 안개 + 너울대는 불꽃 혀
	for f in dr.fires:
		var u: float = f.t / DRAGON.fire_t
		var hz: float = 0.32 * (1.0 - u) * (1.0 - u)
		var y0: float = f.y - DRAGON.band
		var y1: float = f.y + DRAGON.band
		var x0: float = f.x - f.w * 0.5
		var x1: float = f.x + f.w * 0.5
		var clear := Color(1.0, 0.35, 0.08, 0.0)
		var mid := Color(1.0, 0.42, 0.1, hz)
		c.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, f.y), Vector2(x0, f.y)]), PackedColorArray([clear, clear, mid, mid]))
		c.draw_polygon(PackedVector2Array([Vector2(x0, f.y), Vector2(x1, f.y), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([mid, mid, clear, clear]))
	for f in dr.fires:
		if f.s % 2: continue
		var u: float = f.t / DRAGON.fire_t
		var fl: float = 0.6 + 0.4 * sin(g.time * 20.0 + f.s)
		var h: float = (10.0 + 6.0 * sin(f.s * 1.7)) * (1.0 - u) * fl
		var q := Vector2(f.x + sin(f.s * 2.1) * 4.0, f.y + sin(f.s * 0.77) * DRAGON.band * 0.7)
		D.streak(c, q, q + Vector2(sin(g.time * 9.0 + f.s) * 1.5, -h), FIRE, 0.7 * (1.0 - u), 3.5)
		D.streak(c, q, q + Vector2(0, -h * 0.6), HOT, 0.8 * (1.0 - u), 1.5)
	# 화룡의 그림자
	if dr.fly:
		var ps: Dictionary = dr.passes[dr.pi]
		var dsh: Dictionary = fxs["ignap-dragon"]
		var rot: float = 0.0 if ps.dir > 0.0 else PI
		var bob: float = sin(g.time * 6.0) * 3.0
		# 줄을 따라 번지는 포효의 불길: 그림자 머리 앞뒤로 화면을 가로지르는 띠
		var hx: float = dr.x + ps.dir * 70.0
		var bx0: float = clamp(min(hx, dr.x - ps.dir * 200.0), -10.0, C.W + 10.0)
		var bx1: float = clamp(max(hx, dr.x - ps.dir * 200.0), -10.0, C.W + 10.0)
		if bx1 > bx0:
			# 가운데가 밝고 위아래로 옅어지는 빛 번짐
			D.halo(g, Vector2(bx0, ps.y), 0.0, bx1 - bx0, DRAGON.band * 2.6, Color(1.0, 0.32, 0.05), 0.4)
		D.fx_rot(c, dsh, D.loop_frame(g, dsh), rot, dr.x, ps.y + bob, Color(1, 1, 1, 0.92), DRAGON.sc)
		# 입에서 뿜는 포효의 불길 (앞쪽으로)
		var bsh: Dictionary = fxs["ignap-breath"]
		D.fx_rot(c, bsh, D.loop_frame(g, bsh), rot, dr.x + ps.dir * 92.0 * DRAGON.sc, ps.y + bob, Color(1, 1, 1, 0.9), 0.75)

func _draw_blaze(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for z in k.blaze:
		var pts: Array = z.pts
		var u: float = clamp(z.t / 0.4, 0.0, 1.0)
		# 그을린 길: 빛결이 흐르는 불길
		D.trail(c, g, pts, BLAZE.w * 1.3, BLAZE.w * 1.3, 0.5 * u, 0.5 * u, [RUBY, FIRE, RUBY], 0.25)
		# 길 위에 너울대는 불꽃 혀
		for i in range(0, pts.size()):
			var q: Vector2 = pts[i]
			var fl: float = 0.5 + 0.5 * sin(g.time * 18.0 + i * 1.9)
			D.streak(c, q + Vector2(sin(i * 2.7) * 3.0, 2.0), q + Vector2(sin(i * 2.7) * 3.0, -5.0 - 6.0 * fl), HOT if i % 2 else FIRE, 0.8 * u, 2.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	_draw_ghosts(c, g, p)
	# 타오름: 불붙은 적 둘레에 너울대는 불꽃
	for eid in k.burn:
		var b: Dictionary = k.burn[eid]
		var e = b.e
		if e.dead: continue
		var fa: float = clamp(b.t / 0.3, 0.0, 1.0)
		for i in 3:
			var ox: float = (i - 1) * e.r * 0.6
			var fl: float = 0.5 + 0.5 * sin(g.time * 17.0 + i * 2.1 + eid)
			var base := Vector2(e.x + ox, e.y + e.r * 0.3)
			D.streak(c, base, base + Vector2(sin(g.time * 9.0 + i) * 1.5, -6.0 - 5.0 * fl), FIRE if i != 1 else HOT, 0.75 * fa, 2.0)
	# 용의 위압: 겁에 질린 적 머리 위 붉은 세로 동공
	for eid in k.dread:
		var dr: Dictionary = k.dread[eid]
		var e2 = dr.e
		if e2.dead: continue
		var fa2: float = clamp(dr.t / 0.4, 0.0, 1.0)
		var top := Vector2(e2.x, e2.y - e2.r - 7.0)
		c.draw_colored_polygon(PackedVector2Array([top + Vector2(-4, 0), top + Vector2(0, -2.5), top + Vector2(4, 0), top + Vector2(0, 2.5)]), D.tc(Color(GOLD, 0.85 * fa2)))
		c.draw_line(top + Vector2(0, -2), top + Vector2(0, 2), D.tc(Color(0.1, 0, 0, fa2)), 1.0)
		D.ring(c, Vector2(e2.x, e2.y), e2.r + 3.0, RUBY, 0.35 * fa2, 0.0, TAU, 1.0)
	# 발톱 자국: 꿰뚫린 적 몸에 비스듬한 붉은 세 줄
	for eid in k.talon:
		var tl: Dictionary = k.talon[eid]
		if tl.e.dead: continue
		var ta: float = clamp(tl.t / 0.5, 0.0, 1.0)
		var tr2: float = minf(tl.e.r, 16.0)
		for i in 3:
			var tc := Vector2(tl.e.x + (i - 1) * tr2 * 0.5, tl.e.y)
			D.streak(c, tc + Vector2(tr2 * 0.35, -tr2 * 0.8), tc + Vector2(-tr2 * 0.35, tr2 * 0.8), RUBY if i != 1 else HOT, 0.85 * ta, 1.6)
	# 외로운 불꽃: 곁을 도는 불꽃과 지나온 호
	if p.up.loneflame > 0:
		var ctr := Vector2(p.x, p.y - 6.0)
		var la: float = k.lone_a
		D.ring(c, ctr, LONE.r, FIRE, 0.5, la - 1.3, la - 0.05, 2.0)
		D.ring(c, ctr, LONE.r, HOT, 0.75, la - 0.45, la, 1.2)
		var q: Vector2 = _lone_pos(p)
		var fl: float = 0.5 + 0.5 * sin(g.time * 23.0)
		c.draw_circle(q, 3.8 + fl, D.tc(Color(1.0, 0.48, 0.18, 0.85)))
		c.draw_circle(q, 2.2, D.tc(Color(1.0, 0.88, 0.5)))
		D.dot(c, Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 0.9), 0.8)
	_draw_breath(c, g, p)
	# 돌진의 날개: 펼쳐지는 불꽃 날개가 기체를 따라간다
	var wsh: Dictionary = fxs["ignap-wings"]
	if k.wing_t * wsh.fps < wsh.n:
		D.fx_frame(c, wsh, int(k.wing_t * wsh.fps), p.x, p.y + 2.0, 0.55)
	# 포효 (용의 위압 2단계): 퍼지는 불꽃 고리
	for r in k.roar:
		var u: float = r.t / 0.4
		D.ring(c, Vector2(r.x, r.y), DREAD.r * (0.3 + 0.7 * sqrt(u)), FIRE, 1.0 - u, 0.0, TAU, 2.5)
		D.ring(c, Vector2(r.x, r.y), DREAD.r * (0.2 + 0.6 * sqrt(u)), HOT, 0.6 * (1.0 - u), 0.0, TAU, 1.2)
	_draw_meteors(c, g, p)

## 화염 숨결: 들이쉴 때 입가로 불티가 모이고, 뿜을 때 부채꼴 불길이 고개 쪽으로
func _draw_breath(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if not p.firing: return
	var m: Vector2 = _mouth(p)
	var sh: Array = _breath_shape(p)
	var cyc: float = BREATH.cycle * (PRIDE.k if k.pride_t > 0.0 and p.up.pride >= 2 else 1.0)
	var on: float = (DEEPB.on if p.up.deepbreath >= 2 else BREATH.on) * cyc / BREATH.cycle
	var bt: float = k.br_t
	var blue: bool = p.up.blueflame > 0
	var col: Color = BLUE if blue else FIRE
	if bt < 0.0:
		# 들이쉼: 불티가 입가로 빨려 든다 (예고)
		var u: float = clamp(1.0 + bt / BREATH.inhale, 0.0, 1.0)
		for i in 6:
			var an: float = k.br_a + (i - 2.5) * 0.35
			var d: float = (1.0 - u) * 22.0 + 3.0
			var q: Vector2 = m + Vector2.from_angle(an) * d
			D.streak(c, q + Vector2.from_angle(an) * 4.0, q, col, 0.4 + 0.6 * u, 1.0)
		D.dot(c, Rect2(m - Vector2(1, 1), Vector2(2, 2)), HOT if not blue else Color.WHITE, 0.6 * u)
		return
	if bt >= on: return
	# 뿜음: 켜질 때 부채가 자라고 꺼질 때 줄어든다
	var grow: float = clamp(bt / 0.08, 0.0, 1.0)
	var fade: float = clamp((on - bt) / 0.1, 0.0, 1.0)
	var bsh: Dictionary = p.fx["ignap-breath-blue" if blue else "ignap-breath"]
	var len_px: float = 122.0 if blue else 118.0
	var sc: float = sh[0] / len_px * (0.45 + 0.55 * grow)
	D.fx_rot(c, bsh, D.loop_frame(g, bsh), k.br_a, m.x, m.y, Color(1, 1, 1, 0.92 * fade), sc)
	# 녹아내림 2단계: 탄을 녹이는 안쪽 경계 (흐린 호)
	if p.up.melt >= 2:
		D.ring(c, m, sh[0] * MELT.inner, HOT, 0.3 * fade, k.br_a - sh[1], k.br_a + sh[1], 1.0)

func _draw_meteors(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var dr: Dictionary = k.dr
	if dr.is_empty(): return
	var fxs: Dictionary = p.fx
	var storm: bool = p.up.meteorstorm > 0
	var r: float = DRAGON.mr * (STORM.mr if storm else 1.0)
	for m in dr.meteors:
		var w: float = clamp(m.t / DRAGON.warn, 0.0, 1.0)
		var q := Vector2(m.x, m.y)
		# 떨어질 자리: 불빛이 모이며 고리가 조여 든다
		var lit: float = 0.35 + 0.65 * w
		D.ring(c, q, r * (1.6 - 0.6 * w), RUBY, 0.5 * lit, 0.0, TAU, 1.0)
		D.ring(c, q, r * 0.35 * w + 2.0, HOT, lit, 0.0, TAU, 1.0)
		if m.t >= DRAGON.warn and not m.done:
			var at: Array = _meteor_at(m)
			D.fx_rot(c, fxs["ignap-meteor"], D.loop_frame(g, fxs["ignap-meteor"], int(m.x)), at[1], at[0].x, at[0].y, Color.WHITE, 0.9 if storm else 1.05)

## 돌진 잔상: 이그나의 흰 실루엣을 불빛으로 (갓 생긴 것일수록 밝다), 돌진 중 날개 꼬리의 불길
static var _white := {}
func _draw_ghosts(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var sheet: Dictionary = g.A.chars[p.look].sheet
	if not k.ghosts.is_empty() and sheet.tex != null:
		if not _white.has(sheet.tex): _white[sheet.tex] = AS.whiten(sheet.tex)
		var wt: Texture2D = _white[sheet.tex]
		for gh in k.ghosts:
			var u: float = gh.t / 0.4
			var a: float = pow(1.0 - u, 1.6)
			var col: Color = HOT.lerp(RUBY, u)
			var src: Rect2 = g.A.char_src(sheet, gh.fr)
			var dst: Rect2 = g.A.char_dst(sheet, gh.x, gh.y)
			c.draw_texture_rect_region(wt, dst, src, D.tc(Color(col, a * 0.45)))
			D.glow.append([wt, src, dst, Transform2D(0.0, D.off), D.tc(Color(col.r * a * 0.5, col.g * a * 0.5, col.b * a * 0.5))])
	if p.dash_t > 0.0:
		var pts: Array = k.dtrail
		D.trail(c, g, pts, 2.0, 13.0, 0.0, 0.95, [RUBY, FIRE, HOT], 0.8)
