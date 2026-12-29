# 실바 — 세계수의 정령 (보스였던 캐릭터). 세계수의 숲의 원래 보스. 늙지 않는 드라이어드, 온화하다.
# 키트: 따라가는 꽃씨(머리의 꽃에서 좌우 번갈아 흩날렸다가 적을 쫓는다) / 덩굴 포탑(허리에서 뻗은 덩굴 끝의 꽃봉오리가
#       스스로 적을 노려 가시 씨를 쏘고, 때때로 덩굴을 채찍처럼 뻗어 적을 묶는다. 보스는 묶이지 않고 느려진다) /
#       도약(꽃잎을 흩날리며 뛰어올라, 내려앉은 자리에 꽃이 피며 둘레 적에게 피해) /
#       버스트 '세계수 개화'(등 뒤로 세계수가 자라 화면 위를 덮고, 개화의 물결이 화면으로 퍼지며 꽃을 피운다. 물결이 지나간
#       적 탄은 꽃잎이 되어 사라지고 적은 덩굴에 묶인다. 우듬지에서 꽃잎이 쏟아지고, 끝에 만개(화면의 적 피해, 탄을 꽃잎으로)).
# 보스 때의 기술을 살렸다: 금빛 꽃잎 조준·포자·덩굴 벽·사계·민들레 홀씨(겹)·나이테 고리(겹) → 강화.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/silvap-*.js → assets/fx/.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·묶음·느림·취약은 g.hurt·g.stun·g.slow·g.vuln 이 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const PINK := Color("ff8ac0")
const PALE := Color("ffd0e6")
const DEEP := Color("c04a80")
const LEAF := Color("5aa83a")
const LIME := Color("a8e070")
const MOSS := Color("2f6e22")
const AMBER := Color("ffb040")
const GOLDP := Color("ffe8a0")
const BARK := Color("5a3a1e")

var id := "silva"
var name := "실바"
var title := "세계수의 정령"
var asset := "silva"           # assets/characters/silva-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/silva-portrait-*)
var color := Color("6fc46a")
var unlock := true
var unlock_boss := "silva"     # 보스 실바를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "silva"         # 혼자 할 때 보스 실바가 나오지 않는다 (숲에는 다른 구역 보스가 나온다)
var burst_name := "세계수 개화"
# 대화 표정: 보스 초상화는 base·smile·sad 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
# (웃음·장난·뿌듯함 → smile, 슬픔·눈물·걱정·아픔 → sad, 진지·놀람·화 → base. 실바는 화를 내도 얼굴이 차분하다)
var face_alias := {"laugh": "smile", "grin": "smile", "smug": "smile", "smirk": "smile", "soft": "smile", "flustered": "smile",
	"cry": "sad", "teary": "sad", "damaged": "sad", "pout": "sad",
	"serious": "base", "surprised": "base", "shock": "base", "resolute": "base", "angry": "base"}
# 대시: 꽃잎을 흩날리며 뛰어오르는 도약 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "leap"}

# ── 기본: 꽃씨. gap 초마다 머리의 꽃(좌우 번갈아)에서 하나. sp0 으로 바깥으로 흩날리다 hot 초 뒤 acc 로 sp 까지, turn0 → turn 으로 쫓는다.
#    kick 바깥으로 벌어지는 각(저속 focus) (임시값)
const SEED := {"gap": 0.115, "dmg": 4.6, "sp0": 170.0, "sp": 380.0, "acc": 1100.0, "turn0": 1.8, "turn": 6.0, "hot": 0.12,
	"kick": 0.5, "focus": 0.12, "range": 330.0, "life": 2.2}
# ── 보조: 덩굴 포탑. 쏘는 동안 every 초마다 하나씩 돋는다(곁에 max 까지, 하나 life 초). 포탑은 gap 초마다 가장 가까운 적(range)에게 가시 씨.
#    가시 피해는 날아간 시간 flat 초까지 near, slow 초에 far (가까울수록 셈).
#    lash_every 초마다(포탑마다) lash_r 안의 적에게 덩굴 채찍(lash_t 초에 닿음): bind_dmg 피해 + bind 초 묶음(보스는 boss_k 느림), 묶인 동안 초당 bind_dps
const VINE := {"every": 1.6, "first": 0.25, "life": 7.0, "max": 2, "follow": 6.0, "gap": 0.5, "sp": 290.0, "turn": 3.2, "range": 320.0,
	"near": 5.8, "far": 5.2, "flat": 0.15, "slow": 0.7, "lash_every": 2.6, "lash_r": 320.0, "lash_t": 0.14, "bind": 1.4,
	"bind_dmg": 5.0, "bind_dps": 4.0, "boss_k": 0.15}
# 덩굴 포탑의 자리 (실바 기준). 줄기는 허리(ROOT)에서 뻗는다
const SLOTS := [Vector2(-24, -8), Vector2(24, -8), Vector2(0, -40), Vector2(-42, 8), Vector2(42, 8)]
const ROOT := Vector2(0, 6)
# ── 대시: 내려앉는 자리에 꽃이 핀다. 반지름 r 안 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const LAND := {"r": 28.0, "dmg": 30.0}
# ── 버스트 세계수 개화 (임시값)
#   grow 초 동안 세계수가 자란다 → 개화의 물결이 실바에게서 wave 초 동안 R 까지 퍼진다(물결이 지나간 적 탄은 꽃잎이 되어 사라지고,
#   적은 wave_dmg 피해와 bind 초 묶음). 그 뒤 hold 초(버스트 지속 배율) 동안 우듬지에서 꽃잎 rain 장(하나 rain_dmg)이 쏟아지고,
#   실바 둘레 ward 안의 탄은 꽃잎이 된다. 끝에 fin_t 초 동안 만개: 화면의 적 모두 fin, 탄 모두 꽃잎.
const WT := {"grow": 0.55, "wave": 0.9, "R": 600.0, "wave_dmg": 90.0, "bind": 2.0, "hold": 2.2, "rain": 20, "rain_dmg": 7.0, "ward": 40.0,
	"fin_t": 0.55, "fin": 190.0, "crown_y": 96.0}

# ── 고유 강화 수치 (임시값)
const PUFF := {"k": 0.65, "n": 3, "dmg": 1.0, "sp": 170.0, "free": 0.25}                         # 민들레 홀씨
const GOLD := {"gap": 0.4, "dmg": 19.0, "pen": 2, "sp": 300.0, "turn": 3.0}      # 황금 꽃잎
const SPORE := {"need": [12, 12], "dmg": [12.0, 14.0], "r": 20.0, "keep": 3.0, "swell": 0.35, "bind": 0.8}   # 포자 씨앗
const THORN := {"dmg": 1.2, "pen": 1, "bind_k": 1.5, "vuln": 0.08}               # 가시 덩굴
const WALL := {"w": 4.0, "hp": 6, "regrow": 2.0, "dps": 20.0, "head": 34.0}       # 덩굴 장막
const TRAP := {"gap": 1.0, "r": 320.0, "dmg": 11.0, "bind": 0.8, "reach": 0.16, "far_gap": 1.3}  # 식충 꽃 (r 밖의 적에게는 가시를 far_gap 배 간격으로)
const SPRAWL := {"n": 1, "every": 0.7, "life": 2.0}                               # 번식
const SEASON := {"k": 1.3}                                                         # 사계의 순환 (꽃잎 비 대신, 합친 피해가 k 배)
const RING := {"gap": 0.5, "R": 90.0, "t": 0.5, "dmg": 16.0}                     # 나이테
const BLESS := {"t": 8.0, "k": 0.75, "more": 2}                                   # 만개의 축복
const PATH := {"n": 3, "delay": 0.4, "r": 20.0, "dmg": 16.0}                      # 꽃길
const DANCE := {"r_k": 1.4, "cd": 0.8}                                            # 꽃잎 춤
const MYC := {"t": 2.0, "r": 26.0, "dps": 12.0, "bind": 0.4, "max": 6}            # 진화 균사밭: 포자가 터진 자리에 남는 덩굴밭 (임시값)
# ── 상점 카드 (extras, 임시값)
# 겨우살이: 덩굴 포탑 대신, r 안에 든 적에게 옮겨붙어 t 초(가까이 있으면 다시 채움) 동안 초당 dps. 붙는 순간 덩굴로 묶는다.
#    (덩굴 포탑 수 + more) 명까지, 붙은 적이 쓰러지면 jump 안의 다른 적에게 남은 시간째 옮겨 간다. gap 초에 한 명씩 붙는다
const MISTLE := {"r": 150.0, "t": 10.0, "dps": 30.0, "more": 1, "jump": 100.0, "gap": 0.25}
# 꽃방석: 내려앉은 자리에 t 초 남는다(하나만). 그 위(r)에 서 있는 동안 기본 공격 간격 rate 배
const BED := {"t": 5.0, "r": 24.0, "rate": 0.8}

var stats := {"speed": 155.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"다들 다친 데는 없지요? 그럼 됐어요. 숲에 들러 쉬었다 가요.\"", "lose": "\"……괜찮아요. 씨앗은 땅에 떨어져야 다시 싹이 튼답니다.\""}
var info := {
	"world": "세계수의 숲 하늘",
	"intro": "세계수를 돌보는 정원사이자 신의 피를 이은 정령. 누구에게나 다정하지만 지나치게 감싸고, 떠나는 이를 배웅하는 일은 아직 서툴다. 숲을 덩굴로 가둔 것이 틀렸음을 알고, 세계를 돌아보며 균열을 막으려고 처음으로 떠나는 쪽이 되었다.",
	"trait": "꽃씨가 흩날렸다가 적을 쫓는다. 덩굴 포탑이 스스로 적을 노리고, 때때로 덩굴을 뻗어 적을 묶는다.",
	"skills": [
		["기본 공격", "꽃씨. 머리의 꽃에서 좌우 번갈아 흩날렸다가 적을 쫓아간다."],
		["보조", "덩굴 포탑. 허리에서 뻗은 덩굴 끝의 꽃봉오리가 곁에 돋아, 스스로 가까운 적을 노려 가시 씨를 쏜다(가까울수록 셈). 때때로 덩굴을 채찍처럼 뻗어 적을 묶는다(보스는 느려진다)."],
		["버스트", "세계수 개화. 등 뒤로 세계수가 자라 하늘을 덮고, 개화의 물결이 화면 가득 꽃을 피운다. 물결이 지나간 적 탄은 꽃잎이 되어 사라지고 적은 덩굴에 묶인다. 우듬지에서 꽃잎이 쏟아지고, 끝에 만개하며 화면의 적을 친다."],
		["대시", "도약. 꽃잎을 흩날리며 뛰어올라, 내려앉은 자리에 꽃이 피며 둘레 적에게 피해를 준다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "dandelion", "branch": "기본 · 변형", "name": "민들레 홀씨", "max": 1, "cat": "atk", "excl": ["goldpetal"],
			"desc": func(_lv): return "꽃씨 대신 민들레 솜털 공(피해 %d%%). 맞으면 홀씨 %d개로 흩어졌다가 다시 적을 쫓는다(피해 %.1f)." % [roundi(PUFF.k * 100.0), PUFF.n, PUFF.dmg]},
		{"id": "goldpetal", "branch": "기본 · 변형", "name": "황금 꽃잎", "max": 1, "cat": "atk", "excl": ["dandelion"],
			"desc": func(_lv): return "%.1f초마다 큰 금빛 꽃잎 하나(피해 %d, 적 %d명 꿰뚫음)가 나풀거리며 적을 쫓는다." % [GOLD.gap, GOLD.dmg, GOLD.pen + 1]},
		{"id": "spore", "branch": "기본", "name": "포자 씨앗", "max": 2, "cat": "atk",
			"desc": func(lv): return ("꽃씨가 맞힌 적에 포자가 쌓인다. %d겹이 되면 부풀었다 터진다(반지름 %d, 피해 %d)." % [SPORE.need[0], SPORE.r, SPORE.dmg[0]]) if lv == 1 \
				else "터질 때 피해 %d, 둘레 적을 %.1f초 묶는다(보스는 느려짐)." % [SPORE.dmg[1], SPORE.bind]},
		{"id": "thornvine", "branch": "보조", "name": "가시 덩굴", "max": 2, "cat": "atk",
			"desc": func(lv): return "가시 피해 +%d%%, 가시가 적 %d명을 더 꿰뚫는다." % [roundi((THORN.dmg - 1.0) * 100.0), THORN.pen] if lv == 1 \
				else "덩굴에 묶는 시간이 %.1f배, 묶인 적은 받는 피해 +%d%%." % [THORN.bind_k, roundi(THORN.vuln * 100.0)]},
		{"id": "vinewall", "branch": "보조 · 변형", "name": "덩굴 장막", "max": 1, "cat": "atk", "excl": ["flytrap", "silva_mistle"],
			"desc": func(_lv): return "덩굴 포탑끼리 실바의 머리 위로 덩굴을 이어 장막을 친다. 닿은 적 탄을 막고(%d개 막으면 %d초 동안 다시 자람), 닿은 적에게 초당 %d." % [WALL.hp, WALL.regrow, WALL.dps]},
		{"id": "flytrap", "branch": "보조 · 변형", "name": "식충 꽃", "max": 1, "cat": "atk", "excl": ["vinewall", "silva_mistle"],
			"desc": func(_lv): return "덩굴 포탑이 식충 꽃이 된다. 가시 대신 %.1f초마다 덩굴을 길게 뻗어 적을 문다(피해 %d, 언제나 묶음)." % [TRAP.gap, TRAP.dmg]},
		{"id": "sprawl", "branch": "보조", "name": "번식", "max": 2, "cat": "atk",
			"desc": func(lv): return "덩굴 포탑을 %d개 더 둘 수 있다." % SPRAWL.n if lv == 1 \
				else "덩굴 포탑이 %d%% 더 빨리 돋고, %d초 더 오래 간다." % [roundi((1.0 / SPRAWL.every - 1.0) * 100.0), SPRAWL.life]},
		{"id": "seasons", "branch": "버스트 · 변형", "name": "사계의 순환", "max": 1, "cat": "atk", "excl": ["treering"],
			"desc": func(_lv): return "꽃잎 비 대신 우듬지의 계절이 돈다: 봄 꽃잎(쫓음), 여름 잎비(빠름), 가을 단풍(크고 꿰뚫음), 겨울 서리(맞은 적 느려짐). 합친 피해 %d%%." % roundi(SEASON.k * 100.0)},
		{"id": "treering", "branch": "버스트 · 변형", "name": "나이테", "max": 1, "cat": "atk", "excl": ["seasons"],
			"desc": func(_lv): return "꽃잎이 쏟아지는 동안 %.1f초마다 실바에게서 나이테 고리가 퍼진다(반지름 %d, 닿은 적 피해 %d, 닿은 탄은 꽃잎이 된다)." % [RING.gap, RING.R, RING.dmg]},
		{"id": "blessing", "branch": "버스트", "name": "만개의 축복", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 꽃씨를 %d%% 더 자주 쏜다." % [BLESS.t, roundi((1.0 / BLESS.k - 1.0) * 100.0)] if lv == 1 \
				else "그동안 덩굴 포탑이 %d개 더 곧바로 피어난다." % BLESS.more},
		{"id": "flowerpath", "branch": "대시 · 변형", "name": "꽃길", "max": 1, "cat": "atk",
			"desc": func(_lv): return "도약한 길에 꽃 %d송이가 피었다가 %.1f초 뒤 터진다(반지름 %d, 피해 %d, 닿은 탄 지움)." % [PATH.n, PATH.delay, PATH.r, PATH.dmg]},
		{"id": "petaldance", "branch": "대시", "name": "꽃잎 춤", "max": 2, "cat": "atk",
			"desc": func(lv): return "내려앉는 꽃이 %.1f배 커지고, 그 안의 적 탄을 꽃잎으로 바꾼다(지우고 피한 것으로 센다)." % DANCE.r_k if lv == 1 \
				else "대시 대기 -%d%%." % roundi((1.0 - DANCE.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= DANCE.cd},
		# 진화: 포자 씨앗 + 가시 덩굴을 모두 최대로 모으면 나온다
		{"id": "evo_silva", "branch": "진화", "name": "균사밭", "max": 1, "cat": "atk", "evo": ["spore", "thornvine"],
			"desc": func(_lv): return "포자가 터진 자리에 덩굴밭이 %d초 남는다. 위의 적을 묶고(보스는 느려짐) 초당 %d." % [MYC.t, MYC.dps]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "silva_mistle", "branch": "보조 · 변형", "name": "겨우살이", "max": 1, "cat": "atk", "excl": ["vinewall", "flytrap"],
			"desc": func(_lv): return "덩굴 포탑 대신, 가까이 간 적 %d명까지 겨우살이가 %d초 붙어 초당 %d. 쓰러지면 옆 적에게 옮는다." % [VINE.max + MISTLE.more, MISTLE.t, MISTLE.dps]},
		{"id": "silva_bed", "branch": "대시", "name": "꽃방석", "max": 1, "cat": "atk",
			"desc": func(_lv): return "내려앉은 자리에 꽃방석이 %d초 남는다. 그 위에 서 있는 동안 꽃씨를 %d%% 더 자주 쏜다." % [BED.t, roundi((1.0 / BED.rate - 1.0) * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "sum_cd": VINE.first, "vines": [], "vid": 0, "lashes": [], "binds": {}, "spores": {},
		"petals": [], "wt": {}, "myc": [], "bless_t": 0.0, "wall_hp": WALL.hp, "wall_down": 0.0, "wall_fl": 0.0, "pflowers": [], "dtrail_k": 0.0,
		"mistle": {}, "mis_cd": 0.0, "bed": {}, "on_bed": false}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 꽃씨: 지나온 길에 연분홍 빛줄기
	k.draw_seed = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[1], Vector2(s.x, s.y), PINK, 0.4, 1.0 * sc)
		var sh: Dictionary = fxs["silvap-seed"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), 0.62 * sc)
	k.draw_puff = func(c, s):
		var sh: Dictionary = fxs["silvap-puff"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, 0.6)
	# 홀씨: 흰 솜털 점과 짧은 꼬리
	k.draw_fluff = func(c, s):
		var dir := Vector2.from_angle(s.ang)
		D.streak(c, Vector2(s.x, s.y) - dir * 5.0, Vector2(s.x, s.y), Color(0.9, 1.0, 0.95), 0.5, 1.0)
		c.draw_circle(Vector2(s.x, s.y), 1.2, Color(1, 1, 1, 0.9))
		D.dot(c, Rect2(s.x - 0.5, s.y - 0.5, 1, 1), GOLDP, 0.4)
	k.draw_gold = func(c, s):
		var sh: Dictionary = fxs["silvap-goldpetal"]
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), AMBER, 0.45, 2.0)
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, 0.75)
	k.draw_thorn = func(c, s):
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[1], Vector2(s.x, s.y), LIME, 0.4, 1.0)
		var sh: Dictionary = fxs["silvap-thorn"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, 0.6)
	# 버스트 꽃잎 (계절마다 색·크기): 코드로 그린 나풀거리는 꽃잎
	k.draw_petal = func(c, s):
		var col: Color = s.get("col", PINK)
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), col, 0.4, 1.2 * sc)
		_petal_shape(c, Vector2(s.x, s.y), s.ang + g.time * 7.0 + s.seed, 3.2 * sc, absf(cos(g.time * 9.0 + s.seed)), col, 1.0)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.seed_hit = func(s, e): _seed_hit(g, p, s, e)
	k.puff_hit = func(s, e):
		if g.shots.size() < 320: _vfx(g, p, "silvap-seed-pop", s.x, s.y, 0.7, Color(1.2, 1.25, 1.2))
		if p.up.spore > 0: _spore(g, p, e, 1)
		for i in PUFF.n:
			var a: float = s.ang + PI + (i - (PUFF.n - 1) / 2.0) * 1.2
			k.n += 1
			g.add_shot({"x": s.x, "y": s.y, "ang": a, "sp": PUFF.sp, "dmg": PUFF.dmg, "r": 3.0, "turn": 5.5, "range": 320.0, "life": 1.8, "seed": k.n % 8,
				"owner": p.idx, "src": "main", "child": true, "fluff": true, "skip": {e.id: true}, "draw": k.draw_fluff})
	k.gold_hit = func(s, e):
		if g.shots.size() < 320: _vfx(g, p, "silvap-seed-pop", s.x, s.y, 1.1, Color(1.3, 1.1, 0.6))
		if p.up.spore > 0: _spore(g, p, e, 3)
	k.thorn_hit = func(s, _e):
		if k.n % 2 == 0 and g.shots.size() < 300: _vfx(g, p, "silvap-seed-pop", s.x, s.y, 0.5, Color(0.7, 1.3, 0.7))
	k.petal_hit = func(s, e):
		if s.get("frost", false): g.slow(e, 1.0, 0.3)
		if k.n % 2 == 0 and g.shots.size() < 320: _vfx(g, p, "silvap-seed-pop", s.x, s.y, 0.6 * s.get("sc", 1.0), Color(s.get("col", PINK), 1.0).lerp(Color.WHITE, 0.4))
	g.on("kill", func(e, _o):
		k.spores.erase(e.id)
		k.binds.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE, rot := 0.0) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "rot": rot, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

## 꽃잎 하나 (코드 그림): 중심 q, 방향 th, 길이 L, flat 0(옆으로 누움)~1(활짝)
func _petal_shape(c: CanvasItem, q: Vector2, th: float, L: float, flat: float, col: Color, a: float) -> void:
	if L < 0.5 or a <= 0.01: return
	var d := Vector2.from_angle(th) * L
	var n := Vector2.from_angle(th + PI / 2.0) * L * (0.18 + 0.32 * flat)
	var pts := PackedVector2Array([q - d, q - d * 0.2 + n, q + d * 0.7 + n * 0.6, q + d, q + d * 0.7 - n * 0.6, q - d * 0.2 - n])
	c.draw_colored_polygon(pts, D.tc(Color(col, a)))
	c.draw_line(q - d * 0.6, q + d * 0.6, D.tc(Color(col.lerp(Color.WHITE, 0.55), a * 0.9)), 1.0)

# ══ 기본 공격: 꽃씨
func _seed(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": SEED.sp0, "dmg": SEED.dmg, "r": 4.0, "turn": SEED.turn0, "range": SEED.range, "life": SEED.life,
		"trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "main", "flw": true, "draw": k.draw_seed, "on_hit": k.seed_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

func _seed_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("child", false)) and g.shots.size() < 320: _vfx(g, p, "silvap-seed-pop", s.x, s.y, 0.6 * s.get("sc", 1.0))
	if p.up.spore > 0 and not s.get("child", false): _spore(g, p, e, 1)

## 포자 쌓기 (양쪽에서 세어 같은 장면이 보인다. 터질 때 피해·묶음은 호스트만)
func _spore(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var lv: int = mini(p.up.spore, 2) - 1
	var m: Dictionary = k.spores.get(e.id, {"n": 0, "t": 0.0, "e": e, "pop": -1.0})
	if m.pop >= 0.0: return
	m.n += n
	m.t = SPORE.keep
	k.spores[e.id] = m
	if m.n >= SPORE.need[lv]: m.pop = 0.0

func _update_spores(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for eid in k.spores.keys():
		if not k.spores.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var m: Dictionary = k.spores[eid]
		var e = m.e
		if e.dead:
			k.spores.erase(eid)
			continue
		if m.pop >= 0.0:
			m.pop += dt
			if m.pop >= SPORE.swell:
				k.spores.erase(eid)
				var lv: int = mini(p.up.spore, 2) - 1
				var q := Vector2(e.x, e.y)
				for f in g.foes:
					if f.dead or q.distance_to(Vector2(f.x, f.y)) > SPORE.r + f.r: continue
					g.hurt(f, SPORE.dmg[lv], p.idx, "main")
					if lv >= 1: _bind(g, p, f, SPORE.bind, -1)
				_vfx(g, p, "efx-forest-spore", e.x, e.y, 0.8 if e.boss else 0.6)
				_sfx(g, "pop", 0.08, 0.45)
				if p.up.get("evo_silva", 0) > 0 and k.myc.size() < MYC.max: k.myc.append({"x": e.x, "y": e.y, "t": MYC.t, "sd": e.id % 7})
			continue
		m.t -= dt
		if m.t <= 0.0: k.spores.erase(eid)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var bless: bool = k.bless_t > 0.0
	k.bless_t = max(0.0, k.bless_t - dt)
	# ── 기본: 꽃씨 (머리의 꽃, 좌우 번갈아). 민들레면 솜털 공, 황금 꽃잎이면 큰 꽃잎 하나
	var gold: bool = p.up.goldpetal > 0
	var gap: float = (GOLD.gap if gold else SEED.gap) * p.mods.rate * (BLESS.k if bless else 1.0)
	# 꽃방석: 위에 서 있으면 더 자주 쏜다
	k.on_bed = false
	if not k.bed.is_empty():
		k.bed.t -= dt
		k.on_bed = Vector2(p.x, p.y).distance_to(k.bed.at) < BED.r
		if k.on_bed: gap *= BED.rate
		if k.bed.t <= 0.0: k.bed = {}
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		k.side = -k.side
		var sd: float = k.side
		var kick: float = lerp(SEED.kick, SEED.focus, p.focus)
		if gold:
			_seed(g, p, p.x, p.y - 18.0, UP + sd * 0.25, {"dmg": GOLD.dmg, "r": 6.5, "sp0": GOLD.sp, "sp": GOLD.sp, "turn0": GOLD.turn, "turn": GOLD.turn,
				"pen": GOLD.pen, "trail_len": 5, "draw": k.draw_gold, "on_hit": k.gold_hit, "flw": false})
		elif p.up.dandelion > 0:
			_seed(g, p, p.x + sd * 7.0, p.y - 17.0, UP + sd * kick * [0.8, 1.0, 1.2][k.n % 3], {"dmg": SEED.dmg * PUFF.k, "r": 4.5, "draw": k.draw_puff, "on_hit": k.puff_hit,
				"trail_len": 0})
		else:
			_seed(g, p, p.x + sd * 7.0, p.y - 17.0, UP + sd * kick * [0.8, 1.0, 1.2][k.n % 3])
	_update_seeds(g, p, dt)
	_update_spores(g, p, dt)
	_update_myc(g, p, dt)
	# ── 보조: 덩굴 포탑
	if p.up.silva_mistle > 0: _update_mistle(g, p, dt)
	else: _update_vines(g, p, dt)
	_update_lashes(g, p, dt)
	_update_binds(g, p, dt)
	if p.up.vinewall > 0: _update_wall(g, p, dt)
	_update_petals(g, p, dt)
	_update_paths(g, p, dt)
	_update_wt(g, p, dt)

## 꽃씨: 바깥으로 흩날리다가 빨라지며 세게 꺾여 쫓는다. 홀씨는 잠깐 흩어진 뒤에는 터뜨린 적도 다시 쫓는다
func _update_seeds(g, p, dt: float) -> void:
	for s in g.shots:
		if s.get("fluff", false) and s.t >= PUFF.free and s.has("skip"): s.erase("skip")
		if s.dead or not s.get("flw", false) or s.owner != p.idx: continue
		if s.t >= SEED.hot:
			s.sp = min(SEED.sp, s.sp + SEED.acc * dt)
			s.turn = SEED.turn

## 진화 균사밭: 터진 포자 자리에 남은 덩굴밭이 위의 적을 묶고 긁는다 (모습은 양쪽, 피해·묶음은 호스트)
func _update_myc(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for m in k.myc:
		m.t -= dt
		var q := Vector2(m.x, m.y)
		for e in g.foes:
			if e.dead or q.distance_to(Vector2(e.x, e.y)) > MYC.r + e.r: continue
			g.hurt(e, MYC.dps * dt, p.idx, "main")
			if not k.binds.has(e.id): _bind(g, p, e, MYC.bind, -1)
	k.myc = k.myc.filter(func(m): return m.t > 0.0)

# ══ 보조: 덩굴 포탑
func _max_vines(p) -> int:
	return VINE.max + (SPRAWL.n if p.up.sprawl > 0 else 0) + (BLESS.more if p.up.blessing >= 2 and p.kit.bless_t > 0.0 else 0)

func _vine_life(p) -> float:
	return VINE.life + (SPRAWL.life if p.up.sprawl >= 2 else 0.0)

func _update_vines(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var vl: Array = k.vines
	k.sum_cd -= dt
	if not p.firing: k.sum_cd = max(k.sum_cd, 0.1)
	elif k.sum_cd <= 0.0 and vl.size() < _max_vines(p):
		k.sum_cd = VINE.every * (SPRAWL.every if p.up.sprawl >= 2 else 1.0)
		_sprout(g, p)
	elif k.sum_cd < 0.0: k.sum_cd = 0.0
	var trap: bool = p.up.flytrap > 0
	var tk: float = THORN.dmg if p.up.thornvine > 0 else 1.0
	for f in vl:
		f.t += dt
		# 곁의 자리로 느슨하게 따라온다 (덩굴이 흔들리듯 일렁인다)
		var sl: Vector2 = SLOTS[f.slot]
		var want := Vector2(p.x + sl.x + sin(g.time * 1.7 + f.slot * 2.1) * 2.0, p.y + sl.y - p.hop + sin(g.time * 2.6 + f.slot * 1.3) * 2.5)
		f.x = clamp(lerp(f.x, want.x, min(1.0, dt * VINE.follow)), 6.0, C.W - 6.0)
		f.y = lerp(f.y, want.y, min(1.0, dt * VINE.follow))
		f.fl = max(0.0, f.fl - dt)
		f.cd -= dt
		f.lash_cd -= dt
		var tgt = g.nearest(f.x, f.y, VINE.range)
		var aim: float = atan2(tgt.y - f.y, tgt.x - f.x) if tgt else UP + (f.x - p.x) * 0.006
		f.aim = rotate_toward(f.aim, aim, 9.0 * dt)
		var live: bool = f.t > 0.3 and f.t < f.life - 0.25 and p.firing
		if trap:
			# 식충 꽃: 사거리 안의 적은 덩굴을 뻗어 물고, 멀면 가시를 드문드문 쏜다
			if _lashing(k, f.id): continue
			if live and f.cd <= 0.0:
				var tt = g.nearest(f.x, f.y, TRAP.r)
				if tt:
					f.cd = TRAP.gap
					_lash(g, p, f, tt, true)
					continue
		if live and f.cd <= 0.0 and tgt:
			f.cd = VINE.gap * (TRAP.far_gap if trap else 1.0)
			f.fl = 0.15
			var a: float = f.aim
			k.n += 1
			var o := {"x": f.x + cos(a) * 6.0, "y": f.y + sin(a) * 6.0, "ang": a, "sp": VINE.sp, "dmg": VINE.near * tk, "mul": tk, "r": 3.5, "turn": VINE.turn,
				"lock": tgt.id, "range": VINE.range, "life": 1.6, "trail_len": 3, "seed": k.n % 6, "owner": p.idx, "src": "sub", "thorn": true,
				"draw": k.draw_thorn, "on_hit": k.thorn_hit}
			if p.up.thornvine > 0: o.pen = THORN.pen
			g.add_shot(o)
		if live and f.lash_cd <= 0.0 and not trap:
			var lt = g.nearest(f.x, f.y, VINE.lash_r)
			if lt and not k.binds.has(lt.id):
				f.lash_cd = VINE.lash_every
				_lash(g, p, f, lt, false)
			elif lt == null: f.lash_cd = 0.3
	# 시듦: 수명이 다하면 꽃잎이 흩어지며 사라진다
	for i in range(vl.size() - 1, -1, -1):
		var f: Dictionary = vl[i]
		if f.t < f.life: continue
		vl.remove_at(i)
		_vfx(g, p, "silvap-petals", f.x, f.y, 0.55)
	# 가시 피해: 날아간 시간에 따라 near → far (가까이 붙을수록 세다)
	for s in g.shots:
		if s.dead or not s.get("thorn", false) or s.owner != p.idx: continue
		var u: float = clamp((s.t - VINE.flat) / (VINE.slow - VINE.flat), 0.0, 1.0)
		s.dmg = lerp(VINE.near, VINE.far, u) * s.mul

## 겨우살이 (보조 변형): 가까운 적에게 옮겨붙어 빨아들인다 (모습은 양쪽, 피해·묶음은 호스트)
func _update_mistle(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if not k.vines.is_empty(): k.vines = []   # 도중에 고르면 돋아 있던 포탑은 거둔다
	var life: float = MISTLE.t + (SPRAWL.life if p.up.sprawl >= 2 else 0.0)
	var dps: float = MISTLE.dps * (THORN.dmg if p.up.thornvine > 0 else 1.0)
	var me := Vector2(p.x, p.y)
	k.mis_cd = max(0.0, k.mis_cd - dt)
	for eid in k.mistle.keys():
		if not k.mistle.has(eid): continue
		var m: Dictionary = k.mistle[eid]
		var e = m.e
		if e.dead:
			k.mistle.erase(eid)
			# 옆 적에게 옮는다
			var best = null
			var bd: float = MISTLE.jump
			for f in g.foes:
				if f.dead or f.y < 0.0 or k.mistle.has(f.id): continue
				var d: float = Vector2(f.x - e.x, f.y - e.y).length()
				if d < bd:
					bd = d
					best = f
			if best: _attach(g, p, best, m.t)
			continue
		m.t -= dt
		if m.t <= 0.0:
			k.mistle.erase(eid)
			_vfx(g, p, "silvap-petals", e.x, e.y, 0.5)
			continue
		if me.distance_to(Vector2(e.x, e.y)) < MISTLE.r + e.r: m.t = life
		g.hurt(e, dps * dt, p.idx, "sub")
	if k.mis_cd > 0.0 or not p.firing or k.mistle.size() >= _max_vines(p) + MISTLE.more: return
	var near = null
	var nd := 9999.0
	for e in g.foes:
		if e.dead or e.y < 0.0 or k.mistle.has(e.id) or (e.boss and g.foe_away(e)): continue
		var d: float = me.distance_to(Vector2(e.x, e.y)) - e.r
		if d < MISTLE.r and d < nd:
			nd = d
			near = e
	if near:
		k.mis_cd = MISTLE.gap
		_attach(g, p, near, life)

func _attach(g, p, e, t: float) -> void:
	p.kit.mistle[e.id] = {"e": e, "t": t, "t0": g.time}
	_bind(g, p, e, VINE.bind * (THORN.bind_k if p.up.thornvine >= 2 else 1.0), -1)
	_vfx(g, p, "silvap-sprout", e.x, e.y + e.r * 0.4, 0.8)
	_sfx(g, "ready", 0.3, 0.25)

## 덩굴 포탑 하나가 빈 자리에 돋는다
func _sprout(g, p) -> void:
	var k: Dictionary = p.kit
	var used := {}
	for f in k.vines: used[f.slot] = true
	var slot := 0
	for i in SLOTS.size():
		if not used.has(i):
			slot = i
			break
	var sl: Vector2 = SLOTS[slot]
	var q := Vector2(clamp(p.x + sl.x, 6.0, C.W - 6.0), p.y + sl.y)
	k.vid += 1
	k.vines.append({"x": q.x, "y": q.y, "t": 0.0, "life": _vine_life(p), "cd": 0.35 + 0.12 * slot, "lash_cd": 0.8 + 0.9 * slot, "slot": slot, "fl": 0.0,
		"id": k.vid, "aim": UP})
	_vfx(g, p, "silvap-sprout", q.x, q.y + 6.0, 0.7)
	_sfx(g, "ready", 0.3, 0.25)

func _vine_by(k: Dictionary, fid: int):
	for f in k.vines:
		if f.id == fid: return f
	return null

func _lashing(k: Dictionary, fid: int) -> bool:
	for l in k.lashes:
		if l.fid == fid: return true
	return false

## 덩굴 채찍: 포탑에서 적에게 덩굴이 뻗는다 (닿으면 묶음. 식충 꽃이면 물기)
func _lash(g, p, f: Dictionary, e, bite: bool) -> void:
	p.kit.lashes.append({"fid": f.id, "e": e, "t": 0.0, "dur": TRAP.reach if bite else VINE.lash_t, "bite": bite, "hit": false,
		"x0": f.x, "y0": f.y})
	f.fl = 0.2
	_sfx(g, "dash", 0.12, 0.25)

func _update_lashes(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for l in k.lashes:
		l.t += dt
		var f = _vine_by(k, l.fid)
		if f:
			l.x0 = f.x
			l.y0 = f.y
		if not l.hit and l.t >= l.dur:
			l.hit = true
			var e = l.e
			if e.dead: continue
			var bk: float = THORN.bind_k if p.up.thornvine >= 2 else 1.0
			if l.bite:
				g.hurt(e, TRAP.dmg, p.idx, "sub")
				_bind(g, p, e, TRAP.bind * bk, l.fid)
				_vfx(g, p, "silvap-seed-pop", e.x, e.y, 1.0, Color(0.8, 1.3, 0.8))
				g.shake = max(g.shake, 0.04)
			else:
				g.hurt(e, VINE.bind_dmg, p.idx, "sub")
				_bind(g, p, e, VINE.bind * bk, l.fid)
				_vfx(g, p, "silvap-sprout", e.x, e.y + e.r * 0.5, 0.6)
	# 채찍은 닿은 뒤 조금 남았다가 거둬진다 (묶인 동안의 덩굴은 binds 가 그린다)
	k.lashes = k.lashes.filter(func(l): return l.t < l.dur + 0.12)

## 덩굴로 묶는다: 보스는 묶이지 않으니 느리게. 묶인 동안 초당 bind_dps
func _bind(g, p, e, t: float, fid: int) -> void:
	if e.dead: return
	if e.boss: g.slow(e, t, VINE.boss_k)
	else: g.stun(e, t)
	if p.up.thornvine >= 2: g.vuln(e, t, THORN.vuln)
	var old: Dictionary = p.kit.binds.get(e.id, {})
	p.kit.binds[e.id] = {"e": e, "t": max(t, old.get("t", 0.0)), "fid": fid, "T": max(t, old.get("T", 0.0)), "sd": e.id % 7}

func _update_binds(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for eid in k.binds.keys():
		if not k.binds.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var b: Dictionary = k.binds[eid]
		b.t -= dt
		if b.e.dead or b.t <= 0.0:
			k.binds.erase(eid)
			continue
		g.hurt(b.e, VINE.bind_dps * dt, p.idx, "sub")

## 덩굴 장막 (보조 변형): 포탑과 실바 머리 위를 잇는 덩굴이 탄을 막고 닿은 적을 긁는다
func _wall_pts(g, p) -> Array:
	var pts: Array = []
	for f in p.kit.vines:
		if f.t > 0.3: pts.append(Vector2(f.x, f.y))
	if pts.is_empty(): return []
	pts.append(Vector2(p.x, p.y - WALL.head - p.hop))
	pts.sort_custom(func(a, b): return a.x < b.x)
	return pts

func _update_wall(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.wall_fl = max(0.0, k.wall_fl - dt)
	if k.wall_down > 0.0:
		k.wall_down -= dt
		if k.wall_down <= 0.0: k.wall_hp = WALL.hp
		return
	var pts: Array = _wall_pts(g, p)
	if pts.size() < 2: return
	for b in g.bul:
		if b.dead: continue
		var bq := Vector2(b.x, b.y)
		for i in range(1, pts.size()):
			if Geometry2D.get_closest_point_to_segment(bq, pts[i - 1], pts[i]).distance_to(bq) < WALL.w + b.b.r:
				_to_petal(g, p, b, PINK)
				k.wall_hp -= 1
				k.wall_fl = 0.15
				break
		if k.wall_hp <= 0:
			k.wall_down = WALL.regrow
			_vfx(g, p, "silvap-petals", p.x, p.y - WALL.head, 0.8)
			return
	for e in g.foes:
		if e.dead: continue
		var q := Vector2(e.x, e.y)
		for i in range(1, pts.size()):
			if Geometry2D.get_closest_point_to_segment(q, pts[i - 1], pts[i]).distance_to(q) < WALL.w + e.r:
				g.hurt(e, WALL.dps * dt, p.idx, "sub")
				break

# ── 꽃잎이 된 탄: 탄을 지우고 그 자리에서 꽃잎이 나풀거리며 흩어진다 (보기용, 양쪽)
func _to_petal(g, p, b, col: Color) -> void:
	var k: Dictionary = p.kit
	var bx: float = b.x
	var by: float = b.y
	g.block_bullet(b)
	if k.petals.size() < 180:
		var r = g.vrng
		k.petals.append({"x": bx, "y": by, "vx": r.randf_range(-40.0, 40.0), "vy": r.randf_range(-50.0, -10.0), "t": 0.0, "life": r.randf_range(0.6, 1.0),
			"th": r.randf_range(0.0, TAU), "sp": r.randf_range(-8.0, 8.0), "col": col.lerp(PALE, r.randf_range(0.0, 0.5)), "sd": r.randf_range(0.0, 6.0)})

func _update_petals(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for q in k.petals:
		q.t += dt
		q.vy += 70.0 * dt
		q.vx *= 1.0 - 1.5 * dt
		q.x += (q.vx + sin(q.t * 6.0 + q.sd) * 18.0) * dt
		q.y += q.vy * dt
		q.th += q.sp * dt
	k.petals = k.petals.filter(func(q): return q.t < q.life)

# ══ 대시: 꽃잎을 흩날리며 도약
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dtrail_k = 0.0
	_vfx(g, p, "silvap-petals", p.dash_from.x, p.dash_from.y + 6.0, 0.9)
	_sfx(g, "dash", 0.1, 0.35)

func _land_r(p) -> float:
	return LAND.r * (DANCE.r_k if p.up.petaldance > 0 else 1.0)

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	# 지나는 길에 꽃잎이 흩날린다 (보기용)
	if kk - k.dtrail_k >= 0.12 and k.petals.size() < 180:
		k.dtrail_k = kk
		var pos: Vector2 = g.dash_at(p, kk) + Vector2(0.0, -p.hop)
		var r = g.vrng
		for i in 2:
			k.petals.append({"x": pos.x + r.randf_range(-6.0, 6.0), "y": pos.y + r.randf_range(-4.0, 8.0), "vx": r.randf_range(-30.0, 30.0), "vy": r.randf_range(-20.0, 10.0),
				"t": 0.0, "life": r.randf_range(0.5, 0.8), "th": r.randf_range(0.0, TAU), "sp": r.randf_range(-8.0, 8.0),
				"col": [PINK, PALE, LIME][(i + int(kk * 10.0)) % 3], "sd": r.randf_range(0.0, 6.0)})

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	var at: Vector2 = p.dash_to
	var lr: float = _land_r(p)
	_vfx(g, p, "silvap-bloom", at.x, at.y + 2.0, lr / 24.0)
	g.shake = max(g.shake, 0.07)
	_sfx(g, "pop", 0.08, 0.6)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < lr + e.r: g.hurt(e, LAND.dmg, p.idx, "dash")
	if p.up.petaldance > 0:
		for b in g.bul:
			if b.dead or Vector2(b.x - at.x, b.y - at.y).length() > lr + b.b.r: continue
			g.dash_dodge(p, b)
			_to_petal(g, p, b, PINK)
	if p.up.silva_bed > 0: k.bed = {"at": at, "t": BED.t}
	if p.up.flowerpath > 0:
		for i in PATH.n:
			var q: Vector2 = p.dash_from.lerp(at, (i + 0.5) / PATH.n)
			k.pflowers.append({"x": q.x, "y": q.y, "t": 0.0})
			_vfx(g, p, "silvap-flower", q.x, q.y, 0.55)

## 꽃길 (대시 변형): 피었다가 터진다
func _update_paths(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.pflowers.is_empty(): return
	for f in k.pflowers:
		var was: float = f.t
		f.t += dt
		if was < PATH.delay and f.t >= PATH.delay:
			var q := Vector2(f.x, f.y)
			for e in g.foes:
				if not e.dead and q.distance_to(Vector2(e.x, e.y)) < PATH.r + e.r: g.hurt(e, PATH.dmg, p.idx, "dash")
			for b in g.bul:
				if not b.dead and q.distance_to(Vector2(b.x, b.y)) < PATH.r + b.b.r: _to_petal(g, p, b, PINK)
			_vfx(g, p, "silvap-bloom", f.x, f.y, 0.75)
	k.pflowers = k.pflowers.filter(func(f): return f.t < PATH.delay + 0.05)

# ══ 버스트: 세계수 개화
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var hold: float = WT.hold * p.mods.bdur
	var t1: float = WT.grow + WT.wave
	# 꽃 피는 자리: 화면에 흩어 둔 격자 (자리마다 물결이 닿는 때에 핀다)
	var spots: Array = []
	var r = g.vrng
	for gy in 9:
		for gx in 5:
			spots.append({"x": 22.0 + gx * 56.5 + r.randf_range(-14.0, 14.0) + (gy % 2) * 14.0, "y": 24.0 + gy * 52.0 + r.randf_range(-14.0, 14.0), "on": false})
	var tx: float = clamp(p.x, 80.0, C.W - 80.0)
	k.wt = {"t": 0.0, "cx": p.x, "cy": p.y, "tx": tx, "wave_on": false, "R": 0.0, "hit": {}, "spots": spots, "t1": t1, "t2": t1 + hold,
		"end": t1 + hold + WT.fin_t, "fin": false, "rain_n": 0, "rain_left": 0, "rain_cd": 0.0, "ring_cd": 0.0, "rings": [], "seed": k.n}
	g.clear_ring(p.x, p.y, 300.0, 0.4)
	g.shake = max(g.shake, 0.12)
	_vfx(g, p, "silvap-sprout", p.x, p.y + 10.0, 1.6)
	_sfx(g, "powerup", 0.1, 0.9)
	if p.up.blessing > 0:
		k.bless_t = BLESS.t * p.mods.bdur + WT.grow
		if p.up.blessing >= 2:
			for i in BLESS.more:
				if k.vines.size() < _max_vines(p): _sprout(g, p)

func _update_wt(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var wt: Dictionary = k.wt
	if wt.is_empty(): return
	wt.t += dt
	var t: float = wt.t
	# 개화의 물결: 실바에게서 퍼진다. 지나간 탄은 꽃잎, 적은 피해와 묶음, 지나간 자리에 꽃이 핀다
	if t >= WT.grow and t < wt.t1 + 0.05:
		if not wt.wave_on:
			wt.wave_on = true
			wt.cx = p.x
			wt.cy = p.y
			g.flash = max(g.flash, 0.05)
			g.shake = max(g.shake, 0.2)
			_sfx(g, "clear", 0.1, 0.8)
			_vfx(g, p, "silvap-bloom", p.x, p.y, 2.0)
		var u: float = clamp((t - WT.grow) / WT.wave, 0.0, 1.0)
		wt.R = WT.R * (1.0 - pow(1.0 - u, 2.0))
		var cq := Vector2(wt.cx, wt.cy)
		for b in g.bul:
			if not b.dead and cq.distance_to(Vector2(b.x, b.y)) < wt.R: _to_petal(g, p, b, PINK)
		for e in g.foes:
			if e.dead or wt.hit.has(e.id) or cq.distance_to(Vector2(e.x, e.y)) > wt.R + e.r: continue
			if e.boss and g.boss_invuln(e): continue
			wt.hit[e.id] = true
			g.hurt(e, WT.wave_dmg, p.idx, "burst")
			_bind(g, p, e, WT.bind, -1)
			_vfx(g, p, "silvap-bloom", e.x, e.y, 1.3 if e.boss else 0.8)
			if e.boss: _sfx(g, "boom", 0.1, 0.6)
		var fl_n := 0
		for s in wt.spots:
			if s.on or cq.distance_to(Vector2(s.x, s.y)) > wt.R: continue
			s.on = true
			if fl_n < 6:
				fl_n += 1
				_vfx(g, p, "silvap-flower", s.x, s.y, 0.8 + fposmod(s.x * 0.37, 0.5), [Color.WHITE, Color(1.1, 1.05, 1.1), Color(1.15, 1.2, 1.0)][int(s.y) % 3])
	# 우듬지의 꽃잎 비 (사계면 계절마다 다른 비)
	if t >= wt.t1 - WT.wave * 0.4 and t < wt.t2:
		if wt.rain_n == 0:
			wt.rain_n = int(round(WT.rain * p.mods.bdur * (SEASON.k if p.up.seasons > 0 else 1.0)))
			wt.rain_left = wt.rain_n
			wt.rain_cd = 0.0
		var span: float = wt.t2 - (wt.t1 - WT.wave * 0.4)
		wt.rain_cd -= dt
		while wt.rain_left > 0 and wt.rain_cd <= 0.0:
			wt.rain_cd += span / float(wt.rain_n + 1)
			wt.rain_left -= 1
			_rain(g, p, wt)
		# 실바 둘레의 꽃 결계: 닿은 탄이 꽃잎이 된다
		var pq := Vector2(p.x, p.y)
		for b in g.bul:
			if not b.dead and pq.distance_to(Vector2(b.x, b.y)) < WT.ward + b.b.r: _to_petal(g, p, b, PALE)
		if p.up.treering > 0:
			wt.ring_cd -= dt
			if wt.ring_cd <= 0.0:
				wt.ring_cd += RING.gap
				wt.rings.append({"x": p.x, "y": p.y, "t": 0.0, "hit": {}})
				_sfx(g, "tick", 0.1, 0.4)
	for rg in wt.rings:
		rg.t += dt
		var rr: float = RING.R * clamp(rg.t / RING.t, 0.0, 1.0)
		var q := Vector2(rg.x, rg.y)
		for e in g.foes:
			if e.dead or rg.hit.has(e.id): continue
			if absf(q.distance_to(Vector2(e.x, e.y)) - rr) < 6.0 + e.r:
				rg.hit[e.id] = true
				g.hurt(e, RING.dmg, p.idx, "burst")
		for b in g.bul:
			if not b.dead and absf(q.distance_to(Vector2(b.x, b.y)) - rr) < 5.0 + b.b.r: _to_petal(g, p, b, LIME)
	wt.rings = wt.rings.filter(func(rg): return rg.t < RING.t)
	# 만개: 화면의 적을 치고 탄을 모두 꽃잎으로
	if t >= wt.t2 and not wt.fin:
		wt.fin = true
		g.flash = max(g.flash, 0.08)
		g.shake = max(g.shake, 0.35)
		_sfx(g, "boom", 0.1, 0.7)
		_sfx(g, "clear", 0.1, 0.9)
		for e in g.foes:
			if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
			g.hurt(e, WT.fin, p.idx, "burst")
			_vfx(g, p, "silvap-bloom", e.x, e.y, 1.6 if e.boss else 1.0)
		for b in g.bul: _to_petal(g, p, b, PINK)
		for i in 5:
			_vfx(g, p, "silvap-flower", wt.tx + (i - 2) * 46.0, WT.crown_y - 30.0 + absf(i - 2) * 14.0, 1.4)
	if t >= wt.end and wt.rain_left <= 0: k.wt = {}

## 꽃잎 비 한 장: 우듬지에서 나와 적을 쫓는다. 사계면 4분의 1씩 계절이 바뀐다
func _rain(g, p, wt: Dictionary) -> void:
	var k: Dictionary = p.kit
	var i: int = wt.rain_n - wt.rain_left
	var x: float = fposmod(i * 83.0 + wt.seed * 29.0, C.W - 60.0) + 30.0
	var y: float = WT.crown_y - 50.0 + (i % 4) * 12.0
	k.n += 1
	var s := {"x": x, "y": y, "ang": PI / 2.0 + sin(i * 2.1) * 0.9, "sp": 150.0, "dmg": WT.rain_dmg, "r": 4.0, "turn": 4.5, "range": 520.0, "life": 2.8,
		"trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "burst", "col": PINK, "sc": 1.0, "draw": k.draw_petal, "on_hit": k.petal_hit}
	if p.up.seasons > 0:
		var q: int = mini(3, int(4.0 * i / float(wt.rain_n)))
		match q:
			0: s.merge({"col": Color("ff9ac8")}, true)                                                          # 봄: 꽃잎이 쫓는다
			1: s.merge({"col": Color("7ad84a"), "sp": 320.0, "turn": 2.0, "dmg": WT.rain_dmg * 0.8, "sc": 0.9}, true)   # 여름: 빠른 잎비
			2: s.merge({"col": Color("ff8a30"), "sp": 120.0, "dmg": WT.rain_dmg * 1.5, "sc": 1.6, "pen": 2, "r": 6.0}, true)   # 가을: 크고 꿰뚫는 단풍
			3: s.merge({"col": Color("c8f0ff"), "frost": true}, true)                                     # 겨울: 서리 (느려짐)
	g.add_shot(s)

# ══ 그리기
## 적 아래: 세계수 (버스트)
func draw_back(c: CanvasItem, g, p) -> void:
	var wt: Dictionary = p.kit.wt
	if wt.is_empty(): return
	var t: float = wt.t
	var a: float = clamp((wt.end - t) / 0.5, 0.0, 1.0)
	var gu: float = clamp(t / WT.grow, 0.0, 1.0)
	gu = 1.0 - pow(1.0 - gu, 3.0)
	# 숲빛으로 가라앉는 화면
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), D.tc(Color(0.02, 0.06, 0.02, 0.32 * a * gu)))
	var tx: float = wt.tx
	var by: float = C.H + 6.0
	var top: float = lerp(by, WT.crown_y + 20.0, gu)
	var tm: float = g.time
	# 뿌리·줄기·가지: 한 장 그림(silvap-tree)이 땅에서 솟는다. 다 자라면 가지 끝이 우듬지 높이에 닿는다
	var tr: Dictionary = p.fx["silvap-tree"]
	var tsz: Vector2 = tr.frames[0].size / tr.d
	var tv: Vector2 = tr.pivot / tr.d
	var gy: float = (by - top) / (by - WT.crown_y - 20.0)
	c.draw_set_transform(Vector2(tx, by) + D.off, 0.0, Vector2(0.55 + 0.45 * gu, gy))
	c.draw_texture_rect_region(tr.tex, Rect2(-tv, tsz), tr.frames[0], Color(0.72, 0.78, 0.7, 0.72 * a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	# 줄기를 타고 오르는 수액빛
	var pulse: float = 0.5 + 0.5 * sin(tm * 5.0)
	var ga: float = a * gu
	D.halo(g, Vector2(tx, by), -PI / 2.0, by - top, 70.0, LIME, 0.16 * ga)
	for i in 5:
		var u: float = fposmod(tm * 0.45 + i * 0.2, 1.0)
		D.light(g, Vector2(tx + sin(u * 3.2 + 0.4) * 9.0 * u, lerp(by, top, u)), 26.0 - 10.0 * u, LIME, (0.3 + 0.15 * pulse) * ga * sin(u * PI))
	# 가지와 우듬지: 줄기 끝에서 가지가 뻗고 잎 덩어리가 부풀며 꽃이 맺힌다
	var cu: float = clamp((t - WT.grow * 0.5) / (WT.grow * 0.9), 0.0, 1.0)
	cu = 1.0 - pow(1.0 - cu, 2.0)
	if cu <= 0.0: return
	var crown := Vector2(tx - 0.4, top)
	var blobs: Array = []
	for i in 13:
		var an: float = PI + i * PI / 12.0
		var dx: float = cos(an) * (40.0 + 95.0 * absf(cos(an))) * cu
		var dy: float = sin(an) * (40.0 + 20.0 * (i % 3)) * cu - 6.0
		blobs.append([crown + Vector2(dx, dy), (22.0 + 8.0 * ((i * 7) % 3)) * cu])
	var lf: Dictionary = p.fx["silvap-crown"]
	for i in blobs.size():
		var bl: Array = blobs[(i * 5) % blobs.size()]
		var q: Vector2 = bl[0] + Vector2(sin(tm * 1.3 + bl[0].x) * 1.5, cos(tm * 1.1 + bl[0].y) * 1.0)
		D.fx_rot(c, lf, i % 3, sin(tm * 1.1 + i) * 0.03 + (i % 5 - 2) * 0.12, q.x, q.y, Color(0.62, 0.68, 0.62, 0.85 * a), bl[1] / 27.0)
	D.light(g, crown + Vector2(0, -20.0), 150.0 * cu, LIME, 0.2 * ga)
	# 우듬지의 꽃: 잎 덩어리마다 꽃이 맺혀 반짝인다 (만개 때 크게 핀다)
	var fin_k: float = clamp((t - wt.t2) / 0.25, 0.0, 1.0) if wt.fin else 0.0
	for i in blobs.size():
		var q2: Vector2 = blobs[i][0] + Vector2(sin(i * 2.7) * 10.0, cos(i * 1.9) * 8.0)
		var fr: float = (2.0 + 1.0 * sin(tm * 4.0 + i)) * cu * (1.0 + 1.5 * fin_k)
		for j in 5:
			var pa: float = j * TAU / 5.0 + tm * 0.6 + i
			_petal_shape(c, q2 + Vector2.from_angle(pa) * fr, pa, fr * 0.9, 1.0, PINK if i % 3 else PALE, 0.85 * a)
		c.draw_circle(q2, fr * 0.45, D.tc(Color(GOLDP, a)))
	# 반딧불 같은 빛가루가 우듬지에서 내려앉는다
	for i in 18:
		var ph: float = fposmod(tm * 0.25 + i * 0.137, 1.0)
		var x: float = tx + sin(i * 12.9) * 130.0 + sin(tm * 1.2 + i) * 6.0
		var y: float = WT.crown_y - 40.0 + ph * 240.0
		D.dot(c, Rect2(x - 0.5, y - 0.5, 1, 1), LIME if i % 2 else GOLDP, 0.6 * a * sin(ph * PI))

## 적 위·기체 아래: 덩굴 포탑과 줄기, 채찍·묶음 덩굴, 포자, 장막, 꽃잎, 개화의 물결, 도약 표시
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	var root := Vector2(p.x + ROOT.x, p.y + ROOT.y - p.hop)
	# 덩굴 장막
	if p.up.vinewall > 0 and k.wall_down <= 0.0:
		var pts: Array = _wall_pts(g, p)
		if pts.size() >= 2:
			var hp: float = float(k.wall_hp) / WALL.hp
			for i in range(1, pts.size()):
				_vine_line(c, g, pts[i - 1], pts[i], 7.0, 1.6, Color(LEAF, 0.85), i * 3, 0.5 + 0.5 * hp)
			if k.wall_fl > 0.0:
				for q in pts: D.ring(c, q, 5.0, PALE, k.wall_fl / 0.15, 0.0, TAU, 1.0)
	# 꽃방석: 내려앉은 자리에 둥글게 깔린 꽃잎. 위에 서 있으면 밝게 핀다
	if not k.bed.is_empty():
		var ba: float = clamp(k.bed.t / 0.5, 0.0, 1.0) * (1.0 if k.on_bed else 0.55)
		var bq: Vector2 = k.bed.at + Vector2(0, 4)
		c.draw_circle(bq, BED.r, D.tc(Color(PINK, 0.12 * ba)))
		D.ring(c, bq, BED.r, PALE, 0.5 * ba, 0.0, TAU, 1.0)
		for i in 12:
			var bt: float = i * TAU / 12.0 + g.time * 0.25
			_petal_shape(c, bq + Vector2.from_angle(bt) * (BED.r - 5.0), bt, 4.5, 0.8, PINK if i % 2 == 0 else PALE, 0.8 * ba)
	# 겨우살이: 적 아랫도리에 둥글게 돋은 잎과 흰 열매. 시들 때가 되면 옅어진다
	for eid in k.mistle:
		var mi: Dictionary = k.mistle[eid]
		if mi.e.dead: continue
		var ma: float = clamp(mi.t / 1.0, 0.25, 1.0)
		var mr: float = minf(mi.e.r + 2.0, 26.0)
		for i in 7:
			var mt: float = PI * (0.1 + 0.8 * i / 6.0) + sin(g.time * 2.0 + i) * 0.08
			var mq := Vector2(mi.e.x, mi.e.y) + Vector2.from_angle(mt) * mr
			_leaf_shape(c, mq, mt + (0.5 if i % 2 == 0 else -0.5), 5.0, ma)
			if i % 2 == 1:
				c.draw_circle(mq, 1.6, D.tc(Color(PALE, ma)))
				D.dot(c, Rect2(mq.x - 0.5, mq.y - 0.5, 1, 1), Color.WHITE, 0.6 * ma)
	# 균사밭 (진화): 옅은 이끼 바닥과 둘레 덩굴 고리, 돋아난 잎
	for m in k.myc:
		var fa: float = clamp(m.t / 0.4, 0.0, 1.0) * clamp((MYC.t - m.t) / 0.2 + 0.3, 0.0, 1.0)
		var q := Vector2(m.x, m.y)
		c.draw_circle(q, MYC.r, D.tc(Color(MOSS, 0.18 * fa)))
		D.ring(c, q, MYC.r, LEAF, 0.6 * fa, 0.0, TAU, 1.0)
		for i in 5:
			var th: float = i * TAU / 5.0 + m.sd + sin(g.time * 2.0 + i) * 0.2
			_leaf_shape(c, q + Vector2.from_angle(th) * MYC.r * 0.6, th, 4.0, 0.8 * fa)
	# 묶인 적: 덩굴이 감겨 조여 든다 (포탑에서 이어진 줄)
	for eid in k.binds:
		var b: Dictionary = k.binds[eid]
		var e = b.e
		if e.dead: continue
		var fa: float = clamp(b.t / 0.3, 0.0, 1.0)
		var f = _vine_by(k, b.fid)
		if f: _vine_line(c, g, Vector2(f.x, f.y), Vector2(e.x, e.y), 5.0, 1.4, Color(MOSS.lerp(LEAF, 0.5), 0.8 * fa), b.sd, 1.0)
		_coil(c, g, e, fa, b.sd)
	# 덩굴 채찍: 포탑에서 적에게 뻗는다
	for l in k.lashes:
		var e2 = l.e
		var u: float = clamp(l.t / l.dur, 0.0, 1.0)
		var to: Vector2 = Vector2(l.x0, l.y0).lerp(Vector2(e2.x, e2.y), 1.0 - pow(1.0 - u, 2.0))
		var back: float = clamp((l.t - l.dur) / 0.12, 0.0, 1.0)
		_vine_line(c, g, Vector2(l.x0, l.y0), to, 8.0 * (1.0 - u * 0.6), 1.8, Color(LEAF, 0.95 * (1.0 - back)), int(l.x0), 1.0)
		if l.bite:
			# 식충 꽃: 봉오리째 뻗어 문다
			var tsh: Dictionary = fxs["silvap-turret"]
			D.fx_rot(c, tsh, D.loop_frame(g, tsh), (to - Vector2(l.x0, l.y0)).angle(), to.x, to.y, Color(1.2, 1.1, 1.1, 1.0 - back), 1.0)
		else:
			D.dot(c, Rect2(to.x - 1.0, to.y - 1.0, 2, 2), LIME, 0.7 * (1.0 - back))
	# 덩굴 포탑: 허리에서 뻗은 줄기와 꽃봉오리. 돋을 때 자라고, 시들 때 작아지고, 쏠 때 밝게
	var tsh2: Dictionary = fxs["silvap-turret"]
	for f2 in k.vines:
		var grow: float = clamp(f2.t / 0.3, 0.0, 1.0)
		var fade: float = clamp((f2.life - f2.t) / 0.35, 0.0, 1.0)
		var head := Vector2(f2.x, f2.y)
		var stem_to: Vector2 = root.lerp(head, grow)
		_vine_line(c, g, root, stem_to, 6.0 + absf(SLOTS[f2.slot].x) * 0.08, 1.6, Color(MOSS.lerp(LEAF, 0.4), 0.9 * fade), f2.slot * 5, 1.0)
		var bitten: bool = p.up.flytrap > 0 and _lashing(k, f2.id)
		if bitten: continue
		var hot: float = f2.fl / 0.2
		var sc: float = (0.45 + 0.45 * (1.0 - pow(1.0 - grow, 3.0))) * (0.6 + 0.4 * fade) * (1.2 if p.up.flytrap > 0 else 1.0)
		D.fx_rot(c, tsh2, D.loop_frame(g, tsh2, f2.id * 3), f2.aim, stem_to.x, stem_to.y, Color(1.0 + 0.5 * hot, 1.0 + 0.4 * hot, 1.0 + 0.3 * hot, 0.6 + 0.4 * fade), sc)
		if f2.life - f2.t < 0.6 and int(g.time * 14.0) % 2 == 0: D.ring(c, stem_to, 6.0, PALE, 0.35, 0.0, TAU, 1.0)
	# 포자: 맞힌 적 둘레에 금빛 포자 알갱이 (쌓인 수만큼). 터지기 전 부풀며 깜빡인다
	if p.up.spore > 0:
		var need: int = SPORE.need[mini(p.up.spore, 2) - 1]
		for eid2 in k.spores:
			var m: Dictionary = k.spores[eid2]
			var e3 = m.e
			if e3.dead: continue
			var rr: float = e3.r + 4.0
			if m.pop >= 0.0:
				var su: float = m.pop / SPORE.swell
				var blink: float = 0.5 + 0.5 * sin(g.time * 40.0)
				D.ring(c, Vector2(e3.x, e3.y), rr + su * (SPORE.r - rr * 0.5), AMBER, 0.4 + 0.5 * blink, 0.0, TAU, 1.5)
				continue
			for i in m.n:
				var an: float = g.time * 1.2 + i * TAU / need
				var q3 := Vector2(e3.x, e3.y) + Vector2(cos(an), sin(an) * 0.7) * rr
				c.draw_circle(q3, 1.1, D.tc(Color(AMBER, 0.9)))
				D.dot(c, Rect2(q3.x - 0.5, q3.y - 0.5, 1, 1), GOLDP, 0.4)
	# 꽃길: 피어 있는 꽃 둘레 (터질 반지름 예고)
	for pf in k.pflowers:
		var pu: float = clamp(pf.t / PATH.delay, 0.0, 1.0)
		D.ring(c, Vector2(pf.x, pf.y), PATH.r * (0.4 + 0.6 * pu), PINK, 0.2 + 0.5 * pu, 0.0, TAU, 1.0)
	# 꽃잎이 된 탄
	for q4 in k.petals:
		var a4: float = 1.0 - pow(q4.t / q4.life, 2.0)
		_petal_shape(c, Vector2(q4.x, q4.y), q4.th + q4.t * 5.0, 2.6, absf(cos(q4.t * 9.0 + q4.sd)), q4.col, a4)
	# 도약: 내려앉을 자리의 꽃 모양 표시와 몸 둘레 꽃잎
	if p.dash_t > 0.0 and p.dash_kind == "leap":
		var dk: float = g.dash_k(p)
		var lr: float = _land_r(p)
		var tp := Vector2(p.dash_to.x, p.dash_to.y + 2.0)
		D.ring(c, tp, lr * (1.0 - 0.3 * dk), PINK, 0.4 + 0.5 * dk, 0.0, TAU, 1.0)
		for i in 5:
			var pa: float = i * TAU / 5.0 + dk * 2.0
			_petal_shape(c, tp + Vector2.from_angle(pa) * lr * 0.45 * (0.6 + 0.4 * dk), pa, lr * 0.28, 1.0, PALE, 0.35 + 0.4 * dk)
		D.dot(c, Rect2(tp.x - 1.5, tp.y - 1.5, 3, 3), GOLDP, 0.5 + 0.4 * dk)
		var bp := Vector2(p.x, p.y - p.hop)
		for i in 4:
			var pa2: float = g.time * 8.0 + i * TAU / 4.0
			_petal_shape(c, bp + Vector2(cos(pa2) * 12.0, sin(pa2) * 6.0 + 4.0), pa2, 2.6, 1.0, [PINK, PALE, LIME, PINK][i], 0.85)
	_draw_wt(c, g, p)

## 덩굴 한 줄: a → b 를 잇는 굽이치는 줄기(굵기 w)와 잎·가시. amp 흔들림 크기, sd 모양 씨, grow 잎 크기
func _vine_line(c: CanvasItem, g, a: Vector2, b: Vector2, amp: float, w: float, col: Color, sd: int, grow: float) -> void:
	var d: Vector2 = b - a
	var L: float = d.length()
	if L < 1.0: return
	var n: Vector2 = d.orthogonal() / L
	var pts := PackedVector2Array()
	var steps: int = clampi(int(L / 5.0), 4, 24)
	for i in steps + 1:
		var u: float = float(i) / steps
		var wv: float = sin(u * PI * 2.0 + g.time * 3.0 + sd) * amp * sin(u * PI)
		pts.append(a + d * u + n * wv)
	c.draw_polyline(pts, D.tc(Color(MOSS * 0.6, col.a)), w + 1.2, true)
	c.draw_polyline(pts, col, w, true)
	c.draw_polyline(pts, D.tc(Color(LIME, col.a * 0.5)), max(0.6, w * 0.35), true)
	# 잎과 가시: 줄기를 따라 번갈아
	var nl: int = maxi(1, int(L / 14.0))
	for i in nl:
		var u2: float = (i + 0.5) / nl
		var j: int = clampi(int(u2 * steps), 0, steps)
		var q: Vector2 = pts[j]
		var side: float = 1.0 if (i + sd) % 2 == 0 else -1.0
		var th: float = d.angle() + side * 0.9
		if (i + sd) % 3 == 0:
			c.draw_line(q, q + Vector2.from_angle(th) * 2.5, D.tc(Color(AMBER, col.a)), 1.0)
		else:
			_leaf_shape(c, q + Vector2.from_angle(th) * 2.0 * grow, th, 3.0 * grow, col.a)

func _leaf_shape(c: CanvasItem, q: Vector2, th: float, L: float, a: float) -> void:
	if L < 0.5 or a <= 0.01: return
	var d := Vector2.from_angle(th) * L
	var n := Vector2.from_angle(th + PI / 2.0) * L * 0.45
	c.draw_colored_polygon(PackedVector2Array([q - d, q + n * 0.8, q + d, q - n * 0.8]), D.tc(Color(LEAF, a)))
	c.draw_line(q - d * 0.8, q + d * 0.8, D.tc(Color(LIME, a * 0.8)), 1.0)

## 묶인 적에 감긴 덩굴: 위아래로 엇갈린 고리 둘과 잎, 조이는 동안 흔들린다
func _coil(c: CanvasItem, g, e, fa: float, sd: int) -> void:
	var cp := Vector2(e.x, e.y)
	var r: float = e.r + 2.5
	var sq: float = 1.0 + 0.06 * sin(g.time * 14.0 + sd)
	for j in 2:
		var pts := PackedVector2Array()
		var tilt: float = (0.35 if j == 0 else -0.35)
		for i in 21:
			var an: float = i * TAU / 20.0
			var v := Vector2(cos(an) * r * sq, sin(an) * r * 0.38)
			pts.append(cp + v.rotated(tilt) + Vector2(0, (j - 0.5) * r * 0.5))
		c.draw_polyline(pts, D.tc(Color(MOSS, 0.9 * fa)), 2.4, true)
		c.draw_polyline(pts, D.tc(Color(LEAF, 0.95 * fa)), 1.4, true)
	for i in 3:
		var an2: float = i * TAU / 3.0 + sd
		_leaf_shape(c, cp + Vector2(cos(an2) * r, sin(an2) * r * 0.4), an2 + 0.6, 2.6, fa)
	D.dot(c, Rect2(cp.x - r - 1.0, cp.y - 1.0, 2, 2), LIME, 0.35 * fa)

## 버스트의 개화 물결과 나이테 고리
func _draw_wt(c: CanvasItem, g, p) -> void:
	var wt: Dictionary = p.kit.wt
	if wt.is_empty(): return
	var t: float = wt.t
	if wt.wave_on and t < wt.t1 + 0.3:
		var u: float = clamp((t - WT.grow) / WT.wave, 0.0, 1.0)
		var a: float = 1.0 - pow(u, 3.0)
		var cq := Vector2(wt.cx, wt.cy)
		var R: float = wt.R
		D.ring(c, cq, R, PINK, 0.9 * a, 0.0, TAU, 3.0)
		D.ring(c, cq, R - 5.0, LIME, 0.6 * a, 0.0, TAU, 1.5)
		D.ring(c, cq, max(1.0, R - 12.0), PALE, 0.3 * a, 0.0, TAU, 1.0)
		# 물결의 앞머리를 따라 꽃잎이 돈다
		var nq: int = clampi(int(R / 6.0), 8, 64)
		for i in nq:
			var an: float = i * TAU / nq + t * 1.5
			var q := cq + Vector2.from_angle(an) * (R + sin(i * 3.1 + t * 8.0) * 3.0)
			if q.x < -8.0 or q.x > C.W + 8.0 or q.y < -8.0 or q.y > C.H + 8.0: continue
			_petal_shape(c, q, an + PI / 2.0 + t * 4.0, 2.8, absf(cos(t * 7.0 + i)), PINK if i % 3 else PALE, a)
	for rg in wt.rings:
		var ru: float = clamp(rg.t / RING.t, 0.0, 1.0)
		var rr: float = RING.R * ru
		var ra: float = 1.0 - ru * ru
		D.ring(c, Vector2(rg.x, rg.y), rr, Color("c89a5a"), 0.8 * ra, 0.0, TAU, 2.5)
		D.ring(c, Vector2(rg.x, rg.y), max(1.0, rr - 4.0), LIME, 0.45 * ra, 0.0, TAU, 1.0)
	# 꽃 결계: 실바 둘레를 도는 꽃잎 고리 (비가 내리는 동안)
	if t >= wt.t1 - WT.wave * 0.4 and t < wt.t2:
		var wa: float = clamp((t - (wt.t1 - WT.wave * 0.4)) / 0.3, 0.0, 1.0) * clamp((wt.t2 - t) / 0.3, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y), WT.ward, PINK, 0.25 * wa, 0.0, TAU, 1.0)
		for i in 8:
			var an2: float = i * TAU / 8.0 + g.time * 2.2
			_petal_shape(c, Vector2(p.x, p.y) + Vector2.from_angle(an2) * WT.ward, an2 + PI / 2.0, 3.0, 1.0, PINK if i % 2 else PALE, 0.8 * wa)
