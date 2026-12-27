# 크림힐트 — 용살자 (보스였던 캐릭터). 제정신을 찾은 뒤, 자신을 홀린 하늘에 앙갚음하고 말없이 나간 지크린데를 뒤쫓는다.
# 키트: 사슬 갈고리 셋(저마다 다른 적을 쫓아가 문다) /
#       보조(평소에는 톱날 대검 참격, 집중하는 동안에는 사슬 투척만 나간다. 투척은 일렬로 꿰뚫고, 거두면서 한 번 더 꿰뚫는다) /
#       원한(탄이 스치거나 대시로 피할 때마다 쌓이고, 맞으면 단숨에 찬다. 가득하면 다음 보조 공격이 거세지고 맞은 자리마다 가시가 터진다) /
#       대시 사슬(앞으로 갈고리를 걸고 끌려간다. 길 위의 적을 낚아챈다) /
#       버스트 '둘만의 세계'(가시 장미 울타리가 화면을 둘러싸 탄을 막고, 모든 적을 사슬로 묶은 뒤 한 번에 벤다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 보스 것(kriemhild-*·strip-chain·strip-thorn)을 같이 쓴다.
# 그림(뒷모습 시트·컷인·아이콘·소품, 초상화 resolute·teary)은 Gemini 로 만든 임시본이다. 나중에 PixelLab 으로 다시 가공해 화풍을 통일한다.
# 양쪽 화면에서 똑같이 돈다: 모습은 각자 그리고 피해·묶기·취약은 g.hurt·g.stun·g.slow·g.vuln 이 호스트에서만 준다.
# 원한은 p.graze_n(양쪽이 아는 값)의 늘어난 만큼 각자 센다.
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

# ── 기본 공격: 사슬 갈고리. gap 초마다 n 개, 저마다 다른 적을 쫓는다 (임시값)
const HK := {"gap": 0.5, "n": 3, "dmg": 9.9, "sp": 360.0, "turn": 6.0, "range": 380.0, "life": 1.9, "spread": 0.5}
# ── 보조(평소) 톱날 참격: gap 초마다 r 안(부채꼴 반각 half)을 벤다. seek 안에 적이 없으면 기다린다 (임시값)
const SW := {"gap": 1.1, "dmg": 23.0, "r": 98.0, "half": 1.25, "seek": 128.0, "t": 0.42}
# ── 보조(집중) 사슬 투척: gap 초마다 가장 가까운 적 쪽으로 L 까지 던진다. 던질 때(out 초)와 거둘 때(back 초) 폭 w 의 적을 한 번씩 꿰뚫는다 (임시값)
const TH := {"gap": 1.6, "dmg": 9.0, "L": 430.0, "w": 9.0, "out": 0.24, "stay": 0.06, "back": 0.28}
# ── 고유 원한: 스침 하나에 1(대시로 피한 탄은 cfg DODGE.n). need 면 가득. 가득하면 다음 보조 공격이 피해 k 배(참격은 거리 r 배, 투척은 폭 w 배),
#    맞은 적마다 가시가 터져 둘레 tr 에 thorn, 지나간 자리의 탄을 지운다. hit 는 맞았을 때 차는 몫 (임시값)
const GR := {"need": 14.0, "k": 2.3, "r": 1.18, "w": 1.8, "thorn": 18.0, "tr": 34.0, "hit": 1.0}
# ── 대시 사슬: 끌려가는 길(폭 w)의 적을 낚아챈다. 졸개는 stun 초 묶인다 (임시값)
const CH := {"w": 17.0, "dmg": 22.0, "stun": 0.8}
# ── 버스트 둘만의 세계 (임시값). go 초 동안 울타리와 사슬이 뻗고, hold 초 동안 묶어 tick 초마다 dot. 마지막에 벤다(가장 강한 적 final, 나머지 rest).
#    wall 은 화면 양옆 울타리가 탄을 지우는 폭, ring 은 기체 둘레의 탄을 지우는 거리
const WD := {"go": 0.3, "hold": 1.5, "tick": 0.2, "dot": 13.0, "final": 235.0, "rest": 110.0, "tail": 0.7, "wall": 30.0, "ring": 58.0, "max": 12}

# ── 고유 강화 수치 (임시값)
const ONE := {"dmg": 33.0, "pen": 2, "sc": 1.6}                        # 외갈고리
const FIVE := {"n": 5, "k": 0.69}                                     # 다섯 갈고리
const BARB := {"need": 14, "dmg": 20.0, "stun": 1.0, "r": 42.0, "splash": 8.0, "vuln": 0.08, "t": 3.0}   # 미늘
const SPIN := {"tick": 0.25, "r": 68.0, "dmg": 8.0, "n": 3, "k": 0.6, "fan": 0.2}   # 휘도는 톱날 (집중: n 갈래, 한 갈래 k 배)
const DROP := {"gap": 1.5, "L": 165.0, "w": 17.0, "dmg": 38.0, "tk": 1.7, "tw": 2.2}   # 내리찍는 대검 (집중: 투척 간격은 gap 비율만큼 길고 피해 tk 배, 폭 tw 배)
const EDGE := {"k": 1.3, "t": 3.0, "dps": 9.0}                        # 벼린 톱날
const FESTER := {"need": 0.7, "k": 1.3, "tr": 1.35}                   # 곪은 원한
const JEAL := {"k": 0.18, "hook": 0.6}                                # 질투의 불씨
const CAGE := {"hold": 1.0, "stay": 3.0}                              # 가시 새장
const WALTZ := {"n": 3, "k": 0.46, "gap": 0.22}                       # 붉은 왈츠
const REEL := {"cd": 0.55, "r": 62.0, "dmg": 34.0}                    # 사슬 되감기
const VINE := {"n": 3, "wait": 0.4, "r": 28.0, "dmg": 20.0}           # 장미 덩굴길
const FEAST := {"r": 1.2, "dmg": 34.0, "max": 8, "back": 0.3}         # 진화 피의 연회

var stats := {"speed": 154.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.7}
var quotes := {"win": "\"다 갚아 줬어. 이제 그 바보만 찾으면 돼.\"", "lose": "\"안 잊어. 누가 때렸는지 전부 기억해 뒀으니까.\""}
var info := {
	"world": "빙하 성채 외곽의 별장",
	"intro": "지크린데와 함께 용살자라 불리는 사냥꾼. 어릴 때 난폭한 떠돌이 용들에게 고향 마을을 잃고, 단둘이 살아남아 용을 베어 왔다. 균열의 목소리에 홀려 용의 둥지에서 모두를 없애려 했다가, 쓰러지고서야 제정신을 찾았다. 자신을 홀린 하늘에 앙갚음하고, 또 말없이 나가 버린 지크린데를 붙잡으러 나선다. 질투가 많은 것은 원래 성격이라 하나도 안 나았다.",
	"trait": "탄이 스칠수록 원한이 쌓인다. 가득 찬 원한은 다음 대검이나 사슬에 실려 한 번에 터진다. 아슬아슬하게 피하고, 파고들어 갚아 준다.",
	"skills": [
		["기본 공격", "사슬 갈고리. 갈고리 셋이 저마다 다른 적을 쫓아가 문다."],
		["보조", "톱날 참격과 사슬 투척. 평소에는 가까운 적을 대검으로 크게 벤다. 집중(저속) 중에는 갈고리를 길게 내던져 한 줄로 꿰뚫고, 거두면서 한 번 더 꿰뚫는다."],
		["고유", "원한. 탄이 스치거나 대시로 피하면 쌓이고, 맞으면 단숨에 가득 찬다. 가득하면 다음 참격이나 투척이 훨씬 거세지고, 맞은 적마다 가시가 터진다. 지나간 자리의 탄도 지운다."],
		["버스트", "둘만의 세계. 가시 장미 울타리가 솟아 탄을 막고, 모든 적을 사슬로 묶은 뒤 한 번에 벤다. 화면의 탄이 모두 지워진다."],
		["대시", "사슬. 앞으로 갈고리를 걸고 끌려간다. 길 위의 적을 낚아채고, 약한 적은 잠시 묶인다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "onehook", "branch": "기본 · 변형", "name": "외갈고리", "max": 1, "cat": "atk", "excl": ["fivehooks"],
			"desc": func(_lv): return "갈고리 셋 대신 큰 갈고리 하나를 던진다(피해 %d, 적 %d명 꿰뚫음)." % [ONE.dmg, ONE.pen + 1]},
		{"id": "fivehooks", "branch": "기본 · 변형", "name": "다섯 갈고리", "max": 1, "cat": "atk", "excl": ["onehook"],
			"desc": func(_lv): return "갈고리를 %d개씩 던진다(하나 피해 %d%%)." % [FIVE.n, roundi(FIVE.k * 100.0)]},
		{"id": "barbs", "branch": "기본", "name": "미늘", "max": 2, "cat": "atk",
			"desc": func(lv): return "갈고리가 %d번 문 적은 사슬을 홱 당겨 뜯는다(피해 %d). 약한 적은 %d초 묶인다." % [BARB.need, BARB.dmg, BARB.stun] if lv == 1 \
				else "뜯을 때 둘레에 가시가 터지고(피해 %d), 뜯긴 적은 %d초 동안 받는 피해 +%d%%." % [BARB.splash, BARB.t, roundi(BARB.vuln * 100.0)]},
		{"id": "sawspin", "branch": "보조 · 변형", "name": "휘도는 톱날", "max": 1, "cat": "atk", "excl": ["sawdrop"],
			"desc": func(_lv): return "참격 대신 대검이 둘레를 쉬지 않고 돈다(반지름 %d, 초당 피해 %d). 집중 중에는 사슬을 %d갈래로 던진다(한 갈래 %d%%)." % [SPIN.r, roundi(SPIN.dmg / SPIN.tick), SPIN.n, roundi(SPIN.k * 100.0)]},
		{"id": "sawdrop", "branch": "보조 · 변형", "name": "내리찍는 대검", "max": 1, "cat": "atk", "excl": ["sawspin"],
			"desc": func(_lv): return "참격 대신 앞으로 길게 내리찍는다(길이 %d, 피해 %d). 집중 중에는 큰 갈고리를 던진다(피해 +%d%%, 폭 %.1f배). 둘 다 조금 느리다." % [DROP.L, DROP.dmg, roundi((DROP.tk - 1.0) * 100.0), DROP.tw]},
		{"id": "sawedge", "branch": "보조", "name": "벼린 톱날", "max": 2, "cat": "atk",
			"desc": func(lv): return "참격과 투척의 피해 +%d%%." % roundi((EDGE.k - 1.0) * 100.0) if lv == 1 else "참격이나 투척에 맞은 적은 %d초 동안 피를 흘린다(초당 피해 %d)." % [EDGE.t, EDGE.dps]},
		{"id": "fester", "branch": "고유", "name": "곪은 원한", "max": 2, "cat": "atk",
			"desc": func(lv): return "원한이 %d%% 빨리 쌓인다." % roundi((1.0 / FESTER.need - 1.0) * 100.0) if lv == 1 \
				else "원한을 실은 공격의 피해 +%d%%, 가시가 더 넓게 터진다." % roundi((FESTER.k - 1.0) * 100.0)},
		{"id": "ember", "branch": "고유", "name": "질투의 불씨", "max": 2, "cat": "atk",
			"desc": func(lv): return "쌓인 원한만큼 갈고리 피해가 오른다(가득하면 +%d%%)." % roundi(JEAL.k * 100.0) if lv == 1 else "원한이 가득한 동안 갈고리를 하나 더 던진다(피해 %d%%)." % roundi(JEAL.hook * 100.0)},
		{"id": "cage", "branch": "버스트 · 변형", "name": "가시 새장", "max": 1, "cat": "atk", "excl": ["waltz"],
			"desc": func(_lv): return "적을 %d초 더 묶는다. 다 벤 뒤에도 양옆 울타리가 %d초 남아 닿은 탄을 지운다." % [CAGE.hold, CAGE.stay]},
		{"id": "waltz", "branch": "버스트 · 변형", "name": "붉은 왈츠", "max": 1, "cat": "atk", "excl": ["cage"],
			"desc": func(_lv): return "마지막 베기가 %d번으로 이어진다(한 번 피해 %d%%)." % [WALTZ.n, roundi(WALTZ.k * 100.0)]},
		{"id": "reel", "branch": "대시", "name": "사슬 되감기", "max": 2, "cat": "atk",
			"desc": func(lv): return "대시로 적을 낚아채면 다음 대시가 %d%% 빨리 돌아온다." % roundi((1.0 - REEL.cd) * 100.0) if lv == 1 else "대시가 끝난 자리에서 대검을 한 바퀴 돌린다(반지름 %d, 피해 %d). 둘레의 탄도 지운다." % [REEL.r, REEL.dmg]},
		{"id": "rosevine", "branch": "대시 · 변형", "name": "장미 덩굴길", "max": 1, "cat": "atk",
			"desc": func(_lv): return "끌려간 길에 장미가 %d송이 남아 %.1f초 뒤 터진다(하나 피해 %d). 둘레의 탄도 지운다." % [VINE.n, VINE.wait, VINE.dmg]},
		# 진화: 미늘 + 벼린 톱날을 모두 최대로 모으면 나온다
		{"id": "evo_kriemhild", "branch": "진화", "name": "피의 연회", "max": 1, "cat": "atk", "evo": ["barbs", "sawedge"],
			"desc": func(_lv): return "원한을 실은 참격이 둘레를 통째로 벤다. 원한을 실은 공격마다 화면의 적 %d명까지 사슬이 걸려 피해 %d을 입고, 원한이 %d%% 돌아온다." % [FEAST.max, FEAST.dmg, roundi(FEAST.back * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.2, "n": 0, "sw_cd": 0.4, "tick": 0.0, "grudge": 0.0, "full_t": 0.0, "gz": p.graze_n, "barb": {}, "bleed": {}, "arcs": [], "whirls": [], "drops": [], "throws": [], "links": [],
		"dash_hit": {}, "roses": [], "wd": {}, "walls": 0.0, "side": 1.0, "spin_a": 0.0, "spin_on": 0.0, "aim": UP}
	var k: Dictionary = p.kit
	k.draw_hook = func(c, s): _draw_hook(c, g, s)
	k.hook_hit = func(s, e): _hook_hit(g, p, s, e)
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
	var oo := {"sc": sc, "a": 1.0}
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

# ══ 기본 공격: 사슬 갈고리
func _hook(g, p, ang: float, dmg: float, o := {}) -> void:
	var k: Dictionary = p.kit
	if p.up.ember > 0: dmg *= 1.0 + JEAL.k * k.grudge / _need(p)
	k.n += 1
	var s := {"x": p.x - 9.0, "y": p.y - 10.0, "ang": ang, "sp": HK.sp, "dmg": dmg, "r": 6.0, "turn": HK.turn, "range": HK.range, "life": HK.life, "sc": 0.62,
		"trail_len": 4, "seed": k.n % 4, "owner": p.idx, "src": "main", "draw": k.draw_hook, "on_hit": k.hook_hit}
	s.merge(o, true)
	g.add_shot(s)

## 가까운 적부터 차례로. 갈고리마다 다른 적을 노리고, 모자라면 되돌아온다
func _targets(g, p) -> Array:
	var a := []
	for e in g.foes:
		if e.dead or e.nohome or e.y < -4.0 or (e.boss and g.foe_away(e)): continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		if d < HK.range: a.append([d, e.id])
	a.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	return a

func _fire(g, p) -> void:
	var tg := _targets(g, p)
	var one: bool = p.up.onehook > 0
	var n: int = 1 if one else (FIVE.n if p.up.fivehooks > 0 else HK.n)
	var more: int = 1 if p.up.ember >= 2 and _full(p) else 0
	for i in n + more:
		var extra: bool = i >= n
		var o := {"lock": tg[i % tg.size()][1]} if not tg.is_empty() else {}
		var a: float = UP + (i - (n + more - 1) / 2.0) * HK.spread * (1.0 - 0.5 * p.focus)
		var dmg: float = ONE.dmg if one else HK.dmg * (FIVE.k if n == FIVE.n else 1.0)
		if extra: dmg = HK.dmg * JEAL.hook
		if one and not extra: o.merge({"r": 9.0, "sc": ONE.sc * 0.62, "pen": ONE.pen, "bite": 3})
		_hook(g, p, a, dmg, o)
	_sfx(g, "tick", 0.12, 0.4)

func _hook_hit(g, p, s: Dictionary, e) -> void:
	g.add_fx("hit", s.x, s.y)
	if p.up.barbs <= 0 or (e.boss and g.boss_invuln(e)): return
	var k: Dictionary = p.kit
	k.barb[e.id] = k.barb.get(e.id, 0) + s.get("bite", 1)
	if k.barb[e.id] < BARB.need: return
	k.barb.erase(e.id)
	k.links.append({"id": e.id, "x": e.x, "y": e.y, "t": 0.0, "life": 0.3})
	_sfx(g, "pop", 0.06, 0.5)
	g.stun(e, BARB.stun)
	if p.up.barbs >= 2:
		g.vuln(e, BARB.t, BARB.vuln)
		_thorn(g, p, Vector2(e.x, e.y), BARB.r, BARB.splash, "main")
	else: _fx(g, "kriemhild-bloom", e.x, e.y, 0.5, {"under": true})
	g.hurt(e, BARB.dmg, p.idx, "main")

func _draw_hook(c, g, s: Dictionary) -> void:
	var tr: Array = s.trail
	var at := Vector2(s.x, s.y)
	var h: Dictionary = g.A.fx["kriemhild-hook"]
	if tr.size() > 1:
		var pts := [at]
		pts.append_array(tr)
		for i in pts.size() - 1:
			var a: Vector2 = pts[i + 1]
			var v: Vector2 = pts[i] - a
			if v.length() > 1.0: D.strip(c, g.A.fx["strip-chain"], a, v.angle(), v.length() + 1.0, 6.5 * s.sc / 0.62, 0.0, Color(1, 1, 1, 1.0 - 0.24 * i))
	D.fx_rot(c, h, D.loop_frame(g, h, s.seed), s.ang, s.x, s.y, Color.WHITE, s.sc)
	D.light(g, at, 10.0 * s.sc / 0.62, ROSE, 0.45)

# ══ 보조: 톱날 참격(평소) · 사슬 투척(집중)
func _cut_dmg(p) -> float:
	return EDGE.k if p.up.sawedge > 0 else 1.0

func _bleed(p, e) -> void:
	if p.up.sawedge >= 2: p.kit.bleed[e.id] = EDGE.t

func _near(g, p, r: float):
	return g.nearest(p.x, p.y, r)

## 원한을 실어 벨 때인가: 가득하고, 닿을 곳에 적이 있다
func _wrath(g, p, tgt, r: float) -> bool:
	return _full(p) and tgt != null and _live(g, tgt) and Vector2(tgt.x - p.x, tgt.y - p.y + 4.0).length() < r * GR.r + tgt.r

func _spend(p) -> float:
	var k: Dictionary = p.kit
	k.grudge = _need(p) * FEAST.back if p.up.get("evo_kriemhild", 0) > 0 else 0.0
	return GR.k * (FESTER.k if p.up.fester >= 2 else 1.0)

func _thorns_on(g, p, list: Array) -> void:
	var tr: float = GR.tr * (FESTER.tr if p.up.fester >= 2 else 1.0)
	for q in list: _thorn(g, p, q, tr, GR.thorn, "kit")

## 부채꼴로 크게 벤다. 원한이 가득하면 거세진다. 진화하면 원한을 실은 베기는 둘레 전부
func _swing(g, p) -> void:
	var k: Dictionary = p.kit
	var tgt = _near(g, p, SW.seek + 30.0)
	k.aim = atan2(tgt.y - p.y, tgt.x - p.x) if tgt else UP
	var wr: bool = _wrath(g, p, tgt, SW.r)
	var evo: bool = wr and p.up.get("evo_kriemhild", 0) > 0
	var o := Vector2(p.x, p.y - 4.0)
	var R: float = SW.r * (GR.r if wr else 1.0) * (FEAST.r if evo else 1.0)
	var dmg: float = SW.dmg * _cut_dmg(p) * (_spend(p) if wr else 1.0)
	k.side = -k.side
	if evo: k.whirls.append({"t": 0.0, "r": R, "a": k.aim})
	else: k.arcs.append({"t": 0.0, "a": k.aim, "s": k.side, "r": R, "hot": wr})
	var got := []
	for e in g.foes:
		if not _live(g, e): continue
		var v := Vector2(e.x, e.y) - o
		var d: float = v.length()
		if d > R + e.r or (not evo and d > e.r + 14.0 and absf(angle_difference(k.aim, v.angle())) > SW.half): continue
		got.append(Vector2(e.x, e.y))
		_bleed(p, e)
		g.hurt(e, dmg, p.idx, "sub")
		g.add_fx("hit", e.x, e.y)
	_after(g, p, wr, got, o, R, k.aim, TAU if evo else SW.half)

## 사슬 투척: 가장 가까운 적 쪽으로 갈고리를 길게 던진다. 맞히는 일은 _update_throws 가 한다
func _throw(g, p, tgt) -> void:
	var k: Dictionary = p.kit
	k.aim = atan2(tgt.y - p.y, tgt.x - p.x)
	var wr: bool = _wrath(g, p, tgt, TH.L)
	var big: bool = p.up.sawdrop > 0
	var n: int = SPIN.n if p.up.sawspin > 0 else 1
	var dmg: float = TH.dmg * _cut_dmg(p) * (_spend(p) if wr else 1.0) * (DROP.tk if big else 1.0) * (SPIN.k if n > 1 else 1.0)
	for i in n:
		k.throws.append({"t": 0.0, "o": Vector2(p.x, p.y - 6.0), "a": k.aim + (i - (n - 1) / 2.0) * SPIN.fan, "dmg": dmg, "w": TH.w * (GR.w if wr else 1.0) * (DROP.tw if big else 1.0),
			"wr": wr, "out": {}, "in": {}, "sc": (1.35 if wr else 1.0) * (1.45 if big else 1.0) * (0.8 if n > 1 else 1.0)})
	_sfx(g, "dash", 0.08, 0.5)
	if wr:
		_sfx(g, "boom", 0.08, 0.35)
		g.shake = maxf(g.shake, 0.12)
		_feast(g, p)

## 갈고리 끝이 지금 얼마나 나가 있나
static func _reach(t: float) -> float:
	if t < TH.out: return TH.L * (1.0 - pow(1.0 - t / TH.out, 2.0))
	return TH.L * (1.0 - pow(clampf((t - TH.out - TH.stay) / TH.back, 0.0, 1.0), 2.0))

func _update_throws(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for h in k.throws:
		h.t += dt
		var d := Vector2.from_angle(h.a)
		var L: float = _reach(h.t)
		var going: bool = h.t < TH.out + TH.stay
		var seen: Dictionary = h.out if going else h["in"]
		for e in g.foes:
			if seen.has(e.id) or not _live(g, e): continue
			var v: Vector2 = Vector2(e.x, e.y) - h.o
			var al: float = v.dot(d)
			if al < -e.r or absf(v.cross(d)) > h.w + e.r or (al > L + e.r if going else al < L - e.r): continue
			seen[e.id] = true
			_bleed(p, e)
			g.hurt(e, h.dmg, p.idx, "sub")
			g.add_fx("hit", e.x, e.y)
			if h.wr and going: _thorns_on(g, p, [Vector2(e.x, e.y)])
		if h.wr and going:
			for b in g.bul:
				if b.dead: continue
				var v: Vector2 = Vector2(b.x, b.y) - h.o
				if v.dot(d) > 0.0 and v.dot(d) < L and absf(v.cross(d)) < h.w + b.b.r: g.block_bullet(b)
	k.throws = k.throws.filter(func(h): return h.t < TH.out + TH.stay + TH.back)

## 앞으로 길게 내리찍는다 (내리찍는 대검)
func _drop(g, p) -> void:
	var k: Dictionary = p.kit
	var tgt = _near(g, p, DROP.L + 20.0)
	k.aim = atan2(tgt.y - p.y, tgt.x - p.x) if tgt else UP
	var wr: bool = _wrath(g, p, tgt, DROP.L)
	var L: float = DROP.L * (GR.r if wr else 1.0)
	var w: float = DROP.w * (1.5 if wr else 1.0)
	var dmg: float = DROP.dmg * _cut_dmg(p) * (_spend(p) if wr else 1.0)
	var o := Vector2(p.x, p.y - 4.0)
	var end: Vector2 = o + Vector2.from_angle(k.aim) * L
	k.drops.append({"t": 0.0, "o": o, "a": k.aim, "L": L, "w": w})
	var got := []
	for e in g.foes:
		if not _live(g, e): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, o, end).distance_to(q) > w + e.r: continue
		got.append(q)
		_bleed(p, e)
		g.hurt(e, dmg, p.idx, "sub")
		g.add_fx("hit", e.x, e.y)
	if wr:
		for b in g.bul:
			if b.dead: continue
			var q := Vector2(b.x, b.y)
			if Geometry2D.get_closest_point_to_segment(q, o, end).distance_to(q) < w + b.b.r: g.block_bullet(b)
	_after(g, p, wr, got, o, 0.0, k.aim, 0.0)

## 벤 뒤: 소리·흔들림. 원한을 실었으면 가시와 탄 지우기, 진화의 사슬
func _after(g, p, wr: bool, got: Array, o: Vector2, R: float, a: float, half: float) -> void:
	_sfx(g, "dash", 0.08, 0.6 if wr else 0.45)
	if not got.is_empty(): g.shake = maxf(g.shake, 0.16 if wr else 0.07)
	if not wr: return
	_sfx(g, "boom", 0.08, 0.45)
	if R > 0.0:
		for b in g.bul:
			if b.dead: continue
			var v := Vector2(b.x, b.y) - o
			if v.length() < R + b.b.r and (v.length() < 18.0 or absf(angle_difference(a, v.angle())) < half): g.block_bullet(b)
	_thorns_on(g, p, got)
	_feast(g, p)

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
	_update_throws(g, p, dt)
	var on: bool = p.dash_t <= 0.0 and p.firing and k.wd.is_empty()
	var spin: bool = p.up.sawspin > 0 and not p.focus_in
	k.spin_on = clampf(k.spin_on + dt * (6.0 if on and spin else -6.0), 0.0, 1.0)
	k.spin_a += dt * 13.0
	k.sw_cd = maxf(0.0, k.sw_cd - dt / maxf(p.mods.rate, 0.2))
	if not on: return
	var big: bool = p.up.sawdrop > 0
	if p.focus_in:
		var far = _near(g, p, TH.L) if k.sw_cd <= 0.0 else null
		if far:
			k.sw_cd = TH.gap * (DROP.gap / SW.gap if big else 1.0)
			_throw(g, p, far)
		return
	if spin:
		k.tick -= dt / maxf(p.mods.rate, 0.2)
		if k.tick <= 0.0:
			k.tick = SPIN.tick
			var o := Vector2(p.x, p.y - 4.0)
			var hit := false
			for e in g.foes:
				if not _live(g, e) or Vector2(e.x - o.x, e.y - o.y).length() > SPIN.r + e.r: continue
				hit = true
				_bleed(p, e)
				g.hurt(e, SPIN.dmg * _cut_dmg(p), p.idx, "sub")
			if hit: _sfx(g, "tick", 0.1, 0.35)
		# 원한이 가득하면 도는 사이로 큰 베기가 한 번 나간다
		if k.sw_cd <= 0.0 and _wrath(g, p, _near(g, p, SW.seek), SW.r):
			k.sw_cd = SW.gap
			_swing(g, p)
	elif k.sw_cd <= 0.0 and _near(g, p, DROP.L if big else SW.seek):
		k.sw_cd = DROP.gap if big else SW.gap
		if big: _drop(g, p)
		else: _swing(g, p)

# ══ 대시: 사슬에 끌려간다
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_hit = {}
	_sfx(g, "dash", 0.05, 0.5)
	if p.up.rosevine > 0:
		for i in VINE.n:
			var q: Vector2 = p.dash_from.lerp(p.dash_to, float(i) / maxf(VINE.n - 1, 1))
			k.roses.append({"x": q.x, "y": q.y, "t": -0.08 * i})
			_fx(g, "kriemhild-rose", q.x, q.y, 0.8, {"under": true, "sp": 1.2 / (VINE.wait + 0.08 * i)})

func on_dash_end(g, p) -> void:
	if p.up.reel < 2: return
	var o := Vector2(p.x, p.y - 4.0)
	p.kit.whirls.append({"t": 0.0, "r": REEL.r, "a": UP})
	for e in g.foes:
		if _live(g, e) and Vector2(e.x - o.x, e.y - o.y).length() < REEL.r + e.r:
			_bleed(p, e)
			g.hurt(e, REEL.dmg, p.idx, "dash")
	_clear(g, o, REEL.r)

func _update_dash(g, p, _dt: float) -> void:
	var k: Dictionary = p.kit
	if p.dash_t > 0.0:
		var b := Vector2(p.x, p.y)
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
	if not p.firing: k.cd = maxf(k.cd, 0.0)
	elif k.cd <= 0.0:
		k.cd += HK.gap * p.mods.rate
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

## 기체 위: 대검, 사슬, 버스트
func draw_over(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var A: Dictionary = g.A.fx
	var o := Vector2(p.x, p.y - 4.0)
	var sl: Dictionary = A["kriemhild-slash"]
	for a in k.arcs:   # 톱날 대검: 그림은 반지름 100, 반각 1.25
		var sc: float = a.r / 100.0
		var fr: int = int(a.t / SW.t * sl.n)
		D.fx_mat(c, sl, fr, Transform2D(a.a, Vector2(sc, sc * a.s), 0.0, o), Color(1.25, 1.1, 1.1) if a.hot else Color.WHITE)
		if a.hot: D.fx_mat(c, sl, maxi(fr - 2, 0), Transform2D(a.a, Vector2(sc, sc * a.s) * 0.8, 0.0, o), Color(1, 1, 1, 0.7))
		var f: float = clampf(a.t / 0.16, 0.0, 1.0)      # 휘두르는 칼
		var sa: float = 1.0 - clampf((a.t - 0.16) / 0.12, 0.0, 1.0)
		if sa > 0.0:
			var ha: float = a.a + a.s * SW.half * (2.0 * (1.0 - pow(1.0 - f, 2.0)) - 1.0)
			_sword(c, o + Vector2.from_angle(ha) * 6.0, ha, 1.3 * sc, Color(1.3, 1.2, 1.2, sa))
	var wh: Dictionary = A["kriemhild-whirl"]
	for a in k.whirls: D.fx_rot(c, wh, int(a.t / 0.46 * wh.n), a.a, o.x, o.y, Color.WHITE, a.r / 56.0)
	if k.spin_on > 0.0:   # 휘도는 톱날
		_sword(c, o + Vector2.from_angle(k.spin_a) * 4.0, k.spin_a, 0.95, Color(1.2, 1.1, 1.1, 0.9 * k.spin_on))
		D.fx_rot(c, wh, 5, k.spin_a, o.x, o.y, Color(1, 1, 1, 0.75 * k.spin_on), SPIN.r / 56.0 * (0.7 + 0.3 * k.spin_on))
	var ct: Dictionary = A["kriemhild-cut"]
	for a in k.drops:
		var da: float = 1.0 - clampf((a.t - 0.12) / 0.16, 0.0, 1.0)
		if da > 0.0: _sword(c, a.o, a.a, a.L / 66.0, Color(1.3, 1.2, 1.2, da))
		var m: Vector2 = a.o + Vector2.from_angle(a.a) * a.L * 0.5
		D.fx_mat(c, ct, int(a.t / 0.42 * ct.n), Transform2D(a.a, Vector2(a.L / 160.0, a.w / 11.0), 0.0, m))
	for h in k.throws:   # 던진 갈고리: 거두는 동안에는 지금 기체 쪽으로 이어진다
		var tip: Vector2 = h.o + Vector2.from_angle(h.a) * _reach(h.t)
		if h.t >= TH.out + TH.stay: tip = tip.lerp(o, clampf((h.t - TH.out - TH.stay) / TH.back, 0.0, 1.0))
		_chain(c, g, o, tip, 1.0, true, 9.0 * h.sc, 1.05 * h.sc)
		D.halo(g, o, (tip - o).angle(), o.distance_to(tip), 20.0 * h.sc, ROSE, 0.6 if h.wr else 0.28)
	for l in k.links:   # 홱 당기는 사슬
		_chain(c, g, o, Vector2(l.x, l.y), clampf((l.life - l.t) / 0.15, 0.0, 1.0), true, 7.0)
	if not p.gone and p.dash_t > 0.0:   # 앞에 건 갈고리에 끌려간다
		_chain(c, g, o, p.dash_to + (p.dash_to - p.dash_from).normalized() * 12.0, 1.0, true, 8.0)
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
