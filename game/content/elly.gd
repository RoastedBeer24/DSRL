# 엘리 — 엘프 궁수. 세계수의 숲을 지키는 침착한 사냥꾼 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 화살이 쉬지 않고 적을 따라간다. 그 사이 시위를 당겨 두었다가 굵은 관통 화살을 곧게 쏜다.
# 저속 중에는 시위가 훨씬 빨리 당겨지고, 다 차도 풀 때까지 잡아 둔다. 저속을 풀면 모은 만큼 바로 쏜다.
# 다 찬 직후에 풀면 '숨을 맞춘 한 발'이 되어 조금 더 세다. 저속이 아닐 때는 시위가 다 차면 저절로 나간다.
# 코옵: 쏘는 순간은 자기 기체에서 정하고 상대에게 알린다 (on_kit). 저속을 푼 때가 상대 화면에는 한 박자 늦게 오기 때문이다.
# 이펙트: fx/dsrl/elly-arrow.js, elly-bolt.js (pixelfx → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const LEAF := Color("9be86a")

var id := "elly"
var name := "엘리"
var title := "엘프 궁수"
var asset := "elly"
var color := Color("9be86a")
var unlock := true          # 차원석으로 해금
# 화살 한 발의 피해 (한 번에 1·2·3발일 때). 모아 쏘기: 다 모았을 때의 피해, 다 모으는 시간(저속 중 / 아닐 때)
# (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다. dps 측정은 저속을 쓰지 않으므로 저속 중 화력은 따로 본다)
const ARROW := [7.2, 4.3, 3.2]
const ARROW_GAP := 0.13
const BOLT_DMG := 46.0
const DRAW_FOCUS := 1.7
const DRAW_FREE := 5.0
const MIN_RELEASE := 0.35     # 저속을 풀 때 이만큼은 모여 있어야 쏜다
# 숨을 맞춘 한 발: 시위가 다 찬 뒤 win 초 안에 풀면 피해 k 배 (만월 시위면 끝까지 더 당긴 뒤부터 잰다, 임시값)
const BREATH := {"win": 0.4, "k": 1.15}
# 대시: 돌진하며 가까운 적에게 유도 화살을 쏜다. 화살 수와 한 발 피해 (대시 한 번에 기본 공격 약 1초치, 임시값)
const DASH_ARROWS := 3
const DASH_ARROW_DMG := 14.0
var dash := {"kind": "charge"}
# 강화 수치 (임시값)
const VINE := {"n": 4, "stun": 1.2, "again": 3.0, "k": 0.5, "boss_k": 0.25, "boss_t": 2.0}
const LOB := {"t": 0.45, "r": 14.0}
const RHYTHM := {"every": 4, "k": 2.0, "pen": 2, "pull": 0.1}
const WINDP := {"t": 2.0, "w": 8.0, "sp": 1.6, "k": 1.4}
const STAKE := {"t": 1.5, "r": 30.0}
const MOON := {"rate": 0.5, "max": 0.5, "splash_r": 20.0, "splash": 0.3}
const FOCUSR := {"r": 50.0, "every": 0.015, "follow": 80.0}
const SAPLING := {"t": 5.0, "r": 64.0, "pull": 3.0, "gap": 0.7}
const ECHO := {"n": 16, "dmg": 12.0, "stun": 0.8}
const LANDING := {"k": 0.8}
const WFEATHER := {"clear": 6.0, "pull": 0.15}
const VTRAIL := {"t": 3.0, "w": 10.0, "slow": 0.5, "dps": 20.0}
# 진화 '월광 사냥' (사냥꾼의 박자 + 만월 시위): 모아 쏜 화살이 적을 꿰뚫을 때마다 깃 화살로 갈라진다. 깃 화살 피해 +k (임시값)
const EVO := {"n": 3, "dmg": 7.0, "r": 160.0, "feather": 0.25}
# 상점 카드 (deck.gd). '꺾이는 화살': 모아 쏜 화살이 맞을 때마다 r 안의 다음 적에게 꺾인다(n 번까지). 다른 적이 없으면 sp 로 늦춰 돌아 back 배로 한 번 더.
# '숨결 잇기': 숨을 맞출 때마다 한 겹(최대 max), 겹마다 화살 피해 +per. keep 초 안에 다음 숨을 맞추지 못하면 사라진다 (임시값)
const BEND := {"n": 5, "r": 200.0, "turn": 16.0, "back": 0.5, "sp": 420.0, "wait": 0.3}
const FLOW := {"max": 4, "per": [0.05, 0.08], "keep": 6.0}
var stats := {"speed": 156.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"……명중이에요. 숲으로 돌아가요.\"", "lose": "\"숨을 고를게요. 다음 화살은 빗나가지 않아요.\""}
var info := {
	"world": "세계수의 숲 하늘",
	"intro": "세계수 열매에서 태어나 실바의 손에 자란 엘프. 지금은 활을 쓰는 발키리 견습이다. 호기심이 많고 부지런하며, 의미 없는 시간을 가장 싫어한다. 숲 안에서만 활을 쏘는 대신, 균열에 맞서며 더 자라기로 했다. 말버릇은 \"다녀올게요.\"",
	"trait": "화살이 알아서 적을 쫓는다. 저속으로 시위를 당겨 잡아 두었다가, 적이 줄지어 설 때 풀어 꿰뚫는다.",
	"skills": [
		["기본 공격", "화살. 쉬지 않고 쏘며, 멀리 있는 적까지 따라간다."],
		["보조", "모아 쏘기. 시위를 당겨 굵은 화살을 곧게 쏜다. 줄지은 적을 모두 꿰뚫는다. 저속 중에는 빨리 당겨지고, 다 차도 풀 때까지 잡아 둔다. 저속을 풀면 모은 만큼 쏜다. 다 찬 직후 %.1f초 안에 풀면 숨을 맞춘 한 발이 되어 피해 +%d%%." % [BREATH.win, roundi((BREATH.k - 1.0) * 100.0)]],
		["버스트", "화살비. 하늘에서 화살이 쏟아져 적을 꿰뚫고 탄을 지운다."],
		["대시", "돌진 사격. 짧게 돌진하며 가까운 적에게 따라가는 화살 세 발을 쏜다. 돌진 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "vine", "branch": "기본 · 변형", "cat": "atk", "name": "덩굴 화살", "max": 1,
			"desc": func(_lv): return "화살 4발이 맞으면 적이 1.2초 묶인다(보스 제외). 덩굴이 감긴 적은 모아 쏜 화살 피해 +50%(보스 +25%)."},
		{"id": "lob", "branch": "기본 · 변형", "cat": "atk", "name": "곡사", "max": 1,
			"desc": func(_lv): return "화살이 포물선으로 날아 다른 적에 걸리지 않고 표적 위로 떨어져 둘레 적 모두를 맞힌다."},
		{"id": "rhythm", "branch": "기본", "cat": "atk", "name": "사냥꾼의 박자", "max": 2,
			"desc": func(lv): return "네 번째 화살마다 깃 화살: 피해 2배, 적 둘을 꿰뚫는다." + (" 깃 화살이 맞을 때마다 시위가 10% 당겨진다." if lv >= 2 else "")},
		{"id": "windpath", "branch": "보조 · 변형", "cat": "atk", "name": "바람 길", "max": 1, "excl": ["stake", "elly_bend"],
			"desc": func(_lv): return "모아 쏜 화살 뒤에 2초 바람 길. 길에 들어온 화살은 빨라지고 피해 +40%, 하나 더 꿰뚫는다."},
		{"id": "stake", "branch": "보조 · 변형", "cat": "atk", "name": "말뚝 화살", "max": 1, "excl": ["windpath", "elly_bend"],
			"desc": func(_lv): return "모아 쏜 화살이 첫 적에 박혔다가 1.5초 뒤 한 번 더 터진다(둘레 절반). 박힌 적을 화살이 먼저 노린다."},
		{"id": "fullmoon", "branch": "보조", "cat": "atk", "name": "만월 시위", "max": 2,
			"desc": func(lv): return "잡아 둔 시위가 더 당겨져 최대 +50%. 만월 화살은 굵고 지나는 길의 탄을 지운다." + (" 맞은 자리마다 바람이 터진다." if lv >= 2 else "")},
		{"id": "focusrain", "branch": "버스트 · 변형", "cat": "atk", "name": "집중 사격", "max": 1, "excl": ["sapling"],
			"desc": func(_lv): return "화살비가 작은 원 안에 세 배로 몰려 가장 센 적을 따라간다."},
		{"id": "sapling", "branch": "버스트 · 변형", "cat": "def", "name": "세계수 새싹", "max": 1, "excl": ["focusrain"],
			"desc": func(_lv): return "화살비 대신 5초 동안 새싹이 자라 둘레로 들어온 탄을 지운다. 그 안의 엘리는 시위 3배, 화살이 빨라진다."},
		{"id": "echo", "branch": "버스트", "cat": "atk", "name": "숲의 메아리", "max": 2,
			"desc": func(lv): return "버스트가 끝나면 화살 16발이 다시 떠올라 적을 쫓는다." + (" 맞은 적은 잠시 묶이고 시위가 가득 찬다." if lv >= 2 else "")},
		{"id": "landing", "branch": "대시 · 변형", "cat": "atk", "name": "착지 사격", "max": 1,
			"desc": func(_lv): return "돌진 화살 대신, 돌진이 끝나는 순간 가까운 적 쪽으로 굵은 관통 화살(모아 쏜 화살의 80%)."},
		{"id": "windfeather", "branch": "대시", "cat": "util", "name": "바람 깃", "max": 2,
			"desc": func(lv): return "대시로 쏜 화살이 지나는 길의 탄을 지운다." + (" 맞을 때마다 시위가 15% 당겨진다." if lv >= 2 else "")},
		{"id": "vinetrail", "branch": "대시", "cat": "util", "name": "덩굴 발자취", "max": 1,
			"desc": func(_lv): return "돌진한 길에 덩굴이 3초 자라, 그 위를 지나는 적 탄을 절반으로 늦추고 닿은 적을 조인다."},
		{"id": "evo_elly", "branch": "진화", "cat": "atk", "name": "월광 사냥", "max": 1, "evo": ["rhythm", "fullmoon"],
			"desc": func(_lv): return "모아 쏜 화살이 꿰뚫을 때마다 깃 화살 %d발(각 %d)로 갈라져 다른 적을 쫓는다. 깃 화살 피해 +%d%%." % [EVO.n, EVO.dmg, EVO.feather * 100]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "elly_bend", "branch": "보조 · 변형", "cat": "atk", "name": "꺾이는 화살", "max": 1, "excl": ["windpath", "stake"],
			"desc": func(_lv): return "모아 쏜 화살이 맞을 때마다 다음 적에게 꺾인다(%d번까지). 다른 적이 없으면 돌아와 %d%%로 한 번 더 맞힌다." % [BEND.n, roundi(BEND.back * 100.0)]},
		{"id": "elly_flow", "branch": "기본", "cat": "atk", "name": "숨결 잇기", "max": 2,
			"desc": func(lv): return "숨을 맞춘 한 발마다 화살 피해 +%d%% (%d번까지 쌓임). 숨을 놓치면 모두 사라진다." % [roundi(FLOW.per[lv - 1] * 100.0), FLOW.max]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "n": 0, "pull": 0.0, "was_focus": false, "rain": 0.0, "rain_cd": 0.0, "rn": 0, "flash": 0.0, "volley": 0, "shots": 0,
		"vines": {}, "vine_no": {}, "boss_vine": {}, "lobs": [], "arrows": [], "path": {}, "stakes": [], "moon": 0.0, "circle": Vector2.ZERO,
		"held": 0.0, "wave": 0.0, "sap": {}, "falls": [], "echo": false, "trails": [], "bends": [], "flow": 0, "flow_t": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_arrow = func(c, s): D.fx_rot(c, fxs["elly-arrow"], D.loop_frame(g, fxs["elly-arrow"], s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
	k.draw_bolt = func(c, s): D.fx_rot(c, fxs["elly-bolt"], D.loop_frame(g, fxs["elly-bolt"], s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
	k.arrow_hit = func(s, e):
		if s.get("feather", false) and p.up.rhythm >= 2: k.pull = min(1.0, k.pull + RHYTHM.pull)
		if s.get("dash", false) and p.up.windfeather >= 2: k.pull = min(1.0, k.pull + WFEATHER.pull)
		if s.get("echo", false) and p.up.echo >= 2:
			g.stun(e, ECHO.stun)
			k.pull = 1.0 - 0.0001
		if p.up.vine > 0 and not s.get("dash", false):
			if e.boss:
				var n2: int = k.vines.get(e.id, 0) + 1
				if n2 >= VINE.n:
					n2 = 0
					k.boss_vine[e.id] = g.time + VINE.boss_t
				k.vines[e.id] = n2
			elif g.time >= k.vine_no.get(e.id, -99.0):
				var n: int = k.vines.get(e.id, 0) + 1
				if n >= VINE.n:
					n = 0
					g.stun(e, VINE.stun)
					k.vine_no[e.id] = g.time + VINE.stun + VINE.again
				k.vines[e.id] = n
	k.bolt_hit = func(s, e):
		# 덩굴이 감긴 적에게 더 세게
		if p.up.vine > 0:
			if e.boss and g.time < k.boss_vine.get(e.id, -99.0): s.dmg *= 1.0 + VINE.boss_k
			elif not e.boss and (k.vines.get(e.id, 0) > 0 or g.time < k.vine_no.get(e.id, -99.0)): s.dmg *= 1.0 + VINE.k
		if p.up.get("evo_elly", 0) > 0: _evo_split(g, p, s, e)
		if s.get("stake", false):
			var old: Array = k.stakes.filter(func(st): return st.id == e.id)
			for st in old: st.t = 0.0
			k.stakes.append({"id": e.id, "t": STAKE.t, "dmg": s.dmg, "x": e.x, "y": e.y})
		if p.up.fullmoon >= 2 and s.get("moon", false):
			for f in g.foes:
				if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < MOON.splash_r + f.r: g.hurt(f, s.dmg * MOON.splash, p.idx, "sub")
			if g.fx.size() < 60: g.add_fx("hit", e.x, e.y, p.fx)
		if s.has("bend"): _bend(g, p, s, e)
	g.on("kill", func(e, _o = null):
		k.vines.erase(e.id); k.vine_no.erase(e.id); k.boss_vine.erase(e.id))

## 진화 월광 사냥: 모아 쏜 화살이 맞은 자리에서 깃 화살이 갈라진다. 가까운 다른 적을 노리고, 없으면 맞은 적에게 되돌아간다
func _evo_split(g, p, s: Dictionary, e) -> void:
	var tgt = e
	var bd: float = EVO.r
	for f in g.foes:
		if f.dead or f == e or f.y < -4.0: continue
		var d: float = Vector2(f.x - e.x, f.y - e.y).length()
		if d < bd:
			bd = d
			tgt = f
	for i in EVO.n:
		var a: float = s.ang + (i - (EVO.n - 1) / 2.0) * 0.9
		# 갈라진 화살은 시위를 당기지 않는다 (feather 표시 없음: 모아 쏘기가 끝없이 이어지지 않게)
		var o := {"dmg": EVO.dmg, "sp": 420.0, "turn": 8.0, "range": 400.0, "life": 1.2, "lock": tgt.id, "src": "sub", "sc": 1.1, "mod": Color(0.8, 1.3, 0.7)}
		if tgt != e: o.skip = {e.id: true}
		g.add_shot(_arrow(g, p, s.x, s.y, a, o))
	if g.fx.size() < 60: g.add_fx("hit", s.x, s.y, p.fx)

## 꺾이는 화살: 맞은 자리에서 가장 가까운 다른 적에게 꺾인다. 없으면 잠깐 지나쳤다가 돌아서 같은 적을 한 번 더 (돌아온 뒤에는 끝)
func _bend(g, p, s: Dictionary, e) -> void:
	s.bend -= 1
	if s.has("back") or s.bend < 0:
		s.pen = 0
		return
	var skip: Dictionary = s.get("skip", {})
	var nx = null
	var bd: float = BEND.r
	for f in g.foes:
		if f.dead or f == e or f.y < -4.0 or skip.has(f.id): continue
		var d: float = Vector2(f.x - s.x, f.y - s.y).length()
		if d < bd:
			bd = d
			nx = f
	s.turn = BEND.turn
	if nx != null:
		s.lock = nx.id
		s.ang = atan2(nx.y - s.y, nx.x - s.x)
		return
	s.lock = e.id
	s.sp = BEND.sp
	s.back = true
	p.kit.bends.append({"s": s, "t": BEND.wait})

func _arrow(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 560.0, "dmg": ARROW[0], "r": 3.5, "turn": 5.0, "range": 360.0,
		"seed": k.n % 4, "owner": p.idx, "src": "main", "draw": k.draw_arrow, "on_hit": k.arrow_hit}
	# 말뚝이 박힌 적을 먼저 노린다
	if not k.stakes.is_empty() and g._foe_by_id.has(k.stakes[-1].id): s.lock = k.stakes[-1].id
	s.merge(o, true)
	return s

## 모은 화살을 쏘기로 했다 (자기 기체). 상대 화면에도 알린다
func _loose(g, p, pw: float, breath := false) -> void:
	g.kit_tell(p, ["r", pw, breath])
	_release(g, p, pw, breath)

func on_kit(g, p, d: Array) -> void:
	if d[0] == "r": _release(g, p, float(d[1]), bool(d[2]))

## 모은 화살을 쏜다. pw 는 모인 정도(0~1, 만월이면 1.5까지). breath: 숨을 맞춘 한 발
func _release(g, p, pw: float, breath := false) -> void:
	var k: Dictionary = p.kit
	k.held = 0.0
	k.pull = 0.0
	k.moon = 0.0
	k.flash = 0.15
	var o := {}
	if p.up.elly_flow > 0:
		k.flow = mini(FLOW.max, k.flow + 1) if breath else 0
		k.flow_t = FLOW.keep
	if breath:
		k.wave = 0.3
		o = {"mod": Color(1.5, 1.4, 0.8), "breath": true}
	_bolt(g, p, Vector2(p.x, p.y - 18.0), UP, BOLT_DMG * pw * (BREATH.k if breath else 1.0), pw, o)
	g.add_fx("hit", p.x, p.y - 20.0, p.fx)
	if p.up.windpath > 0: k.path = {"a": Vector2(p.x, p.y - 18.0), "b": Vector2(p.x, -20.0), "t": WINDP.t}

func _bolt(g, p, at: Vector2, ang: float, dmg: float, pw: float, o := {}) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": at.x, "y": at.y, "ang": ang, "sp": 720.0, "dmg": dmg, "r": 6.0, "pen": 99,
		"sc": 0.9 + 0.4 * min(pw, 1.0), "seed": k.n % 6, "owner": p.idx, "src": "sub", "draw": k.draw_bolt, "on_hit": k.bolt_hit}
	if p.up.stake > 0:
		s.pen = 0
		s.stake = true
	if pw > 1.0:
		s.moon = true
		s.sc *= 1.0 + (pw - 1.0) * 2.0
		s.r = 9.0
		if pw >= 1.0 + MOON.max - 0.001: s.clear = 8.0
	if o.has("breath"): s.sc *= 1.2
	if p.up.elly_bend > 0:
		s.bend = BEND.n
		s.life = 2.5
	s.merge(o, true)
	g.add_shot(s)

func _draw_time(p) -> float:
	var t: float = DRAW_FOCUS if p.focus_in else DRAW_FREE
	if _in_sap(p): t /= SAPLING.pull
	return t

func _in_sap(p) -> bool:
	var sp: Dictionary = p.kit.sap
	return not sp.is_empty() and Vector2(p.x - sp.x, p.y - sp.y).length() < SAPLING.r

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.flash = max(0.0, k.flash - dt)
	k.wave = max(0.0, k.wave - dt)
	if k.flow > 0:
		k.flow_t -= dt
		if k.flow_t <= 0.0: k.flow = 0
	# 기본 공격: 화살 (변형: 곡사). 네 번째마다 깃 화살
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += ARROW_GAP * p.mods.rate * (SAPLING.gap if _in_sap(p) else 1.0)
		k.shots += 1
		var o := {}
		if p.up.rhythm > 0 and k.shots % RHYTHM.every == 0:
			o = {"dmg": ARROW[0] * RHYTHM.k * (1.0 + EVO.feather if p.up.get("evo_elly", 0) > 0 else 1.0), "pen": RHYTHM.pen, "feather": true, "sc": 1.3, "mod": Color(0.8, 1.3, 0.7)}
		if k.flow > 0: o.dmg = o.get("dmg", ARROW[0]) * (1.0 + FLOW.per[p.up.elly_flow - 1] * k.flow)
		if p.up.lob > 0: _lob(g, p, o)
		else:
			var s := _arrow(g, p, p.x, p.y - 14.0, UP, o)
			g.add_shot(s)
			if p.up.windpath > 0: k.arrows.append(s)
	# 보조: 모아 쏘기. 대시 중에는 당기지 않는다. 저속 중에는 다 찬 시위를 풀 때까지 잡아 둔다.
	# 만월 시위: 잡아 두는 동안 더 당긴다
	if p.firing:
		k.pull = min(1.0, k.pull + dt / _draw_time(p))
		if k.pull >= 1.0 and p.focus_in:
			if p.up.fullmoon > 0 and k.moon < MOON.max: k.moon = min(MOON.max, k.moon + MOON.rate * dt)
			else:
				if k.held == 0.0 and p.local: g.sfx("tick", 0.1, 0.9)
				k.held += dt
		elif p.local:
			if k.pull >= 1.0: _loose(g, p, 1.0 + k.moon, k.held > 0.0 and k.held <= BREATH.win)
			elif k.was_focus and not p.focus_in and k.pull >= MIN_RELEASE: _loose(g, p, k.pull)
	k.was_focus = p.focus_in
	_update_extras(g, p, dt)
	_update_rain(g, p, dt)

## 곡사 화살: 쏠 때 가까운 적을 표적으로 정하고 포물선으로 떨어진다 (날아가는 동안 충돌 없음)
func _lob(g, p, o: Dictionary) -> void:
	var k: Dictionary = p.kit
	var tgt = g.nearest(p.x, p.y, 360.0)
	var to: Vector2 = Vector2(tgt.x, tgt.y) if tgt else Vector2(p.x, p.y - 200.0)
	var s := _arrow(g, p, p.x, p.y - 14.0, UP, {"r": -999.0, "sp": 0.0, "life": LOB.t + 0.05})
	s.erase("turn")
	s.merge(o, true)
	s.r = -999.0
	s.erase("pen")
	g.add_shot(s)
	k.lobs.append({"s": s, "from": Vector2(p.x, p.y - 14.0), "to": to, "id": tgt.id if tgt else -1, "t": 0.0, "dmg": s.dmg, "o": o})

func _update_extras(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for lb in k.lobs:
		lb.t += dt
		var e = g._foe_by_id.get(lb.id)
		if e and not e.dead: lb.to = Vector2(e.x, e.y)
		var u: float = clamp(lb.t / LOB.t, 0.0, 1.0)
		var pos: Vector2 = lb.from.lerp(lb.to, u) + Vector2(0, -60.0 * sin(u * PI))
		var s: Dictionary = lb.s
		s.ang = atan2(pos.y - s.y, pos.x - s.x) if pos.distance_to(Vector2(s.x, s.y)) > 0.1 else s.ang
		s.x = pos.x; s.y = pos.y
		s.sc = (1.0 + 0.6 * sin(u * PI)) * (1.3 if lb.o.has("feather") else 1.0)
		if u >= 1.0:
			s.dead = true
			for f in g.foes:
				if not f.dead and Vector2(f.x - pos.x, f.y - pos.y).length() < LOB.r + f.r:
					k.arrow_hit.call(s, f)
					g.hurt(f, lb.dmg, p.idx, "main")
			if g.fx.size() < 60: g.add_fx("hit", pos.x, pos.y, p.fx)
	# 꺾이는 화살: 되돌아서면 같은 적을 다시 맞힐 수 있다
	for bd in k.bends:
		bd.t -= dt
		if bd.t <= 0.0:
			bd.s.skip = {}
			bd.s.dmg *= BEND.back
	k.bends = k.bends.filter(func(bd): return bd.t > 0.0 and not bd.s.dead)
	k.lobs = k.lobs.filter(func(lb): return lb.t < LOB.t)
	# 바람 길: 들어온 화살이 한 번 바람을 탄다
	var path: Dictionary = k.path
	if not path.is_empty():
		path.t -= dt
		for s in k.arrows:
			if s.dead or s.get("wind", false): continue
			var q := Vector2(s.x, s.y)
			if Geometry2D.get_closest_point_to_segment(q, path.a, path.b).distance_to(q) < WINDP.w:
				s.wind = true
				s.sp *= WINDP.sp
				s.dmg *= WINDP.k
				s.pen = s.get("pen", 0) + 1
				s.mod = Color(0.8, 1.3, 1.1)
		if path.t <= 0.0: k.path = {}
	k.arrows = k.arrows.filter(func(s): return not s.dead)
	# 말뚝: 1.5초 뒤 터진다
	for st in k.stakes:
		st.t -= dt
		if st.t <= 0.0:
			var e2 = g._foe_by_id.get(st.id)
			var at := Vector2(st.x, st.y)
			if e2 and not e2.dead:
				at = Vector2(e2.x, e2.y)
				g.hurt(e2, st.dmg, p.idx, "sub")
			for f in g.foes:
				if not f.dead and f != e2 and Vector2(f.x - at.x, f.y - at.y).length() < STAKE.r + f.r: g.hurt(f, st.dmg * 0.5, p.idx, "sub")
			g.add_fx("hit", at.x, at.y, p.fx)
	k.stakes = k.stakes.filter(func(st): return st.t > 0.0)
	# 덩굴 발자취: 적 탄을 늦추고(호스트가 위치를 되돌린다) 닿은 적을 조인다
	for tr in k.trails:
		tr.t -= dt
		for b in g.bul:
			if b.dead: continue
			var q2 := Vector2(b.x, b.y)
			if Geometry2D.get_closest_point_to_segment(q2, tr.a, tr.b).distance_to(q2) < VTRAIL.w + b.b.r and g.auth:
				b.x -= cos(b.ang) * b.sp * dt * VTRAIL.slow
				b.y -= sin(b.ang) * b.sp * dt * VTRAIL.slow
		for e3 in g.foes:
			if e3.dead: continue
			var q3 := Vector2(e3.x, e3.y)
			if Geometry2D.get_closest_point_to_segment(q3, tr.a, tr.b).distance_to(q3) < VTRAIL.w + e3.r: g.hurt(e3, VTRAIL.dps * dt, p.idx, "dash")
	k.trails = k.trails.filter(func(tr): return tr.t > 0.0)

## 화살비 (집중 사격이면 원 안에), 세계수 새싹, 숲의 메아리.
## 떨어지는 자리는 무작위 대신 순번으로 정해 코옵 양쪽이 같게 만든다.
func _update_rain(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.rain > 0.0:
		k.rain -= dt
		k.rain_cd -= dt
		var every: float = FOCUSR.every if p.up.focusrain > 0 else 0.045
		if p.up.focusrain > 0:
			var tgt = null
			for e in g.foes:
				if not e.dead and e.y > 0.0 and (tgt == null or e.boss or (not tgt.boss and e.hp > tgt.hp)): tgt = e
			var want: Vector2 = Vector2(tgt.x, tgt.y) if tgt else Vector2(p.x, p.y - 120.0)
			k.circle = k.circle.move_toward(want, FOCUSR.follow * dt)
		while k.rain_cd <= 0.0:
			k.rain_cd += every
			k.rn += 1
			var u: float = fmod(k.rn * 0.6180339, 1.0)
			var x: float = lerp(8.0, g.W - 8.0, u)
			var y0: float = -16.0 - fmod(k.rn * 0.381966, 1.0) * 20.0
			var life := 0.8
			if p.up.focusrain > 0:
				var a: float = k.rn * 2.39996
				var rr: float = FOCUSR.r * sqrt(fmod(k.rn * 0.7548777, 1.0))
				x = k.circle.x + cos(a) * rr
				y0 = -16.0
				life = (k.circle.y + sin(a) * rr + 16.0) / 640.0
				for b in g.bul:
					if not b.dead and Vector2(b.x - x, b.y - (k.circle.y + sin(a) * rr)).length() < 8.0 + b.b.r: g.block_bullet(b)
			elif k.rn % 2 == 0:
				var live: Array = g.foes.filter(func(e): return not e.dead and e.y > 0.0)
				if not live.is_empty():
					var e2 = live[(k.rn / 2) % live.size()]
					x = clamp(e2.x + (u - 0.5) * 24.0, 8.0, g.W - 8.0)
			k.n += 1
			g.add_shot({"x": x, "y": y0, "ang": PI / 2.0, "sp": 640.0, "dmg": 16.0, "r": 5.0, "pen": 2,
				"clear": 7.0, "life": life, "sc": 1.4, "seed": k.n % 4, "owner": p.idx, "src": "burst", "draw": k.draw_arrow})
			k.falls.append(Vector2(x, y0 + 640.0 * life))
			if k.falls.size() > ECHO.n: k.falls.pop_front()
		if k.rain <= 0.0: _echo(g, p, k.falls)
	var sp: Dictionary = k.sap
	if not sp.is_empty():
		sp.t -= dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - sp.x, b.y - sp.y).length() < SAPLING.r: g.block_bullet(b)
		if sp.t <= 0.0:
			var pts: Array = []
			for i in ECHO.n: pts.append(Vector2(sp.x + cos(TAU * i / ECHO.n) * SAPLING.r * 0.5, sp.y + sin(TAU * i / ECHO.n) * SAPLING.r * 0.5))
			_echo(g, p, pts)
			k.sap = {}

## 숲의 메아리: 버스트가 끝나면 화살이 다시 떠올라 적을 쫓는다
func _echo(g, p, pts: Array) -> void:
	if p.up.echo <= 0 or pts.is_empty(): return
	for i in ECHO.n:
		var q: Vector2 = pts[i % pts.size()]
		g.add_shot(_arrow(g, p, q.x, min(q.y, g.H - 20.0), UP + (i - ECHO.n / 2.0) * 0.12, {"dmg": ECHO.dmg, "turn": 7.0, "range": 400.0, "sp": 420.0,
			"life": 2.0, "sc": 1.2, "src": "burst", "echo": true, "mod": Color(0.8, 1.3, 0.7)}))

## 버스트: 화살비. 2.4초 동안 하늘에서 화살이 쏟아진다. 시위도 가득 당겨진다. (변형: 집중 사격, 세계수 새싹)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 420.0, 0.4)
	g.shake = 0.25
	k.pull = 1.0 - 0.0001
	k.falls = []
	if p.up.sapling > 0:
		k.sap = {"x": p.x, "y": p.y, "t": SAPLING.t * p.mods.bdur}
		return
	k.rain = 2.4 * p.mods.bdur
	k.rain_cd = 0.0
	k.circle = Vector2(p.x, p.y - 120.0)

## 대시: 돌진 사격. 돌진하는 동안 고르게 나눠 가까운 적에게 화살을 쏜다.
func on_dash(_g, p) -> void:
	p.kit.volley = 0

## 돌진하는 동안: 진행도가 나눈 자리를 지날 때마다 한 발. 양쪽 화면에서 같은 수가 나가고 피해는 호스트만 준다
func dash_tick(g, p, k: float) -> void:
	if p.up.landing > 0: return
	var kit: Dictionary = p.kit
	var n: int = DASH_ARROWS
	while kit.volley < n and k >= (kit.volley + 0.5) / n:
		kit.volley += 1
		var ang: float = UP
		var tgt = g.nearest(p.x, p.y, 320.0)
		if tgt: ang = atan2(tgt.y - p.y, tgt.x - p.x)
		var o := {"dmg": DASH_ARROW_DMG, "sp": 520.0, "turn": 9.0, "range": 400.0, "life": 1.5, "sc": 1.2, "src": "dash", "dash": true}
		if p.up.windfeather > 0: o.clear = WFEATHER.clear
		g.add_shot(_arrow(g, p, p.x, p.y - 10.0, ang + (kit.volley % 2 * 2 - 1) * 0.25, o))
		kit.flash = 0.1

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.vinetrail > 0: k.trails.append({"a": p.dash_from, "b": p.dash_to, "t": VTRAIL.t})
	if p.up.landing > 0:
		var ang: float = UP
		var tgt = g.nearest(p.x, p.y, 400.0)
		if tgt: ang = atan2(tgt.y - p.y, tgt.x - p.x)
		var o := {"src": "dash", "dash": true, "sc": 1.2}
		if p.up.windfeather > 0: o.clear = WFEATHER.clear
		o.on_hit = func(s, e):
			if p.up.windfeather >= 2: k.pull = min(1.0, k.pull + WFEATHER.pull)
			k.bolt_hit.call(s, e)
		o.pen = 99
		_bolt(g, p, Vector2(p.x, p.y - 10.0), ang, BOLT_DMG * LANDING.k, 1.0, o)
		k.flash = 0.15

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 덩굴 발자취
	for tr in k.trails:
		var ta: float = clamp(tr.t, 0.0, 1.0)
		D.streak(c, tr.a, tr.b, Color("3a8a3a"), 0.7 * ta, 3.0)
		for j in 6:
			var q: Vector2 = tr.a.lerp(tr.b, (j + 0.5) / 6.0)
			D.dot(c, Rect2(roundf(q.x) + (j % 2) * 2 - 1, roundf(q.y), 2, 2), Color(LEAF, ta), 1.0)
	# 세계수 새싹
	if not k.sap.is_empty():
		var sp: Dictionary = k.sap
		var sa: float = clamp(sp.t * 2.0, 0.0, 1.0)
		var grow: float = clamp((SAPLING.t - sp.t) / 1.5, 0.3, 1.0)
		D.ring(c, Vector2(sp.x, sp.y), SAPLING.r, LEAF, 0.5 * sa, 0.0, TAU, 1.0)
		c.draw_rect(Rect2(roundf(sp.x) - 1, roundf(sp.y) - 14.0 * grow, 2, 14.0 * grow), D.tc(Color(0.45, 0.3, 0.15, sa)))
		D.dot(c, Rect2(roundf(sp.x) - 5.0 * grow, roundf(sp.y) - 18.0 * grow, 10.0 * grow, 6.0 * grow), Color(LEAF, sa), 0.8)
	# 집중 사격 원
	if k.rain > 0.0 and p.up.focusrain > 0:
		D.ring(c, k.circle, FOCUSR.r, LEAF, 0.4, 0.0, TAU, 1.0)
	# 바람 길
	if not k.path.is_empty():
		D.streak(c, k.path.a, k.path.b, Color(0.8, 1.0, 0.95), 0.25 * clamp(k.path.t, 0.0, 1.0), WINDP.w)
	# 덩굴: 감긴 칸 수만큼 적 발밑에 초록 점
	for id in k.vines:
		var e = g._foe_by_id.get(id)
		if e == null or e.dead: continue
		for j in k.vines[id]:
			D.dot(c, Rect2(roundf(e.x) - 4.0 + j * 2.5, roundf(e.y + e.r) + 1.0, 2, 2), LEAF, 1.0)
	# 말뚝
	for st in k.stakes:
		var e2 = g._foe_by_id.get(st.id)
		if e2: D.ring(c, Vector2(e2.x, e2.y), e2.r + 3.0 + st.t * 2.0, LEAF, 0.7, 0.0, TAU, 1.0)
	# 곡사 그림자
	for lb in k.lobs:
		var u: float = clamp(lb.t / LOB.t, 0.0, 1.0)
		var sh: Vector2 = lb.from.lerp(lb.to, u)
		c.draw_circle(sh + D.off, 2.0, D.tc(Color(0, 0, 0, 0.35)))
	# 시위: 모이는 만큼 머리 위에 빛 화살이 길어지고, 다 차 가면 밝아진다 (만월이면 둥근 달빛)
	if k.pull > 0.05 and p.dash_t <= 0.0:
		var ln: float = 4.0 + 18.0 * k.pull
		var base := Vector2(p.x, p.y - 22.0)
		var kk: float = 0.35 + 0.65 * k.pull
		if k.pull >= MIN_RELEASE and p.focus_in: kk += 0.25 * sin(g.time * 18.0)
		D.streak(c, base, base + Vector2(0, -ln), LEAF, kk, 1.5)
		D.ring(c, Vector2(p.x, p.y + 2.0), 15.0, LEAF, 0.3 + 0.4 * k.pull, PI * 0.25 + PI * 0.5 * (1.0 - k.pull), PI * 0.75, 1.0)
		# 다 찬 시위: 숨을 맞출 수 있는 동안 고리가 화살 끝으로 좁혀 든다. 지나면 옅은 고리만 남는다
		if k.held > 0.0:
			var hk: float = clamp(1.0 - k.held / BREATH.win, 0.0, 1.0)
			D.ring(c, base + Vector2(0, -ln), 4.0 + 10.0 * hk, Color("fff4c0") if hk > 0.0 else LEAF, 1.0 if hk > 0.0 else 0.35, 0.0, TAU, 1.5)
		if k.moon > 0.0: D.ring(c, base + Vector2(0, -ln), 3.0 + k.moon * 10.0, Color("fff4c0"), 0.8, 0.0, TAU, 1.5)
	# 숨결 잇기: 이은 숨만큼 어깨에 달빛 점
	for i in k.flow:
		D.dot(c, Rect2(roundf(p.x) - 6.0 + i * 4.0, roundf(p.y) + 20.0, 2, 2), Color("fff4c0"), 0.8 * clampf(k.flow_t, 0.2, 1.0))
	# 돌진 사격: 활을 겨눈 채 달린다 (발밑 잎빛 호)
	if p.dash_t > 0.0: D.ring(c, Vector2(p.x, p.y + 2.0), 13.0, LEAF, 0.6, PI * 0.15, PI * 0.85, 1.0)
	if k.flash > 0.0: D.ring(c, Vector2(p.x, p.y - 18.0), 10.0 - k.flash * 30.0, LEAF, k.flash / 0.15, 0.0, TAU, 1.5)
	# 숨을 맞춘 한 발: 화살이 떠난 자리에서 달빛 고리 두 겹이 퍼진다
	if k.wave > 0.0:
		var wk: float = 1.0 - k.wave / 0.3
		for i in 2: D.ring(c, Vector2(p.x, p.y - 24.0), 6.0 + (22.0 - i * 8.0) * wk, Color("fff4c0"), 1.0 - wk, 0.0, TAU, 2.0 - i)
