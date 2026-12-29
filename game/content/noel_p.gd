# 노엘 — 고양이 마녀 (보스였던 캐릭터, GDD 3.8). 마법 학원을 뛰쳐나간 장난꾸러기, 셀레스의 짝(대척점).
# 키트(확정): 벽에 튕기며 따라가는 별 마법탄 / 포물선으로 날아가 깨지는 물약병(종류 무작위) /
#            빗자루 돌진(지나간 길에 별이 남음) / 버스트 '유성 마법진' (사용자가 두 시안 중 고름).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/noel-*.js → assets/fx/, 물약 색은 variants-kn.json.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해는 g.hurt 가 호스트에서만 준다.
# 물약 종류는 플레이어 번호와 던진 순번으로 정한 '주머니' 무작위라 양쪽 화면에서 같은 물약이 나온다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const GOLD := Color("ffd23a")
const SKY := Color("7ae0ff")
const LILAC := Color("a08aff")

var id := "noel"
var name := "노엘"
var title := "장난꾸러기 고양이 마녀"
var asset := "noel"            # assets/characters/noel-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/noel-portrait-*)
var color := Color("8a9aff")
var unlock := true
var unlock_boss := "noel"
var boss_of := "noel"
# 대화 표정: 보스 초상화는 base·cry·grin 셋뿐이라 대본의 다른 표정을 이어 준다
var face_alias := {"smile": "grin", "laugh": "grin", "smug": "grin", "smirk": "grin", "sad": "cry", "teary": "cry", "damaged": "cry", "pout": "cry",
	"shock": "cry", "flustered": "cry", "angry": "base", "serious": "base", "resolute": "base", "soft": "base", "surprised": "base"}
# 대시: 빗자루 돌진
var dash := {"kind": "charge"}

# ── 기본: 별. gap 초마다 n 개를 ±spread 로 벌려 쏘고(저속 ±focus), 따라가며 옆·위 벽에 bounce 번 튕긴다 (임시값)
const STAR := {"gap": 0.15, "n": 2, "dmg": 4.85, "sp": 360.0, "turn": 2.4, "range": 280.0, "spread": 0.32, "focus": 0.06, "bounce": 2}
# ── 보조: 물약. gap 초마다 range 안의 가장 가까운 적에게. fly 초 동안 높이 h 의 포물선 (임시값)
const POT := {"gap": 1.45, "range": 175.0, "fly": 0.5, "h": 30.0}
# 물약 종류별 효과 (임시값): r 범위, dmg 피해. 불꽃 / 얼음(느림) / 독(웅덩이) / 번개(연쇄) / 저주(취약)
const KINDS := ["fire", "ice", "poison", "bolt", "hex"]
const FIRE := {"r": 26.0, "dmg": 20.0}
const ICE := {"r": 30.0, "dmg": 8.0, "slow_t": 2.5, "slow": 0.45}
const POISON := {"r": 22.0, "t": 3.0, "dps": 7.0}
const BOLT := {"dmg": 12.0, "chain": 3, "chain_r": 80.0, "chain_dmg": 8.0}
const HEX := {"r": 24.0, "dmg": 7.0, "t": 4.0, "k": 0.2}
# ── 대시: 지나간 길에 every 마다 별. hold 초 반짝이다가 적에게 날아간다(dmg)
const DSTAR := {"every": 10.0, "hold": 0.35, "dmg": 9.0, "sp": 300.0}
# ── 버스트 유성 마법진: 마법진 y, 떠오름 rise, 유성 n 개를 from~to 초에, 유성 dmg·터짐 r·blast (임시값)
const METEOR := {"y": 110.0, "rise": 0.4, "n": 22, "from": 0.45, "to": 2.6, "sp": 380.0, "dmg": 22.0, "r": 22.0, "blast": 9.0, "clear": 10.0, "end": 3.2}
# ── 고유 강화 수치 (임시값)
const BIG := {"gap": 0.34, "dmg": 30.0, "bounce": 3, "bits": 3, "bit_dmg": 4.0}
const TWIN := {"n": 3, "k": 0.72}
const BOUNCE := {"all": 0.3, "k": 0.5, "max": 2, "every": 3}
const BREW := {"gap_k": 0.85}
const FLASK := {"r_k": 1.5, "k": 1.15, "gap_k": 1.2}
const MIX := {"k": 0.45}
const SPECIAL := {"k": 1.1, "bits": 2}
const AFTER := {"more": 1.4, "vuln_t": 4.0, "vuln": 0.2}
const FAMILIAR := {"t": 12.0, "gap": 0.3, "dmg": 5.0}
const RAIN := {"n": 8}
const DUST := {"extra": 2, "k": 1.5, "clear_r": 8.0}
# 진화 '원소 별' (통통 별 + 특제 배합): 물약이 깨진 자리에 t 초 기운이 남아, 지나는 별이 원소를 머금는다(피해 k 배, 맞으면 둘레 r 에 splash 배로 터짐) (임시값)
const EVO := {"t": 1.5, "r_aura": 24.0, "k": 1.25, "r": 18.0, "splash": 0.35}
const EVO_COL := {"fire": Color("ff8a3a"), "ice": Color("8ae8ff"), "poison": Color("9aff6a"), "bolt": Color("ffe46a"), "hex": Color("c08aff")}

# 상점 카드 (deck.gd). '물약 선반': 던질 물약을 max 병까지 곁에 띄워 두었다가 저속을 켜는 순간 range 안으로 step 초 간격으로 던진다. 물약 간격 gap_k 배.
# '젖은 별': 물약에 맞은 적이 t 초 젖어 별 피해 +k (임시값)
const SHELF := {"max": 3, "range": 330.0, "step": 0.09, "gap_k": 0.95}
const WET := {"t": 3.0, "k": [0.15, 0.28]}

var stats := {"speed": 162.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"헤헤, 노엘 님의 대승리~! 박수, 박수!\"", "lose": "\"으앗, 물약 배합을 틀렸나…? 다시 한 번!\""}
var info := {
	"world": "마법 왕국의 하늘",
	"intro": "마법 학원의 문제아 고양이 마녀. 셀레스의 학원 동기다. 찢어진 밤 거울마다 비친 다른 하늘을 보고 대강당 거울 30장을 깨고 떠났다. 실컷 놀다 붙잡힌 지금은, 셀레스와 함께 균열을 막으러 나선다.",
	"trait": "별이 벽에 튕기며 적을 쫓아 넓게 맞힌다. 가까운 적에게는 무작위 물약을 던져 불·얼음·독·번개·저주를 건다.",
	"skills": [
		["기본 공격", "별 마법. 좌우로 벌어져 날아가 벽에 튕기고, 적을 따라간다."],
		["보조", "물약 던지기. 가까운 적에게 포물선으로 던져 깨뜨린다. 불꽃·얼음·독·번개·저주 중 무작위."],
		["버스트", "유성 마법진. 머리 위에 마법진을 열어 적을 쫓는 유성을 쏟아붓고, 탄을 지운다."],
		["대시", "빗자루를 타고 돌진한다. 지나간 길에 별이 남아 잠시 뒤 적에게 날아간다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "bigstar", "branch": "기본 · 변형", "name": "큰 별", "max": 1, "cat": "atk", "excl": ["twinstar"],
			"desc": func(_lv): return "%.2f초마다 큰 별 하나(피해 %d, %d번 튕김). 맞으면 작은 별 %d개로 부서진다." % [BIG.gap, BIG.dmg, BIG.bounce, BIG.bits]},
		{"id": "twinstar", "branch": "기본 · 변형", "name": "별 세 쌍둥이", "max": 1, "cat": "atk", "excl": ["bigstar"],
			"desc": func(_lv): return "별이 %d개씩 더 넓게 퍼진다(한 개 피해 %d%%). 한 번 더 튕긴다." % [TWIN.n, TWIN.k * 100]},
		{"id": "bounceup", "branch": "기본", "name": "통통 별", "max": 2, "cat": "atk",
			"desc": func(lv): return "별 피해 +%d%%. 벽에 튕길 때마다 +%d%% 더 (%d번까지)." % [BOUNCE.all * 100, BOUNCE.k * 100, BOUNCE.max] if lv == 1 \
				else "별 %d개가 맞을 때마다 작은 별 둘이 갈라져 나온다. 튕길 때도 하나." % BOUNCE.every},
		{"id": "brew", "branch": "보조", "name": "물약 연구", "max": 2, "cat": "atk",
			"desc": func(lv): return "물약을 %d%% 더 자주 던진다." % ((1.0 / BREW.gap_k - 1.0) * 100) if lv == 1 else "가까이 다른 적이 있으면 그 적에게도 한 병 더 던진다."},
		{"id": "bigflask", "branch": "보조 · 변형", "name": "대형 플라스크", "max": 1, "cat": "atk", "excl": ["mixbrew", "noel_shelf"],
			"desc": func(_lv): return "물약 범위 %.1f배, 효과 %.1f배. 던지는 간격은 %.1f배." % [FLASK.r_k, FLASK.k, FLASK.gap_k]},
		{"id": "mixbrew", "branch": "보조 · 변형", "name": "혼합 물약", "max": 1, "cat": "atk", "excl": ["bigflask", "noel_shelf"],
			"desc": func(_lv): return "한 병에 물약 두 가지가 섞인다(각 %d%%)." % (MIX.k * 100)},
		{"id": "special", "branch": "보조", "name": "특제 배합", "max": 2, "cat": "atk",
			"desc": func(lv): return "물약 효과 +%d%%." % ((SPECIAL.k - 1.0) * 100) if lv == 1 else "병이 깨질 때 작은 별 %d개가 튀어 적을 쫓는다." % SPECIAL.bits},
		{"id": "afterglow", "branch": "버스트", "name": "별의 여운", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트의 유성이 %d%% 늘어난다." % ((AFTER.more - 1.0) * 100) if lv == 1 \
				else "버스트에 맞은 적은 %d초 동안 받는 피해 +%d%%." % [AFTER.vuln_t, AFTER.vuln * 100]},
		{"id": "familiar", "branch": "버스트 · 변형", "name": "고양이 사역마", "max": 1, "cat": "atk", "excl": ["potionrain"],
			"desc": func(_lv): return "버스트 뒤 %d초 동안 검은 고양이 사역마가 곁에서 별을 쏜다." % FAMILIAR.t},
		{"id": "potionrain", "branch": "버스트 · 변형", "name": "물약 소나기", "max": 1, "cat": "atk", "excl": ["familiar"],
			"desc": func(_lv): return "버스트가 끝날 때 물약 %d병이 적들 위로 쏟아진다." % RAIN.n},
		{"id": "stardust", "branch": "대시", "name": "별가루 길", "max": 2, "cat": "atk",
			"desc": func(lv): return "지나간 길의 별이 %d개 늘고 피해 %.1f배." % [DUST.extra, DUST.k] if lv == 1 else "남은 별이 닿은 탄을 지운다."},
		{"id": "dashpotion", "branch": "대시 · 변형", "name": "출발 물약", "max": 1, "cat": "atk",
			"desc": func(_lv): return "돌진할 때마다 떠난 자리에 무작위 물약이 하나 깨진다."},
		{"id": "evo_noel", "branch": "진화", "name": "원소 별", "max": 1, "cat": "atk", "evo": ["bounceup", "special"],
			"desc": func(_lv): return "물약이 깨진 자리에 기운이 %.1f초 남아, 지나는 별이 원소를 머금는다: 피해 %.1f배, 맞으면 둘레로 터짐." % [EVO.t, EVO.k]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "noel_shelf", "branch": "보조 · 변형", "name": "물약 선반", "max": 1, "cat": "atk", "excl": ["bigflask", "mixbrew"],
			"desc": func(_lv): return "물약을 바로 던지지 않고 %d병까지 곁에 띄워 둔다. 저속을 켜는 순간 먼 적에게도 한꺼번에 던진다." % SHELF.max},
		{"id": "noel_wet", "branch": "기본", "name": "젖은 별", "max": 2, "cat": "atk",
			"desc": func(lv): return "물약에 맞은 적은 %d초 동안 별 피해를 %d%% 더 받는다." % [WET.t, roundi(WET.k[lv - 1] * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "pot_cd": 0.3, "n": 0, "pot_n": 0, "bag": [], "stars": [], "pots": [], "puddles": [], "bolts": [], "dstars": [],
		"dash_d": 0.0, "met": {}, "fam_t": 0.0, "fam_cd": 0.0, "rain": false, "auras": [],
		"shelf": 0, "foc": false, "wet": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_star = func(c, s):
		var sh: Dictionary = fxs["noel-star"]
		var m: Color = s.get("ec", Color(1.0 + 0.25 * s.get("bn", 0), 1.0, 1.0))
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, m, s.get("sc", 1.0))
	k.draw_twinkle = func(c, s):
		var sh: Dictionary = fxs["noel-twinkle"]
		D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y, s.get("sc", 1.0))
	k.draw_meteor = func(c, s):
		D.fx_rot(c, fxs["noel-meteor"], D.loop_frame(g, fxs["noel-meteor"], s.seed), s.ang, s.x, s.y, Color.WHITE, 1.15)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.star_hit = func(s, e): _star_hit(g, p, s, e)
	k.small_hit = func(s, _e): _vfx(g, p, "noel-star-hit", s.x, s.y, 0.0, 0.7)
	k.burst_hit = func(s, e):
		_vfx(g, p, "noel-star-hit", s.x, s.y)
		if p.up.afterglow >= 2: g.vuln(e, AFTER.vuln_t, AFTER.vuln)
	k.meteor_hit = func(s, e):
		s.boom = true
		_meteor_boom(g, p, s.x, s.y, e)

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

func _star(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "seed": k.n % 8, "sp": STAR.sp, "dmg": STAR.dmg, "r": 4.0, "turn": STAR.turn, "range": STAR.range,
		"owner": p.idx, "src": "main", "bounce": STAR.bounce + (1 if p.up.twinstar > 0 else 0), "bn": 0, "draw": k.draw_star, "on_hit": k.star_hit}
	s.merge(o, true)
	s.base = s.dmg
	if p.up.bounceup > 0: s.dmg *= 1.0 + BOUNCE.all
	k.stars.append(s)
	return g.add_shot(s)

func _star_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	# 젖은 별: 물약에 젖은 적 (on_hit 은 피해보다 먼저 불린다)
	if p.up.noel_wet > 0 and k.wet.has(e.id): s.dmg *= 1.0 + WET.k[p.up.noel_wet - 1]
	if (k.n % 2 == 0 or s.get("big", false)) and g.shots.size() < 300: _vfx(g, p, "noel-star-hit", s.x, s.y, 0.0, 1.4 if s.get("big", false) else 1.0)
	if s.get("big", false): _bits(g, p, s.x, s.y, BIG.bits, BIG.bit_dmg, e)
	# 진화 원소 별: 원소를 머금은 별은 맞은 자리 둘레로 터진다
	if s.has("ec"):
		_vfx(g, p, "noel-star-hit", s.x, s.y, 0.0, 1.3, s.ec)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < EVO.r + f.r: g.hurt(f, s.dmg * EVO.splash, p.idx, "main")
	if p.up.bounceup >= 2 and not s.get("big", false):
		k.hit3 = k.get("hit3", 0) + 1
		if k.hit3 % BOUNCE.every == 0: _bits(g, p, s.x, s.y, 2, s.base * 0.5, e)

## 작은 별 n 개가 흩어져 적을 쫓는다
func _bits(g, p, x: float, y: float, n: int, dmg: float, skip_e = null, src := "main") -> void:
	var k: Dictionary = p.kit
	for i in n:
		k.n += 1
		var s := {"x": x, "y": y, "ang": UP + (i - (n - 1) / 2.0) * 1.2 + PI * float(i % 2), "sp": 260.0, "dmg": dmg, "r": 3.0, "turn": 6.0, "range": 300.0,
			"life": 1.6, "sc": 0.6, "seed": k.n % 8, "owner": p.idx, "src": src, "draw": k.draw_star, "on_hit": k.small_hit}
		if skip_e != null: s.skip = {skip_e.id: true}
		g.add_shot(s)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# ── 기본: 별
	var big: bool = p.up.bigstar > 0
	var gap: float = (BIG.gap if big else STAR.gap) * p.mods.rate
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		if big:
			_star(g, p, p.x, p.y - 14.0, UP, {"big": true, "dmg": BIG.dmg, "r": 7.0, "sc": 1.7, "turn": 1.8, "bounce": BIG.bounce})
		else:
			var n: int = TWIN.n if p.up.twinstar > 0 else STAR.n
			var sp: float = lerp(STAR.spread * (1.6 if n > 2 else 1.0), STAR.focus, p.focus)
			for i in n:
				var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
				_star(g, p, p.x + o * 7.0, p.y - 14.0, UP + o * sp, {"dmg": STAR.dmg * (TWIN.k if n > 2 else 1.0)})
	_update_stars(g, p)
	# ── 보조: 물약
	k.pot_cd -= dt
	if p.up.noel_shelf > 0: _update_shelf(g, p)
	elif not p.firing: k.pot_cd = max(k.pot_cd, 0.05)
	elif k.pot_cd <= 0.0:
		var e = g.nearest(p.x, p.y, POT.range * (FLASK.r_k * 0.8 if p.up.bigflask > 0 else 1.0))
		if e == null: k.pot_cd = 0.15
		else:
			k.pot_cd += POT.gap * (BREW.gap_k if p.up.brew > 0 else 1.0) * (FLASK.gap_k if p.up.bigflask > 0 else 1.0)
			_throw(g, p, p.x, p.y - 10.0, e)
			if p.up.brew >= 2:
				var e2 = _other_foe(g, p, e)
				if e2: _throw(g, p, p.x, p.y - 10.0, e2, 0.08)
	for eid in k.wet.keys():
		k.wet[eid].t -= dt
		if k.wet[eid].t <= 0.0 or k.wet[eid].e.dead: k.wet.erase(eid)
	_update_pots(g, p, dt)
	_update_auras(g, p, dt)
	_update_dash_stars(g, p, dt)
	_update_meteors(g, p, dt)
	# 고양이 사역마: 곁에서 별을 쏜다
	if k.fam_t > 0.0:
		k.fam_t -= dt
		k.fam_cd -= dt
		if k.fam_cd <= 0.0 and p.firing:
			k.fam_cd += FAMILIAR.gap
			var fp: Vector2 = _fam_pos(g, p)
			k.n += 1
			g.add_shot({"x": fp.x, "y": fp.y - 4.0, "ang": UP, "sp": 320.0, "dmg": FAMILIAR.dmg, "r": 3.5, "turn": 4.0, "range": 300.0, "sc": 0.75,
				"seed": k.n % 8, "owner": p.idx, "src": "burst", "draw": k.draw_star, "on_hit": k.small_hit})

## 별의 튕김: 옆과 위 벽에서 반사한다 (통통 별이면 튕길 때마다 세진다)
func _update_stars(g, p) -> void:
	var k: Dictionary = p.kit
	var keep: Array = []
	for s in k.stars:
		if s.dead: continue
		keep.append(s)
		if s.bounce <= 0: continue
		var hit := false
		if s.x < 4.0 and cos(s.ang) < 0.0:
			s.ang = PI - s.ang; s.x = 4.0; hit = true
		elif s.x > C.W - 4.0 and cos(s.ang) > 0.0:
			s.ang = PI - s.ang; s.x = C.W - 4.0; hit = true
		elif s.y < 4.0 and sin(s.ang) < 0.0:
			s.ang = -s.ang; s.y = 4.0; hit = true
		if not hit: continue
		s.bounce -= 1
		s.bn += 1
		s.t = min(s.t, 0.3)
		if p.up.bounceup > 0: s.dmg = s.base * (1.0 + BOUNCE.all + BOUNCE.k * min(s.bn, BOUNCE.max))
		if g.shots.size() < 300: _vfx(g, p, "noel-star-hit", s.x, s.y, 0.0, 0.6)
		if p.up.bounceup >= 2: _bits(g, p, s.x, s.y, 1, s.base * 0.5)
		if s.get("big", false) and s.bounce <= 0: _bits(g, p, s.x, s.y, BIG.bits, BIG.bit_dmg)
	k.stars = keep

## 물약 선반: 간격마다 한 병을 띄워 두고, 저속을 켜는 순간 모두 던진다 (호스트가 정하고 병 수를 알린다)
func _update_shelf(g, p) -> void:
	var k: Dictionary = p.kit
	if not p.firing:   # 대시 중에는 저속이 풀린 것으로 보이므로 세지 않는다
		k.pot_cd = max(k.pot_cd, 0.05)
		return
	var press: bool = p.focus_in and not k.foc
	k.foc = p.focus_in
	if not g.auth: return
	if k.pot_cd <= 0.0:
		k.pot_cd = maxf(0.0, k.pot_cd + POT.gap * SHELF.gap_k * (BREW.gap_k if p.up.brew > 0 else 1.0)) if k.shelf < SHELF.max else 0.0
		if k.shelf < SHELF.max: _set_shelf(g, p, k.shelf + 1)
	if not press or k.shelf <= 0: return
	var e = g.nearest(p.x, p.y, SHELF.range)
	if e == null: return
	var e2 = _other_foe(g, p, e)
	for i in k.shelf: _throw(g, p, p.x, p.y - 10.0, e2 if e2 != null and i % 2 == 1 else e, SHELF.step * i)
	if p.up.brew >= 2 and e2 != null: _throw(g, p, p.x, p.y - 10.0, e2, SHELF.step * k.shelf)
	_set_shelf(g, p, 0)

func _set_shelf(g, p, n: int) -> void:
	p.kit.shelf = n
	g.kit_event(p, ["shf", n])

func _other_foe(g, p, e):
	var best = null
	var bd: float = POT.range
	for f in g.foes:
		if f.dead or f == e or f.y < -4.0: continue
		var d: float = Vector2(f.x - p.x, f.y - p.y).length()
		if d < bd:
			bd = d
			best = f
	return best

## 물약 종류: 다섯 가지를 한 주머니에 넣고 섞어 차례로 꺼낸다 (같은 종류가 몰리지 않게). 양쪽 화면이 같은 순서
func _next_kind(p) -> String:
	var k: Dictionary = p.kit
	if k.bag.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = hash([p.idx, k.pot_n, "noel"])
		k.bag = KINDS.duplicate()
		for i in range(k.bag.size() - 1, 0, -1):
			var j: int = r.randi() % (i + 1)
			var tmp = k.bag[i]; k.bag[i] = k.bag[j]; k.bag[j] = tmp
	k.pot_n += 1
	return k.bag.pop_back()

## 물약을 던진다: 적을 따라가는 포물선 (적이 사라지면 마지막 자리로)
## 종류는 호스트가 정해 kit_event 로 알린다. 게스트는 스스로 던지지 않고 on_kit 으로 받아 던진다 (양쪽 화면이 같은 종류)
func _throw(g, p, x: float, y: float, e, delay := 0.0, kinds: Array = []) -> void:
	if not g.auth: return
	if kinds.is_empty():
		kinds = [_next_kind(p)]
		if p.up.mixbrew > 0: kinds.append(_next_kind(p))
	g.kit_event(p, ["pot", x, y, e.id if e else -1, delay, kinds])
	_add_pot(p, x, y, e, delay, kinds)

func _add_pot(p, x: float, y: float, e, delay: float, kinds: Array) -> void:
	var k: Dictionary = p.kit
	k.pots.append({"x0": x, "y0": y, "x": x, "y": y, "e": e, "tx": e.x if e else x, "ty": e.y if e else y - 120.0, "t": -delay, "kinds": kinds, "seed": k.pot_n})

func _update_pots(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for i in range(k.pots.size() - 1, -1, -1):
		var q: Dictionary = k.pots[i]
		q.t += dt
		if q.t < 0.0: continue
		if q.e != null and not q.e.dead:
			q.tx = q.e.x; q.ty = q.e.y
		var u: float = clamp(q.t / POT.fly, 0.0, 1.0)
		q.x = lerp(q.x0, q.tx, u)
		q.y = lerp(q.y0, q.ty, u) - POT.h * 4.0 * u * (1.0 - u)
		if u < 1.0: continue
		k.pots.remove_at(i)
		_break(g, p, q.tx, q.ty, q.kinds, q.e)
	# 독 웅덩이
	for i in range(k.puddles.size() - 1, -1, -1):
		var pd: Dictionary = k.puddles[i]
		pd.t -= dt
		if pd.t <= 0.0:
			k.puddles.remove_at(i)
			continue
		for e in g.foes:
			if not e.dead and Vector2(e.x - pd.x, (e.y - pd.y) * 1.4).length() < pd.r + e.r: g.hurt(e, pd.dps * dt, p.idx, "sub")
	for i in range(k.bolts.size() - 1, -1, -1):
		k.bolts[i].t -= dt
		if k.bolts[i].t <= 0.0: k.bolts.remove_at(i)

## 물약이 깨진다: 병 깨짐 + 종류별 효과. 혼합이면 각 효과를 MIX.k 배로
func _break(g, p, x: float, y: float, kinds: Array, tgt = null) -> void:
	var k: Dictionary = p.kit
	var pw: float = (SPECIAL.k if p.up.special > 0 else 1.0) * (FLASK.k if p.up.bigflask > 0 else 1.0) * (MIX.k if kinds.size() > 1 else 1.0)
	var rk: float = FLASK.r_k if p.up.bigflask > 0 else 1.0
	var sc: float = rk
	g.shake = max(g.shake, 0.05)
	if p.up.noel_wet > 0:
		if tgt != null and not tgt.dead: _wet(p, tgt)
		for f in g.foes:
			if not f.dead and Vector2(f.x - x, f.y - y).length() < POISON.r * rk + f.r: _wet(p, f)
	for kind in kinds:
		_vfx(g, p, "noel-shatter-" + kind, x, y, 0.0, sc)
		match kind:
			"fire":
				_vfx(g, p, "noel-fireburst", x, y, 0.0, 0.9 * sc)
				_aoe(g, p, x, y, FIRE.r * rk, FIRE.dmg * pw)
			"ice":
				_vfx(g, p, "noel-frost", x, y, 0.0, 0.9 * sc)
				for e in _aoe(g, p, x, y, ICE.r * rk, ICE.dmg * pw): g.slow(e, ICE.slow_t, ICE.slow)
			"poison":
				k.puddles.append({"x": x, "y": y + 4.0, "r": POISON.r * rk, "t": POISON.t, "t0": POISON.t, "dps": POISON.dps * pw, "sc": sc})
			"bolt":
				var hit: Array = []
				var cur = tgt if tgt != null and not tgt.dead else g.nearest(x, y, 40.0)
				var from := Vector2(x, y)
				if cur != null:
					g.hurt(cur, BOLT.dmg * pw, p.idx, "sub")
					hit.append(cur)
					_vfx(g, p, "noel-zap", cur.x, cur.y)
				else: _vfx(g, p, "noel-zap", x, y)
				from = Vector2(cur.x, cur.y) if cur != null else from
				for j in BOLT.chain:
					var nx = null
					var bd: float = BOLT.chain_r * rk
					for f in g.foes:
						if f.dead or hit.has(f): continue
						var d: float = Vector2(f.x - from.x, f.y - from.y).length()
						if d < bd:
							bd = d
							nx = f
					if nx == null: break
					k.bolts.append({"a": from, "b": Vector2(nx.x, nx.y), "t": 0.25, "seed": k.pot_n * 7 + j})
					g.hurt(nx, BOLT.chain_dmg * pw, p.idx, "sub")
					_vfx(g, p, "noel-zap", nx.x, nx.y, 0.0, 0.8)
					hit.append(nx)
					from = Vector2(nx.x, nx.y)
			"hex":
				for e in _aoe(g, p, x, y, HEX.r * rk, HEX.dmg * pw):
					g.vuln(e, HEX.t, HEX.k)
					_vfx(g, p, "noel-hex", e.x, e.y, 0.0, 0.8 if not e.boss else 1.1)
	if p.up.special >= 2: _bits(g, p, x, y, SPECIAL.bits, 4.0, null, "sub")
	if p.up.get("evo_noel", 0) > 0: k.auras.append({"x": x, "y": y, "t": EVO.t, "r": EVO.r_aura * rk, "col": EVO_COL.get(kinds[0], Color.WHITE)})

## 진화 원소 별: 물약 기운 자리를 지나는 별이 원소를 머금는다 (한 번만. 튕김으로 다시 세져도 배율이 남도록 base 도 키운다)
func _update_auras(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.auras.is_empty(): return
	for au in k.auras: au.t -= dt
	k.auras = k.auras.filter(func(au): return au.t > 0.0)
	for s in k.stars:
		if s.dead or s.has("ec"): continue
		for au in k.auras:
			if Vector2(s.x - au.x, s.y - au.y).length() < au.r:
				s.ec = au.col
				s.base *= EVO.k
				s.dmg *= EVO.k
				break

## 젖은 별: 물약에 맞은 적 (양쪽에서 세고 피해는 g.hurt 가 호스트에서만 준다)
func _wet(p, e) -> void:
	p.kit.wet[e.id] = {"e": e, "t": WET.t}

func _aoe(g, p, x: float, y: float, r: float, dmg: float) -> Array:
	var out: Array = []
	for e in g.foes:
		if not e.dead and Vector2(e.x - x, e.y - y).length() < r + e.r:
			g.hurt(e, dmg, p.idx, "sub")
			out.append(e)
	return out

## 빗자루 돌진: 지나간 길에 별을 떨군다. 별은 잠시 반짝이다 적에게 날아간다
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_d = 0.0
	k.dash_last = p.dash_from
	_vfx(g, p, "noel-star-hit", p.dash_from.x, p.dash_from.y, 0.0, 1.3)
	if p.up.dashpotion > 0 and g.auth:
		var kinds := [_next_kind(p)]
		g.kit_event(p, ["brk", p.dash_from.x, p.dash_from.y, kinds])
		_break(g, p, p.dash_from.x, p.dash_from.y, kinds)

## 게스트: 호스트가 정한 물약을 받는다
func on_kit(g, p, d: Array) -> void:
	match d[0]:
		"pot":
			var e = null
			for f in g.foes:
				if f.id == d[3]: e = f
			_add_pot(p, d[1], d[2], e, d[4], d[5])
		"brk": _break(g, p, d[1], d[2], d[3])
		"shf": p.kit.shelf = d[1]

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	var pos: Vector2 = g.dash_at(p, kk)
	var every: float = DSTAR.every * (5.0 / (5.0 + DUST.extra) if p.up.stardust > 0 else 1.0)
	k.dash_d += pos.distance_to(k.dash_last)
	k.dash_last = pos
	while k.dash_d >= every:
		k.dash_d -= every
		k.dstars.append({"x": pos.x, "y": pos.y + 6.0, "t": DSTAR.hold, "seed": k.dstars.size() % 8})

func on_dash_end(_g, _p) -> void:
	pass

func _update_dash_stars(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for i in range(k.dstars.size() - 1, -1, -1):
		var d: Dictionary = k.dstars[i]
		d.t -= dt
		if p.up.stardust >= 2 and not d.has("used"):
			for b in g.bul:
				if not b.dead and Vector2(b.x - d.x, b.y - d.y).length() < DUST.clear_r + b.b.r:
					g.dash_dodge(p, b)
					g.block_bullet(b)
					break
		if d.t > 0.0: continue
		k.dstars.remove_at(i)
		k.n += 1
		g.add_shot({"x": d.x, "y": d.y, "ang": UP, "sp": DSTAR.sp, "dmg": DSTAR.dmg * (DUST.k if p.up.stardust > 0 else 1.0), "r": 3.5, "turn": 7.0, "range": 400.0,
			"life": 1.8, "sc": 0.8, "seed": k.n % 8, "owner": p.idx, "src": "dash", "draw": k.draw_star, "on_hit": k.small_hit})

## 버스트: 유성 마법진
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("noel-star-hit", p.x, p.y, p.fx)
	g.shake = 0.25
	g.clear_ring(p.x, p.y, 300.0, 0.3)
	var more: float = AFTER.more if p.up.afterglow > 0 else 1.0
	var cx: float = clamp(p.x, 70.0, C.W - 70.0)
	k.met = {"x": cx, "y": METEOR.y, "t": 0.0, "n": int(METEOR.n * more), "done": 0, "end": METEOR.end * p.mods.bdur}
	if p.up.familiar > 0:
		k.fam_t = FAMILIAR.t * p.mods.bdur
		k.fam_cd = 0.5
	k.rain = p.up.potionrain > 0

## 버스트: 유성 마법진
func _update_meteors(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var m: Dictionary = k.met
	if m.is_empty(): return
	m.t += dt
	# 유성: from ~ to 초에 고르게. 마법진 둘레 하늘에서 비스듬히 떨어져 적을 쫓는다
	var span: float = METEOR.to - METEOR.from
	while m.done < m.n and m.t >= METEOR.from + span * m.done / float(m.n):
		m.done += 1
		var j: int = m.done
		var sx: float = m.x + sin(j * 2.39996) * 90.0
		var tx: float = clamp(m.x + sin(j * 1.7 + 1.0) * 110.0, 10.0, C.W - 10.0)
		var ang: float = atan2(240.0, tx - sx)
		k.n += 1
		g.add_shot({"x": sx, "y": m.y - 40.0, "ang": ang, "sp": METEOR.sp, "dmg": METEOR.dmg, "r": 6.0, "turn": 2.2, "range": 400.0, "life": 1.5, "clear": METEOR.clear,
			"seed": k.n % 6, "owner": p.idx, "src": "burst", "draw": k.draw_meteor, "on_hit": k.meteor_hit, "meteor": true})
	# 빗나간 유성은 수명이 다하면 그 자리에서 터진다
	for s in g.shots:
		if s.get("meteor", false) and not s.dead and not s.get("boom", false) and s.t + dt * 1.5 >= s.life and s.owner == p.idx:
			s.boom = true
			_meteor_boom(g, p, s.x, s.y, null)
	if m.t >= m.end:
		k.met = {}
		_burst_end(g, p)

func _meteor_boom(g, p, x: float, y: float, skip) -> void:
	_vfx(g, p, "noel-meteor-hit", x, y)
	g.shake = max(g.shake, 0.06)
	for e in g.foes:
		if not e.dead and e != skip and Vector2(e.x - x, e.y - y).length() < METEOR.r + e.r:
			g.hurt(e, METEOR.blast, p.idx, "burst")
			if p.up.afterglow >= 2: g.vuln(e, AFTER.vuln_t, AFTER.vuln)
	if skip != null and p.up.afterglow >= 2: g.vuln(skip, AFTER.vuln_t, AFTER.vuln)
	for b in g.bul:
		if not b.dead and Vector2(b.x - x, b.y - y).length() < METEOR.r + b.b.r: g.block_bullet(b)

## 버스트가 끝날 때: 물약 소나기
func _burst_end(g, p) -> void:
	var k: Dictionary = p.kit
	if not k.rain: return
	k.rain = false
	var tg: Array = g.foes.filter(func(e): return not e.dead and e.y > -4.0)
	for i in RAIN.n:
		var e = tg[i % tg.size()] if not tg.is_empty() else null
		var sx: float = C.W * (0.1 + 0.8 * float(i) / (RAIN.n - 1))
		_throw(g, p, sx, -10.0, e, i * 0.07)

func _fam_pos(g, p) -> Vector2:
	return Vector2(p.x - 18.0 + sin(g.time * 2.0) * 3.0, p.y + 4.0 + sin(g.time * 4.0) * 2.0)

## 적 아래에 그린다: 마법진이 보스를 가리지 않게
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 버스트: 하늘의 마법진
	var m: Dictionary = k.met
	if not m.is_empty():
		var rise: float = clamp(m.t / METEOR.rise, 0.0, 1.0)
		var fade: float = clamp((m.end - m.t) / 0.5, 0.0, 1.0)
		var cf: Dictionary = fxs["noel-circle"]
		var sc2: float = lerp(0.4, 1.25, 1.0 - pow(1.0 - rise, 3.0))
		D.fx_frame(c, cf, D.loop_frame(g, cf), m.x, m.y, sc2, Color(1, 1, 1, 0.75 * rise * fade))
		if rise < 1.0: D.ring(c, Vector2(m.x, m.y), 70.0 * rise, Color.WHITE, 1.0 - rise, 0.0, TAU, 2.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 독 웅덩이
	var pf: Dictionary = fxs["noel-poison"]
	for pd in k.puddles:
		var a: float = clamp(pd.t / 0.4, 0.0, 1.0) * clamp((pd.t0 - pd.t) / 0.15, 0.0, 1.0)
		D.fx_frame(c, pf, D.loop_frame(g, pf), pd.x, pd.y, pd.sc, Color(1, 1, 1, a))
	# 진화 원소 별: 물약 기운 자리 (옅은 고리)
	for au in k.auras:
		var aa: float = clamp(au.t / 0.4, 0.0, 1.0)
		D.ring(c, Vector2(au.x, au.y), au.r, au.col, 0.35 * aa, 0.0, TAU, 1.0)
	# 번개 연쇄: 들쭉날쭉한 번개 줄기
	for bo in k.bolts:
		var pts := PackedVector2Array()
		var n := 6
		var a2: Vector2 = bo.a
		var b2: Vector2 = bo.b
		var side: Vector2 = (b2 - a2).orthogonal().normalized()
		var fr: int = int(g.time * 30.0) / 2
		for j in n + 1:
			var u: float = float(j) / n
			var off: float = 0.0 if j == 0 or j == n else sin((bo.seed + fr) * 12.9898 + j * 78.233) * 6.0
			pts.append(a2.lerp(b2, u) + side * off)
		var al: float = clamp(bo.t / 0.25, 0.0, 1.0)
		for j in n: D.streak(c, pts[j], pts[j + 1], GOLD, al, 1.5)
	# 물약 선반: 머리 뒤에 둥둥 떠 있는 병
	for i in k.shelf:
		var ph: Dictionary = fxs["noel-potion-" + KINDS[i]]
		D.fx_frame(c, ph, D.loop_frame(g, ph, i * 3), p.x + (i - (k.shelf - 1) / 2.0) * 13.0, p.y + 24.0 + sin(g.time * 4.0 + i) * 1.5, 0.8)
	# 젖은 별: 젖은 적 아래로 물방울
	for eid in k.wet:
		var we: Dictionary = k.wet[eid]
		for i in 3:
			var wu: float = fmod(g.time * 1.4 + i / 3.0, 1.0)
			D.dot(c, Rect2(roundf(we.e.x + (i - 1) * we.e.r * 0.7), roundf(we.e.y + we.e.r * 0.5 + wu * 12.0), 1, 2), SKY, 0.7 * (1.0 - wu) * clampf(we.t, 0.0, 1.0))
	# 날아가는 물약병 (돌며 포물선)
	for q in k.pots:
		if q.t < 0.0: continue
		var sh: Dictionary = fxs["noel-potion-" + q.kinds[0]]
		var sc: float = (FLASK.r_k * 0.8 if p.up.bigflask > 0 else 1.0) * 1.15
		D.fx_frame(c, sh, D.loop_frame(g, sh, q.seed % 10), q.x, q.y, sc)
		# 떨어질 자리 표시 (옅은 고리)
		var u: float = clamp(q.t / POT.fly, 0.0, 1.0)
		D.ring(c, Vector2(q.tx, q.ty), 6.0 + 4.0 * (1.0 - u), Color.WHITE, 0.25 * u, 0.0, TAU, 1.0)
	# 대시 길의 별
	var tw: Dictionary = fxs["noel-twinkle"]
	for d in k.dstars:
		D.fx_frame(c, tw, D.loop_frame(g, tw, d.seed), d.x, d.y, 1.0 + 0.3 * (1.0 - d.t / DSTAR.hold))
	# 고양이 사역마: 작은 검은 고양이 (몸·귀·꼬리, 하늘빛 눈)
	if k.fam_t > 0.0:
		var fp: Vector2 = _fam_pos(g, p)
		var fa: float = clamp(k.fam_t / 0.5, 0.0, 1.0)
		var body := Color(0.08, 0.05, 0.14, fa)
		c.draw_circle(fp + Vector2(0, 3), 4.5, body)
		c.draw_circle(fp + Vector2(0, -2), 3.5, body)
		c.draw_colored_polygon(PackedVector2Array([fp + Vector2(-3.5, -3), fp + Vector2(-3, -7.5), fp + Vector2(-0.5, -4.5)]), body)
		c.draw_colored_polygon(PackedVector2Array([fp + Vector2(3.5, -3), fp + Vector2(3, -7.5), fp + Vector2(0.5, -4.5)]), body)
		var tl: Vector2 = fp + Vector2(4, 5)
		c.draw_polyline(PackedVector2Array([tl, tl + Vector2(3, -2), tl + Vector2(4, -6 + sin(g.time * 6.0))]), body, 1.5)
		D.dot(c, Rect2(fp.x - 2, fp.y - 2.5, 1, 1), SKY, 0.6)
		D.dot(c, Rect2(fp.x + 1, fp.y - 2.5, 1, 1), SKY, 0.6)
		D.ring(c, fp + Vector2(0, 1), 8.0, LILAC, 0.3 * fa, 0.0, TAU, 1.0)
