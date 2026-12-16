# 히든 구역: 눈먼 가지의 틈 (세계수의 숲이 흔들린 갈래). 히든 보스 균열의 베드르폴니르.
# 원래의 베드르폴니르는 이름 없는 수리(무명객)의 두 눈 사이에 앉은 작은 매다.
# 이 갈래의 베드르폴니르는 균열에 침식되어 수리를 삼키고 그 자리를 대신했다. 모든 미래를 이미 보아 지쳤다(낙망·달관) (docs/STORY.md 7장).
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open): 니힐을 8번 쓰러뜨린 뒤부터.
# 패턴은 '예지를 통한 간파':
# 1 본다(기체가 가던 길 앞에 눈이 뜨이고 깃이 그 자리로 모여든다) · 2 간파(대시의 도착점을 읽어 발톱이 내리꽂힌다 + 미래의 실 + 틈 있는 깃 벽) ·
# 3 버릇(오래 머문 칸이 봉해진다 + 실 + 눈) · 4 삼킨 수리(수리 날개의 돌풍이 기체를 민다 + 바람에 실린 깃) ·
# 바닥: 모든 미래(화면 전체에 운명의 현이 내려온다. 보지 못한 실 한 줄만 비어 있다).
# 모든 공격은 먼저 보인다(눈과 실, 발톱 자리, 봉해질 칸, 바람 방향, 현).
# 색은 흰빛·보라(균열)·금(삼킨 수리의 깃). 수치는 모두 임시값.
# 그림은 보스가 직접 그린다: "x-" 모양 광선을 보고 그리므로 게스트도 같은 그림을 그린다 (ARCHITECTURE '코옵').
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
const INK := Color(0.02, 0.01, 0.06)

const K := {
	# 깃 부채(기체 쪽, 맺혔다 나간다)와 균열 조각 고리
	"fa_iv": 2.3, "fa_first": 0.8, "fa_n": 5, "fa_spread": 0.6, "fa_sp": 92.0, "fa_t": 0.45,
	"rg_iv": 3.4, "rg_n": 12, "rg_sp": 48.0, "rg_t": 0.45,
	# 본다: 기체가 가던 방향으로 fs_lead 초 뒤에 있을 자리(가만히 있으면 지금 자리)에 눈이 fs_warn 초 뜨고,
	#    그 둘레 반지름 fs_r 에서 깃 fs_n 발이 그 자리로 모여들어 지나간다(fs_sp)
	"fs_iv": 2.7, "fs_first": 1.6, "fs_lead": 0.85, "fs_warn": 0.85, "fs_r": 46.0, "fs_n": 8, "fs_sp": 66.0,
	# 2) 간파: 대시를 시작하면 도착점에 발톱 표식이 뜨고 rd_warn 초 뒤(도착하고 조금 뒤) 반지름 rd_r 자리를 찍는다. 한 번 읽은 뒤 rd_cd 초는 쉰다
	"rd_warn": 0.7, "rd_r": 15.0, "rd_life": 0.16, "rd_cd": 0.9, "rd_n": 8, "rd_sp": 58.0,
	#    미래의 실: 든 손에서 th_n 가닥이 부채로(가운데는 기체가 갈 자리, 간격 th_gap) th_warn 초 보인 뒤 th_life 초 켜진다
	"th_iv": 3.8, "th_first": 1.2, "th_n": 5, "th_gap": 0.21, "th_warn": 0.95, "th_life": 0.3, "th_w": 7.0, "th_lead": 0.5,
	#    깃 벽: 위에서 내려오는 줄. 틈은 기체에서 wl_far 만큼 떨어진 쪽에 폭 wl_gap
	"wl_iv": 3.3, "wl_first": 2.4, "wl_n": 13, "wl_sp": 60.0, "wl_gap": 48.0, "wl_far": 84.0,
	"fs2_iv": 3.6,
	# 3) 버릇: 아래쪽을 3×3 칸으로 나눠 기체가 머문 시간을 잰다. hb_iv 초마다 가장 오래 머문 칸이 hb_warn 초 예고된 뒤 hb_life 초 봉해진다(닿으면 피해)
	"hb_iv": 5.6, "hb_first": 3.2, "hb_warn": 1.5, "hb_life": 6.2, "hb_top": 194.0, "hb_decay": 0.5,
	"th3_iv": 4.4, "fs3_iv": 2.9, "fa3_iv": 2.7,
	# 4) 삼킨 수리: wd_iv 초마다 돌풍. wd_warn 초 예고 뒤 wd_life 초 동안 화면 전체에서 기체를 옆으로 민다(wd_push). 바람 위쪽 가장자리에서 깃이 실려 온다
	"wd_iv": 6.2, "wd_first": 1.6, "wd_warn": 1.2, "wd_life": 3.2, "wd_push": 38.0, "wf_iv": 0.15, "wf_sp": 112.0,
	"fs4_iv": 3.2, "fa4_iv": 3.0, "th4_iv": 6.2, "th4_first": 5.4,
	# 바닥(체력 12% 아래): 모든 미래. 화면을 fn_n 줄로 나눈 현이 fn_warn 초 보인 뒤 fn_life 초 켜진다. 한 줄(보지 못한 실)만 비어 있다
	"fn_iv": 3.1, "fn_first": 1.4, "fn_n": 9, "fn_warn": 1.25, "fn_life": 0.45, "fn_top": 116.0, "fnr_iv": 1.9, "fnr_n": 10, "fnr_sp": 44.0,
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

## 노리는 기체가 lead 초 뒤에 있을 자리 (재 둔 속도로. 화면 안으로 당긴다)
static func future(g, e, lead: float) -> Array:
	var tp = g.target_for(e.x, e.y)
	var now := Vector2(tp.x, tp.y)
	var v := Vector2.ZERO
	if e.v.has("w") and e.v.w.has(tp.idx): v = e.v.w[tp.idx].vel
	var q: Vector2 = now + v * lead
	q.x = clampf(q.x, 14.0, g.W - 14.0)
	q.y = clampf(q.y, 112.0, g.H - 20.0)
	return [now, q]

# ══ 본다
## 기체가 갈 자리에 눈이 뜨이고, 깃이 그 자리로 모여든다
static func foresee(g, e) -> void:
	g.boss_attack(e, "attack3")
	var f: Array = future(g, e, K.fs_lead)
	var now: Vector2 = f[0]
	var q: Vector2 = f[1]
	var back: Vector2 = now - q
	_marker(g, q.x, q.y, back.angle() if back.length() > 1.0 else 0.0, K.fs_warn, "x-eye", {"len": back.length(), "width": K.fs_r})
	g.sfx("warn", 0.3, 0.22, true)
	var off: float = g.rng.randf() * TAU
	P.later(g, e, K.fs_warn - 0.3, func(g2, _e2):
		for i in K.fs_n:
			var th: float = off + TAU * i / K.fs_n
			var s: Vector2 = q + Vector2.from_angle(th) * K.fs_r
			g2.shoot(s.x, s.y, th + PI, K.fs_sp, "feather:violet", {"halt": 0.001, "hold": 0.3, "ghost": 0.3, "fuse": 0.3 + 2.0 * K.fs_r / K.fs_sp + 0.9, "tag": "see"}))

# ══ 간파
## 대시의 도착점 q 에 발톱이 내리꽂힌다 (예고 rd_warn 초. 도착하자마자 비켜야 한다)
static func talon(g, e, q: Vector2) -> void:
	g.boss_attack(e, "attack2")
	g.beam(q.x, q.y - K.rd_r, P.DOWN, {"warn": K.rd_warn, "life": K.rd_life, "width": K.rd_r * 2.0, "len": K.rd_r * 2.0, "color": VIO, "style": "x-talon", "noflash": true})
	g.sfx("tick", 0.15, 0.5, true)
	P.later(g, e, K.rd_warn, func(g2, _e2):
		g2.efx("efx-flash-violet", q.x, q.y, {"sc": 0.9})
		g2.sfx("pop", 0.1, 0.5, true)
		var off: float = g2.rng.randf() * TAU
		for i in K.rd_n:
			var th: float = off + TAU * i / K.rd_n
			var s: Vector2 = q + Vector2.from_angle(th) * (K.rd_r + 2.0)
			g2.shoot(s.x, s.y, th, K.rd_sp, "shard:violet", {"ghost": 0.12}))

## 미래의 실: 든 손에서 n 가닥. 가운데 가닥은 기체가 갈 자리를 지난다
static func threads(g, e, n: int) -> void:
	g.boss_attack(e, "attack")
	var h: Vector2 = hand(e)
	var q: Vector2 = future(g, e, K.th_lead)[1]
	var a: float = (q - h).angle()
	for i in n:
		var th: float = a + (float(i) - (n - 1) / 2.0) * K.th_gap
		g.beam(h.x, h.y, th, {"warn": K.th_warn, "life": K.th_life, "width": K.th_w, "len": 640.0, "color": WHT, "style": "x-thread", "noflash": true})
	g.sfx("warn", 0.3, 0.3, true)
	P.later(g, e, K.th_warn, func(g2, _e2): g2.sfx("dash", 0.2, 0.4, true))

## 깃 벽: 틈은 기체에서 떨어진 쪽
static func wall(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var gx: float = tp.x + (K.wl_far if tp.x < g.W / 2 else -K.wl_far)
	e.v.wk = int(e.v.get("wk", 0)) + 1
	P.row_gap(g, -6.0, P.DOWN, K.wl_sp, K.wl_n, gx, K.wl_gap, "feather:gold" if e.v.wk % 2 else "feather:violet")

# ══ 버릇
static func _cell(g, i: int) -> Rect2:
	var cw: float = g.W / 3.0
	var ch: float = (g.H - K.hb_top) / 3.0
	return Rect2((i % 3) * cw, K.hb_top + (i / 3) * ch, cw, ch)

## 머문 시간을 재고, 가장 오래 머문 칸을 봉한다
static func habit(g, e) -> void:
	if not e.v.has("hb"): e.v.hb = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for p in g.players:
		if p.gone: continue
		for i in 9:
			if _cell(g, i).has_point(Vector2(p.x, p.y)): e.v.hb[i] += g.dt
	var best := 0
	for i in 9:
		if e.v.hb[i] > e.v.hb[best]: best = i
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
	for i in 9: e.v.hb[i] *= K.hb_decay
	e.v.hb[best] = 0.0

# ══ 삼킨 수리
## 돌풍: 예고 뒤 화면 전체에서 기체를 옆으로 민다. 바람 위쪽에서 깃이 실려 온다
static func gust(g, e) -> void:
	g.boss_attack(e, "attack4")
	e.v.gk = int(e.v.get("gk", g.rng.randi() % 2)) + 1
	var right: bool = e.v.gk % 2 == 0
	var pa: float = 0.0 if right else PI
	g.beam(-10.0, g.H / 2.0, 0.0, {"warn": K.wd_warn, "life": K.wd_life, "width": g.H + 20.0, "len": g.W + 20.0, "color": GOLD, "style": "x-wind",
		"noflash": true, "deny": "wind", "push": K.wd_push, "pa": pa})
	g.sfx("warn", 0.2, 0.35, true)
	e.v.gt0 = e.pt + K.wd_warn
	e.v.gt1 = e.pt + K.wd_warn + K.wd_life - 0.5
	e.v.gright = right

## 돌풍이 부는 동안: 바람 위쪽 가장자리에서 깃이 실려 온다 (높이는 줄을 나눠 고르게)
static func gust_feathers(g, e) -> void:
	if not e.v.has("gt0") or e.pt < e.v.gt0 or e.pt > e.v.gt1: return
	if not P.tick(g, e, "wf", K.wf_iv): return
	e.v.wfi = (int(e.v.get("wfi", 0)) + 5) % 12
	var y: float = 108.0 + (e.v.wfi + g.rng.randf()) * (g.H - 120.0) / 12.0
	var right: bool = e.v.gright
	g.shoot(-8.0 if right else g.W + 8.0, y, (0.0 if right else PI) + g.rng.randf_range(-0.06, 0.06), K.wf_sp, "feather:gold", {"tag": "gust"})

# ══ 모든 미래
## 화면 전체에 현이 내려온다. 한 줄(보지 못한 실)만 비어 있다: 기체가 지금 선 줄은 아니고, 바로 옆 줄
static func all_futures(g, e) -> void:
	g.boss_attack(e, "attack4")
	var n: int = K.fn_n
	var cw: float = g.W / n
	var tp = g.target_for(e.x, e.y)
	var pc: int = clampi(int(tp.x / cw), 0, n - 1)
	var opts: Array = []
	for d in [-1, 1]:
		if pc + d >= 0 and pc + d < n and pc + d != int(e.v.get("fg", -1)): opts.append(pc + d)
	if opts.is_empty(): opts.append(pc + 1 if pc + 1 < n else pc - 1)
	var gap: int = opts[g.rng.randi() % opts.size()]
	e.v.fg = gap
	for i in n:
		var x: float = (i + 0.5) * cw
		if i == gap:
			_marker(g, x, K.fn_top, P.DOWN, K.fn_warn + K.fn_life, "x-unseen", {"len": g.H - K.fn_top, "width": cw})
			continue
		g.beam(x, K.fn_top, P.DOWN, {"warn": K.fn_warn, "life": K.fn_life, "width": cw, "len": g.H - K.fn_top + 20.0, "color": WHT, "style": "x-string", "noflash": true})
	g.sfx("warn", 0.2, 0.4, true)
	P.later(g, e, K.fn_warn, func(g2, _e2): g2.sfx("boom", 0.2, 0.4, true))

## 바닥: 모든 미래
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 96.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e, "attack4")
		g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "sc": 1.2})
		g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["fn"] = K.fn_first
		e.cd["fnr"] = 0.8
	if P.tick(g, e, "fn", K.fn_iv): all_futures(g, e)
	if P.tick(g, e, "fnr", K.fnr_iv):
		e.v.ro = e.v.get("ro", 0.0) + 0.41
		P.charged_ring(g, e.x, e.y, K.fnr_n, K.fnr_sp, e.v.ro, "shard:violet", 0.4)
	return true

var boss := {
	"id": "vedrfolnir_rift", "name": "균열의 베드르폴니르", "title": "수리를 삼킨 매", "color": VIO, "music": "boss-vedrfolnir_rift",
	"music_phase": {2: "boss-vedrfolnir_rift-2"},   # 버릇부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐·다른 히든 보스와 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000, "rim": "b47aff",
	"phase_names": ["본다", "간파", "버릇", "삼킨 수리"],
	"phases": [
		# 1) 본다: 갈 자리에 뜨는 눈 + 깃 부채 + 균열 조각 고리
		func(g, e):
			P.run_later(g, e)
			sway(g, e)
			watch(g, e, false)
			if not e.cd.has("fs"): e.cd["fs"] = K.fs_first
			if P.tick(g, e, "fs", K.fs_iv): foresee(g, e)
			if not e.cd.has("fa"): e.cd["fa"] = K.fa_first
			if P.tick(g, e, "fa", K.fa_iv): P.charged_fan(g, e, P.aim(g, e), K.fa_n, K.fa_spread, K.fa_sp, "feather:violet", K.fa_t)
			if P.tick(g, e, "r", K.rg_iv):
				e.v.ro = e.v.get("ro", 0.0) + 0.37
				P.charged_ring(g, e.x, e.y, K.rg_n, K.rg_sp, e.v.ro, "shard:white", K.rg_t),
		# 2) 간파: 대시 도착점을 읽는 발톱 + 미래의 실 + 틈 있는 깃 벽 + 눈
		func(g, e):
			P.run_later(g, e)
			sway(g, e)
			watch(g, e, true)
			if not e.cd.has("th"): e.cd["th"] = K.th_first
			if P.tick(g, e, "th", K.th_iv): threads(g, e, K.th_n)
			if not e.cd.has("wl"): e.cd["wl"] = K.wl_first
			if P.tick(g, e, "wl", K.wl_iv): wall(g, e)
			if P.tick(g, e, "fs", K.fs2_iv): foresee(g, e),
		# 3) 버릇: 오래 머문 칸이 봉해진다 + 실 + 눈 + 깃 부채 (발톱은 계속)
		func(g, e):
			P.run_later(g, e)
			sway(g, e)
			watch(g, e, true)
			habit(g, e)
			if P.tick(g, e, "th", K.th3_iv): threads(g, e, K.th_n)
			if P.tick(g, e, "fs", K.fs3_iv): foresee(g, e)
			if P.tick(g, e, "fa", K.fa3_iv): P.charged_fan(g, e, P.aim(g, e), K.fa_n, K.fa_spread, K.fa_sp, "feather:violet", K.fa_t),
		# 4) 삼킨 수리: 수리 날개의 돌풍 + 바람에 실린 깃 + 눈 + 깃 부채 + (바람이 잘 때) 실. 바닥은 모든 미래
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			watch(g, e, true)
			e.v.pos = Vector2(g.W / 2, 96.0)
			if not e.cd.has("wd"): e.cd["wd"] = K.wd_first
			if P.tick(g, e, "wd", K.wd_iv): gust(g, e)
			gust_feathers(g, e)
			if P.tick(g, e, "fs", K.fs4_iv): foresee(g, e)
			if P.tick(g, e, "fa", K.fa4_iv): P.charged_fan(g, e, P.aim(g, e), 3, 0.42, K.fa_sp, "feather:violet", K.fa_t)
			if not e.cd.has("th"): e.cd["th"] = K.th4_first
			if P.tick(g, e, "th", K.th4_iv): threads(g, e, 3),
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
		1: g.efx("efx-rift-bloom-white", 0.0, -26.0, {"follow": e.id, "sc": 0.8})   # 간파: 이마의 눈이 뜨인다
		2: g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.0})
		3:   # 삼킨 수리: 날개가 펼쳐지고 균열이 찢어진다
			g.efx("efx-rift-tear", e.x, e.y + 30.0, {"rot": 1.2, "sc": 1.6, "sp": 0.5})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 1.8})

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
static func _glow_line(pts: PackedVector2Array, col: Color, w: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(pts, col, w))

## 눈: 아몬드 모양 테 + 보라 눈동자. open 0~1 로 뜨인다
static func _draw_eye(c: CanvasItem, q: Vector2, w: float, open: float, a: float, vertical := false) -> void:
	if a <= 0.0 or open <= 0.02: return
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var h: float = w * 0.46 * open
	for i in 9:
		var u: float = -1.0 + 2.0 * i / 8.0
		var d: float = h * (1.0 - u * u)
		var a0 := Vector2(u * w, -d)
		var b0 := Vector2(u * w, d)
		if vertical:
			a0 = Vector2(-d, u * w)
			b0 = Vector2(d, u * w)
		top.append(q + a0 + D.off)
		bot.append(q + b0 + D.off)
	var poly := top.duplicate()
	for i in range(8, -1, -1): poly.append(bot[i])
	c.draw_colored_polygon(poly, Color(INK, 0.8 * a))
	c.draw_circle(q + D.off, minf(h, w * 0.4), Color(Color(VIO), 0.9 * a))
	c.draw_circle(q + D.off, minf(h, w * 0.4) * 0.45, Color(INK, a))
	c.draw_polyline(top, Color(Color(WHT), a), 1.0)
	c.draw_polyline(bot, Color(Color(WHT), a), 1.0)

## 본다: 눈 표식. 기체가 있던 자리에서 이 자리까지 점선 실(갈 길), 눈, 좁혀 드는 고리
static func _draw_see(c: CanvasItem, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var q := Vector2(b.x, b.y)
	var a: float = clampf(b.t / 0.15, 0.0, 1.0) * clampf((b.warn - b.t) / 0.12, 0.0, 1.0)
	# 갈 길: 있던 자리 → 눈
	if b.len > 6.0:
		var from: Vector2 = q + Vector2.from_angle(b.ang) * b.len
		var n: int = int(b.len / 6.0)
		for i in n:
			if i % 2: continue
			var u0: float = float(i) / n
			var u1: float = float(i + 1) / n
			c.draw_line(from.lerp(q, u0) + D.off, from.lerp(q, u1) + D.off, Color(Color(WHT), 0.5 * a), 1.0)
	# 깃이 모여들 고리
	var r: float = b.width
	for i in 16:
		if i % 2: continue
		var th: float = TAU * i / 16.0 - g.time * 0.8
		c.draw_arc(q + D.off, lerpf(r + 8.0, r, k), th, th + TAU / 16.0, 3, Color(Color(VIO), (0.25 + 0.5 * k) * a), 1.5)
	_draw_eye(c, q, 9.0, clampf(b.t / 0.25, 0.0, 1.0), a)
	var gk: float = 0.35 * a
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(q + D.off, 7.0, Color(gk * 0.7, gk * 0.4, gk)))

## 간파: 발톱 자리. 예고 동안 세 발톱 금이 바깥에서 조여 들고 테가 붉게 깜빡인다. 켜지는 순간 찍힌 자국
static func _draw_talon(c: CanvasItem, g, b) -> void:
	var r: float = b.width / 2.0
	var q := Vector2(b.x, b.y + r)
	var on: bool = b.t >= b.warn
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	if not on:
		var bl: float = 0.55 + 0.45 * sin(b.t * 30.0)
		c.draw_circle(q + D.off, r, Color(Color(VIO), 0.12 + 0.14 * k))
		c.draw_arc(q + D.off, r, 0.0, TAU, 24, Color(1.0, 0.45, 0.6, 0.5 + 0.4 * bl), 1.5)
		for i in 3:
			var th: float = -PI / 2.0 + (i - 1) * 0.7
			var d0: float = lerpf(r + 16.0, r * 0.35, k)
			var dir := Vector2.from_angle(th)
			c.draw_line(q + dir * (d0 + 9.0) + D.off, q + dir * d0 + D.off, Color(Color(WHT), 0.9), 2.0)
		var back := Vector2.from_angle(PI / 2.0)
		var d1: float = lerpf(r + 16.0, r * 0.35, k)
		c.draw_line(q + back * (d1 + 7.0) + D.off, q + back * d1 + D.off, Color(Color(WHT), 0.9), 2.0)
	else:
		var f: float = 1.0 - clampf((b.t - b.warn) / b.life, 0.0, 1.0)
		c.draw_circle(q + D.off, r, Color(1.0, 0.9, 1.0, 0.75 * f))
		for i in 3:
			var x: float = (i - 1) * 7.0
			c.draw_line(q + Vector2(x - 3.0, -r - 4.0) + D.off, q + Vector2(x + 3.0, r + 4.0) + D.off, Color(Color(VIO), f), 2.5)
		var gk: float = 0.6 * f
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_circle(q + D.off, r + 3.0, Color(gk * 0.8, gk * 0.5, gk)))

## 미래의 실: 예고 동안 가늘게 떨리는 실, 켜지면 굵은 빛줄기
static func _draw_thread(c: CanvasItem, g, b) -> void:
	var o := Vector2(b.x, b.y)
	var dir := Vector2.from_angle(b.ang)
	var nrm := Vector2(-dir.y, dir.x)
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		var pts := PackedVector2Array()
		for i in 25:
			var u: float = float(i) / 24.0
			var wob: float = sin(u * 40.0 + g.time * 18.0 + b.ang * 9.0) * 1.2 * (1.0 - k)
			pts.append(o + dir * (u * b.len * minf(1.0, b.t / 0.2)) + nrm * wob + D.off)
		c.draw_polyline(pts, Color(Color(WHT), 0.35 + 0.5 * k), 1.0)
		if k > 0.6 and int(b.t * 24.0) % 2 == 0:
			c.draw_line(o + D.off, o + dir * b.len + D.off, Color(Color(VIO), 0.22), b.width)
	else:
		var f: float = 1.0 - clampf((b.t - b.warn) / b.life, 0.0, 1.0)
		var w: float = b.width * (0.4 + 0.6 * f)
		var p0: Vector2 = o + D.off
		var p1: Vector2 = o + dir * b.len + D.off
		c.draw_line(p0, p1, Color(Color(VIO), 0.85), w)
		c.draw_line(p0, p1, Color(1, 1, 1, 0.95), w * 0.45)
		var gk: float = 0.5 * f + 0.2
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_line(p0, p1, Color(gk * 0.75, gk * 0.6, gk), w + 5.0))

## 버릇: 봉해지는 칸. 예고 동안 테가 조여 들고 가운데에 눈과 '버릇', 봉해지면 엮인 실 무늬
static func _draw_seal(c: CanvasItem, g, b) -> void:
	var r := Rect2(b.x - b.width / 2.0, b.y, b.width, b.len)
	var ctr: Vector2 = r.get_center()
	var on: bool = b.t >= b.warn
	var left: float = b.warn + b.life - b.t
	var a: float = clampf(left / 0.4, 0.0, 1.0)
	if not on:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.08 + 0.14 * k + 0.05 * sin(b.t * 16.0)))
		var m: float = lerpf(14.0, 0.0, k)
		c.draw_rect(Rect2(r.position - Vector2(m, m) + D.off, r.size + Vector2(m, m) * 2.0), Color(1.0, 0.45, 0.6, 0.4 + 0.5 * k), false, 1.5)
		_draw_eye(c, ctr - Vector2(0, 8), 11.0, clampf(b.t / 0.3, 0.0, 1.0), 1.0)
		var tw: float = FONT.get_string_size("곧 봉쇄", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		c.draw_string(FONT, ctr + Vector2(-tw / 2.0, 14.0) + D.off, "곧 봉쇄", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.8, 0.9, 0.95))
		return
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(INK, 0.72 * a))
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.16 * a))
	# 엮인 실: 마름모 격자
	var step := 12.0
	var s0: float = fposmod(g.time * 5.0, step)
	var x: float = r.position.x - r.size.y + s0
	while x < r.end.x:
		var x0: float = maxf(x, r.position.x)
		var x1: float = minf(x + r.size.y, r.end.x)
		if x1 > x0:
			c.draw_line(Vector2(x0, r.position.y + (x0 - x)) + D.off, Vector2(x1, r.position.y + (x1 - x)) + D.off, Color(Color(VIO), 0.4 * a), 1.0)
			c.draw_line(Vector2(x0, r.end.y - (x0 - x)) + D.off, Vector2(x1, r.end.y - (x1 - x)) + D.off, Color(Color(WHT), 0.22 * a), 1.0)
		x += step
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.9 * a), false, 1.5)
	_draw_eye(c, ctr, 12.0, 1.0, 0.85 * a)
	# 곧 풀린다: 테가 깜빡인다
	if left < 1.2 and int(b.t * 10.0) % 2 == 0:
		c.draw_rect(Rect2(r.position + Vector2(2, 2) + D.off, r.size - Vector2(4, 4)), Color(Color(WHT), 0.5 * a), false, 1.0)
	var gk: float = 0.25 * a
	var pts := PackedVector2Array([r.position + D.off, Vector2(r.end.x, r.position.y) + D.off, r.end + D.off, Vector2(r.position.x, r.end.y) + D.off, r.position + D.off])
	_glow_line(pts, Color(gk * 0.7, gk * 0.4, gk), 4.0)

## 버릇: 지켜보는 얼룩 (가장 오래 머문 칸이 옅게 물든다)
static func _draw_stain(c: CanvasItem, g, b) -> void:
	var r := Rect2(b.x - b.width / 2.0, b.y, b.width, b.len)
	var a: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((b.warn - b.t) / 0.3, 0.0, 1.0)
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.07 * a))
	_draw_eye(c, r.get_center(), 7.0, 0.55, 0.35 * a)

## 돌풍: 화면 전체에 바람 줄기. 예고 동안은 가장자리의 큰 화살표와 '곧 돌풍', 부는 동안은 빠르게 흐르는 줄기
static func _draw_wind(c: CanvasItem, g, b) -> void:
	var right: bool = cos(b.pa) > 0.0
	var sgn: float = 1.0 if right else -1.0
	var on: bool = b.t >= b.warn
	var a: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.4, 0.0, 1.0)
	var sp: float = 260.0 if on else 70.0
	var n := 22
	for i in n:
		var y: float = 30.0 + fposmod(i * 97.3, g.H - 50.0)
		var ln: float = 16.0 + fposmod(i * 37.1, 22.0)
		var x: float = fposmod(i * 61.7 + g.time * sp * sgn * (0.7 + fposmod(i * 0.37, 0.6)), g.W + 60.0) - 30.0
		var col := Color(Color(GOLD if i % 3 == 0 else WHT), (0.42 if on else 0.2) * a)
		c.draw_line(Vector2(x, y) + D.off, Vector2(x - ln * sgn, y) + D.off, col, 1.0)
	# 화살표: 바람이 가는 쪽 가장자리로 흐른다
	var ka: float = (0.9 if not on else 0.45) * a
	for j in 3:
		var u: float = fposmod(g.time * (0.9 if not on else 1.8) + j * 0.33, 1.0)
		var ax: float = (g.W * 0.5) + sgn * (u - 0.5) * 120.0
		for yy in [150.0, 330.0]:
			var tip := Vector2(ax + 6.0 * sgn, yy)
			var fa: float = ka * (1.0 - absf(u - 0.5) * 2.0)
			c.draw_line(tip + Vector2(-8.0 * sgn, -8.0) + D.off, tip + D.off, Color(Color(GOLD), fa), 2.0)
			c.draw_line(tip + Vector2(-8.0 * sgn, 8.0) + D.off, tip + D.off, Color(Color(GOLD), fa), 2.0)
	var txt: String = ("곧 돌풍 " if not on else "돌풍 ") + ("▶" if right else "◀")
	if not right: txt = "◀ " + ("곧 돌풍" if not on else "돌풍")
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var ta: float = a * (1.0 if on or int(b.t * 8.0) % 2 == 0 else 0.5)
	c.draw_string(FONT, Vector2(g.W / 2.0 - tw / 2.0, 240.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.9, 0.6, 0.9 * ta))

## 모든 미래의 현: 줄마다 세 가닥이 떨리다가, 켜지면 줄 전체가 빛난다
static func _draw_string(c: CanvasItem, g, b) -> void:
	var x0: float = b.x - b.width / 2.0
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		c.draw_rect(Rect2(Vector2(x0, b.y) + D.off, Vector2(b.width, b.len)), Color(Color(VIO), 0.05 + 0.13 * k + (0.08 if k > 0.7 and int(b.t * 20.0) % 2 == 0 else 0.0)))
		for j in 3:
			var sx: float = x0 + b.width * (j + 0.5) / 3.0
			var pts := PackedVector2Array()
			for i in 17:
				var u: float = float(i) / 16.0
				pts.append(Vector2(sx + sin(u * 30.0 + g.time * 20.0 + sx) * 1.1 * (1.0 - k), b.y + u * b.len * minf(1.0, b.t / 0.3)) + D.off)
			c.draw_polyline(pts, Color(Color(WHT), 0.3 + 0.55 * k), 1.0)
	else:
		var f: float = 1.0 - clampf((b.t - b.warn) / b.life, 0.0, 1.0)
		c.draw_rect(Rect2(Vector2(x0 + 1.0, b.y) + D.off, Vector2(b.width - 2.0, b.len)), Color(Color(VIO), 0.55 + 0.3 * f))
		c.draw_rect(Rect2(Vector2(b.x - b.width * 0.28, b.y) + D.off, Vector2(b.width * 0.56, b.len)), Color(1, 1, 1, 0.55 + 0.4 * f))
		var gk: float = 0.3 + 0.3 * f
		var p0: Vector2 = Vector2(b.x, b.y) + D.off
		var p1: Vector2 = Vector2(b.x, b.y + b.len) + D.off
		var w: float = b.width
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_line(p0, p1, Color(gk * 0.7, gk * 0.5, gk), w))

## 보지 못한 실: 비어 있는 한 줄. 금색 점선 한 가닥과 아래를 가리키는 표시
static func _draw_unseen(c: CanvasItem, g, b) -> void:
	var a: float = clampf(b.t / 0.2, 0.0, 1.0) * clampf((b.warn - b.t) / 0.2, 0.0, 1.0)
	var s0: float = fposmod(g.time * 30.0, 12.0)
	var y: float = b.y - 12.0 + s0
	while y < b.y + b.len:
		c.draw_line(Vector2(b.x, maxf(y, b.y)) + D.off, Vector2(b.x, y + 6.0) + D.off, Color(Color(GOLD), 0.85 * a), 1.0)
		y += 12.0
	c.draw_rect(Rect2(Vector2(b.x - b.width / 2.0, b.y) + D.off, Vector2(b.width, b.len)), Color(Color(GOLD), 0.07 * a))
	var txt := "보지 못한 실"
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var tx: float = clampf(b.x - tw / 2.0, 3.0, g.W - tw - 3.0)
	c.draw_string(FONT, Vector2(tx, 420.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.9, 0.6, 0.95 * a))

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

## 몸 뒤: 예고·구역 그림, 삼킨 수리의 날개(4페이즈에 펼쳐진다), 든 손에서 위로 뻗는 미래의 실, 보라 균열
static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-wind": _draw_wind(c, g, b)
			"x-stain": _draw_stain(c, g, b)
			"x-seal": _draw_seal(c, g, b)
			"x-string": _draw_string(c, g, b)
			"x-unseen": _draw_unseen(c, g, b)
	var ctr := Vector2(e.x, e.y + 4.0)
	# 삼킨 수리의 날개
	var spread: float = 0.0
	if e.phase == 3: spread = clampf(_tm(g, e) / 0.8, 0.0, 1.0)
	elif e.state == "shift" and e.phase == 2: spread = 0.0
	if spread > 0.0:
		# 그림(시트)에 날개가 있으므로 이것은 뒤에 비치는 큰 그림자다
		var beat: float = sin(g.time * 5.0)
		var wa: float = a * 0.45 * spread
		for sd in [-1.0, 1.0]: _wing(c, ctr, sd, spread, beat, wa)
	# 미래의 실: 든 손에서 위로 부채처럼 뻗는 가는 실 (페이즈가 오를수록 많다)
	var h: Vector2 = hand(e)
	var nt: int = 5 + 2 * e.phase
	for i in nt:
		var u: float = (float(i) / (nt - 1)) - 0.5
		var th: float = -PI / 2.0 + u * 1.7 + sin(g.time * 0.7 + i) * 0.04
		var dir := Vector2.from_angle(th)
		var ln: float = 150.0
		var col := Color(Color(VIO if i % 2 else WHT), (0.16 + 0.08 * sin(g.time * 2.0 + i * 1.3)) * a)
		c.draw_line(h + D.off, h + dir * ln + D.off, col, 1.0)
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

## 몸 앞(탄 위): 눈 표식, 발톱 자리, 실. 든 손끝의 빛
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-eye": _draw_see(c, g, b)
			"x-talon": _draw_talon(c, g, b)
			"x-thread": _draw_thread(c, g, b)
	if e.state != "fight": return
	var h: Vector2 = hand(e)
	var pk: float = 0.5 + 0.5 * sin(g.time * 5.0)
	c.draw_circle(h + D.off, 1.5 + pk, Color(1, 1, 1, 0.8))
	var gk: float = 0.3 + 0.2 * pk
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(h + D.off, 5.0, Color(gk * 0.8, gk * 0.6, gk)))
