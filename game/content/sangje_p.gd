# 상제 — 만천지존. 저승 등불 거리의 실질적 지도자. 보스였던 캐릭터가 아니고, 저승의 보스 넷을 모두 쓰러뜨려야 풀린다 (docs/STORY.md 0.9).
# 키트: 옥구슬 꿰미(한 줄로 나가 적을 쫓는다) / 기승전결(구름 → 비 → 벼락 → 달이 시 한 수처럼 저절로 이어진다. 뒤로 갈수록 세다) /
#       질서의 뜰(저속 중 둘레의 빠른 탄이 모두 같은 느린 빠르기가 된다. 지우지 않는다. 그동안 구슬은 절반, 시는 1.5배) /
#       대시 구름길(도착한 자리의 구름 안에서 탄이 잠깐 멈춘다) /
#       버스트 '통명전 개문'(문이 내려앉고 탄이 줄을 맞춰 선 뒤, 열린 문의 빛에 스러지고 구슬발 열두 줄이 내려와 꿰뚫는다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 그림은 assets/characters/sangje-*.png.
# 양쪽 화면에서 똑같이 돈다: 모습은 각자 그리고 피해·상태·탄 붙들기는 g.hurt·g.stun·g.vuln·g.hold_bullets 가 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const JADE := Color("5ed0a0")
const PALE := Color("d8fff0")
const GOLD := Color("f0c860")
const LIGHT := Color("fff4d0")
const STORM := Color("a8e8ff")

var id := "sangje"
var name := "상제"
var title := "만천지존"
var asset := "sangje"          # assets/characters/sangje-sheet.png, 초상화 sangje-portrait(-smile·-stern·-worried)
var color := Color("6cd8b0")
var unlock := true
var unlock_all := ["shiori", "enju", "yaksha", "rakshasa"]   # 저승 등불 거리의 보스 넷을 모두 한 번 이상 (확정)
var burst_name := "통명전 개문"
# 대사는 base·smile·stern·worried 로 쓴다. 공용 자리에서 쓰는 다른 이름만 이어 준다
var face_alias := {"laugh": "smile", "serious": "stern", "resolute": "stern", "angry": "stern", "damaged": "worried", "sad": "worried", "surprised": "worried"}
var dash := {"kind": "charge", "time": 0.24}

# ── 기본 공격: 옥구슬 꿰미. gap 초마다 n 알이 step 초 간격으로 이어 나가 한 적을 쫓는다. 쏜 뒤 near_t 초 안에 맞으면 near 배 (임시값)
const BEAD := {"n": 5, "gap": 0.6, "step": 0.045, "dmg": 4.4, "sp": 360.0, "turn": 6.4, "range": 360.0, "life": 1.9, "near": 1.4, "near_t": 0.34, "kick": 0.75}
# ── 보조 기승전결: 한 구 step 초. land 구름이 앉을 때, rain 은 rain_t 초에 나눠, bolt 는 구의 bolt_at 초에, moon 은 moon_at 초에 (임시값)
const POEM := {"step": 1.6, "land": 9.0, "rain": 38.0, "rain_t": 1.4, "tick": 0.2, "bolt": 54.0, "bolt_at": 0.5, "moon": 91.0, "moon_at": 1.0, "r": 34.0, "moon_r": 46.0, "h": 34.0, "sp": 260.0}
# ── 고유 질서의 뜰: 저속 중 반지름 r 안의 탄이 cap 보다 빨리 가지 못한다. t 초까지 펼치고 refill 초에 걸쳐 찬다. 저속 중 꿰미 간격 slow 배, 시 fast 배 (임시값)
const YARD := {"r": 70.0, "cap": 75.0, "t": 2.5, "refill": 4.0, "slow": 2.0, "fast": 1.5, "beat": 0.08, "hold": 0.16}
# ── 대시 구름길: 도착한 자리의 구름 r 안에서 탄이 t 초 멈춘다 (임시값)
const WAY := {"r": 36.0, "t": 0.7}
# ── 버스트 통명전 개문 (임시값). drop 초에 내려앉고 open 초에 열려 light 초 동안 초당 beam 피해. 구슬발 n 줄이 from 초부터 gap 초마다,
#    한 줄 dmg(폭 w, 한 적에게 cap 줄까지). close 초에 닫힌다
const GATE := {"drop": 0.45, "open": 0.8, "light": 2.0, "beam": 75.0, "n": 12, "from": 1.05, "gap": 0.13, "fall": 0.22, "dmg": 45.0, "w": 11.0, "cap": 6, "close": 2.95, "end": 3.4, "y": 74.0, "sc": 0.75, "cell": 22.5}

# ── 고유 강화 수치 (임시값)
const TWIN := {"k": 0.55}                                   # 두 줄 면류관
const HEAVY := {"dmg": 25.0, "pen": 2, "n1": 1.2, "n2": 2.0, "every": 3}   # 무거운 옥
const KNOT := {"n": 1, "last": 3.0}                         # 옥 매듭
const QUAT := {"step": 1.15, "k": 0.88}                     # 오언절구
const REGU := {"step": 2.1, "size": 1.35, "k": 1.5}         # 칠언율시
const RHYME := {"t": 2.0, "k": 0.05, "chain": 0.5, "same": 0.25, "n": 2, "range": 120.0}   # 운율
const WIDE := {"r": 1.25, "t": 1.0, "fade": 1.5}            # 넓은 뜰
const STAY := {"t": 4.0, "gap": 0.5, "k": 0.45}             # 열어 둔 문
const EDICT := {"stun": 2.5, "t": 5.0, "k": 0.12}           # 칙명
const PEACE := {"t": 4.0, "r": 2.0}                         # 태평
const STORMC := {"t": 0.5, "r": 32.0, "dmg": 24.0, "range": 420.0}   # 먹구름
const WALK := {"cd": 0.8}                                   # 구름 걸음
const LEAD := {"dist": 120.0, "k": 1.25, "top": 24.0}       # 앞구름(상점): 구름이 적을 따라가지 않고 기체 앞 dist 에 머문다. 시의 피해 k 배 (임시값)
const COURT := {"k": [0.03, 0.05], "max": 10}               # 어전 조회(상점): 펼친 뜰 안의 적 탄 하나마다 시의 피해 (max 개까지, 임시값)
const FULL := {"dmg": 6.0, "max": 10}                       # 진화 보름달 조칙

var stats := {"speed": 152.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"모두 무사합니까. 그럼 됐습니다. 돌아가서 쉬십시오.\"", "lose": "\"제 자리는 비워 두지 마십시오. 곧 돌아갑니다.\""}
var info := {
	"world": "저승 등불 거리의 하늘",
	"intro": "저승 등불 거리를 다스리는 만천지존. 아랫사람을 잘 보살피고, 짬이 나면 시를 짓는다. 시오리를 균열로 보낸 뒤, 보내 놓고 기다리는 것이 옳은지 오래 생각하다 직접 길을 나섰다.",
	"trait": "움직일 때는 옥구슬이, 저속으로 버틸 때는 시가 싸운다. 저속 중에는 둘레의 빠른 탄이 모두 느린 빠르기로 맞춰진다.",
	"skills": [
		["기본 공격", "옥구슬 꿰미. 옥구슬 다섯 알이 한 줄로 나가 적을 쫓는다. 가까울수록 세다."],
		["보조", "기승전결. 구름이 앉고, 비가 내리고, 벼락이 치고, 달이 터진다. 시 한 수처럼 저절로 이어지고 뒤로 갈수록 세다."],
		["고유", "질서의 뜰. 저속 중에 둘레의 빠른 탄이 모두 같은 느린 빠르기가 된다. 탄은 사라지지 않는다. 그동안 구슬은 절반만 나가고 시는 1.5배 빨라진다. 오래 펼치면 잠시 쉬어야 한다."],
		["버스트", "통명전 개문. 화면의 탄이 줄을 맞춰 서고, 하늘문이 열리며 스러진다. 옥 구슬발 열두 줄이 내려와 적을 꿰뚫는다."],
		["대시", "구름길. 구름을 타고 미끄러진다. 도착한 자리에 남은 구름 안에서 탄이 잠깐 멈춘다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "twinstrand", "branch": "기본 · 변형", "name": "두 줄 면류관", "max": 1, "cat": "atk", "excl": ["heavyjade"],
			"desc": func(_lv): return "꿰미가 두 줄로 나가 서로 다른 적을 쫓는다(한 알 피해 %d%%). 적이 하나면 양옆에서 감싼다." % roundi(TWIN.k * 100.0)},
		{"id": "heavyjade", "branch": "기본 · 변형", "name": "무거운 옥", "max": 1, "cat": "atk", "excl": ["twinstrand"],
			"desc": func(_lv): return "꿰미가 큰 옥 하나로 뭉친다(피해 %d, 적 %d명 꿰뚫음)." % [HEAVY.dmg, HEAVY.pen + 1]},
		{"id": "strandknot", "branch": "기본", "name": "옥 매듭", "max": 2, "cat": "atk",
			"desc": func(lv): return "한 줄에 옥구슬이 한 알 더 꿰인다(무거운 옥은 피해 +%d%%)." % roundi((HEAVY.n1 - 1.0) * 100.0) if lv == 1 \
				else "한 줄이 같은 적에게 다 맞으면 마지막 알의 피해 %d배(무거운 옥은 %d번째마다 %d배)." % [KNOT.last, HEAVY.every, HEAVY.n2]},
		{"id": "quatrain", "branch": "시 · 변형", "name": "오언절구", "max": 1, "cat": "atk", "excl": ["regulated", "sangje_lead"],
			"desc": func(_lv): return "시가 빨라진다. 한 구가 %.2f초마다 넘어간다(피해 -%d%%)." % [QUAT.step, roundi((1.0 - QUAT.k) * 100.0)]},
		{"id": "regulated", "branch": "시 · 변형", "name": "칠언율시", "max": 1, "cat": "atk", "excl": ["quatrain", "sangje_lead"],
			"desc": func(_lv): return "시가 느리고 커진다. 한 구 %.1f초, 비·벼락·달의 크기 +%d%%, 피해 +%d%%." % [REGU.step, roundi((REGU.size - 1.0) * 100.0), roundi((REGU.k - 1.0) * 100.0)]},
		{"id": "rhyme", "branch": "시", "name": "운율", "max": 2, "cat": "atk",
			"desc": func(lv): return "비를 맞은 적은 %d초 동안 받는 피해 +%d%%." % [RHYME.t, roundi(RHYME.k * 100.0)] if lv == 1 \
				else "벼락이 가까운 적 %d명에게 옮겨 친다(피해 %d%%). 다른 적이 없으면 같은 적에게 %d%%." % [RHYME.n, roundi(RHYME.chain * 100.0), roundi(RHYME.same * 100.0)]},
		{"id": "garden", "branch": "고유", "name": "넓은 뜰", "max": 2, "cat": "def",
			"desc": func(lv): return "질서의 뜰 반지름 +%d%%, 펼치는 시간 +%d초." % [roundi((WIDE.r - 1.0) * 100.0), WIDE.t] if lv == 1 \
				else "뜰 안에 %.1f초 머문 탄은 스러진다." % WIDE.fade},
		{"id": "opengate", "branch": "버스트 · 변형", "name": "열어 둔 문", "max": 1, "cat": "atk", "excl": ["decree"],
			"desc": func(_lv): return "문이 %d초 더 열려 있고, %.1f초마다 구슬발이 한 줄씩 더 내려온다(피해 %d%%)." % [STAY.t, STAY.gap, roundi(STAY.k * 100.0)]},
		{"id": "decree", "branch": "버스트 · 변형", "name": "칙명", "max": 1, "cat": "atk", "excl": ["opengate"],
			"desc": func(_lv): return "문이 열릴 때 적이 %.1f초 묶인다. 보스는 %d초 동안 받는 피해 +%d%%." % [EDICT.stun, EDICT.t, roundi(EDICT.k * 100.0)]},
		{"id": "greatpeace", "branch": "버스트", "name": "태평", "max": 2, "cat": "def",
			"desc": func(lv): return "문이 닫힌 뒤 %d초 동안 저속이 아니어도 뜰이 펼쳐진다." % PEACE.t if lv == 1 else "그동안 뜰의 반지름 %d배." % PEACE.r},
		{"id": "stormcloud", "branch": "대시 · 변형", "name": "먹구름", "max": 1, "cat": "atk",
			"desc": func(_lv): return "떠난 자리의 먹구름이 %.1f초 뒤 가까운 적에게 벼락을 내린다(반지름 %d, 피해 %d)." % [STORMC.t, STORMC.r, STORMC.dmg]},
		{"id": "cloudway", "branch": "대시", "name": "구름 걸음", "max": 2, "cat": "def",
			"desc": func(lv): return "도착한 구름 안의 탄이 스러진다. 대시로 피한 것으로 친다." if lv == 1 else "대시 대기 시간 -%d%%." % roundi((1.0 - WALK.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= WALK.cd},
		# 진화: 운율 + 넓은 뜰을 모두 최대로 모으면 나온다
		{"id": "evo_sangje", "branch": "진화", "name": "보름달 조칙", "max": 1, "cat": "atk", "evo": ["rhyme", "garden"],
			"desc": func(_lv): return "달이 뜨면 그 둘레에도 뜰이 펼쳐진다. 달이 질 때 그 안의 탄이 옥구슬이 되어 적을 쫓는다(한 알 피해 %d, %d개까지)." % [FULL.dmg, FULL.max]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "sangje_lead", "branch": "시 · 변형", "name": "앞구름", "max": 1, "cat": "atk", "excl": ["quatrain", "regulated"],
			"desc": func(_lv): return "시의 구름이 적을 따라가지 않고 기체 앞(거리 %d)에 머문다. 시의 피해 +%d%%." % [LEAD.dist, roundi((LEAD.k - 1.0) * 100.0)]},
		{"id": "sangje_court", "branch": "고유", "name": "어전 조회", "max": 2, "cat": "atk",
			"desc": func(lv): return ("질서의 뜰을 펼친 동안 뜰 안의 적 탄 하나마다 시의 피해 +%d%%(최대 +%d%%)." % [roundi(COURT.k[0] * 100.0), roundi(COURT.k[0] * COURT.max * 100.0)]) if lv == 1 \
				else "뜰 안의 적 탄 하나마다 시의 피해 +%d%% → +%d%%(최대 +%d%%)." % [roundi(COURT.k[0] * 100.0), roundi(COURT.k[1] * 100.0), roundi(COURT.k[1] * COURT.max * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.2, "n": 0, "q": [], "strand": [], "poem": {"i": 0, "t": 0.0, "x": p.x, "y": -40.0, "tx": p.x, "ty": 0.0, "tick": 0.0, "done": false, "on": false},
		"yard": 1.0, "yr": 0.0, "spent": false, "beat": 0.0, "stay": {}, "clouds": [], "storms": [], "gate": {}, "peace": 0.0, "bolts": [], "moons": [], "links": [], "court": 0, "court_cd": 0.0}
	var k: Dictionary = p.kit
	k.draw_bead = func(c, s): _img(c, "orb-m" if s.mid else "orb-s", s.x, s.y, 0.5)
	k.draw_heavy = func(c, s):
		var dir := Vector2.from_angle(s.ang)
		D.streak(c, Vector2(s.x, s.y) - dir * minf(26.0, s.t * s.sp), Vector2(s.x, s.y), JADE, 0.7, 4.0)
		_img(c, "orb-band", s.x, s.y, 0.6, Color.WHITE, s.t * 5.0)
	k.draw_moonbead = func(c, s):
		D.streak(c, Vector2(s.x, s.y) - Vector2.from_angle(s.ang) * 8.0, Vector2(s.x, s.y), PALE, 0.6, 1.6)
		_img(c, "orb-m", s.x, s.y, 0.5)
	k.bead_hit = func(s, e): _bead_hit(g, p, s, e)

# ══ 도구
static var _tx := {}
static func _tex(n: String) -> Texture2D:
	if not _tx.has(n): _tx[n] = load("res://assets/characters/sangje-%s.png" % n)
	return _tx[n]

static func _img(c: CanvasItem, n: String, x: float, y: float, sc := 0.5, mod := Color.WHITE, rot := 0.0) -> void:
	var t := _tex(n)
	var sz: Vector2 = t.get_size() * sc
	if rot == 0.0:
		c.draw_texture_rect(t, Rect2(Vector2(roundf((x - sz.x / 2.0) * 2.0) / 2.0, roundf((y - sz.y / 2.0) * 2.0) / 2.0), sz), false, mod)
		return
	c.draw_set_transform(Vector2(x, y) + D.off, rot, Vector2.ONE)
	c.draw_texture_rect(t, Rect2(-sz / 2.0, sz), false, mod)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

static func _shine(q: Vector2, r: float, col: Color, k: float) -> void:
	var at := q + D.off
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 4: c2.draw_circle(at, r * (1.0 - i * 0.22), Color(col.r, col.g, col.b) * (0.12 * k)))

func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

func _live(g, e) -> bool:
	return not e.dead and e.y > -4.0 and e.y < C.H and not (e.boss and (g.boss_invuln(e) or g.foe_away(e)))

## 둘레 r 안의 적에게 피해
func _blast(g, p, q: Vector2, r: float, dmg: float, src: String, vul := false) -> void:
	for e in g.foes:
		if e.dead or q.distance_to(Vector2(e.x, e.y)) > r + e.r: continue
		g.hurt(e, dmg, p.idx, src)
		if vul and not e.dead: g.vuln(e, RHYME.t, RHYME.k)

func _strongest(g):
	var best = null
	for e in g.foes:
		if not _live(g, e): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

# ══ 기본 공격: 옥구슬 꿰미
func _bead_n(p) -> int:
	return BEAD.n + (KNOT.n if p.up.strandknot > 0 else 0)

## 꿰미 한 줄을 건다. side: 벌어지며 나가는 쪽(-1·1), tgt 쫓을 적
func _strand(p, tgt, side: float, kk: float) -> void:
	p.kit.q.append({"t": 0.0, "i": 0, "n": _bead_n(p), "side": side, "lock": tgt.id if tgt else -1, "k": kk, "hits": 0, "eid": -1, "prev": null})

func _fire(g, p) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	var a = g.nearest(p.x, p.y, BEAD.range)
	if p.up.heavyjade > 0:
		var dmg: float = HEAVY.dmg * (HEAVY.n1 if p.up.strandknot > 0 else 1.0)
		if p.up.strandknot >= 2 and k.n % HEAVY.every == 0: dmg *= HEAVY.n2
		var h: Dictionary = {"x": p.x, "y": p.y - 16.0, "ang": UP, "sp": BEAD.sp, "dmg": dmg, "r": 7.0, "turn": BEAD.turn, "range": BEAD.range, "life": BEAD.life,
			"pen": HEAVY.pen, "owner": p.idx, "src": "main", "heavy": true, "draw": k.draw_heavy, "on_hit": k.bead_hit}
		if a: h.lock = a.id
		g.add_shot(h)
	elif p.up.twinstrand > 0:
		var b = null
		var bd := 1e9
		for e in g.foes:
			if a == null or e.id == a.id or not _live(g, e): continue
			var d: float = Vector2(e.x - p.x, e.y - p.y).length()
			if d < bd and d < BEAD.range:
				bd = d
				b = e
		_strand(p, a, -1.0, TWIN.k)
		_strand(p, b if b else a, 1.0, TWIN.k)
	else: _strand(p, a, 1.0 if k.n % 2 else -1.0, 1.0)
	_sfx(g, "tick", 0.12, 0.35)

func _update_strands(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for q in k.q:
		q.t += dt
		while q.i < q.n and q.t >= q.i * BEAD.step:
			var s: Dictionary = {"x": p.x + q.side * 5.0, "y": p.y - 17.0, "ang": UP + q.side * BEAD.kick * (1.0 - 0.6 * p.focus), "sp": BEAD.sp, "dmg": BEAD.dmg * q.k, "r": 4.0,
				"turn": BEAD.turn, "range": BEAD.range, "life": BEAD.life, "owner": p.idx, "src": "main", "mid": q.i == 0, "last": q.i == q.n - 1, "st": q,
				"draw": k.draw_bead, "on_hit": k.bead_hit}
			if q.lock >= 0: s.lock = q.lock
			g.add_shot(s)
			if q.prev != null: k.links.append([q.prev, s])   # 구슬을 꿴 실
			q.prev = s
			q.i += 1
	k.q = k.q.filter(func(q): return q.i < q.n)
	k.links = k.links.filter(func(l): return not l[0].dead and not l[1].dead)

func _bead_hit(g, p, s: Dictionary, e) -> void:
	if s.t < BEAD.near_t: s.dmg *= lerpf(BEAD.near, 1.0, s.t / BEAD.near_t)
	if s.has("heavy"):
		g.add_fx("hit", s.x, s.y)
		return
	var st: Dictionary = s.st
	if st.eid < 0 or st.eid == e.id:
		st.eid = e.id
		st.hits += 1
	if s.last:
		if p.up.strandknot >= 2 and st.hits >= st.n:
			s.dmg *= KNOT.last
			g.efx("efx-pop-green", s.x, s.y, {"sc": 0.8, "my": true})
		g.add_fx("hit", s.x, s.y)

# ══ 보조: 기승전결
func _step(p) -> float:
	return QUAT.step if p.up.quatrain > 0 else (REGU.step if p.up.regulated > 0 else POEM.step)

func _poem_k(p) -> float:
	var kk: float = QUAT.k if p.up.quatrain > 0 else (REGU.k if p.up.regulated > 0 else (LEAD.k if p.up.sangje_lead > 0 else 1.0))
	if p.up.sangje_court > 0: kk *= 1.0 + COURT.k[mini(p.up.sangje_court, 2) - 1] * p.kit.court
	return kk

func _size(p) -> float:
	return REGU.size if p.up.regulated > 0 else 1.0

func _update_poem(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var m: Dictionary = k.poem
	var e = g.nearest(p.x, p.y)
	if e and not _live(g, e): e = null
	m.on = e != null
	if e:
		m.tx = e.x
		m.ty = e.y
		if p.up.sangje_lead > 0:   # 앞구름: 적이 어디 있든 기체 앞에 머문다
			m.tx = p.x
			m.ty = maxf(LEAD.top, p.y - LEAD.dist)
	# 구름은 적을 따라 미끄러진다. 적이 없으면 상제 머리 위에서 쉰다
	var to := Vector2(m.tx, m.ty - POEM.h) if e else Vector2(p.x, p.y - 44.0)
	var np: Vector2 = Vector2(m.x, m.y).move_toward(to, POEM.sp * dt * (1.0 if e else 0.6))
	m.x = np.x
	m.y = np.y
	if e == null or not p.firing: return
	var arrived: bool = np.distance_to(to) < 26.0
	if m.i == 0 and m.t <= 0.0 and not arrived: return   # 앉기 전에는 첫 구가 시작되지 않는다
	var sp: float = _step(p)
	var dd: float = dt * lerpf(1.0, YARD.fast, p.focus) / maxf(p.mods.rate, 0.2)
	m.t += dd
	var q := Vector2(m.x, m.y + POEM.h)
	var kk: float = _poem_k(p)
	var u: float = m.t / sp * POEM.step   # 구의 길이가 달라져도 박자는 같은 비율로
	match m.i:
		0:
			if not m.done:
				m.done = true
				_blast(g, p, q, POEM.r * _size(p), POEM.land * kk, "sub")
				g.efx("efx-forest-spore", m.x, m.y + 6.0, {"sc": 0.5, "col": "d8fff0", "under": true, "my": true})
		1:
			m.tick += dd / sp * POEM.step
			if u < POEM.rain_t + 0.05 and m.tick >= POEM.tick:
				m.tick -= POEM.tick
				_blast(g, p, q, POEM.r * _size(p), POEM.rain * kk * POEM.tick / POEM.rain_t, "sub", p.up.rhyme > 0)
		2:
			if not m.done and u >= POEM.bolt_at:
				m.done = true
				_bolt(g, p, Vector2(m.x, m.y + 4.0), q, POEM.r * _size(p), POEM.bolt * kk, "sub", p.up.rhyme >= 2)
		3:
			if not m.done and u >= POEM.moon_at:
				m.done = true
				_moon_burst(g, p, q, kk)
			elif not m.done and p.up.get("evo_sangje", 0) > 0: _order(g, p, q, POEM.moon_r * _size(p) * WIDE.r, "moon")
	if m.t >= sp:
		m.t = 0.0
		m.tick = 0.0
		m.done = false
		m.i = (m.i + 1) % 4
		if m.i == 0: m.y = minf(m.y, m.ty - POEM.h) - 26.0   # 새 수: 구름이 다시 내려앉는다

func _bolt(g, p, from: Vector2, q: Vector2, r: float, dmg: float, src: String, chain := false) -> void:
	_blast(g, p, q, r, dmg, src)
	p.kit.bolts.append({"a": from, "b": q, "t": 0.0})
	_sfx(g, "mumyeong-thunder", 0.15, 0.4)
	g.shake = maxf(g.shake, 0.08)
	if not chain: return
	var near: Array = g.foes.filter(func(e): return _live(g, e) and q.distance_to(Vector2(e.x, e.y)) > r + e.r and q.distance_to(Vector2(e.x, e.y)) < RHYME.range)
	near.sort_custom(func(a, b): return q.distance_squared_to(Vector2(a.x, a.y)) < q.distance_squared_to(Vector2(b.x, b.y)))
	if near.is_empty():
		_blast(g, p, q, r, dmg * RHYME.same, src)
		return
	for e in near.slice(0, RHYME.n):
		g.hurt(e, dmg * RHYME.chain, p.idx, src)
		p.kit.bolts.append({"a": q, "b": Vector2(e.x, e.y), "t": 0.0})

func _moon_burst(g, p, q: Vector2, kk: float) -> void:
	var k: Dictionary = p.kit
	var r: float = POEM.moon_r * _size(p)
	_blast(g, p, q, r, POEM.moon * kk, "sub")
	k.moons.append({"p": q, "t": 0.0, "r": r})
	g.efx("efx-flash-green", q.x, q.y, {"sc": 1.4, "my": true})
	_sfx(g, "boom", 0.08, 0.45)
	g.shake = maxf(g.shake, 0.12)
	if p.up.get("evo_sangje", 0) == 0: return
	# 보름달 조칙: 달 둘레의 탄이 옥구슬이 되어 적을 쫓는다
	var n := 0
	for b in g.bul:
		if n >= FULL.max: break
		if b.dead or q.distance_to(Vector2(b.x, b.y)) > r * WIDE.r: continue
		n += 1
		g.add_shot({"x": b.x, "y": b.y, "ang": (Vector2(b.x, b.y) - q).angle(), "sp": 260.0, "dmg": FULL.dmg, "r": 4.0, "turn": 8.0, "range": 420.0, "life": 2.2,
			"owner": p.idx, "src": "sub", "draw": k.draw_moonbead})
		g.block_bullet(b)

# ══ 고유: 질서의 뜰
## 둥근 자리 안의 빠른 탄을 붙든다 (호스트가 정해 양쪽에 알린다). 넓은 뜰 2단계면 오래 머문 탄이 스러진다
func _order(g, p, q: Vector2, r: float, key: String) -> void:
	if not g.auth: return
	var k: Dictionary = p.kit
	var bk: String = "b_" + key
	k[bk] = k.get(bk, 0.0) - g.dt
	if k[bk] > 0.0: return
	k[bk] = YARD.beat
	var l: Array = []
	var fade: bool = p.up.garden >= 2
	for b in g.bul:
		if b.dead or b.ghost > b.t or q.distance_to(Vector2(b.x, b.y)) > r + b.b.r: continue
		if fade:
			k.stay[b.id] = k.stay.get(b.id, 0.0) + YARD.beat
			if k.stay[b.id] >= WIDE.fade:
				k.stay.erase(b.id)
				g.clear_bullet(b, p.idx)
				continue
		if b.sp > YARD.cap or absf(b.wx) > YARD.cap: l.append(b)
	g.hold_bullets(l, YARD.hold, YARD.cap)
	if k.stay.size() > 400: k.stay.clear()

func _update_yard(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.peace = maxf(0.0, k.peace - dt)
	var free: bool = k.peace > 0.0
	var want: bool = free or (p.focus_in and not k.spent and k.yard > 0.0 and p.dash_t <= 0.0)
	if want and not free:
		k.yard = maxf(0.0, k.yard - dt / (YARD.t + (WIDE.t if p.up.garden > 0 else 0.0)))
		if k.yard <= 0.0: k.spent = true
	else:
		k.yard = minf(1.0, k.yard + dt / YARD.refill)
		if k.yard >= 1.0: k.spent = false
	var r: float = YARD.r * (WIDE.r if p.up.garden > 0 else 1.0) * (PEACE.r if free and p.up.greatpeace >= 2 else 1.0)
	k.yr = lerpf(k.yr, r if want else 0.0, minf(1.0, dt * (12.0 if want else 16.0)))
	if want: _order(g, p, Vector2(p.x, p.y), k.yr, "yard")
	# 어전 조회: 뜰 안에 선 탄을 센다 (YARD.beat 마다)
	if p.up.sangje_court == 0: return
	if not want: k.court = 0
	k.court_cd -= dt
	if not want or k.court_cd > 0.0: return
	k.court_cd = YARD.beat
	var n := 0
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < k.yr + b.b.r: n += 1
		if n >= COURT.max: break
	k.court = n

# ══ 대시: 구름길
func on_dash(g, p) -> void:
	if p.up.stormcloud > 0: p.kit.storms.append({"x": p.dash_from.x, "y": p.dash_from.y, "t": 0.0})
	g.efx("efx-forest-spore", p.dash_from.x, p.dash_from.y + 14.0, {"sc": 0.6, "col": "eafff6", "under": true, "my": true})

func on_dash_end(g, p) -> void:
	p.kit.clouds.append({"x": p.dash_to.x, "y": p.dash_to.y, "t": 0.0, "b": 0.0})
	if p.up.cloudway == 0: return
	for b in g.bul:
		if b.dead or p.dash_to.distance_to(Vector2(b.x, b.y)) > WAY.r + b.b.r: continue
		g.dash_dodge(p, b)
		g.block_bullet(b)

func _update_clouds(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for z in k.clouds:
		z.t += dt
		z.b -= dt
		if z.b > 0.0 or z.t >= WAY.t: continue
		z.b = YARD.beat
		var q := Vector2(z.x, z.y)
		g.hold_bullets(g.bul.filter(func(b): return not b.dead and q.distance_to(Vector2(b.x, b.y)) < WAY.r + b.b.r), minf(YARD.hold, WAY.t - z.t), 0.0)
	k.clouds = k.clouds.filter(func(z): return z.t < WAY.t + 0.25)
	for z in k.storms:
		z.t += dt
		if z.t < STORMC.t or z.get("done", false): continue
		z.done = true
		var e = g.nearest(z.x, z.y, STORMC.range)
		var q := Vector2(e.x, e.y) if e else Vector2(z.x, z.y)
		_bolt(g, p, Vector2(z.x, z.y), q, STORMC.r, STORMC.dmg, "dash")
	k.storms = k.storms.filter(func(z): return z.t < STORMC.t + 0.2)

# ══ 버스트: 통명전 개문
func burst(_g, p) -> void:
	var open_t: float = GATE.light * p.mods.bdur + (STAY.t if p.up.opengate > 0 else 0.0)
	p.kit.gate = {"t": 0.0, "open": false, "i": 0, "x2": 0, "hits": {}, "threads": [], "light": GATE.light * p.mods.bdur, "close": GATE.open + open_t + 0.15, "lined": false}

func _update_gate(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var y: Dictionary = k.gate
	if y.is_empty(): return
	y.t += dt
	# 화면의 탄이 멈춰 줄을 맞춰 선다 (서 있는 동안은 맞지 않는다)
	if not y.lined and y.t >= 0.08:
		y.lined = true
		y.set = []
		for b in g.bul:
			if b.dead: continue
			b.ghost = b.t + GATE.open + 0.5
			y.set.append([b, Vector2((floorf(b.x / GATE.cell) + 0.5) * GATE.cell, roundf(b.y / GATE.cell) * GATE.cell)])
		g.hold_bullets(g.bul.filter(func(b): return not b.dead), GATE.open + 0.5, 0.0)
		_sfx(g, "shift", 0.1, 0.8)
	if y.lined and not y.open:
		for l in y.set:
			if l[0].dead: continue
			var q: Vector2 = Vector2(l[0].x, l[0].y).lerp(l[1], minf(1.0, dt * 9.0))
			l[0].x = q.x
			l[0].y = q.y
	if not y.open and y.t >= GATE.open:
		y.open = true
		y.set = []
		g.clear_ring(C.W / 2.0, GATE.y, 760.0, 0.9)
		g.shake = maxf(g.shake, 0.3)
		g.efx("efx-flash-gold", C.W / 2.0, GATE.y + 20.0, {"sc": 3.0, "my": true})
		_sfx(g, "boom", 0.05, 0.8)
		if p.up.decree > 0:
			for e in g.foes:
				if e.dead: continue
				if e.boss: g.vuln(e, EDICT.t, EDICT.k)
				else: g.stun(e, EDICT.stun)
	# 열린 문의 빛
	if y.open and y.t < GATE.open + y.light:
		for e in g.foes:
			if not e.dead and e.y > -4.0: g.hurt(e, GATE.beam * dt, p.idx, "burst")
	# 구슬발: 짝수째는 가장 강한 적에게, 홀수째는 화면에 고르게 (양쪽 화면에서 같은 자리)
	while y.i < GATE.n and y.t >= GATE.from + y.i * GATE.gap:
		var tgt = _strongest(g)
		var x: float = (fposmod(y.i * 5.0, 12.0) + 0.5) * C.W / 12.0
		if tgt and y.i % 2 == 0: x = tgt.x + [0.0, -7.0, 7.0, -3.5, 3.5, 0.0][y.i / 2]
		y.threads.append({"x": x, "t": 0.0, "k": 1.0, "hit": false})
		y.i += 1
	if p.up.opengate > 0:
		while y.x2 < int(STAY.t / STAY.gap) and y.t >= GATE.open + y.light + y.x2 * STAY.gap:
			var tgt = _strongest(g)
			y.threads.append({"x": tgt.x if tgt else (y.x2 + 0.5) * C.W / 8.0, "t": 0.0, "k": STAY.k, "hit": false, "more": true})
			y.x2 += 1
	for h in y.threads:
		h.t += dt
		if h.hit or h.t < GATE.fall: continue
		h.hit = true
		_sfx(g, "pop", 0.06, 0.45)
		for e in g.foes:
			if e.dead or absf(e.x - h.x) > GATE.w + e.r: continue
			if not h.has("more"):
				var n: int = y.hits.get(e.id, 0)
				if n >= GATE.cap: continue
				y.hits[e.id] = n + 1
			g.hurt(e, GATE.dmg * h.k, p.idx, "burst")
			g.efx("efx-pop-green", h.x, e.y, {"sc": 0.7, "my": true})
		for b in g.bul:
			if not b.dead and absf(b.x - h.x) < GATE.w + b.b.r: g.block_bullet(b)
	y.threads = y.threads.filter(func(h): return h.t < GATE.fall + 0.55)
	if not y.has("shut") and y.t >= y.close:
		y.shut = true
		_sfx(g, "shift", 0.1, 0.6)
		if p.up.greatpeace > 0: k.peace = PEACE.t
	if y.t >= y.close + 0.6: k.gate = {}

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.cd -= dt
	if not p.firing: k.cd = maxf(k.cd, 0.0)
	elif k.cd <= 0.0:
		k.cd += BEAD.gap * p.mods.rate * lerpf(1.0, YARD.slow, p.focus)
		_fire(g, p)
	_update_strands(g, p, dt)
	_update_yard(g, p, dt)
	_update_poem(g, p, dt)
	_update_clouds(g, p, dt)
	_update_gate(g, p, dt)
	for b in k.bolts: b.t += dt
	k.bolts = k.bolts.filter(func(b): return b.t < 0.22)
	for m in k.moons: m.t += dt
	k.moons = k.moons.filter(func(m): return m.t < 0.4)

# ══ 그리기
## 적 아래: 하늘문, 대시 구름
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for z in k.clouds:
		var a: float = clampf((WAY.t + 0.25 - z.t) / 0.3, 0.0, 1.0)
		D.ring(c, Vector2(z.x, z.y), WAY.r, PALE, 0.35 * a, 0.0, TAU, 1.0)
		for i in 3: _img(c, ["cloud-a", "cloud-b", "cloud-a"][i], z.x + [-15.0, 14.0, 0.0][i] + sin(g.time * 2.0 + i) * 2.0, z.y + [12.0, 9.0, 18.0][i], 0.5, Color(1, 1, 1, 0.75 * a))
	for z in k.storms: _img(c, "cloud-c", z.x, z.y - 6.0, 0.5, Color(1, 1, 1, clampf((STORMC.t + 0.2 - z.t) / 0.2, 0.0, 1.0)))
	_draw_gate(c, g, p)

func _draw_gate(c: CanvasItem, g, p) -> void:
	var y: Dictionary = p.kit.gate
	if y.is_empty(): return
	var u: float = clampf(y.t / GATE.drop, 0.0, 1.0)
	var a: float = minf(u * 1.6, 1.0) * clampf((y.close + 0.6 - y.t) / 0.35, 0.0, 1.0)
	var sc: float = GATE.sc
	var cx: float = C.W / 2.0
	var cy: float = GATE.y - 90.0 * pow(1.0 - u, 3.0)
	# 문짝: 열릴 때 옆으로 접히고, 닫힐 때 돌아온다
	var o: float = clampf((y.t - GATE.open + 0.12) / 0.25, 0.0, 1.0) * clampf((y.close + 0.2 - y.t) / 0.2, 0.0, 1.0)
	var top: float = cy + (83.0 - 96.0) * sc
	var hw: float = 61.0 * sc
	var hh: float = 100.0 * sc
	if o > 0.0:
		var lit: float = o * (0.85 + 0.15 * sin(g.time * 9.0))
		c.draw_rect(Rect2(cx - hw, top, hw * 2.0, hh), Color(LIGHT, lit * a))
		# 문에서 쏟아지는 빛
		var lt := Vector2(cx, top + hh * 0.35)
		D.cone(g, lt, Vector2(cx, C.H + 60.0), hw * 2.0, 380.0, GOLD, 0.8 * lit * a)
		D.cone(g, lt, Vector2(cx, C.H - 40.0), hw * 1.1, 170.0, LIGHT, 0.5 * lit * a)
		_shine(Vector2(cx, top + hh * 0.5), 90.0, GOLD, lit * a)
	var dw: float = hw * (1.0 - 0.82 * o)
	c.draw_texture_rect(_tex("gate-l"), Rect2(cx - hw, top, dw, hh), false, Color(1, 1, 1, a))
	c.draw_texture_rect(_tex("gate-r"), Rect2(cx + hw - dw, top, dw, hh), false, Color(1, 1, 1, a))
	_img(c, "gate", cx, cy, sc, Color(1, 1, 1, a))
	for i in 4: _img(c, ["cloud-a", "cloud-b", "cloud-b", "cloud-a"][i], cx + [-78.0, -40.0, 44.0, 80.0][i] + sin(g.time + i * 2.0) * 3.0, cy + 74.0 + (i % 2) * 5.0, 0.5, Color(1, 1, 1, 0.9 * a))

## 구슬을 꿴 실: 느슨하게 처져 흔들리고, 빛이 실을 타고 흐른다
func _draw_thread(c: CanvasItem, a: Vector2, b: Vector2, t: float) -> void:
	var nr: Vector2 = (b - a).orthogonal().normalized()
	var sag: float = (3.4 + 0.8 * sin(t * 9.0 + a.y * 0.05)) * clampf(a.distance_to(b) / 16.0, 0.3, 1.0)
	var pts := PackedVector2Array()
	for i in 9:
		var u: float = i / 8.0
		pts.append(a.lerp(b, u) + nr * sag * 4.0 * u * (1.0 - u))
	c.draw_polyline(pts, Color(GOLD, 0.35), 1.8, true)
	c.draw_polyline(pts, Color(LIGHT, 0.9), 0.7, true)
	var q: Vector2 = pts[int(fposmod(t * 14.0 + a.x, 9.0))]
	c.draw_circle(q, 0.9, Color(1, 1, 1, 0.9))

## 기체 아래: 뜰의 금 고리, 시(구름·비·벼락·달), 구슬을 꿴 실
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for l in k.links:
		var a := Vector2(l[0].x, l[0].y)
		var b := Vector2(l[1].x, l[1].y)
		if a.distance_to(b) < 46.0: _draw_thread(c, a, b, g.time)
	if k.yr > 3.0: _draw_yard(c, g, p)
	elif k.spent: c.draw_arc(Vector2(p.x, p.y), 17.0, UP, UP + TAU * k.yard, 32, Color(GOLD, 0.45), 1.0, true)   # 뜰이 다시 차는 중
	_draw_poem(c, g, p)
	for m in k.moons:
		var u: float = m.t / 0.4
		D.ring(c, m.p, m.r * (0.4 + 0.6 * sqrt(u)), PALE, 1.0 - u, 0.0, TAU, 2.0)
		c.draw_circle(m.p, m.r * 0.6 * (1.0 - u), Color(PALE, 0.4 * (1.0 - u)))
	for b in k.bolts: _draw_bolt(c, b)

func _draw_yard(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var q := Vector2(p.x, p.y)
	var r: float = k.yr
	c.draw_circle(q, r, Color(GOLD, 0.05))
	# 금 고리: 남은 시간만큼 이어진다. 안쪽 고리는 반대로 돈다
	var left: float = 1.0 if k.peace > 0.0 else k.yard
	D.ring(c, q, r, GOLD, 0.75, UP, UP + TAU * left, 1.4)
	if left < 1.0: c.draw_arc(q, r, UP + TAU * left, UP + TAU, 40, Color(GOLD, 0.22), 1.0, true)
	for i in 8:
		var a0: float = -g.time * 0.5 + i * TAU / 8.0
		c.draw_arc(q, r - 5.0, a0, a0 + 0.42, 6, Color(JADE, 0.5), 1.0, true)
	for i in 4:
		var a1: float = g.time * 0.7 + i * TAU / 4.0
		_img(c, "orb-s", q.x + cos(a1) * r, q.y + sin(a1) * r, 0.5)
	# 어전 조회: 세고 있는 탄 수만큼 고리 안쪽 위에 옥빛 눈금이 켜진다
	if p.up.sangje_court > 0:
		for i in int(k.court):
			var d := Vector2.from_angle(UP + (i - (k.court - 1) / 2.0) * 0.16)
			D.streak(c, q + d * (r - 13.0), q + d * (r - 9.0), PALE, 0.9, 1.6)

func _draw_poem(c: CanvasItem, g, p) -> void:
	var m: Dictionary = p.kit.poem
	# 지금 몇째 구인지: 어깨 위의 옥구슬 넷
	for i in 4:
		var on: bool = i <= m.i and m.on
		_img(c, "orb-s", p.x - 10.5 + i * 7.0, p.y - 31.0 - (1.5 if i == 1 or i == 2 else 0.0), 0.5, Color.WHITE if on else Color(0.35, 0.45, 0.45, 0.55))
	if not m.on: return
	var sz: float = _size(p)
	var u: float = m.t / _step(p) * POEM.step
	var bob: float = sin(g.time * 2.2) * 1.2
	var dark: bool = m.i == 2
	var fade: float = 1.0 if m.i < 3 else clampf(1.0 - u / 0.3, 0.0, 1.0)
	if fade > 0.0: _img(c, "cloud-c" if dark or m.i == 1 else "cloud-a", m.x, m.y + bob, 0.5 * sz, Color(1, 1, 1, (0.9 if m.t > 0.0 else 0.6) * fade))
	var gy: float = m.y + POEM.h
	match m.i:
		1:
			for i in 14:
				var f: float = fposmod(g.time * 2.6 + i * 0.37, 1.0)
				var x: float = m.x + (fposmod(i * 0.618, 1.0) - 0.5) * 1.6 * POEM.r * sz
				var y0: float = lerpf(m.y + 8.0, gy + 16.0, f)
				c.draw_line(Vector2(x, y0), Vector2(x - 1.0, y0 + 7.0), Color(STORM, 0.75 * (1.0 - f * 0.5)), 1.0)
				if f > 0.86: c.draw_arc(Vector2(x, gy + 18.0), 3.0, PI, TAU, 6, Color(PALE, 0.7), 0.8)
		2:
			if u < POEM.bolt_at:   # 벼락이 칠 자리
				_img(c, "bolt", m.x, m.y + 12.0, 0.5, Color(1, 1, 1, u / POEM.bolt_at))
				D.ring(c, Vector2(m.x, gy), POEM.r * sz * (1.3 - 0.3 * u / POEM.bolt_at), STORM, 0.5 * u / POEM.bolt_at, 0.0, TAU, 1.0)
		3:
			if u < POEM.moon_at:
				var v: float = u / POEM.moon_at
				var q := Vector2(m.x, gy - 26.0 * v + 4.0)
				_shine(q, 30.0 * sz, JADE, v)
				_img(c, "moon", q.x, q.y, (0.2 + 0.36 * v) * sz, Color(1, 1, 1, minf(1.0, v * 2.0)))
				D.ring(c, Vector2(m.x, gy), POEM.moon_r * sz * (1.25 - 0.25 * v), PALE, 0.4 * v, 0.0, TAU, 1.0)
				if p.up.get("evo_sangje", 0) > 0: D.ring(c, Vector2(m.x, gy), POEM.moon_r * sz * WIDE.r, GOLD, 0.6, 0.0, TAU, 1.2)

func _draw_bolt(c: CanvasItem, b: Dictionary) -> void:
	var a: float = 1.0 - b.t / 0.22
	var d: Vector2 = b.b - b.a
	var nr: Vector2 = d.normalized().orthogonal()
	var pts := PackedVector2Array([b.a])
	for i in range(1, 5): pts.append(b.a + d * (i / 5.0) + nr * [5.0, -6.0, 4.0, -3.0][i - 1])
	pts.append(b.b)
	c.draw_polyline(pts, Color(STORM, 0.8 * a), 4.0)
	c.draw_polyline(pts, Color(1, 1, 1, a), 1.6)
	c.draw_circle(b.b, 9.0 * a, Color(PALE, 0.6 * a))
	_shine(b.b, 34.0, STORM, a * 1.4)

## 탄 위: 구슬발
func draw_over(c: CanvasItem, _g, p) -> void:
	var y: Dictionary = p.kit.gate
	if y.is_empty(): return
	for h in y.threads:
		var head: float = C.H * clampf(h.t / GATE.fall, 0.0, 1.0)
		var a: float = clampf((GATE.fall + 0.55 - h.t) / 0.35, 0.0, 1.0) * (0.95 if h.k >= 1.0 else 0.7)
		c.draw_line(Vector2(h.x, 0), Vector2(h.x, head), Color(GOLD, 0.6 * a), 0.8)
		var n: int = int(head / 9.0)
		for i in n: _img(c, "orb-m" if i % 4 else "orb-l", h.x, i * 9.0 + 4.0, 0.5, Color(1, 1, 1, a))
		D.streak(c, Vector2(h.x, maxf(0.0, head - 90.0)), Vector2(h.x, head), JADE, a, 3.0)
