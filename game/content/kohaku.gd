# 코하쿠 — 여우귀 무녀 (GDD 3.1). 외형은 확정, 전투 스타일과 수치는 초안·임시다.
# 캐릭터 파일 하나가 그 캐릭터의 능력치, 메인 샷, 서브웨폰, 버스트, 강화를 전부 가진다.
# 대사는 game/content/story/<id>.json 에 따로 있다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0

var id := "kohaku"
var name := "코하쿠"
var title := "여우귀 무녀"
var asset := "fox-shrine-maiden"     # assets/characters/ 파일 이름 앞부분
var color := Color("ff8ab8")
# 대시: 벚꽃잎을 남기며 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}
# 버스트 여우불이 가운데로 모이는 꺾임 (라디안/초, 임시값)
const BURST_PULL := 0.9
# 여우불이 날아드는 공격: range 기체에서 이 거리 안의 적을 노린다, go·back 날아가고 돌아오는 속도,
# dmg 한 번 들이받는 피해, rest 돌아온 뒤 다시 날아가기까지 (임시값. scripts/balance-sim.gd 의 dps near 로 맞춘다)
const FOX_SEEK := {"range": 120.0, "go": 300.0, "back": 340.0, "dmg": 8.0, "rest": 0.3}
# 기본 공격: 부적 gap 초마다 n 장, 장당 dmg (임시값)
const TAL := {"gap": 0.13, "n": 2, "dmg": 4.3}
# ── 고유 강화 수치 (전부 임시값)
# 갈래 부적: 맞으면 작은 부적 n 장(장당 dmg)이 뒤쪽 ±spread 로 갈라진다
const SPLIT := {"n": 2, "dmg": 1.2, "spread": 0.6}
# 대부적: gap 초마다 큰 부적 하나(dmg, 반지름 r, 꺾임 turn). 맞으면 둘레 blast_r 안의 다른 적에게 blast
const GREAT := {"gap": 0.39, "dmg": 34.0, "r": 7.0, "turn": 1.3, "blast_r": 24.0, "blast": 15.0}
# 봉인 부적: 한 적에게 need 장(2단계 need2 장)이 붙으면 dmg. keep 초 동안 안 맞으면 표식이 사라진다. 대부적 한 장은 big 장으로 친다.
# 2단계: 터질 때 둘레 spread_r 안의 적에게 표식 spread_n, 둘레 clear_r 안의 탄 clear_n 발 지움
const SEAL := {"need": 10, "need2": 8, "dmg": 14.0, "keep": 4.0, "big": 5, "spread_r": 32.0, "spread_n": 3, "clear_r": 20.0, "clear_n": 2}
# 여우불 행렬 2단계: 이웃한 여우불 사이 불줄이 주는 초당 피해
const LINK_DPS := 12.0
# 홀리는 불: 찾는 거리, 들러붙는 시간, 초당 피해 (다른 적이 없으면 한 적에 여럿이 붙는다)
const BEWITCH := {"range": 300.0, "t": 4.0, "dps": 14.0}
# 불꽃 결계: 불 하나가 탄을 지우는 간격, 도는 피해 배율, 불마다 위로 쏘는 불화살 간격
const WARD := {"cd": 2.0, "mul": 1.5, "bolt": 0.5}
# 번지는 여우불: 불씨 n 개(피해 dmg), 2단계 화상 burn_t 초 동안 초당 burn
const EMBER := {"n": 2, "dmg": 12.0, "burn_t": 3.0, "burn": 6.0}
# 되돌리는 꼬리: 버스트 한 번에 부적이 되는 탄 수, 한 장 피해
const RET := {"max": 40, "dmg": 6.0}
# 구미 강림: 지속 t 초, 몸 둘레 r 안의 탄을 지움, 부적 extra 장 더, 부적 피해 mul 배
const NINE := {"t": 6.0, "r": 34.0, "extra": 2, "mul": 1.3}
# 남은 꼬리: t 초 동안 반지름 R 을 돌며 닿은 적 초당 dps, 꼬리 하나가 clear_cd 초마다 탄 한 발 지움. 2단계 끝에 날아가는 피해 fly
const LINGER := {"t": 12.0, "R": 30.0, "dps": 40.0, "clear_cd": 1.0, "fly": 120.0}
# 여우 분신: 떠난 자리에 t 초 남아 부적을 쏜다(본체 발사 간격마다 한 장)
const DOUBLE := {"t": 1.5}
# 벚꽃 회오리: 나타나는 자리 반지름 r 의 탄을 지운다. 2단계 t 초 머물며 초당 dps
const STORM := {"r": 26.0, "t": 1.0, "dps": 60.0}
# 진화 '여우불 부적'(갈래 부적 + 여우불 행렬): 부적이 맞힌 적을 burn_t 초 동안 태운다(초당 burn, 겹치지 않는다).
# 갈라진 작은 부적은 여우불 불씨가 되어 피해 k 배, 맞은 적을 같이 태운다 (임시값)
const FOXCHARM := {"k": 1.5, "burn_t": 2.0, "burn": 10.0}
# ── 상점 카드 (extras)
# 꼬리 아끼기: 버스트의 아홉 불을 t 초 동안 곁에 두고, 대시할 때마다 n 개씩 부채꼴(사이 각 fan)로 날린다. 한 개의 초당 피해 dmg
const SAVED := {"t": 12.0, "all": 9, "n": 3, "fan": 0.2, "dmg": 300.0}
# 깜짝 부적: 순간이동으로 적의 몸에서 r 안에 나타나면 부적 n 장(단계마다)이 부채꼴로 붙는다. 한 장 dmg
const AMBUSH := {"r": 45.0, "n": [5, 9], "dmg": 6.0}
# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 158.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"해냈다. ……쿠로하, 이번엔 내가 데리러 갈게.\"", "lose": "\"아직이야. 한 번 더 갈게.\""}
# 타이틀 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "요괴의 산 하늘",
	"intro": "요괴의 산 여우 신사에서 손님과 아침과 축제를 맡는 흰 여우 무녀. 처음 보는 것은 오래 들여다보고, 누구에게나 먼저 웃는다. 찢어진 밤 혼자 균열을 막으러 간 쿠로하를 찾아, 그를 구하고 균열을 막으러 길을 나섰다.",
	"trait": "부적이 적을 따라가 조준이 서툴러도 꾸준히 맞힌다. 가까이 다가온 적에게는 여우불이 날아든다.",
	"skills": [
		["기본 공격", "유도 부적. 위력은 낮지만 가까운 적을 따라간다."],
		["보조", "여우불. 주위를 돌다가 가까이 온 적에게 날아가 들이받고 돌아온다. 도는 동안 닿는 적도 태운다. 저속 중에는 앞으로 모여 집중 사격한다."],
		["버스트", "구미. 아홉 갈래의 여우불이 부채꼴로 퍼졌다가 점차 가운데로 모이며, 적을 조금 따라간다. 지나는 길의 탄을 지운다."],
		["대시", "벚꽃잎을 흩뿌리며 그 자리에서 사라졌다가 도착점에 나타난다. 대시 중에는 무적이다."],
	],
}

# 런 중 강화 (고유 12장). desc(lv) 는 그 단계가 됐을 때의 효과. 효과는 p.up[id] 로 읽는다.
func upgrades() -> Array:
	return [
		{"id": "splitcharm", "branch": "기본 · 변형", "name": "갈래 부적", "max": 1, "cat": "atk", "excl": ["greatcharm"],
			"desc": func(_lv): return "부적이 맞으면 작은 부적 %d장으로 갈라져 다른 적을 쫓는다." % SPLIT.n},
		{"id": "greatcharm", "branch": "기본 · 변형", "name": "대부적", "max": 1, "cat": "atk", "excl": ["splitcharm"],
			"desc": func(_lv): return "부적을 모아 %.2f초마다 큰 부적 한 장(피해 %d). 맞으면 둘레가 터진다(%d)." % [GREAT.gap, GREAT.dmg, GREAT.blast]},
		{"id": "sealcharm", "branch": "기본", "name": "봉인 부적", "max": 2, "cat": "atk",
			"desc": func(lv): return "한 적에게 부적 %d장이 붙으면 봉인이 터진다(피해 %d)." % [SEAL.need, SEAL.dmg] if lv == 1 \
				else "봉인에 %d장이면 충분. 터지면 둘레 적에 표식이 옮고 탄 %d발을 지운다." % [SEAL.need2, SEAL.clear_n]},
		{"id": "foxparade", "branch": "보조", "name": "여우불 행렬", "max": 2, "cat": "atk",
			"desc": func(lv): return "곁을 도는 여우불 3개." if lv == 1 else "여우불 4개. 불과 불 사이 불줄이 닿은 적을 태운다(초당 %d)." % LINK_DPS},
		{"id": "bewitch", "branch": "보조 · 변형", "name": "홀리는 불", "max": 1, "cat": "atk", "excl": ["fireward"],
			"desc": func(_lv): return "여우불이 적에게 %.1f초 들러붙어 태운다(초당 %d). 더 멀리서 찾는다." % [BEWITCH.t, BEWITCH.dps]},
		{"id": "fireward", "branch": "보조 · 변형", "name": "불꽃 결계", "max": 1, "cat": "util", "excl": ["bewitch"],
			"desc": func(_lv): return "여우불이 날아가지 않고 곁을 지킨다: %d초에 탄 한 발씩 지우고, 불화살을 쏜다." % WARD.cd},
		{"id": "spreadflame", "branch": "보조", "name": "번지는 여우불", "max": 2, "cat": "atk",
			"desc": func(lv): return "여우불로 쓰러뜨린 적에게서 불씨 %d개가 튄다(피해 %d)." % [EMBER.n, EMBER.dmg] if lv == 1 \
				else "불씨에 맞은 적은 %d초 동안 탄다(초당 %d). 타다 쓰러지면 또 튄다." % [EMBER.burn_t, EMBER.burn]},
		{"id": "returntail", "branch": "버스트 · 변형", "name": "되돌리는 꼬리", "max": 1, "cat": "atk", "excl": ["ninetails", "kohaku_tails"],
			"desc": func(_lv): return "버스트로 지운 탄(최대 %d발)이 부적이 되어 적에게 돌아간다." % RET.max},
		{"id": "ninetails", "branch": "버스트 · 변형", "name": "구미 강림", "max": 1, "cat": "atk", "excl": ["returntail", "kohaku_tails"],
			"desc": func(_lv): return "버스트가 %d초 변신이 된다: 둘레 탄을 지우고 부적 %d장 더, 피해 %.1f배." % [NINE.t, NINE.extra, NINE.mul]},
		{"id": "lingertail", "branch": "버스트", "name": "남은 꼬리", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 꼬리 하나가 %d초 곁을 돌며 적을 태우고 탄을 지운다." % LINGER.t if lv == 1 \
				else "꼬리 둘. 끝나면 적에게 날아가 꿰뚫는다(피해 %d)." % LINGER.fly},
		{"id": "foxdouble", "branch": "대시 · 변형", "name": "여우 분신", "max": 1, "cat": "atk",
			"desc": func(_lv): return "순간이동하면 떠난 자리에 분신이 %.1f초 남아 부적을 쏜다." % DOUBLE.t},
		{"id": "sakurastorm", "branch": "대시", "name": "벚꽃 회오리", "max": 2, "cat": "util",
			"desc": func(lv): return "나타나는 자리(반지름 %d)의 탄을 지운다." % STORM.r if lv == 1 \
				else "회오리가 %d초 머물며 탄을 지우고 적에게 초당 %d." % [STORM.t, STORM.dps]},
		# 진화: 갈래 부적과 여우불 행렬을 모두 최대로 모으면 나온다
		{"id": "evo_kohaku", "branch": "진화", "cat": "atk", "name": "여우불 부적", "max": 1, "evo": ["splitcharm", "foxparade"],
			"desc": func(_lv): return "부적이 맞힌 적을 %d초 태운다(초당 %d). 갈라진 부적은 여우불 불씨가 되어 피해 %.1f배." % [FOXCHARM.burn_t, FOXCHARM.burn, FOXCHARM.k]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "kohaku_tails", "branch": "버스트 · 변형", "name": "꼬리 아끼기", "max": 1, "cat": "atk", "excl": ["returntail", "ninetails"],
			"desc": func(_lv): return "버스트의 아홉 불을 곁에 두었다가, %d초 안에 대시할 때마다 %d개씩 날린다." % [SAVED.t, SAVED.n]},
		{"id": "kohaku_ambush", "branch": "대시", "name": "깜짝 부적", "max": 2, "cat": "atk",
			"desc": func(lv): return "적 바로 곁에 나타나면 부적 %d장이 한꺼번에 붙는다(한 장 피해 %d)." % [AMBUSH.n[lv - 1], AMBUSH.dmg]},
	]

## 런 시작 때 한 번. 캐릭터 전용 상태는 p.kit 에 둔다.
func init(g, p) -> void:
	p.kit = {"fox_a": 0.0, "fox": [], "fire_cd": 0.0, "bolt_cd": 0.0, "ret": 0, "hit_n": 0, "shot_n": 0, "volley": 0, "ward_cd": [], "fs": [], "tails": [], "shown": true,
		"seal": {}, "burn": {}, "emb_hit": {}, "nine": 0.0, "linger": [], "linger_t": 0.0, "lt_a": 0.0, "clone": {}, "saved": 0, "saved_t": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 탄 그리기: 부적과 여우불 화살은 이펙트 시트를 진행 방향으로 돌려 그린다. 탄마다 시작 프레임을 달리해 한꺼번에 깜빡이지 않게 한다.
	k.draw_talisman = func(c, s):
		D.fx_rot(c, fxs.talisman, D.loop_frame(g, fxs.talisman, s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_bolt = func(c, s): D.fx_rot(c, fxs.foxbolt, D.loop_frame(g, fxs.foxbolt, s.seed), s.ang, s.x, s.y)
	k.draw_ember = func(c, s): D.fx_frame(c, fxs.foxfire, D.loop_frame(g, fxs.foxfire), s.x, s.y + 4, s.get("sc", 1.0))
	k.draw_tail = func(c, s):
		for i in s.trail.size():
			D.fx_frame(c, fxs.foxfire, D.loop_frame(g, fxs.foxfire, i * 2), s.trail[i].x, s.trail[i].y + 4, 1.0, Color(0.85, 0.9, 1, 0.5 - i * 0.09))
		# 아홉 갈래가 겹쳐 하얗게 뭉치지 않도록 조금 어둡게
		D.fx_frame(c, fxs.foxfire, D.loop_frame(g, fxs.foxfire), s.x, s.y + 8, 2.0, Color(0.82, 0.88, 1.0))
	# 벚꽃 회오리: 도는 호 두 겹과 흩날리는 벚꽃
	k.draw_storm = func(c, s):
		var a: float = g.time * 9.0
		var fade: float = clamp(1.0 - s.t / s.life, 0.0, 1.0)
		D.ring(c, Vector2(s.x, s.y), s.r - 4.0, Color("ff8ab8"), 0.8 * fade, a, a + 2.2, 1.5)
		D.ring(c, Vector2(s.x, s.y), s.r - 10.0, Color("ffd0e4"), 0.7 * fade, -a * 1.3, -a * 1.3 + 1.8, 1.0)
		var sk: Dictionary = fxs["kohaku-sakura"]
		D.fx_frame(c, sk, D.loop_frame(g, sk), s.x, s.y, 1.0, Color(1, 1, 1, fade))
	k.talisman_hit = func(s, e): _talisman_hit(g, p, s, e)
	# 진화 '여우불 부적': 불씨가 된 작은 부적은 맞은 적을 태운다 (화상은 호스트만 센다)
	k.foxcharm_hit = func(s, e):
		if g.fx.size() < 60 and k.hit_n % 3 == 0: g.add_fx("talisman-hit", s.x, s.y, p.fx)
		k.hit_n += 1
		if g.auth: k.burn[e.id] = {"e": e, "t": FOXCHARM.burn_t, "dps": FOXCHARM.burn}
	# 쓰러뜨린 적 (호스트에서만 온다): 번지는 여우불
	g.on("kill", func(e, owner):
		if owner != p.idx or p.up.spreadflame <= 0: return
		var marked: bool = k.emb_hit.has(e.id) or k.burn.has(e.id)
		k.emb_hit.erase(e.id)
		k.burn.erase(e.id)
		k.seal.erase(e.id)
		if e.last_src != "sub": return
		# 불씨·화상으로 쓰러진 적은 2단계에서만 한 개 더 튄다 (끝없이 번지지 않게 하나로 줄인다)
		var n: int = (1 if p.up.spreadflame >= 2 else 0) if marked else EMBER.n
		for i in n:
			g.add_shot({"x": e.x, "y": e.y, "ang": UP + (i * 2 - (n - 1)) * 0.6, "sp": 230.0, "dmg": EMBER.dmg, "r": 5.0, "turn": 9.0, "range": 400.0, "life": 2.0,
				"owner": p.idx, "src": "sub", "draw": k.draw_ember, "on_hit": k.ember_hit}))
	k.ember_hit = func(_s, e):
		k.emb_hit[e.id] = true
		if p.up.spreadflame >= 2 and g.auth: k.burn[e.id] = {"e": e, "t": EMBER.burn_t}
	# 되돌리는 꼬리: 버스트가 지운 탄이 부적이 된다
	g.on("bulletCleared", func(b, _b2):
		if k.ret > 0:
			k.ret -= 1
			g.add_shot(talisman(g, p, b.x, b.y, UP, {"child": true, "sp": 380.0, "dmg": RET.dmg, "src": "burst"})))

## 부적 명중: 번쩍임. 큰 부적은 둘레까지 터지고, '갈래 부적'이면 작은 부적으로 갈라지고, '봉인 부적'이면 표식을 쌓는다.
func _talisman_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	k.hit_n += 1
	var big: bool = s.get("big", false)
	if (k.hit_n % 2 == 0 or big) and g.fx.size() < 60: g.add_fx("talisman-hit", s.x, s.y, p.fx)
	if big:
		g.add_fx("pop", s.x, s.y, p.fx)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < GREAT.blast_r + f.r: g.hurt(f, GREAT.blast, p.idx, "main")
	if p.up.get("evo_kohaku", 0) > 0 and g.auth and not s.get("child", false):
		k.burn[e.id] = {"e": e, "t": FOXCHARM.burn_t, "dps": FOXCHARM.burn}
	if p.up.splitcharm > 0 and not s.get("child", false):
		var fc: bool = p.up.get("evo_kohaku", 0) > 0
		for i in SPLIT.n:
			var d: float = (i - (SPLIT.n - 1) / 2.0) * SPLIT.spread * 2.0
			var o := {"child": true, "sp": 300.0, "dmg": SPLIT.dmg, "r": 3.0, "sc": 0.8, "skip": {e.id: true}}
			if fc: o.merge({"dmg": SPLIT.dmg * FOXCHARM.k, "sc": 0.7, "draw": k.draw_ember, "on_hit": k.foxcharm_hit}, true)
			g.add_shot(talisman(g, p, s.x, s.y, s.ang + PI + d, o))
	if p.up.sealcharm > 0 and g.auth and not s.get("child", false):
		_seal_add(g, p, e, SEAL.big if big else 1, true)

## 봉인 표식을 쌓는다. 다 차면 터진다(pop 이 false 면 쌓기만: 옮겨붙은 표식이 연쇄로 터지지 않게)
func _seal_add(g, p, e, n: int, pop: bool) -> void:
	var k: Dictionary = p.kit
	var m: Dictionary = k.seal.get(e.id, {"n": 0, "t": 0.0, "e": e})
	m.n += n
	m.t = SEAL.keep
	k.seal[e.id] = m
	if not pop or m.n < (SEAL.need2 if p.up.sealcharm >= 2 else SEAL.need): return
	m.n = 0
	g.add_fx("pop", e.x, e.y, p.fx)
	g.add_fx("talisman-hit", e.x, e.y, p.fx)
	g.hurt(e, SEAL.dmg, p.idx, "main")
	if p.up.sealcharm < 2: return
	for f in g.foes:
		if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < SEAL.spread_r + f.r: _seal_add(g, p, f, SEAL.spread_n, false)
	var near: Array = g.bul.filter(func(b): return not b.dead and Vector2(b.x - e.x, b.y - e.y).length() < SEAL.clear_r + e.r)
	near.sort_custom(func(a, b): return Vector2(a.x - e.x, a.y - e.y).length_squared() < Vector2(b.x - e.x, b.y - e.y).length_squared())
	for i in min(SEAL.clear_n, near.size()): g.clear_bullet(near[i])

func talisman(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.shot_n += 1
	var s := {"x": x, "y": y, "ang": ang, "seed": k.shot_n % 8, "sp": 430.0, "dmg": TAL.dmg, "r": 4.0,
		"turn": 1.7, "range": 260.0, "owner": p.idx, "src": "main",
		"draw": k.draw_talisman, "on_hit": k.talisman_hit}
	s.merge(o, true)
	return s

## 한 번의 부적 발사. 분신도 이걸로 쏜다(one: 한 장만)
func _volley(g, p, x: float, y: float, one := false) -> void:
	var k: Dictionary = p.kit
	var mul: float = NINE.mul if k.nine > 0.0 else 1.0
	if p.up.greatcharm > 0:
		g.add_shot(talisman(g, p, x, y - 14.0, UP, {"big": true, "dmg": GREAT.dmg * mul, "r": GREAT.r, "turn": GREAT.turn, "sc": 1.6}))
		return
	var n: int = 1 if one else TAL.n + (NINE.extra if k.nine > 0.0 else 0)
	for i in n:
		var o: float = i - (n - 1) / 2.0
		g.add_shot(talisman(g, p, x + o * 7.0, y - 14.0, UP + o * (0.02 if p.focus_in else 0.07), {"dmg": TAL.dmg * mul}))

## 매 갱신. p.firing 이 false 면(대시 중) 직접 쏘는 공격을 멈춘다. 메인 샷은 자동 발사다.
func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.nine = max(0.0, k.nine - dt)
	# 메인 샷: 유도 부적. 대부적이면 간격이 길고, 구미 강림 중에는 대부적이 두 배로 빨리 나간다
	var gap: float = (GREAT.gap * (0.5 if k.nine > 0.0 else 1.0) if p.up.greatcharm > 0 else TAL.gap) * p.mods.rate
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		k.volley += 1
		_volley(g, p, p.x, p.y)
	# 여우 분신: 떠난 자리에서 본체의 발사 간격마다 한 장(대부적이면 두 번에 한 장)
	var cl: Dictionary = k.clone
	if cl.get("t", 0.0) > 0.0:
		cl.t -= dt
		cl.cd -= dt
		if cl.cd <= 0.0:
			cl.cd += gap * (2.0 if p.up.greatcharm > 0 else 1.0)
			_volley(g, p, cl.x, cl.y, true)
	_update_fox(g, p, dt)
	# 봉인 표식: 오래 안 맞으면 사라진다 (호스트만 센다)
	for id in k.seal.keys():
		var m: Dictionary = k.seal[id]
		m.t -= dt
		if m.t <= 0.0 or m.e.dead: k.seal.erase(id)
	# 화상 (번지는 여우불 2단계)
	for id in k.burn.keys():
		var b: Dictionary = k.burn[id]
		b.t -= dt
		if b.t <= 0.0 or b.e.dead: k.burn.erase(id)
		else: g.hurt(b.e, b.get("dps", EMBER.burn) * dt, p.idx, "sub")
	# 구미 강림: 몸 둘레의 탄을 지운다
	if k.nine > 0.0:
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < NINE.r + b.b.r: g.block_bullet(b)
	_update_linger(g, p, dt)
	# 꼬리 아끼기: 시간이 지나면 남은 불은 꺼진다
	k.saved_t = max(0.0, k.saved_t - dt)
	if k.saved_t <= 0.0: k.saved = 0
	# 버스트 여우불: 부채꼴로 퍼졌다가 점차 가운데 줄기(쓴 자리 위쪽)로 모인다. 약한 유도는 탄의 turn 이 맡는다
	for s in k.tails:
		if s.dead or s.y < s.cy: continue
		var want: float = atan2(s.cy - s.y, s.cx - s.x)
		s.ang += clamp(angle_difference(s.ang, want), -BURST_PULL * dt, BURST_PULL * dt)
	k.tails = k.tails.filter(func(s): return not s.dead)
	# 되돌리는 꼬리는 버스트 여우불이 다 사라지면 멈춘다
	if k.tails.is_empty(): k.ret = 0

## 서브웨폰: 여우불. 평소에는 주위를 돌며 닿은 적을 태우고, 범위 안에 적이 있으면 날아가 들이받고 돌아온다.
## 저속 이동 중에는 앞에 모여 집중 사격한다. 대시 중에는 새로 날아가지 않는다(몸에 붙어 도는 것은 그대로).
## '홀리는 불'은 들이받지 않고 들러붙어 태우고, '불꽃 결계'는 날아가지 않고 곁에서 탄을 지운다.
func _update_fox(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var n2: int = 2 + p.up.foxparade
	var R: float = 24.0
	var big: bool = k.nine > 0.0
	var seek_r: float = BEWITCH.range if p.up.bewitch > 0 else FOX_SEEK.range
	k.fox_a += 3.2 * dt
	k.fox.resize(n2)
	k.ward_cd.resize(n2)
	while k.fs.size() < n2: k.fs.append({"st": "orbit", "tgt": null, "rest": 0.0, "stick": 0.0})
	for i in n2:
		var a: float = k.fox_a + float(i) / n2 * TAU
		var o2: float = i - (n2 - 1) / 2.0
		var home := Vector2(lerp(p.x + cos(a) * R, p.x + o2 * 12.0, p.focus), lerp(p.y + sin(a) * R, p.y - 30.0 + abs(o2) * 3.0, p.focus))
		var f: Dictionary = k.fs[i]
		f.rest = max(0.0, f.rest - dt)
		var pos: Vector2 = home if k.fox[i] == null else k.fox[i]
		match f.st:
			"go":
				var e = f.tgt
				if e == null or e.dead or p.focus > 0.5: f.st = "back"
				else:
					var to := Vector2(e.x, e.y)
					pos = pos.move_toward(to, FOX_SEEK.go * dt)
					if pos.distance_to(to) < e.r + 5.0:
						if g.fx.size() < 60: g.add_fx("talisman-hit", pos.x, pos.y, p.fx)
						if p.up.bewitch > 0:
							f.st = "stick"
							f.stick = BEWITCH.t
						else:
							g.hurt(e, FOX_SEEK.dmg, p.idx, "sub")
							f.st = "back"
			"stick":
				# 홀리는 불: 적에게 붙어 다니며 태운다
				var e = f.tgt
				f.stick -= dt
				if e == null or e.dead or f.stick <= 0.0:
					f.st = "back"
				else:
					pos = Vector2(e.x, e.y + 2.0 * sin(g.time * 12.0 + i))
					g.hurt(e, BEWITCH.dps * dt, p.idx, "sub")
			"back":
				pos = pos.move_toward(home, FOX_SEEK.back * dt)
				if pos.distance_to(home) < 4.0:
					f.st = "orbit"
					f.rest = FOX_SEEK.rest
			_:
				pos = home
				if p.firing and p.focus < 0.5 and f.rest <= 0.0 and p.up.fireward <= 0:
					var e = _fox_target(g, p, i, seek_r)
					if e:
						f.st = "go"
						f.tgt = e
		k.fox[i] = pos
		if k.ward_cd[i] == null: k.ward_cd[i] = 0.0
		k.ward_cd[i] = max(0.0, k.ward_cd[i] - dt)
		if p.focus < 0.5 and f.st == "orbit":
			var dps: float = 34.0 * (WARD.mul if p.up.fireward > 0 else 1.0) * (2.0 if big else 1.0)
			for e in g.foes:
				if not e.dead and Vector2(e.x - pos.x, e.y - pos.y).length() < e.r + (14.0 if big else 9.0): g.hurt(e, dps * dt, p.idx, "sub")
		# 불꽃 결계: 닿은 탄 하나를 지우고 잠시 쉰다 (호스트가 지우고 게스트에 알린다)
		if p.up.fireward > 0 and k.ward_cd[i] <= 0.0 and g.auth:
			for b in g.bul:
				if not b.dead and Vector2(b.x - pos.x, b.y - pos.y).length() < b.b.r + 7.0:
					g.clear_bullet(b)
					k.ward_cd[i] = WARD.cd
					break
	# 불꽃 결계: 곁을 도는 불이 저마다 위로 불화살을 쏜다 (저속 중의 집중 사격과는 따로)
	if p.up.fireward > 0 and p.firing and p.focus <= 0.8:
		k.ward_bolt = k.get("ward_bolt", 0.0) - dt
		if k.ward_bolt <= 0.0:
			k.ward_bolt += WARD.bolt
			for f in k.fox:
				k.shot_n += 1
				g.add_shot({"x": f.x, "y": f.y - 8.0, "ang": UP, "sp": 380.0, "dmg": 4.5, "r": 4.0, "seed": k.shot_n % 6, "owner": p.idx, "src": "sub", "draw": k.draw_bolt})
	# 여우불 행렬 2단계: 곁을 도는 이웃 불끼리 불줄로 잇는다
	if p.up.foxparade >= 2:
		for i in n2:
			var j: int = (i + 1) % n2
			if k.fs[i].st != "orbit" or k.fs[j].st != "orbit": continue
			for e in g.foes:
				if e.dead: continue
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), k.fox[i], k.fox[j])
				if q.distance_to(Vector2(e.x, e.y)) < e.r + 3.0: g.hurt(e, LINK_DPS * dt, p.idx, "sub")
	if p.focus > 0.8 and p.firing:
		k.bolt_cd -= dt
		if k.bolt_cd <= 0.0:
			k.bolt_cd += 0.2
			for f in k.fox:
				k.shot_n += 1
				g.add_shot({"x": f.x, "y": f.y - 8.0, "ang": UP, "sp": 380.0, "dmg": 4.5 * (2.0 if big else 1.0), "r": 4.0, "seed": k.shot_n % 6, "owner": p.idx, "src": "sub", "draw": k.draw_bolt})

## 여우불이 노릴 적. 홀리는 불은 다른 불이 붙지 않은 적을 먼저 고른다
func _fox_target(g, p, i: int, r: float):
	if p.up.bewitch <= 0: return g.nearest(p.x, p.y, r)
	var taken := {}
	for j in p.kit.fs.size():
		var f: Dictionary = p.kit.fs[j]
		if j != i and (f.st == "go" or f.st == "stick") and f.tgt != null: taken[f.tgt.id] = true
	var best = null
	var bd: float = r
	for e in g.foes:
		if e.dead or e.y < -4.0 or taken.has(e.id): continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		if d < bd:
			bd = d
			best = e
	return best if best else g.nearest(p.x, p.y, r)

## 남은 꼬리: 버스트 뒤 큰 여우불이 곁을 돈다. 2단계는 끝날 때 적에게 날아간다
func _update_linger(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.linger.is_empty(): return
	k.linger_t -= dt
	k.lt_a += 2.4 * dt
	for i in k.linger.size():
		var t: Dictionary = k.linger[i]
		var pos: Vector2 = Vector2(p.x, p.y) + Vector2.from_angle(k.lt_a + i * PI) * LINGER.R
		t.x = pos.x; t.y = pos.y
		t.cd = max(0.0, t.cd - dt)
		for e in g.foes:
			if not e.dead and Vector2(e.x - pos.x, e.y - pos.y).length() < e.r + 10.0: g.hurt(e, LINGER.dps * dt, p.idx, "burst")
		if t.cd <= 0.0:
			for b in g.bul:
				if not b.dead and Vector2(b.x - pos.x, b.y - pos.y).length() < b.b.r + 10.0:
					g.block_bullet(b)
					t.cd = LINGER.clear_cd
					break
	if k.linger_t > 0.0: return
	if p.up.lingertail >= 2:
		for t in k.linger:
			var e = g.nearest(t.x, t.y)
			var ang: float = atan2(e.y - t.y, e.x - t.x) if e else UP
			g.add_shot({"x": t.x, "y": t.y, "ang": ang, "sp": 320.0, "dmg": LINGER.fly, "r": 9.0, "pen": 3, "turn": 6.0, "range": 500.0, "trail_len": 4,
				"owner": p.idx, "src": "burst", "draw": k.draw_tail})
	k.linger.clear()

## 버스트: 구미(九尾). 아홉 갈래 여우불이 부채꼴로 퍼졌다가 가운데로 모이며 탄을 지우고 큰 피해를 준다.
## '구미 강림'은 꼬리를 날리지 않고 잠시 구미호로 변한다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 520.0, 0.8)
	g.shake = 0.3
	if p.up.lingertail > 0:
		k.linger_t = LINGER.t * p.mods.bdur
		k.linger = []
		for i in p.up.lingertail: k.linger.append({"x": p.x, "y": p.y, "cd": 0.0})
	if p.up.ninetails > 0:
		k.nine = NINE.t * p.mods.bdur
		return
	if p.up.kohaku_tails > 0:
		k.saved = SAVED.all
		k.saved_t = SAVED.t * p.mods.bdur
		return
	k.ret = RET.max if p.up.returntail > 0 else 0
	for i in 9: _tail(g, p, p.x, p.y, (i - 4) * 0.3, 230.0)

## 버스트 여우불 하나. 위에서 a 만큼 기울어 나간다
func _tail(g, p, x: float, y: float, a: float, dmg: float) -> void:
	p.kit.tails.append(g.add_shot({"x": x, "y": y - 6.0, "ang": UP + a, "sp": 250.0, "dmg": dmg, "r": 14.0, "pierce": true, "clear": 26.0,
		"turn": 0.6, "range": 220.0, "cx": x, "cy": y - 260.0, "trail_len": 5, "owner": p.idx, "src": "burst", "draw": p.kit.draw_tail}))

## 대시: 순간이동. 떠나는 자리에 벚꽃잎이 흩날리고, 절반이 지나면 도착점에 벚꽃잎과 함께 나타난다.
## '여우 분신': 떠난 자리에 분신이 남는다. '벚꽃 회오리': 나타나는 자리의 탄을 지운다.
func on_dash(g, p) -> void:
	p.kit.shown = false
	g.add_fx("kohaku-sakura", p.dash_from.x, p.dash_from.y, p.fx)
	if p.kit.saved > 0:
		p.kit.saved -= SAVED.n
		for i in SAVED.n: _tail(g, p, p.dash_from.x, p.dash_from.y, (i - (SAVED.n - 1) / 2.0) * SAVED.fan, SAVED.dmg)
	if p.up.foxdouble > 0: p.kit.clone = {"x": p.dash_from.x, "y": p.dash_from.y, "t": DOUBLE.t, "cd": 0.0}

func dash_tick(g, p, k: float) -> void:
	if k >= 0.5 and not p.kit.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.shown: _appear(g, p)

func _appear(g, p) -> void:
	p.kit.shown = true
	g.add_fx("kohaku-sakura", p.dash_to.x, p.dash_to.y, p.fx)
	if p.up.kohaku_ambush > 0: _ambush(g, p)
	if p.up.sakurastorm <= 0: return
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.dash_to.x, b.y - p.dash_to.y).length() < STORM.r + b.b.r:
			g.dash_dodge(p, b)
			g.block_bullet(b)
	if p.up.sakurastorm >= 2:
		g.add_shot({"x": p.dash_to.x, "y": p.dash_to.y, "ang": UP, "sp": 0.0, "dmg": STORM.dps, "r": STORM.r, "pierce": true, "clear": STORM.r,
			"life": STORM.t, "owner": p.idx, "src": "dash", "draw": p.kit.draw_storm})

## 깜짝 부적: 나타난 자리 바로 곁에 적이 있으면 그 적에게 부적이 한꺼번에 날아가 붙는다
func _ambush(g, p) -> void:
	var at: Vector2 = p.dash_to
	var best = null
	var bd: float = AMBUSH.r
	for e in g.foes:
		if e.dead: continue
		var d: float = Vector2(e.x, e.y).distance_to(at) - e.r
		if d < bd: bd = d; best = e
	if best == null: return
	var n: int = AMBUSH.n[p.up.kohaku_ambush - 1]
	var a: float = atan2(best.y - at.y, best.x - at.x)
	for i in n:
		g.add_shot(talisman(g, p, at.x, at.y, a + (i - (n - 1) / 2.0) * 0.28, {"child": true, "sp": 300.0, "dmg": AMBUSH.dmg, "turn": 14.0, "life": 1.2,
			"lock": best.id, "src": "dash"}))

## 플레이어 스프라이트 바로 아래에 그릴 것.
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fox: Dictionary = p.fx.foxfire
	# 여우 분신: 떠난 자리에 푸르스름한 반투명 모습
	var cl: Dictionary = k.clone
	if cl.get("t", 0.0) > 0.0:
		var sheet: Dictionary = g.A.chars[p.look].sheet
		var a: float = clamp(cl.t / 0.4, 0.0, 1.0) * 0.55
		c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, cl.x, cl.y),
			g.A.char_src(sheet, 0), Color(0.75, 0.85, 1.3, a))
	# 구미 강림: 등 뒤로 펼친 아홉 꼬리와 몸 둘레의 결계
	if k.nine > 0.0:
		var fade: float = clamp(k.nine / 0.5, 0.0, 1.0)
		for i in 9:
			var a2: float = PI / 2.0 + (i - 4) * 0.32 + 0.06 * sin(g.time * 4.0 + i)
			var q: Vector2 = Vector2(p.x, p.y + 4.0) + Vector2.from_angle(a2) * (20.0 + 4.0 * absf(i - 4))
			D.fx_frame(c, fox, D.loop_frame(g, fox, i * 3), q.x, q.y + 4.0, 1.2, Color(0.85, 0.9, 1.0, 0.8 * fade))
		D.ring(c, Vector2(p.x, p.y), NINE.r, Color("ff8ab8"), 0.55 * fade, g.time * 2.0, g.time * 2.0 + TAU, 1.0)
	# 꼬리 아끼기: 등 뒤에 남은 불이 부채로 늘어선다. 꺼지기 전에는 깜빡인다
	if k.saved > 0 and not (k.saved_t < 2.0 and int(g.time * 10.0) % 2 == 0):
		for i in k.saved:
			var q3: Vector2 = Vector2(p.x, p.y + 4.0) + Vector2.from_angle(PI / 2.0 + (i - (k.saved - 1) / 2.0) * 0.32) * (21.0 + sin(g.time * 5.0 + i))
			D.fx_frame(c, fox, D.loop_frame(g, fox, i * 3), q3.x, q3.y + 3.0, 0.8, Color(0.9, 0.95, 1.0, 0.9))
	# 남은 꼬리
	for t in k.linger:
		D.fx_frame(c, fox, D.loop_frame(g, fox, 5), t.x, t.y + 6.0, 1.7, Color(0.82, 0.88, 1.0))
	# 여우불 행렬 2단계: 이웃 불 사이의 불줄
	if p.up.foxparade >= 2:
		var n2: int = k.fox.size()
		for i in n2:
			var j: int = (i + 1) % n2
			if k.fox[i] == null or k.fox[j] == null or k.fs[i].st != "orbit" or k.fs[j].st != "orbit": continue
			var m: Vector2 = (k.fox[i] + k.fox[j]) / 2.0
			D.streak(c, m, k.fox[i], Color("ff9a5a"), 0.6, 1.0)
			D.streak(c, m, k.fox[j], Color("ff9a5a"), 0.6, 1.0)
	var big: float = 2.0 if k.nine > 0.0 else 1.0
	for i in k.fox.size():
		var f = k.fox[i]
		if f == null: continue
		var rdy: bool = p.up.fireward > 0 and k.ward_cd[i] != null and k.ward_cd[i] <= 0.0
		D.fx_frame(c, fox, D.loop_frame(g, fox, i * 4), f.x, f.y + 3.0 * big, big, Color(0.8, 0.95, 1.2) if rdy else Color.WHITE)
