# 리베타 — 에이스 파일럿 (보스였던 캐릭터). 태엽 공중 도시의 구역 보스. 붉은 증기 복엽기를 타고 난다.
# 키트: 날개 기총(양 날개에서 두 줄, 목표에서 만나며 적을 쫓는다. 거리와 상관없이 같은 피해) / 격추 별(적을 떨어뜨리거나 보스에게 피해를 쌓으면 별 하나,
#       다섯 개가 모이면 '에이스 타임': 바깥 기총 둘이 더해지고 더 자주 쏘고 더 빨리 난다) / 저속 중에는 기총을 멈추고 에이스 타임도 흐르지 않는다 /
#       배럴 롤(돌며 돌진, 거리는 그 순간의 빠르기에 비례. 끝나면 로켓을 한 발 장전하고, 다음 롤이 끝나면 쏜다) /
#       버스트 '편대 폭격'(동료기 넷이 아래에서 날아 올라 폭탄을 떨구며 탄을 지우고, 적장 위에는 직격탄을 떨군다. 에이스 타임이 시작된다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 보스 것(rivetta-*)을 같이 쓴다. 동료기 그림 assets/characters/rivetta-wing.png.
# 별은 호스트가 세어 g.kit_event 로 알린다(격추한 쪽과 보스 피해는 호스트만 안다). 나머지는 양쪽에서 똑같이 돈다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const AS = preload("res://game/core/assets.gd")
const T_WING = preload("res://assets/characters/rivetta-wing.png")   # 위에서 본 동료기 (2배 밀도, 위를 본다)
const UP := -PI / 2.0
const RED := Color("ff5a48")
const FIRE := Color("ffb050")
const GOLD := Color("ffd860")
const PALE := Color("fff0c0")

var id := "rivetta"
var name := "리베타"
var title := "에이스 파일럿"
var asset := "rivetta"         # assets/characters/rivetta-sheet.png. 초상화는 보스 것(assets/bosses/rivetta-portrait-*)
var color := Color("e85a48")
var unlock := true
var unlock_boss := "rivetta"   # 보스 리베타를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "rivetta"       # 혼자 할 때 보스 리베타가 나오지 않는다
var burst_name := "편대 폭격"
# 대화 표정: 보스 초상화는 base·grin·flustered 셋이라 다른 이름을 이어 준다
var face_alias := {"smile": "grin", "laugh": "grin", "smug": "grin", "smirk": "grin", "soft": "grin",
	"surprised": "flustered", "shock": "flustered", "pout": "flustered", "sad": "flustered", "teary": "flustered",
	"serious": "base", "resolute": "base", "angry": "base", "damaged": "flustered"}
var dash := {"kind": "charge"}

# ── 기본 공격: 날개 기총. gap 초마다 양 날개(±dx)에서 예광탄 하나씩. 목표에서 두 줄이 만나게 안쪽으로 조금 튼다(conv 까지). 저속 중에는 쏘지 않는다 (임시값)
const GUN := {"gap": 0.1, "dmg": 2.75, "sp": 540.0, "turn": 4.6, "dx": 17.0, "conv": 0.3, "range": 340.0, "life": 1.6}
# ── 격추 별: need 개면 에이스 타임 t 초. 보스는 피해 boss 마다 별 하나. 에이스 타임 동안 기총 간격 ×gap_k, 바깥 기총(±out_dx) 한 발 피해 out, 이동 속도 ×spd.
#    저속 중에는 시간이 흐르지 않는다 (임시값)
const STAR := {"need": 5, "boss": 150.0, "t": 3.0, "gap_k": 0.8, "out": 2.4, "out_dx": 24.0, "spd": 1.2}
# ── 대시 배럴 롤: 거리 = 기본 거리 × (지금 빠르기 / base), lo~hi 배까지 (임시값)
const ROLL := {"base": 168.0, "lo": 0.5, "hi": 1.8}
# ── 롤 로켓: 롤이 끝나면 한 발 장전, 다음 롤이 끝나면 앞(위)으로 곧게 쏜다(대시 두 번에 한 발. 적을 쫓지 않는다). 맞은 적에게 dmg, 터져 둘레 r 에 boom (대시 자체의 공격. 임시값)
const ROCKET := {"dmg": 40.0, "boom": 30.0, "r": 30.0, "sp": 340.0, "life": 2.6}
# ── 버스트 편대 폭격 (임시값). 동료기 넷(xs: 가운데에서 떨어진 자리, 늦게 오는 만큼 dy)이 sp 로 날아 올라 gap 초마다 폭탄을 떨군다.
#   폭탄은 fall 초 뒤 터진다: 둘레 r 안의 적에게 dmg, 탄을 지운다. 적장 높이를 지날 때 직격탄 hit. 동료기 둘레 clear 안의 탄도 지운다
const SQ := {"xs": [-24.0, 24.0, -66.0, 66.0], "dy": [0.0, 0.0, 34.0, 34.0], "sp": 330.0, "gap": 0.13, "fall": 0.28, "r": 32.0, "dmg": 11.0,
	"hit": 60.0, "clear": 26.0, "sway": 60.0}

# ── 고유 강화 수치 (임시값)
const CROSS := {"n": 3, "k": 0.78}                                          # 교차 사격: 기수 기총이 더해져 세 줄 (한 발 k 배)
const CANNON := {"gap": 0.42, "dmg": 8.5, "sp": 420.0, "r": 20.0, "boom": 5.0}   # 기관포: 큰 포탄, 터짐
const FIREB := {"t": 3.0, "dps": [5.0, 9.0], "r": 28.0, "boom": 14.0}       # 소이탄
const SIX := {"step": [0.01, 0.017], "max": [10, 12]}                     # 꼬리 물기: 같은 적을 이어 맞힐수록
const RIVAL := {"k": [0.02, 0.04]}                                          # 별 자랑: 별 하나마다 기총 피해
const ACE := {"add": 1.0, "clear": 80.0}                                    # 하늘의 에이스
const SALUTE := {"n": [1, 2], "dmg": 11.0, "r": 22.0}                       # 축하 비행: 별을 딸 때마다 로켓
const CARPET := {"dx": 17.0, "k": 0.62, "r": 27.0}                          # 융단 폭격: 폭탄 두 줄
const ESCORT := {"t": 8.0, "dx": 38.0, "gap": 0.17, "dmg": 2.6}             # 호위 편대
const SMOKE := {"t": [2.2, 3.4], "r": 13.0, "slow_t": 0.5, "slow_k": 0.3}   # 연막
const IMMEL := {"n": 12, "dmg": 5.0, "sp": 300.0, "turn": 9.0}              # 임멜만 선회: 로켓이 터지며 쫓는 파편이 둘레로
const WASH := {"t": [0.9, 1.5], "r": 13.0, "per": 6}                        # 프로펠러 후류
const BELT := {"max": 1.2, "k": 1.0, "sp": 2.0}                            # 긴 탄띠(상점): 저속으로 쉰 시간(max 초까지)의 k 배만큼 탄을 재어, 풀면 sp 배로 빨리 쏜다 (임시값)
const STAMP := {"n": [2, 1]}                                                # 격추 도장(상점): 롤 로켓을 n 번 맞힐 때마다 별 하나 (임시값)
const HUNDRED := {"every": 4, "r": 24.0, "dmg": 9.0}                        # 진화 100번째 별

var stats := {"speed": 168.0, "focus_speed": 74.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"봤지? 오늘 격추 기록은 공책 한 장으로 모자라겠어.\"", "lose": "\"……불시착이야, 불시착. 추락이라고 쓰면 화낼 거야.\""}
var info := {
	"world": "태엽 공중 도시의 하늘",
	"intro": "태엽 공중 도시 비행대의 에이스. 격추 기록 99에서 멈춘 채, 100번째 별을 걸 만한 라이벌을 찾는다. 하늘이 찢어지자 저 너머를 날아 보고 싶어, 출격 명령을 기다리지 않고 붉은 복엽기에 올랐다. 시말서는 돌아와서 쓸 생각이다.",
	"trait": "적을 떨어뜨려 별 다섯을 모으면 잠깐 에이스 타임이 온다. 저속으로 숨을 고르면 그 시간을 아껴 둘 수 있다.",
	"skills": [
		["기본 공격", "날개 기총. 양 날개에서 예광탄이 두 줄로 나가 적을 쫓는다. 거리와 상관없이 피해가 같다. 저속 중에는 쏘지 않는다."],
		["고유", "격추 별. 적을 떨어뜨리거나 보스에게 피해를 쌓으면 별 하나. 다섯 개가 모이면 에이스 타임: 3초 동안 바깥 기총 둘이 더해지고, 더 자주 쏘고 더 빨리 난다. 저속 중에는 에이스 타임이 줄지 않는다."],
		["버스트", "편대 폭격. 동료기 넷이 날아 올라 폭탄을 떨구며 탄을 지운다. 가장 강한 적 위에는 직격탄을 떨군다. 에이스 타임이 바로 시작된다."],
		["대시", "배럴 롤. 기체를 돌리며 돌진한다. 빠를수록 멀리, 저속이면 짧게 간다. 끝나면 로켓을 한 발 장전하고, 다음 롤이 끝날 때 앞으로 곧게 쏜다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "crossfire", "branch": "기본 · 변형", "name": "교차 사격", "max": 1, "cat": "atk", "excl": ["autocannon", "rivetta_belt"],
			"desc": func(_lv): return "기수에도 기총을 달아 세 줄로 쏜다(한 발 피해 %d%%)." % roundi(CROSS.k * 100.0)},
		{"id": "autocannon", "branch": "기본 · 변형", "name": "기관포", "max": 1, "cat": "atk", "excl": ["crossfire", "rivetta_belt"],
			"desc": func(_lv): return "예광탄 대신 큰 포탄을 %.2f초마다 두 발씩 쏜다(피해 %.1f). 맞으면 터져 둘레 %d에 피해 %d." % [CANNON.gap, CANNON.dmg, CANNON.r, CANNON.boom]},
		{"id": "tracer", "branch": "기본", "name": "소이탄", "max": 2, "cat": "atk",
			"desc": func(lv): return "기총에 맞은 적이 %d초 동안 불탄다(초당 %d)." % [FIREB.t, FIREB.dps[0]] if lv == 1 \
				else "불이 세진다(초당 %d). 불타던 적이 떨어지면 터진다(반지름 %d, 피해 %d)." % [FIREB.dps[1], FIREB.r, FIREB.boom]},
		{"id": "sixoclock", "branch": "기본", "name": "꼬리 물기", "max": 2, "cat": "atk",
			"desc": func(lv): return "같은 적을 이어서 맞힐수록 기총이 세진다(최대 +%d%%)." % roundi(SIX.step[lv - 1] * SIX.max[lv - 1] * 100.0)},
		{"id": "rivalstar", "branch": "고유", "name": "별 자랑", "max": 2, "cat": "atk",
			"desc": func(lv): return "모아 둔 별 하나마다 기총 피해 +%d%%. 에이스 타임에는 다섯 개로 친다." % roundi(RIVAL.k[lv - 1] * 100.0)},
		{"id": "skyace", "branch": "고유", "name": "하늘의 에이스", "max": 2, "cat": "atk",
			"desc": func(lv): return "에이스 타임이 %d초 길어진다." % ACE.add if lv == 1 \
				else "에이스 타임이 시작될 때 둘레 %d 안의 적 탄을 지운다." % ACE.clear},
		{"id": "salute", "branch": "고유", "name": "축하 비행", "max": 2, "cat": "atk",
			"desc": func(lv): return "별을 딸 때마다 적을 쫓는 로켓 %d발(피해 %d, 터짐)." % [SALUTE.n[lv - 1], SALUTE.dmg]},
		{"id": "carpet", "branch": "버스트 · 변형", "name": "융단 폭격", "max": 1, "cat": "atk", "excl": ["escort"],
			"desc": func(_lv): return "동료기가 폭탄을 두 줄로 떨군다(하나 피해 %d%%). 화면을 거의 다 덮는다." % roundi(CARPET.k * 100.0)},
		{"id": "escort", "branch": "버스트 · 변형", "name": "호위 편대", "max": 1, "cat": "atk", "excl": ["carpet"],
			"desc": func(_lv): return "폭격 뒤 동료기 둘이 %d초 동안 곁에 남아 같이 쏜다." % ESCORT.t},
		{"id": "smoketrail", "branch": "버스트", "name": "연막", "max": 2, "cat": "def",
			"desc": func(lv): return "동료기가 지나간 길에 연막이 %.1f초 남아 탄을 지운다." % SMOKE.t[0] if lv == 1 \
				else "연막이 %.1f초 남고, 연막 속의 적은 %d%% 느려진다." % [SMOKE.t[1], roundi(SMOKE.slow_k * 100.0)]},
		{"id": "immelmann", "branch": "대시 · 변형", "name": "임멜만 선회", "max": 1, "cat": "atk",
			"desc": func(_lv): return "롤 끝에 쏜 로켓이 터지면 적을 쫓는 파편 %d발이 둘레로 퍼진다(한 발 피해 %d)." % [IMMEL.n, IMMEL.dmg]},
		{"id": "propwash", "branch": "대시", "name": "프로펠러 후류", "max": 2, "cat": "def",
			"desc": func(lv): return "배럴 롤이 지나간 길에 바람이 %.1f초 남아 탄을 지운다." % WASH.t[0] if lv == 1 \
				else "바람이 %.1f초 남고, 바람이 지운 탄 %d발마다 별 하나." % [WASH.t[1], WASH.per]},
		# 진화: 소이탄 + 하늘의 에이스를 모두 최대로 모으면 나온다
		{"id": "evo_rivetta", "branch": "진화", "name": "100번째 별", "max": 1, "cat": "atk", "evo": ["tracer", "skyace"],
			"desc": func(_lv): return "에이스 타임 동안 기총 %d발마다 하나가 별이 되어 터진다(반지름 %d, 피해 %d)." % [HUNDRED.every, HUNDRED.r, HUNDRED.dmg]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "rivetta_belt", "branch": "기본 · 변형", "name": "긴 탄띠", "max": 1, "cat": "atk", "excl": ["crossfire", "autocannon"],
			"desc": func(_lv): return "저속으로 쉰 만큼(최대 %.1f초) 탄을 재어 둔다. 저속을 풀면 재어 둔 탄을 %d배로 빨리 쏟아 낸다." % [BELT.max * BELT.k, roundi(BELT.sp)]},
		{"id": "rivetta_stamp", "branch": "고유", "name": "격추 도장", "max": 2, "cat": "atk",
			"desc": func(lv): return ("롤 로켓을 %d번 맞힐 때마다 별 하나. 에이스 타임에는 세지 않는다." % STAMP.n[0]) if lv == 1 \
				else "롤 로켓을 맞힐 때마다 별 하나."},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.0, "n": 0, "stars": 0, "ace": 0.0, "bossd": 0.0, "bossl": -1.0, "burn": {}, "six": {"id": -1, "n": 0}, "sq": [], "bombs": [], "smoke": [],
		"wash": [], "washn": 0, "esc": 0.0, "esc_cd": 0.0, "roll": [], "gk": 0.0, "pop": 0.0, "muz": 0.0, "hold": false, "rocket": false, "belt": 0.0, "stamp": 0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_tracer = func(c, s):
		var sh: Dictionary = fxs["rivetta-tracer-gold" if s.get("gold", false) else "rivetta-tracer"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, int(s.y)), s.ang, s.x, s.y, Color.WHITE, 0.8)
	k.draw_shell = func(c, s):
		var sh: Dictionary = fxs["rivetta-tracer-gold" if s.get("gold", false) else "rivetta-tracer-red"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, int(s.y)), s.ang, s.x, s.y, Color.WHITE, 1.5)
	k.draw_star = func(c, s):
		var sh: Dictionary = fxs["rivetta-star"]
		D.fx_frame(c, sh, int(sh.n * 0.55), s.x, s.y, 0.34)
		D.streak(c, Vector2(s.x, s.y) - Vector2.from_angle(s.ang) * 14.0, Vector2(s.x, s.y), GOLD, 0.7, 2.0)
	k.draw_rocket = func(c, s):
		var h := Vector2(s.x, s.y)
		var dir := Vector2.from_angle(s.ang)
		var nr := dir.orthogonal()
		D.streak(c, h - dir * 12.0, h - dir * 2.0, FIRE, 0.9, 2.4)
		c.draw_colored_polygon(PackedVector2Array([h + dir * 5.0, h + nr * 1.8, h - dir * 4.0 + nr * 1.8, h - dir * 4.0 - nr * 1.8, h - nr * 1.8]), Color("d84038"))
		c.draw_line(h + dir * 1.0 + nr * 1.8, h + dir * 1.0 - nr * 1.8, PALE, 1.0)
	k.draw_big_rocket = func(c, s): _draw_rocket(c, Vector2(s.x, s.y), s.ang, 1.0)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps * s.get("fr_k", 1.0))
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.hit = func(s, e): _gun_hit(g, p, s, e)
	k.rocket_hit = func(s, _e): _boom(g, p, s.x, s.y, SALUTE.r, SALUTE.dmg * 0.5, "sub", 0.55)
	k.big_hit = func(s, e):
		_boom(g, p, s.x, s.y, ROCKET.r, ROCKET.boom, "dash", 1.0)
		g.shake = maxf(g.shake, 0.1)
		# 격추 도장: 로켓을 맞히면 별 (별은 호스트가 센다)
		if g.auth and p.up.rivetta_stamp > 0 and k.ace <= 0.0:
			k.stamp += 1
			if k.stamp >= STAMP.n[mini(p.up.rivetta_stamp, 2) - 1]:
				k.stamp = 0
				_add_star(g, p, s.x, s.y)
		if p.up.immelmann > 0:
			# 파편: 맞은 적의 둘레에서 바깥으로 퍼졌다가 휘어 돌아와 꽂힌다
			for i in IMMEL.n:
				var a: float = i * TAU / IMMEL.n
				var q: Vector2 = Vector2(e.x, e.y) + Vector2.from_angle(a) * (e.r + 6.0)
				_fire(g, p, q.x, q.y, null, {"base": IMMEL.dmg, "src": "dash", "ang": a, "sp": IMMEL.sp, "turn": IMMEL.turn, "gold": true, "plain": true})
	g.on("kill", func(e, owner):
		# 불타던 적이 떨어지면 터진다 (모습은 양쪽, 피해는 호스트)
		if p.up.tracer >= 2 and k.burn.has(e.id): _boom(g, p, e.x, e.y, FIREB.r, FIREB.boom, "main", 0.75)
		k.burn.erase(e.id)
		if g.auth and owner == p.idx and e.move != "hold": _add_star(g, p, e.x, e.y))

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

## 터짐: 둘레 r 안의 적에게 dmg
func _boom(g, p, x: float, y: float, r: float, dmg: float, src: String, sc := 1.0) -> void:
	_vfx(g, p, "rivetta-boom", x, y, 0.0, sc, Color.WHITE, 1.35)
	_sfx(g, "pop", 0.07, 0.55)
	var q := Vector2(x, y)
	for e in g.foes:
		if not e.dead and q.distance_to(Vector2(e.x, e.y)) < r + e.r: g.hurt(e, dmg, p.idx, src)

# ══ 고유: 격추 별
## 별 하나 (호스트에서만 부른다). 게스트에는 사건으로 알린다
func _add_star(g, p, x: float, y: float) -> void:
	var k: Dictionary = p.kit
	if k.ace > 0.0: return
	_star_show(g, p, x, y, k.stars + 1)
	g.kit_event(p, ["star", x, y, k.stars])

func on_kit(g, p, d: Array) -> void:
	if d[0] == "star": _star_show(g, p, d[1], d[2], d[3])

func _star_show(g, p, x: float, y: float, n: int) -> void:
	var k: Dictionary = p.kit
	k.stars = n
	k.pop = 0.4
	_vfx(g, p, "rivetta-star", x, y, 0.0, 0.5, Color.WHITE, 1.4)
	_sfx(g, "select", 0.06, 0.6)
	if p.up.salute > 0:
		for i in SALUTE.n[p.up.salute - 1]:
			var sd: float = 1.0 if (i + n) % 2 == 0 else -1.0
			g.add_shot({"x": p.x + sd * 12.0, "y": p.y + 2.0, "ang": UP + sd * 0.7, "sp": 330.0, "dmg": SALUTE.dmg * 0.5, "r": 5.0, "turn": 6.5, "range": 400.0,
				"life": 2.4, "owner": p.idx, "src": "sub", "draw": k.draw_rocket, "on_hit": k.rocket_hit})
	if n >= STAR.need: _ace(g, p, 1.0)

func _ace(g, p, mul: float) -> void:
	var k: Dictionary = p.kit
	k.stars = STAR.need
	k.ace_max = (STAR.t + (ACE.add if p.up.skyace > 0 else 0.0)) * mul
	k.ace = k.ace_max
	_sfx(g, "powerup", 0.1, 0.8)
	_vfx(g, p, "rivetta-star", p.x, p.y - 26.0, 0.0, 0.9, Color.WHITE, 1.2)
	if p.up.skyace >= 2:
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < ACE.clear + b.b.r: g.block_bullet(b)

# ══ 기본 공격: 날개 기총
## o.plain: 파편처럼 기총이 아닌 것 (진화의 별로 바뀌지 않는다)
func _fire(g, p, x: float, y: float, tgt, o := {}) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	var a: float = UP
	# 두 줄이 목표에서 만나게 안쪽으로 튼다. 목표가 옆이나 뒤면 위로 쏘고 쫓게 둔다
	if tgt: a = UP + clampf(angle_difference(UP, atan2(tgt.y - y, tgt.x - x)), -GUN.conv, GUN.conv)
	var ace: bool = k.ace > 0.0
	var s := {"x": x, "y": y, "ang": a, "sp": GUN.sp, "dmg": GUN.dmg, "base": GUN.dmg, "r": 3.5, "turn": GUN.turn, "range": GUN.range,
		"life": GUN.life, "owner": p.idx, "src": "main", "gold": ace, "draw": k.draw_tracer, "on_hit": k.hit}
	s.merge(o, true)
	if ace and not s.has("plain") and p.up.get("evo_rivetta", 0) > 0 and k.n % HUNDRED.every == 0:
		s.hundred = true
		s.draw = k.draw_star
	g.add_shot(s)

func _gun_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	var m := 1.0
	if p.up.rivalstar > 0: m *= 1.0 + RIVAL.k[p.up.rivalstar - 1] * k.stars
	if p.up.sixoclock > 0:
		var lv: int = p.up.sixoclock - 1
		if k.six.id != e.id: k.six = {"id": e.id, "n": 0}
		m *= 1.0 + SIX.step[lv] * k.six.n
		k.six.n = mini(k.six.n + 1, SIX.max[lv])
	s.dmg = s.base * m
	if p.up.tracer > 0: k.burn[e.id] = {"t": FIREB.t, "e": e}
	if s.get("shell", false): _boom(g, p, s.x, s.y, CANNON.r, CANNON.boom, "main", 0.5)
	elif s.get("hundred", false): _boom(g, p, s.x, s.y, HUNDRED.r, HUNDRED.dmg, "main", 0.65)
	elif k.n % 3 == 0: _vfx(g, p, "rivetta-puff", s.x, s.y, 0.0, 0.5, Color(1.0, 0.85, 0.6, 0.8), 2.0)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.pop = maxf(0.0, k.pop - dt)
	k.muz = maxf(0.0, k.muz - dt)
	# 저속(집중) 중인지: 대시하는 동안에는 focus_in 이 꺼지므로 대시 전의 상태를 이어 간다
	if p.dash_t <= 0.0: k.hold = p.focus_in
	# ── 에이스 타임: 끝나면 별을 비우고 다시 모은다. 저속 중에는 흐르지 않는다
	if k.ace > 0.0 and not k.hold:
		k.ace -= dt
		if k.ace <= 0.0: k.stars = 0
	p.kit_sp = STAR.spd if k.ace > 0.0 else 1.0
	# 보스에게 준 피해가 쌓이면 별 (호스트만 센다. 에이스 타임에는 쌓지 않는다)
	if g.auth:
		var now: float = p.st.dmg_b
		if k.bossl >= 0.0 and k.ace <= 0.0:
			k.bossd += now - k.bossl
			if k.bossd >= STAR.boss:
				k.bossd -= STAR.boss
				var bx = g.boss
				if bx: _add_star(g, p, bx.x, bx.y + bx.r * 0.5)
		k.bossl = now
	# ── 날개 기총
	var ace: bool = k.ace > 0.0
	var cannon: bool = p.up.autocannon > 0
	var gap: float = (CANNON.gap if cannon else GUN.gap) * p.mods.rate * (STAR.gap_k if ace else 1.0)
	k.cd -= dt
	# 긴 탄띠: 쉬는 동안 재어 두고, 풀면 그만큼 빨리 쏜다 (빨리 쏘는 몫만 탄띠에서 나간다)
	if p.up.rivetta_belt > 0 and k.hold and p.dash_t <= 0.0: k.belt = minf(BELT.max * BELT.k, k.belt + dt * BELT.k)
	if not p.firing or k.hold: k.cd = maxf(k.cd, 0.0)
	elif k.cd <= 0.0:
		if k.belt > 0.0:
			gap /= BELT.sp
			k.belt = maxf(0.0, k.belt - gap * (BELT.sp - 1.0))
		k.cd += gap
		k.muz = 0.05
		var dx: float = GUN.dx
		var tgt = g.nearest(p.x, p.y, GUN.range)
		for sd in [-1.0, 1.0]:
			if cannon: _fire(g, p, p.x + sd * dx * 0.8, p.y - 8.0, tgt, {"base": CANNON.dmg, "sp": CANNON.sp, "r": 5.0, "shell": true, "draw": k.draw_shell})
			else: _fire(g, p, p.x + sd * dx, p.y - 8.0, tgt, {"base": GUN.dmg * (CROSS.k if p.up.crossfire > 0 else 1.0)})
			if ace: _fire(g, p, p.x + sd * STAR.out_dx, p.y - 2.0, tgt, {"base": STAR.out * (CANNON.gap / GUN.gap * 0.8 if cannon else 1.0), "src": "sub"})
		if p.up.crossfire > 0: _fire(g, p, p.x, p.y - 16.0, tgt, {"base": GUN.dmg * CROSS.k})
	# ── 소이탄
	for eid in k.burn.keys():
		if not k.burn.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var b: Dictionary = k.burn[eid]
		b.t -= dt
		if b.e.dead or b.t <= 0.0:
			k.burn.erase(eid)
			continue
		g.hurt(b.e, FIREB.dps[clampi(p.up.tracer, 1, 2) - 1] * dt, p.idx, "main")
	_update_squad(g, p, dt)
	_update_escort(g, p, dt)
	_update_wash(g, p, dt)
	for r in k.roll: r.t += dt
	k.roll = k.roll.filter(func(r): return r.t < 0.35)

# ══ 버스트: 편대 폭격
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var tgt = _strongest(g)
	var cx: float = clampf(tgt.x if tgt else p.x, 70.0, C.W - 70.0)
	k.sq = []
	for i in SQ.xs.size():
		k.sq.append({"x": cx + SQ.xs[i], "y": C.H + 26.0 + SQ.dy[i], "cd": 0.04 * i, "hit": false, "tid": tgt.id if tgt else -1, "off": SQ.xs[i] * 0.35, "bank": 0.0, "i": i})
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = maxf(g.shake, 0.15)
	_sfx(g, "dash", 0.05, 1.0)
	_ace(g, p, p.mods.bdur)
	if p.up.escort > 0: k.esc = ESCORT.t * p.mods.bdur + 1.0

func _foe_by(g, eid: int):
	for e in g.foes:
		if e.id == eid and not e.dead: return e
	return null

func _update_squad(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for w in k.sq:
		var y0: float = w.y
		w.y -= SQ.sp * dt
		# 가운데 둘은 적장 쪽으로 조금씩 옮겨 간다
		var tgt = _foe_by(g, w.tid) if w.tid >= 0 else null
		w.bank = 0.0
		if tgt and w.i < 2:
			var dx: float = clampf(tgt.x + w.off - w.x, -SQ.sway * dt, SQ.sway * dt)
			w.x += dx
			w.bank = dx / maxf(dt, 0.001) / SQ.sway * 0.3
		# 직격탄: 적장 높이를 지나는 순간
		if tgt and not w.hit and y0 >= tgt.y and w.y < tgt.y:
			w.hit = true
			k.bombs.append({"x": tgt.x + w.off * 0.8, "y": tgt.y, "t": 0.0, "fall": 0.16 + 0.07 * w.i, "tid": w.tid})
		w.cd -= dt
		if w.cd <= 0.0 and w.y < C.H - 10.0 and w.y > 16.0:
			w.cd += SQ.gap
			if p.up.carpet > 0:
				for sd in [-1.0, 1.0]: k.bombs.append({"x": w.x + sd * CARPET.dx, "y": w.y + 10.0, "t": 0.0, "fall": SQ.fall, "tid": -1})
			else: k.bombs.append({"x": w.x, "y": w.y + 10.0, "t": 0.0, "fall": SQ.fall, "tid": -1})
			if p.up.smoketrail > 0: k.smoke.append({"x": w.x, "y": w.y + 14.0, "t": SMOKE.t[p.up.smoketrail - 1] * p.mods.bdur, "s": w.i * 3 + int(w.y)})
			_vfx(g, p, "rivetta-puff", w.x, w.y + 14.0, 0.0, 0.9, Color(1, 1, 1, 0.6))
		for b in g.bul:
			if not b.dead and Vector2(b.x - w.x, b.y - w.y).length() < SQ.clear + b.b.r: g.block_bullet(b)
	k.sq = k.sq.filter(func(w): return w.y > -30.0)
	# 폭탄
	for bo in k.bombs:
		bo.t += dt
		if bo.t < bo.fall or bo.get("done", false): continue
		bo.done = true
		if bo.tid >= 0:
			var e = _foe_by(g, bo.tid)
			_vfx(g, p, "rivetta-boom", bo.x, bo.y, 0.0, 1.3)
			_vfx(g, p, "rivetta-star", bo.x, bo.y, 0.0, 0.7, Color.WHITE, 1.3)
			g.shake = maxf(g.shake, 0.25)
			_sfx(g, "boom", 0.08, 0.7)
			if e: g.hurt(e, SQ.hit, p.idx, "burst")
			continue
		var cr: bool = p.up.carpet > 0
		var r: float = CARPET.r if cr else SQ.r
		_boom(g, p, bo.x, bo.y, r, SQ.dmg * (CARPET.k if cr else 1.0), "burst", r / 34.0)
		for b in g.bul:
			if not b.dead and Vector2(b.x - bo.x, b.y - bo.y).length() < r + b.b.r: g.block_bullet(b)
	k.bombs = k.bombs.filter(func(bo): return not bo.get("done", false))
	# 연막
	for s in k.smoke:
		s.t -= dt
		var q := Vector2(s.x, s.y)
		for b in g.bul:
			if not b.dead and q.distance_to(Vector2(b.x, b.y)) < SMOKE.r + b.b.r: g.block_bullet(b)
		if p.up.smoketrail >= 2:
			for e in g.foes:
				if not e.dead and e.slow_t < 0.15 and q.distance_to(Vector2(e.x, e.y)) < SMOKE.r + e.r: g.slow(e, SMOKE.slow_t, SMOKE.slow_k)
	k.smoke = k.smoke.filter(func(s): return s.t > 0.0)

## 호위 편대: 폭격이 끝나면 동료기 둘이 양옆에 남아 같이 쏜다
func _update_escort(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.esc <= 0.0: return
	k.esc -= dt
	if k.esc > ESCORT.t * p.mods.bdur or k.esc < 0.4: return
	k.esc_cd -= dt
	if not p.firing: k.esc_cd = maxf(k.esc_cd, 0.0)
	elif k.esc_cd <= 0.0:
		k.esc_cd += ESCORT.gap
		var tgt = g.nearest(p.x, p.y, GUN.range)
		for sd in [-1.0, 1.0]: _fire(g, p, p.x + sd * ESCORT.dx, p.y + 2.0, tgt, {"base": ESCORT.dmg, "src": "burst"})

# ══ 대시: 배럴 롤
## 도착점: 그 순간의 빠르기에 비례한 거리 (저속이면 짧게, 에이스 타임이나 가속 구역에서는 멀리)
func dash_target(_g, p, to: Vector2) -> Vector2:
	if to == p.dash_from: return to
	var sp: float = (p.def.stats.focus_speed if p.kit.hold else p.def.stats.speed) * p.zone_sp * p.kit_sp * p.mods.spd * p.cm.slow
	return p.dash_from + (to - p.dash_from).normalized() * C.DASH.dist * clampf(sp / ROLL.base, ROLL.lo, ROLL.hi)

func on_dash(g, p) -> void:
	p.kit.gk = 0.0
	_vfx(g, p, "rivetta-puff", p.x, p.y + 14.0, 0.0, 1.3, Color(1, 1, 1, 0.8))

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	if kk - k.gk >= 0.12 or kk >= 1.0:
		k.gk = kk
		var pos: Vector2 = g.dash_at(p, kk)
		k.roll.append({"x": pos.x, "y": pos.y, "t": 0.0, "k": kk, "fr": g.player_frame(p)})

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	# 로켓: 비어 있으면 장전, 장전돼 있으면 쏜다
	if k.rocket:
		g.add_shot({"x": p.x, "y": p.y - 14.0, "ang": UP, "sp": ROCKET.sp, "dmg": ROCKET.dmg, "r": 7.0,
			"life": ROCKET.life, "owner": p.idx, "src": "dash", "draw": k.draw_big_rocket, "on_hit": k.big_hit})
		_vfx(g, p, "rivetta-puff", p.x, p.y - 6.0, 0.0, 0.9, Color(1, 1, 1, 0.8))
		_sfx(g, "dash", 0.05, 0.6)
	else: _sfx(g, "tick", 0.05, 0.8)
	k.rocket = not k.rocket
	if p.up.propwash > 0: k.wash.append({"a": p.dash_from, "b": p.dash_to, "t": WASH.t[p.up.propwash - 1], "m": WASH.t[p.up.propwash - 1]})

func _update_wash(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for w in k.wash:
		w.t -= dt
		for b in g.bul:
			if b.dead: continue
			var q := Vector2(b.x, b.y)
			if Geometry2D.get_closest_point_to_segment(q, w.a, w.b).distance_to(q) > WASH.r + b.b.r: continue
			g.block_bullet(b)
			if not g.auth or p.up.propwash < 2: continue
			k.washn += 1
			if k.washn >= WASH.per:
				k.washn = 0
				_add_star(g, p, q.x, q.y)
	k.wash = k.wash.filter(func(w): return w.t > 0.0)

# ══ 그리기
func _plane(c: CanvasItem, x: float, y: float, ang := 0.0, sc := 1.0, a := 1.0) -> void:
	var sz: Vector2 = T_WING.get_size() * 0.5 * sc
	c.draw_set_transform(Vector2(x, y) + D.off, ang, Vector2.ONE)
	c.draw_texture_rect(T_WING, Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 적 아래: 연막, 후류, 폭탄 그림자
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for s in k.smoke:
		var a: float = clampf(s.t / 0.6, 0.0, 1.0)
		for j in 3:
			var q := Vector2(s.x, s.y) + Vector2.from_angle(s.s + j * 2.1 + g.time * 0.4) * 5.0
			c.draw_circle(q, 9.0, Color(0.86, 0.84, 0.82, 0.13 * a))
	for w in k.wash:
		var u: float = clampf(w.t / w.m, 0.0, 1.0)
		var dir: Vector2 = (w.b - w.a).normalized()
		var n: Vector2 = dir.orthogonal()
		var len: float = w.a.distance_to(w.b)
		# 꼬여 도는 바람 두 가닥
		for sd in [0.0, PI]:
			var pts := PackedVector2Array()
			for i in 17:
				var v: float = float(i) / 16.0
				pts.append(w.a + dir * len * v + n * sin(v * TAU * 1.5 + sd - g.time * 14.0) * WASH.r * 0.8)
			c.draw_polyline(pts, Color(1, 1, 1, 0.45 * u), 1.0, true)
	for bo in k.bombs:
		var u2: float = clampf(bo.t / bo.fall, 0.0, 1.0)
		if bo.tid < 0: D.ring(c, Vector2(bo.x, bo.y), 4.0 + 6.0 * u2, FIRE, 0.25 + 0.35 * u2, 0.0, TAU, 1.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	_draw_roll(c, g, p)
	# 장전된 로켓: 기수 앞에 머리를 내민다
	if k.rocket and p.dash_t <= 0.0: _draw_rocket(c, Vector2(p.x, p.y - 23.0), UP, 0.0)
	# 불타는 적
	for eid in k.burn:
		var e = k.burn[eid].e
		if e.dead: continue
		for j in 3:
			var ph: float = fposmod(g.time * 2.2 + j * 0.33 + eid * 0.17, 1.0)
			var fq := Vector2(e.x + sin(j * 2.3 + g.time * 5.0) * e.r * 0.6, e.y + e.r * 0.3 - ph * 12.0)
			D.dot(c, Rect2(fq.x - 1.0, fq.y - 1.0, 2.0 * (1.0 - ph) + 0.5, 2.0 * (1.0 - ph) + 0.5), FIRE.lerp(RED, ph), 0.5 * (1.0 - ph))
	# 떨어지는 폭탄
	for bo in k.bombs:
		var u: float = clampf(bo.t / bo.fall, 0.0, 1.0)
		var bs: float = (5.5 if bo.tid >= 0 else 3.6) * (1.25 - 0.6 * u)
		c.draw_circle(Vector2(bo.x, bo.y - 6.0 * (1.0 - u)), bs, Color("2a2024"))
		c.draw_circle(Vector2(bo.x - bs * 0.3, bo.y - 6.0 * (1.0 - u) - bs * 0.3), bs * 0.4, Color("d8a860"))
	# 동료기
	for w in k.sq:
		_plane(c, w.x, w.y, w.bank, 1.3)
		var tail := Vector2(w.x, w.y + 14.0)
		D.streak(c, tail + Vector2(0, 16.0), tail, FIRE, 0.6, 2.0)
	if k.esc > 0.0:
		var em: float = ESCORT.t * p.mods.bdur
		var inn: float = clampf((em + 0.6 - k.esc) / 0.6, 0.0, 1.0)
		var outv: float = clampf((0.6 - k.esc) / 0.6, 0.0, 1.0)
		if inn > 0.0:
			for sd in [-1.0, 1.0]:
				_plane(c, p.x + sd * ESCORT.dx, p.y + 6.0 + (1.0 - inn) * 120.0 - outv * outv * 420.0 + sin(g.time * 3.0 + sd) * 1.5, 0.0, 1.0)
	# 총구 불꽃
	if k.muz > 0.0:
		var dx: float = GUN.dx
		for sd in [-1.0, 1.0]:
			var ms: Dictionary = g.A.fx["rivetta-muzzle"]
			D.fx_rot(c, ms, int((0.05 - k.muz) * 40.0), UP, p.x + sd * dx, p.y - 7.0, Color.WHITE, 0.6)
	_draw_stars(c, g, p)
	# 긴 탄띠: 재어 둔 만큼 기체 왼쪽에 놋쇠 탄이 늘어선다
	for i in ceili(k.belt / (BELT.max * BELT.k) * 8.0): c.draw_rect(Rect2(p.x - 25.0 + i % 2, p.y + 9.0 - i * 2.5, 3.0, 1.5), GOLD)

## 롤 로켓: 붉은 몸통, 흰 띠, 놋쇠 날개. fire 가 0 이면 장전된 모습(불꽃 없음)
func _draw_rocket(c: CanvasItem, h: Vector2, ang: float, fire: float) -> void:
	var dir := Vector2.from_angle(ang)
	var nr := dir.orthogonal()
	if fire > 0.0:
		D.streak(c, h - dir * 24.0, h - dir * 6.0, FIRE, 0.9 * fire, 4.0)
		D.streak(c, h - dir * 15.0, h - dir * 6.0, PALE, fire, 2.0)
	for sd in [-1.0, 1.0]: c.draw_colored_polygon(PackedVector2Array([h - dir * 3.0 + nr * 2.5 * sd, h - dir * 8.0 + nr * 5.5 * sd, h - dir * 7.0 + nr * 2.0 * sd]), Color("c8903c"))
	c.draw_colored_polygon(PackedVector2Array([h + dir * 9.0, h + dir * 4.0 + nr * 3.0, h - dir * 7.0 + nr * 3.0, h - dir * 7.0 - nr * 3.0, h + dir * 4.0 - nr * 3.0]), Color("d84038"))
	c.draw_line(h + dir * 2.5 + nr * 3.0, h + dir * 2.5 - nr * 3.0, PALE, 1.5)

## 모은 별: 기체 아래 작은 별 다섯 (에이스 타임에는 금빛 고리가 남은 시간을 보인다)
func _draw_stars(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var ace: bool = k.ace > 0.0
	if ace:
		var u: float = clampf(k.ace / k.ace_max, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y), 27.0, GOLD, 0.45 + 0.15 * sin(g.time * 16.0), UP, UP + TAU * u, 1.2)
	for i in STAR.need:
		var a: float = PI / 2.0 + (2.0 - i) * 0.3
		var q := Vector2(p.x, p.y) + Vector2(cos(a), sin(a)) * 27.0
		var on: bool = i < k.stars
		var r: float = 2.6 + (1.6 * k.pop / 0.4 if on and i == k.stars - 1 else 0.0)
		var pts := PackedVector2Array()
		for j in 10: pts.append(q + Vector2.from_angle(UP + j * PI / 5.0) * (r if j % 2 == 0 else r * 0.45))
		c.draw_colored_polygon(pts, GOLD if on else Color(0.35, 0.28, 0.3, 0.55))
		if on: D.dot(c, Rect2(q.x - 0.5, q.y - 0.5, 1, 1), Color.WHITE, 0.45)

## 배럴 롤 잔상: 돌아가는 기체(가로로 접혔다 펴진다)와 날개 끝이 그리는 나선
static var _white := {}
func _draw_roll(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if k.roll.is_empty(): return
	var sheet: Dictionary = g.A.chars[p.look].sheet
	if sheet.tex == null: return
	if not _white.has(sheet.tex): _white[sheet.tex] = AS.whiten(sheet.tex)
	var wt: Texture2D = _white[sheet.tex]
	for r in k.roll:
		var u: float = r.t / 0.35
		var cs: float = cos(r.k * TAU)
		var src: Rect2 = g.A.char_src(sheet, r.fr)
		var dst: Rect2 = g.A.char_dst(sheet, r.x, r.y)
		var w: float = dst.size.x * maxf(0.12, absf(cs))
		dst = Rect2(r.x - w / 2.0, dst.position.y, w, dst.size.y)
		c.draw_texture_rect_region(wt, dst, src, Color(1.0, 0.55, 0.4, 0.4 * (1.0 - u)))
		D.glow.append([wt, src, dst, Transform2D(0.0, D.off), Color(0.4 * (1.0 - u), 0.16 * (1.0 - u), 0.1 * (1.0 - u))])
	# 날개 끝이 그리는 나선: 처음 자리에서 지금 자리까지 고르게 잇는다
	var a0 := Vector2(k.roll[0].x, k.roll[0].y)
	var a1 := Vector2(k.roll[-1].x, k.roll[-1].y)
	var k1: float = k.roll[-1].k
	var fade: float = 1.0 - k.roll[-1].t / 0.35
	if a0.distance_to(a1) < 2.0: return
	for sd in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 25:
			var v: float = i / 24.0
			var ph: float = v * k1 * TAU
			pts.append(a0.lerp(a1, v) + Vector2(cos(ph) * 21.0 * sd, sin(ph) * 7.0 * sd))
			cols.append(Color(1, 1, 1, 0.75 * v * fade))
		c.draw_polyline_colors(pts, cols, 1.2, true)
