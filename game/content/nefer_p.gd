# 네페르 — 우제트의 대신관 (보스였던 캐릭터, GDD 3.8 · 3.5). 태양의 사막 황금 신전의 무녀, 사하와 함께 자랐다.
# 키트: 등 뒤 태양 원반 후광에서 나가 적을 쫓는 태양 구슬 / 앙크 지팡이의 광선(사거리 안, 가까울수록 셈) /
#       태양빛으로 흩어졌다가 도착점에서 햇살과 함께 나타나는 순간이동(나타나는 섬광이 둘레 적에게 피해) /
#       버스트 '라의 눈'(하늘에 태양의 눈이 열려 화면을 좌우로 쓸어내는 광선. 닿은 탄을 지우고, 감길 때 태양 섬광).
# 보스 때의 기술을 살렸다: 갈라지는 스카라베·케프리의 태양 공·일식 코로나·갈래 광선·태양 강림·태양의 배 → 강화.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/neferp-*.js → assets/fx/.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고(판정 없는 탄 · draw_back · draw_under), 피해는 g.hurt 가 호스트에서만 준다.
# 취약·미끼도 호스트 쪽 값만 쓰인다(g.vuln 은 호스트만 건다, 미끼는 적 조준에만 쓰인다).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const DOWN := PI / 2.0
const GOLD := Color("ffc030")
const PALE := Color("fff0a0")
const ORANGE := Color("ff8a2a")
const TURQ := Color("5ae8d8")
const LAPIS := Color("16206a")

var id := "nefer"
var name := "네페르"
var title := "우제트의 대신관"
var asset := "nefer"           # assets/characters/nefer-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/nefer-portrait-*)
var color := Color("ffd24a")
var unlock := true
var unlock_boss := "nefer"     # 보스 네페르를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "nefer"         # 혼자 할 때 보스 네페르가 나오지 않는다 (사막에는 마이트가 나온다)
var burst_name := "라의 눈"
# 대화 표정: 보스 초상화는 base·smug·angry 셋뿐이라 대본의 다른 표정을 이어 준다 (거만한 웃음 계열 → smug, 화·충격 계열 → angry)
var face_alias := {"smile": "smug", "laugh": "smug", "grin": "smug", "smirk": "smug", "soft": "base", "sad": "base", "cry": "base",
	"teary": "base", "serious": "base", "surprised": "base", "resolute": "base", "flustered": "angry", "shock": "angry", "damaged": "angry", "pout": "angry"}
# 대시: 태양빛으로 흩어졌다가 도착점에 나타나는 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}

# ── 기본: 태양 구슬. gap 초마다 후광 좌우 가장자리에서 n 개, wait 초 뒤부터 turn 으로 적을 쫓는다 (임시값)
const ORB := {"gap": 0.25, "n": 2, "dmg": 8.1, "sp": 260.0, "turn": 5.5, "wait": 0.08, "range": 300.0, "spread": 0.55, "focus": 0.12, "life": 2.4}
# ── 보조: 앙크 광선. every 초마다 앙크가 맺히고 charge 초 뒤 광선(길이 len, 폭 w). 사거리 안 적 쪽으로(위에서 ±aim 까지) 꺾는다.
#    닿은 적마다 한 번, 거리에 따라 near → far (임시값)
const ANKH := {"every": 1.1, "charge": 0.2, "len": 190.0, "w": 7.0, "near": 20.0, "far": 11.0, "life": 0.3, "aim": 0.45}
# ── 대시: 나타나는 섬광. 반지름 r 안 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const FLASH := {"r": 28.0, "dmg": 30.0}
# ── 버스트 라의 눈: 눈이 (x 가운데, y) 에 open 초 동안 열리고, aim 초 동안 광선이 맺힌 뒤 sweep 초 동안 좌우로 한 번 오가며
#    (아래 ±arc) 화면을 쓴다. 광선(폭 w)에 닿은 적은 tick 초마다 dmg, 닿은 탄은 지운다. 그동안 orb_gap 초마다 눈에서 태양 구슬 orb_n 개.
#    감길 때(close 초) 태양 섬광: 화면의 적 모두 fin, 탄 모두 지움 (임시값)
const RA := {"y": 70.0, "open": 0.6, "aim": 0.25, "sweep": 3.0, "close": 0.6, "arc": 1.0, "w": 30.0, "len": 600.0, "tick": 0.2, "dmg": 55.0,
	"orb_gap": 0.3, "orb_n": 3, "orb_dmg": 5.0, "fin": 100.0}
# ── 고유 강화 수치 (임시값)
const SCARAB := {"k": 0.6, "n": 3, "dmg": 1.4, "sp": 200.0}
const KHEPRI := {"gap": 0.5, "dmg": 32.0, "r": 26.0, "blast": 10.0, "sp": 190.0}
const SCORCH := {"t": 2.0, "dps": 3.0, "vuln": 0.08}
const ZENITH := {"len": 1.7, "w": 1.3, "dmg": 1.1}
const SUNDISC := {"n": 3, "x": 10.0, "side": 0.3}
const CORONA := {"n": 6, "r": 12.0, "hold": 0.35, "dmg": 2.0, "sp": 230.0}
const BRAND := {"t": 2.0, "vuln": 0.1, "gap_k": 0.8}
const DESCENT := {"t": 0.9, "n": 6, "spin": 2.4, "w": 12.0, "dmg": 24.0}
const NOON := {"more": 0.5}
const BARQUE := {"t": 10.0, "gap": 0.5, "dmg": 6.0}
const MIRAGE := {"t": 1.5, "r": 30.0, "dmg": 30.0}
const SUNRISE := {"r_k": 1.5, "t": 1.5, "rate": 0.7}
# 진화 백열 낙인: 앙크 광선이 타는 적에 닿으면 태양 불꽃이 터져 반지름 r 안 적(그 적 포함)에게 dmg 를 주고 작열을 옮긴다 (임시값)
const FLARE := {"r": 34.0, "dmg": 12.0}

# ── 상점 카드 (extras, 임시값)
# 오벨리스크: 저속을 시작한 자리에 t 초 선다(n 기까지, 세우는 대기 cd). 서 있는 동안 앙크 광선(피해 k 배)은 지팡이 대신 오벨리스크마다 나간다
const OBEL := {"n": 2, "t": 8.0, "cd": 2.0, "k": 0.8}
# 해시계: 바늘이 turn 초에 한 바퀴 돈다. 정오를 가리키는 win 초 안에 대시하면 t 초 동안 태양 구슬 하나 더(피해 k 배)
const DIAL := {"turn": 3.0, "win": 0.6, "t": 3.0, "k": 0.4}

# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 155.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"태양 아래 숨을 곳은 없느니라. 당연한 결과다.\"", "lose": "\"해가… 저물 리가… 없는데…\""}
var info := {
	"world": "태양의 사막 하늘",
	"intro": "우제트 신전의 대신관, 태양신의 무녀. 거만하고 고귀하지만 너그럽고, 자기 빛을 이긴 상대는 인정한다. '두 번째 해'에서 깨어난 뒤, 태양을 가리는 균열을 직접 걷어 내러 나섰다. 사하와 함께 자랐다.",
	"trait": "후광에서 나가는 태양 구슬이 멀리서도 꾸준히 적을 쫓는다. 가까이 붙으면 앙크 광선이 닿아 더 세다.",
	"skills": [
		["기본 공격", "태양 구슬. 등 뒤 태양 원반에서 나가 적을 따라간다."],
		["보조", "앙크 광선. 앙크가 빛나면 사거리 안의 적 쪽으로 광선을 긋는다. 가까울수록 세다."],
		["버스트", "라의 눈. 하늘에 태양의 눈이 열려 화면을 좌우로 쓸어내는 광선을 내리쏜다. 닿은 탄은 사라지고, 눈이 감길 때 태양 섬광이 화면의 적을 모두 친다."],
		["대시", "태양빛으로 흩어졌다가 도착점에 햇살과 함께 나타난다. 나타나는 섬광이 둘레 적에게 피해를 준다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "scarab", "branch": "기본 · 변형", "name": "황금 스카라베", "max": 1, "cat": "atk", "excl": ["khepri"],
			"desc": func(_lv): return "태양 구슬 대신 금빛 스카라베(피해 %d%%). 맞으면 모래알 %d개로 갈라져 흩어졌다가 적을 쫓는다(피해 %.1f)." % [SCARAB.k * 100, SCARAB.n, SCARAB.dmg]},
		{"id": "khepri", "branch": "기본 · 변형", "name": "케프리의 태양", "max": 1, "cat": "atk", "excl": ["scarab"],
			"desc": func(_lv): return "%.1f초마다 큰 태양 공 하나(피해 %d). 맞으면 터져 둘레 적에게 %d." % [KHEPRI.gap, KHEPRI.dmg, KHEPRI.blast]},
		{"id": "scorch", "branch": "기본", "name": "작열", "max": 2, "cat": "atk",
			"desc": func(lv): return "태양 구슬에 맞은 적이 %d초 동안 탄다(초당 %d)." % [SCORCH.t, SCORCH.dps] if lv == 1 \
				else "타는 적은 받는 피해 +%d%%." % (SCORCH.vuln * 100)},
		{"id": "zenith", "branch": "보조", "name": "정오의 빛", "max": 2, "cat": "atk",
			"desc": func(lv): return "앙크 광선이 %.1f배 길어지고(멀리까지 닿는다) 굵어지며 피해 +%d%%." % [ZENITH.len, (ZENITH.dmg - 1.0) * 100] if lv == 1 \
				else "앙크 광선이 닿은 탄을 지운다."},
		{"id": "sundisc", "branch": "보조 · 변형", "name": "태양 원반", "max": 1, "cat": "atk", "excl": ["corona", "nefer_obelisk"],
			"desc": func(_lv): return "후광 양옆에서도 광선이 나가 앙크 광선과 한곳에 모인다(%d갈래, 양옆 갈래 %d%%)." % [SUNDISC.n, SUNDISC.side * 100]},
		{"id": "corona", "branch": "보조 · 변형", "name": "일식 코로나", "max": 1, "cat": "atk", "excl": ["sundisc", "nefer_obelisk"],
			"desc": func(_lv): return "광선 끝에 모래알 코로나 %d개가 맺혔다가 퍼지며 적을 쫓는다(피해 %.1f)." % [CORONA.n, CORONA.dmg]},
		{"id": "brand", "branch": "보조", "name": "태양 낙인", "max": 2, "cat": "atk",
			"desc": func(lv): return "앙크 광선에 맞은 적은 %d초 동안 받는 피해 +%d%%." % [BRAND.t, BRAND.vuln * 100] if lv == 1 \
				else "앙크 광선을 %d%% 더 자주 긋는다." % ((1.0 / BRAND.gap_k - 1.0) * 100)},
		{"id": "descent", "branch": "버스트 · 변형", "name": "태양 강림", "max": 1, "cat": "atk", "excl": ["noon"],
			"desc": func(_lv): return "라의 눈이 감기기 전에 여섯 갈래 광선이 돌며 화면을 한 번 더 쓴다."},
		{"id": "noon", "branch": "버스트 · 변형", "name": "지지 않는 해", "max": 1, "cat": "util", "excl": ["descent"],
			"desc": func(_lv): return "라의 눈이 %.1f초 더 떠 있다. 광선이 그만큼 더 오가며 탄을 지운다." % NOON.more},
		{"id": "barque", "branch": "버스트", "name": "태양의 배", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 태양의 배가 머리 위에 떠서 태양 구슬을 쏜다." % BARQUE.t if lv == 1 else "태양의 배 둘."},
		{"id": "mirage", "branch": "대시 · 변형", "name": "신기루", "max": 1, "cat": "atk",
			"desc": func(_lv): return "떠난 자리에 신기루가 %.1f초 남아 적 탄을 끌어들이고, 사라질 때 터진다(피해 %d)." % [MIRAGE.t, MIRAGE.dmg]},
		{"id": "sunrise", "branch": "대시", "name": "해돋이", "max": 2, "cat": "util",
			"desc": func(lv): return "나타나는 섬광이 %.1f배 커지고 닿은 탄을 지운다." % SUNRISE.r_k if lv == 1 \
				else "나타난 뒤 %.1f초 동안 태양 구슬을 %d%% 더 빨리 쏜다." % [SUNRISE.t, (1.0 / SUNRISE.rate - 1.0) * 100]},
		# 진화: 작열 + 태양 낙인을 모두 최대로 모으면 나온다
		{"id": "evo_nefer", "branch": "진화", "name": "백열 낙인", "max": 1, "cat": "atk", "evo": ["scorch", "brand"],
			"desc": func(_lv): return "앙크 광선이 타는 적에 닿으면 불꽃이 터져 그 적과 둘레 적에게 피해 %d, 작열을 옮겨 붙인다." % FLARE.dmg},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "nefer_obelisk", "branch": "보조 · 변형", "name": "오벨리스크", "max": 1, "cat": "atk", "excl": ["sundisc", "corona"],
			"desc": func(_lv): return "저속을 시작한 자리에 오벨리스크를 세운다(%d기, %d초). 앙크 광선이 거기서 나간다(피해 %d%%)." % [OBEL.n, OBEL.t, OBEL.k * 100]},
		{"id": "nefer_dial", "branch": "기본", "name": "해시계", "max": 1, "cat": "atk",
			"desc": func(_lv): return "후광의 바늘이 %d초마다 정오를 가리킨다. 그때 대시하면 %d초 동안 태양 구슬을 하나 더 쏜다." % [DIAL.turn, DIAL.t]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "ankh_cd": 0.5, "ankh": {}, "beams": [], "n": 0, "burn": {}, "grains": [], "ra": {}, "barq_t": 0.0, "barq_cd": 0.0,
		"rise_t": 0.0, "mirages": [], "shown": true, "side": 0,
		"obel": [], "obel_cd": 0.0, "foc": false, "dial": 0.0, "dial_on": false, "dial_t": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 태양 구슬: 꼬리는 지나온 방향으로 빛줄기
	k.draw_orb = func(c, s):
		var sh: Dictionary = fxs["neferp-orb"]
		var dir := Vector2.from_angle(s.ang)
		var sc: float = s.get("sc", 1.0)
		D.streak(c, Vector2(s.x, s.y) - dir * 10.0 * sc, Vector2(s.x, s.y) - dir * 2.0, ORANGE, 0.5, 1.6 * sc)
		D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y, sc)
	k.draw_scarab = func(c, s):
		var sh: Dictionary = fxs["neferp-scarab"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y)
	# 모래알: 금빛 작은 점과 짧은 꼬리. 맺혀 있는 동안은 반짝인다
	k.draw_grain = func(c, s):
		var dir := Vector2.from_angle(s.ang)
		if s.sp > 0.0: D.streak(c, Vector2(s.x, s.y) - dir * 5.0, Vector2(s.x, s.y), GOLD, 0.6, 1.0)
		var tw: float = 0.6 + 0.4 * sin(g.time * 20.0 + s.seed) if s.sp <= 0.0 else 1.0
		D.dot(c, Rect2(s.x - 0.5, s.y - 0.5, 1, 1), GOLD, 0.6 * tw)
		c.draw_circle(Vector2(s.x, s.y), 1.2, D.tc(Color(GOLD, tw)))
		c.draw_circle(Vector2(s.x, s.y), 0.6, Color(1, 1, 1, tw))
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		D.fx_frame(c, sh, int(s.t * sh.fps), s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.orb_hit = func(s, e):
		if (k.n % 2 == 0 or s.get("child", false)) and g.shots.size() < 300: _vfx(g, p, "neferp-orb-pop", s.x, s.y, s.get("sc", 1.0) * 0.8)
		_scorch(g, p, e)
	k.scarab_hit = func(s, e):
		if g.shots.size() < 300: _vfx(g, p, "neferp-orb-pop", s.x, s.y, 0.7)
		_scorch(g, p, e)
		for i in SCARAB.n:
			var a: float = s.ang + PI + (i - (SCARAB.n - 1) / 2.0) * 1.1
			g.add_shot(_grain(g, p, s.x, s.y, a, SCARAB.sp, SCARAB.dmg, "main", {"life": 1.8}))
	k.khepri_hit = func(s, e):
		_vfx(g, p, "neferp-flare", s.x, s.y, 0.35)
		_scorch(g, p, e)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < KHEPRI.r + f.r: g.hurt(f, KHEPRI.blast, p.idx, "main")
	k.grain_hit = func(s, _e):
		if g.shots.size() < 260 and k.n % 3 == 0: _vfx(g, p, "neferp-orb-pop", s.x, s.y, 0.45)
	g.on("kill", func(e, _o): k.burn.erase(e.id))

func _sfx(g, n: String, v := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, 0.05, v)

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

func _orb(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "seed": k.n % 8, "sp": ORB.sp, "dmg": ORB.dmg, "r": 4.5, "range": ORB.range, "life": ORB.life,
		"owner": p.idx, "src": "main", "orb": true, "draw": k.draw_orb, "on_hit": k.orb_hit}
	s.merge(o, true)
	return s

func _grain(g, p, x: float, y: float, ang: float, sp: float, dmg: float, src: String, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "seed": k.n % 9, "sp": sp, "dmg": dmg, "r": 3.0, "turn": 6.0, "range": 320.0, "life": 1.6,
		"owner": p.idx, "src": src, "child": true, "draw": k.draw_grain, "on_hit": k.grain_hit}
	s.merge(o, true)
	return s

## 작열: 구슬에 맞은 적이 탄다 (불꽃 표시는 양쪽, 피해·취약은 호스트)
func _scorch(g, p, e) -> void:
	if p.up.scorch <= 0 or e.dead: return
	p.kit.burn[e.id] = {"e": e, "t": SCORCH.t}
	if p.up.scorch >= 2: g.vuln(e, SCORCH.t, SCORCH.vuln)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var rate: float = p.mods.rate * (SUNRISE.rate if k.rise_t > 0.0 else 1.0)
	k.rise_t = max(0.0, k.rise_t - dt)
	# ── 기본: 태양 구슬 (후광 좌우 가장자리에서). 케프리면 큰 태양 공 하나씩
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		if p.up.khepri > 0:
			k.fire_cd += KHEPRI.gap * rate
			g.add_shot(_orb(g, p, p.x, p.y - 20.0, UP, {"dmg": KHEPRI.dmg, "r": 8.0, "sc": 2.0, "sp": KHEPRI.sp, "turn": 2.6, "on_hit": k.khepri_hit}))
		else:
			k.fire_cd += ORB.gap * rate
			var spread: float = lerp(ORB.spread, ORB.focus, p.focus)
			for i in ORB.n:
				var u: float = (i - (ORB.n - 1) / 2.0) / max(1.0, (ORB.n - 1) / 2.0)
				var hx: float = p.x + u * 9.0
				var hy: float = p.y - 18.0
				if p.up.scarab > 0:
					k.n += 1
					g.add_shot({"x": hx, "y": hy, "ang": UP + u * spread, "seed": k.n % 4, "sp": ORB.sp, "dmg": ORB.dmg * SCARAB.k, "r": 4.5, "range": ORB.range,
						"life": ORB.life, "owner": p.idx, "src": "main", "orb": true, "draw": k.draw_scarab, "on_hit": k.scarab_hit})
				else:
					g.add_shot(_orb(g, p, hx, hy, UP + u * spread))
		# 해시계: 정오의 구슬 하나 더 (어떤 기본 변형이든 태양 구슬)
		if k.dial_t > 0.0: g.add_shot(_orb(g, p, p.x, p.y - 26.0, UP, {"dmg": ORB.dmg * DIAL.k * (2.0 if p.up.khepri > 0 else 1.0), "sc": 1.15}))
	# 구슬: 잠깐 곧게 날다가 쫓기 시작한다
	for s in g.shots:
		if s.dead or not s.get("orb", false) or s.owner != p.idx: continue
		if s.t >= ORB.wait and not s.has("turn"): s.turn = ORB.turn
	# 태양의 배
	if k.barq_t > 0.0:
		k.barq_t -= dt
		k.barq_cd -= dt
		if k.barq_cd <= 0.0 and p.firing:
			k.barq_cd += BARQUE.gap
			for i in p.up.barque:
				var bp: Vector2 = _barque_pos(g, p, i)
				g.add_shot(_orb(g, p, bp.x, bp.y - 10.0, UP, {"dmg": BARQUE.dmg, "child": true, "sc": 0.85, "turn": ORB.turn}))
	# ── 보조: 앙크 광선
	_update_obelisks(g, p, dt)
	if p.up.nefer_dial > 0:
		k.dial = fmod(k.dial + dt, DIAL.turn)
		k.dial_t = max(0.0, k.dial_t - dt)
		var noon: bool = k.dial >= DIAL.turn - DIAL.win
		if noon and not k.dial_on and p.local: _sfx(g, "tick", 0.5)
		k.dial_on = noon
	k.ankh_cd -= dt
	if not p.firing or not k.obel.is_empty(): k.ankh_cd = max(k.ankh_cd, 0.1)
	elif k.ankh_cd <= 0.0 and k.ankh.is_empty():
		k.ankh_cd += ANKH.every * (BRAND.gap_k if p.up.brand >= 2 else 1.0)
		k.ankh = {"t": 0.0, "fired": false}
	if not k.ankh.is_empty():
		k.ankh.t += dt
		if not k.ankh.fired and k.ankh.t >= ANKH.charge:
			k.ankh.fired = true
			_ankh_fire(g, p, _ankh_pos(p))
		if k.ankh.t >= 0.5: k.ankh = {}
	for i in range(k.beams.size() - 1, -1, -1):
		k.beams[i].t += dt
		if k.beams[i].t >= ANKH.life: k.beams.remove_at(i)
	_update_grains(g, p, dt)
	# 작열
	for eid in k.burn.keys():
		if not k.burn.has(eid): continue   # 앞의 작열이 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var b: Dictionary = k.burn[eid]
		b.t -= dt
		if b.t <= 0.0 or b.e.dead: k.burn.erase(eid)
		else: g.hurt(b.e, SCORCH.dps * dt, p.idx, "main")
	_update_mirages(g, p, dt)
	_update_ra(g, p, dt)

## 앙크 지팡이 끝 (뒷모습 그림에서 지팡이는 화면 왼쪽에 있다)
func _ankh_pos(p) -> Vector2:
	return Vector2(p.x - 9.0, p.y - 21.0)

## 앙크 광선: 사거리 안의 가장 가까운 적 쪽으로(위에서 ±aim 까지) 꺾어 긋는다. 닿은 적마다 한 번
## 오벨리스크에서 나갈 때는 o 가 그 꼭대기, ok 가 피해 배율이고 광선은 그 자리에 남는다(fixed)
func _ankh_fire(g, p, o: Vector2, ok := 1.0, fixed := false) -> void:
	var k: Dictionary = p.kit
	var L: float = ANKH.len * (ZENITH.len if p.up.zenith > 0 else 1.0)
	var w: float = ANKH.w * (ZENITH.w if p.up.zenith > 0 else 1.0)
	var ang := UP
	var tgt = g.nearest(o.x, o.y, L + 10.0)
	if tgt and fixed: ang = atan2(tgt.y - o.y, tgt.x - o.x)   # 오벨리스크는 어느 쪽으로든 겨눈다
	elif tgt and tgt.y < o.y: ang = UP + clamp(angle_difference(UP, atan2(tgt.y - o.y, tgt.x - o.x)), -ANKH.aim, ANKH.aim)
	# 광선마다 [시작점, 각도, 길이, 피해 배율]. 태양 원반: 후광 양옆에서 나간 두 줄기가 앙크 광선이 노린 자리에 모인다
	var dirs: Array = [[o, ang, L, 1.0]]
	if p.up.sundisc > 0:
		var meet: Vector2 = o + Vector2.from_angle(ang) * L * 0.7
		if tgt and (Vector2(tgt.x, tgt.y) - o).length() < L: meet = Vector2(tgt.x, tgt.y)
		for j in [-1, 1]:
			var so := Vector2(p.x + j * SUNDISC.x, p.y - 18.0)
			dirs.append([so, (meet - so).angle(), (meet - so).length() + 24.0, SUNDISC.side])
	var f: float = (ZENITH.dmg if p.up.zenith > 0 else 1.0) * ok
	for d in dirs:
		o = d[0]
		var a: float = d[1]
		L = d[2]
		var dir := Vector2.from_angle(a)
		k.beams.append({"ang": a, "len": L, "w": w * (1.0 if d[3] >= 1.0 else 0.7), "t": 0.0, "ox": o.x - (0.0 if fixed else p.x), "oy": o.y - (0.0 if fixed else p.y), "fixed": fixed})
		for e in g.foes:
			if e.dead: continue
			var rel := Vector2(e.x, e.y) - o
			var along: float = rel.dot(dir)
			if along < -e.r or along > L + e.r or absf(rel.cross(dir)) > w / 2.0 + e.r: continue
			g.hurt(e, lerp(ANKH.near, ANKH.far, clamp(along / ANKH.len, 0.0, 1.0)) * f * d[3], p.idx, "sub")
			if g.shots.size() < 320: _vfx(g, p, "neferp-orb-pop", o.x + dir.x * max(along - e.r, 0.0), o.y + dir.y * max(along - e.r, 0.0), 0.7)
			if p.up.brand > 0: g.vuln(e, BRAND.t, BRAND.vuln)
			if p.up.get("evo_nefer", 0) > 0 and d[3] >= 1.0 and k.burn.has(e.id): _flare(g, p, e)
		if p.up.zenith >= 2:
			for b in g.bul:
				if b.dead: continue
				var rb := Vector2(b.x, b.y) - o
				var al: float = rb.dot(dir)
				if al > 0.0 and al < L and absf(rb.cross(dir)) < w / 2.0 + b.b.r: g.block_bullet(b)
		# 일식 코로나: 광선 끝(또는 맞은 적 자리)에 모래알이 둥글게 맺혔다 퍼진다
		if p.up.corona > 0 and d[3] >= 1.0:
			var tip: Vector2 = o + dir * L
			if tgt and (Vector2(tgt.x, tgt.y) - o).length() < L: tip = Vector2(tgt.x, tgt.y)
			for i in CORONA.n:
				var ca: float = i * TAU / CORONA.n
				var s: Dictionary = g.add_shot(_grain(g, p, tip.x + cos(ca) * CORONA.r, tip.y + sin(ca) * CORONA.r, ca, 0.0, CORONA.dmg, "sub",
					{"hold": CORONA.hold + i * 0.02, "r": -999.0}))
				k.grains.append(s)
	_sfx(g, "tick", 0.35)

## 오벨리스크: 저속을 시작한 자리에 세우고, 저마다 앙크 광선을 긋는다
func _update_obelisks(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if p.up.nefer_obelisk <= 0: return
	k.obel_cd = max(0.0, k.obel_cd - dt)
	if p.focus_in and not k.foc and k.obel_cd <= 0.0 and p.firing:
		k.obel_cd = OBEL.cd
		if k.obel.size() >= OBEL.n: k.obel.pop_front()
		k.obel.append({"x": p.x, "y": p.y - 6.0, "t": 0.0, "cd": 0.3})
		_vfx(g, p, "neferp-gather", p.x, p.y - 10.0, 0.7)
		_sfx(g, "ready", 0.4)
	k.foc = p.focus_in
	for i in range(k.obel.size() - 1, -1, -1):
		var ob: Dictionary = k.obel[i]
		ob.t += dt
		if ob.t >= OBEL.t:
			k.obel.remove_at(i)
			continue
		ob.cd -= dt
		if ob.cd <= 0.0 and p.firing:
			ob.cd += ANKH.every * (BRAND.gap_k if p.up.brand >= 2 else 1.0)
			_ankh_fire(g, p, Vector2(ob.x, ob.y - 22.0), OBEL.k, true)
		ob.cd = max(ob.cd, 0.0)

## 진화 백열 낙인: 타는 적에서 불꽃이 터져 둘레 적에게 피해를 주고 작열을 옮긴다
func _flare(g, p, e) -> void:
	_vfx(g, p, "neferp-flare", e.x, e.y, 0.4)
	for f in g.foes:
		if f.dead or Vector2(f.x - e.x, f.y - e.y).length() > FLARE.r + f.r: continue
		g.hurt(f, FLARE.dmg, p.idx, "sub")
		if f != e: _scorch(g, p, f)

## 코로나 모래알: 맺혀 있다가 차례로 퍼지며 쫓는다 (맺힌 동안은 판정 없음)
func _update_grains(g, p, _dt: float) -> void:
	var k: Dictionary = p.kit
	for i in range(k.grains.size() - 1, -1, -1):
		var s: Dictionary = k.grains[i]
		if s.dead:
			k.grains.remove_at(i)
			continue
		if s.sp <= 0.0 and s.t >= s.hold:
			s.sp = CORONA.sp
			s.r = 3.0
			s.life = s.t + 1.6
			k.grains.remove_at(i)

## 신기루: 떠난 자리에 남아 적 탄을 끌어들이다 터진다
func _update_mirages(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for i in range(k.mirages.size() - 1, -1, -1):
		var m: Dictionary = k.mirages[i]
		m.t -= dt
		if m.has("decoy"): m.decoy.t = m.t
		if m.t > 0.0: continue
		k.mirages.remove_at(i)
		_vfx(g, p, "neferp-flare", m.x, m.y, 0.45)
		g.shake = max(g.shake, 0.08)
		for e in g.foes:
			if not e.dead and Vector2(e.x - m.x, e.y - m.y).length() < MIRAGE.r + e.r: g.hurt(e, MIRAGE.dmg, p.idx, "dash")

func _barque_pos(g, p, i: int) -> Vector2:
	var n: int = p.up.barque
	var o: float = (i - (n - 1) / 2.0) * 40.0
	return Vector2(p.x + o, p.y - 44.0 + sin(g.time * 2.0 + i * PI) * 2.0)

# ══ 버스트 '라의 눈'
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var more: float = NOON.more if p.up.noon > 0 else 0.0
	var sw: float = RA.sweep + more
	var b0: float = RA.open + RA.aim
	var desc: float = DESCENT.t if p.up.descent > 0 else 0.0
	k.ra = {"t": 0.0, "x": C.W / 2.0, "y": RA.y, "b0": b0, "b1": b0 + sw, "d1": b0 + sw + desc, "end": b0 + sw + desc + RA.close,
		"passes": 1.0 + more / RA.sweep, "hit": {}, "orb_cd": 0.0, "done": false, "ang": DOWN - RA.arc, "spin": 0.0}
	g.clear_ring(p.x, p.y, 260.0, 0.3)
	g.shake = 0.15
	_vfx(g, p, "neferp-gather", p.x, p.y, 1.2)
	_sfx(g, "powerup", 0.9)
	if p.up.barque > 0:
		k.barq_t = BARQUE.t * p.mods.bdur
		k.barq_cd = 0.4

## 지금 광선 각도: 왼쪽 아래 → 오른쪽 아래 → 왼쪽 아래 (passes 번 오간다)
func _ra_ang(ra: Dictionary) -> float:
	var u: float = clamp((ra.t - ra.b0) / (ra.b1 - ra.b0), 0.0, 1.0)
	return DOWN - RA.arc * cos(u * TAU * ra.passes)

func _update_ra(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var ra: Dictionary = k.ra
	if ra.is_empty(): return
	var t0: float = ra.t
	ra.t += dt
	var t: float = ra.t
	var eye := Vector2(ra.x, ra.y)
	if t0 < RA.open and t >= RA.open: _sfx(g, "ready", 0.8)
	# 쓸어내는 광선
	if t >= ra.b0 and t < ra.b1:
		ra.ang = _ra_ang(ra)
		var dir := Vector2.from_angle(ra.ang)
		_ray_hit(g, p, eye, dir, RA.len, RA.w, RA.dmg, ra.hit, "ra")
		for b in g.bul:
			if b.dead: continue
			var rb := Vector2(b.x, b.y) - eye
			if rb.dot(dir) > 0.0 and absf(rb.cross(dir)) < RA.w / 2.0 + b.b.r: g.block_bullet(b)
		# 눈에서 태양 구슬
		ra.orb_cd -= dt
		if ra.orb_cd <= 0.0:
			ra.orb_cd += RA.orb_gap
			for i in RA.orb_n:
				var a: float = DOWN + (i - (RA.orb_n - 1) / 2.0) * 0.9 + sin(t * 3.0) * 0.4
				g.add_shot(_orb(g, p, eye.x + cos(a) * 14.0, eye.y + sin(a) * 10.0, a, {"dmg": RA.orb_dmg, "src": "burst", "child": true, "turn": ORB.turn,
					"range": 520.0, "life": 2.6}))
			_sfx(g, "tick", 0.3)
		g.shake = max(g.shake, 0.04)
	# 태양 강림: 여섯 갈래 광선이 돈다
	if t >= ra.b1 and t < ra.d1:
		ra.spin += DESCENT.spin * dt
		for i in DESCENT.n:
			var dir2 := Vector2.from_angle(ra.spin + i * TAU / DESCENT.n)
			_ray_hit(g, p, eye, dir2, RA.len, DESCENT.w, DESCENT.dmg, ra.hit, "d")   # 여섯 갈래가 한 적을 함께 쳐도 tick 에 한 번
			for b in g.bul:
				if b.dead: continue
				var rb2 := Vector2(b.x, b.y) - eye
				if rb2.dot(dir2) > 0.0 and absf(rb2.cross(dir2)) < DESCENT.w / 2.0 + b.b.r: g.block_bullet(b)
	# 눈이 감기며 태양 섬광: 화면의 적 모두, 탄 모두
	if not ra.done and t >= ra.d1:
		ra.done = true
		g.add_fx("neferp-flare", eye.x, eye.y + 30.0, p.fx)
		_vfx(g, p, "neferp-flare", eye.x, eye.y + 30.0, 2.2)
		g.shake = max(g.shake, 0.4)
		if p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash: g.flash = max(g.flash, 0.12)
		_sfx(g, "boom", 0.9)
		_sfx(g, "clear", 0.6)
		g.clear_ring(eye.x, eye.y + 30.0, 520.0, 0.8)
		for e in g.foes:
			if not e.dead and e.y > -4.0: g.hurt(e, RA.fin, p.idx, "burst")
	if t >= ra.end: k.ra = {}

## 광선에 닿은 적: 광선(key)마다 tick 초에 한 번 dmg
func _ray_hit(g, p, o: Vector2, dir: Vector2, L: float, w: float, dmg: float, hit: Dictionary, key: String) -> void:
	for e in g.foes:
		if e.dead: continue
		var rel := Vector2(e.x, e.y) - o
		var along: float = rel.dot(dir)
		if along < -e.r or along > L or absf(rel.cross(dir)) > w / 2.0 + e.r: continue
		var hk: String = key + ":" + str(e.id)
		if g.time - hit.get(hk, -99.0) < RA.tick: continue
		hit[hk] = g.time
		g.hurt(e, dmg, p.idx, "burst")
		if g.shots.size() < 300: _vfx(g, p, "neferp-orb-pop", e.x - dir.x * e.r * 0.6, e.y - dir.y * e.r * 0.6, 1.1)

# ══ 대시: 태양빛으로 흩어졌다가 나타난다
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = false
	# 해시계: 맞았는지는 자기 기체에서 정해 상대에게 알린다
	if p.up.nefer_dial > 0 and p.local and k.dial_on:
		_noon(g, p)
		g.kit_tell(p, ["n"])
	_vfx(g, p, "neferp-scatter", p.dash_from.x, p.dash_from.y)
	if p.up.mirage > 0:
		var m := {"x": p.dash_from.x, "y": p.dash_from.y, "t": MIRAGE.t, "fr": g.player_frame(p)}
		m.decoy = g.add_decoy(m.x, m.y, MIRAGE.t)
		k.mirages.append(m)

func on_kit(g, p, d: Array) -> void:
	if d[0] == "n": _noon(g, p)

## 해시계가 정오에 맞았다
func _noon(g, p) -> void:
	p.kit.dial_t = DIAL.t + p.dash_t
	_vfx(g, p, "neferp-flare", p.dash_from.x, p.dash_from.y - 18.0, 0.4)
	_sfx(g, "ready", 0.6)

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and not p.kit.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.shown: _appear(g, p)

func _appear(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = true
	var at: Vector2 = p.dash_to
	var big: float = SUNRISE.r_k if p.up.sunrise > 0 else 1.0
	var r: float = FLASH.r * big
	_vfx(g, p, "neferp-gather", at.x, at.y, big)
	g.shake = max(g.shake, 0.06)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < r + e.r: g.hurt(e, FLASH.dmg, p.idx, "dash")
	if p.up.sunrise > 0:
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
	if p.up.sunrise >= 2: k.rise_t = SUNRISE.t

# ══ 그리기
## 햇살 광선: 빛결이 흐르는 금빛 기둥 (D.beam). 가는 것은 뿌리 섬광 없이
func _sunbeam(c: CanvasItem, g, a: Vector2, b: Vector2, w: float, k: float, col := GOLD) -> void:
	D.beam(c, g, a, (b - a).angle(), a.distance_to(b), w, col, k, w > 6.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	var hidden: bool = p.dash_t > 0.0 and g.dash_k(p) < 0.5
	# 앙크: 지팡이 끝에 맺혀 번쩍인다 (기체를 따라간다)
	if not k.ankh.is_empty() and not hidden:
		var ah: Dictionary = fxs["neferp-ankh"]
		var o: Vector2 = _ankh_pos(p)
		D.fx_frame(c, ah, int(k.ankh.t * ah.fps), o.x, o.y - 2.0, 0.75)
	# 오벨리스크: 땅에서 솟은 뾰족한 금빛 돌기둥, 꼭대기에 앙크. 사라지기 직전 깜빡인다
	for ob in k.obel:
		if OBEL.t - ob.t < 1.0 and int(g.time * 14.0) % 2 == 0: continue
		var up: float = clamp(ob.t / 0.25, 0.0, 1.0)
		var bx: float = ob.x
		var by: float = ob.y + 12.0
		var h: float = 30.0 * up
		c.draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, by), Vector2(bx - 3, by - h + 4), Vector2(bx, by - h - 1), Vector2(bx + 3, by - h + 4), Vector2(bx + 5, by)]), D.tc(Color(LAPIS, 0.9)))
		c.draw_polyline(PackedVector2Array([Vector2(bx - 5, by), Vector2(bx - 3, by - h + 4), Vector2(bx, by - h - 1), Vector2(bx + 3, by - h + 4), Vector2(bx + 5, by), Vector2(bx - 5, by)]), D.tc(GOLD), 1.0)
		for j in 3: D.dot(c, Rect2(bx - 1, by - 6 - j * 6 * up, 2, 2), TURQ, 0.5 + 0.3 * sin(g.time * 5.0 + j))
		var ah2: Dictionary = fxs["neferp-ankh"]
		D.fx_frame(c, ah2, D.loop_frame(g, ah2, int(ob.x)), bx, by - h - 5.0, 0.5)
	# 해시계: 후광 둘레를 도는 바늘. 정오를 가리키는 동안 고리가 밝아진다
	if p.up.nefer_dial > 0 and not hidden:
		var dc := Vector2(p.x, p.y - 18.0)
		var on: float = 1.0 if k.dial_on else 0.0
		var da: float = UP if k.dial_on else UP + (k.dial / (DIAL.turn - DIAL.win)) * TAU
		D.ring(c, dc, 14.0, PALE if k.dial_on else GOLD, 0.25 + 0.6 * on, 0.0, TAU, 1.0 + on)
		D.streak(c, dc + Vector2.from_angle(da) * 6.0, dc + Vector2.from_angle(da) * (14.0 + 3.0 * on), PALE, 0.7 + 0.3 * on, 1.2)
		if k.dial_t > 0.0: D.ring(c, dc, 10.0, ORANGE, 0.7, UP, UP + TAU * k.dial_t / DIAL.t, 1.5)
	# 앙크 광선: 지팡이 끝에서 뻗어 빠르게 가늘어진다. 광선 위로 작은 태양 마디가 흘러간다
	for bm in k.beams:
		var u: float = bm.t / ANKH.life
		var o2 := Vector2(bm.ox, bm.oy) if bm.fixed else Vector2(p.x + bm.ox, p.y + bm.oy)
		var dir := Vector2.from_angle(bm.ang)
		var grow: float = clamp(bm.t / 0.05, 0.0, 1.0)
		var tip: Vector2 = o2 + dir * bm.len * grow
		var kk: float = 1.0 - u * u
		_sunbeam(c, g, o2, tip, bm.w * (1.0 - 0.5 * u), kk)
		for j in 3:
			var q: float = fmod(u * 1.6 + j / 3.0, 1.0)
			var np: Vector2 = o2 + dir * bm.len * grow * q
			D.ring(c, np, 2.5 + 1.5 * (1.0 - u), TURQ, 0.7 * kk, 0.0, TAU, 1.0)
		D.ring(c, o2, 4.0 + 6.0 * u, PALE, 0.8 * (1.0 - u), 0.0, TAU, 1.2)
	# 작열: 타는 적 머리 위에 일렁이는 불티
	for eid in k.burn:
		var bu: Dictionary = k.burn[eid]
		var e = bu.e
		if e.dead: continue
		for i in 3:
			var q2: float = fmod(g.time * 1.8 + i / 3.0, 1.0)
			var x: float = e.x + sin(i * 2.1 + g.time * 3.0) * e.r * 0.6
			var y: float = e.y - e.r * 0.3 - q2 * (e.r + 6.0)
			D.dot(c, Rect2(roundf(x) - 1, roundf(y) - 1, 2, 2), ORANGE, 0.5 * (1.0 - q2))
			c.draw_rect(Rect2(roundf(x), roundf(y), 1, 1), D.tc(Color(GOLD, 1.0 - q2)))
	# 신기루: 떠난 자리에 일렁이는 반투명 모습, 사라질 때가 다가오면 깜빡이며 하얗게
	for m in k.mirages:
		var sheet: Dictionary = g.A.chars[p.look].sheet
		var src: Rect2 = g.A.char_src(sheet, m.fr)
		var u2: float = 1.0 - m.t / MIRAGE.t
		var wav: float = sin(g.time * 9.0) * 1.2
		var al: float = 0.35 + 0.15 * sin(g.time * 13.0)
		if u2 > 0.7 and int(g.time * 16.0) % 2 == 0: al = 0.7
		c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, m.x + wav, m.y), src, D.tc(Color(1.0, 0.9, 0.6, al)))
		c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, m.x - wav, m.y + 1.0), src, D.tc(Color(1.0, 0.7, 0.3, al * 0.4)))
		D.ring(c, Vector2(m.x, m.y), MIRAGE.r * (0.4 + 0.6 * u2), ORANGE, 0.25 + 0.4 * u2, 0.0, TAU, 1.0)
	# 태양의 배
	if k.barq_t > 0.0:
		var bq: Dictionary = fxs["neferp-barque"]
		for i in p.up.barque:
			var bp: Vector2 = _barque_pos(g, p, i)
			D.fx_frame(c, bq, D.loop_frame(g, bq, i * 7), bp.x, bp.y, 1.0, Color(1, 1, 1, clamp(k.barq_t / 0.5, 0.0, 1.0)))
	# 해돋이 2단계: 등 뒤 후광이 밝게
	if k.rise_t > 0.0:
		var ra2: float = clamp(k.rise_t / 0.3, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y - 18.0), 9.0 + sin(g.time * 14.0), GOLD, 0.6 * ra2, 0.0, TAU, 1.2)
	# 순간이동: 흩어진 빛이 도착점으로 흘러가고, 도착 자리에 섬광 범위가 맺힌다
	if p.dash_t > 0.0 and p.dash_kind == "teleport" and not p.kit.shown:
		var dk: float = clamp(g.dash_k(p) / 0.5, 0.0, 1.0)
		var fr := Vector2(p.dash_from.x, p.dash_from.y)
		var to := Vector2(p.dash_to.x, p.dash_to.y)
		for i in 6:
			var q3: float = clamp(dk * 1.3 - i * 0.06, 0.0, 1.0)
			var mp: Vector2 = fr.lerp(to, q3) + Vector2(sin(i * 2.7 + q3 * 6.0) * 5.0, cos(i * 1.9 + q3 * 5.0) * 5.0) * (1.0 - q3)
			D.dot(c, Rect2(roundf(mp.x) - 1, roundf(mp.y) - 1, 2, 2), GOLD, 0.6)
			c.draw_rect(Rect2(roundf(mp.x), roundf(mp.y), 1, 1), D.tc(PALE))
		var lr: float = FLASH.r * (SUNRISE.r_k if p.up.sunrise > 0 else 1.0)
		D.ring(c, to, lr * (1.0 - 0.5 * dk), GOLD, 0.3 + 0.4 * dk, 0.0, TAU, 1.0)

## 적 아래에 그린다: 라의 눈과 쓸어내는 광선 (보스를 가리지 않게)
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var ra: Dictionary = k.ra
	if ra.is_empty(): return
	var fxs: Dictionary = p.fx
	var t: float = ra.t
	var eye := Vector2(ra.x, ra.y)
	var a: float = clamp(t / 0.3, 0.0, 1.0) * clamp((ra.end - t) / 0.4, 0.0, 1.0)
	# 하늘이 저물녘처럼 붉게 물들고, 위에서 햇살이 내려온다
	c.draw_rect(Rect2(0, 0, C.W, C.H), D.tc(Color(0.25, 0.08, 0.0, 0.28 * a)))
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(C.W, 0), Vector2(C.W, 150), Vector2(0, 150)]),
		PackedColorArray([Color(GOLD, 0.22 * a), Color(GOLD, 0.22 * a), Color(GOLD, 0.0), Color(GOLD, 0.0)]))
	# 광선이 맺히는 동안: 눈동자에서 가는 예고 줄이 왼쪽 아래로
	if t >= RA.open and t < ra.b0:
		var u0: float = (t - RA.open) / RA.aim
		var d0 := Vector2.from_angle(DOWN - RA.arc)
		_sunbeam(c, g, eye, eye + d0 * RA.len * u0, 3.0, 0.8)
	# 쓸어내는 광선: 굵은 햇살 기둥 + 둘레를 도는 빛 마디 + 땅에 닿는 끝의 일렁임
	if t >= ra.b0 and t < ra.b1:
		var dir := Vector2.from_angle(ra.ang)
		var end: Vector2 = eye + dir * RA.len
		var pul: float = 1.0 + 0.12 * sin(g.time * 30.0)
		D.halo(g, eye, ra.ang, RA.len, RA.w * 3.2, ORANGE, 0.35 * a)
		_sunbeam(c, g, eye, end, RA.w * pul, a)
	# 태양 강림: 여섯 갈래 광선
	if t >= ra.b1 and t < ra.d1:
		for i in DESCENT.n:
			var d2 := Vector2.from_angle(ra.spin + i * TAU / DESCENT.n)
			_sunbeam(c, g, eye, eye + d2 * RA.len, DESCENT.w, a, ORANGE if i % 2 else GOLD)
	# 눈: 열림(eye-open) → 떠 있음(eye) → 감김(eye-open 을 거꾸로)
	var eo: Dictionary = fxs["neferp-eye-open"]
	var ey: Dictionary = fxs["neferp-eye"]
	var sc := 1.15
	if t < RA.open: D.fx_frame(c, eo, int(t / RA.open * eo.n), eye.x, eye.y, sc)
	elif t < ra.d1: D.fx_frame(c, ey, D.loop_frame(g, ey), eye.x, eye.y, sc)
	else: D.fx_frame(c, eo, int((1.0 - (t - ra.d1) / RA.close) * eo.n), eye.x, eye.y, sc)
