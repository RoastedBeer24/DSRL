# 히든 구역: 눈먼 가지의 틈 (세계수의 숲이 흔들린 갈래). 히든 보스 균열의 베드르폴니르.
# 원래의 베드르폴니르는 이름 없는 수리(무명객)의 두 눈 사이에 앉은 작은 매다.
# 이 갈래의 베드르폴니르는 균열에 침식되어 수리를 삼키고 그 자리를 대신했다. 모든 미래를 이미 보아 지쳤다(낙망·달관) (docs/STORY.md 7장).
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open): 니힐을 8번 쓰러뜨린 뒤부터.
# 패턴은 '예지를 통한 간파'. 그림말은 하나다: **이 매가 하는 일은 모두, 일어나기 전에 먼저 보인다(미래의 잔상).**
#   탄이 지나갈 길을 옅은 상이 먼저 지나가고(echo), 같은 길로 진짜가 뒤따른다. 눈은 기체가 갈 자리에 먼저 뜨인다.
# 1 본다(길을 읽는다): 잔상 나선 + 갈 자리에 뜨이는 눈과 모여드는 깃 + 갈 자리를 겨눈 선견 사격
# 2 간파(대시를 읽는다): 대시 도착점에 내리꽂히는 발톱 + 실뜨기(든 손과 맞은편 눈에서 뻗은 실이 엮이고, 켜진 뒤 매듭이 실을 타고 내려온다) + 틈이 먼저 보이는 깃 장막
# 3 버릇(자리를 읽는다): 오래 머문 칸이 봉해지고 그 칸의 눈이 갈 자리를 쏜다 + 맞도는 잔상 나선 + 두 눈 (발톱은 계속)
# 4 삼킨 수리(읽기를 그만두고 덮친다): 돌풍이 기체를 밀고 탄까지 휜다 + 날갯짓 초승달 + 수리 그림자의 급강하(길에 남은 칼깃은 바람에 걸려 멎는다)
# 바닥: 모든 미래(운명의 현이 세로·가로로 번갈아 온 화면에 걸린다. 보지 못한 실 한 줄만 비어 있다) + 금빛 눈의 고리
# 모든 공격은 먼저 보인다(잔상, 눈, 발톱 자리, 실, 봉해질 칸, 바람 방향, 그림자, 현).
# 색은 흰빛·보라(균열)·금(삼킨 수리). 수치는 모두 임시값.
# 이펙트는 구워 둔 것(fx/dsrl/vedr-*.js → assets/fx/vedr-*)을 쓴다. 구역·광선 그림은 "x-" 모양 광선을 보고 그리므로 게스트도 같은 그림을 그린다 (ARCHITECTURE '코옵').
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

var id := "rift_forest"
var name := "눈먼 가지의 틈"
var final := true
# 히든 세계: after 보스를 after_n 번 쓰러뜨렸고, 이번 판에 sway 세계를 지나오지 않았으면 갈림길에 나온다 (코옵은 조건 없이)
var hidden := {"after": "nihil", "after_n": 8, "sway": "forest"}
var music := "boss-vedrfolnir_rift"   # 웨이브 없이 바로 보스라 처음부터 보스 곡
var bg := ["04050a", "0b0d1a", "181a30", "b47aff"]
var enemies := {}
# 갈림길 카드 글 (아직 만나지 않았으면 hint, 만난 뒤에는 hint_known). orbs: 틈 둘레를 도는 두 빛의 색
var fork := {"name": "눈먼 가지의 틈", "col": "b47aff", "orbs": ["e8e4ff", "c8a24a"],
	"hint": "지나오지 않은 숲 하나가 흔들린다. 틈 너머 우듬지에는 바람이 없다. 깃 하나 떨어지지 않는다.",
	"hint_known": "수리가 앉던 가지에 흰 매가 홀로 앉아 있다. 이 숲의 끝은 다 보았다면서. 네 실만은 보이지 않는다면서."}

const VIO := "b47aff"     # 균열 보라 (보스 색)
const WHT := "e8e4ff"     # 매의 흰빛
const GOLD := "c8a24a"    # 삼킨 수리의 금빛
const WIND := "7fd8cc"    # 돌풍의 청록 (탄에 없는 색: 흰·금·보라 깃과 헷갈리지 않게)
const INK := Color(0.02, 0.01, 0.06)

const K := {
	# 잔상: 옅은 상이 lead 초 먼저 지나간다. ec_g 초 뒤에는 사라진다(그 전에 화면을 벗어난다)
	"ec_g": 5.0,
	# 잔상 나선: sp_iv 초마다 든 손에서 갈래마다 한 발. 돌며(sp_rot) sp_on 초 쏘고 sp_off 초 쉰다. 쉴 때마다 도는 방향이 바뀐다
	"sp_iv": 0.17, "sp_rot": 0.21, "sp_sp": 76.0, "sp_lead": 0.6,
	# 본다: 기체가 가던 방향으로 fs_lead 초 뒤에 있을 자리(가만히 있으면 지금 자리)에 눈이 fs_warn 초 뜨고,
	#    그 둘레 반지름 fs_r 에서 깃 fs_n 발이 그 자리로 모여들어 지나간다(fs_sp)
	"fs_first": 1.6, "fs_lead": 0.85, "fs_warn": 0.9, "fs_r": 46.0, "fs_n": 8, "fs_sp": 66.0,
	# 선견 사격: 진짜 탄이 닿을 때 기체가 있을 자리를 겨눈 조각. ss_gap 초 간격으로 이어 쏜다
	"ss_gap": 0.13, "ss_sp": 124.0, "ss_lead": 0.45,
	# 간파: 대시를 시작하면 도착점에 발톱 표식이 뜨고 rd_warn 초 뒤(도착하고 조금 뒤) 반지름 rd_r 자리를 찍는다. 한 번 읽은 뒤 rd_cd 초는 쉰다
	"rd_warn": 0.7, "rd_r": 15.0, "rd_life": 0.16, "rd_cd": 0.9, "rd_n": 8, "rd_sp": 58.0,
	# 실뜨기: 든 손(가운데 가닥이 기체가 갈 자리를 지난다)과 맞은편 눈(가닥 사이에 그 자리가 든다)에서 실이 뻗는다.
	#    cr_warn 초 보인 뒤 cr_life 초 켜지고, 이어서 실마다 매듭 cr_bn 개가 실을 타고 내려온다(cr_bsp)
	"cr_gap": 0.2, "cr_warn": 1.0, "cr_life": 0.3, "cr_w": 7.0, "cr_lead": 0.5, "cr_bn": 3, "cr_bgap": 0.15, "cr_bsp": 112.0,
	# 깃 장막: 위에서 내려오는 줄. 틈은 기체에서 vl_far 만큼 떨어진 쪽에 폭 vl_gap. 잔상이 vl_lead 초 먼저 내려온다
	"vl_n": 13, "vl_sp": 62.0, "vl_gap": 48.0, "vl_far": 84.0, "vl_lead": 0.7,
	# 버릇: 아래쪽을 3×3 칸으로 나눠 기체가 머문 시간을 잰다. hb_iv 초마다 가장 오래 머문 칸이 hb_warn 초 예고된 뒤 hb_life 초 봉해진다(닿으면 피해).
	#    봉해진 칸의 눈은 hb_shot 초마다 기체가 갈 자리로 눈동자를 쏜다(잔상 먼저)
	"hb_iv": 5.6, "hb_first": 3.0, "hb_warn": 1.5, "hb_life": 6.2, "hb_top": 194.0, "hb_decay": 0.5, "hb_shot": 1.7, "hb_sp": 72.0, "hb_lead": 0.55,
	# 삼킨 수리: wd_iv 초마다 돌풍. wd_warn 초 예고 뒤 wd_life 초 동안 화면 전체에서 기체를 옆으로 밀고(wd_push), 바람을 타는 탄("w")도 옆으로 흐른다(wd_wx)
	"wd_iv": 6.4, "wd_first": 1.6, "wd_warn": 1.2, "wd_life": 3.2, "wd_push": 38.0, "wd_wx": 40.0, "wf_iv": 0.22, "wf_sp": 112.0,
	#    날갯짓: 두 날개 끝에서 칼깃 wb_n 장이 초승달 꼴로 기체 쪽으로 날아간다
	"wb_iv": 2.8, "wb_first": 0.9, "wb_n": 7, "wb_sp": 90.0, "wb_t": 0.42,
	#    급강하: 기체가 갈 줄(폭 dv_w)로 그림자가 dv_warn 초 먼저 지나가고, 이어 dv_life 초 동안 그 줄이 찍힌다. 찍힌 줄에서 칼깃이 좌우로 번진다(dv_sp, dv_fuse 초 뒤 사라진다)
	"dv_iv": 5.8, "dv_first": 4.2, "dv_warn": 1.05, "dv_life": 0.26, "dv_w": 44.0, "dv_n": 7, "dv_sp": 40.0, "dv_fuse": 4.2,
	# 바닥(체력 12% 아래): 모든 미래. 화면을 fn_n 줄(세로) 또는 fn_m 줄(가로)로 나눈 현이 fn_warn 초 보인 뒤 fn_life 초 켜진다. 한 줄(보지 못한 실)만 비어 있다
	"fn_iv": 3.1, "fn_first": 1.4, "fn_n": 9, "fn_m": 7, "fn_warn": 1.25, "fn_life": 0.45, "fn_top": 116.0, "fnr_iv": 2.1, "fnr_n": 10, "fnr_sp": 44.0,
}

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

## 보이기만 하는 표시 광선 (맞지 않는다. 보스 그리기가 모양을 보고 그린다)
static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": VIO, "style": style}.merged(o, true))

## 실을 쥔 손 (든 손끝)
static func hand(e) -> Vector2:
	return Vector2(e.x + 18.0, e.y - 34.0)

## 키가 큰 그림이라 기본 자리(84)보다 조금 아래에서 좌우로 천천히 흔들린다 (머리가 HUD 에 가리지 않게)
static func sway(g, e) -> void:
	e.v.pos = Vector2(g.W / 2 + sin(e.t * 0.55) * 60.0, 98.0 + sin(e.t * 0.9) * 5.0)

# ══ 미래의 잔상
## 탄이 지나갈 길을 옅은 상(맞지 않는다)이 lead 초 먼저 지나가고, 같은 자리에서 같은 방향으로 진짜가 뒤따른다
static func echo(g, e, x: float, y: float, a: float, sp: float, kind: String, lead: float, o := {}) -> void:
	var og: Dictionary = o.duplicate()
	og["ghost"] = K.ec_g
	og["fuse"] = K.ec_g
	og["nopop"] = true
	g.shoot(x, y, a, sp, kind, og)
	P.later(g, e, lead, func(g2, _e2): g2.shoot(x, y, a, sp, kind, o))

# ══ 지켜보기 (호스트): 기체마다 속도를 재고, 대시 시작을 알아챈다
## read 면 대시 도착점을 읽어 발톱을 내리꽂는다(간파)
static func watch(g, e, read: bool) -> void:
	if not e.v.has("w"): e.v.w = {}
	e.v.rd = maxf(0.0, float(e.v.get("rd", 0.0)) - g.dt)
	for p in g.players:
		if p.gone: continue
		var w: Dictionary = e.v.w.get(p.idx, {})
		var pos := Vector2(p.x, p.y)
		var dashing: bool = p.dash_t > 0.0
		if w.is_empty():
			w = {"pos": pos, "vel": Vector2.ZERO, "dash": dashing}
		if not dashing and g.dt > 0.0:
			var v: Vector2 = (pos - w.pos) / g.dt
			if v.length() < 400.0: w.vel = w.vel.lerp(v, minf(1.0, g.dt * 7.0))
		if read and dashing and not w.dash and e.v.rd <= 0.0:
			e.v.rd = K.rd_cd
			talon(g, e, p.dash_to)
		w.pos = pos
		w.dash = dashing
		e.v.w[p.idx] = w

## (x, y)에서 노리는 기체가 lead 초 뒤에 있을 자리 (재 둔 속도로. 화면 안으로 당긴다). [지금 자리, 갈 자리]
static func future_from(g, e, x: float, y: float, lead: float) -> Array:
	var tp = g.target_for(x, y)
	var now := Vector2(tp.x, tp.y)
	var v := Vector2.ZERO
	if e.v.has("w") and e.v.w.has(tp.idx): v = e.v.w[tp.idx].vel
	var q: Vector2 = now + v * lead
	q.x = clampf(q.x, 14.0, g.W - 14.0)
	q.y = clampf(q.y, 112.0, g.H - 20.0)
	return [now, q]

static func future(g, e, lead: float) -> Array:
	return future_from(g, e, e.x, e.y, lead)

# ══ 본다
## 잔상 나선: 든 손에서 갈래 arms 개가 돌며 나간다. both 면 반대로 도는 갈래(보라)가 겹친다. on 초 쏘고 off 초 쉰다
static func weave(g, e, arms: int, both: bool, on: float, off: float) -> void:
	var cyc: float = on + off
	if fposmod(e.pt, cyc) > on: return
	if not P.tick(g, e, "sp", K.sp_iv): return
	var n: int = int(e.pt / cyc)
	if int(e.v.get("spn", -1)) != n:
		e.v.spn = n
		g.boss_attack(e, "attack")
	var h: Vector2 = hand(e)
	e.v.sa = float(e.v.get("sa", 0.6)) + K.sp_rot * (1.0 if n % 2 == 0 else -1.0)
	for i in arms:
		var th: float = e.v.sa + TAU * i / arms
		if sin(th) > -0.35: echo(g, e, h.x, h.y, th, K.sp_sp, "feather:white", K.sp_lead)
		if both:
			var th2: float = -e.v.sa + TAU * (i + 0.5) / arms
			if sin(th2) > -0.35: echo(g, e, h.x, h.y, th2, K.sp_sp * 0.86, "feather:violet", K.sp_lead)

## 한 자리 q 에 눈이 뜨이고, 깃이 그 자리로 모여든다
static func _eye_at(g, e, now: Vector2, q: Vector2, gold: bool) -> void:
	var back: Vector2 = now - q
	_marker(g, q.x, q.y, back.angle() if back.length() > 1.0 else 0.0, K.fs_warn, "x-eye", {"len": back.length(), "width": K.fs_r})
	g.efx("vedr-eye-gold" if gold else "vedr-eye", q.x, q.y, {"sp": 0.9 / K.fs_warn, "a": 1.0, "over": true})
	var off: float = g.rng.randf() * TAU
	var kind: String = "feather:gold" if gold else "feather:violet"
	var o := {"halt": 0.001, "hold": 0.3, "ghost": 0.3, "fuse": 0.3 + 2.0 * K.fs_r / K.fs_sp + 0.9}
	if gold: o.merge({"tag": "w", "wx": float(e.v.get("wx", 0.0))})
	P.later(g, e, K.fs_warn - 0.3, func(g2, _e2):
		for i in K.fs_n:
			var th: float = off + TAU * i / K.fs_n
			var s: Vector2 = q + Vector2.from_angle(th) * K.fs_r
			g2.shoot(s.x, s.y, th + PI, K.fs_sp, kind, o))

## 기체가 갈 자리에 눈이 뜨인다. twin 이면 지금 선 자리에도 하나 더(둘이 충분히 떨어져 있을 때)
static func foresee(g, e, twin := false, gold := false) -> void:
	g.boss_attack(e, "attack3")
	var f: Array = future(g, e, K.fs_lead)
	_eye_at(g, e, f[0], f[1], gold)
	if twin and (f[0] - f[1]).length() > 40.0: _eye_at(g, e, f[0], f[0], gold)
	g.sfx("warn", 0.3, 0.22, true)

## 선견 사격: 진짜 탄이 닿을 때 기체가 있을 자리를 겨눠 n 발을 이어 쏜다 (잔상이 먼저 지나간다)
static func seen_shot(g, e, n: int) -> void:
	for i in n:
		P.later(g, e, i * K.ss_gap, func(g2, e2):
			var h: Vector2 = hand(e2)
			var tp = g2.target_for(h.x, h.y)
			var d: float = Vector2(tp.x - h.x, tp.y - h.y).length()
			var q: Vector2 = future_from(g2, e2, h.x, h.y, d / K.ss_sp + K.ss_lead)[1]
			echo(g2, e2, h.x, h.y, (q - h).angle(), K.ss_sp, "shard:white", K.ss_lead))

# ══ 간파
## 대시의 도착점 q 에 발톱이 내리꽂힌다 (예고 rd_warn 초. 도착하자마자 비켜야 한다)
static func talon(g, e, q: Vector2) -> void:
	g.boss_attack(e, "attack2")
	var hw: float = K.rd_r * 0.86   # 판정은 표식 원에 거의 들어가는 네모
	g.beam(q.x, q.y - hw, P.DOWN, {"warn": K.rd_warn, "life": K.rd_life, "width": hw * 2.0, "len": hw * 2.0, "color": VIO, "style": "x-talon", "noflash": true})
	g.efx("vedr-talon-warn", q.x, q.y, {"sp": 0.7 / K.rd_warn, "a": 1.0, "over": true})
	g.sfx("tick", 0.15, 0.5, true)
	P.later(g, e, K.rd_warn, func(g2, _e2):
		g2.efx("vedr-talon", q.x, q.y, {"a": 1.0, "over": true})
		g2.sfx("pop", 0.1, 0.5, true)
		var off: float = g2.rng.randf() * TAU
		for i in K.rd_n:
			var th: float = off + TAU * i / K.rd_n
			var s: Vector2 = q + Vector2.from_angle(th) * (K.rd_r + 2.0)
			g2.shoot(s.x, s.y, th, K.rd_sp, "shard:violet", {"ghost": 0.12}))

## 실 한 가닥: 예고 뒤 켜지고, 이어서 매듭이 실을 타고 내려온다
static func _thread(g, e, o: Vector2, th: float) -> void:
	g.beam(o.x, o.y, th, {"warn": K.cr_warn, "life": K.cr_life, "width": K.cr_w, "len": 640.0, "color": WHT, "style": "x-thread", "noflash": true})
	for j in K.cr_bn:
		P.later(g, e, K.cr_warn + 0.08 + j * K.cr_bgap, func(g2, _e2): g2.shoot(o.x, o.y, th, K.cr_bsp, "knot:white", {"ghost": 0.1}))

## 실뜨기: 든 손에서 n 가닥(가운데가 기체가 갈 자리), 맞은편에 뜨인 눈에서 n+1 가닥(가닥 사이에 그 자리)
static func cradle(g, e, n: int) -> void:
	g.boss_attack(e, "attack")
	var h: Vector2 = hand(e)
	var q: Vector2 = future(g, e, K.cr_lead)[1]
	var pin := Vector2(16.0 if e.x > g.W / 2 else g.W - 16.0, 150.0)
	_marker(g, pin.x, pin.y, 0.0, K.cr_warn + K.cr_life + K.cr_bn * K.cr_bgap, "x-pin")
	for i in n: _thread(g, e, h, (q - h).angle() + (float(i) - (n - 1) / 2.0) * K.cr_gap)
	for i in n + 1: _thread(g, e, pin, (q - pin).angle() + (float(i) - n / 2.0) * K.cr_gap)
	g.sfx("warn", 0.3, 0.3, true)
	P.later(g, e, K.cr_warn, func(g2, _e2): g2.sfx("dash", 0.2, 0.4, true))

## 깃 장막: 틈은 기체에서 떨어진 쪽. 잔상이 먼저 내려와 틈을 보여 준다
static func veil(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var gx: float = tp.x + (K.vl_far if tp.x < g.W / 2 else -K.vl_far)
	e.v.wk = int(e.v.get("wk", 0)) + 1
	var kind: String = "feather:gold" if e.v.wk % 2 else "feather:violet"
	for i in K.vl_n:
		var x: float = 6.0 + (g.W - 12.0) * float(i) / (K.vl_n - 1)
		if absf(x - gx) < K.vl_gap / 2.0: continue
		echo(g, e, x, -6.0, P.DOWN, K.vl_sp, kind, K.vl_lead)

# ══ 버릇
static func _cell(g, i: int) -> Rect2:
	var cw: float = g.W / 3.0
	var ch: float = (g.H - K.hb_top) / 3.0
	return Rect2((i % 3) * cw, K.hb_top + (i / 3) * ch, cw, ch)

## 머문 시간을 재고, 가장 오래 머문 칸을 봉한다. 봉해진 칸의 눈은 기체가 갈 자리를 쏜다
static func habit(g, e) -> void:
	if not e.v.has("hb"):
		e.v.hb = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		e.v.seals = []
	for p in g.players:
		if p.gone: continue
		for i in 9:
			if _cell(g, i).has_point(Vector2(p.x, p.y)): e.v.hb[i] += g.dt
	var best := 0
	for i in 9:
		if e.v.hb[i] > e.v.hb[best]: best = i
	# 봉해진 칸의 눈
	for i in range(e.v.seals.size() - 1, -1, -1):
		var s: Dictionary = e.v.seals[i]
		if e.pt >= s.t1 - 0.5:
			e.v.seals.remove_at(i)
			continue
		if e.pt >= s.next:
			s.next += K.hb_shot
			var c: Vector2 = s.c
			var tp = g.target_for(c.x, c.y)
			var d: float = Vector2(tp.x - c.x, tp.y - c.y).length()
			if d > 40.0:   # 눈앞의 기체는 쏘지 않는다
				var q: Vector2 = future_from(g, e, c.x, c.y, d / K.hb_sp + K.hb_lead)[1]
				echo(g, e, c.x, c.y, (q - c).angle(), K.hb_sp, "eye:violet", K.hb_lead)
	# 지켜보는 눈: 지금 가장 오래 머문 칸이 옅게 물든다
	if P.tick(g, e, "hbw", 1.0) and e.v.hb[best] > 0.8:
		var r0: Rect2 = _cell(g, best)
		_marker(g, r0.get_center().x, r0.position.y, P.DOWN, 1.05, "x-stain", {"len": r0.size.y, "width": r0.size.x})
	if not e.cd.has("hb"): e.cd["hb"] = K.hb_first
	if not P.tick(g, e, "hb", K.hb_iv): return
	g.boss_attack(e, "attack3")
	var r: Rect2 = _cell(g, best)
	g.beam(r.get_center().x, r.position.y, P.DOWN, {"warn": K.hb_warn, "life": K.hb_life, "width": r.size.x, "len": r.size.y, "color": VIO, "style": "x-seal", "noflash": true})
	g.sfx("warn", 0.2, 0.35, true)
	e.v.seals.append({"c": r.get_center(), "next": e.pt + K.hb_warn + 0.9, "t1": e.pt + K.hb_warn + K.hb_life})
	for i in 9: e.v.hb[i] *= K.hb_decay
	e.v.hb[best] = 0.0

# ══ 삼킨 수리
## 돌풍: 예고 뒤 화면 전체에서 기체를 옆으로 밀고, 바람을 타는 탄("w")도 그쪽으로 흐른다
static func gust(g, e) -> void:
	g.boss_attack(e, "attack4")
	e.v.gk = int(e.v.get("gk", g.rng.randi() % 2)) + 1
	var right: bool = e.v.gk % 2 == 0
	var pa: float = 0.0 if right else PI
	g.beam(-10.0, g.H / 2.0, 0.0, {"warn": K.wd_warn, "life": K.wd_life, "width": g.H + 20.0, "len": g.W + 20.0, "color": WIND, "style": "x-wind",
		"noflash": true, "deny": "wind", "push": K.wd_push, "pa": pa})
	g.sfx("warn", 0.2, 0.35, true)
	e.v.gt0 = e.pt + K.wd_warn
	e.v.gt1 = e.pt + K.wd_warn + K.wd_life - 0.5
	e.v.gright = right
	var wx: float = K.wd_wx if right else -K.wd_wx
	P.later(g, e, K.wd_warn, func(g2, e2):
		e2.v.wx = wx
		g2.morph("w", {"wx": wx})
		g2.sfx("mumyeong-gust", 0.3, 0.7, true))
	P.later(g, e, K.wd_warn + K.wd_life, func(g2, e2):
		e2.v.wx = 0.0
		g2.morph("w", {"wx": 0.0}))

## 돌풍이 부는 동안: 바람 위쪽 가장자리에서 수리 깃이 실려 온다 (높이는 줄을 나눠 고르게)
static func gust_feathers(g, e) -> void:
	if not e.v.has("gt0") or e.pt < e.v.gt0 or e.pt > e.v.gt1: return
	if not P.tick(g, e, "wf", K.wf_iv): return
	e.v.wfi = (int(e.v.get("wfi", 0)) + 5) % 12
	var y: float = 108.0 + (e.v.wfi + g.rng.randf()) * (g.H - 120.0) / 12.0
	var right: bool = e.v.gright
	g.shoot(-8.0 if right else g.W + 8.0, y, (0.0 if right else PI) + g.rng.randf_range(-0.06, 0.06), K.wf_sp, "quill:white")

## 날갯짓: 두 날개 끝에서 칼깃이 초승달 꼴로 기체 쪽으로 날아간다 (바람을 탄다)
static func wingbeat(g, e) -> void:
	g.boss_attack(e, "attack2")
	var wx: float = float(e.v.get("wx", 0.0))
	e.v.wbk = int(e.v.get("wbk", 0)) + 1
	for sd in [-1.0, 1.0]:
		var o := Vector2(e.x + sd * 46.0, e.y - 2.0)
		var tp = g.target_for(o.x, o.y)
		# 두 초승달이 같은 자리에서 겹치지 않게 번갈아 한쪽은 기체, 한쪽은 기체 옆을 겨눈다
		var aim_x: float = tp.x + (sd * 34.0 if (e.v.wbk % 2 == 0) == (sd > 0.0) else 0.0)
		var a: float = (Vector2(aim_x, tp.y) - o).angle()
		var dir := Vector2.from_angle(a)
		var nrm := Vector2(-dir.y, dir.x)
		g.efx("vedr-crescent", o.x + dir.x * 10.0, o.y + dir.y * 10.0, {"rot": a, "sc": 2.3, "a": 1.0, "sp": 0.9})
		var m: float = (K.wb_n - 1) / 2.0
		for i in K.wb_n:
			var u: float = float(i) - m
			var s: Vector2 = o + nrm * u * 6.5 - dir * u * u * 1.3
			P.charged(g, s.x, s.y, a, K.wb_sp, "quill:gold", K.wb_t, {"tag": "w", "wx": wx, "no_fx": true})
	g.sfx("dash", 0.2, 0.35, true)

## 급강하: 기체가 갈 줄로 수리의 그림자가 먼저 지나가고, 이어 그 줄이 찍힌다. 찍힌 줄에서 칼깃이 좌우로 번진다
static func dive(g, e) -> void:
	g.boss_attack(e, "attack4")
	var x: float = clampf(future(g, e, 0.6)[1].x, 28.0, g.W - 28.0)
	g.beam(x, 104.0, P.DOWN, {"warn": K.dv_warn, "life": K.dv_life, "width": K.dv_w, "len": g.H, "color": GOLD, "style": "x-dive", "noflash": true})
	g.sfx("mumyeong-cry", 0.3, 0.6, true)
	P.later(g, e, K.dv_warn, func(g2, e2):
		g2.sfx("boom", 0.2, 0.4, true)
		for j in K.dv_n:
			var y: float = 150.0 + j * (g2.H - 190.0) / (K.dv_n - 1)
			P.later(g2, e2, 0.05 + j * 0.03, func(g3, e3):
				for sd in [-1.0, 1.0]:
					g3.shoot(x + sd * 8.0, y, 0.0 if sd > 0.0 else PI, K.dv_sp, "quill:gold", {"tag": "w", "wx": float(e3.v.get("wx", 0.0)), "ghost": 0.3, "fuse": K.dv_fuse})))

# ══ 모든 미래
## 화면 전체에 현이 걸린다(across 면 가로). 한 줄(보지 못한 실)만 비어 있다: 기체가 지금 선 줄은 아니고, 바로 옆 줄
static func all_futures(g, e, across: bool) -> void:
	g.boss_attack(e, "attack4")
	var n: int = K.fn_m if across else K.fn_n
	var top: float = K.fn_top
	var cw: float = ((g.H - top) if across else g.W) / n
	var tp = g.target_for(e.x, e.y)
	var pc: int = clampi(int(((tp.y - top) if across else tp.x) / cw), 0, n - 1)
	var key: String = "fga" if across else "fg"
	var opts: Array = []
	for d in [-1, 1]:
		if pc + d >= 0 and pc + d < n and pc + d != int(e.v.get(key, -1)): opts.append(pc + d)
	if opts.is_empty(): opts.append(pc + 1 if pc + 1 < n else pc - 1)
	var gap: int = opts[g.rng.randi() % opts.size()]
	e.v[key] = gap
	for i in n:
		var m: float = (i + 0.5) * cw
		var x: float = -10.0 if across else m
		var y: float = top + m if across else top
		var ang: float = 0.0 if across else P.DOWN
		var ln: float = g.W + 20.0 if across else g.H - top + 20.0
		if i == gap:
			_marker(g, x, y, ang, K.fn_warn + K.fn_life, "x-unseen", {"len": ln, "width": cw})
			continue
		g.beam(x, y, ang, {"warn": K.fn_warn, "life": K.fn_life, "width": cw, "len": ln, "color": WHT, "style": "x-string", "noflash": true})
	g.sfx("warn", 0.2, 0.4, true)
	P.later(g, e, K.fn_warn, func(g2, _e2): g2.sfx("boom", 0.2, 0.4, true))

## 바닥: 모든 미래
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 96.0)
	if not e.v.has("down"):
		e.v.down = true
		e.v.wx = 0.0
		g.morph("w", {"wx": 0.0})
		g.boss_attack(e, "attack4")
		g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "sc": 1.2})
		g.efx("vedr-eye-gold", 0.0, -30.0, {"follow": e.id, "sc": 2.0, "a": 1.0, "sp": 0.6})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["fn"] = K.fn_first
		e.cd["fnr"] = 0.8
	if P.tick(g, e, "fn", K.fn_iv):
		e.v.fk = int(e.v.get("fk", 0)) + 1
		all_futures(g, e, e.v.fk % 2 == 0)
	if P.tick(g, e, "fnr", K.fnr_iv):
		e.v.ro = e.v.get("ro", 0.0) + 0.41
		P.charged_ring(g, e.x, e.y, K.fnr_n, K.fnr_sp, e.v.ro, "eye:gold", 0.4)
	return true

var boss := {
	"id": "vedrfolnir_rift", "name": "균열의 베드르폴니르", "title": "수리를 삼킨 매", "color": VIO, "music": "boss-vedrfolnir_rift",
	"music_phase": {2: "boss-vedrfolnir_rift-2"},   # 버릇부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐·다른 히든 보스와 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000, "rim": "b47aff",
	"phase_names": ["본다", "간파", "버릇", "삼킨 수리"],
	"phases": [
		# 1) 본다: 잔상 나선 + 갈 자리에 뜨이는 눈 + 선견 사격
		func(g, e):
			P.run_later(g, e)
			sway(g, e)
			watch(g, e, false)
			weave(g, e, 3, false, 2.6, 1.7)
			if not e.cd.has("fs"): e.cd["fs"] = K.fs_first
			if P.tick(g, e, "fs", 3.0): foresee(g, e)
			if not e.cd.has("ss"): e.cd["ss"] = 3.4
			if P.tick(g, e, "ss", 2.6): seen_shot(g, e, 3),
		# 2) 간파: 대시 도착점을 읽는 발톱 + 실뜨기 + 틈이 먼저 보이는 깃 장막 + 눈 + 선견 사격
		func(g, e):
			P.run_later(g, e)
			sway(g, e)
			watch(g, e, true)
			if not e.cd.has("cr"): e.cd["cr"] = 1.3
			if P.tick(g, e, "cr", 5.4): cradle(g, e, 3)
			if not e.cd.has("vl"): e.cd["vl"] = 3.2
			if P.tick(g, e, "vl", 3.8): veil(g, e)
			if not e.cd.has("fs"): e.cd["fs"] = 4.4
			if P.tick(g, e, "fs", 4.2): foresee(g, e)
			if not e.cd.has("ss"): e.cd["ss"] = 2.4
			if P.tick(g, e, "ss", 3.3): seen_shot(g, e, 2),
		# 3) 버릇: 오래 머문 칸이 봉해지고 그 눈이 쏜다 + 맞도는 잔상 나선 + 두 눈 + 실뜨기 (발톱은 계속)
		func(g, e):
			P.run_later(g, e)
			sway(g, e)
			watch(g, e, true)
			habit(g, e)
			weave(g, e, 2, true, 2.2, 2.6)
			if not e.cd.has("fs"): e.cd["fs"] = 2.2
			if P.tick(g, e, "fs", 3.6): foresee(g, e, true)
			if not e.cd.has("cr"): e.cd["cr"] = 5.6
			if P.tick(g, e, "cr", 7.4): cradle(g, e, 2),
		# 4) 삼킨 수리: 돌풍(기체를 밀고 탄을 휜다) + 날갯짓 초승달 + 급강하 + 금빛 눈. 바닥은 모든 미래
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			watch(g, e, true)
			e.v.pos = Vector2(g.W / 2, 96.0)
			if not e.cd.has("wd"): e.cd["wd"] = K.wd_first
			if P.tick(g, e, "wd", K.wd_iv): gust(g, e)
			gust_feathers(g, e)
			if not e.cd.has("wb"): e.cd["wb"] = K.wb_first
			if P.tick(g, e, "wb", K.wb_iv): wingbeat(g, e)
			if not e.cd.has("dv"): e.cd["dv"] = K.dv_first
			if P.tick(g, e, "dv", K.dv_iv): dive(g, e)
			if not e.cd.has("fs"): e.cd["fs"] = 2.6
			if P.tick(g, e, "fs", 4.0): foresee(g, e, false, true),
	],
	"draw_back": func(c, g, e): draw_back(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출 (한 번씩)
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
	match e.phase:
		1:   # 간파: 이마 위로 큰 눈이 뜨인다
			g.efx("vedr-eye", 0.0, -34.0, {"follow": e.id, "sc": 2.0, "a": 1.0, "sp": 0.55})
			g.efx("efx-rift-bloom-white", 0.0, -26.0, {"follow": e.id, "sc": 0.8})
		2:   # 버릇: 발밑에서 봉인이 번진다
			g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.0})
			for sd in [-1.0, 1.0]: g.efx("vedr-eye", sd * 52.0, 10.0, {"follow": e.id, "sc": 1.2, "a": 1.0, "sp": 0.6})
		3:   # 삼킨 수리: 날개가 펼쳐지고 균열이 찢어진다
			g.efx("efx-rift-tear", e.x, e.y + 30.0, {"rot": 1.2, "sc": 1.6, "sp": 0.5})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 1.8})
			g.efx("vedr-eye-gold", 0.0, -34.0, {"follow": e.id, "sc": 2.2, "a": 1.0, "sp": 0.5})
			g.sfx("mumyeong-cry", 0.3, 0.7, true)

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
static func _glow_line(pts: PackedVector2Array, col: Color, w: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(pts, col, w))

## 뜨인 눈 한 프레임 (구운 vedr-eye 에서 눈동자가 가운데 멎은 장)
static func _eye(c: CanvasItem, g, q: Vector2, sc: float, a: float, gold := false) -> void:
	var sh = g.A.fx.get("vedr-eye-gold" if gold else "vedr-eye")
	if sh == null or a <= 0.0: return
	D.fx_frame(c, sh, 8 + (int(g.time * 6.0) % 2), q.x, q.y, sc, Color(1, 1, 1, a))

## 본다: 기체가 있던 자리에서 눈까지 점선 실(갈 길). 눈 자체는 이펙트(vedr-eye)가 그린다
static func _draw_see(c: CanvasItem, g, b) -> void:
	if b.len <= 6.0: return
	var q := Vector2(b.x, b.y)
	var a: float = clampf(b.t / 0.15, 0.0, 1.0) * clampf((b.warn - b.t) / 0.12, 0.0, 1.0)
	var from: Vector2 = q + Vector2.from_angle(b.ang) * b.len
	var n: int = int(b.len / 5.0)
	var run: int = int(g.time * 14.0)
	for i in n:
		if (i + run) % 3 == 0: continue
		c.draw_line(from.lerp(q, float(i) / n) + D.off, from.lerp(q, float(i + 1) / n) + D.off, Color(Color(WHT), 0.55 * a), 1.0)

## 실뜨기의 맞은편 눈: 실이 걸려 있는 동안 떠 있다
static func _draw_pin(c: CanvasItem, g, b) -> void:
	var a: float = clampf(b.t / 0.2, 0.0, 1.0) * clampf((b.warn - b.t) / 0.25, 0.0, 1.0)
	_eye(c, g, Vector2(b.x, b.y), 0.8, a)

## 구운 실 타일(가로 48, 원점은 왼쪽 가운데)을 o 에서 ang 쪽으로 ln 만큼 이어 붙인다. sy 는 폭 배율
static func _tile(c: CanvasItem, g, name: String, o: Vector2, ang: float, ln: float, sy: float, mod: Color, speed := 1.0) -> void:
	var sh = g.A.fx.get(name)
	if sh == null or ln <= 0.0 or mod.a <= 0.0: return
	var r: Rect2 = sh.frames[int(g.time * sh.fps * speed) % sh.n]
	c.draw_set_transform(o + D.off, ang, Vector2(1.0, sy))
	var x := 0.0
	while x < ln:
		var w: float = minf(r.size.x, ln - x)
		c.draw_texture_rect_region(sh.tex, Rect2(x, -r.size.y / 2.0, w, r.size.y), Rect2(r.position, Vector2(w, r.size.y)), mod)
		x += r.size.x
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

static func _glow_seg(p0: Vector2, p1: Vector2, col: Color, w: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_line(p0 + D.off, p1 + D.off, col, w))

## 실: 예고 동안 떨리는 실 위로 빛 구슬이 끝 쪽으로 흐른다(vedr-thread). 켜지면 굵은 빛줄기(vedr-thread-on)
static func _draw_thread(c: CanvasItem, g, b) -> void:
	var o := Vector2(b.x, b.y)
	var end: Vector2 = o + Vector2.from_angle(b.ang) * b.len
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		if k > 0.6 and int(b.t * 20.0) % 2 == 0: c.draw_line(o + D.off, end + D.off, Color(Color(VIO), 0.16), b.width)
		_tile(c, g, "vedr-thread", o, b.ang, b.len * minf(1.0, b.t / 0.22), 1.0, Color(1, 1, 1, 0.55 + 0.45 * k))
		_glow_seg(o, end, Color(0.12, 0.08, 0.2) * (0.5 + k), 3.0)
	else:
		var f: float = 1.0 - clampf((b.t - b.warn) / b.life, 0.0, 1.0)
		_tile(c, g, "vedr-thread-on", o, b.ang, b.len, (b.width / 11.0) * (0.5 + 0.5 * f), Color(1, 1, 1, 0.6 + 0.4 * f), 2.0)
		var gk: float = 0.5 * f + 0.2
		_glow_seg(o, end, Color(gk * 0.75, gk * 0.6, gk), b.width + 5.0)

## 버릇: 봉해지는 칸. 예고 동안 테가 조여 들며 봉인이 옅게 비치고('곧 봉쇄'), 봉해지면 엮인 실과 눈(vedr-seal)
static func _draw_seal(c: CanvasItem, g, b) -> void:
	var r := Rect2(b.x - b.width / 2.0, b.y, b.width, b.len)
	var ctr: Vector2 = r.get_center()
	var sh = g.A.fx.get("vedr-seal")
	var left: float = b.warn + b.life - b.t
	var a: float = clampf(left / 0.4, 0.0, 1.0)
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.06 + 0.1 * k + 0.05 * sin(b.t * 16.0)))
		if sh != null: D.fx_frame(c, sh, D.loop_frame(g, sh), ctr.x, ctr.y, 1.0, Color(1, 1, 1, 0.12 + 0.4 * k * k))
		var m: float = lerpf(16.0, 0.0, k)
		c.draw_rect(Rect2(r.position - Vector2(m, m) + D.off, r.size + Vector2(m, m) * 2.0), Color(1.0, 0.45, 0.6, 0.4 + 0.5 * k), false, 1.5)
		var tw: float = FONT.get_string_size("곧 봉쇄", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		c.draw_string(FONT, ctr + Vector2(-tw / 2.0, 26.0) + D.off, "곧 봉쇄", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.8, 0.9, 0.95))
		return
	# 곧 풀린다: 깜빡인다
	if left < 1.2 and int(b.t * 10.0) % 2 == 0: a *= 0.55
	if sh != null: D.fx_frame(c, sh, D.loop_frame(g, sh), ctr.x, ctr.y, 1.0, Color(1, 1, 1, a))
	# 봉해지는 순간의 흰 번쩍임
	var fl: float = 1.0 - clampf((b.t - b.warn) / 0.25, 0.0, 1.0)
	if fl > 0.0: c.draw_rect(Rect2(r.position + D.off, r.size), Color(1, 1, 1, 0.5 * fl))

## 버릇: 지켜보는 얼룩 (가장 오래 머문 칸이 옅게 물들고 작은 눈이 뜬다)
static func _draw_stain(c: CanvasItem, g, b) -> void:
	var r := Rect2(b.x - b.width / 2.0, b.y, b.width, b.len)
	var a: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((b.warn - b.t) / 0.3, 0.0, 1.0)
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.07 * a))
	_eye(c, g, r.get_center(), 0.6, 0.4 * a)

## 돌풍: 화면 전체에 바람 타일(vedr-gust). 예고 동안은 옅고 느리게 + 흐르는 화살표와 '곧 돌풍', 부는 동안은 진하고 빠르게
static func _draw_wind(c: CanvasItem, g, b) -> void:
	var right: bool = cos(b.pa) > 0.0
	var sgn: float = 1.0 if right else -1.0
	var on: bool = b.t >= b.warn
	var a: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.4, 0.0, 1.0)
	var sh = g.A.fx.get("vedr-gust")
	if sh != null:
		var fr: int = int(g.time * sh.fps * (1.0 if on else 0.4)) % sh.n
		var mod := Color(1, 1, 1, (0.45 if on else 0.22) * a)
		if not right: c.draw_set_transform(Vector2(g.W, 0.0) + D.off, 0.0, Vector2(-1.0, 1.0))
		for iy in 8:
			for ix in 4:
				c.draw_texture_rect_region(sh.tex, Rect2(ix * 96.0 - (48.0 if iy % 2 else 0.0), -20.0 + iy * 64.0, 96.0, 64.0), sh.frames[(fr + iy * 3) % sh.n], mod)
		if not right: c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	# 화살표: 바람이 가는 쪽으로 흐른다
	var ka: float = (0.9 if not on else 0.45) * a
	for j in 3:
		var u: float = fposmod(g.time * (0.9 if not on else 1.8) + j * 0.33, 1.0)
		var ax: float = (g.W * 0.5) + sgn * (u - 0.5) * 120.0
		for yy in [150.0, 330.0]:
			var tip := Vector2(ax + 6.0 * sgn, yy)
			var fa: float = ka * (1.0 - absf(u - 0.5) * 2.0)
			c.draw_line(tip + Vector2(-8.0 * sgn, -8.0) + D.off, tip + D.off, Color(Color(WIND), fa), 2.0)
			c.draw_line(tip + Vector2(-8.0 * sgn, 8.0) + D.off, tip + D.off, Color(Color(WIND), fa), 2.0)
	var txt: String = ("곧 돌풍 " if not on else "돌풍 ") + ("▶" if right else "◀")
	if not right: txt = "◀ " + ("곧 돌풍" if not on else "돌풍")
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var ta: float = a * (1.0 if on or int(b.t * 8.0) % 2 == 0 else 0.5)
	c.draw_string(FONT, Vector2(g.W / 2.0 - tw / 2.0, 240.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Color(WIND), 0.9 * ta))

## 급강하: 예고 동안 줄에 금빛 실이 걸리고(vedr-dive) 그 줄을 수리의 그림자가 미리 지나간다(잔상). 찍히는 동안은 진한 그림자가 내리꽂히고 줄이 빛난다(vedr-dive-on)
static func _draw_dive(c: CanvasItem, g, b) -> void:
	var sh = g.A.fx.get("vedr-shadow")
	var o := Vector2(b.x, b.y)
	var sy: float = b.width / 31.0
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		var a: float = clampf(b.t / 0.15, 0.0, 1.0)
		var bl: float = 0.7 if k > 0.7 and int(b.t * 20.0) % 2 == 0 else 1.0
		_tile(c, g, "vedr-dive", o, b.ang, b.len, sy, Color(1, 1, 1, (0.35 + 0.55 * k) * a * bl))
		# 미리 지나가는 그림자 (잔상): 예고의 앞 70% 동안 위에서 아래로
		var u: float = clampf(b.t / (b.warn * 0.7), 0.0, 1.0)
		if sh != null and u < 1.0:
			D.fx_frame(c, sh, D.loop_frame(g, sh), b.x, lerpf(40.0, g.H + 50.0, u * u * (3.0 - 2.0 * u)), 0.8, Color(1, 1, 1, 0.42 * a))
		return
	var f: float = clampf((b.t - b.warn) / b.life, 0.0, 1.0)
	_tile(c, g, "vedr-dive-on", o, b.ang, b.len, sy * (1.0 - 0.5 * f), Color(1, 1, 1, 1.0 - 0.6 * f), 2.0)
	if sh != null:
		var y1: float = lerpf(60.0, g.H + 70.0, f)
		for j in 3: D.fx_frame(c, sh, D.loop_frame(g, sh), b.x, y1 - j * 34.0, 0.9, Color(1, 1, 1, 1.0 - j * 0.33))
	var gk: float = 0.5 * (1.0 - f)
	_glow_seg(o, Vector2(b.x, g.H), Color(gk, gk * 0.8, gk * 0.4), b.width)

## 모든 미래의 현 (세로 또는 가로): 줄마다 곧은 실 한 가닥이 가만히 걸려 진해지고(떨리거나 깜빡이지 않는다. 화면 전체라 어지럽다),
## 켜지면 줄의 속이 보랏빛으로 차오르고 실이 하얗게 빛난다. 비어 있는 한 줄(_draw_unseen)이 가장 밝다
static func _draw_string(c: CanvasItem, g, b) -> void:
	var o := Vector2(b.x, b.y)
	var end: Vector2 = o + Vector2.from_angle(b.ang) * b.len
	var vio := Color(VIO)
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		var tip: Vector2 = o.lerp(end, minf(1.0, b.t / 0.3))
		c.draw_line(o + D.off, tip + D.off, Color(vio, 0.03 + 0.09 * k), b.width - 2.0)
		c.draw_line(o + D.off, tip + D.off, Color(vio.lerp(Color.WHITE, 0.25 + 0.35 * k), 0.3 + 0.45 * k), 1.2, true)
	else:
		var f: float = 1.0 - clampf((b.t - b.warn) / b.life, 0.0, 1.0)
		c.draw_line(o + D.off, end + D.off, Color(vio, 0.3 + 0.2 * f), b.width - 2.0)
		c.draw_line(o + D.off, end + D.off, Color(vio.lerp(Color.WHITE, 0.75), 0.6 + 0.4 * f), 3.0, true)
		_glow_seg(o, end, Color(0.22 * f, 0.15 * f, 0.32 * f), 8.0)

## 보지 못한 실: 비어 있는 한 줄. 줄 전체가 금빛으로 비치고 양 끝 테두리가 또렷하다 (화면에서 가장 밝은 띠 = 갈 곳)
static func _draw_unseen(c: CanvasItem, g, b) -> void:
	var a: float = clampf(b.t / 0.2, 0.0, 1.0) * clampf((b.warn - b.t) / 0.2, 0.0, 1.0)
	var gold := Color("ffd24a")
	var o := Vector2(b.x, b.y) + D.off
	var end: Vector2 = o + Vector2.from_angle(b.ang) * b.len
	var nrm: Vector2 = Vector2.from_angle(b.ang + PI / 2.0) * (b.width / 2.0 - 1.0)
	c.draw_line(o, end, Color(gold, 0.2 * a), b.width - 2.0)
	for sd in [-1.0, 1.0]: c.draw_line(o + nrm * sd, end + nrm * sd, Color(gold, 0.95 * a), 1.6, true)
	var txt := "보지 못한 실"
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var across: bool = absf(cos(b.ang)) > 0.5
	var tp: Vector2 = Vector2(g.W / 2.0 - tw / 2.0, b.y + 3.5) if across else Vector2(clampf(b.x - tw / 2.0, 3.0, g.W - tw - 3.0), 420.0)
	c.draw_string(FONT, tp + D.off + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.8 * a))
	c.draw_string(FONT, tp + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.9, 0.6, 0.95 * a))

## 수리 날개 한 쪽 (sd -1 왼쪽, 1 오른쪽). spread 0 접힘 ~ 1 펼침
static func _wing(c: CanvasItem, ctr: Vector2, sd: float, spread: float, beat: float, a: float) -> void:
	var root: Vector2 = ctr + Vector2(9.0 * sd, -6.0)
	# 두 겹: 뒤쪽 긴 칼깃(어둡다), 앞쪽 짧은 덮깃(조금 밝다)
	for layer in 2:
		var n: int = 9 if layer == 0 else 6
		for i in n:
			var u: float = float(i) / (n - 1)
			var th: float = lerpf(1.15, -0.62 - 0.16 * beat, u) * lerpf(0.5, 1.0, spread)
			var ln: float = lerpf(30.0, 84.0, sin(u * PI * 0.8)) * lerpf(0.6, 1.0, spread) * (1.0 if layer == 0 else 0.55)
			var dir := Vector2(cos(th) * sd, sin(th))
			var tip: Vector2 = root + dir * ln
			var nrm := Vector2(-dir.y, dir.x) * (9.0 if layer == 0 else 7.0)
			var poly := PackedVector2Array([root + D.off, root.lerp(tip, 0.6) + nrm + D.off, tip + D.off, root.lerp(tip, 0.6) - nrm + D.off])
			var fill: Color = Color(0.13, 0.09, 0.2, 0.95 * a) if layer == 0 else Color(0.24, 0.17, 0.3, 0.95 * a)
			c.draw_colored_polygon(poly, fill)
			poly.append(poly[0])
			c.draw_polyline(poly, Color(Color(GOLD if layer == 1 else VIO), (0.5 if layer == 1 else 0.38) * a), 1.0)

## 표시 광선 그리기: marks 는 몸 뒤, marks_fx 는 탄 위 (니힐의 바닥 nihil_floor.gd 도 부른다)
static func marks(c: CanvasItem, g) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-wind": _draw_wind(c, g, b)
			"x-stain": _draw_stain(c, g, b)
			"x-seal": _draw_seal(c, g, b)
			"x-string": _draw_string(c, g, b)
			"x-unseen": _draw_unseen(c, g, b)

static func marks_fx(c: CanvasItem, g) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-eye": _draw_see(c, g, b)
			"x-pin": _draw_pin(c, g, b)
			"x-thread": _draw_thread(c, g, b)
			"x-dive": _draw_dive(c, g, b)

## 몸 뒤: 예고·구역 그림, 삼킨 수리의 날개 그림자(4페이즈), 든 손에서 위로 뻗는 미래의 실, 보라 균열
static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	marks(c, g)
	var ctr := Vector2(e.x, e.y + 4.0)
	# 삼킨 수리의 날개: 그림(시트)에 날개가 있으므로 이것은 뒤에 비치는 큰 그림자다
	if e.phase == 3:
		var spread: float = clampf(_tm(g, e) / 0.8, 0.0, 1.0)
		var beat: float = sin(g.time * 5.0)
		for sd in [-1.0, 1.0]: _wing(c, ctr, sd, spread, beat, a * 0.45 * spread)
	# 미래의 실: 든 손에서 위로 부채처럼 뻗는 가는 실 (페이즈가 오를수록 많다)
	var h: Vector2 = hand(e)
	var nt: int = 5 + 2 * e.phase
	for i in nt:
		var u: float = (float(i) / (nt - 1)) - 0.5
		var th: float = -PI / 2.0 + u * 1.7 + sin(g.time * 0.7 + i) * 0.04
		var dir := Vector2.from_angle(th)
		var col := Color(Color(VIO if i % 2 else WHT), (0.16 + 0.08 * sin(g.time * 2.0 + i * 1.3)) * a)
		c.draw_line(h + D.off, h + dir * 150.0 + D.off, col, 1.0)
	# 보라 균열: 몸 뒤로 세로로 갈라진 금 (페이즈마다 벌어진다)
	var w: float = [0.8, 1.4, 2.2, 3.4][clampi(e.phase, 0, 3)]
	if e.state == "shift": w += sin(e.st * 6.0) * 1.2 + e.st
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 11:
		var t: float = -1.0 + 2.0 * i / 10.0
		var jig: float = (3.0 if i % 2 else -3.0) * (0.5 + 0.5 * sin(i * 1.9))
		var hw: float = w * sqrt(maxf(0.0, 1.0 - t * t)) + 0.4
		var base: Vector2 = ctr + Vector2(jig, t * 60.0) + D.off
		left.append(base + Vector2(hw, 0))
		right.append(base - Vector2(hw, 0))
	var poly := left.duplicate()
	for i in range(10, -1, -1): poly.append(right[i])
	c.draw_colored_polygon(poly, Color(INK, 0.85 * a))
	var vc := Color(Color(VIO), (0.55 + 0.15 * sin(g.time * 3.0)) * a)
	c.draw_polyline(left, vc, 1.5)
	c.draw_polyline(right, vc, 1.5)
	var gk: float = 0.3 * a
	_glow_line(left, Color(gk * 0.7, gk * 0.4, gk), 5.0)
	_glow_line(right, Color(gk * 0.7, gk * 0.4, gk), 5.0)

## 몸 앞(탄 위): 갈 길, 실과 맞은편 눈, 급강하. 든 손끝의 빛
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	marks_fx(c, g)
	if e.state != "fight": return
	var h: Vector2 = hand(e)
	var pk: float = 0.5 + 0.5 * sin(g.time * 5.0)
	c.draw_circle(h + D.off, 1.5 + pk, Color(1, 1, 1, 0.8))
	var gk: float = 0.3 + 0.2 * pk
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(h + D.off, 5.0, Color(gk * 0.8, gk * 0.6, gk)))
