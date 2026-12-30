# 바리 — 무조신. 구름 산맥의 무당. 과거는 불명으로 남긴다 (docs/STORY.md 0.10: 대사·소개에서 밝히지 않는다).
# 키트: 오색 천(다섯 빛깔 천이 차례로 적을 쫓아가 감긴다) / 방울(때마다 울려 감긴 천을 한꺼번에 떤다. 감긴 만큼 세다) /
#       아뢰야식(천이 맞을 때마다 씨앗이 남는다. 여덟 칸이 차면 저속일 때 서천꽃 한 송이가 핀다:
#         뼈살이 앞으로 꿰뚫음 → 살살이 둘레의 탄 지움 → 피살이 피해가 이어짐 → 숨살이 버스트 충전) /
#       대시 초승달 작두(지나간 길을 벤다) /
#       버스트 '서천꽃밭'(신당 문이 열리고 꽃밭이 아래에서 위로 물결친다. 닿은 탄은 꽃잎이 되고, 끝에 멸망꽃이 피었다 지며 큰 피해).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 그림은 assets/characters/bari-*.png, 이펙트는 bari-bloom·bari-doom·bari-cut(베기)·bari-tide(꽃 물결)·bari-portal(신당 문 안)·bari-chime(방울 소리)·bari-seed(씨앗)·strip-silk(천의 결).
# 양쪽 화면에서 똑같이 돈다: 모습은 각자 그리고 피해·상태는 g.hurt·g.stun·g.vuln 이 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const T_PETAL = preload("res://assets/bullets/pspetal-pink.png")
const UP := -PI / 2.0
# 오방색: 청·적·황·백·흑 (흑은 배경에 묻히지 않게 보랏빛을 띤다)
const FIVE := [Color("3f78f0"), Color("ec3a4a"), Color("ffc83c"), Color("f6f0ff"), Color("7a5aa8")]
const GOLD := Color("ffc84a")
const FLOWERS := ["bari-bloom-bone", "bari-bloom", "bari-bloom-blood", "bari-bloom-breath"]   # 뼈살이·살살이·피살이·숨살이
const FCOL := [Color("fff4dc"), Color("ff96b8"), Color("ff4a4e"), Color("6ab4ff")]

var id := "bari"
var name := "바리"
var title := "무조신"
var asset := "bari"          # assets/characters/bari-sheet.png, 초상화 bari-portrait(-smile·-stern·-open)
var color := Color("e8485a")
var unlock := true
var burst_name := "서천꽃밭"
# 대사는 base·smile·stern·open(눈을 뜬 얼굴)으로 쓴다. 공용 자리에서 쓰는 다른 이름만 이어 준다
var face_alias := {"laugh": "smile", "serious": "stern", "resolute": "open", "angry": "stern", "damaged": "stern", "sad": "base", "worried": "base", "surprised": "open"}
var dash := {"kind": "charge", "time": 0.2}

# ── 기본 공격: 오색 천. gap 초마다 한 폭 (임시값)
const CLOTH := {"gap": 0.2, "dmg": 9.2, "sp": 330.0, "turn": 7.0, "range": 380.0, "life": 1.8, "kick": 0.9}
# ── 보조 방울: gap 초마다 울려, 감긴 천 하나에 dmg. 적 하나에 cap 폭까지 감긴다 (임시값)
const BELL := {"gap": 2.4, "dmg": 8.4, "cap": 5}
# ── 고유 아뢰야식: 천이 need 번 맞을 때마다 씨앗 하나, 여덟 칸. 저속 중 꽃 하나에 gap 초 (임시값)
const SEED := {"n": 8, "need": 1.6, "gap": 0.35}
const BONE := {"dmg": 58.0, "sp": 420.0, "r": 9.0, "pen": 8}          # 뼈살이
const FLESH := {"r": 66.0, "dmg": 26.0}                                # 살살이
const BLOOD := {"t": 4.0, "dps": 15.0}                                 # 피살이
const BREATH := {"gauge": 9.0, "dmg": 22.0, "r": 48.0}                 # 숨살이
# ── 대시 초승달 작두 (임시값)
const JAKDU := {"w": 15.0, "dmg": 30.0}
# ── 버스트 서천꽃밭 (임시값). open 초에 문이 열리고 gap 초마다 꽃 물결 n 번이 rise 초 동안 아래에서 위로. 끝에 멸망꽃 doom
const FIELD := {"open": 0.55, "n": 6, "gap": 0.42, "rise": 0.75, "dmg": 37.0, "h": 34.0, "doom": 215.0, "doom_r": 46.0, "doom_t": 0.62, "tail": 0.6}

# 신당 문의 크기: 문지방 높이(그림 바닥에서), 문짝 하나의 폭
const GATE := {"sill": -13.5, "half": 37.0}

# ── 고유 강화 수치 (임시값)
const TWIN := {"k": 0.6}                                     # 겹천
const SILK := {"every": 5, "dmg": 50.0, "pen": 3, "wrap": 3} # 긴 명주
const TIE := {"cap": 3, "k": 1.5}                            # 매듭 풀이
const SEVEN := {"gap": 0.62, "k": 0.8 }                      # 칠성방울
const BARA := {"gap": 1.45, "k": 1.6, "r": 44.0, "stun": 0.6}   # 바라
const WORD := {"t": 1.6, "k": 0.06, "echo": 0.5, "same": 0.2, "range": 130.0}   # 공수
const SCENT := {"graze": 0.5, "keep": 3}                     # 훈습
const ROAD := {"n": 3, "k": 0.6}                             # 꽃길
const TRI := {"n": 3, "k": 0.44}                             # 세 송이 멸망꽃
const WARD := {"t": 6.0, "k": 2.0}                           # 꽃감관
const PAIR := {"wait": 0.3, "k": 0.7}                        # 쌍작두
const BARE := {"wrap": 2, "cd": 0.8}                         # 맨발
const ANKLET := {"k": 1.1}                                   # 발방울(상점): 방울이 저절로 울리지 않고 대시를 마칠 때 울린다 (임시값)
const DOUBLE := {"k": [2.5, 3.3]}                            # 겹꽃(상점): 씨앗을 두 겹 채워 피운 꽃의 위력 배율. 한 겹이면 그대로 (임시값)
const FULL := {"k": 1.15}                                    # 진화 만화방창

var stats := {"speed": 152.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"오늘 본 것은 모두 담아 두겠어. 진 꽃까지.\"", "lose": "\"꽃은 지는 것까지가 꽃이라네. 다시 피면 되지.\""}
var info := {
	"world": "구름 산맥 · 달밤 장터",
	"intro": "구름 산맥의 산길과 장터를 오가는 무당. 늘 실눈을 뜨고 조용히 웃는다. 어디서 왔는지는 아무도 모르고, 물어도 답하지 않는다. 새로 배우고 하나하나 담아 두는 것을 즐기며, 잊는 것을 싫어한다. 균열이 산맥까지 번지자 막으러 나섰다.",
	"trait": "맞힌 만큼 씨앗이 남고, 저속으로 멈춰 서면 꽃이 핀다. 꽃 네 가지는 정해진 차례로 피니 다음 꽃을 보고 멈출 때를 고른다.",
	"skills": [
		["기본 공격", "오색 천. 다섯 빛깔 천이 차례로 날아가 적을 쫓고, 맞은 적에게 감긴다(5폭까지)."],
		["보조", "방울. 2.4초마다 울려 감긴 천을 한꺼번에 떤다. 많이 감겨 있을수록 세다."],
		["고유", "아뢰야식. 천이 맞을 때마다 씨앗이 남는다. 여덟 칸이 차면 저속일 때 서천꽃이 한 송이씩 핀다. 뼈살이는 앞으로 꿰뚫고, 살살이는 둘레의 탄을 지우고, 피살이는 4초 동안 피해를 잇고, 숨살이는 버스트를 채운다."],
		["버스트", "서천꽃밭. 신당 문이 열리고 꽃밭이 아래에서 위로 물결친다. 닿은 탄은 꽃잎이 된다. 마지막에 멸망꽃이 피었다 지며 큰 피해를 준다."],
		["대시", "초승달 작두. 달빛 날을 밟고 미끄러지며 지나간 길의 적을 벤다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "twincloth", "branch": "기본 · 변형", "name": "겹천", "max": 1, "cat": "atk", "excl": ["longsilk"],
			"desc": func(_lv): return "천이 두 폭씩 양옆으로 나가 서로 다른 적을 쫓는다(한 폭 피해 %d%%)." % roundi(TWIN.k * 100.0)},
		{"id": "longsilk", "branch": "기본 · 변형", "name": "긴 명주", "max": 1, "cat": "atk", "excl": ["twincloth"],
			"desc": func(_lv): return "다섯 폭을 하나로 이은 긴 명주를 던진다(피해 %d, 적 %d명 꿰뚫음). 한 번에 %d폭씩 감긴다." % [SILK.dmg, SILK.pen + 1, SILK.wrap]},
		{"id": "untie", "branch": "기본", "name": "매듭 풀이", "max": 2, "cat": "atk",
			"desc": func(lv): return "적 하나에 천이 %d폭까지 감긴다." % (BELL.cap + TIE.cap) if lv == 1 \
				else "다섯 빛깔이 다 감긴 적은 방울 피해 +%d%%." % roundi((TIE.k - 1.0) * 100.0)},
		{"id": "sevenbell", "branch": "방울 · 변형", "name": "칠성방울", "max": 1, "cat": "atk", "excl": ["bara", "bari_anklet"],
			"desc": func(_lv): return "방울이 %.1f초마다 울린다(피해 %d%%)." % [BELL.gap * SEVEN.gap, roundi(SEVEN.k * 100.0)]},
		{"id": "bara", "branch": "방울 · 변형", "name": "바라", "max": 1, "cat": "atk", "excl": ["sevenbell", "bari_anklet"],
			"desc": func(_lv): return "방울 대신 바라를 친다. %.1f초마다, 피해 %d%%. 둘레 %d 안의 탄을 지우고, 감긴 적을 %.1f초 묶는다(보스 제외)." % [BELL.gap * BARA.gap, roundi(BARA.k * 100.0), BARA.r, BARA.stun]},
		{"id": "oracle", "branch": "방울", "name": "공수", "max": 2, "cat": "atk",
			"desc": func(lv): return "방울 소리를 들은 적은 %.1f초 동안 받는 피해 +%d%%." % [WORD.t, roundi(WORD.k * 100.0)] if lv == 1 \
				else "소리가 가까운 다른 적에게도 번진다(피해 %d%%). 다른 적이 없으면 같은 적에게 %d%%." % [roundi(WORD.echo * 100.0), roundi(WORD.same * 100.0)]},
		{"id": "scent", "branch": "고유", "name": "훈습", "max": 2, "cat": "atk",
			"desc": func(lv): return "탄을 스칠 때도 씨앗이 반 칸씩 찬다." if lv == 1 else "꽃이 핀 뒤에도 씨앗 %d칸이 남는다." % SCENT.keep},
		{"id": "flowerroad", "branch": "버스트 · 변형", "name": "저승 꽃길", "max": 1, "cat": "atk", "excl": ["threedoom"],
			"desc": func(_lv): return "꽃 물결이 %d번 더 지나간다(피해 %d%%)." % [ROAD.n, roundi(ROAD.k * 100.0)]},
		{"id": "threedoom", "branch": "버스트 · 변형", "name": "세 송이 멸망꽃", "max": 1, "cat": "atk", "excl": ["flowerroad"],
			"desc": func(_lv): return "멸망꽃이 세 송이로 나뉘어 차례로 진다(한 송이 피해 %d%%). 가장 강한 적부터 고른다." % roundi(TRI.k * 100.0)},
		{"id": "warden", "branch": "버스트", "name": "꽃감관", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 씨앗이 %d배로 찬다." % [WARD.t, WARD.k] if lv == 1 else "그동안은 저속이 아니어도 꽃이 핀다."},
		{"id": "twinjakdu", "branch": "대시 · 변형", "name": "쌍작두", "max": 1, "cat": "atk",
			"desc": func(_lv): return "%.1f초 뒤 지나간 길을 한 번 더 벤다(피해 %d%%)." % [PAIR.wait, roundi(PAIR.k * 100.0)]},
		{"id": "barefoot", "branch": "대시", "name": "맨발", "max": 2, "cat": "atk",
			"desc": func(lv): return "작두에 베인 적에게 천이 %d폭 감긴다." % BARE.wrap if lv == 1 else "대시 대기 시간 -%d%%." % roundi((1.0 - BARE.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= BARE.cd},
		# 진화: 매듭 풀이 + 훈습을 모두 최대로 모으면 나온다
		{"id": "evo_bari", "branch": "진화", "name": "만화방창", "max": 1, "cat": "atk", "evo": ["untie", "scent"],
			"desc": func(_lv): return "서천꽃이 두 송이씩 핀다. 뼈살이는 살살이와, 피살이는 숨살이와 함께. 꽃의 피해 +%d%%." % roundi((FULL.k - 1.0) * 100.0)},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "bari_anklet", "branch": "방울 · 변형", "name": "발방울", "max": 1, "cat": "atk", "excl": ["sevenbell", "bara"],
			"desc": func(_lv): return "방울이 저절로 울리지 않고 대시를 마칠 때마다 울린다. 방울 피해 +%d%%." % roundi((ANKLET.k - 1.0) * 100.0)},
		{"id": "bari_double", "branch": "고유", "name": "겹꽃", "max": 2, "cat": "atk",
			"desc": func(lv): return ("씨앗이 두 겹(%d칸)까지 찬다. 두 겹을 다 채우고 피운 꽃은 위력 %.1f배." % [SEED.n * 2, DOUBLE.k[0]]) if lv == 1 \
				else "두 겹을 다 채우고 피운 꽃의 위력 %.1f배 → %.1f배." % [DOUBLE.k[0], DOUBLE.k[1]]},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.2, "n": 0, "wrap": {}, "bell": BELL.gap, "ring": 9.0, "rings": [], "seed": 0.0, "fi": 0, "fcd": 0.0, "bleed": [], "cuts": [], "gz": 0,
		"field": {}, "petals": [], "ward": 0.0, "swing": 0.0, "step": false}
	var k: Dictionary = p.kit
	k.draw_cloth = func(c, s): _draw_cloth(c, g, s)
	k.draw_bone = func(c, s):
		var q := Vector2(s.x, s.y)
		D.streak(c, q + Vector2(0, minf(70.0, s.t * s.sp)), q, FCOL[0], 1.0, 9.0)
		var fr: Dictionary = g.A.fx["bari-bloom-bone"]
		D.fx_rot(c, fr, 4, s.t * 9.0, s.x, s.y, Color.WHITE, 0.62)
	k.cloth_hit = func(s, e): _cloth_hit(g, p, s, e)

# ══ 도구
static var _tx := {}
static func _tex(n: String) -> Texture2D:
	if not _tx.has(n): _tx[n] = load("res://assets/characters/bari-%s.png" % n)
	return _tx[n]

static func _img(c: CanvasItem, n: String, q: Vector2, sc := 0.5, mod := Color.WHITE, rot := 0.0, pivot := Vector2(0.5, 0.5)) -> void:
	var t := _tex(n)
	var sz: Vector2 = t.get_size() * sc
	c.draw_set_transform(q + D.off, rot, Vector2.ONE)
	c.draw_texture_rect(t, Rect2(-sz * pivot, sz), false, mod)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

func _live(g, e) -> bool:
	return not e.dead and e.y > -4.0 and e.y < C.H and not (e.boss and (g.boss_invuln(e) or g.foe_away(e)))

func _strong(g, skip := []):
	var best = null
	for e in g.foes:
		if not _live(g, e) or e.id in skip: continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

func _blast(g, p, q: Vector2, r: float, dmg: float, src: String) -> void:
	for e in g.foes:
		if not e.dead and q.distance_to(Vector2(e.x, e.y)) < r + e.r: g.hurt(e, dmg, p.idx, src)

## 탄 하나를 꽃잎으로 바꾼다 (지우고, 그 자리에서 꽃잎이 나풀거린다)
func _petal(g, p, b) -> void:
	if b.dead: return
	if p.kit.petals.size() < 90: p.kit.petals.append({"x": b.x, "y": b.y, "vx": (g.vrng.randf() - 0.5) * 40.0, "vy": -30.0 - g.vrng.randf() * 50.0, "r": g.vrng.randf() * TAU, "t": 0.0})
	g.block_bullet(b)

# ══ 기본 공격: 오색 천
func _throw(g, p, side: float, kk: float, tgt) -> void:
	var k: Dictionary = p.kit
	var s := {"x": p.x + side * 6.0, "y": p.y - 14.0, "ang": UP + side * CLOTH.kick * (1.0 - 0.6 * p.focus), "sp": CLOTH.sp, "dmg": CLOTH.dmg * kk, "r": 5.0,
		"turn": CLOTH.turn, "range": CLOTH.range, "life": CLOTH.life, "owner": p.idx, "src": "main", "col": k.n % 5, "trail": true, "trail_len": 8,
		"draw": k.draw_cloth, "on_hit": k.cloth_hit}
	if tgt: s.lock = tgt.id
	g.add_shot(s)

func _fire(g, p) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	var a = g.nearest(p.x, p.y, CLOTH.range)
	if p.up.longsilk > 0:
		if k.n % SILK.every: return
		var s := {"x": p.x, "y": p.y - 16.0, "ang": UP + (0.5 if k.n % 2 else -0.5) * (1.0 - 0.6 * p.focus), "sp": CLOTH.sp * 0.95, "dmg": SILK.dmg, "r": 9.0, "turn": CLOTH.turn, "range": CLOTH.range,
			"life": 2.2, "pen": SILK.pen, "owner": p.idx, "src": "main", "col": 0, "long": true, "trail": true, "trail_len": 14, "draw": k.draw_cloth, "on_hit": k.cloth_hit}
		if a: s.lock = a.id
		g.add_shot(s)
	elif p.up.twincloth > 0:
		var b = null
		var bd := 1e9
		for e in g.foes:
			if a == null or e.id == a.id or not _live(g, e): continue
			var d: float = Vector2(e.x - p.x, e.y - p.y).length()
			if d < bd and d < CLOTH.range:
				bd = d
				b = e
		_throw(g, p, -1.0, TWIN.k, a)
		k.n += 1
		_throw(g, p, 1.0, TWIN.k, b if b else a)
	else: _throw(g, p, 1.0 if k.n % 2 else -1.0, 1.0, a)
	_sfx(g, "tick", 0.14, 0.3)

func _cap(p) -> int:
	return BELL.cap + (TIE.cap if p.up.untie > 0 else 0)

func _wrap(p, e, col: int, n := 1) -> void:
	var w: Array = p.kit.wrap.get(e.id, [])
	for i in n:
		if w.size() >= _cap(p): w.pop_front()   # 새 천이 감기면 가장 오래된 것이 풀린다
		w.append((col + i) % 5)
	p.kit.wrap[e.id] = w

func _cloth_hit(g, p, s: Dictionary, e) -> void:
	if e.boss and g.boss_invuln(e): return
	var long: bool = s.has("long")
	_wrap(p, e, s.col if not long else p.kit.n % 5, SILK.wrap if long else 1)
	_seed(p, (SILK.dmg / CLOTH.dmg if long else (TWIN.k if p.up.twincloth > 0 else 1.0)) / SEED.need)
	g.add_fx("hit", s.x, s.y)

# ══ 보조: 방울
func _update_bell(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.ring += dt
	for r in k.rings: r.t += dt
	k.rings = k.rings.filter(func(r): return r.t < 0.45)
	# 사라진 적의 천은 잊는다
	for eid in k.wrap.keys():
		if not g._foe_by_id.has(eid) or g._foe_by_id[eid].dead: k.wrap.erase(eid)
	if not p.firing: return
	if p.up.bari_anklet > 0:   # 발방울: 대시를 마친 다음에만 울린다
		if not k.step: return
		k.step = false
		k.bell = 0.0
	k.bell -= dt / maxf(p.mods.rate, 0.2)
	if k.bell > 0.0: return
	if k.wrap.is_empty():
		k.bell = 0.15   # 감긴 것이 없으면 기다렸다가 울린다
		return
	var bara: bool = p.up.bara > 0
	k.bell = BELL.gap * (SEVEN.gap if p.up.sevenbell > 0 else (BARA.gap if bara else 1.0))
	k.ring = 0.0
	var kk: float = SEVEN.k if p.up.sevenbell > 0 else (BARA.k if bara else (ANKLET.k if p.up.bari_anklet > 0 else 1.0))
	_sfx(g, "ready", 0.2, 0.35)
	k.rings.append({"x": p.x, "y": p.y, "t": 0.0, "r": BARA.r if bara else 30.0})
	if bara:
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < BARA.r + b.b.r: g.block_bullet(b)
	for eid in k.wrap.keys():
		if not k.wrap.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var e = g._foe_by_id.get(eid)
		if e == null or e.dead or (e.boss and g.boss_invuln(e)): continue
		var w: Array = k.wrap[eid]
		var set5 := {}
		for i in w: set5[i] = true
		var dmg: float = BELL.dmg * w.size() * kk * (TIE.k if p.up.untie >= 2 and set5.size() >= 5 else 1.0)
		var q := Vector2(e.x, e.y)
		k.rings.append({"x": e.x, "y": e.y, "t": 0.0, "r": 16.0 + 2.5 * w.size(), "w": w.duplicate()})
		if bara and not e.boss: g.stun(e, BARA.stun)
		g.hurt(e, dmg, p.idx, "sub")
		if p.up.oracle > 0 and not e.dead: g.vuln(e, WORD.t, WORD.k)
		if p.up.oracle >= 2:
			var far = null
			var bd: float = WORD.range
			for f in g.foes:
				if f.id == eid or not _live(g, f): continue
				var d: float = q.distance_to(Vector2(f.x, f.y))
				if d < bd:
					bd = d
					far = f
			if far:
				k.rings.append({"x": far.x, "y": far.y, "t": 0.0, "r": 18.0})
				g.hurt(far, dmg * WORD.echo, p.idx, "sub")
			elif not e.dead: g.hurt(e, dmg * WORD.same, p.idx, "sub")
		k.wrap[eid] = []
	for eid in k.wrap.keys():
		if k.wrap[eid].is_empty(): k.wrap.erase(eid)

# ══ 고유: 아뢰야식
func _seed_max(p) -> int:
	return SEED.n * (2 if p.up.bari_double > 0 else 1)

func _seed(p, v: float) -> void:
	p.kit.seed = minf(_seed_max(p), p.kit.seed + v * (WARD.k if p.kit.ward > 0.0 else 1.0))

func _update_seed(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.ward = maxf(0.0, k.ward - dt)
	k.fcd -= dt
	if p.up.scent > 0 and p.graze_n > k.gz: _seed(p, (p.graze_n - k.gz) * SCENT.graze)
	k.gz = p.graze_n
	# 겹꽃: 저절로 피는 동안(꽃감관)에는 두 겹이 다 차기를 기다린다
	if k.seed >= SEED.n and k.fcd <= 0.0 and p.dash_t <= 0.0 and p.firing and ((p.focus_in and p.focus > 0.5) or (k.ward > 0.0 and p.up.warden >= 2 and k.seed >= _seed_max(p))):
		var dbl: float = DOUBLE.k[mini(p.up.bari_double, 2) - 1] if p.up.bari_double > 0 and k.seed >= _seed_max(p) else 1.0
		k.fcd = SEED.gap
		k.seed = SCENT.keep if p.up.scent >= 2 else 0.0
		var two: bool = p.up.get("evo_bari", 0) > 0
		for i in (2 if two else 1):
			_bloom(g, p, k.fi, (FULL.k if two else 1.0) * dbl)
			k.fi = (k.fi + 1) % 4
	for b in k.bleed:
		b.t += dt
		b.tick += dt
		var e = g._foe_by_id.get(b.id)
		if e == null or e.dead:   # 쓰러진 적의 꽃은 다른 적으로 옮겨 간다
			var n = _strong(g)
			if n: b.id = n.id
			continue
		b.x = e.x; b.y = e.y
		if b.tick >= 0.25:
			b.tick -= 0.25
			g.hurt(e, BLOOD.dps * b.k * 0.25, p.idx, "kit")
	k.bleed = k.bleed.filter(func(b): return b.t < BLOOD.t)

func _bloom(g, p, i: int, kk: float) -> void:
	var k: Dictionary = p.kit
	_sfx(g, "powerup", 0.1, 0.35)
	match i:
		0:
			g.add_shot({"x": p.x, "y": p.y - 22.0, "ang": UP, "sp": BONE.sp, "dmg": BONE.dmg * kk, "r": BONE.r, "pen": BONE.pen, "life": 2.0, "owner": p.idx, "src": "kit", "draw": k.draw_bone})
			_local_fx(g, FLOWERS[0], p.x, p.y - 20.0, 0.55)
		1:
			_local_fx(g, FLOWERS[1], p.x, p.y, 1.5)
			for b in g.bul:
				if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < FLESH.r + b.b.r: _petal(g, p, b)
			_blast(g, p, Vector2(p.x, p.y), FLESH.r, FLESH.dmg * kk, "kit")
			k.rings.append({"x": p.x, "y": p.y, "t": 0.0, "r": FLESH.r, "col": FCOL[1]})
		2:
			var e = _strong(g)
			_local_fx(g, FLOWERS[2], p.x, p.y - 20.0, 0.6)
			if e:
				k.bleed.append({"id": e.id, "x": e.x, "y": e.y, "t": 0.0, "tick": 0.0, "k": kk})
				_local_fx(g, FLOWERS[2], e.x, e.y, 0.9)
		3:
			_local_fx(g, FLOWERS[3], p.x, p.y, 0.9)
			if g.auth: g.gain(p, BREATH.gauge)
			_blast(g, p, Vector2(p.x, p.y), BREATH.r, BREATH.dmg * kk, "kit")
			k.rings.append({"x": p.x, "y": p.y, "t": 0.0, "r": BREATH.r, "col": FCOL[3]})

## 양쪽 화면이 각자 띄우는 이펙트 (캐릭터 코드는 양쪽에서 돌므로 알릴 필요가 없다)
func _local_fx(g, n: String, x: float, y: float, sc: float, o := {}) -> void:
	var oo := {"sc": sc, "a": 0.95, "my": true}
	oo.merge(o, true)
	g._efx_local(n, x, y, oo)

# ══ 대시: 초승달 작두
func on_dash(g, p) -> void:
	var a: Vector2 = p.dash_from
	p.kit.cuts.append({"a": a, "b": p.dash_to, "t": 0.0, "k": 1.0, "hit": {}, "live": true})
	_local_fx(g, "bari-cut", a.x, a.y, 0.9, {"rot": (p.dash_to - a).angle()})
	_sfx(g, "dash", 0.05, 0.4)

func on_dash_end(g, p) -> void:
	p.kit.step = true
	for z in p.kit.cuts:
		if z.live:
			z.live = false
			z.b = Vector2(p.x, p.y)
			_local_fx(g, "bari-cut", z.b.x, z.b.y, 1.1, {"rot": (z.b - z.a).angle()})
			if p.up.twinjakdu > 0: p.kit.cuts.append({"a": z.b, "b": z.a, "t": -PAIR.wait, "k": PAIR.k, "hit": {}, "live": false})

func _cut(g, p, z: Dictionary, a: Vector2, b: Vector2) -> void:
	for e in g.foes:
		if e.dead or z.hit.has(e.id): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) > JAKDU.w + e.r: continue
		z.hit[e.id] = true
		g.hurt(e, JAKDU.dmg * z.k, p.idx, "dash")
		g.add_fx("hit", e.x, e.y)
		if p.up.barefoot > 0 and not e.dead and not (e.boss and g.boss_invuln(e)): _wrap(p, e, p.kit.n, BARE.wrap)

func _update_cuts(g, p, dt: float) -> void:
	for z in p.kit.cuts:
		var was: float = z.t
		z.t += dt
		if z.live: _cut(g, p, z, z.a, Vector2(p.x, p.y))
		elif was < 0.0 and z.t >= 0.0:
			_cut(g, p, z, z.a, z.b)
			_local_fx(g, "bari-cut", z.b.x, z.b.y, 1.1, {"rot": (z.b - z.a).angle()})
			_sfx(g, "dash", 0.05, 0.4)
	p.kit.cuts = p.kit.cuts.filter(func(z): return z.live or z.t < 0.45)

# ══ 버스트: 서천꽃밭
func burst(_g, p) -> void:
	var n: int = roundi(FIELD.n * p.mods.bdur) + (ROAD.n if p.up.flowerroad > 0 else 0)
	p.kit.field = {"t": 0.0, "n": n, "base": roundi(FIELD.n * p.mods.bdur), "i": 0, "waves": [], "doom": 0, "dooms": [], "x": p.x, "open": false}

func _update_field(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var f: Dictionary = k.field
	if f.is_empty(): return
	f.t += dt
	if not f.open and f.t >= FIELD.open:
		f.open = true
		g.shake = maxf(g.shake, 0.25)
		_sfx(g, "shift", 0.05, 0.8)
	while f.i < f.n and f.t >= FIELD.open + f.i * FIELD.gap:
		f.waves.append({"t": 0.0, "k": 1.0 if f.i < f.base else ROAD.k, "hit": {}, "s": f.i, "fx": 0})
		f.i += 1
	for w in f.waves:
		w.t += dt
		var y: float = _wave_y(w)
		for b in g.bul:
			if not b.dead and b.y > y and b.y < y + 150.0: _petal(g, p, b)
		for e in g.foes:
			if e.dead or w.hit.has(e.id) or e.y < y - e.r: continue
			w.hit[e.id] = true
			g.hurt(e, FIELD.dmg * w.k, p.idx, "burst")
		# 물결을 따라 꽃이 핀다
		while w.fx < 11 and w.t >= w.fx * 0.06:
			var x: float = fposmod(w.fx * 103.0 + w.s * 61.0, C.W - 24.0) + 12.0
			_local_fx(g, FLOWERS[(w.fx + w.s) % 4], x, clampf(y + 8.0, 12.0, C.H - 10.0), 0.5 + 0.16 * (w.fx % 3), {"under": true, "a": 0.9})
			w.fx += 1
	f.waves = f.waves.filter(func(w): return w.t < FIELD.rise + 0.25)
	# 멸망꽃
	var dn: int = TRI.n if p.up.threedoom > 0 else 1
	var t0: float = FIELD.open + f.n * FIELD.gap + 0.35
	while f.doom < dn and f.t >= t0 + f.doom * 0.3:
		var used: Array = f.dooms.map(func(d): return d.id)
		var e = _strong(g, used)
		if e == null: e = _strong(g)
		f.dooms.append({"id": e.id if e else -1, "x": e.x if e else C.W / 2.0, "y": e.y if e else 110.0, "t": 0.0, "done": false})
		if e: g._efx_local("bari-doom", 0.0, 0.0, {"follow": e.id, "a": 1.0, "sc": 1.0 if dn == 1 else 0.75, "over": true, "my": true})
		else: _local_fx(g, "bari-doom", C.W / 2.0, 110.0, 1.0)
		f.doom += 1
	for d in f.dooms:
		d.t += dt
		var e = g._foe_by_id.get(d.id)
		if e and not e.dead:
			d.x = e.x; d.y = e.y
		if not d.done and d.t >= FIELD.doom_t:
			d.done = true
			_blast(g, p, Vector2(d.x, d.y), FIELD.doom_r, FIELD.doom * (TRI.k if dn > 1 else 1.0), "burst")
			g.shake = maxf(g.shake, 0.3)
			_sfx(g, "boom", 0.05, 0.7)
	if f.doom >= dn and f.dooms[-1].t >= FIELD.doom_t + FIELD.tail:
		k.field = {}
		if p.up.warden > 0: k.ward = WARD.t

func _wave_y(w: Dictionary) -> float:
	return lerpf(C.H + 20.0, -30.0, clampf(w.t / FIELD.rise, 0.0, 1.0))

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.cd -= dt
	if not p.firing: k.cd = maxf(k.cd, 0.0)
	elif k.cd <= 0.0:
		k.cd += CLOTH.gap * p.mods.rate
		_fire(g, p)
	_update_bell(g, p, dt)
	_update_seed(g, p, dt)
	_update_cuts(g, p, dt)
	_update_field(g, p, dt)
	for q in k.petals:
		q.t += dt
		q.x += (q.vx + sin(q.t * 4.0 + q.r) * 26.0) * dt
		q.y += (q.vy + 60.0 * q.t) * dt
		q.r += dt * 3.0
	k.petals = k.petals.filter(func(q): return q.t < 0.9)

# ══ 그리기
## 비단 무늬(strip-silk)에 곱할 색. 무늬가 어두워지는 만큼 밝힌다
static func _silk(col: Color, a := 1.0) -> Color:
	var h := col.lerp(Color.WHITE, 0.16)
	return Color(h.r * 1.25, h.g * 1.25, h.b * 1.25, a)

## 날아가는 천: 길을 따라 물결치는 천. 앞이 넓고 뒤로 갈수록 가늘다
func _draw_cloth(c: CanvasItem, g, s: Dictionary) -> void:
	var head := Vector2(s.x, s.y)
	var src: Array = [head]
	src.append_array(s.trail)
	var n: int = src.size()
	var long: bool = s.has("long")
	var w0: float = 8.0 if long else 4.8
	if n < 2: return
	var pts: Array = []
	var ws: Array = []
	var cols: Array = []
	const SUB = 4      # 지나온 길의 한 마디를 넷으로 나눠 부드럽게 잇는다
	for j in (n - 1) * SUB + 1:
		var i: int = mini(j / SUB, n - 2)
		var f: float = float(j) / SUB
		var q: Vector2 = src[i].cubic_interpolate(src[i + 1], src[maxi(i - 1, 0)], src[mini(i + 2, n - 1)], f - i)
		var u: float = f / (n - 1)
		var d: Vector2 = (src[i] - src[i + 1]).normalized().orthogonal()
		pts.append(q + d * sin(f * 1.15 - g.time * 16.0) * minf(f * 1.3, 5.5))
		ws.append(w0 * 2.0 * (1.0 - u * 0.55) * (0.72 + 0.28 * sin(f * 1.4 - g.time * 13.0)) * minf(0.35 + f * 1.3, 1.0))     # 뒤집히는 천의 폭. 앞머리는 뾰족하게
		cols.append(_silk(FIVE[(i / 3) % 5] if long else FIVE[s.col], 1.0 - u * u * 0.8))
	D.ribbon(c, g.A.fx["strip-silk"], pts, ws, cols, -g.time * 40.0)
	D.light(g, head, 13.0 if long else 9.0, FIVE[s.col], 0.5)

## 적 아래: 꽃밭의 땅과 신당 문, 대시 길
func draw_back(c: CanvasItem, g, p) -> void:
	var f: Dictionary = p.kit.field
	if not f.is_empty(): _draw_field(c, g, p, f)
	for z in p.kit.cuts:
		if z.t < 0.0: continue
		var b: Vector2 = Vector2(p.x, p.y) if z.live else z.b
		var a: float = 1.0 if z.live else clampf(1.0 - z.t / 0.45, 0.0, 1.0)
		if a <= 0.0 or z.a.distance_to(b) < 6.0: continue
		var pts: Array = []
		var side: Vector2 = (b - z.a).normalized().orthogonal() * 9.0
		for i in 9:
			var u: float = i / 8.0
			pts.append(z.a.lerp(b, u) + side * sin(u * PI))
		D.trail(c, g, pts, 2.0, 9.0 * a, 0.1 * a, 0.9 * a, [Color("c87a18"), GOLD, Color("fff0b0")], 0.9)

func _draw_field(c: CanvasItem, g, p, f: Dictionary) -> void:
	var end: float = FIELD.open + f.n * FIELD.gap + 0.35 + FIELD.doom_t + 0.3
	var a: float = clampf(f.t / 0.3, 0.0, 1.0) * clampf((end + 0.4 - f.t) / 0.4, 0.0, 1.0)
	if a <= 0.0: return
	# 신당 문: 화면 아래 가운데에서 땅을 딛고 솟는다
	var up: float = 1.0 - pow(1.0 - clampf(f.t / FIELD.open, 0.0, 1.0), 3.0)
	var q := Vector2(C.W / 2.0, C.H + 22.0 + (1.0 - up) * 60.0)
	var op: float = clampf((f.t - FIELD.open + 0.15) / 0.3, 0.0, 1.0)
	D.light(g, q - Vector2(0, 62.0), 90.0 + 50.0 * op, Color("7ab0ff"), 0.5 * a * op)
	D.light(g, q - Vector2(0, 40.0), 150.0, Color("ff96b8"), 0.35 * a * op)
	# 문 안쪽의 서천 가는 길 → 문짝 둘(안으로 열린다) → 문틀. 문짝 위쪽은 처마 뒤로 숨는다
	var sill: Vector2 = q + Vector2(0.0, GATE.sill)
	D.fx_frame(c, g.A.fx["bari-portal"], D.loop_frame(g, g.A.fx["bari-portal"]), sill.x, sill.y, 1.0, Color(1, 1, 1, a))
	var sw: float = 1.0 - pow(1.0 - op, 2.0)
	for sd in [-1.0, 1.0]: _door(c, sill, sd, sw, a)
	# 문틀: 빛이 문 안에서 올라오니 지붕은 그늘진다 (앞에 선 기체가 묻히지 않는다)
	var gt := _tex("gate")
	var gs: Vector2 = gt.get_size() * 0.5
	var dk := Color(0.46, 0.46, 0.6, a)
	var lt := Color(1.0, 0.98, 1.0, a)
	c.draw_set_transform(q + D.off, 0.0, Vector2.ONE)
	c.draw_primitive(PackedVector2Array([Vector2(-gs.x / 2.0, -gs.y), Vector2(gs.x / 2.0, -gs.y), Vector2(gs.x / 2.0, 0.0), Vector2(-gs.x / 2.0, 0.0)]), PackedColorArray([dk, dk, lt, lt]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), gt)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	# 꽃 물결: 앞자락이 판정 자리
	var td: Dictionary = g.A.fx["bari-tide"]
	for w in f.waves:
		var y: float = _wave_y(w)
		var k: float = clampf((FIELD.rise + 0.25 - w.t) / 0.25, 0.0, 1.0) * a
		var flip: float = -1.0 if int(w.s) % 2 else 1.0
		D.fx_mat(c, td, D.loop_frame(g, td, int(w.s) * 2), Transform2D(0.0, Vector2(flip, 1.0), 0.0, Vector2(C.W / 2.0, y)), Color(1, 1, 1, k))

## 신당 문짝 하나. sd -1 왼쪽 / 1 오른쪽, u 는 열린 정도(0 닫힘 → 1 활짝). 경첩은 바깥쪽이고 안으로 열려 폭이 줄고 끝이 작아진다
func _door(c: CanvasItem, sill: Vector2, sd: float, u: float, a: float) -> void:
	var t := _tex("gate-door")
	var w: float = GATE.half
	var h: float = w * t.get_height() / t.get_width()
	var fold: float = lerpf(1.0, 0.2, u)
	var lit: float = lerpf(0.9, 0.62, u)
	var hinge := Vector2(sill.x + sd * w, sill.y)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	for i in 6:
		var p := PackedVector2Array()
		var uv := PackedVector2Array()
		for e in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var x: float = e[0] / 6.0                     # 0 경첩 → 1 문 끝
			var sh: float = 0.16 * u * x                  # 멀어진 만큼 위아래가 준다
			p.append(hinge + Vector2(-sd * w * fold * x, -h * lerpf(1.0 - sh, sh * 0.35, e[1])))
			uv.append(Vector2(x, e[1]))
		var cl := Color(lit, lit, lit, a)
		c.draw_primitive(p, PackedColorArray([cl, cl, cl, cl]), uv, t)

## 기체 아래: 씨앗 여덟 칸. 찬 칸은 다음에 필 꽃의 빛을 띤다
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if p.gone: return
	var full: bool = k.seed >= SEED.n
	var col: Color = FCOL[k.fi]
	var pulse: float = 0.5 + 0.5 * sin(g.time * 7.0)
	var r: float = 23.0 + (pulse if full else 0.0)
	var o := Vector2(p.x, p.y + 3.0)
	if full: D.ring(c, o, r, col, 0.35 + 0.35 * pulse, 0.0, TAU, 1.0)
	for i in SEED.n:
		var a: float = -PI / 2.0 + i * TAU / SEED.n + g.time * 0.5
		var q: Vector2 = o + Vector2.from_angle(a) * r
		var u: float = clampf(k.seed - i, 0.0, 1.0)
		var sd: Dictionary = g.A.fx["bari-seed"]
		if u < 1.0: D.fx_rot(c, sd, 0, a + PI / 2.0, q.x, q.y, Color(1, 1, 1, 0.55), 0.8)
		if u > 0.0: D.fx_rot(c, sd, 1 + (int(g.time * sd.fps) + i * 2) % 6, a + PI / 2.0, q.x, q.y, Color(col.lerp(Color.WHITE, 0.15), 0.35 + 0.65 * u), 0.35 + 0.45 * u + (0.12 * pulse if full else 0.0))
		# 겹꽃: 둘째 겹은 바깥에 작은 씨앗으로
		if k.seed > SEED.n + i: D.fx_rot(c, sd, 1, a + PI / 2.0, q.x + cos(a) * 6.0, q.y + sin(a) * 6.0, Color(col.lerp(Color.WHITE, 0.3), clampf(k.seed - SEED.n - i, 0.0, 1.0)), 0.5)

## 기체 위: 방울, 감긴 천, 소리 고리, 꽃잎
func draw_over(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for eid in k.wrap:
		var e = g._foe_by_id.get(eid)
		if e and not e.dead: _draw_wrap(c, g, e, k.wrap[eid])
	for b in k.bleed:
		var s: Dictionary = g.A.fx[FLOWERS[2]]
		var out: float = clampf((BLOOD.t - b.t) / 0.4, 0.0, 1.0)
		D.fx_frame(c, s, 5, b.x + 9.0, b.y - 12.0 + sin(g.time * 4.0), 0.36 + 0.04 * sin(g.time * 8.0), Color(1, 1, 1, 0.9 * out))
	for r in k.rings:
		var u: float = r.t / 0.45
		var ch: Dictionary = g.A.fx["bari-chime"]     # 끝 반지름 60
		if r.has("w"):   # 울려 풀리는 천: 감긴 빛깔마다 고리 하나
			for i in r.w.size(): D.fx_rot(c, ch, int(u * ch.n), i * 0.7, r.x, r.y, FIVE[r.w[i]], (r.r + i * 4.0) / 60.0)
		else: D.fx_frame(c, ch, int(u * ch.n), r.x, r.y, r.r / 60.0, r.get("col", GOLD))
	for q in k.petals:
		c.draw_set_transform(Vector2(q.x, q.y) + D.off, q.r, Vector2.ONE)
		c.draw_texture(T_PETAL, -T_PETAL.get_size() / 2.0, Color(1, 1, 1, clampf((0.9 - q.t) / 0.4, 0.0, 1.0)))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	if p.gone: return
	# 방울: 기체 오른쪽 위에 떠 있다가 울릴 때 크게 흔들린다
	var sh: float = maxf(0.0, 1.0 - k.ring / 0.6)
	_img(c, "bells", Vector2(p.x + 21.0, p.y - 25.0 + sin(g.time * 2.5) * 1.2), 0.3, Color(1.0 + 0.5 * sh, 1.0 + 0.4 * sh, 1.0), sin(k.ring * 38.0) * 0.55 * sh + sin(g.time * 2.0) * 0.06, Vector2(0.5, 0.0))
	if sh > 0.4: D.light(g, Vector2(p.x + 21.0, p.y - 16.0), 16.0, GOLD, sh)

## 적에게 감긴 천: 몸을 두르는 비스듬한 띠들
func _draw_wrap(c: CanvasItem, g, e, w: Array) -> void:
	var silk: Dictionary = g.A.fx["strip-silk"]
	for i in w.size():
		var col: Color = FIVE[w[i]]
		var rx: float = e.r + 5.0
		var y0: float = e.y + (i - (w.size() - 1) / 2.0) * 5.0
		var tilt: float = 0.35 if i % 2 else -0.35
		var pts: Array = []
		var ws: Array = []
		var cols: Array = []
		var tint: Color = _silk(col, 0.95)
		var sd: float = 1.0 if i % 2 else -1.0
		for j in 11:
			var a: float = (j / 10.0 if i % 2 else 1.0 - j / 10.0) * PI
			pts.append(Vector2(e.x + cos(a) * rx, y0 + sin(a) * 4.5 + cos(a) * rx * tilt * 0.4 + sin(g.time * 6.0 + j + i) * 0.5))
			ws.append(4.6)
			cols.append(tint.darkened(0.35 * absf(cos(a))))      # 돌아 들어가는 양 끝은 어둡다
		D.ribbon(c, silk, pts, ws, cols, g.time * 10.0)
		var tail: Vector2 = pts[0]
		D.ribbon(c, silk, [tail, tail + Vector2(sd * 4.0, 4.0 + sin(g.time * 8.0 + i)), tail + Vector2(sd * 6.0, 9.0 + sin(g.time * 8.0 + i + 0.7) * 1.3), tail + Vector2(sd * 6.5, 14.0 + sin(g.time * 8.0 + i + 1.4) * 1.8)], [3.6, 4.4, 4.0, 2.6], [tint, tint, tint, Color(tint, 0.6)])
