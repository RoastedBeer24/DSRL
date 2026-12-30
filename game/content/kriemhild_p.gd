# 크림힐트 — 용살자 (보스였던 캐릭터). 제정신을 찾은 뒤, 자신을 홀린 하늘에 앙갚음하고 말없이 나간 지크린데를 뒤쫓는다.
# 키트: 톱날 검기 셋(저마다 다른 적을 쫓아 휘어 난다. 집중하는 동안에는 멈춘다) /
#       보조(평소에는 톱날 대검 참격. 집중하는 동안 힘을 모아, 떼는 순간 모은 만큼 넓고 세게 쓴다. 가득 모으면 보스의 '용 사냥'처럼 사슬 끝의 대검이 크게 쓸고 되돌아온다.
#            닿는 적이 없으면 hold 초 동안 쥐고 있다가 적이 닿는 순간 벤다) /
#       원한(탄이 스치거나 대시로 피하거나 방패로 막을 때마다 쌓이고, 맞으면 단숨에 찬다. 가득하면 차징 참격에만 실린다) /
#       대시 사슬(거리는 그 순간의 빠르기에 비례. 갈고리가 길 위의 적을 낚아채고 닿은 탄을 깬다. 도착한 자리 가까이에 적이 있으면 갈고리를 돌려 둘레를 휩쓴다.
#            휩쓸고 나면 다음에 힘을 모으기 시작할 때 앞쪽에 짧은 방패가 선다) /
#       버스트 '둘만의 세계'(가시 장미 울타리가 화면을 둘러싸 탄을 막고, 모든 적을 사슬로 묶은 뒤 한 번에 벤다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 보스 것(kriemhild-*·strip-chain·strip-thorn)을 같이 쓴다.
# 그림(뒷모습 시트·컷인·아이콘·소품, 초상화 resolute·teary)은 Gemini 로 만든 임시본이다. 나중에 PixelLab 으로 다시 가공해 화풍을 통일한다.
# 양쪽 화면에서 똑같이 돈다: 모습은 각자 그리고 피해·묶기·취약은 g.hurt·g.stun·g.slow·g.vuln 이 호스트에서만 준다.
# 원한은 p.graze_n(양쪽이 아는 값)의 늘어난 만큼 각자 센다. 차징 참격이 나가는 순간은 자기 기체에서 정하고 상대에게 알린다(kit_tell).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const ROSE := Color("ff4a6a")
const PALE := Color("ffc8d0")
const DARK := Color("5a0f24")

var id := "kriemhild"
var name := "크림힐트"
var title := "용살자"
var asset := "kriemhild"       # assets/characters/kriemhild-sheet.png. 초상화는 보스 것(assets/bosses/kriemhild-portrait-*)
var color := Color("e0566e")
var unlock := true
var unlock_boss := "kriemhild"     # 보스 크림힐트를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "kriemhild"         # 혼자 할 때 보스 크림힐트가 나오지 않는다
var burst_name := "둘만의 세계"
# 대화 표정: 보스 초상화는 base·smirk·rage·yandere + resolute(맑은 결의)·teary(울음 참는 미소). 없는 표정은 아래로 잇는다
var face_alias := {"smile": "base", "soft": "base", "laugh": "smirk", "grin": "smirk", "smug": "smirk", "serious": "resolute", "sad": "teary",
	"angry": "rage", "damaged": "rage", "shock": "rage", "pout": "rage", "flustered": "rage", "surprised": "rage"}
var dash := {"kind": "charge", "time": 0.2}

# ── 기본 공격: 톱날 검기. gap 초마다 n 개를 옆으로 dx 씩 벌려 날리고, 저마다 다른 적을 쫓는다. sc 는 그림 크기(판정 r 과 별개). 집중 중에는 쏘지 않는다 (임시값)
const SAW := {"gap": 0.5, "n": 3, "dmg": 9.9, "sp": 330.0, "turn": 4.6, "range": 380.0, "life": 1.9, "spread": 0.7, "dx": 12.0, "r": 9.0, "sc": 0.5}
# ── 보조(평소) 톱날 참격: gap 초마다 r 안(부채꼴 반각 half)을 벤다. seek 안에 적이 없으면 기다린다 (임시값)
const SW := {"gap": 1.1, "dmg": 23.0, "r": 98.0, "half": 1.25, "seek": 128.0, "t": 0.42}
# ── 보조(집중) 차징 참격: t 초면 가득. min 보다 덜 모은 것은 버린다. 피해 dmg×모은 정도, 반지름 r0→r1, 반각 h0→h1(보스 '용 사냥'과 같은 크기).
#    가득 모으면 go 초에 쓸고 stay 뒤 back 초에 되돌아오며 한 번 더(한 번에 full 배). hold 는 닿는 적이 없을 때 쥐고 있는 시간 (임시값)
const CG := {"t": 1.5, "min": 0.1, "dmg": 92.0, "full": 0.6, "r0": 98.0, "r1": 186.0, "h0": 0.7, "h1": 1.11, "go": 0.3, "stay": 0.1, "back": 0.3, "hold": 1.0, "rest": 0.7}
# ── 고유 원한: 스침 하나에 1(대시로 피한 탄은 cfg DODGE.n, 방패로 막은 탄은 block). need 면 가득. 가득하면 다음 차징 참격이 피해 k 배가 되고,
#    맞은 적마다 가시가 터져 둘레 tr 에 thorn, 지나간 자리의 탄을 지운다. hit 는 맞았을 때 차는 몫 (임시값)
const GR := {"need": 14.0, "k": 1.6, "thorn": 18.0, "tr": 34.0, "hit": 1.0, "block": 1.0}
# ── 대시 사슬: 끌려가는 길(폭 w)의 적을 낚아챈다. 졸개는 stun 초 묶인다. 사슬과 갈고리(tip 만큼 앞)에 bw 안으로 닿은 탄은 깨진다. 거리는 빠르기(기준 base)에 비례 (임시값)
const CH := {"w": 17.0, "dmg": 16.0, "stun": 0.8, "tip": 12.0, "bw": 7.0, "base": 154.0, "lo": 0.5, "hi": 1.8}
# ── 회전: 도착한 자리의 r 안에 적이 있으면 t 초 동안 갈고리를 turns 바퀴 돌린다. 닿은 적은 dmg, 닿은 탄은 깨진다 (임시값)
const WH := {"r": 62.0, "t": 0.45, "turns": 1.5, "dmg": 22.0}
# ── 방패: 회전한 뒤 다음 차징에 t 초. 앞쪽(반각 half) r 까지 닿은 탄을 막는다 (임시값)
const GD := {"t": 1.2, "r": 31.0, "in": 10.0, "half": 1.15}
# ── 버스트 둘만의 세계 (임시값). go 초 동안 울타리와 사슬이 뻗고, hold 초 동안 묶어 tick 초마다 dot. 마지막에 벤다(가장 강한 적 final, 나머지 rest).
#    wall 은 화면 양옆 울타리가 탄을 지우는 폭, ring 은 기체 둘레의 탄을 지우는 거리
const WD := {"go": 0.3, "hold": 1.5, "tick": 0.2, "dot": 13.0, "final": 235.0, "rest": 110.0, "tail": 0.7, "wall": 30.0, "ring": 58.0, "max": 12}

# ── 고유 강화 수치 (임시값)
const ONE := {"dmg": 31.0, "pen": 2, "sc": 1.55}                       # 외톱날
const FIVE := {"n": 5, "k": 0.67, "sc": 0.78, "spread": 0.36, "dx": 9.0}                       # 다섯 톱날
const BARB := {"need": 14, "dmg": 20.0, "stun": 1.0, "r": 42.0, "splash": 8.0, "vuln": 0.08, "t": 3.0}   # 박힌 톱니
const SPIN := {"tick": 0.25, "r": 68.0, "dmg": 8.0, "rk": 0.85}       # 휘도는 톱날 (차징: 한 바퀴, 반지름 rk 배)
const DROP := {"gap": 1.5, "L": 165.0, "w": 17.0, "dmg": 38.0, "L1": 330.0, "w1": 28.0, "k": 1.15}   # 내리찍는 대검 (차징: 길이 L→L1, 폭 w→w1, 피해 k 배)
const EDGE := {"k": 1.25, "t": 3.0, "dps": 9.0}                        # 벼린 톱날
const FESTER := {"need": 0.7, "k": 1.3, "tr": 1.35}                   # 곪은 원한
const JEAL := {"k": 0.18, "t": 1.35}                                  # 질투의 불씨
const CAGE := {"hold": 1.0, "stay": 3.0}                              # 가시 새장
const WALTZ := {"n": 3, "k": 0.46, "gap": 0.22}                       # 붉은 왈츠
const REEL := {"cd": 0.55, "r": 84.0, "t": 0.6}                       # 사슬 되감기
const VINE := {"n": 3, "wait": 0.4, "r": 28.0, "dmg": 20.0}           # 장미 덩굴길
const FARHOOK := {"range": 200.0, "max": 150.0, "cone": 0.4, "stop": 14.0, "min": 14.0}   # 먼 갈고리(상점): 대시 방향 둘레(반각 cone) range 안의 적에게 걸려 몸 앞 stop 까지, 많아도 max 만큼 끌려간다. 이미 붙어 있으면(min) 보통 대시. 대시 시간은 그대로 (임시값)
const NOTCH := {"k": [0.03, 0.05], "max": 8}                         # 방패 자국(상점): 방패로 막은 탄 하나마다 그 차징 참격의 피해 (max 개까지, 임시값)
const FEAST := {"r": 1.2, "dmg": 34.0, "max": 8, "back": 0.3}         # 진화 피의 연회

var stats := {"speed": 154.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.7}
var quotes := {"win": "\"다 갚아 줬어. 이제 그 바보만 찾으면 돼.\"", "lose": "\"안 잊어. 누가 때렸는지 전부 기억해 뒀으니까.\""}
var info := {
	"world": "빙하 성채 외곽의 별장",
	"intro": "지크린데와 함께 용살자라 불리는 사냥꾼. 어릴 때 난폭한 떠돌이 용들에게 고향 마을을 잃고, 단둘이 살아남아 용을 베어 왔다. 균열의 목소리에 홀려 용의 둥지에서 모두를 없애려 했다가, 쓰러지고서야 제정신을 찾았다. 자신을 홀린 하늘에 앙갚음하고, 또 말없이 나가 버린 지크린데를 붙잡으러 나선다. 질투가 많은 것은 원래 성격이라 하나도 안 나았다.",
	"trait": "사슬로 파고들어 휩쓸고, 방패 뒤에서 힘을 모아 크게 벤다. 스치고 막아 낸 탄은 원한이 되어 그 한 번에 실린다.",
	"skills": [
		["기본 공격", "톱날 검기. 세 줄기가 저마다 다른 적을 쫓아 휘어 난다. 집중(저속) 중에는 쏘지 않는다."],
		["보조", "톱날 참격. 평소에는 가까운 적을 대검으로 벤다. 집중하는 동안 힘을 모으고, 떼는 순간 모은 만큼 넓고 세게 벤다. 가득 모으면 크게 쓸고 되돌아오며 한 번 더 벤다. 닿는 적이 없으면 잠깐 쥐고 기다린다."],
		["고유", "원한. 탄이 스치거나 대시로 피하거나 방패로 막으면 쌓이고, 맞으면 단숨에 가득 찬다. 가득하면 다음 차징 참격이 거세지고, 맞은 적마다 가시가 터진다. 지나간 자리의 탄도 지운다."],
		["버스트", "둘만의 세계. 가시 장미 울타리가 솟아 탄을 막고, 모든 적을 사슬로 묶은 뒤 한 번에 벤다. 화면의 탄이 모두 지워진다."],
		["대시", "사슬. 갈고리를 걸고 끌려간다. 빠를수록 멀리 간다. 갈고리는 길 위의 적을 낚아채고 닿은 탄을 깬다. 도착한 곳에 적이 있으면 갈고리를 돌려 휩쓸고, 다음에 힘을 모을 때 앞에 짧은 방패가 선다."],
	],
}

func upgrades() -> Array:
	return [
		# id 는 처음 만들 때 이름 그대로 둔다 (이미 적힌 카드 도감과 이어지게)
		{"id": "onehook", "branch": "기본 · 변형", "name": "외톱날", "max": 1, "cat": "atk", "excl": ["fivehooks"],
			"desc": func(_lv): return "검기 셋 대신 큰 검기 하나를 날린다(피해 %d, 적 %d명 꿰뚫음)." % [ONE.dmg, ONE.pen + 1]},
		{"id": "fivehooks", "branch": "기본 · 변형", "name": "다섯 톱날", "max": 1, "cat": "atk", "excl": ["onehook"],
			"desc": func(_lv): return "작은 검기를 %d개씩 날린다(하나 피해 %d%%)." % [FIVE.n, roundi(FIVE.k * 100.0)]},
		{"id": "barbs", "branch": "기본", "name": "박힌 톱니", "max": 2, "cat": "atk",
			"desc": func(lv): return "검기에 %d번 베인 적은 박힌 톱니가 터진다(피해 %d). 약한 적은 %d초 묶인다." % [BARB.need, BARB.dmg, BARB.stun] if lv == 1 \
				else "터질 때 둘레에 가시가 돋고(피해 %d), 그 적은 %d초 동안 받는 피해 +%d%%." % [BARB.splash, BARB.t, roundi(BARB.vuln * 100.0)]},
		{"id": "sawspin", "branch": "보조 · 변형", "name": "휘도는 톱날", "max": 1, "cat": "atk", "excl": ["sawdrop"],
			"desc": func(_lv): return "평소 참격 대신 대검이 둘레를 쉬지 않고 돈다(반지름 %d, 초당 피해 %d). 차징 참격은 둘레를 한 바퀴 벤다(거리 -%d%%)." % [SPIN.r, roundi(SPIN.dmg / SPIN.tick), roundi((1.0 - SPIN.rk) * 100.0)]},
		{"id": "sawdrop", "branch": "보조 · 변형", "name": "내리찍는 대검", "max": 1, "cat": "atk", "excl": ["sawspin"],
			"desc": func(_lv): return "참격이 앞으로 길게 내리찍기가 된다(길이 %d, 피해 %d. 조금 느리다). 차징 참격은 길이 %d까지 닿고 피해 +%d%%." % [DROP.L, DROP.dmg, DROP.L1, roundi((DROP.k - 1.0) * 100.0)]},
		{"id": "sawedge", "branch": "보조", "name": "벼린 톱날", "max": 2, "cat": "atk",
			"desc": func(lv): return "참격과 차징 참격의 피해 +%d%%." % roundi((EDGE.k - 1.0) * 100.0) if lv == 1 else "참격에 맞은 적은 %d초 동안 피를 흘린다(초당 피해 %d)." % [EDGE.t, EDGE.dps]},
		{"id": "fester", "branch": "고유", "name": "곪은 원한", "max": 2, "cat": "atk",
			"desc": func(lv): return "원한이 %d%% 빨리 쌓인다." % roundi((1.0 / FESTER.need - 1.0) * 100.0) if lv == 1 \
				else "원한을 실은 참격의 피해 +%d%%, 가시가 더 넓게 터진다." % roundi((FESTER.k - 1.0) * 100.0)},
		{"id": "ember", "branch": "고유", "name": "질투의 불씨", "max": 2, "cat": "atk",
			"desc": func(lv): return "쌓인 원한만큼 검기 피해가 오른다(가득하면 +%d%%)." % roundi(JEAL.k * 100.0) if lv == 1 else "원한이 가득한 동안 힘이 %d%% 빨리 모인다." % roundi((JEAL.t - 1.0) * 100.0)},
		{"id": "cage", "branch": "버스트 · 변형", "name": "가시 새장", "max": 1, "cat": "atk", "excl": ["waltz"],
			"desc": func(_lv): return "적을 %d초 더 묶는다. 다 벤 뒤에도 양옆 울타리가 %d초 남아 닿은 탄을 지운다." % [CAGE.hold, CAGE.stay]},
		{"id": "waltz", "branch": "버스트 · 변형", "name": "붉은 왈츠", "max": 1, "cat": "atk", "excl": ["cage"],
			"desc": func(_lv): return "마지막 베기가 %d번으로 이어진다(한 번 피해 %d%%)." % [WALTZ.n, roundi(WALTZ.k * 100.0)]},
		{"id": "reel", "branch": "대시", "name": "사슬 되감기", "max": 2, "cat": "atk",
			"desc": func(lv): return "대시로 적을 낚아채면 다음 대시가 %d%% 빨리 돌아온다." % roundi((1.0 - REEL.cd) * 100.0) if lv == 1 else "도착한 자리의 회전이 넓어지고(반지름 %d), 방패가 %.1f초 더 버틴다." % [REEL.r, REEL.t]},
		{"id": "rosevine", "branch": "대시 · 변형", "name": "장미 덩굴길", "max": 1, "cat": "atk", "excl": ["kriemhild_farhook"],
			"desc": func(_lv): return "끌려간 길에 장미가 %d송이 남아 %.1f초 뒤 터진다(하나 피해 %d). 둘레의 탄도 지운다." % [VINE.n, VINE.wait, VINE.dmg]},
		# 진화: 박힌 톱니 + 벼린 톱날을 모두 최대로 모으면 나온다
		{"id": "evo_kriemhild", "branch": "진화", "name": "피의 연회", "max": 1, "cat": "atk", "evo": ["barbs", "sawedge"],
			"desc": func(_lv): return "원한을 실은 차징 참격이 둘레를 통째로 벤다. 그때 화면의 적 %d명까지 사슬이 걸려 피해 %d을 입고, 원한이 %d%% 돌아온다." % [FEAST.max, FEAST.dmg, roundi(FEAST.back * 100.0)]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "kriemhild_farhook", "branch": "대시 · 변형", "name": "먼 갈고리", "max": 1, "cat": "atk", "excl": ["rosevine"],
			"desc": func(_lv): return "대시하는 쪽(거리 %d 안)에 적이 있으면 갈고리가 그 적에게 걸려 바로 앞까지 끌려간다." % FARHOOK.range},
		{"id": "kriemhild_notch", "branch": "고유", "name": "방패 자국", "max": 2, "cat": "atk",
			"desc": func(lv): return ("방패가 막은 탄 하나마다 이어지는 차징 참격 피해 +%d%%(최대 +%d%%)." % [roundi(NOTCH.k[0] * 100.0), roundi(NOTCH.k[0] * NOTCH.max * 100.0)]) if lv == 1 \
				else "막은 탄 하나마다 차징 참격 피해 +%d%% → +%d%%(최대 +%d%%)." % [roundi(NOTCH.k[0] * 100.0), roundi(NOTCH.k[1] * 100.0), roundi(NOTCH.k[1] * NOTCH.max * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.2, "n": 0, "sw_cd": 0.4, "tick": 0.0, "grudge": 0.0, "full_t": 0.0, "gz": p.graze_n, "barb": {}, "bleed": {}, "arcs": [], "whirls": [], "drops": [], "links": [],
		"chg": 0.0, "foc": false, "hold": 0.0, "full_fx": 9.0, "sweeps": [], "spin": {}, "armed": false, "guard": 0.0, "guard_fx": 0.0,
		"dash_hit": {}, "roses": [], "wd": {}, "walls": 0.0, "side": 1.0, "spin_a": 0.0, "spin_on": 0.0, "aim": UP, "notch": 0}
	var k: Dictionary = p.kit
	k.draw_saw = func(c, s): _draw_saw(c, g, s)
	k.saw_hit = func(s, e): _saw_hit(g, p, s, e)
	g.on("playerHit", func(q, _b): if q == p: _add(p, _need(p) * GR.hit))

# ══ 도구
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

func _live(g, e) -> bool:
	return not e.dead and e.y > -4.0 and e.y < C.H and not (e.boss and (g.boss_invuln(e) or g.foe_away(e)))

func _strong(g):
	var best = null
	for e in g.foes:
		if not _live(g, e): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

func _fx(g, n: String, x: float, y: float, sc := 1.0, o := {}) -> void:
	var oo := {"sc": sc, "a": 1.0, "my": true}
	oo.merge(o, true)
	g._efx_local(n, x, y, oo)

func _clear(g, o: Vector2, r: float) -> void:
	for b in g.bul:
		if not b.dead and Vector2(b.x - o.x, b.y - o.y).length() < r + b.b.r: g.block_bullet(b)

## 가시가 터진다: 둘레의 적에게 피해
func _thorn(g, p, q: Vector2, r: float, dmg: float, src: String) -> void:
	_fx(g, "kriemhild-bloom", q.x, q.y, r / 46.0, {"under": true})
	for e in g.foes:
		if _live(g, e) and Vector2(e.x - q.x, e.y - q.y).length() < r + e.r: g.hurt(e, dmg, p.idx, src)

func _need(p) -> float:
	return GR.need * (FESTER.need if p.up.fester > 0 else 1.0)

func _full(p) -> bool:
	return p.kit.grudge >= _need(p)

func _add(p, v: float) -> void:
	var k: Dictionary = p.kit
	if _full(p): return
	k.grudge = minf(_need(p), k.grudge + v)
	if _full(p): k.full_t = 0.0

# ══ 기본 공격: 톱날 검기
func _saw(g, p, ang: float, dmg: float, o := {}) -> void:
	var k: Dictionary = p.kit
	if p.up.ember > 0: dmg *= 1.0 + JEAL.k * k.grudge / _need(p)
	k.n += 1
	var s := {"x": p.x, "y": p.y - 14.0, "ang": ang, "sp": SAW.sp, "dmg": dmg, "r": SAW.r, "turn": SAW.turn, "range": SAW.range, "life": SAW.life, "sc": SAW.sc,
		"seed": k.n % 6, "owner": p.idx, "src": "main", "draw": k.draw_saw, "on_hit": k.saw_hit}
	s.merge(o, true)
	g.add_shot(s)

## 가까운 적부터 차례로. 검기마다 다른 적을 노리고, 모자라면 되돌아온다
func _targets(g, p) -> Array:
	var a := []
	for e in g.foes:
		if e.dead or e.nohome or e.y < -4.0 or (e.boss and g.foe_away(e)): continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		if d < SAW.range: a.append([d, e.id])
	a.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	return a

func _fire(g, p) -> void:
	var tg := _targets(g, p)
	var one: bool = p.up.onehook > 0
	var five: bool = p.up.fivehooks > 0
	var n: int = 1 if one else (FIVE.n if five else SAW.n)
	var sq := 1.0      # 가까운 적에게는 덜 벌린다 (돌아 나가 빗나가지 않게)
	if not tg.is_empty(): sq = clampf((tg[0][0] - 40.0) / 100.0, 0.0, 1.0)
	for i in n:
		var o := {"lock": tg[i % tg.size()][1]} if not tg.is_empty() else {}
		if one: o.merge({"r": SAW.r * ONE.sc, "sc": SAW.sc * ONE.sc, "pen": ONE.pen, "bite": 3})
		elif five: o.merge({"r": SAW.r * FIVE.sc, "sc": SAW.sc * FIVE.sc})
		var u: float = i - (n - 1) / 2.0      # 옆으로 벌리고 바깥일수록 조금 뒤에서: 겹쳐 한 덩어리로 보이지 않게
		o.x = p.x + u * (FIVE.dx if five else SAW.dx) * lerpf(0.5, 1.0, sq)
		o.y = p.y - 14.0 + absf(u) * 5.0
		_saw(g, p, UP + u * (FIVE.spread if five else SAW.spread) * lerpf(0.45, 1.0, sq), ONE.dmg if one else SAW.dmg * (FIVE.k if five else 1.0), o)
	_sfx(g, "tick", 0.12, 0.4)

func _saw_hit(g, p, s: Dictionary, e) -> void:
	g.add_fx("hit", s.x, s.y)
	if p.up.barbs <= 0 or (e.boss and g.boss_invuln(e)): return
	var k: Dictionary = p.kit
	k.barb[e.id] = k.barb.get(e.id, 0) + s.get("bite", 1)
	if k.barb[e.id] < BARB.need: return
	k.barb.erase(e.id)
	_sfx(g, "pop", 0.06, 0.5)
	_fx(g, "kriemhild-cut", e.x, e.y, 0.45, {"rot": s.ang + 0.8, "over": true})
	g.stun(e, BARB.stun)
	if p.up.barbs >= 2:
		g.vuln(e, BARB.t, BARB.vuln)
		_thorn(g, p, Vector2(e.x, e.y), BARB.r, BARB.splash, "main")
	else: _fx(g, "kriemhild-bloom", e.x, e.y, 0.5, {"under": true})
	g.hurt(e, BARB.dmg, p.idx, "main")

func _draw_saw(c, g, s: Dictionary) -> void:
	var f: Dictionary = g.A.fx["kriemhild-saw"]
	var at := Vector2(s.x, s.y)
	D.fx_rot(c, f, D.loop_frame(g, f, s.seed), s.ang, s.x, s.y, Color(1, 1, 1, minf(1.0, s.t / 0.06)), s.sc * minf(1.0, 0.6 + s.t * 4.0))
	D.light(g, at, 15.0 * s.sc / SAW.sc, ROSE, 0.3)

# ══ 보조: 톱날 참격(평소) · 차징 참격(집중을 뗄 때)
func _cut_dmg(p) -> float:
	return EDGE.k if p.up.sawedge > 0 else 1.0

func _bleed(p, e) -> void:
	if p.up.sawedge >= 2: p.kit.bleed[e.id] = EDGE.t

func _near(g, p, r: float):
	return g.nearest(p.x, p.y, r)

func _spend(p) -> float:
	var k: Dictionary = p.kit
	k.grudge = _need(p) * FEAST.back if p.up.get("evo_kriemhild", 0) > 0 else 0.0
	return GR.k * (FESTER.k if p.up.fester >= 2 else 1.0)

## 모은 정도 u 의 차징 참격이 닿는 거리
func _reach(p, u: float) -> float:
	if p.up.sawdrop > 0: return lerpf(DROP.L, DROP.L1, u)
	return lerpf(CG.r0, CG.r1, u) * (SPIN.rk if p.up.sawspin > 0 else 1.0)

## 닿을 곳에 적이 있나 (있으면 가장 가까운 적)
func _in_reach(g, p, r: float):
	var e = _near(g, p, r + 40.0)
	return e if e != null and _live(g, e) and Vector2(e.x - p.x, e.y - p.y + 4.0).length() < r + e.r else null

func _thorns_on(g, p, list: Array) -> void:
	var tr: float = GR.tr * (FESTER.tr if p.up.fester >= 2 else 1.0)
	for q in list: _thorn(g, p, q, tr, GR.thorn, "kit")

## 평소 참격: 부채꼴로 한 번 벤다 (원한은 쓰지 않는다)
func _swing(g, p) -> void:
	var k: Dictionary = p.kit
	var tgt = _near(g, p, SW.seek + 30.0)
	k.aim = atan2(tgt.y - p.y, tgt.x - p.x) if tgt else UP
	var o := Vector2(p.x, p.y - 4.0)
	k.side = -k.side
	k.arcs.append({"t": 0.0, "a": k.aim, "s": k.side, "r": SW.r})
	var hit := false
	for e in g.foes:
		if not _live(g, e): continue
		var v := Vector2(e.x, e.y) - o
		var d: float = v.length()
		if d > SW.r + e.r or (d > e.r + 14.0 and absf(angle_difference(k.aim, v.angle())) > SW.half): continue
		hit = true
		_cut(g, p, e, SW.dmg * _cut_dmg(p))
	_sfx(g, "dash", 0.08, 0.45)
	if hit: g.shake = maxf(g.shake, 0.07)

func _cut(g, p, e, dmg: float) -> void:
	_bleed(p, e)
	g.hurt(e, dmg, p.idx, "sub")
	g.add_fx("hit", e.x, e.y)

## 차징 참격. u 는 모은 정도, wr 은 원한을 실었나, nt 는 방패 자국 수. 부르는 쪽(자기 기체)이 정한 값을 양쪽이 똑같이 쓴다
func _release(g, p, u: float, aim: float, wr: bool, nt := 0) -> void:
	var k: Dictionary = p.kit
	k.chg = 0.0
	k.hold = 0.0
	k.aim = aim
	k.side = -k.side
	k.sw_cd = maxf(k.sw_cd, CG.rest)
	var dmg: float = CG.dmg * u * _cut_dmg(p) * (_spend(p) if wr else 1.0)
	if p.up.kriemhild_notch > 0: dmg *= 1.0 + NOTCH.k[mini(p.up.kriemhild_notch, 2) - 1] * nt
	k.notch = 0
	_sfx(g, "dash", 0.05, 0.5 + 0.4 * u)
	if u >= 1.0 or wr: _sfx(g, "boom", 0.08, 0.35 + 0.15 * float(wr))
	g.shake = maxf(g.shake, 0.06 + 0.12 * u)
	if wr: _feast(g, p)
	if p.up.sawdrop > 0:
		_drop(g, p, aim, _reach(p, u), lerpf(DROP.w, DROP.w1, u) * (1.3 if wr else 1.0), dmg * DROP.k * (2.0 * CG.full if u >= 1.0 else 1.0), wr)
		return
	var round_: bool = p.up.sawspin > 0 or (wr and p.up.get("evo_kriemhild", 0) > 0)
	k.sweeps.append({"t": 0.0, "a": aim, "s": k.side, "r": _reach(p, u), "half": PI if round_ else lerpf(CG.h0, CG.h1, u), "dmg": dmg * (CG.full if u >= 1.0 else 1.0),
		"two": u >= 1.0, "wr": wr, "u": u, "h0": {}, "h1": {}})

## 쓸기의 진행: 칼이 있는 각(한가운데 기준 -half~half)
static func _blade(w: Dictionary) -> float:
	var f: float = clampf(w.t / CG.go, 0.0, 1.0)
	if w.two and w.t > CG.go + CG.stay: f = 1.0 - clampf((w.t - CG.go - CG.stay) / CG.back, 0.0, 1.0)
	return w.half * (1.0 - 2.0 * (0.5 + 0.5 * cos(PI * f)))      # 처음과 끝이 느린 흔들림(보스의 그네와 같다)

static func _sweep_len(w: Dictionary) -> float:
	return CG.go + (CG.stay + CG.back if w.two else 0.0)

func _update_sweeps(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var o := Vector2(p.x, p.y - 4.0)
	for w in k.sweeps:
		var b0: float = _blade(w)
		w.t += dt
		var b1: float = _blade(w)
		var second: bool = w.two and w.t > CG.go + CG.stay * 0.5
		var seen: Dictionary = w.h1 if second else w.h0
		var end: bool = w.t >= (_sweep_len(w) if second else CG.go)      # 다 쓸었으면 빠뜨린 적까지
		for e in g.foes:
			if seen.has(e.id) or not _live(g, e): continue
			var v := Vector2(e.x, e.y) - o
			var d: float = v.length()
			if d > w.r + e.r: continue
			var pad: float = asin(clampf(e.r / maxf(d, 1.0), 0.0, 1.0))
			var a: float = angle_difference(w.a, v.angle()) * w.s
			if d > e.r + 14.0:
				if absf(a) > w.half + pad: continue
				if not end and (a - pad > b1 if not second else a + pad < b1): continue
			seen[e.id] = true
			_cut(g, p, e, w.dmg)
			g.shake = maxf(g.shake, 0.08 + 0.08 * w.u)
			if w.wr and not second: _thorns_on(g, p, [Vector2(e.x, e.y)])
		if w.wr and absf(b1 - b0) > 0.0001:      # 원한을 실은 칼이 지나간 자리의 탄을 지운다
			var lo: float = minf(b0, b1) - 0.12
			var hi: float = maxf(b0, b1) + 0.12
			for b in g.bul:
				if b.dead: continue
				var v := Vector2(b.x, b.y) - o
				if v.length() > w.r + b.b.r: continue
				var a: float = angle_difference(w.a, v.angle()) * w.s
				if a > lo and a < hi: g.block_bullet(b)
	k.sweeps = k.sweeps.filter(func(w): return w.t < _sweep_len(w) + 0.22)

## 힘 모으기. 떼는 순간은 자기 기체에서 정하고 상대에게 알린다. 대시하는 동안에는 모은 힘을 그대로 쥐고 있다
func _update_charge(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.full_fx += dt
	k.guard_fx = maxf(0.0, k.guard_fx - dt)
	if p.dash_t > 0.0 or not k.wd.is_empty(): return
	if p.focus_in:
		if k.armed and k.spin.is_empty():      # 회전한 뒤 첫 차징: 앞쪽에 방패
			k.armed = false
			k.notch = 0
			k.guard = GD.t + (REEL.t if p.up.reel >= 2 else 0.0)
			_sfx(g, "pop", 0.05, 0.6)
		var c0: float = k.chg
		k.chg = minf(1.0, k.chg + dt / CG.t / maxf(p.mods.rate, 0.2) * (JEAL.t if p.up.ember >= 2 and _full(p) else 1.0))
		if c0 < 1.0 and k.chg >= 1.0:
			k.full_fx = 0.0
			_sfx(g, "tick", 0.1, 0.9)
		k.foc = true
		k.hold = CG.hold
		return
	if k.foc:
		k.foc = false
		if k.chg < CG.min: k.chg = 0.0
	if k.chg <= 0.0 or not k.spin.is_empty(): return      # 도는 갈고리가 멎은 뒤에 벤다
	k.hold -= dt
	if not p.local:
		if k.hold < -0.6: k.chg = 0.0      # 알림이 오지 않았다
		return
	var tgt = _in_reach(g, p, _reach(p, k.chg))
	if tgt == null and k.hold > 0.0: return
	var d := ["cut", k.chg, atan2(tgt.y - p.y, tgt.x - p.x) if tgt else UP, tgt != null and _full(p), k.notch]
	g.kit_tell(p, d)
	_release(g, p, d[1], d[2], d[3], d[4])

func on_kit(g, p, d: Array) -> void:
	if d[0] == "cut": _release(g, p, d[1], d[2], d[3], int(d[4]) if d.size() > 4 else 0)

## 앞쪽 방패: 호에 닿은 탄을 막고, 막은 만큼 원한이 쌓인다
func _update_guard(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.guard <= 0.0: return
	k.guard = maxf(0.0, k.guard - dt)
	for b in g.bul:
		if b.dead: continue
		var v := Vector2(b.x - p.x, b.y - p.y)
		var d: float = v.length()
		if d > GD.r + b.b.r or d < GD["in"] or absf(angle_difference(UP, v.angle())) > GD.half: continue
		g.block_bullet(b)
		_add(p, GR.block)
		if p.up.kriemhild_notch > 0: k.notch = mini(NOTCH.max, k.notch + 1)
		k.guard_fx = 0.14
		_sfx(g, "tick", 0.06, 0.5)

## 앞으로 길게 내리찍는다 (내리찍는 대검)
func _drop(g, p, aim: float, L: float, w: float, dmg: float, wr := false) -> void:
	var k: Dictionary = p.kit
	k.aim = aim
	var o := Vector2(p.x, p.y - 4.0)
	var end: Vector2 = o + Vector2.from_angle(aim) * L
	k.drops.append({"t": 0.0, "o": o, "a": aim, "L": L, "w": w})
	var got := []
	for e in g.foes:
		if not _live(g, e): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, o, end).distance_to(q) > w + e.r: continue
		got.append(q)
		_cut(g, p, e, dmg)
	_sfx(g, "dash", 0.08, 0.45)
	if not got.is_empty(): g.shake = maxf(g.shake, 0.07)
	if not wr: return
	for b in g.bul:
		if b.dead: continue
		var q := Vector2(b.x, b.y)
		if Geometry2D.get_closest_point_to_segment(q, o, end).distance_to(q) < w + b.b.r: g.block_bullet(b)
	_thorns_on(g, p, got)

## 진화 피의 연회: 화면의 적들에게 사슬을 건다
func _feast(g, p) -> void:
	if p.up.get("evo_kriemhild", 0) <= 0: return
	var n := 0
	for e in g.foes:
		if n >= FEAST.max: break
		if not _live(g, e): continue
		n += 1
		p.kit.links.append({"id": e.id, "x": e.x, "y": e.y, "t": 0.0, "life": 0.45})
		g.hurt(e, FEAST.dmg, p.idx, "sub")

func _update_sword(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for a in k.arcs: a.t += dt
	k.arcs = k.arcs.filter(func(a): return a.t < SW.t)
	for a in k.whirls: a.t += dt
	k.whirls = k.whirls.filter(func(a): return a.t < 0.46)
	for a in k.drops: a.t += dt
	k.drops = k.drops.filter(func(a): return a.t < 0.42)
	for l in k.links:
		l.t += dt
		var e = g._foe_by_id.get(l.id)
		if e and not e.dead:
			l.x = e.x
			l.y = e.y
	k.links = k.links.filter(func(l): return l.t < l.life)
	for eid in k.bleed.keys():
		if not k.bleed.has(eid): continue
		var e = g._foe_by_id.get(eid)
		k.bleed[eid] -= dt
		if e == null or e.dead or k.bleed[eid] <= 0.0: k.bleed.erase(eid)
		elif _live(g, e): g.hurt(e, EDGE.dps * dt, p.idx, "sub")
	_update_sweeps(g, p, dt)
	_update_charge(g, p, dt)
	_update_guard(g, p, dt)
	_update_spin(g, p, dt)
	# 평소 참격: 힘을 모으거나 쥐고 있거나 크게 쓰는 동안에는 쉰다
	var on: bool = p.dash_t <= 0.0 and p.firing and k.wd.is_empty() and not p.focus_in and k.chg <= 0.0 and k.spin.is_empty() and k.sweeps.is_empty()
	k.spin_on = clampf(k.spin_on + dt * (6.0 if on and p.up.sawspin > 0 else -6.0), 0.0, 1.0)
	k.spin_a += dt * 13.0
	k.sw_cd = maxf(0.0, k.sw_cd - dt / maxf(p.mods.rate, 0.2))
	if not on: return
	if p.up.sawspin > 0:
		k.tick -= dt / maxf(p.mods.rate, 0.2)
		if k.tick > 0.0: return
		k.tick = SPIN.tick
		var o := Vector2(p.x, p.y - 4.0)
		var hit := false
		for e in g.foes:
			if not _live(g, e) or Vector2(e.x - o.x, e.y - o.y).length() > SPIN.r + e.r: continue
			hit = true
			_bleed(p, e)
			g.hurt(e, SPIN.dmg * _cut_dmg(p), p.idx, "sub")
		if hit: _sfx(g, "tick", 0.1, 0.35)
		return
	if k.sw_cd > 0.0: return
	if p.up.sawdrop > 0:
		var tgt = _near(g, p, DROP.L)
		if tgt == null: return
		k.sw_cd = DROP.gap
		_drop(g, p, atan2(tgt.y - p.y, tgt.x - p.x), DROP.L, DROP.w, DROP.dmg * _cut_dmg(p))
	elif _near(g, p, SW.seek):
		k.sw_cd = SW.gap
		_swing(g, p)

# ══ 대시: 사슬에 끌려간다
## 도착점: 그 순간의 이동 빠르기에 비례한 거리 (저속이면 짧게, 가속 구역이나 빨라진 상태에서는 멀리)
func dash_target(g, p, to: Vector2) -> Vector2:
	if to == p.dash_from: return to
	if p.up.kriemhild_farhook > 0:
		var at = _hook_at(g, p, (to - p.dash_from).normalized())
		if at != null: return at
	var sp: float = (p.def.stats.focus_speed if p.focus_in else p.def.stats.speed) * p.zone_sp * p.kit_sp * p.mods.spd * p.cm.slow
	return p.dash_from + (to - p.dash_from).normalized() * C.DASH.dist * clampf(sp / CH.base, CH.lo, CH.hi)

## 먼 갈고리: 대시 방향에 있는 가장 가까운 적의 바로 앞. 걸 적이 없거나 이미 붙어 있으면 null
func _hook_at(g, p, dir: Vector2):
	var best = null
	var bd: float = FARHOOK.range
	for e in g.foes:
		if not _live(g, e): continue
		var v: Vector2 = Vector2(e.x, e.y) - p.dash_from
		var d: float = v.length() - e.r - FARHOOK.stop
		if d < FARHOOK.min or v.length() - e.r > bd or absf(dir.angle_to(v)) > FARHOOK.cone: continue
		bd = v.length() - e.r
		best = p.dash_from + v.normalized() * minf(d, FARHOOK.max)
	return best

func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_hit = {}
	_sfx(g, "dash", 0.05, 0.5)
	if p.up.rosevine > 0:
		for i in VINE.n:
			var q: Vector2 = p.dash_from.lerp(p.dash_to, float(i) / maxf(VINE.n - 1, 1))
			k.roses.append({"x": q.x, "y": q.y, "t": -0.08 * i})
			_fx(g, "kriemhild-rose", q.x, q.y, 0.8, {"under": true, "sp": 1.2 / (VINE.wait + 0.08 * i)})

## 도착한 자리 가까이에 적이 있으면 갈고리를 그대로 돌린다
func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	var r: float = REEL.r if p.up.reel >= 2 else WH.r
	if _in_reach(g, p, r) == null: return
	k.armed = true
	k.spin = {"t": 0.0, "r": r, "a": (p.dash_to - p.dash_from).angle(), "hit": {}}
	_sfx(g, "dash", 0.05, 0.6)

func _update_spin(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var w: Dictionary = k.spin
	if w.is_empty(): return
	var o := Vector2(p.x, p.y - 4.0)
	var da: float = TAU * WH.turns * dt / WH.t
	var a0: float = w.a
	w.t += dt
	w.a += da
	for e in g.foes:
		if w.hit.has(e.id) or not _live(g, e): continue
		var v := Vector2(e.x, e.y) - o
		var d: float = v.length()
		if d > w.r + e.r: continue
		var pad: float = asin(clampf(e.r / maxf(d, 1.0), 0.0, 1.0))
		if d > e.r + 8.0 and fposmod(v.angle() - a0 + pad, TAU) > da + pad * 2.0: continue
		w.hit[e.id] = true
		_bleed(p, e)
		g.hurt(e, WH.dmg, p.idx, "dash")
		g.add_fx("hit", e.x, e.y)
		g.shake = maxf(g.shake, 0.1)
	for b in g.bul:      # 사슬과 갈고리에 닿은 탄이 깨진다
		if b.dead: continue
		var v := Vector2(b.x, b.y) - o
		var d: float = v.length()
		if d > w.r + 6.0 + b.b.r: continue
		var pad: float = asin(clampf((b.b.r + 5.0) / maxf(d, 1.0), 0.0, 1.0))
		if fposmod(v.angle() - a0 + pad, TAU) <= da + pad * 2.0: g.block_bullet(b)
	if w.t >= WH.t: k.spin = {}

func _update_dash(g, p, _dt: float) -> void:
	var k: Dictionary = p.kit
	if p.dash_t > 0.0:
		var b := Vector2(p.x, p.y)
		var tip: Vector2 = p.dash_to + (p.dash_to - p.dash_from).normalized() * CH.tip
		for q in g.bul:      # 앞에 건 사슬과 갈고리에 닿은 탄은 깨진다. 대시로 피한 탄으로 친다(버스트 게이지·원한)
			if q.dead: continue
			var at := Vector2(q.x, q.y)
			if Geometry2D.get_closest_point_to_segment(at, b, tip).distance_to(at) > CH.bw + q.b.r: continue
			g.dash_dodge(p, q)
			g.block_bullet(q)
		for e in g.foes:
			if k.dash_hit.has(e.id) or not _live(g, e): continue
			var q := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q, p.dash_from, b).distance_to(q) > CH.w + e.r: continue
			if k.dash_hit.is_empty() and p.up.reel > 0: p.dash_cd *= REEL.cd
			k.dash_hit[e.id] = true
			g.stun(e, CH.stun)
			g.hurt(e, CH.dmg, p.idx, "dash")
			_fx(g, "kriemhild-cut", e.x, e.y, 0.4, {"rot": (p.dash_to - p.dash_from).angle() + 0.9, "over": true})
			_sfx(g, "pop", 0.06, 0.5)
	for r in k.roses:
		r.t += _dt
		if r.t < VINE.wait: continue
		r.done = true
		_thorn(g, p, Vector2(r.x, r.y), VINE.r, VINE.dmg, "dash")
		_clear(g, Vector2(r.x, r.y), VINE.r)
		_sfx(g, "pop", 0.05, 0.4)
	k.roses = k.roses.filter(func(r): return not r.has("done"))

# ══ 버스트: 둘만의 세계
func burst(g, p) -> void:
	var hold: float = WD.hold * p.mods.bdur + (CAGE.hold if p.up.cage > 0 else 0.0)
	p.kit.wd = {"t": 0.0, "hold": hold, "tick": 0.0, "i": 0, "n": WALTZ.n if p.up.waltz > 0 else 1, "x": p.x, "y": 130.0, "ends": 0.0}
	p.kit.walls = maxf(p.kit.walls, 0.01)
	_sfx(g, "cutin", 0.1, 0.5)

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.walls > 0.0 and k.wd.is_empty(): k.walls = maxf(0.0, k.walls - dt)
	if k.walls > 0.0 and k.wd.is_empty() and k.walls > 0.3: _wall_clear(g)
	var d: Dictionary = k.wd
	if d.is_empty(): return
	d.t += dt
	p.inv = maxf(p.inv, 0.1)
	var e = _strong(g)
	if e:
		d.x = clampf(e.x, WD.wall + 20.0, C.W - WD.wall - 20.0)
		d.y = clampf(e.y, 40.0, C.H - 80.0)
	if d.t > WD.go * 0.6:
		_wall_clear(g)
		_clear(g, Vector2(p.x, p.y), WD.ring)
	var cut_t: float = WD.go + d.hold
	if d.t > WD.go and d.t < cut_t:
		d.tick -= dt
		if d.tick <= 0.0:
			d.tick += WD.tick
			var n := 0
			for f in g.foes:
				if not _live(g, f) or n >= WD.max: continue
				n += 1
				g.stun(f, WD.tick + 0.15)
				g.slow(f, WD.tick + 0.15, 0.6)
				g.hurt(f, WD.dot, p.idx, "burst")
			if n > 0: _sfx(g, "tick", 0.1, 0.4)
	while d.i < d.n and d.t >= cut_t + d.i * WALTZ.gap:
		_final(g, p, d)
		d.i += 1
		d.ends = d.t
	if d.i >= d.n and d.t >= d.ends + WD.tail:
		k.wd = {}
		k.walls = CAGE.stay if p.up.cage > 0 else 0.3

func _wall_clear(g) -> void:
	for b in g.bul:
		if not b.dead and (b.x < WD.wall + b.b.r or b.x > C.W - WD.wall - b.b.r): g.block_bullet(b)

func _final(g, p, d: Dictionary) -> void:
	var kk: float = WALTZ.k if d.n > 1 else 1.0
	var main = _strong(g)
	for f in g.foes:
		if not _live(g, f): continue
		g.hurt(f, (WD.final if f == main else WD.rest) * kk, p.idx, "burst")
		if f != main: _fx(g, "kriemhild-cut", f.x, f.y, 0.55, {"rot": -0.7, "over": true})
	g.clear_all()
	var a0: float = [-0.75, 0.75, 0.0][d.i % 3]
	for j in 3 if d.n == 1 else 1:
		_fx(g, "kriemhild-cut", d.x, d.y, 1.9 - 0.25 * j, {"rot": a0 + [0.0, 1.5, 0.75][j], "over": true})
	_fx(g, "kriemhild-bloom", d.x, d.y, 2.3 if d.n == 1 else 1.7, {"over": true})
	g.shake = maxf(g.shake, 0.65 if d.i == d.n - 1 else 0.35)
	g.flash = maxf(g.flash, 0.18 if d.i == d.n - 1 else 0.08)
	_sfx(g, "boom", 0.05, 0.9)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if p.graze_n != k.gz:
		if p.graze_n > k.gz: _add(p, p.graze_n - k.gz)
		k.gz = p.graze_n
	k.full_t += dt
	k.cd -= dt
	if not p.firing or p.focus_in: k.cd = maxf(k.cd, 0.0)      # 힘을 모으는 동안에는 쏘지 않는다
	elif k.cd <= 0.0:
		k.cd += SAW.gap * p.mods.rate
		_fire(g, p)
	_update_sword(g, p, dt)
	_update_dash(g, p, dt)
	_update_burst(g, p, dt)

# ══ 그리기
## 사슬: a 에서 b 까지. 끝에 갈고리
static func _chain(c: CanvasItem, g, a: Vector2, b: Vector2, k := 1.0, hook := true, w := 8.0, hs := 0.8) -> void:
	var v := b - a
	if v.length() < 4.0: return
	D.strip(c, g.A.fx["strip-chain"], a, v.angle(), v.length(), w, 0.0, Color(1, 1, 1, k))
	if hook:
		var h: Dictionary = g.A.fx["kriemhild-hook"]
		D.fx_rot(c, h, D.loop_frame(g, h), v.angle(), b.x, b.y, Color(1, 1, 1, k), hs)

## 적 아래: 버스트의 어둠, 양옆 가시 장미 울타리
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var d: Dictionary = k.wd
	var u := 0.0      # 울타리가 솟은 정도
	if not d.is_empty():
		u = clampf(d.t / WD.go, 0.0, 1.0)
		var out: float = clampf((d.t - d.ends) / WD.tail, 0.0, 1.0) if d.i >= d.n else 0.0
		c.draw_rect(Rect2(-20, -20, C.W + 40, C.H + 40), Color(0.09, 0.0, 0.03, 0.66 * u * (1.0 - out) * (1.0 if p.local else 0.4)))
		D.light(g, Vector2(d.x, d.y), 74.0, ROSE, 0.4 * u * (1.0 - out))      # 어둠 속에 남는 둘
		D.light(g, Vector2(p.x, p.y), 54.0, PALE, 0.35 * u * (1.0 - out))
	elif k.walls > 0.0: u = clampf(k.walls / 0.3, 0.0, 1.0)
	if u <= 0.0: return
	var e: float = 1.0 - pow(1.0 - u, 3.0)
	var w: float = WD.wall * 1.5
	var s: Dictionary = g.A.fx["strip-thorn"]
	var x: float = -w * 0.5 + (w * 0.5 + WD.wall * 0.42) * e
	for sd in 2:
		D.strip(c, s, Vector2(x if sd == 0 else C.W - x, -2.0), PI / 2.0, C.H + 4.0, w, 0.0, Color(1, 1, 1, 0.95), false, 0.7)
		D.halo(g, Vector2(WD.wall if sd == 0 else C.W - WD.wall, 0.0), PI / 2.0, C.H, 24.0, ROSE, 0.3 * e)

## 기체 아래: 쌓인 원한. 가시가 하나씩 돋고, 가득하면 붉게 달아오른다
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if p.gone or k.grudge <= 0.0: return
	var o := Vector2(p.x, p.y + 2.0)
	var f: float = k.grudge / _need(p)
	var full: bool = _full(p)
	var pop: float = maxf(0.0, 1.0 - k.full_t / 0.35) if full else 0.0
	var n := 12
	var r: float = 20.0 + 8.0 * pop
	D.ring(c, o, r, DARK, 0.4, 0.0, TAU, 1.0)
	D.ring(c, o, r, ROSE, 0.95 if full else 0.6, UP, UP + TAU * f, 2.0 if full else 1.5)
	for i in ceili(n * f):
		var a: float = UP + TAU * i / n + (g.time * 0.8 if full else 0.0)
		var v := Vector2.from_angle(a)
		D.streak(c, o + v.rotated(-0.16) * r, o + v * (r + 5.0 + 3.0 * float(full) + 5.0 * pop), ROSE if not full else PALE, 0.7 if not full else 1.0, 1.4)
	if full: D.light(g, o, 32.0 + 22.0 * pop, ROSE, 0.42 + 0.12 * sin(g.time * 7.0) + 0.5 * pop)

static var _tx: Texture2D
## 대검 그림(칼끝이 위). q 는 손잡이 쪽, rot 은 칼끝이 향하는 각
static func _sword(c: CanvasItem, q: Vector2, rot: float, sc: float, mod: Color) -> void:
	if _tx == null: _tx = load("res://assets/characters/kriemhild-sword.png")   # 붙들어 둬야 그리기 전에 풀리지 않는다
	var s := _tx.get_size() * 0.5 * sc
	c.draw_set_transform(q + D.off, rot + PI / 2.0, Vector2.ONE)
	c.draw_texture_rect(_tx, Rect2(-s.x / 2.0, -s.y, s.x, s.y), false, mod)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 차징 참격: 작으면 손에 쥔 대검으로, 클수록 사슬 끝에 매단 대검이 돈다. 궤적 그림은 반지름 100, 반각 1.25
static func _draw_sweep(c: CanvasItem, g, w: Dictionary, o: Vector2) -> void:
	var sl: Dictionary = g.A.fx["kriemhild-slash"]
	var sc: float = w.r / 100.0
	var hot := Color(1.3, 1.15, 1.15) if w.wr else Color.WHITE
	for j in 2 if w.two else 1:
		var t: float = w.t - (CG.go + CG.stay if j == 1 else 0.0)
		if t < 0.0: continue
		var fr: int = int(t / CG.go * 0.36 * sl.fps)      # 궤적 그림은 0.36초에 다 쓴다
		if fr >= sl.n: continue
		var s: float = w.s if j == 0 else -w.s
		if w.half > 2.0:      # 한 바퀴: 부채꼴 셋을 이어 붙인다
			for m in 3: D.fx_mat(c, sl, fr, Transform2D(w.a + TAU / 3.0 * m, Vector2(sc, sc * s), 0.0, o), hot)
		else: D.fx_mat(c, sl, fr, Transform2D(w.a, Vector2(sc, sc * s * w.half / 1.25), 0.0, o), hot)
	var out: float = 1.0 - clampf((w.t - _sweep_len(w)) / 0.14, 0.0, 1.0)
	if out <= 0.0: return
	var a: float = w.a + w.s * _blade(w)
	var d := Vector2.from_angle(a)
	var len: float = maxf(0.0, w.r - 104.0)
	if len > 6.0: _chain(c, g, o, o + d * (len + 6.0), out, false, 9.0)
	_sword(c, o + d * maxf(len, 6.0), a, 1.35, Color(1.35, 1.2, 1.2, out))
	D.halo(g, o, a, w.r, 34.0, ROSE, (0.55 if w.wr else 0.35) * out)

## 힘 모으기: 뒤로 젖힌 대검이 달아오르고, 지금 떼면 닿을 거리가 가는 호로 보인다. 앞쪽 방패
func _draw_charge(c: CanvasItem, g, p, o: Vector2) -> void:
	var k: Dictionary = p.kit
	if p.gone: return
	var al: float = 1.0 if p.local else 0.45
	if k.guard > 0.0:
		var gf: Dictionary = g.A.fx["kriemhild-guard"]
		var a: float = minf(1.0, k.guard / 0.25) * (1.0 if k.guard > 0.4 or fmod(k.guard, 0.12) > 0.05 else 0.55)
		D.fx_rot(c, gf, D.loop_frame(g, gf), 0.0, p.x, p.y, Color(1, 1, 1, a) if k.guard_fx <= 0.0 else Color(1.7, 1.6, 1.6, a), 1.0)
		D.light(g, Vector2(p.x, p.y - 18.0), 34.0, ROSE, 0.5 * a)
	for i in int(k.notch):   # 방패 자국: 막은 수만큼 방패 앞에 칼자국이 남는다 (참격이 나가면 사라진다)
		var nv := Vector2.from_angle(UP + (i - (k.notch - 1) / 2.0) * 0.22)
		D.streak(c, Vector2(p.x, p.y) + nv * (GD.r + 3.0), Vector2(p.x, p.y) + nv * (GD.r + 9.0), PALE, 0.9 * al, 1.6)
	if k.chg <= 0.02 or p.dash_t > 0.0: return
	var u: float = k.chg
	var full: bool = u >= 1.0
	var pop: float = maxf(0.0, 1.0 - k.full_fx / 0.3) if full else 0.0
	var ang: float = UP + 2.35 + (sin(g.time * 60.0) * 0.03 if full else 0.0)      # 오른쪽 뒤로 젖혀 든다
	var q := o + Vector2(7.0, 5.0)
	_sword(c, q, ang, 0.62 + 0.2 * u, Color(1.0 + 0.5 * u, 1.0 + 0.2 * u, 1.0 + 0.2 * u, minf(1.0, u * 5.0) * al))
	D.halo(g, q, ang, 48.0, 14.0 + 12.0 * u + 14.0 * pop, ROSE, (0.25 + 0.45 * u + 0.4 * pop) * al)
	# 닿을 거리
	var r: float = _reach(p, u)
	var half: float = 0.12 if p.up.sawdrop > 0 else (PI if p.up.sawspin > 0 else lerpf(CG.h0, CG.h1, u))
	var tgt = _in_reach(g, p, r)
	var ca: float = atan2(tgt.y - p.y, tgt.x - p.x) if tgt else UP
	D.ring(c, o, r, PALE if full else ROSE, (0.3 + 0.3 * float(full) + 0.4 * pop) * al, ca - half, ca + half, 1.0 + 1.5 * pop)
	# 기체 둘레의 모은 정도
	D.ring(c, o, 15.0, PALE if full else ROSE, 0.9 * al, UP, UP + TAU * u, 1.5 + 2.0 * pop)

## 기체 위: 대검, 사슬, 버스트
func draw_over(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var A: Dictionary = g.A.fx
	var o := Vector2(p.x, p.y - 4.0)
	var sl: Dictionary = A["kriemhild-slash"]
	for a in k.arcs:   # 톱날 대검: 그림은 반지름 100, 반각 1.25
		var sc: float = a.r / 100.0
		var fr: int = int(a.t / SW.t * sl.n)
		D.fx_mat(c, sl, fr, Transform2D(a.a, Vector2(sc, sc * a.s), 0.0, o))
		var f: float = clampf(a.t / 0.16, 0.0, 1.0)      # 휘두르는 칼
		var sa: float = 1.0 - clampf((a.t - 0.16) / 0.12, 0.0, 1.0)
		if sa > 0.0:
			var ha: float = a.a + a.s * SW.half * (2.0 * (1.0 - pow(1.0 - f, 2.0)) - 1.0)
			_sword(c, o + Vector2.from_angle(ha) * 6.0, ha, 1.3 * sc, Color(1.3, 1.2, 1.2, sa))
	var wh: Dictionary = A["kriemhild-whirl"]
	for a in k.whirls: D.fx_rot(c, wh, int(a.t / 0.46 * wh.n), a.a, o.x, o.y, Color.WHITE, a.r / 56.0)
	for w in k.sweeps: _draw_sweep(c, g, w, o)
	if not k.spin.is_empty():      # 도착한 자리에서 도는 갈고리
		var w: Dictionary = k.spin
		D.fx_rot(c, wh, mini(int(w.t / WH.t * wh.n), wh.n - 1), w.a, o.x, o.y, Color(1, 1, 1, 0.8), w.r / 56.0)
		_chain(c, g, o, o + Vector2.from_angle(w.a) * (w.r - 8.0), 1.0, true, 8.0, 0.95)
	_draw_charge(c, g, p, o)
	if k.spin_on > 0.0:   # 휘도는 톱날
		_sword(c, o + Vector2.from_angle(k.spin_a) * 4.0, k.spin_a, 0.95, Color(1.2, 1.1, 1.1, 0.9 * k.spin_on))
		D.fx_rot(c, wh, 5, k.spin_a, o.x, o.y, Color(1, 1, 1, 0.75 * k.spin_on), SPIN.r / 56.0 * (0.7 + 0.3 * k.spin_on))
	var ct: Dictionary = A["kriemhild-cut"]
	for a in k.drops:
		var da: float = 1.0 - clampf((a.t - 0.12) / 0.16, 0.0, 1.0)
		if da > 0.0:      # 길게 뻗으면 사슬 끝에 매단 대검으로 (소품을 너무 키우면 도트가 뭉갠다)
			var sw: float = minf(a.L / 66.0, 2.5)
			var dv := Vector2.from_angle(a.a)
			var ln: float = a.L - sw * 66.0
			if ln > 6.0: _chain(c, g, a.o, a.o + dv * (ln + 6.0), da, false, 9.0)
			_sword(c, a.o + dv * ln, a.a, sw, Color(1.3, 1.2, 1.2, da))
		var m: Vector2 = a.o + Vector2.from_angle(a.a) * a.L * 0.5
		D.fx_mat(c, ct, int(a.t / 0.42 * ct.n), Transform2D(a.a, Vector2(a.L / 160.0, a.w / 11.0), 0.0, m))
	for l in k.links:   # 홱 당기는 사슬
		_chain(c, g, o, Vector2(l.x, l.y), clampf((l.life - l.t) / 0.15, 0.0, 1.0), true, 7.0)
	if not p.gone and p.dash_t > 0.0:   # 앞에 건 갈고리에 끌려간다
		_chain(c, g, o, p.dash_to + (p.dash_to - p.dash_from).normalized() * CH.tip, 1.0, true, 8.0)
	var d: Dictionary = k.wd
	if d.is_empty() or d.i >= d.n: return
	# 버스트: 양옆 울타리에서 사슬이 뻗어 적을 묶는다. 벨 때가 가까우면 팽팽하게 떨린다
	var u: float = clampf((d.t - WD.go * 0.4) / (WD.go * 0.6), 0.0, 1.0)
	var near: float = clampf(1.0 - (WD.go + d.hold - d.t) / 0.4, 0.0, 1.0)
	var al: float = 1.0 if p.local else 0.5
	var n := 0
	for e in g.foes:
		if not _live(g, e) or n >= WD.max: continue
		n += 1
		var q := Vector2(e.x, e.y)
		for j in (4 if e.boss else 1):
			var left: bool = (j % 2 == 0) if e.boss else e.x < C.W / 2.0
			var a := Vector2(WD.wall * 0.6 if left else C.W - WD.wall * 0.6, q.y + ([-70.0, -46.0, 64.0, 88.0][j] if e.boss else -30.0) + sin(g.time * 50.0 + j) * 1.5 * near)
			_chain(c, g, a, a.lerp(q, u), al, true, 8.0 if e.boss else 6.0)
		if u >= 1.0: D.ring(c, q, e.r + 12.0 - 8.0 * near, ROSE, 0.8 * al, 0.0, TAU, 1.5)
	# 기체 둘레의 가시 고리: 이 안의 탄이 지워진다
	var pq := Vector2(p.x, p.y)
	var rr: float = WD.ring * u
	D.ring(c, pq, rr, ROSE, 0.6 * al, 0.0, TAU, 1.5)
	for i in 20:
		var v := Vector2.from_angle(TAU * i / 20.0 + g.time * 0.7)
		D.streak(c, pq + v.rotated(-0.1) * rr, pq + v * (rr + 7.0), PALE, 0.8 * al * u, 1.4)
