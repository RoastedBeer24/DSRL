# 홍란 — 달밤 장터의 도깨비 상인 (보스였던 캐릭터, GDD 3.8 · 3.6). 도깨비 달밤 장터의 원래 보스. 내기를 좋아하는 능글맞은 장사꾼.
# 키트: 쫓아가는 엽전(양손으로 번갈아 튕겨 던진다) / 보조 "나와라": 방망이로 도깨비불을 불러내 곁에 띄운다(스스로 노려 불덩이를 쏘는 상시 포탑) /
#       도약(뛰어올라 방망이로 '뚝딱' 내려찍는다) / 버스트 '둔갑'(둔갑 물결이 화면을 쓸며 적 탄을 엽전으로 바꿔 거두고,
#       거둔 엽전은 적에게 되던지며, 판돈을 모은 큰 엽전을 가장 센 적에게 내리꽂는다. 거둔 만큼 이득).
# 보스 때의 기술을 살렸다: 엽전 탄 → 기본, 나와라 뚝딱·도깨비불 → 보조, 둔갑 장터 → 버스트, 판돈 몰빵·홀짝 내기·엽전 꿰미 → 강화.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/hongranp-*.js → assets/fx/, 색 변형 variants-hongranp.json.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고(판정 없는 탄 · draw_back · draw_under), 피해는 g.hurt 가 호스트에서만 준다.
# 내기(복전)는 무작위가 아니라 던진 엽전 수로 정해 양쪽 화면이 같다 (게임 로직 무작위 g.rng 를 건드리지 않는다).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const GOLD := Color("ffd24a")
const PALEG := Color("fff0a8")
const RED := Color("ff4a3e")
const FIRE := Color("3ac8ff")      # 도깨비불 본색
const FIREP := Color("a8fff4")     # 도깨비불 밝은 색
const NIGHT := Color("2a1450")

var id := "hongran"
var name := "홍란"
var title := "달밤 장터의 도깨비 상인"
var asset := "hongran"         # assets/characters/hongran-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/hongran-portrait-*)
var color := Color("ff5a4a")
var unlock := true
var unlock_boss := "hongran"   # 보스 홍란을 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "hongran"       # 혼자 할 때 보스 홍란이 나오지 않는다 (장터에는 다른 구역 보스가 나온다)
# 대화 표정: 보스 초상화는 base·laugh·pout 셋뿐이라 대본의 다른 표정을 이어 준다 (능글맞게 웃는 얼굴이 많다)
var face_alias := {"smile": "laugh", "grin": "laugh", "smug": "laugh", "smirk": "laugh", "soft": "laugh", "sad": "pout", "cry": "pout",
	"teary": "pout", "flustered": "pout", "shock": "pout", "damaged": "pout", "angry": "pout", "serious": "base", "resolute": "base", "surprised": "base"}
# 대시: 뛰어올라 방망이로 내려찍는 도약 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "leap"}

# ── 기본 공격: 엽전. gap 초마다 n 닢을 번갈아 양손에서 튕겨 던진다. wait 초 뒤부터 turn 으로 적을 쫓는다 (임시값)
const COIN := {"gap": 0.22, "n": 2, "dmg": 4.5, "sp": 300.0, "turn": 6.5, "wait": 0.07, "range": 330.0, "spread": 0.42, "focus": 0.1, "life": 2.2}
# ── 보조 "나와라": every 초마다(곁의 도깨비불이 max 보다 적으면) 방망이로 도깨비불을 불러낸다. 도깨비불은 life 초 곁에 떠서
#    gap 초마다 가까운 적(range 안)에게 불덩이를 쏜다. 불덩이 피해는 날아간 시간에 따라 near → far (flat 초까지 near, slow 초에 far) (임시값)
const FIRE_K := {"every": 2.0, "life": 6.4, "max": 3, "gap": 0.6, "sp": 250.0, "turn": 2.6, "range": 320.0, "near": 8.0, "far": 5.2,
	"flat": 0.2, "slow": 0.9, "follow": 4.0, "first": 0.3}
const SLOTS := [Vector2(-22, -14), Vector2(22, -14), Vector2(0, -34), Vector2(-40, 2), Vector2(40, 2)]
# ── 대시: 내려앉으며 방망이로 '뚝딱'. 반지름 r 안 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const SLAM := {"r": 30.0, "dmg": 30.0}
# ── 버스트 둔갑 (임시값)
#   wave 초에 걸쳐 둔갑 물결이 기체에서 반지름 R 까지 퍼진다. 닿은 적 탄은 엽전으로 둔갑해 hold 초 떠 있다가 적에게 날아간다(하나 per_dmg, 최대 cap).
#   물결에 닿은 적은 ring_dmg. 판돈: base 닢이 from~to 초에 큰 엽전에서 튀어나와 적을 쫓는다(하나 base_dmg).
#   throw 초에 판돈 큰 엽전을 가장 센 적에게 던져 land 초에 내리꽂는다(반지름 jack_r 안 jack, 상한 넘게 거둔 엽전 하나당 over 더). end 초에 끝
const HEX := {"wave": 0.9, "R": 560.0, "ring_dmg": 40.0, "hold": 0.3, "per_dmg": 5.0, "cap": 36, "over": 2.0, "over_cap": 20,
	"base": 16, "base_dmg": 8.0, "from": 0.3, "to": 0.9, "throw": 1.6, "land": 2.05, "jack": 170.0, "jack_r": 46.0, "end": 2.9, "pile_dy": 58.0}

# ── 고유 강화 수치 (임시값)
const STRING := {"n": 3, "k": 0.75, "spread": 0.62}                         # 엽전 꿰미
const BIGC := {"gap": 0.45, "dmg": 21.0, "pen": 1, "bits": 2, "bit_dmg": 4.0}  # 상평통보
const LUCKY := {"every": 8, "k": 2.5, "r": 22.0, "dmg": 8.0}                # 복전
const MORE := {"n": 1, "gap": 0.8}                                         # 도깨비불 한 무리
const SPARK := {"r": 16.0, "dmg": 4.0, "burn_t": 1.5, "burn": 3.0}          # 불똥
const LAST := {"dmg": 18.0, "r": 24.0, "sp": 230.0}                         # 막불
const BEWITCH := {"t": 2.0, "k": 0.08, "r": 10.0}                           # 홀림불
const ALLIN := {"k": 1.15}                                                  # 판돈 몰빵
const TWIN := {"t": 10.0, "gap": 0.4, "dmg": 6.0}                           # 쌍복전
const INTEREST := {"per": 3, "cap": 20.0, "per2": 50, "k2": 0.03, "cap2": 0.15}   # 이자 (성장형)
const CLUB := {"n": 6, "dmg": 8.0}                                         # 뚝딱 방망이
const SHIFT := {"r": 34.0, "max": 6, "dmg": 6.0, "cd": 0.8}                 # 둔갑 발걸음
const SHINMYEONG := {"dmg": 3.5}                                           # 진화 도깨비 신명: 복전에 맞춰 도깨비불마다 덧쏘는 불덩이 (피해 고정, 임시값)
# ── 상점 카드 (extras, 임시값)
# 쥐불놀이: 도깨비불이 곁의 자리 대신 반지름 r 로 w(라디안/초) 만큼 돈다. 적 탄에 닿으면(touch) 그 탄을 태우고 가까운 적에게 날아들어 터진다(불 하나에 탄 하나). 다음 불은 늦어도 next 초 뒤에 부른다
const SPIN := {"r": 24.0, "w": 4.2, "touch": 8.0, "dmg": 38.0, "wide": 16.0, "next": 1.3}
# 빚 문서: 엽전이 맞은 적에게 빚 한 닢(큰 엽전은 big), max 까지. 내려찍기에 맞으면 한 닢에 per 씩 한꺼번에 받는다. keep 초 동안 안 맞으면 없던 일
const DEBT := {"max": 30, "per": 1.3, "big": 4, "keep": 8.0}

# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"어머, 남는 장사였네~ 셈은 정확히 해 두라구.\"", "lose": "\"오늘 장사는 공쳤네… 다음 판엔 판돈 두 배야.\""}
var info := {
	"world": "도깨비 달밤 장터의 하늘",
	"intro": "보름달 아래 하늘에 서는 도깨비 장터의 주인. 무엇에든 값을 매기고 내기라면 사족을 못 쓰는 능글맞은 장사꾼이다. 장터 손님들이 하나둘 사라지자, 범인을 찾고 균열도 막기로 마음먹고 방망이를 들었다.",
	"trait": "엽전이 적을 쫓아가 멀리서도 꾸준히 맞힌다. 불러낸 도깨비불이 곁에서 스스로 적을 노리고, 가까울수록 불덩이가 세다.",
	"skills": [
		["기본 공격", "엽전. 양손으로 번갈아 튕겨 던지면 적을 따라간다."],
		["보조", "나와라. 방망이로 도깨비불을 불러내 곁에 띄운다. 도깨비불은 스스로 가까운 적을 노려 불덩이를 쏜다."],
		["버스트", "둔갑. 둔갑 물결이 화면을 쓸며 적 탄을 엽전으로 바꿔 거두고, 거둔 엽전을 적에게 되던진다. 끝에 판돈을 모은 큰 엽전을 내리꽂는다."],
		["대시", "뛰어올라 방망이로 내려찍는다. 내려앉은 자리 둘레 적에게 피해를 준다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "coinstring", "branch": "기본 · 변형", "name": "엽전 꿰미", "max": 1, "cat": "atk", "excl": ["bigcoin"],
			"desc": func(_lv): return "엽전을 %d닢씩 한 꿰미로 더 넓게 던진다(한 닢 피해 %d%%)." % [STRING.n, roundi(STRING.k * 100.0)]},
		{"id": "bigcoin", "branch": "기본 · 변형", "name": "상평통보", "max": 1, "cat": "atk", "excl": ["coinstring"],
			"desc": func(_lv): return "%.2f초마다 큰 엽전 하나(피해 %d, 적 %d명을 더 꿰뚫음). 맞으면 잔돈 %d닢이 튀어 다른 적을 쫓는다(각 %d)." % [BIGC.gap, BIGC.dmg, BIGC.pen, BIGC.bits, BIGC.bit_dmg]},
		{"id": "lucky", "branch": "기본", "name": "복전", "max": 2, "cat": "atk",
			"desc": func(lv): return ("엽전 %d닢 중 한 닢은 붉은 복전: 피해 %.1f배." % [LUCKY.every, LUCKY.k]) if lv == 1 \
				else "복전이 맞으면 금빛으로 터져 둘레 적에게 %d." % LUCKY.dmg},
		{"id": "morefire", "branch": "보조", "name": "도깨비불 한 무리", "max": 2, "cat": "atk",
			"desc": func(lv): return "곁에 띄우는 도깨비불 +%d." % MORE.n if lv == 1 \
				else "도깨비불이 불덩이를 %d%% 더 자주 쏜다." % roundi((1.0 / MORE.gap - 1.0) * 100.0)},
		{"id": "spark", "branch": "보조 · 변형", "name": "불똥", "max": 1, "cat": "atk", "excl": ["lastfire", "hongran_spin"],
			"desc": func(_lv): return "불덩이가 맞으면 불똥이 튀어 둘레 적에게 %d. 맞은 적은 %.1f초 동안 불이 붙어 초당 %d." % [SPARK.dmg, SPARK.burn_t, SPARK.burn]},
		{"id": "lastfire", "branch": "보조 · 변형", "name": "막불", "max": 1, "cat": "atk", "excl": ["spark", "hongran_spin"],
			"desc": func(_lv): return "도깨비불이 꺼질 때 가장 가까운 적에게 날아들어 터진다(피해 %d, 둘레 적에게도)." % LAST.dmg},
		{"id": "bewitch", "branch": "보조", "name": "홀림불", "max": 2, "cat": "atk",
			"desc": func(lv): return "불덩이에 맞은 적은 %d초 동안 받는 피해 +%d%%." % [BEWITCH.t, roundi(BEWITCH.k * 100.0)] if lv == 1 \
				else "도깨비불이 곁에 닿은 적 탄을 태워 없앤다."},
		{"id": "allin", "branch": "버스트 · 변형", "name": "판돈 몰빵", "max": 1, "cat": "atk", "excl": ["twincoin"],
			"desc": func(_lv): return "둔갑으로 거둔 엽전과 판돈을 하나도 날리지 않고 큰 엽전에 몽땅 건다. 한 닢이 큰 엽전 피해로 %d%% 더해진다." % roundi(ALLIN.k * 100.0)},
		{"id": "twincoin", "branch": "버스트 · 변형", "name": "쌍복전", "max": 1, "cat": "atk", "excl": ["allin"],
			"desc": func(_lv): return "버스트 뒤 %d초 동안 큰 복전 두 닢이 곁에 떠서 엽전을 뿌린다." % TWIN.t},
		{"id": "interest", "branch": "버스트", "name": "이자", "max": 2, "cat": "atk",
			"desc": func(lv): return "둔갑으로 거둔 탄 %d개마다 버스트 게이지 +1 (한 번에 최대 +%d)." % [INTEREST.per, INTEREST.cap] if lv == 1 \
				else "이번 판에 거둔 탄 %d개마다 엽전 피해 +%d%% (최대 +%d%%)." % [INTEREST.per2, roundi(INTEREST.k2 * 100.0), roundi(INTEREST.cap2 * 100.0)]},
		{"id": "clubslam", "branch": "대시 · 변형", "name": "뚝딱 방망이", "max": 1, "cat": "atk",
			"desc": func(_lv): return "내려찍을 때 엽전 %d닢이 튀어 올라 적을 쫓는다(각 %d)." % [CLUB.n, CLUB.dmg]},
		{"id": "shiftstep", "branch": "대시", "name": "둔갑 발걸음", "max": 2, "cat": "util",
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= SHIFT.cd,
			"desc": func(lv): return "내려앉은 자리 둘레 탄을 엽전으로 바꿔(지우고 피한 것으로 센다) 적에게 되던진다(최대 %d닢, 각 %d)." % [SHIFT.max, SHIFT.dmg] if lv == 1 \
				else "대시 대기 -%d%%." % roundi((1.0 - SHIFT.cd) * 100.0)},
		# 진화: 복전 + 홀림불을 모두 최대로 모으면 나온다
		{"id": "evo_hongran", "branch": "진화", "name": "도깨비 신명", "max": 1, "cat": "atk", "evo": ["lucky", "bewitch"],
			"desc": func(_lv): return "복전이 맞으면 곁의 도깨비불이 모두 장단을 맞춰 그 적에게 불덩이를 한 발씩 더 쏜다(피해 %.1f)." % SHINMYEONG.dmg},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "hongran_spin", "branch": "보조 · 변형", "name": "쥐불놀이", "max": 1, "cat": "atk", "excl": ["spark", "lastfire"],
			"desc": func(_lv): return "도깨비불이 몸 둘레를 돈다. 적 탄에 닿은 불은 그 탄을 태우고 적에게 날아들어 터진다(피해 %d)." % SPIN.dmg},
		{"id": "hongran_debt", "branch": "기본", "name": "빚 문서", "max": 1, "cat": "atk",
			"desc": func(_lv): return "엽전이 맞은 적에게 빚이 쌓인다(%d닢까지). 내려찍기로 밟으면 한 닢에 %.1f씩 한꺼번에 받아 낸다." % [DEBT.max, DEBT.per]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "big_cd": 0.15, "side": 1.0, "n": 0, "thrown": 0, "sum_cd": FIRE_K.first, "fires": [], "fid": 0, "burn": {},
		"hx": {}, "twin_t": 0.0, "twin_cd": 0.0, "got": 0, "club_t": 0.0, "dash_on": false, "debt": {}, "spin_a": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 엽전: 돌며 날아가고, 지나온 길에 짧은 금빛 줄
	k.draw_coin = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var lucky: bool = s.get("lucky", false)
		var dir := Vector2.from_angle(s.ang)
		var tc: Color = RED if lucky else GOLD
		D.streak(c, Vector2(s.x, s.y) - dir * 8.0 * sc, Vector2(s.x, s.y) - dir * 2.0, tc, 0.5, 1.4 * sc)
		var sh: Dictionary = fxs["hongranp-coin-red" if lucky else "hongranp-coin"]
		D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y, sc, s.get("mod", Color.WHITE))
	# 큰 엽전(상평통보·쌍복전·판돈)
	k.draw_big = func(c, s):
		var sh: Dictionary = fxs["hongranp-bigcoin"]
		D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y, s.get("sc", 0.5))
	# 도깨비불의 불덩이
	k.draw_bolt = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[1], Vector2(s.x, s.y), FIRE, 0.5, 1.3 * sc)
		var sh: Dictionary = fxs["hongranp-bolt"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, sc)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.coin_hit = func(s, e): _coin_hit(g, p, s, e)
	k.big_hit = func(s, e):
		_vfx(g, p, "hongranp-coin-pop", s.x, s.y, 1.5)
		_coin_bonus(p, s)
		_owe(p, e, DEBT.big)
		for i in BIGC.bits:
			g.add_shot(_coin(g, p, s.x, s.y, UP + PI + (i - 0.5) * 2.2, {"dmg": BIGC.bit_dmg, "sc": 0.75, "sp": 220.0, "turn": COIN.turn, "skip": {e.id: true}, "child": true}))
	k.bolt_hit = func(s, e): _bolt_hit(g, p, s, e)
	k.spin_hit = func(s, _e): _blast(g, p, s.x, s.y, LAST.r, SPIN.dmg * 0.5, "sub", s.get("prim", -1), 1.1)
	k.last_hit = func(s, _e): _blast(g, p, s.x, s.y, LAST.r, LAST.dmg, "sub", s.get("prim", -1), 1.1)
	g.on("kill", func(e, _o):
		k.burn.erase(e.id)
		k.debt.erase(e.id))

func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE, rot := 0.0) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "rot": rot, "draw": p.kit.draw_sheet})

# ══ 기본 공격: 엽전
func _coin(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": COIN.sp, "dmg": COIN.dmg, "r": 4.0, "range": COIN.range, "life": COIN.life, "seed": k.n % 8,
		"owner": p.idx, "src": "main", "coin": true, "draw": k.draw_coin, "on_hit": k.coin_hit}
	s.merge(o, true)
	return s

## 엽전 명중: 짤랑, 복전이면 금빛으로 터진다
func _coin_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	_coin_bonus(p, s)
	if s.src == "main" and not s.get("child", false): _owe(p, e, 1)
	if s.get("lucky", false):
		_vfx(g, p, "hongranp-coin-pop", s.x, s.y, 1.3, Color(1.2, 0.8, 0.7))
		if p.up.lucky >= 2: _blast(g, p, s.x, s.y, LUCKY.r, LUCKY.dmg, "main", e.id, 0.8)
		if p.up.get("evo_hongran", 0) > 0: _volley(g, p, e)
	elif (k.n % 3 == 0 or s.get("child", false)) and g.shots.size() < 300:
		_vfx(g, p, "hongranp-coin-pop", s.x, s.y, 0.8)

## 빚 문서: 맞은 엽전만큼 빚을 적는다 (양쪽에서 세어 같은 장면이 보인다. 받아 내는 피해는 호스트만)
func _owe(p, e, n: int) -> void:
	if p.up.hongran_debt <= 0 or e.dead: return
	var d: Dictionary = p.kit.debt.get(e.id, {"e": e, "n": 0, "t": 0.0})
	d.n = mini(DEBT.max, d.n + n)
	d.t = DEBT.keep
	p.kit.debt[e.id] = d

## 이자 2단계: 거둔 탄만큼 엽전이 무거워진다 (on_hit 은 피해보다 먼저 불린다)
func _coin_bonus(p, s: Dictionary) -> void:
	if p.up.interest >= 2 and not s.get("bonus", false):
		s.bonus = true
		s.dmg *= 1.0 + _interest2(p)

func _interest2(p) -> float:
	return minf(INTEREST.cap2, INTEREST.k2 * floorf(p.kit.got / float(INTEREST.per2)))

## 둘레 터짐: (x, y) 반지름 r 안의 적에게 dmg (skip 은 이미 맞은 적 id)
func _blast(g, p, x: float, y: float, r: float, dmg: float, src: String, skip: int, sc: float) -> void:
	_vfx(g, p, "hongranp-coin-pop", x, y, sc * 1.6, Color(1.25, 1.1, 0.8))
	for e in g.foes:
		if e.dead or e.id == skip: continue
		if Vector2(e.x - x, e.y - y).length() < r + e.r: g.hurt(e, dmg, p.idx, src)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# ── 기본: 엽전 (상평통보면 큰 엽전)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		if p.up.bigcoin > 0:
			k.fire_cd += BIGC.gap * p.mods.rate
			g.add_shot(_coin(g, p, p.x, p.y - 16.0, UP, {"dmg": BIGC.dmg, "r": 7.0, "sp": 230.0, "pen": BIGC.pen, "draw": k.draw_big, "sc": 0.42,
				"on_hit": k.big_hit, "big": true}))
			_sfx(g, "pop", 0.1, 0.25)
		else:
			k.fire_cd += COIN.gap * p.mods.rate
			k.side = -k.side
			var n: int = STRING.n if p.up.coinstring > 0 else COIN.n
			var spread: float = lerp(STRING.spread if p.up.coinstring > 0 else COIN.spread, COIN.focus, p.focus)
			for i in n:
				# 던지는 손(번갈아)에서 바깥쪽으로 부채처럼 튕긴다
				var u: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
				var o := {}
				k.thrown += 1
				if p.up.coinstring > 0: o.dmg = COIN.dmg * STRING.k
				if p.up.lucky > 0 and k.thrown % LUCKY.every == 0:
					o.lucky = true
					o.dmg = o.get("dmg", COIN.dmg) * LUCKY.k
					o.sc = 1.25
				g.add_shot(_coin(g, p, p.x + k.side * 7.0 + u * 3.0, p.y - 10.0, UP + k.side * spread * 0.35 + u * spread, o))
	# 엽전: 잠깐 곧게 튕겨 나갔다가 쫓기 시작한다
	for s in g.shots:
		if s.dead or not s.get("coin", false) or s.owner != p.idx: continue
		if s.t >= s.get("wait", COIN.wait) and not s.has("turn"): s.turn = COIN.turn
	_update_fires(g, p, dt)
	_update_burn(g, p, dt)
	_update_hex(g, p, dt)
	_update_twin(g, p, dt)
	k.club_t = max(0.0, k.club_t - dt)
	for eid in k.debt.keys():
		var d: Dictionary = k.debt[eid]
		d.t -= dt
		if d.e.dead or d.t <= 0.0: k.debt.erase(eid)

# ══ 보조: 나와라 — 도깨비불
func _max_fires(p) -> int:
	return FIRE_K.max + (MORE.n if p.up.morefire > 0 else 0)

func _update_fires(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var fl: Array = k.fires
	# 불러내기: 곁의 도깨비불이 모자라면 every 초마다 하나씩 (쏘는 중에만)
	k.sum_cd -= dt
	if not p.firing: k.sum_cd = max(k.sum_cd, 0.1)
	elif k.sum_cd <= 0.0 and fl.size() < _max_fires(p):
		k.sum_cd = FIRE_K.every
		_summon(g, p)
	elif k.sum_cd < 0.0: k.sum_cd = 0.0
	var gap: float = FIRE_K.gap * (MORE.gap if p.up.morefire >= 2 else 1.0)
	var spin: bool = p.up.hongran_spin > 0
	k.spin_a = fmod(k.spin_a + SPIN.w * dt, TAU)
	for f in fl:
		f.t += dt
		# 곁의 자리로 느슨하게 따라온다 (위아래로 일렁인다)
		var sl: Vector2 = SLOTS[f.slot]
		var want := Vector2(p.x + sl.x, p.y + sl.y + sin(g.time * 3.0 + f.slot * 1.7) * 2.5)
		if spin: want = Vector2(p.x, p.y - 4.0) + Vector2.from_angle(k.spin_a + f.slot * TAU / _max_fires(p)) * SPIN.r
		f.x = lerp(f.x, want.x, min(1.0, dt * (14.0 if spin else FIRE_K.follow)))
		f.y = lerp(f.y, want.y, min(1.0, dt * (14.0 if spin else FIRE_K.follow)))
		f.x = clamp(f.x, 6.0, C.W - 6.0)
		f.cd -= dt
		f.fl = max(0.0, f.fl - dt)
		if f.t > 0.25 and f.cd <= 0.0 and p.firing and f.t < f.life - 0.2:
			var tgt = g.nearest(f.x, f.y, FIRE_K.range)
			if tgt:
				f.cd = gap
				f.fl = 0.15
				var a: float = atan2(tgt.y - f.y, tgt.x - f.x)
				k.n += 1
				g.add_shot({"x": f.x + cos(a) * 5.0, "y": f.y + sin(a) * 5.0, "ang": a, "sp": FIRE_K.sp, "dmg": FIRE_K.near, "r": 4.0, "turn": FIRE_K.turn,
					"lock": tgt.id, "range": FIRE_K.range, "life": 1.6, "trail_len": 4, "seed": k.n % 4, "owner": p.idx, "src": "sub", "bolt": true,
					"draw": k.draw_bolt, "on_hit": k.bolt_hit})
		if spin and f.t > 0.25 and _burn_one(g, p, f): continue
		# 홀림불 2단계: 곁에 닿은 적 탄을 태운다
		if p.up.bewitch >= 2:
			for b in g.bul:
				if not b.dead and Vector2(b.x - f.x, b.y - f.y).length() < BEWITCH.r + b.b.r:
					g.block_bullet(b)
					f.fl = 0.15
	# 꺼짐: 수명이 다하면 (막불이면 적에게 날아든다)
	for i in range(fl.size() - 1, -1, -1):
		var f: Dictionary = fl[i]
		if f.get("gone", false):
			fl.remove_at(i)
			continue
		if f.t < f.life: continue
		fl.remove_at(i)
		var tgt2 = g.nearest(f.x, f.y, 400.0) if p.up.lastfire > 0 else null
		if tgt2:
			k.n += 1
			g.add_shot({"x": f.x, "y": f.y, "ang": atan2(tgt2.y - f.y, tgt2.x - f.x), "sp": LAST.sp, "dmg": LAST.dmg, "r": 6.0, "turn": 5.0, "lock": tgt2.id,
				"range": 420.0, "life": 2.5, "trail_len": 5, "seed": k.n % 4, "sc": 1.7, "prim": tgt2.id, "owner": p.idx, "src": "sub",
				"draw": k.draw_bolt, "on_hit": k.last_hit})
		else:
			_vfx(g, p, "hongranp-summon", f.x, f.y, 0.6, Color(0.7, 1.0, 1.2))
	# 불덩이 피해: 날아간 시간에 따라 near → far (가까이 붙을수록 세다)
	for s in g.shots:
		if s.dead or not s.get("bolt", false) or s.owner != p.idx: continue
		var u: float = clamp((s.t - FIRE_K.flat) / (FIRE_K.slow - FIRE_K.flat), 0.0, 1.0)
		s.dmg = lerp(FIRE_K.near, FIRE_K.far, u)

## 쥐불놀이: 도는 불이 적 탄 하나를 태우고 가까운 적에게 날아든다 (홀림불 2단계면 둘레의 탄도 함께 태운다)
func _burn_one(g, p, f: Dictionary) -> bool:
	var q := Vector2(f.x, f.y)
	var hit = null
	for b in g.bul:
		if not b.dead and q.distance_to(Vector2(b.x, b.y)) < SPIN.touch + b.b.r:
			hit = b
			break
	if hit == null: return false
	var k: Dictionary = p.kit
	g.block_bullet(hit)
	if p.up.bewitch >= 2:
		for b in g.bul:
			if not b.dead and q.distance_to(Vector2(b.x, b.y)) < SPIN.wide + b.b.r: g.block_bullet(b)
	f.gone = true
	k.sum_cd = minf(k.sum_cd, SPIN.next)
	var tgt = g.nearest(f.x, f.y, 400.0)
	if tgt:
		k.n += 1
		g.add_shot({"x": f.x, "y": f.y, "ang": atan2(tgt.y - f.y, tgt.x - f.x), "sp": LAST.sp, "dmg": SPIN.dmg, "r": 6.0, "turn": 5.0, "lock": tgt.id,
			"range": 420.0, "life": 2.5, "trail_len": 5, "seed": k.n % 4, "sc": 1.7, "prim": tgt.id, "owner": p.idx, "src": "sub",
			"draw": k.draw_bolt, "on_hit": k.spin_hit})
	_vfx(g, p, "hongranp-poof", f.x, f.y, 0.8)
	return true

## 진화 도깨비 신명: 곁의 도깨비불마다 그 적에게 불덩이를 한 발씩 (피해는 거리와 상관없이 SHINMYEONG.dmg)
func _volley(g, p, e) -> void:
	var k: Dictionary = p.kit
	for f in k.fires:
		if f.t < 0.25 or f.t >= f.life - 0.2: continue
		f.fl = 0.15
		var a: float = atan2(e.y - f.y, e.x - f.x)
		k.n += 1
		g.add_shot({"x": f.x + cos(a) * 5.0, "y": f.y + sin(a) * 5.0, "ang": a, "sp": FIRE_K.sp, "dmg": SHINMYEONG.dmg, "r": 4.0, "turn": FIRE_K.turn,
			"lock": e.id, "range": FIRE_K.range, "life": 1.6, "trail_len": 4, "seed": k.n % 4, "owner": p.idx, "src": "sub",
			"draw": k.draw_bolt, "on_hit": k.bolt_hit})

## 방망이를 휘둘러 도깨비불 하나를 불러낸다 (빈 자리에)
func _summon(g, p) -> void:
	var k: Dictionary = p.kit
	var used := {}
	for f in k.fires: used[f.slot] = true
	var slot := 0
	for i in _max_fires(p):
		if not used.has(i):
			slot = i
			break
	var sl: Vector2 = SLOTS[slot]
	var q := Vector2(clamp(p.x + sl.x, 6.0, C.W - 6.0), p.y + sl.y)
	k.fid += 1
	k.fires.append({"x": q.x, "y": q.y, "t": 0.0, "life": FIRE_K.life, "cd": 0.3 + 0.1 * slot, "slot": slot, "fl": 0.0, "id": k.fid})
	k.club_t = 0.28
	k.club_side = -1.0 if sl.x < 0.0 else 1.0
	_vfx(g, p, "hongranp-summon", q.x, q.y, 0.9)
	_sfx(g, "ready", 0.3, 0.3)

func _bolt_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 2 == 0) and g.shots.size() < 300: _vfx(g, p, "hongranp-summon", s.x, s.y, 0.45, Color(0.8, 1.0, 1.2))
	if p.up.bewitch > 0: g.vuln(e, BEWITCH.t, BEWITCH.k)
	if p.up.spark > 0:
		_blast(g, p, s.x, s.y, SPARK.r, SPARK.dmg, "sub", e.id, 0.6)
		k.burn[e.id] = {"e": e, "t": SPARK.burn_t}

## 불똥: 불이 붙은 적이 초당 피해를 받는다 (양쪽에서 세어 같은 불이 보이고, 피해는 호스트만)
func _update_burn(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for eid in k.burn.keys():
		if not k.burn.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var b: Dictionary = k.burn[eid]
		b.t -= dt
		if b.e.dead or b.t <= 0.0:
			k.burn.erase(eid)
			continue
		g.hurt(b.e, SPARK.burn * dt, p.idx, "sub")

# ══ 대시: 뛰어올라 방망이로 뚝딱
func on_dash(g, p) -> void:
	p.kit.dash_on = true
	_vfx(g, p, "hongranp-poof", p.dash_from.x, p.dash_from.y + 8.0, 1.2)

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_on = false
	var at: Vector2 = p.dash_to
	_vfx(g, p, "hongranp-slam", at.x, at.y + 6.0, 1.0)
	g.shake = max(g.shake, 0.09)
	_sfx(g, "pop", 0.08, 0.7)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < SLAM.r + e.r:
			# 빚 문서: 쌓인 빚을 내려찍기에 얹어 한꺼번에 받는다
			var due: int = k.debt[e.id].n if k.debt.has(e.id) else 0
			if due > 0:
				k.debt.erase(e.id)
				_vfx(g, p, "hongranp-coin-pop", e.x, e.y, 1.2 + 1.2 * due / float(DEBT.max), Color(1.25, 1.1, 0.8))
			g.hurt(e, SLAM.dmg + due * DEBT.per, p.idx, "dash")
	if p.up.clubslam > 0:
		for i in CLUB.n:
			var a: float = UP + (i - (CLUB.n - 1) / 2.0) * 0.55
			g.add_shot(_coin(g, p, at.x, at.y - 4.0, a, {"dmg": CLUB.dmg, "src": "dash", "sp": 200.0, "child": true, "wait": 0.12}))
	if p.up.shiftstep > 0:
		var n := 0
		for b in g.bul:
			if b.dead or Vector2(b.x - at.x, b.y - at.y).length() > SHIFT.r + b.b.r: continue
			g.dash_dodge(p, b)
			g.block_bullet(b)
			_vfx(g, p, "hongranp-poof", b.x, b.y, 0.7)
			if n < SHIFT.max:
				n += 1
				g.add_shot(_coin(g, p, b.x, b.y, UP + (n % 3 - 1) * 0.7, {"dmg": SHIFT.dmg, "src": "dash", "sp": 180.0, "child": true}))

# ══ 버스트: 둔갑
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	k.hx = {"t": 0.0, "coins": [], "got": 0, "hit": {}, "based": 0, "pile": Vector2(p.x, p.y - HEX.pile_dy), "jt": Vector2.ZERO, "thrown": false,
		"landed": false, "jack": HEX.jack, "fill": 0.0, "wave": HEX.wave * p.mods.bdur, "end": HEX.end + (p.mods.bdur - 1.0) * 0.8, "fx_n": 0}
	g.shake = max(g.shake, 0.15)
	_vfx(g, p, "hongranp-summon", p.x, p.y - 8.0, 1.6, Color(1.3, 1.0, 0.7))
	_sfx(g, "powerup", 0.1, 0.8)

func _update_hex(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var hx: Dictionary = k.hx
	if hx.is_empty(): return
	hx.t += dt
	var t: float = hx.t
	var allin: bool = p.up.allin > 0
	# 판돈 큰 엽전: 던지기 전에는 홍란 머리 위를 따라다닌다
	if not hx.thrown:
		hx.pile = hx.pile.lerp(Vector2(clamp(p.x, 30.0, C.W - 30.0), max(46.0, p.y - HEX.pile_dy)), min(1.0, dt * 8.0))
	# 둔갑 물결: 닿은 탄은 엽전으로, 닿은 적은 피해
	var wk: float = clamp(t / hx.wave, 0.0, 1.0)
	if wk < 1.0 or t - dt < hx.wave:
		var rr: float = HEX.R * wk
		var c0 := Vector2(p.x, p.y)
		var conv := 0
		for b in g.bul:
			if b.dead or Vector2(b.x, b.y).distance_to(c0) > rr: continue
			hx.got += 1
			k.got += 1
			hx.coins.append({"x": b.x, "y": b.y, "t": 0.0, "i": hx.got, "gone": false})
			if hx.fx_n < 36 and conv < 4:
				hx.fx_n += 1
				conv += 1
				_vfx(g, p, "hongranp-poof", b.x, b.y, 0.8)
			g.block_bullet(b)
		if conv > 0: _sfx(g, "tick", 0.06, 0.4)
		for e in g.foes:
			if e.dead or hx.hit.has(e.id) or Vector2(e.x, e.y).distance_to(c0) > rr + e.r: continue
			hx.hit[e.id] = true
			g.hurt(e, HEX.ring_dmg, p.idx, "burst")
			_vfx(g, p, "hongranp-poof", e.x, e.y, 1.4)
	# 둔갑한 엽전: 잠깐 떠 있다가 적에게 날아간다 (몰빵이면 판돈으로 빨려 든다)
	for cn in hx.coins:
		if cn.gone: continue
		cn.t += dt
		if cn.t < HEX.hold: continue
		cn.gone = true
		if allin or cn.i > HEX.cap:
			cn.fly = 0.0
			if cn.i <= HEX.cap + HEX.over_cap:
				hx.jack += (HEX.per_dmg * ALLIN.k if cn.i <= HEX.cap else HEX.over) if allin else HEX.over
			hx.fill += 1.0
		else:
			var a: float = UP + sin(cn.i * 2.39996) * 1.3
			g.add_shot(_coin(g, p, cn.x, cn.y, a, {"dmg": HEX.per_dmg, "src": "burst", "sp": 210.0, "wait": 0.18, "child": true, "sc": 1.1, "life": 2.6, "range": 520.0,
				"mod": Color(1.15, 1.1, 0.9)}))
	# 몰빵: 빨려 드는 엽전 (보기용)
	for cn in hx.coins:
		if cn.has("fly"): cn.fly += dt
	# 판돈: 큰 엽전에서 엽전이 튀어나와 적을 쫓는다 (몰빵이면 큰 엽전에 그대로 건다)
	if t >= HEX.from and hx.based < HEX.base:
		var want: int = mini(HEX.base, int(ceil((t - HEX.from) / (HEX.to - HEX.from) * HEX.base)))
		while hx.based < want:
			hx.based += 1
			if allin:
				hx.jack += HEX.base_dmg * ALLIN.k
				continue
			var a2: float = UP + (hx.based % 2 * 2 - 1) * (0.5 + 0.12 * (hx.based % 5))
			g.add_shot(_coin(g, p, hx.pile.x, hx.pile.y, a2, {"dmg": HEX.base_dmg, "src": "burst", "sp": 230.0, "wait": 0.15, "child": true, "sc": 1.15,
				"life": 2.6, "range": 520.0, "lucky": hx.based % 4 == 0}))
			if hx.based % 3 == 0: _sfx(g, "pop", 0.05, 0.3)
	# 던지기: 가장 센 적을 골라 큰 엽전을 포물선으로 던진다
	if not hx.thrown and t >= HEX.throw:
		hx.thrown = true
		hx.from = hx.pile
		hx.jt = _jack_target(g, hx.pile)
		_sfx(g, "dash", 0.1, 0.6)
	if hx.thrown and not hx.landed and t >= HEX.land:
		hx.landed = true
		var at: Vector2 = hx.jt
		g.shake = max(g.shake, 0.35)
		g.flash = max(g.flash, 0.06)
		_sfx(g, "boom", 0.1, 0.9)
		_sfx(g, "clear", 0.1, 0.6)
		_vfx(g, p, "hongranp-jackpot", at.x, at.y, 1.0)
		for e in g.foes:
			if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < HEX.jack_r + e.r: g.hurt(e, hx.jack, p.idx, "burst")
		# 이자 1단계: 거둔 탄만큼 게이지를 돌려받는다 (게이지는 호스트가 센다)
		if p.up.interest > 0 and g.auth: g.gain(p, minf(INTEREST.cap, floorf(hx.got / float(INTEREST.per))))
	if t >= hx.end:
		k.hx = {}
		if p.up.twincoin > 0:
			k.twin_t = TWIN.t * p.mods.bdur
			k.twin_cd = 0.3

## 큰 엽전을 던질 곳: 보스(때릴 수 있을 때), 아니면 체력이 가장 많은 적, 없으면 화면 위쪽 가운데
func _jack_target(g, from: Vector2) -> Vector2:
	var best = null
	for e in g.foes:
		if e.dead or e.y < 0.0 or e.y > C.H or e.x < 0.0 or e.x > C.W: continue
		if e.boss:
			if g.boss_invuln(e): continue
			best = e
			break
		if best == null or e.hp > best.hp: best = e
	if best: return Vector2(best.x, best.y)
	return Vector2(clamp(from.x, 60.0, C.W - 60.0), 110.0)

## 판돈 큰 엽전의 자리 (던진 뒤에는 포물선)
func _jack_pos(hx: Dictionary) -> Vector2:
	if not hx.thrown: return hx.pile
	var u: float = clamp((hx.t - HEX.throw) / (HEX.land - HEX.throw), 0.0, 1.0)
	var a: Vector2 = hx.from
	var b: Vector2 = hx.jt
	return a.lerp(b, u) + Vector2(0.0, -70.0 * sin(PI * u))

# ══ 쌍복전 (버스트 변형): 곁에 뜬 큰 복전 둘이 엽전을 뿌린다
func _twin_pos(g, p, i: int) -> Vector2:
	var sd: float = -1.0 if i == 0 else 1.0
	return Vector2(p.x + sd * 26.0 + sin(g.time * 1.6 + i) * 2.0, p.y - 4.0 + sin(g.time * 2.1 + i * 1.3) * 3.0)

func _update_twin(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.twin_t <= 0.0: return
	k.twin_t -= dt
	k.twin_cd -= dt
	if k.twin_cd <= 0.0 and p.firing:
		k.twin_cd += TWIN.gap
		for i in 2:
			var q: Vector2 = _twin_pos(g, p, i)
			g.add_shot(_coin(g, p, q.x, q.y - 4.0, UP + (i * 2 - 1) * 0.35, {"dmg": TWIN.dmg, "src": "burst", "child": true, "sc": 0.9}))

# ══ 그리기
## 적 아래: 버스트 동안 장터의 붉은 달빛이 깔리고, 둔갑 물결(금빛 연기 고리)이 화면으로 퍼진다
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var hx: Dictionary = k.hx
	if hx.is_empty(): return
	var t: float = hx.t
	var a: float = clamp(t / 0.25, 0.0, 1.0) * clamp((hx.end - t) / 0.5, 0.0, 1.0)
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), D.tc(Color(0.09, 0.01, 0.06, 0.34 * a)))
	var pp: Vector2 = Vector2(p.x, p.y) + D.off
	var jp: Vector2 = _jack_pos(hx) + D.off
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(pp, 34.0, Color(0.08 * a, 0.03 * a, 0.01 * a))
		c2.draw_circle(jp, 30.0, Color(0.16 * a, 0.12 * a, 0.03 * a)))
	var wk: float = clamp(t / hx.wave, 0.0, 1.0)
	if wk < 1.0:
		var rr: float = HEX.R * wk
		var fa: float = 1.0 - wk * 0.6
		_smoke_ring(c, g, Vector2(p.x, p.y), rr, fa)

## 둔갑 물결: 금빛 고리 + 붉은 안쪽 고리 + 고리를 타고 피어오르는 연기 방울
func _smoke_ring(c: CanvasItem, g, pos: Vector2, r: float, k: float) -> void:
	if r < 2.0: return
	var n: int = clampi(int(r * 0.6), 24, 120)
	var pts := PackedVector2Array()
	var pts2 := PackedVector2Array()
	for i in n + 1:
		var a: float = i * TAU / n
		pts.append(pos + Vector2.from_angle(a) * (r + 3.0 * sin(a * 9.0 + g.time * 7.0)))
		pts2.append(pos + Vector2.from_angle(a) * (r * 0.93 + 2.0 * sin(a * 7.0 - g.time * 9.0)))
	c.draw_polyline(pts2, D.tc(Color(RED, 0.55 * k)), 3.0, true)
	c.draw_polyline(pts, D.tc(Color(GOLD, 0.85 * k)), 2.0, true)
	c.draw_polyline(pts, D.tc(Color(PALEG, k)), 1.0, true)
	# 연기 방울: 고리 둘레의 둥근 김
	var m: int = clampi(int(r / 9.0), 8, 60)
	for i in m:
		var a2: float = i * TAU / m + g.time * 0.6
		var q: Vector2 = pos + Vector2.from_angle(a2) * (r - 4.0)
		var rad: float = 2.5 + 1.5 * sin(i * 1.7 + g.time * 5.0)
		c.draw_circle(q, rad, D.tc(Color(1.0, 0.75, 0.55, 0.22 * k)))
	var gp := PackedVector2Array()
	for q2 in pts: gp.append(q2 + D.off)
	var gc := Color(GOLD.r * 0.35 * k, GOLD.g * 0.3 * k, GOLD.b * 0.15 * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(gp, gc, 8.0, true))

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 불똥: 불이 붙은 적 위의 작은 도깨비불
	if p.up.spark > 0:
		var ff: Dictionary = fxs["hongranp-fire"]
		for eid in k.burn:
			var b: Dictionary = k.burn[eid]
			if b.e.dead: continue
			D.fx_frame(c, ff, D.loop_frame(g, ff, b.e.id), b.e.x + sin(g.time * 9.0 + b.e.id) * 2.0, b.e.y - b.e.r * 0.4, 0.5, Color(1, 1, 1, clamp(b.t / 0.3, 0.0, 1.0)))
	# 빚 문서: 적 둘레에 금빛 호가 빚만큼 차오른다. 가득하면 붉은 고리
	for eid in k.debt:
		var de: Dictionary = k.debt[eid]
		if de.e.dead: continue
		var du: float = de.n / float(DEBT.max)
		D.ring(c, Vector2(de.e.x, de.e.y), de.e.r + 5.0, GOLD, 0.6, UP, UP + TAU * du, 1.5)
		if du >= 1.0: D.ring(c, Vector2(de.e.x, de.e.y), de.e.r + 8.0, RED, 0.5 + 0.3 * sin(g.time * 12.0), 0.0, TAU, 1.2)
	# 쥐불놀이: 불마다 지나온 호
	if p.up.hongran_spin > 0:
		for f in k.fires:
			var fa: float = Vector2(f.x - p.x, f.y - p.y + 4.0).angle()
			D.ring(c, Vector2(p.x, p.y - 4.0), SPIN.r, FIRE, 0.45, fa - 1.1, fa, 1.6)
	# 도깨비불: 곁에 떠서 일렁인다. 불러낼 때 커지고, 꺼질 때 작아진다. 쏠 때 밝게 번쩍
	var fs: Dictionary = fxs["hongranp-fire"]
	for f in k.fires:
		var grow: float = clamp(f.t / 0.2, 0.0, 1.0)
		var fade: float = clamp((f.life - f.t) / 0.35, 0.0, 1.0)
		var sc: float = (0.55 + 0.45 * (1.0 - pow(1.0 - grow, 3.0))) * (0.6 + 0.4 * fade)
		var hot: float = f.fl / 0.15
		D.fx_frame(c, fs, D.loop_frame(g, fs, f.id * 3), f.x, f.y, sc, Color(1.0 + 0.5 * hot, 1.0 + 0.4 * hot, 1.0 + 0.3 * hot, 0.6 + 0.4 * fade))
		if p.up.bewitch >= 2: D.ring(c, Vector2(f.x, f.y), BEWITCH.r, FIRE, 0.25 + 0.15 * sin(g.time * 8.0 + f.id), 0.0, TAU, 1.0)
		# 꺼지기 직전 깜빡임 (곧 새 불을 부른다)
		if f.life - f.t < 0.6 and int(g.time * 16.0) % 2 == 0: D.ring(c, Vector2(f.x, f.y + 2.0), 6.0, FIREP, 0.4, 0.0, TAU, 1.0)
	# 나와라: 방망이를 휘두른 손끝에서 별 반짝
	if k.club_t > 0.0:
		var q: float = 1.0 - k.club_t / 0.28
		var hp := Vector2(p.x + k.get("club_side", 1.0) * (8.0 + 6.0 * q), p.y - 12.0 - p.hop - 8.0 * q)
		D.ring(c, hp, 2.0 + 6.0 * q, GOLD, 0.9 * (1.0 - q), 0.0, TAU, 1.2)
		D.dot(c, Rect2(hp.x - 1.0, hp.y - 1.0, 2, 2), Color.WHITE, 0.6 * (1.0 - q))
	# 쌍복전
	if k.twin_t > 0.0:
		var bs: Dictionary = fxs["hongranp-bigcoin"]
		for i in 2:
			var q3: Vector2 = _twin_pos(g, p, i)
			D.fx_frame(c, bs, D.loop_frame(g, bs, i * 5), q3.x, q3.y, 0.42, Color(1, 1, 1, clamp(k.twin_t / 0.5, 0.0, 1.0)))
	# 도약: 내려찍을 자리 표시와 몸을 따르는 붉은 댕기 자국
	if p.dash_t > 0.0 and p.dash_kind == "leap":
		var dk: float = g.dash_k(p)
		var lr: float = SLAM.r
		var tp := Vector2(p.dash_to.x, p.dash_to.y + 6.0)
		D.ring(c, tp, lr * (1.0 - 0.35 * dk), GOLD, 0.3 + 0.5 * dk, 0.0, TAU, 1.0)
		D.ring(c, tp, lr * 0.55 * (1.0 - 0.35 * dk), RED, 0.25 + 0.4 * dk, 0.0, TAU, 1.0)
		for i in 4:
			var tq: float = dk - i * 0.1
			if tq <= 0.0: continue
			var bp: Vector2 = g.dash_at(p, tq) + Vector2(0.0, -sin(tq * PI) * C.LEAP_H)
			D.dot(c, Rect2(bp.x - 1.0 + sin(i * 2.1) * 4.0, bp.y + 4.0, 2, 2), [RED, GOLD, FIRE, RED][i], 0.7 * (1.0 - i * 0.2))
	_draw_hex(c, g, p)

## 버스트 그림: 둔갑해 떠 있는 엽전, 판돈 큰 엽전, 몰빵이면 빨려 드는 엽전
func _draw_hex(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var hx: Dictionary = k.hx
	if hx.is_empty(): return
	var fxs: Dictionary = p.fx
	var cs: Dictionary = fxs["hongranp-coin"]
	var jp: Vector2 = _jack_pos(hx)
	for cn in hx.coins:
		if not cn.gone:
			# 갓 둔갑한 엽전: 톡 튀어 오르며 반짝 돈다
			var u: float = cn.t / HEX.hold
			D.fx_frame(c, cs, D.loop_frame(g, cs, cn.i), cn.x, cn.y - 5.0 * sin(u * PI), 1.0 + 0.3 * (1.0 - u))
		elif cn.has("fly") and cn.fly < 0.4:
			var v: float = cn.fly / 0.4
			var e: float = v * v
			var q := Vector2(cn.x, cn.y).lerp(jp, e)
			D.streak(c, q, Vector2(cn.x, cn.y).lerp(jp, max(0.0, e - 0.15)), GOLD, 0.7, 1.4)
			D.fx_frame(c, cs, D.loop_frame(g, cs, cn.i), q.x, q.y, 0.9)
	# 판돈 큰 엽전: 머리 위에서 커지고(몰빵이면 엽전을 먹을수록 더), 던져져 내리꽂힌다
	if not hx.landed:
		var bs: Dictionary = fxs["hongranp-bigcoin"]
		var grow: float = 1.0 - pow(1.0 - clamp(hx.t / 0.5, 0.0, 1.0), 3.0)
		var sc: float = (0.55 + 0.45 * grow) * (1.0 + minf(0.5, hx.fill * 0.012))
		if hx.thrown:
			var uu: float = clamp((hx.t - HEX.throw) / (HEX.land - HEX.throw), 0.0, 1.0)
			sc *= 1.0 + 0.5 * sin(PI * uu)
			# 떨어질 자리: 금빛 고리가 줄어든다 (보기용)
			D.ring(c, hx.jt, HEX.jack_r * (1.0 - 0.6 * uu), GOLD, 0.35 + 0.5 * uu, 0.0, TAU, 1.5)
			D.ring(c, hx.jt, HEX.jack_r * 0.5 * (1.0 - 0.6 * uu), RED, 0.3 + 0.4 * uu, 0.0, TAU, 1.0)
		D.fx_frame(c, bs, D.loop_frame(g, bs), jp.x, jp.y, sc)
