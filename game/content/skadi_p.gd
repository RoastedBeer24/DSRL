# 스카디 — 설원의 사냥꾼 (보스였던 캐릭터). 오로라 빙하 성채 바깥 설원의 파수꾼. 결투가 아니라 사냥을 한다.
# 키트: 얼음 화살(적을 쫓는다. 맞을 때마다 '사냥감 표식'이 조여든다) / 저격(표식이 다 조이면 숨을 멈추고 한 발) /
#       흰 늑대 둘(기체 가까이 있는 사냥감을 문다. 멀면 곁을 걷는다) / 도약(뛴 자리에 덫을 남긴다. 밟거나 시간이 다 되면 터지며 쫓는 얼음 파편을 낸다. 졸개는 묶고 보스는 약해진다) /
#       버스트 '하늘 사냥'(늑대 울음이 탄을 지우고, 화살비가 쏟아지고, 마지막 한 발. 그동안 늑대는 어디까지든 쫓아가 문다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 보스 것(skadi-*)을 같이 쓴다.
# 양쪽 화면에서 똑같이 돈다: 모습은 각자 그리고 피해·느림·묶기·취약은 g.hurt·g.slow·g.stun·g.vuln 이 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const ICE := Color("6ab4f0")
const PALE := Color("c8ecff")
const DEEP := Color("2c5a94")
const SNOW := Color("f2faff")

var id := "skadi"
var name := "스카디"
var title := "설원의 사냥꾼"
var asset := "skadi"           # assets/characters/skadi-sheet.png. 초상화는 보스 것(assets/bosses/skadi-portrait-*)
var color := Color("9ccff0")
var unlock := true
var unlock_boss := "skadi"     # 보스 스카디를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "skadi"         # 혼자 할 때 보스 스카디가 나오지 않는다
var burst_name := "하늘 사냥"
# 대화 표정: 보스 초상화는 base·angry·soft 셋이라 다른 이름을 이어 준다
var face_alias := {"smile": "soft", "laugh": "soft", "sad": "soft", "flustered": "soft", "teary": "soft",
	"serious": "base", "surprised": "base", "smirk": "base", "smug": "base",
	"resolute": "angry", "shock": "angry", "damaged": "angry", "pout": "base"}
var dash := {"kind": "leap"}

# ── 기본 공격: 얼음 화살. gap 초마다 하나, 적을 쫓는다. 저속이면 곧게, 아니면 좌우로 kick 만큼 번갈아 벌린다 (임시값)
const ARROW := {"gap": 0.17, "dmg": 5.8, "sp": 430.0, "turn": 5.6, "kick": 0.2, "range": 350.0, "life": 2.0}
# ── 고유 사냥감 표식: 화살 need 발이면 잠긴다 → aim 초 동안 숨을 멈춘 뒤 저격 dmg (적 pen+1 명 꿰뚫음). 표식은 keep 초 안 맞으면 풀린다 (임시값)
const PREY := {"need": 12, "keep": 2.6, "aim": 0.3, "dmg": 66.0, "sp": 980.0, "pen": 2, "r": 6.0}
# ── 흰 늑대: 기체에서 range 안의 사냥감(표식이 가장 많은 적)을 bite 초마다 dmg 로 문다 (임시값)
const WOLF := {"n": 2, "range": 185.0, "sp": 330.0, "bite": 0.8, "dmg": 6.8, "sc": 0.62}
# ── 대시 도약: 뛴 자리에 덫. arm 초 뒤부터 적이 r 안에 들거나, 밟히지 않은 채 fuse 초가 지나면 터진다:
#    둘레 boom 안의 적에게 피해 dmg, 졸개는 stun 초 묶이고 보스는 vuln_t 초 동안 받는 피해 +vuln_k. 적을 쫓는 얼음 파편 n 발(하나 shard)이 튄다 (임시값)
const TRAP := {"arm": 0.25, "fuse": 2.0, "r": 13.0, "boom": 24.0, "dmg": 18.0, "stun": 1.6, "vuln_t": 2.5, "vuln_k": 0.1, "max": 4, "n": 6, "shard": 4.5}
# ── 버스트 하늘 사냥 (임시값). rain 발이 dur 초 동안 떨어진다(표적이 warn 초 먼저 보인다): 둘레 r 에 dmg, 탄을 지운다.
#   끝나면 가장 강한 적에게 마지막 한 발 last. frenzy 초 동안 늑대가 거리와 상관없이 문다
const SKY := {"rain": 28, "dur": 1.7, "warn": 0.28, "r": 17.0, "dmg": 9.0, "clear": 22.0, "last": 165.0, "frenzy": 6.0, "delay": 0.45}

# ── 고유 강화 수치 (임시값)
const SPLIT := {"k": 0.45, "spread": 0.34}                                    # 세 갈래 화살 (가운데만 표식)
const HEAVY := {"gap": 0.52, "dmg": 18.0, "pen": 2, "mark": 4}                # 힘껏 당기기
const BITE := {"slow_t": 1.0, "slow_k": 0.2, "vuln_t": 3.0, "vuln_k": 0.1}    # 동상
const KEEN := {"need": 2, "dmg": 1.22}                                       # 매의 눈
const SHARD := {"n": 6, "dmg": 4.5}                                          # 얼음 파편
const RABBIT := {"k": 0.42}                                                  # 두 마리 토끼
const PACK := {"dmg": 1.25}                                                  # 무리 사냥 (2단계: 늑대 하나 더)
const HERD := {"mark": 1, "range": 255.0}                                    # 몰이
const BLIZZ := {"k": 1.6, "slow_t": 1.5, "slow_k": 0.35}                     # 눈보라 사냥
const ALPHA := {"k": 1.8, "bite": 0.6}                                       # 우두머리의 울음
const HOWL := {"slow_t": 2.5, "slow_k": 0.4, "again": 1.4}                   # 긴 울음
const TRAPS := {"clear": 42.0}                                               # 겹덫
const LEAP := {"n": 5, "dmg": 6.0, "spread": 1.0}                            # 뛰어 쏘기
const HOLD := {"k": [0.25, 0.45], "sp": 45.0, "need": 0.6}                     # 숨죽이기(상점): 겨누는 동안(PREY.aim) need 넘게 멈춰 있으면(빠르기 sp 아래) 저격 피해 +k (임시값)
const THROW := {"sp": 340.0, "arm": 0.05}                                     # 덫 던지기(상점): 뛰는 방향으로 날아가 처음 닿은 적에게서 터진다. 빗나가면 사라진다 (임시값)
const FLOWER := {"delay": 1.0, "r": 40.0, "dmg": 26.0}                       # 진화 눈꽃 자리

var stats := {"speed": 160.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"화살이 화나면, 화가 살짝 난 거다. ……웃어도 된다.\"", "lose": "\"……놓쳤다. 이번에는 나를.\""}
var info := {
	"world": "오로라 빙하 성채의 하늘",
	"intro": "오로라 빙하 성채 바깥 설원을 지키는 사냥꾼. 흰 늑대 둘과 함께 다니고, 말수가 적으며, 가끔 아무도 웃지 않는 농담을 한다. 영원의 겨울이 더 번지지 않는 것은 매일 막아 온 덕이다. 이제는 겨울을 시작한 것을 찾아, 그 근원부터 막기로 했다.",
	"trait": "맞힐수록 표식이 조여들고, 다 조이면 크게 한 발. 가까이 다가가면 늑대들이 거든다.",
	"skills": [
		["기본 공격", "얼음 화살. 적을 쫓는다. 맞을 때마다 사냥감 표식이 조여든다."],
		["고유", "사냥감 표식. 화살 12발이면 표식이 잠기고, 잠깐 숨을 멈춘 뒤 꿰뚫는 저격 한 발이 나간다. 한동안 맞히지 못하면 표식이 풀린다."],
		["고유", "흰 늑대 둘. 가까운 사냥감에게 달려들어 문다. 멀리 있으면 곁을 따라 걷는다."],
		["버스트", "하늘 사냥. 늑대 울음이 둘레의 탄을 지우고, 화살비가 쏟아진 뒤 마지막 한 발이 가장 강한 적에게 꽂힌다. 한동안 늑대들은 어디까지든 쫓아가 문다."],
		["대시", "도약. 뛰어오른 자리에 덫을 남긴다. 적이 밟거나 2초가 지나면 터지며 적을 쫓는 얼음 파편을 흩뿌린다. 터질 때 가까이 있던 적은 묶이고, 보스는 잠깐 약해진다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "splitarrow", "branch": "기본 · 변형", "name": "세 갈래 화살", "max": 1, "cat": "atk", "excl": ["heavydraw"],
			"desc": func(_lv): return "화살이 세 갈래로 나간다(한 발 피해 %d%%). 표식은 가운데 화살만 새긴다." % roundi(SPLIT.k * 100.0)},
		{"id": "heavydraw", "branch": "기본 · 변형", "name": "힘껏 당기기", "max": 1, "cat": "atk", "excl": ["splitarrow"],
			"desc": func(_lv): return "%.2f초마다 큰 화살 하나(피해 %d, 적 %d명 꿰뚫음). 한 발에 표식이 %d번 조여든다." % [HEAVY.gap, HEAVY.dmg, HEAVY.pen + 1, HEAVY.mark]},
		{"id": "frostbite", "branch": "기본", "name": "동상", "max": 2, "cat": "atk",
			"desc": func(lv): return "화살에 맞은 적이 %d초 동안 %d%% 느려진다." % [BITE.slow_t, roundi(BITE.slow_k * 100.0)] if lv == 1 \
				else "저격에 맞은 적은 %d초 동안 받는 피해 +%d%%." % [BITE.vuln_t, roundi(BITE.vuln_k * 100.0)]},
		{"id": "keeneye", "branch": "고유", "name": "매의 눈", "max": 2, "cat": "atk",
			"desc": func(lv): return "표식이 화살 %d발 만에 잠긴다." % (PREY.need - KEEN.need) if lv == 1 \
				else "저격 피해 +%d%%." % roundi((KEEN.dmg - 1.0) * 100.0)},
		{"id": "iceshard", "branch": "고유 · 변형", "name": "얼음 파편", "max": 1, "cat": "atk", "excl": ["tworabbits"],
			"desc": func(_lv): return "저격이 꽂히면 얼음 파편 %d개가 튀어 적을 쫓는다(하나 피해 %.1f)." % [SHARD.n, SHARD.dmg]},
		{"id": "tworabbits", "branch": "고유 · 변형", "name": "두 마리 토끼", "max": 1, "cat": "atk", "excl": ["iceshard"],
			"desc": func(_lv): return "저격할 때 다른 적에게도 한 발 더 쏜다(피해 %d%%). 다른 적이 없으면 같은 적에게." % roundi(RABBIT.k * 100.0)},
		{"id": "packhunt", "branch": "늑대", "name": "무리 사냥", "max": 2, "cat": "atk",
			"desc": func(lv): return "늑대가 무는 피해 +%d%%." % roundi((PACK.dmg - 1.0) * 100.0) if lv == 1 else "늑대가 하나 더 따라온다."},
		{"id": "herding", "branch": "늑대", "name": "몰이", "max": 2, "cat": "atk",
			"desc": func(lv): return "늑대가 물 때마다 표식이 %d번 더 조여든다." % HERD.mark if lv == 1 else "늑대가 더 멀리까지 쫓아간다(거리 %d → %d)." % [WOLF.range, HERD.range]},
		{"id": "blizzardhunt", "branch": "버스트 · 변형", "name": "눈보라 사냥", "max": 1, "cat": "atk", "excl": ["alphahowl"],
			"desc": func(_lv): return "화살비가 %d%% 더 쏟아지고, 맞은 적이 느려진다." % roundi((BLIZZ.k - 1.0) * 100.0)},
		{"id": "alphahowl", "branch": "버스트 · 변형", "name": "우두머리의 울음", "max": 1, "cat": "atk", "excl": ["blizzardhunt"],
			"desc": func(_lv): return "늑대가 날뛰는 시간이 %d%% 길어지고, 그동안 %d%% 더 자주 문다." % [roundi((ALPHA.k - 1.0) * 100.0), roundi((1.0 / ALPHA.bite - 1.0) * 100.0)]},
		{"id": "longhowl", "branch": "버스트", "name": "긴 울음", "max": 2, "cat": "def",
			"desc": func(lv): return "늑대 울음에 화면의 적이 %.1f초 동안 %d%% 느려진다." % [HOWL.slow_t, roundi(HOWL.slow_k * 100.0)] if lv == 1 \
				else "%.1f초 뒤 한 번 더 울어 둘레의 탄을 지운다." % HOWL.again},
		{"id": "doubletrap", "branch": "대시", "name": "겹덫", "max": 2, "cat": "def",
			"desc": func(lv): return "내려앉은 자리에도 덫을 하나 더 놓는다." if lv == 1 else "덫이 터질 때 둘레 %d 안의 적 탄을 지운다." % TRAPS.clear},
		{"id": "leapshot", "branch": "대시 · 변형", "name": "뛰어 쏘기", "max": 1, "cat": "atk", "excl": ["skadi_throw"],
			"desc": func(_lv): return "가장 높이 뛴 순간 화살 %d발을 부채로 쏜다(한 발 피해 %d, 표식도 새긴다)." % [LEAP.n, LEAP.dmg]},
		# 진화: 동상 + 매의 눈을 모두 최대로 모으면 나온다
		{"id": "evo_skadi", "branch": "진화", "name": "눈꽃 자리", "max": 1, "cat": "atk", "evo": ["frostbite", "keeneye"],
			"desc": func(_lv): return "저격이 꽂힌 적에게 눈꽃이 피어 %d초 뒤 터진다(반지름 %d, 피해 %d). 꽃이 피어 있는 동안 표식이 두 배로 조여든다." % [FLOWER.delay, FLOWER.r, FLOWER.dmg]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "skadi_throw", "branch": "대시 · 변형", "name": "덫 던지기", "max": 1, "cat": "atk", "excl": ["leapshot"],
			"desc": func(_lv): return "덫을 바닥에 놓지 않고 뛰는 방향으로 던진다. 처음 닿은 적에게서 바로 터지고, 빗나가면 사라진다."},
		{"id": "skadi_hold", "branch": "고유", "name": "숨죽이기", "max": 2, "cat": "atk",
			"desc": func(lv): return ("표식이 잠기고 저격을 겨누는 %.1f초 동안 멈춰 있으면 그 저격 피해 +%d%%." % [PREY.aim, roundi(HOLD.k[0] * 100.0)]) if lv == 1 \
				else "멈춰 서서 겨눈 저격 피해 +%d%% → +%d%%." % [roundi(HOLD.k[0] * 100.0), roundi(HOLD.k[1] * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.0, "n": 0, "prey": {}, "aims": [], "wolves": [], "traps": [], "sky": {}, "frenzy": 0.0, "howl2": -1.0, "flowers": [], "leapt": false,
		"bow_t": 0.0, "steps": [], "px": p.x, "py": p.y}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_arrow = func(c, s):
		var h := Vector2(s.x, s.y)
		var dir := Vector2.from_angle(s.ang)
		var sc: float = s.get("sc", 1.0) * 1.25
		var nr := dir.orthogonal() * 1.9 * sc
		D.streak(c, h - dir * 11.0 * sc, h, ICE, 0.85, 1.3 * sc)
		c.draw_colored_polygon(PackedVector2Array([h + dir * 4.0 * sc, h - dir * 1.5 * sc + nr, h - dir * 1.5 * sc - nr]), SNOW)
	k.draw_snipe = func(c, s):
		var h := Vector2(s.x, s.y)
		var dir := Vector2.from_angle(s.ang)
		var sc: float = s.get("sc", 1.0)
		var tail: Vector2 = h - dir * minf(96.0, s.t * s.sp)
		D.streak(c, tail, h, ICE, 1.0, 4.5 * sc)
		D.streak(c, tail.lerp(h, 0.4), h, PALE, 1.0, 2.0 * sc)
		var nr := dir.orthogonal() * 4.0 * sc
		c.draw_colored_polygon(PackedVector2Array([h + dir * 10.0 * sc, h - dir * 2.0 * sc + nr, h + dir * 1.0, h - dir * 2.0 * sc - nr]), SNOW)
	k.draw_shard = func(c, s):
		var h := Vector2(s.x, s.y)
		var dir := Vector2.from_angle(s.ang)
		D.streak(c, h - dir * 6.0, h + dir * 1.5, PALE, 0.8, 1.6)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps * s.get("fr_k", 1.0))
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.arrow_hit = func(s, e): _arrow_hit(g, p, s, e)
	k.snipe_hit = func(s, e): _snipe_hit(g, p, s, e)
	g.on("kill", func(e, _owner): k.prey.erase(e.id))
	for i in 3: k.wolves.append({"x": p.x, "y": p.y + 20.0, "cd": 0.2 * i, "dir": 1.0, "run": 0.0, "side": 1.0 if i % 2 == 0 else -1.0, "bt": 0.0})

func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE, sp := 1.0) -> void:
	var sh = g.A.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps / sp, "owner": -1, "fr_k": sp,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

func _strongest(g):
	var best = null
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > C.H: continue
		if e.boss and g.boss_invuln(e): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

func _foe_by(g, eid: int):
	for e in g.foes:
		if e.id == eid and not e.dead: return e
	return null

# ══ 기본 공격: 얼음 화살
func _arrow(g, p, x: float, y: float, a: float, o := {}) -> void:
	var s := {"x": x, "y": y, "ang": a, "sp": ARROW.sp, "dmg": ARROW.dmg, "r": 4.0, "turn": ARROW.turn, "range": ARROW.range, "life": ARROW.life,
		"owner": p.idx, "src": "main", "mark": 1, "draw": p.kit.draw_arrow, "on_hit": p.kit.arrow_hit}
	s.merge(o, true)
	g.add_shot(s)

func _arrow_hit(g, p, s: Dictionary, e) -> void:
	if p.up.frostbite > 0 and e.slow_t < 0.4: g.slow(e, BITE.slow_t, BITE.slow_k)
	if s.mark > 0: _mark(g, p, e, s.mark)
	p.kit.n += 1
	if p.kit.n % 3 == 0: _vfx(g, p, "sigrip-shatter", s.x, s.y, 0.0, 0.3, Color.WHITE, 1.6)

func _need(p) -> int:
	return PREY.need - (KEEN.need if p.up.keeneye > 0 else 0)

## 사냥감 표식: 다 조이면 잠기고 저격을 준비한다
func _mark(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	if e.dead or (e.boss and g.boss_invuln(e)): return
	var m: Dictionary = k.prey.get(e.id, {"n": 0, "t": 0.0, "e": e, "lock": 0.0, "pop": 0.0})
	if m.lock > 0.0: return   # 겨누는 동안에는 쌓이지 않는다
	if p.up.get("evo_skadi", 0) > 0 and k.flowers.any(func(f): return f.eid == e.id): n *= 2
	m.n += n
	m.t = PREY.keep
	m.pop = 0.1
	k.prey[e.id] = m
	if m.n < _need(p): return
	m.n = 0
	m.lock = PREY.aim
	k.aims.append({"eid": e.id, "t": 0.0, "k": 1.0})
	if p.up.tworabbits > 0:
		var o = null
		var bd := 1e9
		for f in g.foes:
			if f.dead or f.id == e.id or f.y < 0.0 or f.y > C.H: continue
			var d: float = Vector2(f.x - e.x, f.y - e.y).length()
			if d < bd:
				bd = d
				o = f
		k.aims.append({"eid": o.id if o else e.id, "t": -0.08, "k": RABBIT.k})
	_sfx(g, "tick", 0.05, 0.8)

func _snipe(g, p, eid: int, kk: float) -> void:
	var k: Dictionary = p.kit
	var e = _foe_by(g, eid)
	if e == null: e = _strongest(g)
	if e == null: return
	var hx: float = p.x
	var hy: float = p.y - 18.0
	k.bow_t = 0.2
	g.add_shot({"x": hx, "y": hy, "ang": atan2(e.y - hy, e.x - hx), "sp": PREY.sp, "dmg": PREY.dmg * kk * (KEEN.dmg if p.up.keeneye >= 2 else 1.0), "r": PREY.r,
		"turn": 16.0, "lock": e.id, "range": 600.0, "pen": PREY.pen, "life": 1.2, "owner": p.idx, "src": "sub", "eid": e.id, "sc": 0.75 + 0.25 * kk,
		"draw": k.draw_snipe, "on_hit": k.snipe_hit})
	_vfx(g, p, "sigrip-shatter", hx, hy, 0.0, 0.6, Color.WHITE, 1.6)
	_sfx(g, "dash", 0.05, 0.9)

func _snipe_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	_vfx(g, p, "skadi-bloom", s.x, s.y, 0.0, 0.9 * s.sc, Color.WHITE, 1.3)
	g.shake = maxf(g.shake, 0.12)
	_sfx(g, "pop", 0.05, 0.8)
	if e.id != s.eid: return
	s.erase("turn")   # 노린 적을 꿰뚫은 뒤에는 곧게 날아간다
	if p.up.frostbite >= 2: g.vuln(e, BITE.vuln_t, BITE.vuln_k)
	if p.up.iceshard > 0:
		for i in SHARD.n:
			var sa: float = i * TAU / SHARD.n + 0.3   # 몸 밖에서 튀어 나갔다가 돌아와 꽂힌다
			g.add_shot({"x": e.x + cos(sa) * (e.r + 9.0), "y": e.y + sin(sa) * (e.r + 9.0), "ang": sa, "sp": 230.0, "dmg": SHARD.dmg, "r": 4.0, "turn": 9.0, "range": 260.0, "life": 1.4,
				"owner": p.idx, "src": "sub", "draw": k.draw_shard})
	if p.up.get("evo_skadi", 0) > 0 and k.flowers.size() < 6 and not k.flowers.any(func(f): return f.eid == e.id):
		k.flowers.append({"eid": e.id, "e": e, "x": e.x, "y": e.y, "t": 0.0})

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.bow_t = maxf(0.0, k.bow_t - dt)
	var heavy: bool = p.up.heavydraw > 0
	k.cd -= dt
	if not p.firing: k.cd = maxf(k.cd, 0.0)
	elif k.cd <= 0.0:
		k.cd += (HEAVY.gap if heavy else ARROW.gap) * p.mods.rate
		k.sd = -k.get("sd", 1.0)
		var hx: float = p.x + k.sd * 3.0
		var hy: float = p.y - 16.0
		if heavy: _arrow(g, p, p.x, hy, UP, {"dmg": HEAVY.dmg, "pen": HEAVY.pen, "mark": HEAVY.mark, "sc": 1.6, "r": 5.5})
		elif p.up.splitarrow > 0:
			for j in 3: _arrow(g, p, p.x, hy, UP + (j - 1) * SPLIT.spread, {"dmg": ARROW.dmg * SPLIT.k, "mark": 1 if j == 1 else 0, "sc": 0.85})
		else: _arrow(g, p, hx, hy, UP + k.sd * ARROW.kick * (1.0 - p.focus))
	# ── 표식: 오래 못 맞히면 풀린다. 잠긴 동안은 유지
	for eid in k.prey.keys():
		var m: Dictionary = k.prey[eid]
		m.pop = maxf(0.0, m.pop - dt)
		if m.lock > 0.0: m.lock = maxf(0.0, m.lock - dt)
		else: m.t -= dt
		if m.e.dead or m.t <= 0.0: k.prey.erase(eid)
	# 숨죽이기: 겨누는 동안 얼마나 멈춰 있었는지 잰다 (자리 변화로 보므로 상대 화면에서도 된다)
	var still: bool = p.dash_t <= 0.0 and Vector2(p.x - k.px, p.y - k.py).length() <= HOLD.sp * dt
	k.px = p.x
	k.py = p.y
	for a in k.aims:
		a.t += dt
		if still: a.st = a.get("st", 0.0) + dt
		if a.t < PREY.aim: continue
		if p.up.skadi_hold > 0 and a.get("st", 0.0) >= PREY.aim * HOLD.need: a.k *= 1.0 + HOLD.k[mini(p.up.skadi_hold, 2) - 1]
		_snipe(g, p, a.eid, a.k)
	k.aims = k.aims.filter(func(a): return a.t < PREY.aim)
	for f in k.flowers:
		f.t += dt
		if not f.e.dead:
			f.x = f.e.x
			f.y = f.e.y
		if f.t >= FLOWER.delay:
			var q := Vector2(f.x, f.y)
			for e in g.foes:
				if not e.dead and q.distance_to(Vector2(e.x, e.y)) < FLOWER.r + e.r: g.hurt(e, FLOWER.dmg, p.idx, "sub")
			_vfx(g, p, "sigrip-shatter", f.x, f.y, 0.0, 1.6)
			_vfx(g, p, "skadi-bloom", f.x, f.y, 0.0, 1.5)
			_sfx(g, "boom", 0.08, 0.4)
	k.flowers = k.flowers.filter(func(f): return f.t < FLOWER.delay)
	_update_wolves(g, p, dt)
	_update_traps(g, p, dt)
	_update_sky(g, p, dt)
	for s in k.steps: s.t += dt
	k.steps = k.steps.filter(func(s): return s.t < 0.7)

# ══ 흰 늑대
func _wolf_n(p) -> int:
	return WOLF.n + (1 if p.up.packhunt >= 2 else 0)

func _update_wolves(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.frenzy = maxf(0.0, k.frenzy - dt)
	var fz: bool = k.frenzy > 0.0
	var rng_: float = HERD.range if p.up.herding >= 2 else WOLF.range
	# 사냥감: 닿는 거리 안에서 표식이 가장 많은 적, 없으면 가장 가까운 적
	var prey = null
	var best := -1e9
	for e in g.foes:
		if e.dead or e.y < 0.0 or e.y > C.H or (e.boss and (g.boss_invuln(e) or g.foe_away(e))): continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length() - e.r
		if not fz and d > rng_: continue
		var sc: float = (k.prey[e.id].n * 40.0 if k.prey.has(e.id) else 0.0) + (400.0 if e.boss else 0.0) - d
		if sc > best:
			best = sc
			prey = e
	for i in _wolf_n(p):
		var w: Dictionary = k.wolves[i]
		w.cd -= dt
		w.bt = maxf(0.0, w.bt - dt)
		var to := Vector2(p.x + [-24.0, 24.0, 0.0][i], p.y + [12.0, 16.0, 26.0][i])
		var hunting: bool = prey != null and p.firing
		if hunting:
			# 물기 전에는 옆으로 돌아 자리를 잡고, 물 때 달려든다
			var near: bool = w.cd < 0.18
			to = Vector2(prey.x + w.side * (prey.r + (4.0 if near else 22.0)), prey.y + 6.0 + i * 5.0)
		var pos := Vector2(w.x, w.y)
		var dv: Vector2 = to - pos
		var sp: float = WOLF.sp * (1.35 if fz else 1.0) * (1.0 if hunting or dv.length() > 40.0 else 0.6)
		var mv: Vector2 = dv.limit_length(sp * dt)
		w.x += mv.x
		w.y += mv.y
		w.run = lerpf(w.run, clampf(mv.length() / maxf(dt, 0.001) / 120.0, 0.0, 1.0), minf(1.0, dt * 10.0))
		if hunting and dv.length() < 60.0: w.dir = signf(prey.x - w.x) if absf(prey.x - w.x) > 1.0 else w.dir
		elif absf(mv.x) > 0.4: w.dir = signf(mv.x)
		if hunting and w.cd <= 0.0 and Vector2(prey.x - w.x, prey.y - w.y).length() < prey.r + 18.0:
			w.cd = WOLF.bite * (ALPHA.bite if fz and p.up.alphahowl > 0 else 1.0)
			w.side = -w.side
			w.bt = 0.16
			g.hurt(prey, WOLF.dmg * (PACK.dmg if p.up.packhunt > 0 else 1.0), p.idx, "burst" if fz else "sub")
			_vfx(g, p, "skadi-snap", prey.x + w.dir * -4.0, prey.y + 2.0, 0.0, 0.55, Color.WHITE, 1.8)
			_sfx(g, "pop", 0.1, 0.35)
			if p.up.herding > 0: _mark(g, p, prey, HERD.mark)
			if prey.dead: prey = null

# ══ 대시: 도약과 덫
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.leapt = false
	_lay_trap(g, p, p.dash_from.x, p.dash_from.y + 10.0)
	_vfx(g, p, "sigrip-feather-pop", p.dash_from.x, p.dash_from.y + 14.0, 0.0, 1.2)

func _lay_trap(_g, p, x: float, y: float) -> void:
	var k: Dictionary = p.kit
	var z := {"x": x, "y": y, "t": 0.0}
	if p.up.skadi_throw > 0:   # 덫 던지기: 뛰는 쪽으로 날아간다 (벽에 막혀 제자리면 위로)
		var d: Vector2 = p.dash_to - p.dash_from
		z.v = (d.normalized() if d.length() > 1.0 else Vector2.UP) * THROW.sp
	k.traps.append(z)
	if k.traps.size() > TRAP.max: k.traps.pop_front()

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	if k.leapt or kk < 0.5: return
	k.leapt = true
	if p.up.leapshot == 0: return
	var pos: Vector2 = g.dash_at(p, kk)
	var e = g.nearest(pos.x, pos.y, ARROW.range)
	var a: float = atan2(e.y - pos.y, e.x - pos.x) if e else UP
	for i in LEAP.n:
		_arrow(g, p, pos.x, pos.y - p.hop, a + (float(i) / (LEAP.n - 1) - 0.5) * LEAP.spread, {"dmg": LEAP.dmg, "src": "dash"})
	k.bow_t = 0.2

func on_dash_end(g, p) -> void:
	if p.up.doubletrap > 0: _lay_trap(g, p, p.dash_to.x, p.dash_to.y + 10.0)
	_vfx(g, p, "sigrip-feather-pop", p.dash_to.x, p.dash_to.y + 14.0, 0.0, 0.9)

func _update_traps(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for z in k.traps:
		z.t += dt
		if z.has("v"):
			z.x += z.v.x * dt
			z.y += z.v.y * dt
			if z.t >= TRAP.fuse or z.x < -12.0 or z.x > C.W + 12.0 or z.y < -12.0 or z.y > C.H + 12.0:
				z.t = 999.0
				continue
		if z.t < (THROW.arm if z.has("v") else TRAP.arm): continue
		var q := Vector2(z.x, z.y)
		if z.t >= TRAP.fuse or g.foes.any(func(e): return not e.dead and q.distance_to(Vector2(e.x, e.y)) < TRAP.r + e.r):
			z.t = 999.0
			_trap_burst(g, p, q)
	k.traps = k.traps.filter(func(z): return z.t < TRAP.fuse)

## 덫이 터진다: 가까운 적을 묶고(보스는 약해지고), 쫓는 얼음 파편이 둘레로 튄다
func _trap_burst(g, p, q: Vector2) -> void:
	for e in g.foes:
		if e.dead or q.distance_to(Vector2(e.x, e.y)) > TRAP.boom + e.r: continue
		g.hurt(e, TRAP.dmg, p.idx, "dash")
		if e.dead: continue
		if e.boss: g.vuln(e, TRAP.vuln_t, TRAP.vuln_k)
		else: g.stun(e, TRAP.stun)
	for i in TRAP.n:
		g.add_shot({"x": q.x, "y": q.y, "ang": UP + (i + 0.5) * TAU / TRAP.n, "sp": 300.0, "dmg": TRAP.shard, "r": 4.0, "turn": 7.5, "range": 420.0, "life": 2.4,
			"owner": p.idx, "src": "dash", "sc": 0.8, "draw": p.kit.draw_arrow})
	_vfx(g, p, "skadi-snap", q.x, q.y, 0.0, 1.0)
	_vfx(g, p, "sigrip-shatter", q.x, q.y, 0.0, 0.9)
	_sfx(g, "pop", 0.05, 0.8)
	if p.up.doubletrap >= 2:
		for b in g.bul:
			if not b.dead and q.distance_to(Vector2(b.x, b.y)) < TRAPS.clear + b.b.r: g.block_bullet(b)

# ══ 버스트: 하늘 사냥
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var n: int = roundi(SKY.rain * (BLIZZ.k if p.up.blizzardhunt > 0 else 1.0))
	k.sky = {"t": 0.0, "n": n, "i": 0, "hits": [], "seed": k.n, "last": false, "dur": SKY.dur}
	k.frenzy = SKY.frenzy * p.mods.bdur * (ALPHA.k if p.up.alphahowl > 0 else 1.0) + SKY.delay
	_howl(g, p)
	if p.up.longhowl > 0:
		for e in g.foes: g.slow(e, HOWL.slow_t, HOWL.slow_k)
	if p.up.longhowl >= 2: k.howl2 = HOWL.again
	k.bow_t = 0.6
	_vfx(g, p, "skadi-volley", p.x, p.y - 30.0)

## 늑대 울음: 둘레의 탄을 지우는 물결
func _howl(g, p) -> void:
	g.clear_ring(p.x, p.y, 300.0, 0.6)
	g.shake = maxf(g.shake, 0.12)
	for i in _wolf_n(p):
		var w: Dictionary = p.kit.wolves[i]
		_vfx(g, p, "skadi-howl", w.x, w.y - 10.0, UP, 0.8)
	_sfx(g, "shift", 0.1, 0.9)

func _update_sky(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.howl2 >= 0.0:
		k.howl2 -= dt
		if k.howl2 < 0.0: _howl(g, p)
	var y: Dictionary = k.sky
	if y.is_empty(): return
	y.t += dt
	# 화살 한 발씩: 셋 가운데 둘은 가장 강한 적 둘레, 하나는 화면에 고르게 (어느 쪽에서나 같은 자리)
	while y.i < y.n and y.t >= SKY.delay + y.dur * float(y.i) / y.n:
		var i: int = y.i
		y.i += 1
		var tgt = _strongest(g)
		var q := Vector2(fposmod(i * 83.0 + y.seed * 17.0, C.W - 30.0) + 15.0, 40.0 + fposmod(i * 57.0, 250.0))
		if tgt and i % 3 != 0: q = Vector2(tgt.x, tgt.y) + Vector2.from_angle(i * 2.4) * (4.0 + fposmod(i * 7.0, 22.0))
		y.hits.append({"p": q, "t": 0.0})
	for h in y.hits:
		h.t += dt
		if h.t < SKY.warn or h.get("done", false): continue
		h.done = true
		for e in g.foes:
			if e.dead or h.p.distance_to(Vector2(e.x, e.y)) > SKY.r + e.r: continue
			g.hurt(e, SKY.dmg, p.idx, "burst")
			if p.up.blizzardhunt > 0: g.slow(e, BLIZZ.slow_t, BLIZZ.slow_k)
		for b in g.bul:
			if not b.dead and h.p.distance_to(Vector2(b.x, b.y)) < SKY.clear + b.b.r: g.block_bullet(b)
		_vfx(g, p, "sigrip-shatter", h.p.x, h.p.y, 0.0, 0.6, Color.WHITE, 1.4)
		_sfx(g, "pop", 0.07, 0.4)
	y.hits = y.hits.filter(func(h): return h.t < SKY.warn + 0.12)
	# 마지막 한 발
	if not y.last and y.t >= SKY.delay + y.dur + 0.35:
		y.last = true
		var e = _strongest(g)
		if e:
			k.bow_t = 0.25
			g.add_shot({"x": p.x, "y": p.y - 18.0, "ang": atan2(e.y - p.y + 18.0, e.x - p.x), "sp": PREY.sp, "dmg": SKY.last, "r": 9.0, "turn": 16.0, "lock": e.id, "range": 600.0,
				"pen": 3, "life": 1.2, "owner": p.idx, "src": "burst", "eid": -1, "sc": 1.7, "draw": k.draw_snipe, "on_hit": k.snipe_hit})
			g.shake = maxf(g.shake, 0.25)
			_sfx(g, "boom", 0.05, 0.7)
	if y.last and y.hits.is_empty() and y.i >= y.n: k.sky = {}

# ══ 그리기
## 적 아래: 덫, 화살비 표적
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var ts: Dictionary = g.A.fx["skadi-trap"]
	for z in k.traps:
		if z.t > TRAP.fuse: continue
		var a: float = clampf(z.t / TRAP.arm, 0.0, 1.0)
		# 터질 때가 가까우면 하늘빛 고리가 덫으로 조여든다
		var u: float = clampf((z.t - TRAP.fuse + 0.8) / 0.8, 0.0, 1.0)
		if u > 0.0: D.ring(c, Vector2(z.x, z.y), lerpf(TRAP.boom, 8.0, u), ICE, 0.3 + 0.6 * u, 0.0, TAU, 1.2)
		D.fx_frame(c, ts, D.loop_frame(g, ts), z.x, z.y, 0.9, Color(1, 1, 1, a))
	if not k.sky.is_empty():
		for h in k.sky.hits:
			var u: float = clampf(h.t / SKY.warn, 0.0, 1.0)
			D.ring(c, h.p, SKY.r * (1.5 - 0.7 * u), ICE, 0.25 + 0.45 * u, 0.0, TAU, 1.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	_draw_wolves(c, g, p)
	# 사냥감 표식: 맞을수록 조여드는 눈금 고리, 잠기면 십자
	var need: float = _need(p)
	for eid in k.prey:
		var m: Dictionary = k.prey[eid]
		var e = m.e
		if e.dead: continue
		var q := Vector2(e.x, e.y)
		if m.lock > 0.0:
			var v: float = 1.0 - m.lock / PREY.aim
			var r2: float = e.r + 5.0 - 3.0 * v
			D.ring(c, q, r2, SNOW, 0.9, 0.0, TAU, 1.2)
			for j in 4:
				var d := Vector2.from_angle(j * PI / 2.0)
				D.streak(c, q + d * (r2 + 16.0 - 8.0 * v), q + d * (r2 - 4.0), PALE, 0.95, 1.2)
			continue
		var u: float = clampf(m.n / need, 0.0, 1.0)
		var fade: float = clampf(m.t / 0.6, 0.0, 1.0)
		var r: float = e.r + 20.0 - 14.0 * u + m.pop * 14.0
		var rot: float = u * PI * 0.75 + g.time * 0.3
		for j in 4:
			var a0: float = rot + j * PI / 2.0
			D.ring(c, q, r, ICE.lerp(PALE, u), (0.3 + 0.5 * u) * fade, a0 - 0.25 - 0.4 * u, a0 + 0.25 + 0.4 * u, 1.0)
			var d2 := Vector2.from_angle(a0)
			c.draw_line(q + d2 * (r - 3.0), q + d2 * (r + 2.0), Color(SNOW, 0.8 * fade), 1.0)
	# 겨누는 동안: 활에서 사냥감까지 가는 줄
	for a in k.aims:
		var e2 = _foe_by(g, a.eid)
		if e2 == null or a.t < 0.0: continue
		var v2: float = clampf(a.t / PREY.aim, 0.0, 1.0)
		c.draw_line(Vector2(p.x, p.y - 18.0), Vector2(e2.x, e2.y), Color(PALE, 0.12 + 0.35 * v2), 1.0)
		D.ring(c, Vector2(p.x, p.y - 18.0), 12.0 * (1.0 - v2) + 2.0, PALE, v2, 0.0, TAU, 1.0)
	# 눈꽃
	for f in k.flowers:
		var w: float = clampf(f.t / FLOWER.delay, 0.0, 1.0)
		for i in 6:
			var an: float = i * TAU / 6.0 + w * 0.5
			var tip := Vector2(f.x, f.y) + Vector2.from_angle(an) * (8.0 + 20.0 * w)
			D.streak(c, Vector2(f.x, f.y), tip, ICE, 0.35 + 0.55 * w, 1.4)
			for sd in [-0.6, 0.6]: c.draw_line(tip.lerp(Vector2(f.x, f.y), 0.35), tip.lerp(Vector2(f.x, f.y), 0.35) + Vector2.from_angle(an + sd) * 6.0 * w, Color(PALE, 0.7), 1.0)
	# 화살비: 하늘에서 내려오는 화살
	if not k.sky.is_empty():
		for h in k.sky.hits:
			if h.t >= SKY.warn: continue
			var u3: float = h.t / SKY.warn
			var tip2: Vector2 = h.p + Vector2(14.0, -150.0) * (1.0 - u3)
			D.streak(c, tip2 + Vector2(3.0, -30.0), tip2, ICE, 0.4 + 0.6 * u3, 2.0)
	if k.bow_t > 0.0: D.ring(c, Vector2(p.x, p.y - 18.0), 9.0, PALE, clampf(k.bow_t / 0.2, 0.0, 1.0) * 0.8, PI * 1.1, PI * 1.9, 1.2)

## 흰 늑대: 달리는 옆모습. 곁을 걸을 때는 천천히, 물 때는 앞으로 덤빈다
func _draw_wolves(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var sh: Dictionary = g.A.fx["skadi-wolf"]
	var fz: bool = k.frenzy > 0.0
	for i in _wolf_n(p):
		var w: Dictionary = k.wolves[i]
		var fr: int = int(g.time * sh.fps * (0.45 + 0.75 * w.run) + i * 3) % sh.n
		var r: Rect2 = sh.frames[fr]
		var sc: float = WOLF.sc
		var lunge: float = sin(clampf(w.bt / 0.16, 0.0, 1.0) * PI) * 7.0
		var at := Vector2(w.x + w.dir * lunge, w.y)
		c.draw_circle(at + Vector2(0, 9.0), 7.0, Color(0, 0, 0, 0.22))
		var xf: Vector2 = Vector2(-sc if w.dir < 0.0 else sc, sc) / float(sh.d)
		c.draw_set_transform(at + D.off, 0.0, xf)
		c.draw_texture_rect_region(sh.tex, Rect2(-sh.pv[fr], r.size), r, Color(1.15, 1.2, 1.3) if fz else Color.WHITE)
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		D._glow(sh, fr, Rect2(-sh.pv[fr], r.size), Transform2D(0.0, xf, 0.0, at + D.off), Color(1, 1, 1), 0.8 if fz else 0.25)
		if fz: D.dot(c, Rect2(at.x + w.dir * 11.0, at.y - 5.0, 1.5, 1.5), ICE, 0.9)
