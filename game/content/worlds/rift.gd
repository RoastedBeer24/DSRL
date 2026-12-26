# 최종 구역: 균열의 근원. final 세계는 구역 무작위 뽑기에 들어가지 않고 마지막에만 나온다.
# 니힐은 2·3페이즈마다 차원 셋을 차례로 찢어 열고(NX.turn 초마다 하늘이 바뀐다), 그 세계의 힘(세계 파일의 nihil.phase, '바탕')을 빌린다.
# 차원이 열려 있는 동안에는 일정한 박자로 하늘 한쪽에 작은 균열이 벌어지고, 그 너머에 그 세계 보스(구역 보스·중간보스)의
# 그림자가 비치며 그 기술을 균열풍으로 한 번 쓴다('메아리'). 메아리가 울리는 동안 바탕과 니힐 자신의 탄은 반 박자로 이어진다.
# 3페이즈부터는 양쪽 균열에서 두 보스가 함께 쓴다. 메아리 일정은 시간으로 정해져 있어 게스트도 같은 그림을 그린다.
# 4페이즈는 무작위 히든 보스의 하늘이 계속 바뀌고, 바닥(체력 12% 아래)에서는 앞서 연 차원의 메아리까지 겹친다 (nihil_floor.gd).
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const RV = preload("res://game/content/worlds/rivetta.gd")
const ASM = preload("res://game/content/worlds/asmo.gd")
const VAL = preload("res://game/content/worlds/valerie.gd")
const LOK = preload("res://game/content/worlds/loki.gd")
const KRM = preload("res://game/content/worlds/kriemhild.gd")
const BGS = preload("res://game/content/worlds/bulgasari.gd")
const FLOOR = preload("res://game/content/worlds/nihil_floor.gd")
# 세계 목록(index.gd)은 이 파일을 미리 불러오므로, 여기서는 쓸 때 불러온다 (서로 미리 부르면 순환)
const INDEX := "res://game/content/index.gd"

var id := "rift"
var name := "균열의 근원"
var final := true
var music := "boss-nihil"     # 웨이브 없이 바로 보스라 처음부터 보스 곡
var bg := ["14081c", "221030", "341848", "e0b0ff"]
var enemies := {}
# 갈림길 카드 글 (히든 세계가 열린 판에서만 갈림길이 나온다. game/scenes/fork.gd)
var fork := {"name": "균열의 근원", "col": "b47aff", "hint": "모든 하늘길이 모이는 틈 한가운데. 균열의 소녀가 기다린다."}

const VIO := "b47aff"

# 차원과 메아리 수치 (전부 임시값)
#   turn 한 하늘이 열려 있는 시간(2·3페이즈는 하늘 셋이 차례로 바뀐다, 다 돌면 처음부터), iv 메아리 간격(한 하늘에 두 번: turn 의 절반),
#   first 하늘이 열린 뒤 첫 메아리, open 균열이 벌어져 그림자가 비치는 예고 시간, rest 시전 뒤 바탕이 반 박자로 도는 시간,
#   life 시전 뒤 균열이 닫히기까지, calm 페이즈 첫 하늘이 열린 직후 바탕이 쉬는 시간, calm2 하늘이 바뀐 직후 쉬는 시간,
#   lag 3페이즈에서 두 번째 보스가 늦게 쓰는 시간, ax·ay 균열 자리(화면 가운데에서 좌우로 번갈아)
const NX := {"turn": 7.6, "iv": 3.8, "first": 1.9, "open": 0.8, "rest": 1.4, "life": 2.3, "calm": 1.1, "calm2": 0.5, "lag": 0.7,
	"ax": 94.0, "ay": 74.0}
# 혼자 쓰는 기술: 안전한 자리가 몇 곳뿐이라(반쪽 판결, 벌집 빈 칸, 조이는 룬, 포문 사이, 별자리 틈, 갈라진 길) 다른 보스와 겹치지 않고,
# 쓰는 동안 바탕도 쉰다
const SOLO := ["maite", "melissa", "runeknight", "scarlet", "astrea", "valerie"]

# 차원마다 메아리로 불러내는 보스 (순서 없이 무작위, echo_src). 둘째가 그 세계의 대표 구역 보스다.
# 수는 세계마다 달라도 된다(1~6). 여기 적은 보스가 모두 같은 확률로 나오는지는 scripts/check-nihil-echo.gd 가 배포 때 검사한다
const SRC := {
	"youkai": ["tsuzura", "kuroha", "raijuu"],
	"fantasy": ["mirabel", "noel", "runeknight"],
	"scifi": ["cyan", "fa00", "wirewalker"],
	"temple": ["scarlet", "lyra", "jellyfish"],
	"clockwork": ["rivetta", "elise", "bellringer", "valerie"],
	"underworld": ["enju", "shiori", "rakshasa"],
	"desert": ["maite", "nefer", "scorpion"],
	"dokkaebi": ["meari", "hongran", "gseusae", "bulgasari"],
	"aurora": ["skadi", "sigri", "yeti", "loki"],
	"dragon": ["aurelia", "igna", "phoenix", "kriemhild"],
	"library": ["asmo", "astrea", "octopus"],
	"forest": ["melissa", "silva", "beetle"],
}

# 차원이 열릴 때 그 세계를 떠올리게 하는 것: 균열에서 쏟아져 나오는 그 세계의 탄 모양(그림만), 열린 순간 하늘에 피는 그 세계의 이펙트
const DIM_MOTE := {
	"youkai": ["ofuda:dark", "flame:violet"], "fantasy": ["star:gold", "star:pink"], "scifi": ["packet:cyan", "cursor:pink"],
	"temple": ["bubble:cyan", "note:violet"], "clockwork": ["gear:gold", "gear:orange"], "underworld": ["soul:blue", "soul:white"],
	"desert": ["grain:gold", "scarab:gold"], "dokkaebi": ["coin:gold", "coin:red"], "aurora": ["crystal:cyan", "shard:cyan"],
	"dragon": ["flame:orange", "flame:gold"], "library": ["glyph:violet", "glyph:gold"], "forest": ["petal:pink", "leaf:green"],
}
const DIM_FX := {
	"youkai": "efx-youkai-foxfire-ring", "fantasy": "efx-fantasy-star-burst", "scifi": "efx-scifi-pulse", "temple": "efx-temple-splash",
	"clockwork": "efx-clockwork-gear", "underworld": "efx-underworld-lotus", "desert": "efx-desert-sun", "dokkaebi": "efx-dokkaebi-poof-gold",
	"aurora": "efx-aurora-shatter", "dragon": "efx-dragon-blast", "library": "efx-library-sigil", "forest": "efx-forest-petals",
}

# 균열: 선을 따라 조각이 맺혔다가(흐림) 양옆으로 갈라져 나간다. col 은 하늘이 찢어지는 빛깔
static func crack(g, n: int, kind: String, col := "ffffff") -> void:
	var o := Vector2(30.0 + g.rng.randf() * (g.W - 60.0), 40.0 + g.rng.randf() * 150.0)
	var a: float = g.rng.randf() * PI
	g.efx("efx-rift-tear", o.x, o.y, {"rot": a, "sc": n / 9.0, "sp": 1.6, "a": 0.95, "col": col})   # 이펙트: 하늘에 금이 가 벌어진다
	for i in n:
		var d: float = (i - (n - 1) / 2.0) * 13.0
		var q := o + Vector2(cos(a), sin(a)) * d
		if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 4.0: continue
		for s in [-1.0, 1.0]:
			g.shoot(q.x, q.y, a + s * PI / 2, 5.0, kind, {"acc": 2.6, "max": 132.0, "ghost": 0.4})

# 1페이즈 '들이쉼': 화면 가장자리에서 공허 구체가 니힐에게 빨려 들고, 잠시 뒤 하얀 조각으로 내쉰다
static func inhale(g, e, n: int) -> void:
	g.boss_attack(e)
	for i in n:
		var a: float = float(i) / n * TAU + g.rng.randf() * 0.15
		var x: float = e.x + cos(a) * 190.0
		var y: float = e.y + sin(a) * 190.0
		if y < -10.0: continue
		g.shoot(x, y, a + PI, 26.0, "void:violet", {"acc": 1.1, "max": 104.0, "fuse": 2.3, "ghost": 0.35})
	e.v.exhale = e.pt + 2.4
	g.efx("efx-rift-inhale", 0.0, 0.0, {"follow": e.id, "under": true, "a": 0.95})   # 이펙트: 공허를 들이쉬는 소용돌이

# 1페이즈 '찢김': 기체 근처를 지나는 비스듬한 금이 하늘을 가로질러 벌어진다 (예고 띠 → 공허의 광선)
static func tear(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(clamp(tp.x + (g.rng.randf() - 0.5) * 90.0, 20.0, g.W - 20.0), tp.y - 20.0 - g.rng.randf() * 60.0)
	var a: float = PI / 2 + (g.rng.randf() - 0.5) * 1.6
	var d := Vector2(cos(a), sin(a))
	var s0: Vector2 = q - d * 600.0
	g.beam(s0.x, s0.y, a, {"warn": 1.1, "life": 0.35, "width": 9.0, "color": VIO, "len": 1200.0})
	# 이펙트: 예고 띠 한가운데에서 하늘이 찢어져 벌어지다가, 광선이 지나간 뒤 닫힌다 (가장 넓을 때가 광선이 나갈 때)
	g.efx("efx-rift-tear", q.x, q.y, {"rot": a, "sc": 1.4, "sp": 0.6})

# ══ 열린 차원과 메아리

## tm 초에 보이는 메아리 번호와 그 시전 시각으로부터 지난 초 [k, u]. 없으면 k = -1
static func echo_k(_e, tm: float) -> Array:
	var k := int(floor((tm - NX.first + NX.open) / NX.iv))
	if k < 0: return [-1, 0.0]
	var u: float = tm - (NX.first + k * NX.iv)
	return [k, u] if u >= -NX.open and u <= NX.life else [-1, 0.0]

## 메아리가 울리는 동안 바탕과 니힐 자신의 패턴이 도는 빠르기: 1 그대로, 0.5 반 박자, 0 쉼(혼자 쓰는 기술)
static func echo_pace(e, tm: float) -> float:
	var r: Array = echo_k(e, tm)
	if r[0] < 0 or r[1] > NX.rest: return 1.0
	var src: Array = echo_src(e, r[0])
	return 0.0 if not src.is_empty() and SOLO.has(src[1]) else 0.5

## 메아리 순서 수열 (등장 때 호스트가 한 번 정해 e.eord 로 둔다). 값 하나가 몇째 보스(x % EN % 보스 수)와 짝(x / EN)을 함께 정한다.
## EN 은 보스 수 1~6 으로 모두 나누어떨어져 누구나 같은 확률이다. 어느 세계에서든 같은 보스가 바로 이어 나오지 않는다
const EN := 60
static func echo_order(rng, n := 96) -> Array:
	var sizes := {}
	for ids in SRC.values(): if ids.size() > 1: sizes[ids.size()] = true
	var out: Array = []
	while out.size() < n:
		var x: int = rng.randi() % (EN * 6)
		if not out.is_empty() and sizes.keys().any(func(s): return x % EN % s == out[-1] % EN % s): continue
		out.append(x)
	return out

static func _ex(e, k: int) -> int:
	return e.eord[k % e.eord.size()] if not e.eord.is_empty() else k

## k 번째 메아리로 불러낼 [세계 id, 보스 id]: 그때 열려 있는 하늘의 보스들 중에서 순서 없이 무작위(echo_order).
## 메아리를 정하지 않은 세계면 빈 배열
static func echo_src(e, k: int) -> Array:
	if e.dims.is_empty() or e.phase < 1 or e.phase > 2: return []
	var wid: String = dim_at(e.dims, e.phase, NX.first + k * NX.iv)
	var ids: Array = SRC.get(wid, [])
	if ids.is_empty(): return []
	return [wid, ids[(_ex(e, k) % EN) % ids.size()]]

## 3페이즈: 반대쪽 균열에서 함께 나오는 그 하늘의 다른 보스. 혼자 쓰는 기술(SOLO)이 끼면 없다(빈 배열)
static func echo_pair(e, k: int) -> Array:
	if e.phase != 2: return []
	var a: Array = echo_src(e, k)
	if a.is_empty() or SOLO.has(a[1]): return []
	var o: Array = SRC[a[0]].filter(func(b): return b != a[1] and not SOLO.has(b))
	return [] if o.is_empty() else [a[0], o[(_ex(e, k) / EN) % o.size()]]

## 2·3페이즈에서 tm 초에 열려 있는 하늘. dims 앞쪽 DIM_N 개를 페이즈마다 셋씩 나눠 쓴다 (수가 모자라면 되풀이)
const DIM_N := 6
const DIM_PER := 3
static func dim_at(dims: Array, phase: int, tm: float) -> String:
	var n: int = mini(DIM_N, dims.size())
	return dims[((phase - 1) * DIM_PER + int(maxf(0.0, tm) / NX.turn) % DIM_PER) % n]

## run.gd 가 묻는다: 이 페이즈 이 시각의 세계 id. 4페이즈는 처음 열릴 히든 보스의 하늘(dims 맨 끝). 그 뒤로 바뀌는 것은 FLOOR.dim_now
static func dim_of(e, tm: float) -> String:
	if e.dims.is_empty() or e.phase < 1: return ""
	return e.dims[-1] if e.phase >= 3 else dim_at(e.dims, e.phase, tm)

## 등장 때 dims 맨 끝에 붙는다: 4페이즈에 처음 열릴 히든 보스의 하늘
static func dim_tail(rng) -> String:
	return FLOOR.SRC[rng.randi() % FLOOR.SRC.size()][0]

## k 번째 메아리의 균열 자리 (좌우 번갈아)
static func echo_at(g, k: int) -> Vector2:
	return Vector2(g.W / 2 + (NX.ax if k % 2 == 0 else -NX.ax), NX.ay)

## 기체가 지나온 자리 (0.25초마다, 최근 12곳). 그슨대의 메아리가 쓴다
static func _trail(g, e) -> void:
	if not P.tick(g, e, "xtr", 0.25): return
	var tp = g.target_for(e.x, e.y)
	var tr: Array = e.v.get("xtr", [])
	tr.append(Vector2(tp.x, tp.y))
	if tr.size() > 12: tr.pop_front()
	e.v.xtr = tr

## 열린 차원 페이즈의 한 걸음. 차원이 열린 순간의 연출, 메아리, 그 세계의 힘(바탕).
## 바탕을 돌린 걸음이면 true (니힐 자신의 탄도 이때만 쏜다)
static func dim_step(g, e) -> bool:
	P.run_later(g, e)
	_trail(g, e)
	var w = g.dim_world(e)
	if w == null or not w.get("nihil"): return true
	# 하늘이 열리거나 바뀐 직후: 그 세계의 빛깔로 공허의 꽃이 피고, 닫히는 균열의 잔상. 잠깐 고요하다
	var dn: int = int(e.pt / NX.turn)
	if e.v.get("dim_n", -1) != dn:
		if dn > 0:   # 앞 하늘이 벌여 놓은 것(굳은 서리 결계 등)을 마무리하고 박자를 새로 잡는다
			var pw = load(INDEX).world(dim_at(e.dims, e.phase, (dn - 0.5) * NX.turn))
			if pw and pw.get("nihil") and pw.nihil.has("end"): pw.nihil.end.call(g, e)
			for ck in ["d1", "d2", "d3"]: e.cd.erase(ck)
			g.clear_ring(e.x, e.y, 620.0, 0.9)   # 앞 하늘의 남은 탄이 다음 하늘로 넘어오지 않게 거둔다
			g.sfx("warn", 0.3, 0.35, true)
		e.v.dim_n = dn
		e.v.dim_t = e.pt + (NX.calm if dn == 0 else NX.calm2)
		g.boss_attack(e)
		g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.5, "col": w.bg[3]})
		g.efx("efx-rift-tear", e.x, e.y + 10.0, {"rot": PI / 2, "sc": 2.4, "sp": 0.7, "col": w.bg[3]})
		g.efx("efx-rift-exhale", e.x, e.y + 10.0, {"sc": 2.0, "col": w.bg[3]})
		# 이펙트: 쏟아져 들어온 그 세계의 기운이 하늘 곳곳에서 터진다 (그 세계의 대표 이펙트)
		var fxn: String = DIM_FX.get(w.id, "")
		if fxn != "":
			for i in 6: g.efx(fxn, clamp(e.x + (i - 2.5) * 44.0, 16.0, g.W - 16.0), e.y + 70.0 + absf(i - 2.5) * 22.0, {"sc": 1.1, "a": 0.85})
		g.shake = maxf(g.shake, 0.5)
	# 니힐은 가운데 가까이에 머문다 (양옆 위가 메아리 균열 자리)
	e.v.pos = Vector2(g.W / 2 + sin(e.pt * 0.5) * 40.0, 84.0 + sin(e.pt * 0.9) * 6.0)
	# 메아리
	var k: int = e.v.get("ek", 0)
	if e.pt >= NX.first + k * NX.iv:
		e.v.ek = k + 1
		var src: Array = echo_src(e, k)
		if not src.is_empty():
			g.boss_attack(e)
			_echo(g, e, src, echo_at(g, k))
			var pr: Array = echo_pair(e, k)
			if not pr.is_empty(): P.later(g, e, NX.lag, func(g2, e2): _echo(g2, e2, pr, echo_at(g2, k + 1)))
	if e.pt < e.v.dim_t: return false
	var pace: float = echo_pace(e, e.pt)
	if pace <= 0.0: return false
	if pace < 1.0:   # 반 박자: 한 걸음 걸러 돌린다
		e.v.hs = not e.v.get("hs", false)
		if e.v.hs: return false
	w.nihil.phase.call(g, e)
	return true

## 메아리 하나를 쓴다: 균열에서 그 세계의 빛이 피고 그 보스의 기술이 나온다
static func _echo(g, e, src: Array, at: Vector2) -> void:
	g.efx("efx-rift-bloom-white", at.x, at.y + 6.0, {"sc": 0.6, "col": load(INDEX).world(src[0]).bg[3], "a": 0.8, "under": true})   # 이펙트: 균열 너머 그림자가 기술을 쓰는 순간
	_cast(g, e, src[1], at)

static func _cast(g, e, bid: String, at: Vector2) -> void:
	match bid:
		"tsuzura": _x_tsuzura(g, e, at)
		"kuroha": _x_kuroha(g, e, at)
		"raijuu": _x_raijuu(g, e, at)
		"mirabel": _x_mirabel(g, e, at)
		"noel": _x_noel(g, e, at)
		"runeknight": _x_runeknight(g, e, at)
		"cyan": _x_cyan(g, e, at)
		"fa00": _x_fa00(g, e, at)
		"wirewalker": _x_wirewalker(g, e, at)
		"crabgate": _x_crabgate(g, e, at)
		"scarlet": _x_scarlet(g, e, at)
		"lyra": _x_lyra(g, e, at)
		"jellyfish": _x_jellyfish(g, e, at)
		"gearwright": _x_gearwright(g, e, at)
		"elise": _x_elise(g, e, at)
		"rivetta": _x_rivetta(g, e, at)
		"bellringer": _x_bellringer(g, e, at)
		"yaksha": _x_yaksha(g, e, at)
		"enju": _x_enju(g, e, at)
		"shiori": _x_shiori(g, e, at)
		"rakshasa": _x_rakshasa(g, e, at)
		"sandspirit": _x_sandspirit(g, e, at)
		"maite": _x_maite(g, e, at)
		"nefer": _x_nefer(g, e, at)
		"scorpion": _x_scorpion(g, e, at)
		"gseundae": _x_gseundae(g, e, at)
		"meari": _x_meari(g, e, at)
		"hongran": _x_hongran(g, e, at)
		"gseusae": _x_gseusae(g, e, at)
		"whale": _x_whale(g, e, at)
		"skadi": _x_skadi(g, e, at)
		"valerie": VAL.echo(g, e, at)
		"loki": LOK.echo(g, e, at)
		"bulgasari": BGS.echo(g, e, at)
		"kriemhild": KRM.echo(g, e, at)
		"sigri": _x_sigri(g, e, at)
		"yeti": _x_yeti(g, e, at)
		"turtle": _x_turtle(g, e, at)
		"aurelia": _x_aurelia(g, e, at)
		"igna": _x_igna(g, e, at)
		"phoenix": _x_phoenix(g, e, at)
		"serpent": _x_serpent(g, e, at)
		"astrea": _x_astrea(g, e, at)
		"octopus": _x_octopus(g, e, at)
		"asmo": _x_asmo(g, e, at)
		"mushroom": _x_mushroom(g, e, at)
		"melissa": _x_melissa(g, e, at)
		"silva": _x_silva(g, e, at)
		"beetle": _x_beetle(g, e, at)

static func _aim_from(g, at: Vector2) -> float:
	var tp = g.target_for(at.x, at.y)
	return atan2(tp.y - at.y, tp.x - at.x)

# ── 요괴
## 츠즈라 · 은실 걸기: 기체 위쪽을 비스듬히 가로지르는 은실(예고)에 이슬이 맺혀 매달리고, 떨린 뒤 튕기면 실과 수직으로(기체 쪽) 튕겨 나간다.
## 정상파라 배는 빠르고 마디 쪽은 느리며, 두 마디 자리는 비어 있다
static func _x_tsuzura(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	e.v.xs = e.v.get("xs", 0) + 1
	var tag := "nxs%d" % e.v.xs
	var tilt: float = (0.14 + g.rng.randf() * 0.16) * (1.0 if e.v.xs % 2 else -1.0)
	var L := 380.0
	var d := Vector2(cos(tilt), sin(tilt))
	var c := Vector2(g.W / 2 + (g.rng.randf() - 0.5) * 70.0, clamp(tp.y - 78.0 - g.rng.randf() * 30.0, 130.0, g.H - 150.0))
	var st: Vector2 = c - d * L / 2.0
	var nrm := Vector2(-d.y, d.x)
	if nrm.dot(Vector2(tp.x - c.x, tp.y - c.y)) < 0.0: nrm = -nrm
	var na: float = nrm.angle()
	var T := 1.45
	g.beam(st.x, st.y, tilt, {"warn": T, "life": 0.35, "width": 1.0, "color": "dcd8ff", "len": L, "style": "silk", "wave": 3})
	P.later(g, e, 0.25, func(g2, _e2):
		var s := 0.0
		while s <= L:
			var q: Vector2 = st + d * s
			var near: float = minf(absf(s - L / 3.0), absf(s - L * 2.0 / 3.0))
			if near > 14.0 and q.x > 4.0 and q.x < g2.W - 4.0:
				var kind: String = "dew:violet" if int(s / 13.0) % 3 else "dew:silver"
				g2.shoot(q.x, q.y, na, 30.0 + 44.0 * absf(sin(3.0 * PI * s / L)), kind, {"halt": 0.001, "hold": T - 0.25, "ghost": 0.6, "tag": tag})
			s += 13.0)
	P.later(g, e, T - 0.35, func(g2, _e2): g2.morph(tag, {"blink": 0.35}))
	P.later(g, e, T, func(g2, _e2):
		for j in 3:
			var q: Vector2 = st + d * (L * (j + 0.5) / 3.0)
			g2.efx("efx-tsuzura-pluck", q.x, q.y, {"rot": tilt})
		g2.morph(tag, {"ntag": ""}))

## 쿠로하 · 균열 꿰매기: 기체 곁에 니힐의 균열이 벌어지고, 쿠로하의 그림자가 검은 부적으로 그 균열을 꿰맨다(흐림).
## 다 꽂히면 부적이 균열과 수직으로 번갈아 양쪽으로 튀어 나가고, 그림자 둘레에 보랏빛 여우불 고리가 핀다
static func _x_kuroha(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	e.v.xk = -e.v.get("xk", 1.0)
	var tilt: float = 0.32 * e.v.xk + (g.rng.randf() - 0.5) * 0.12
	var c := Vector2(g.W / 2 + (g.rng.randf() - 0.5) * 50.0, clamp(tp.y + (g.rng.randf() - 0.5) * 60.0, 150.0, g.H - 60.0))
	var d := Vector2(cos(tilt), sin(tilt))
	var nrm := Vector2(-d.y, d.x)
	var n := 7
	var gap := 38.0
	var half: float = (n - 1) / 2.0 * gap + 24.0
	var t := 1.1
	P.warn_line(g, c.x - d.x * half, c.y - d.y * half, tilt, t, 3.0, "ff4a6a", half * 2.0)
	g.efx("efx-rift-tear", c.x, c.y, {"rot": tilt, "sc": 2.0, "sp": 0.9, "col": "ff8aa0"})   # 이펙트: 니힐의 균열이 벌어지고
	g.efx("efx-layer-kuroha-stitch", c.x, c.y, {"rot": tilt, "sp": 1.0 / t})   # 쿠로하가 꿰맨다
	g.efx("efx-youkai-ofuda-fan", at.x, at.y, {"rot": atan2(c.y - at.y, c.x - at.x), "sc": 0.9, "a": 0.7})
	var flip: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for i in n:
		var q: Vector2 = c + d * (i - (n - 1) / 2.0) * gap
		if q.x < 6.0 or q.x > g.W - 6.0: continue
		var s: float = flip if i % 2 == 0 else -flip
		P.charged(g, q.x, q.y, atan2(nrm.y * s, nrm.x * s), 50.0, "ofuda:dark", t + i * 0.03, {"no_fx": true, "acc": 0.6, "max": 104.0})
	g.efx("efx-youkai-seal", at.x, at.y, {"under": true, "sc": 0.8})
	P.charged_ring(g, at.x, at.y, 10, 56.0, g.rng.randf() * TAU, "flame:violet", 0.7, {"av": 0.3 * e.v.xk, "no_fx": true})
	P.later(g, e, 0.7, func(g2, _e2): g2.efx("efx-youkai-foxfire-ring-violet", at.x, at.y, {"sc": 0.9}))

## 뇌수 수인 · 낙뢰: 기체 자리와 그 바깥쪽(벽 쪽)에 세로 예고 띠 → 차례로 낙뢰. 떨어진 높이에 불꽃이 남는다 (안쪽으로 비킨다)
static func _x_raijuu(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var ty: float = tp.y
	g.efx("efx-youkai-spark", at.x, at.y)
	var sd: float = -1.0 if tp.x < g.W / 2 else 1.0
	for i in 3:
		var x: float = clamp(tp.x + [0.0, 66.0, -66.0][i] * sd, 12.0, g.W - 12.0)
		var wt: float = 1.0 + i * 0.3
		g.beam(x, -10.0, P.DOWN, {"warn": wt, "life": 0.22, "width": 12.0, "color": "ffe04a", "len": 520.0})
		P.later(g, e, wt, func(g2, _e2):
			g2.efx("efx-youkai-thunder", x, ty)
			for s in [-1.0, 1.0]: g2.shoot(x, ty, P.DOWN + s * 1.3, 52.0, "bolt:cyan", {"fuse": 1.2, "ghost": 0.4}))

# ── 마법 왕국
## 미라벨 · 거울 반사: 반대쪽에 거울이 맺히고, 균열 → 거울 → (지금 기체 자리)로 꺾이는 두 마디 광선이 예고 뒤 나간다. 빛을 받은 거울은 깨진다
static func _x_mirabel(g, e, at: Vector2) -> void:
	var s0: float = 1.0 if at.x < g.W / 2 else -1.0
	_mirror(g, e, at, s0)
	P.later(g, e, 0.65, func(g2, e2): _mirror(g2, e2, at, -s0))   # 반 박자 뒤 다른 쪽 거울로 한 번 더

static func _mirror(g, e, at: Vector2, sd: float) -> void:
	var tp = g.target_for(at.x, at.y)
	var m := Vector2(g.W / 2 + sd * 100.0, clamp(tp.y - 150.0, 190.0, 290.0))
	var t := Vector2(tp.x, tp.y)
	var f: Vector2 = (at - m).normalized() + (t - m).normalized()
	if f.length() < 0.01: f = (at - m).normalized().orthogonal()
	var w := 1.0
	g.efx("efx-mirabel-mirror", m.x, m.y, {"rot": f.angle() + PI / 2.0, "sp": 1.6 / (w + 0.6), "sc": 1.5})
	g.efx("efx-mirabel-glint", m.x, m.y, {"sc": 0.7})
	var o := {"warn": w, "life": 0.3, "width": 7.0, "color": "d8c0ff"}
	g.beam(at.x, at.y, (m - at).angle(), o.merged({"len": at.distance_to(m)}))
	g.beam(m.x, m.y, (t - m).angle(), o.merged({"len": 560.0}))
	P.later(g, e, w, func(g2, _e2): g2.efx("efx-mirabel-glint", m.x, m.y, {"sc": 1.3}))
	P.later(g, e, w + 0.35, func(g2, _e2):
		g2.efx("efx-mirabel-shatter", m.x, m.y)
		P.ring_at(g2, m.x, m.y, 6, 38.0, g2.rng.randf() * TAU, "mirror:violet", {"ghost": 0.2, "acc": 0.6, "max": 80.0}))

## 노엘 · 공허 물약: 기체 앞 세 자리(빛이 모여 표시)로 물약병이 날아가(나는 동안 흐림), 닿는 순간 깨지며 별 고리가 된다
static func _x_noel(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	g.efx("efx-fantasy-magic-circle-violet", at.x, at.y, {"sc": 0.8})
	for i in 5:
		var q := Vector2(clamp(tp.x + (i - 2) * 54.0, 16.0, g.W - 16.0), clamp(tp.y - 78.0 + absf(i - 2) * 24.0, 120.0, g.H - 60.0))
		var dv: Vector2 = q - at
		var ft: float = 0.95 + i * 0.12
		g.efx("efx-gather-pink", q.x, q.y, {"sp": 0.5 / ft})
		g.shoot(at.x, at.y, dv.angle(), dv.length() / ft, "potion:green", {"fuse": ft, "ghost": ft, "on_fuse": func(g2, b):
			g2.efx("efx-fantasy-potion-pop-void", b.x, b.y)
			g2.efx("efx-layer-noel-twinkle-violet", b.x, b.y)
			P.ring_at(g2, b.x, b.y, 8, 58.0, i * 0.4, "star:pink" if i % 2 == 0 else "star:blue", {"ghost": 0.12})})

## 룬 검기사 · 룬 감옥: 기체를 둘러싼 룬 고리가 새겨진 뒤 안쪽으로 조여 온다. 화면 안쪽을 향한 한쪽이 비어 있다
static func _x_runeknight(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	g.efx("efx-fantasy-magic-circle-blue", at.x, at.y, {"sc": 0.8})
	var gap: float = atan2(g.H * 0.55 - tp.y, g.W / 2 - tp.x) + (g.rng.randf() - 0.5) * 1.4
	for i in 16:
		var a: float = float(i) / 16.0 * TAU
		if abs(angle_difference(a, gap)) < 0.45: continue
		var x: float = tp.x + cos(a) * 78.0
		var y: float = tp.y + sin(a) * 78.0
		if x < 4.0 or x > g.W - 4.0 or y < 4.0 or y > g.H - 4.0: continue
		P.charged(g, x, y, a + PI, 42.0, "glyph:violet", 0.9, {"no_fx": true})
		if i % 2 == 0: g.efx("efx-fantasy-rune-mark", x, y, {"sc": 0.7, "sp": 1.0 / 0.9, "col": "e0c8ff"})

# ── 폐허 도시
## 시안 · 패킷 전송: 하늘 양쪽에 홀로그램 창이 열리는 동안 창에서 기체 쪽으로 예고선 → 물결치는 데이터 탄 줄기
static func _x_cyan(g, e, at: Vector2) -> void:
	for sd in [-1.0, 1.0]:
		var x: float = clamp(g.W / 2 + sd * (66.0 + g.rng.randf() * 30.0), 34.0, g.W - 34.0)
		var y: float = 120.0 + g.rng.randf() * 30.0
		var cyan: bool = sd < 0.0
		g.efx("cyan-window" if cyan else "cyan-window-pink", x, y, {"a": 0.95})
		var tp = g.target_for(x, y)
		var a: float = atan2(tp.y - y, tp.x - x)
		P.warn_line(g, x, y, a, 0.6, 3.0, "4af0e8" if cyan else "ff5fc8")
		for i in 14:
			P.later(g, e, 0.6 + i * 0.085, func(g2, _e2): g2.shoot(x, y, a + sin(i * 0.9) * 0.09, 150.0, "packet:cyan" if cyan else "packet:pink"))
	g.efx("cyan-band", g.W / 2, at.y + 40.0, {"a": 0.7})

## FA-00 · 레이더: 균열에서 일곱 갈래 광선 예고가 한쪽 끝부터 차례로 켜지고 차례로 나간다 (갈래 사이가 안전)
static func _x_fa00(g, e, at: Vector2) -> void:
	g.efx("efx-scifi-pulse", at.x, at.y)
	var a0: float = _aim_from(g, at)
	e.v.xr = -e.v.get("xr", 1.0)
	for i in 7:
		var a: float = a0 + (i - 3) * 0.26 * e.v.xr
		g.beam(at.x, at.y, a, {"warn": 0.9 + i * 0.13, "life": 0.25, "width": 7.0, "color": "5ff0ff"})

## 와이어 개조병 · 교차 와이어: 화면 위 두 모서리에서 기체 쪽으로 엇갈린 줄(예고) → 줄을 따라 탄이 흐른다
static func _x_wirewalker(g, e, at: Vector2) -> void:
	for k in 2:   # 두 겹: 반 박자 뒤 조금 아래에서 그때의 기체 자리로 한 번 더
		P.later(g, e, k * 0.6, func(g1, e1):
			var tp = g1.target_for(at.x, at.y)
			var y: float = 30.0 + k * 70.0
			for sx in [-1.0, 1.0]:
				var x: float = 0.0 if sx < 0 else g1.W
				var a: float = atan2(tp.y - y, tp.x - x) + sx * 0.12
				P.warn_line(g1, x, y, a, 0.75, 4.0, "c0c8d8")
				P.later(g1, e1, 0.75, func(g2, _e2):
					g2.efx("efx-scifi-wire-snap", x, y, {"rot": a, "a": 0.95})
					for j in 8: g2.shoot(x, y, a, 90.0 + j * 14.0, "rice:cyan")))

# ── 가라앉은 신전
## 수문 게 수인 · 옆걸음 가위: 균열 양옆에서 두 집게 날이 기체 자리로 모여 X 자로 싹둑 (깜빡이는 예고 뒤). 잘린 자리에서 거품이 튄다
static func _x_crabgate(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var x := Vector2(tp.x, tp.y)
	for s in [-1.0, 1.0]:
		var c := Vector2(at.x + s * 26.0, at.y)
		var d: Vector2 = x - c
		g.beam(c.x, c.y, d.angle(), {"warn": 1.0, "life": 0.2, "width": 8.0, "color": "ff7a50", "len": d.length() + 50.0})
	P.later(g, e, 1.0, func(g2, _e2):
		g2.efx("efx-temple-splash", x.x, x.y, {"sc": 1.0, "a": 0.9})
		P.ring_at(g2, x.x, x.y, 6, 48.0, g2.rng.randf() * TAU, "orb:pink", {"ghost": 0.25}))

## 리라 · 음파: 균열 너머의 노래. 물결치는 음표 고리 둘이 반 박자 엇갈려 맺혔다 퍼진다 (두 고리는 반 칸 비껴 선다)
static func _x_lyra(g, e, at: Vector2) -> void:
	g.efx("efx-temple-song-violet", at.x, at.y, {"sc": 1.3})
	P.charged_ring(g, at.x, at.y, 16, 60.0, 0.0, "note:violet", 0.6, {"wa": 0.3, "wf": 5.5, "no_fx": true})
	for k in 2:
		P.later(g, e, 0.5 + k * 0.5, func(g2, _e2):
			g2.efx("efx-temple-song", at.x, at.y, {"sc": 1.3})
			P.charged_ring(g2, at.x, at.y, 16, 60.0, TAU / 32.0 * (1 - k), "note:pink" if k == 0 else "note:violet", 0.6, {"wa": -0.3 + k * 0.6, "wf": 5.5, "no_fx": true}))

## 해파리 수인 · 촉수: 기체 쪽으로 세 갈래 반투명 띠(예고) → 그 자리를 휩쓴다
static func _x_jellyfish(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	for i in [-1, 0, 1]:
		g.beam(at.x, at.y, a + i * 0.55, {"warn": 1.0, "life": 0.55, "width": 10.0, "color": "c8a0ff", "len": 440.0})
	P.later(g, e, 1.0, func(g2, _e2): g2.efx("efx-temple-zap", at.x, at.y, {"sc": 1.2, "a": 0.95}))
	P.later(g, e, 0.85, func(g1, e1):   # 되받아 휘두르기: 앞 띠들 사이로
		for i in [-0.275, 0.275]:
			g1.beam(at.x, at.y, a + i, {"warn": 1.0, "life": 0.4, "width": 10.0, "color": "c8a0ff", "len": 440.0})
		P.later(g1, e1, 1.0, func(g2, _e2): g2.efx("efx-temple-zap", at.x, at.y, {"sc": 1.2, "a": 0.95})))

## 스칼렛 · 유령 일제 포격: 균열 쪽 화면 가장자리에 보랏빛 유령 갤리온이 비치고, 포문 다섯 자리에 차례로 가로 예고선 → 그 줄로 포탄 둘.
## 포문 줄 사이(26)가 안전하다
static func _x_scarlet(g, e, at: Vector2) -> void:
	var left: bool = at.x < g.W / 2
	var tp = g.target_for(at.x, at.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 26.0, 190.0, g.H - 70.0)
	var x: float = 9.0 if left else g.W - 9.0
	var ang: float = -PI / 2.0 if left else PI / 2.0
	var ain: float = 0.0 if left else PI
	g.efx("scarlet-galleon-nihil", x, y, {"rot": ang, "dur": 2.3, "a": 0.7})
	for i in 5:
		var lx: float = 52.0 - i * 26.0
		var py: float = [4.4, 14.1, 17.5, 16.1, 12.7][i]   # 뱃전에서 포문까지 (scarlet.gd _port 와 같은 자리)
		var q := Vector2(x + (py if left else -py), y + (-lx if left else lx))
		P.later(g, e, 0.45 + i * 0.14, func(g2, _e2): P.warn_line(g2, q.x, q.y, ain, 0.85, 6.0, "b46aff", g2.W))
		P.later(g, e, 1.3 + i * 0.14, func(g2, _e2):
			g2.efx("scarlet-muzzle", q.x, q.y, {"rot": ain, "col": "d8b8ff"})
			for s in [130.0, 104.0]: g2.shoot(q.x, q.y, ain, s, "cannon:cyan"))

# ── 태엽 공중 도시
## 톱니 기관사 · 궤도: 기체 높이 근처에 가로 예고선 → 한쪽 끝에서 톱니가 속도를 달리해 굴러온다
static func _x_gearwright(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 50.0, 160.0, g.H - 24.0)
	var left: bool = at.x > g.W / 2
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 12.0, "d08040", 300.0)
	P.later(g, e, 0.9, func(g2, _e2):
		var ex: float = 4.0 if left else g2.W - 4.0
		g2.efx("efx-clockwork-sparks", ex, y, {"rot": a, "sc": 1.2})
		g2.efx("efx-clockwork-steam", ex, y, {"sc": 0.8, "a": 0.6})
		for j in 5: g2.shoot(x, y, a, 70.0 + j * 18.0, "gear:orange"))

## 엘리제 · 시간 정지: 균열 둘레에 시계판이 서고, 톱니 고리가 퍼지다 멈춘 뒤 다시 흐를 때 기체를 노린다
static func _x_elise(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	g.efx("efx-clockwork-dim-dial", at.x, at.y, {"sp": 1.35 / 1.35, "sc": 1.1, "a": 1.0})
	P.ring_at(g, at.x, at.y, 16, 92.0, g.rng.randf() * TAU, "gear:gold", {"halt": 0.55, "hold": 0.8, "halt_aim": true, "target": tp.idx, "ghost": 0.25})
	P.later(g, e, 0.7, func(g2, _e2): P.ring_at(g2, at.x, at.y, 14, 74.0, g2.rng.randf() * TAU, "gear:orange", {"av": 0.35, "ghost": 0.25}))

## 종지기 소녀 · 시곗바늘: 종이 울린 뒤 균열에서 서로 반대편을 가리키는 바늘 두 줄기가 돌며 지나간다
static func _x_bellringer(g, e, at: Vector2) -> void:
	g.efx("efx-clockwork-bell", at.x, at.y, {"sc": 1.1, "a": 0.9})
	var a0: float = _aim_from(g, at) + PI / 2.0
	var sg: float = 1.0 if at.x < g.W / 2 else -1.0
	for k in 15:
		P.later(g, e, 0.4 + k * 0.12, func(g2, _e2):
			var a: float = a0 + sg * k * 0.13
			for j in 3: g2.shoot(at.x, at.y, a + j * TAU / 3.0, 96.0, "rice:gold"))

## 리베타 · 기총소사와 폭격: 균열 너머 그림자 복엽기가 아래쪽을 한쪽에서 다른 쪽으로 쓸며 날개 기총 두 줄을 끊어 쏜다.
## 쏠 각도 셋이 금빛 예고선(가장자리·가운데)으로 먼저 보이고, 그 사이 두 각도는 비어 있다. 이어 기체 자리에 폭탄 그림자가 커지다 터진다
static func _x_rivetta(g, e, at: Vector2) -> void:
	var a0: float = _aim_from(g, at)
	e.v.xv = -e.v.get("xv", 1.0)
	var sd: float = e.v.xv
	var segs := [[-0.62, -0.3], [-0.12, 0.16], [0.34, 0.62]]
	for sg in segs:
		for u in [sg[0], (sg[0] + sg[1]) / 2.0, sg[1]]: P.warn_line(g, at.x, at.y, a0 + sd * u, 0.7, 3.0, "ffc24a", 300.0)
	g.efx("rivetta-star", at.x, at.y, {"sc": 0.7, "a": 0.9})
	var n := 36
	for i in n + 1:
		var u: float = -0.62 + 1.24 * i / n
		var on := false
		for sg in segs:
			if u >= sg[0] - 0.001 and u <= sg[1] + 0.001: on = true
		if not on: continue
		P.later(g, e, 0.7 + i * 0.03, func(g2, _e2):
			var a: float = a0 + sd * u
			var nv := Vector2(-sin(a), cos(a)) * 6.0
			if i % 4 == 0: g2.efx("rivetta-muzzle", at.x, at.y, {"rot": a, "sc": 0.8})
			for k in [-1.0, 1.0]: g2.shoot(at.x + nv.x * k, at.y + nv.y * k, a, 150.0, "tracer:red"))
	P.later(g, e, 1.2, func(g2, e2):
		var tp = g2.target_for(at.x, at.y)
		RV._drop(g2, e2, at, Vector2(clamp(tp.x, 20.0, g2.W - 20.0), clamp(tp.y, 150.0, g2.H - 20.0)), 1.15))

# ── 저승 등불 거리
## 야차 · 내려치기: 기체 쪽으로 넓은 예고 띠 → 충격 광선, 그 줄을 따라 파편이 양옆으로 흩어진다
static func _x_yaksha(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	g.beam(at.x, at.y, a, {"warn": 0.85, "life": 0.25, "width": 16.0, "color": "e0a040", "len": 560.0})
	P.later(g, e, 0.85, func(g2, _e2): g2.efx("efx-underworld-quake", at.x + cos(a) * 16.0, at.y + sin(a) * 16.0, {"sc": 1.2, "a": 0.9}))
	P.later(g, e, 0.9, func(g2, _e2):
		for i in 5:
			var dd: float = 70.0 + i * 64.0
			var x: float = at.x + cos(a) * dd
			var y: float = at.y + sin(a) * dd
			if x < -10.0 or x > g2.W + 10.0 or y > g2.H + 10.0: continue
			g2.efx("efx-underworld-quake", x, y, {"sc": 0.6, "a": 0.75})
			for s in [-1.0, 1.0]: g2.shoot(x, y, a + s * PI / 2.0, 46.0, "shard:white", {"ghost": 0.15}))

## 시오리 · 낫의 달: 균열 앞에 낫의 궤적이 비치고(예고선) 초승달 모양 혼불 줄이 휜 날처럼 퍼진다 (가운데가 빠르다)
static func _x_shiori(g, e, at: Vector2) -> void:
	for k in 2:   # 이어 반대쪽에서 되돌려 벤다
		P.later(g, e, k * 0.65, func(g1, e1):
			var a: float = _aim_from(g1, at) + (0.3 if at.x < g1.W / 2 else -0.3) * (1.0 if k == 0 else -1.0)
			P.warn_line(g1, at.x, at.y, a, 0.6, 3.0, "e06a8a", 320.0)
			g1.efx("efx-underworld-soulfire", at.x, at.y + 6.0, {"a": 0.85})
			P.later(g1, e1, 0.6, func(g2, _e2):
				g2.efx("efx-underworld-dim-scythe", at.x + cos(a) * 6.0, at.y + sin(a) * 6.0, {"rot": a, "sc": 1.2, "a": 0.9})
				var n := 15 if k == 0 else 12
				for i in n:
					var o: float = float(i) / (n - 1) - 0.5
					g2.shoot(at.x, at.y, a + o * 2.2, 70.0 + 70.0 * (1.0 - abs(o) * 2.0), "soul:white")))

## 엔쥬 · 판결: 균열에서 주묵이 튀고, 기체 자리에 '죄' 도장의 네모 그림자가 두 번 차례로 드리운 뒤 쾅 (찍힌 자리에서 도장 탄 고리)
static func _x_enju(g, e, at: Vector2) -> void:
	g.efx("enju-ink", at.x, at.y, {"sc": 1.2, "a": 0.95})
	for k in 3:
		P.later(g, e, k * 0.45, func(g2, e2):
			var tp = g2.target_for(at.x, at.y)
			var x: float = clamp(tp.x, 20.0, g2.W - 20.0)
			var y: float = clamp(tp.y, 150.0, g2.H - 20.0)
			g2.beam(x - 15.0, y, 0.0, {"warn": 0.9, "life": 0.12, "width": 30.0, "len": 30.0, "color": "f0403a"})
			P.later(g2, e2, 0.9, func(g3, _e3):
				g3.efx("enju-seal", x, y, {"sc": 1.1, "a": 1.0})
				var off: float = g3.rng.randf() * TAU
				for i in 10:
					var a: float = off + i * TAU / 10.0
					g3.shoot(x + cos(a) * 16.0, y + sin(a) * 16.0, a, 60.0, "seal:red", {"ghost": 0.12})))

## 나찰 · 피의 연꽃: 기체 양옆 위에 꽃봉오리 표식이 맺힌 뒤 피어나며 꽃잎 고리
static func _x_rakshasa(g, e, at: Vector2) -> void:
	g.efx("efx-underworld-claw", at.x, at.y, {"rot": _aim_from(g, at), "a": 0.9})
	for k in 2:   # 가까운 둘이 피고, 이어 바깥 둘
		P.later(g, e, k * 0.55, func(g1, _e1):
			var tp = g1.target_for(at.x, at.y)
			for sx in [-1.0, 1.0]:
				var x: float = clamp(tp.x + sx * (52.0 + k * 40.0), 16.0, g1.W - 16.0)
				var y: float = clamp(tp.y - 40.0 - k * 34.0 - g1.rng.randf() * 30.0, 140.0, g1.H - 40.0)
				g1.efx("efx-gather-pink", x, y, {"sp": 0.5})
				P.mark(g1, x, y, 1.0, "petal:pink", func(g2, mx, my):
					g2.efx("efx-underworld-lotus", mx, my, {"sc": 1.0, "a": 0.9})
					P.ring_at(g2, mx, my, 8, 54.0, 0.2, "rice:red", {"ghost": 0.15}), false))

# ── 태양의 사막
## 모래 정령 소녀 · 회오리: 기체 높이 근처에 모래 흐름(가로 예고선) → 물결치며 가로지르는 모래, 셋에 하나는 멈췄다 기체를 노린다
## 마이트 · 판결의 석판: 균열 너머에서 보랏빛 석판이 떠올라 앙크(산다)|✕(판결)를 새긴다. 앙크는 기체 반대쪽 반이라 옮겨야 한다.
## ✕ 쪽 반에 예고 띠(1.0초) → 석판이 번쩍이는 순간(1.3초) 그 반에 판결의 빛
static func _x_maite(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var doom_left: bool = tp.x < g.W / 2
	g.efx("maite-tablet-nihil", at.x, at.y + 62.0, {"flip": doom_left, "a": 1.0})
	var cx: float = g.W * 0.25 if doom_left else g.W * 0.75
	P.later(g, e, 0.3, func(g2, _e2):
		g2.beam(cx, -10.0, P.DOWN, {"warn": 1.0, "life": 0.4, "width": g2.W / 2.0 - 2.0, "len": g2.H + 20.0, "color": "c8a0ff"}))

static func _x_sandspirit(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 60.0, 170.0, g.H - 30.0)
	var left: bool = g.rng.randf() < 0.5
	var x: float = -6.0 if left else g.W + 6.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 16.0, "e8c070", 300.0)
	P.later(g, e, 0.9, func(g2, e2):
		g2.efx("efx-desert-dust", 6.0 if left else g2.W - 6.0, y, {"sc": 1.2})
		for j in 14:
			P.later(g2, e2, j * 0.05, func(g3, _e3):
				var o := {"wa": 0.35, "wf": 5.0}
				if j % 3 == 1: o = {"halt": 0.9 + j * 0.05, "hold": 0.6, "halt_aim": true}
				g3.shoot(x, y + sin(j * 0.8) * 10.0, a, 120.0, "grain:gold", o)))

## 네페르 · 일식: 균열 너머 검은 태양이 떠오르는 동안 네 갈래 광선 예고 → 광선 (기체 쪽은 가운데가 비어 있다) + 모래 고리
static func _x_nefer(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	g.efx("efx-desert-eclipse", at.x, at.y, {"sc": 1.1, "sp": 0.82 / 1.0})
	for off in [-1.05, -0.35, 0.35, 1.05]:
		g.beam(at.x, at.y, a + off, {"warn": 1.0, "life": 0.5, "width": 9.0, "color": "ffd24a"})
	P.later(g, e, 1.0, func(g2, _e2): P.ring_at(g2, at.x, at.y, 12, 58.0, g2.rng.randf() * TAU, "grain:gold", {"ghost": 0.15}))

## 전갈 수인 · 독침: 붉은 조준선 → 그 줄로 빠른 독침 셋
static func _x_scorpion(g, e, at: Vector2) -> void:
	for k in 3:   # 세 번, 그때마다 기체를 다시 겨눈다. 가운데 줄 양옆으로 느린 모래알이 갈라진다
		P.later(g, e, k * 0.45, func(g1, e1):
			var a: float = _aim_from(g1, at)
			P.warn_line(g1, at.x, at.y, a, 0.65, 3.0, "ff5a5a", 520.0)
			P.later(g1, e1, 0.65, func(g2, e2):
				g2.efx("efx-desert-sting", at.x, at.y, {"rot": a})
				for s in [-1.0, 1.0]: g2.shoot(at.x, at.y, a + s * 0.32, 96.0, "grain:gold")
				for j in 3: P.later(g2, e2, j * 0.09, func(g3, _e3): g3.shoot(at.x, at.y, a, 230.0, "pin:gold"))))

# ── 도깨비 달밤 장터
## 그슨대 · 뒤따르는 가시: 2.5초·2초·1.5초 전에 지나간 자리에 그림자가 고였다가(표식) 가시가 위로 솟는다
static func _x_gseundae(g, e, at: Vector2) -> void:
	var tr: Array = e.v.get("xtr", [])
	if tr.size() < 6: return
	for i in 3:
		var p: Vector2 = tr[maxi(0, tr.size() - 10 + i * 2)]
		g.efx("efx-dokkaebi-shade", p.x, p.y + 6.0, {"under": true, "a": 0.95})
		P.mark(g, p.x, p.y, 0.9 + i * 0.2, "void:violet", func(g2, x, y):
			for j in 5: g2.shoot(x, y, -P.DOWN + (float(j) / 4.0 - 0.5) * 1.6, 74.0, "void:violet", {"ghost": 0.12}), false)

## 메아리 · 메아리 발자국: 균열 앞에 보랏빛 종이 탈이 웃고, 기체가 3초~0.75초 전에 지나온 길에 범 발자국이 흐리게 찍힌다 →
## 오래된 자리부터 차례로 밟히며(울림) 하나 걸러 길 양옆으로 느린 혼 둘. 제자리에 서 있었으면 그 자리 둘레를 빙 둘러 밟고 혼이 가운데로 모인다
static func _x_meari(g, e, at: Vector2) -> void:
	g.efx("meari-mask-nihil", at.x, at.y + 4.0, {"dur": 2.2, "a": 0.95})
	var tr: Array = e.v.get("xtr", [])
	var pts: Array = []
	for i in maxi(0, tr.size() - 2):
		if pts.is_empty() or tr[i].distance_to(pts[-1]) >= 12.0: pts.append(tr[i])
	var ring := pts.size() < 4
	if ring:
		var tp = g.target_for(at.x, at.y)
		var c := Vector2(clamp(tp.x, 30.0, g.W - 30.0), clamp(tp.y, 140.0, g.H - 30.0))
		pts = []
		for i in 8: pts.append(c + Vector2(cos(i * TAU / 8.0), sin(i * TAU / 8.0)) * 30.0)
	for i in pts.size():
		var q: Vector2 = pts[i]
		var ang: float = (pts[(i + 1) % pts.size()] - q).angle() if (ring or i < pts.size() - 1) else (q - pts[i - 1]).angle()
		var show: float = i * 0.03
		var act: float = 0.95 + i * 0.09
		var side: bool = i % 2 == 0
		var cq: Vector2 = pts[0].lerp(pts[4], 0.5) if ring else Vector2.ZERO
		P.later(g, e, show, func(g2, _e2):
			g2.shoot(q.x, q.y, ang, 0.0, "print:white", {"ghost": act - show, "fuse": act - show + 0.3, "nopop": true, "on_fuse": func(g3, b):
				if ring: g3.shoot(b.x, b.y, (cq - Vector2(b.x, b.y)).angle(), 60.0, "soul:white", {"ghost": 0.1})
				elif side:
					for sd in [-1.0, 1.0]: g3.shoot(b.x, b.y, ang + sd * PI / 2.0, 40.0, "soul:white", {"ghost": 0.1})}))
		P.later(g, e, act, func(g2, _e2): g2.efx("meari-step-nihil", q.x, q.y + 2.0, {"a": 0.95}))

## 홍란 · 나와라 뚝딱: 금·은 주머니가 기체 앞 두 자리로 날아가 자리를 잡고(날아가는 동안 흐림) 깜빡이다 터진다.
## 금은 느린 엽전 고리, 은은 기체를 노리는 엽전 셋
static func _x_hongran(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var gl: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	e.v.xh = e.v.get("xh", 0) + 1
	var tag := "nxh%d" % e.v.xh
	g.efx("efx-dokkaebi-club", at.x, at.y, {"a": 0.9})
	for sd in [-1.0, 1.0]:
		var gold: bool = sd == gl
		var q := Vector2(clamp(tp.x + sd * 54.0, 16.0, g.W - 16.0), clamp(tp.y - 76.0, 120.0, g.H - 80.0))
		var dv: Vector2 = q - at
		var pop: Callable
		if gold:
			pop = func(g2, b):
				g2.efx("efx-dokkaebi-poof-gold", b.x, b.y, {"sc": 1.2})
				P.ring_at(g2, b.x, b.y, 12, 52.0, g2.rng.randf() * TAU, "coin:gold")
		else:
			pop = func(g2, b):
				g2.efx("efx-dokkaebi-poof-blue", b.x, b.y, {"sc": 1.2})
				var p = g2.target_for(b.x, b.y)
				var a: float = atan2(p.y - b.y, p.x - b.x)
				for k in 3: g2.shoot(b.x, b.y, a + (k - 1) * 0.16, 128.0, "coin:silver")
		g.shoot(at.x, at.y, dv.angle(), dv.length() * 1.7, "big:gold" if gold else "big:blue",
			{"acc": -1.7, "max": 0.0, "tag": tag, "fuse": 1.7, "on_fuse": pop, "ghost": 0.9})
	P.later(g, e, 1.25, func(g2, _e2): g2.morph(tag, {"blink": 0.45}))

## 그슨새 · 검은 깃 바람: 날갯짓과 함께 깃털 부채가 균열 앞에 맺혔다가 날아간다
static func _x_gseusae(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	g.efx("efx-dokkaebi-feathers", at.x, at.y, {"rot": a})
	for k in 3:   # 세 번 날갯짓: 깃 사이가 번갈아 어긋난다
		P.later(g, e, k * 0.5, func(g2, _e2):
			for i in 7 + k % 2: P.charged(g2, at.x, at.y, a + (i - (6 + k % 2) / 2.0) * 0.17, 112.0, "rice:violet", 0.55 + absf(i - 3) * 0.04, {"no_fx": true}))

# ── 오로라 빙하 성채
## 스카디 · 저격: 균열 너머에서 보랏빛 조준경이 기체 자리에 내려앉아 조여 들고 조준선 → 잠긴 자리에 저격 화살이 꽂혀 얼음꽃.
## 반 박자 뒤 다시 한 번 (그때의 기체 자리). 표적이 잠기면 비켜나면 된다
static func _x_skadi(g, e, at: Vector2) -> void:
	for i in 3:
		P.later(g, e, i * 0.6, func(g2, e2):
			var tp = g2.target_for(at.x, at.y)
			var q := Vector2(clampf(tp.x, 10.0, g2.W - 10.0), clampf(tp.y, 120.0, g2.H - 10.0))
			var a: float = atan2(q.y - at.y, q.x - at.x)
			var dist: float = at.distance_to(q)
			g2.efx("skadi-lock-nihil", q.x, q.y, {"sp": 0.8 / 0.85, "a": 1.0})
			P.warn_line(g2, at.x, at.y, a, 0.85, 2.0, "c8a8ff", dist + 6.0)
			P.later(g2, e2, 0.85, func(g3, _e3):
				g3.shoot(at.x, at.y, a, 540.0, "arrow:white", {"fuse": dist / 540.0, "nopop": true, "on_fuse": func(g4, b):
					g4.efx("skadi-bloom", b.x, b.y, {"col": "e0d0ff", "a": 1.0})
					P.ring_at(g4, b.x, b.y, 6, 46.0, g4.rng.randf() * TAU, "shard:violet", {"ghost": 0.1})})))

## 빙하 고래 수인 · 물기둥: 기체 자리 아래에서 위로 넓은 예고 띠 → 물기둥이 솟고, 물보라 방울이 둥글게 흩어진다
static func _x_whale(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var x: float = clamp(tp.x, 14.0, g.W - 14.0)
	var y: float = clamp(tp.y - 50.0, 150.0, g.H - 60.0)
	g.efx("efx-aurora-splash", at.x, at.y, {"sc": 0.9})
	g.efx("efx-layer-whale-whirl", x, g.H - 30.0, {"sc": 0.5, "a": 0.8, "under": true})
	g.beam(x, g.H + 10.0, -P.DOWN, {"warn": 1.0, "life": 0.45, "width": 18.0, "color": "7ad0ff", "len": 560.0})
	P.later(g, e, 1.0, func(g2, _e2):
		g2.efx("efx-aurora-splash", x, y)
		P.ring_at(g2, x, y, 8, 48.0, 0.0, "dew:silver", {"ghost": 0.2}))

## 시그리 · 빙창: 기체 위로 세로 예고선 → 창 광선. 창이 지나간 줄에서 얼음 조각이 양옆으로 퍼진다 (위아래로 엇갈려 틈이 생긴다)
static func _x_sigri(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var x: float = clamp(tp.x, 12.0, g.W - 12.0)
	var ty: float = tp.y
	g.beam(x, -10.0, P.DOWN, {"warn": 1.0, "life": 0.3, "width": 10.0, "color": "9ae8ff", "len": 520.0})
	P.later(g, e, 0.6, func(g1, e1):   # 반 박자 뒤 비켜난 자리에 한 자루 더 (조각 없이)
		var t2 = g1.target_for(at.x, at.y)
		var x2: float = clamp(t2.x, 12.0, g1.W - 12.0)
		g1.beam(x2, -10.0, P.DOWN, {"warn": 1.0, "life": 0.3, "width": 10.0, "color": "9ae8ff", "len": 520.0})
		P.later(g1, e1, 1.0, func(g2, _e2): g2.efx("efx-aurora-lance", x2, clamp(ty - 120.0, 60.0, g2.H), {"rot": P.DOWN, "sc": 1.3})))
	P.later(g, e, 1.0, func(g2, _e2):
		g2.efx("efx-aurora-lance", x, clamp(ty - 120.0, 60.0, g2.H), {"rot": P.DOWN, "sc": 1.3})
		for i in 8:
			var y: float = 110.0 + i * 46.0
			var s: float = 1.0 if i % 2 == 0 else -1.0
			g2.shoot(x, y, (0.0 if s > 0 else PI) + 0.25 * s, 44.0, "crystal:cyan", {"ghost": 0.2})
			g2.shoot(x, y + 23.0, (PI if s > 0 else 0.0) - 0.25 * s, 44.0, "crystal:cyan", {"ghost": 0.2}))

## 설인 소녀 · 고드름: 하늘 위 한 줄에 고드름이 맺히고(흐림) 기체에서 먼 것부터 차례로 떨어진다
static func _x_yeti(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	g.efx("efx-aurora-snow", at.x, at.y, {"a": 0.8})
	var off: float = 10.0 + g.rng.randf() * 40.0
	var x := off
	while x < g.W - 6.0:
		var t: float = 0.9 + (1.0 - absf(x - tp.x) / g.W) * 0.6
		P.charged(g, x, 104.0, P.DOWN, 22.0, "crystal:blue", t, {"acc": 2.0, "max": 170.0, "no_fx": true})
		if x + 23.0 < g.W - 6.0: P.charged(g, x + 23.0, 92.0, P.DOWN, 22.0, "crystal:cyan", t + 0.7, {"acc": 2.0, "max": 170.0, "no_fx": true})   # 사이사이로 둘째 줄
		x += 46.0

# ── 용암 용의 둥지
## 아우렐리아 · 거울 금화: 균열과 기체 사이에 보랏빛 거울 금화가 떠올라 돈다. 균열 → 금화 → 기체로 꺾이는 빛 길을 예고(0.95초)하고
## 빛이 꺾여 나간다. 반 박자 뒤 반대쪽에 금화 하나 더 (그때의 기체 자리). 반사 뒤 금화는 보석 몇 알로 부서진다
static func _x_aurelia(g, e, at: Vector2) -> void:
	for i in 3:
		P.later(g, e, i * 0.55, func(g2, e2):
			var tp = g2.target_for(at.x, at.y)
			var sd: float = (1.0 if tp.x < g2.W / 2.0 else -1.0) * (1.0 if i % 2 == 0 else -1.0)
			var q := Vector2(clampf(tp.x + sd * 70.0, 20.0, g2.W - 20.0), clampf(tp.y - 90.0, 120.0, g2.H - 120.0))
			var a_in: float = (q - at).angle()
			var a_out: float = atan2(tp.y - q.y, tp.x - q.x)
			g2.efx("aurelia-coin-nihil", q.x, q.y, {"dur": 1.1, "a": 1.0})
			g2.beam(at.x, at.y, a_in, {"warn": 0.95, "life": 0.3, "width": 6.0, "len": at.distance_to(q), "color": "c8a0ff"})
			g2.beam(q.x, q.y, a_out, {"warn": 0.95, "life": 0.3, "width": 6.0, "len": 600.0, "color": "e8d8ff"})
			P.later(g2, e2, 0.95, func(g3, _e3):
				g3.efx("aurelia-glint", q.x, q.y, {"col": "e0c8ff", "a": 1.0})
				P.ring_at(g3, q.x, q.y, 5, 44.0, a_out + 0.6, "gem:white", {"ghost": 0.12})))

## 화산 거북 수인 · 연쇄 분화: 균열에서 기체 쪽으로 연기 표식이 차례로 맺히고, 맺힌 차례대로 분화한다
static func _x_turtle(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	for i in 3:
		var q: Vector2 = at.lerp(Vector2(tp.x, tp.y), 0.5 + i * 0.22)
		q.y = clamp(q.y, 120.0, g.H - 30.0)
		g.efx("efx-dragon-ash", q.x, q.y, {"a": 0.8})
		P.mark(g, q.x, q.y, 0.8 + i * 0.35, "flame:red", func(g2, x, y):
			g2.efx("efx-dragon-erupt", x, y, {"sc": 0.9})
			P.ring_at(g2, x, y, 8, 60.0, i * 0.4, "flame:red", {"ghost": 0.1}), false)

## 이그나 · 화염 숨결: 균열 앞에 불길이 일렁이며 첫 방향에 예고선 → 고개를 돌리듯 불길이 한쪽에서 반대쪽으로 쓸고 간다
static func _x_igna(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	var s: float = 1.0 if at.x < g.W / 2 else -1.0
	var arc := 0.85
	g.efx("efx-dragon-maw", at.x, at.y + 4.0, {"dur": 1.7, "a": 0.9, "sc": 1.3})
	P.warn_line(g, at.x, at.y, a + s * arc, 0.55, 4.0, "ff9a3a", 320.0)
	var n := 14
	for i in n * 2 - 1:   # 갔다가 되돌아온다 (돌아올 때는 조금 느린 불길)
		P.later(g, e, 0.55 + i * 0.065, func(g2, _e2):
			var u: float = float(i if i < n else (n - 1) * 2 - i) / (n - 1)
			g2.shoot(at.x, at.y + 4.0, a + s * arc * (1.0 - 2.0 * u), 112.0 if i < n else 92.0, "flame:orange" if i < n else "flame:gold"))

## 불사조 수인 · 불사조 새끼: 균열 너머에서 날개를 털면 깃털 부채가 맺혔다 날아가고, 불씨에서 깨어난 새끼 둘이 균열 밖으로 날아 나온다
## (새끼는 용의 둥지의 졸개 그대로: 잡을 수 있고, 예고 뒤 세 갈래 불꽃을 뱉는다. 수명이 짧다)
static func _x_phoenix(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	g.efx("efx-dragon-wings", at.x, at.y, {"sc": 1.1})
	for i in 7: P.charged(g, at.x, at.y, a + (float(i) / 6.0 - 0.5) * 1.0, 118.0, "flame:gold", 0.55, {"no_fx": true})
	if _count(g, "chick") >= 3 or not g.summon_ok(): return
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var to := Vector2(clamp(at.x + s * 46.0, 24.0, g.W - 24.0), at.y + 90.0 + i * 20.0)
		var f = g.spawn_enemy("chick", at.x, at.y + 6.0, "hold", "dragon")
		f.v = {"by": at.y + 6.0, "life": NX_SUM.life, "to": to, "ph": g.rng.randf() * TAU}
		f.cd["f"] = 1.4 + i * 0.4
		g.efx("efx-dragon-ash", at.x, at.y + 6.0, {"a": 0.8})

## 메아리가 불러낸 졸개 (그 세계의 졸개 정의를 그대로 쓴다). 수명·수 제한 (임시값)
const NX_SUM := {"life": 7.0}

static func _count(g, key: String) -> int:
	var n := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == key: n += 1
	return n

# ── 별의 도서관
## 뱀 수인 · 꼬리 휩쓸기: 기체 높이에 넓은 가로 띠(예고) → 한쪽에서 낮게 쓸고 지나가는 물결 탄줄
static func _x_serpent(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var y: float = clamp(tp.y, 200.0, g.H - 20.0)
	var left: bool = at.x > g.W / 2
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 26.0, "60c080", 300.0)
	P.later(g, e, 0.9, func(g2, _e2):
		g2.efx("efx-library-scales", x, y, {"rot": a, "a": 0.8})
		for j in 8: g2.shoot(x, y - 12.0 + j * 3.4, a, 110.0 - j * 4.0, "rice:green", {"wa": 0.25, "wf": 5.0}))

## 아스트레아 · 별자리 색인: 기체 둘레에 별 다섯이 차례로 반짝이며 자리 잡고, 별 사이에 점선 예고 → 선분 광선.
## 별자리는 열린 고리라 한쪽으로 빠져나간다. 별은 다 그어진 뒤 작은 글자로 흩어진다
static func _x_astrea(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var r := 74.0
	var rot: float = g.rng.randf() * TAU
	var pts: Array = []
	for i in 5:
		var a: float = rot + i * TAU * 0.8 / 4.0
		pts.append(Vector2(clamp(tp.x + cos(a) * r, 8.0, g.W - 8.0), clamp(tp.y + sin(a) * r, 110.0, g.H - 8.0)))
	var T := 1.15
	for i in pts.size():
		var p: Vector2 = pts[i]
		g.efx("efx-library-star", p.x, p.y, {"sp": 0.9})
		P.mark(g, p.x, p.y, T + 0.15, "star:gold", func(g2, x, y):
			g2.efx("efx-layer-noel-twinkle-violet", x, y)
			for j in 3: g2.shoot(x, y, rot + j * TAU / 3.0, 40.0, "glyph:violet", {"ghost": 0.1}), false)
		if i > 0:
			var q: Vector2 = pts[i - 1]
			g.beam(q.x, q.y, (p - q).angle(), {"warn": T + i * 0.04, "life": 0.3, "width": 3.0, "color": "c8b0ff", "len": q.distance_to(p)})

## 문어 수인 · 펼친 마법서: 균열 너머 촉수가 마법서 세 권을 균열 밖으로 펼쳐 띄운다. 책은 도서관의 졸개 그대로(잡을 수 있다)라
## 저마다 마법진을 띄운 뒤 부채·고리·조준 중 제 탄을 쏜다. 메아리의 책은 일찍 덮인다
static func _x_octopus(g, e, at: Vector2) -> void:
	if _count(g, "book") >= 3 or not g.summon_ok(): return
	var offs := [Vector2(-44.0, 40.0), Vector2(0.0, 58.0), Vector2(44.0, 40.0)]
	for i in 3:
		var q: Vector2 = at + offs[i]
		q.x = clamp(q.x, 14.0, g.W - 14.0)
		g.efx("efx-library-sigil", q.x, q.y, {"sp": 1.2, "a": 0.9})
		var f = g.spawn_enemy("book", at.x, at.y + 6.0, "hold", "library")
		f.v = {"by": at.y + 6.0, "life": NX_SUM.life, "to": q, "slot": i, "kind": i}
		f.cd["f"] = 0.9 + i * 0.25

## 아스모 · 잉크 웅덩이: 균열 앞에 사슬 마도서가 보랏빛으로 펼쳐지고, 잉크 덩이 둘이 포물선으로 날아와(0.9초, 떨어질 자리에 윤곽이 조여 든다)
## 기체 자리와 그 옆에 보랏빛 웅덩이가 된다(물보라 여덟, 2.4초). 웅덩이 그림은 draw_fx 가 asmo.gd 의 draw_marks 로 그린다 (asmo.gd 의 echo)
static func _x_asmo(g, e, at: Vector2) -> void:
	ASM.echo(g, e, at)

# ── 세계수의 숲
## 멜리사 · 벌집판: 균열 너머에서 보랏빛 "오~호호호" 가 울리고, 기체 둘레 9 × 4 칸 벌집판에 웃음 박자마다 위 띠부터 보랏빛 꿀이
## 흐리게 차오른다(1.45초에 굳어 맞기 시작, 0.5초 뒤 터짐). 빈 칸이 안전하고, 기체가 선 칸은 늘 찬다 (melissa.gd 의 echo)
static func _x_melissa(g, e, at: Vector2) -> void:
	load("res://game/content/worlds/melissa.gd").echo(g, e, at)

## 버섯 지휘자 소녀 · 꼬마 버섯: 균열 너머 지휘봉이 박자를 짚으면 기체 둘레 세 곳에 꼬마 버섯(숲의 졸개 그대로)이 돋는다.
## 네 박을 센 뒤 포자로 터지고, 그 전에 잡으면 터지지 않는다
static func _x_mushroom(g, e, at: Vector2) -> void:
	g.efx("efx-forest-spore-violet", at.x, at.y, {"sc": 0.8, "a": 0.8})
	var n: int = mini(3, 6 - _count(g, "sprout")) if g.summon_ok() else 0
	var tp = g.target_for(at.x, at.y)
	var rot: float = g.rng.randf() * TAU
	for i in n:
		var a: float = rot + i * TAU / 3.0
		var x: float = clamp(tp.x + cos(a) * 74.0, 12.0, g.W - 12.0)
		var y: float = clamp(tp.y + sin(a) * 60.0, 120.0, g.H * 0.66)
		if Vector2(x - tp.x, y - tp.y).length() < 44.0:   # 화면 끝에 눌려 기체 곁에 돋으면 반대편으로
			x = clamp(tp.x - cos(a) * 74.0, 12.0, g.W - 12.0)
			y = clamp(tp.y - absf(sin(a)) * 60.0 - 30.0, 110.0, g.H * 0.66)
		g.efx("efx-forest-sprout", x, y + 6.0)
		var f = g.spawn_enemy("sprout", x, y, "hold", "forest")
		f.v = {"by": y, "life": 3.5}

## 실바 · 꽃바람: 균열에서 꽃잎 고리가 퍼졌다가 멈춰 깜빡이고, 아래로 흩날리며 떨어진다
static func _x_silva(g, e, at: Vector2) -> void:
	e.v.xv = e.v.get("xv", 0) + 1
	var tag := "nxv%d" % e.v.xv
	g.efx("efx-forest-petals", at.x, at.y, {"a": 0.9})
	P.ring_at(g, at.x, at.y, 24, 100.0, g.rng.randf() * TAU, "petal:pink", {"acc": -1.6, "max": 0.0, "tag": tag, "ghost": 0.3})
	P.later(g, e, 1.1, func(g2, _e2): g2.morph(tag, {"blink": 0.35}))
	P.later(g, e, 1.45, func(g2, _e2): g2.morph(tag, {"ang": P.DOWN, "sp": 30.0, "acc": 0.5, "max": 70.0, "ntag": ""}))

## 갑충 기사 · 돌진: 균열에서 기체 쪽으로 곧은 예고선 → 잎 줄기가 돌진하듯 그 줄을 꿰뚫고, 지나간 자리에 잎이 남아 옆으로 흩어진다
static func _x_beetle(g, e, at: Vector2) -> void:
	var a: float = _aim_from(g, at)
	P.warn_line(g, at.x, at.y, a, 0.9, 10.0, "8ad060", 600.0)
	P.later(g, e, 0.9, func(g2, _e2):
		g2.efx("efx-forest-leaves", at.x, at.y, {"rot": a})
		for j in 6: g2.shoot(at.x, at.y, a, 230.0 - j * 12.0, "leaf:green"))
	for i in 6:
		var dd: float = 60.0 + i * 56.0
		var x: float = at.x + cos(a) * dd
		var y: float = at.y + sin(a) * dd
		if x < 4.0 or x > g.W - 4.0 or y > g.H - 4.0: break
		var s: float = 1.0 if i % 2 == 0 else -1.0
		P.later(g, e, 0.9 + dd / 230.0, func(g2, _e2): g2.shoot(x, y, a + s * PI / 2.0, 32.0, "leaf:orange", {"ghost": 0.25}))

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 양쪽에서 각자. 메아리 일정이 시간으로 정해져 있어 같은 그림이 된다)
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.dead: return
	ASM.draw_marks(c, g)   # 아스모 메아리의 잉크 웅덩이 (표시 광선 "x-asmo-…")
	VAL.draw_marks(c, g)   # 발레리 메아리의 균열 길 ("x-vl-crack")
	LOK.draw_fx(c, g, e)   # 로키 메아리의 거인의 손 ("x-lk-hand")
	KRM.draw_marks(c, g)   # 크림힐트 메아리의 가시 줄 ("x-kr-crack")
	BGS.draw_marks(c, g)   # 불가사리 메아리의 한 입 ("x-bg-bite")
	if e.state == "shift":
		_draw_portal_ghosts(c, g, e)
		return
	if e.state != "fight" or e.phase < 1: return
	var tm: float = e.pt if g.auth else e.st
	if e.phase >= 3:
		FLOOR.draw_fx(c, g, _draw_echo, echo_at)
		return
	for j in 2:   # 둘째는 3페이즈에 반대쪽에서 lag 초 늦게 함께 나오는 보스
		var r: Array = echo_k(e, tm - j * NX.lag)
		if r[0] < 0: continue
		var src: Array = echo_src(e, r[0]) if j == 0 else echo_pair(e, r[0])
		if src.is_empty(): continue
		var w = load(INDEX).world(src[0])
		if w: _draw_echo(c, g, w.bg, src[1], echo_at(g, r[0] + j), r[1])

## 메아리 하나: 작은 균열이 세로로 벌어지고 그 너머에 보스의 그림자가 비쳐 공격 모션을 한 번 한다. u 는 시전 시각에서 지난 초
static func _draw_echo(c: CanvasItem, g, bgc: Array, bid: String, q: Vector2, u: float) -> void:
	var kl: float = clampf((u + NX.open) / 0.45, 0.0, 1.0) * clampf((NX.life - u) / 0.6, 0.0, 1.0)
	var ka: float = clampf((u + NX.open - 0.15) / 0.5, 0.0, 1.0) * clampf((NX.life - 0.5 - u) / 0.8, 0.0, 1.0)
	if kl <= 0.0: return
	_lens(c, g, q + Vector2(0.0, 6.0), 44.0 * kl + 4.0, 19.0 * kl, bgc, kl)
	if ka > 0.0: _ghost(c, g, bid, q, ka, Color(bgc[3]), u + 0.2, 1.0)
	# 시전하는 순간 균열에서 그 세계의 빛 고리가 퍼진다
	if u >= 0.0 and u < 0.5:
		var kr: float = u / 0.5
		D.ring(c, q + Vector2(0.0, 6.0), 10.0 + kr * 46.0, Color(bgc[3]), 1.0 - kr, 0.0, TAU, 2.0)

## 세로로 벌어진 렌즈 모양 균열: 속은 그 세계의 하늘빛, 가장자리는 세계의 빛 + 흰 심지
static func _lens(c: CanvasItem, g, ctr: Vector2, L: float, wd: float, bgc: Array, a: float) -> void:
	var cE := Color(bgc[3])
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var v: float = -1.0 + 2.0 * i / n
		var jit: float = sin(i * 12.9898 + floorf(g.time * 12.0) * 0.7) * 1.5
		var hw: float = wd * sqrt(max(0.0, 1.0 - v * v)) + 0.5
		left.append(ctr + D.off + Vector2(-hw + jit, v * L))
		right.append(ctr + D.off + Vector2(hw + jit, v * L))
	if wd > 1.0:
		var poly := left.duplicate()
		for i in range(n, -1, -1): poly.append(right[i])
		c.draw_colored_polygon(poly, Color(Color(bgc[1]), 0.92 * a))
		var inner := PackedVector2Array()
		for p in poly: inner.append(ctr + D.off + (p - ctr - D.off) * Vector2(0.5, 0.85))
		c.draw_colored_polygon(inner, Color(Color(bgc[2]), 0.9 * a))
	c.draw_polyline(left, Color(cE, 0.9 * a), 2.0)
	c.draw_polyline(right, Color(cE, 0.9 * a), 2.0)
	c.draw_polyline(left, Color(1, 1, 1, 0.8 * a), 1.0)
	c.draw_polyline(right, Color(1, 1, 1, 0.8 * a), 1.0)
	var gl := Color(cE.r * 0.4 * a, cE.g * 0.4 * a, cE.b * 0.4 * a)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(left, gl, 6.0)
		c2.draw_polyline(right, gl, 6.0))

## 보스의 그림자: 그 세계의 빛으로 물든 윤곽 위에 본모습이 옅게 비친다. t 는 공격 모션을 시작한 뒤 지난 초 (음수면 대기)
static func _ghost(c: CanvasItem, g, bid: String, q: Vector2, a: float, col: Color, t: float, sc: float) -> void:
	if not g.A.bosses.has(bid): return
	var B: Dictionary = g.A.bosses[bid].sheet
	var an: Dictionary = B.meta.animations
	var nm := "attack" if t >= 0.0 and an.has("attack") else "idle"
	var fl: Array = an[nm].frames
	var i: int = int((t if nm == "attack" else g.time) * float(an[nm].fps))
	var fr: int = int(fl[mini(i, fl.size() - 1) if nm == "attack" else i % fl.size()])
	var src: Rect2 = g.A.boss_src(B, fr)
	var ds: Vector2 = g.A.boss_size(B) * sc
	var dst := Rect2(-ds / 2.0, ds)
	var bob: float = sin(g.time * 2.2) * 1.5
	var at: Vector2 = (q + Vector2(0.0, bob)).round() + D.off
	c.draw_set_transform(at, 0.0, Vector2.ONE)
	# 윤곽은 그 세계의 빛, 속은 본모습이 비친다 (누구의 메아리인지 알아보게 본색을 꽤 살린다)
	for qd in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		c.draw_texture_rect_region(B.white, Rect2(dst.position + qd, dst.size), src, Color(col, 0.55 * a))
	c.draw_texture_rect_region(B.tex, dst, src, Color(col.lerp(Color.WHITE, 0.7), 0.82 * a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D.glow.append([B.white, src, dst, Transform2D(0.0, Vector2.ONE, 0.0, at), Color(col.r * 0.45 * a, col.g * 0.45 * a, col.b * 0.45 * a)])

## 차원을 여는 동안(페이즈 전환): 벌어진 균열 속에 그 세계의 보스들 그림자가 떠오르고, 다 열릴 무렵 셋이 함께 공격 모션을 한다
static func _draw_portal_ghosts(c: CanvasItem, g, e) -> void:
	if g.portal <= 0.3 or g.boss != e: return
	var ids: Array = SRC.get(g.portal_id, [])
	for h in FLOOR.SRC: if h[0] == g.portal_id: ids = [h[1]]   # 4페이즈: 처음 열리는 히든 보스 하나가 가운데에
	if ids.is_empty(): return
	var w = load(INDEX).world(g.portal_id)
	if w == null: return
	var k: float = g.portal
	var ctr := Vector2(e.x, e.y + 10.0)
	# 대표 보스(둘째)가 가운데 가장 크게, 나머지는 양옆 아래, 그 아래 가운데에서 차례로 떠오른다
	var spots := [Vector2(-64.0, 214.0), Vector2(0.0, 170.0), Vector2(64.0, 214.0), Vector2(0.0, 252.0)]   # 세계 이름 글자(196~210) 아래
	var order := [1, 0, 2, 3]
	if ids.size() == 1:
		ids = [ids[0], ids[0]]
		order = [1]
	for j in mini(ids.size(), order.size()):
		var i: int = order[j]
		var k0: float = 0.32 + j * 0.08
		var pa: float = clampf((k - k0) / 0.18, 0.0, 1.0) * clampf((0.97 - k) / 0.12, 0.0, 1.0)
		if pa <= 0.0: continue
		var rise: float = (1.0 - clampf((k - k0) / 0.3, 0.0, 1.0)) * 18.0
		var t_atk: float = (k - 0.62) * C_SHIFT if k > 0.62 else -1.0
		_ghost(c, g, ids[i], ctr + spots[i] + Vector2(0.0, rise), pa * (1.0 if i == 1 else 0.8), Color(w.bg[3]), t_atk, 1.05 if i == 1 else 0.82)

## 차원을 여는 동안 보스 뒤에 그리는 것: 하늘이 그 세계의 빛으로 물들고, 균열에서 빛줄기와 그 세계의 탄 모양(그림만)이 쏟아지며,
## 다 열리는 순간(0.8) 그 세계의 빛으로 번쩍인다
const C_SHIFT := 2.4   # cfg.BOSS.shift 와 같게 (그림의 모션 시간 계산용)

static func draw_back_fx(c: CanvasItem, g, e) -> void:
	LOK.draw_back(c, g, e)   # 로키 메아리의 손 그림자
	if e.state == "fight" and e.phase >= 3: FLOOR.draw_back(c, g, e, _lens, _ghost)
	if e.state != "shift" or g.portal <= 0.0 or g.boss != e: return
	var w = load(INDEX).world(g.portal_id)
	if w == null: return
	var k: float = g.portal
	var cE := Color(w.bg[3])
	var ctr := Vector2(e.x, e.y + 10.0)
	# 하늘 물들기 + 열리는 순간의 번쩍임
	var wash: float = 0.14 * clampf((k - 0.2) / 0.5, 0.0, 1.0) * clampf((1.0 - k) / 0.15, 0.0, 1.0)
	var fl: float = clampf(1.0 - absf(k - 0.82) / 0.07, 0.0, 1.0)
	c.draw_rect(Rect2(Vector2(-8, -8), Vector2(g.W + 16, g.H + 16)), Color(cE, wash + 0.32 * fl))
	if fl > 0.0:
		var gc := Color(cE.r * 0.5 * fl, cE.g * 0.5 * fl, cE.b * 0.5 * fl)
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_rect(Rect2(0, 0, g.W, g.H), gc))
	if k < 0.28: return
	# 균열에서 퍼지는 빛줄기 (천천히 돈다)
	var ks: float = clampf((k - 0.28) / 0.3, 0.0, 1.0) * clampf((1.0 - k) / 0.2, 0.0, 1.0)
	for i in 12:
		var a: float = i * TAU / 12.0 + g.time * 0.25 + sin(i * 3.7) * 0.2
		var ln: float = (90.0 + 60.0 * sin(i * 5.3 + g.time * 3.0)) * ks + 20.0
		var d := Vector2(cos(a), sin(a))
		D.streak(c, ctr + d * 26.0, ctr + d * (26.0 + ln), cE, 0.45 * ks, 2.0)
	# 쏟아지는 그 세계의 탄 모양 (보기용, 판정 없음)
	var motes: Array = DIM_MOTE.get(w.id, [])
	if motes.is_empty(): return
	for i in 26:
		var q: float = fmod(k * 2.6 + i * 0.137, 1.0)
		var a2: float = i * 2.39996 + 0.4
		var d2 := Vector2(cos(a2), sin(a2) * 0.8 + 0.25)
		var r: float = 18.0 + q * (150.0 + (i % 5) * 20.0)
		var bd = g.A.bullets.get(motes[i % motes.size()])
		if bd == null: continue
		var t: Texture2D = bd.tex
		var al: float = sin(q * PI) * ks
		var pos: Vector2 = (ctr + d2 * r).round()
		c.draw_set_transform(pos + D.off, g.time * 3.0 + i if bd.rot or bd.spin != 0.0 else 0.0, Vector2.ONE)
		c.draw_texture(t, -(t.get_size() / 2.0).round(), Color(1, 1, 1, 0.75 * al))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

var boss := {
	"id": "nihil", "name": "니힐", "title": "균열의 소녀", "color": VIO, "music": "boss-nihil",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (임시값. 합은 96 그대로 두고, 히든 보스들이 나오는 4페이즈에 몰았다)
	"phase_t": [14, 22, 24, 36], "r": 20.0, "score": 30000,
	# 2·3페이즈: 아직 안 지나온 세계 여섯의 차원을 무작위로 골라 셋씩 차례로 연다 (첫 하늘은 페이즈가 바뀌는 무적 시간에, 다음부터는 싸우는 중에 바뀐다).
	# 이름은 "열린 차원 · <세계의 nihil.name>". 4페이즈는 히든 보스들의 하늘 (nihil_floor.gd). 3페이즈부터 곡이 바뀐다
	"dims": DIM_N, "dim_of": dim_of, "dim_tail": dim_tail, "echo_order": echo_order, "dim_now": FLOOR.dim_now,
	"music_phase": {2: "boss-nihil-2"},
	"phase_names": ["균열", "열린 차원", "열린 차원", "공허 개화"], "low_name": "종막",
	"phases": [
		# 1) 균열: 하늘에 금이 가 조각이 갈라져 나가고, 공허를 들이쉬었다 하얀 조각으로 내쉰다
		func(g, e):
			if P.tick(g, e, "c", 1.6):
				g.boss_attack(e)
				crack(g, 9, "shard:violet")
			if P.tick(g, e, "i", 4.2): inhale(g, e, 20)
			if e.v.has("exhale") and e.pt >= e.v.exhale:
				e.v.erase("exhale")
				P.ring(g, e, 22, 64.0, g.rng.randf() * TAU, "shard:white", {"acc": 0.6, "max": 120.0})
				g.efx("efx-rift-exhale", e.x, e.y)   # 이펙트: 하얀 조각으로 내쉰다
			if P.tick(g, e, "r", 2.6): P.ring(g, e, 10, 46.0, e.t, "void:violet")
			if P.tick(g, e, "t", 3.6): tear(g, e),
		# 2) 하늘 셋이 차례로 바뀐다(바탕) + 그 세계 보스들의 메아리 + 느린 공허 고리
		func(g, e):
			if not dim_step(g, e): return
			if P.tick(g, e, "v", 2.4): P.ring(g, e, 14, 48.0, e.t, "void:violet"),
		# 3) 다른 하늘 셋 + 양쪽 균열에서 두 보스의 메아리가 함께 + 하늘의 균열
		func(g, e):
			if not dim_step(g, e): return
			if P.tick(g, e, "c", 2.5): crack(g, 8, "shard:white"),
		# 4) 공허 개화: 히든 보스들의 하늘이 계속 바뀐다. 바닥(체력 12% 아래)에서는 앞서 연 차원의 메아리까지 무작위로 겹친다 (nihil_floor.gd)
		func(g, e): FLOOR.step(g, e, SRC, SOLO, _trail, _echo, echo_at),
	],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"draw_back": func(c, g, e): draw_back_fx(c, g, e),
}
