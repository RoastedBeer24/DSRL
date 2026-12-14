# 탄막 패턴 도구. 세계 파일의 적·보스가 이것들을 조합해 쓴다. g 는 런(run.gd), e 는 탄을 쏘는 적.
extends RefCounted

const DOWN := PI / 2.0

## 적에서 가장 가까운 플레이어를 향하는 각도.
static func aim(g, e) -> float:
	var p = g.target_for(e.x, e.y)
	return atan2(p.y - e.y, p.x - e.x)

## 주기 타이머: iv 초마다 한 번 true. 이름(k)을 달리하면 적 하나가 여러 주기를 독립적으로 돌린다.
static func tick(g, e, k: String, iv: float) -> bool:
	var v: float = e.cd.get(k, iv * 0.6) - g.dt
	if v > 0.0:
		e.cd[k] = v
		return false
	e.cd[k] = v + iv
	return true

## a 방향을 중심으로 spread 폭에 n 발.
static func fan(g, e, a: float, n: int, spread: float, sp: float, kind: String, o := {}) -> void:
	for i in n:
		g.shoot(e.x, e.y, a + ((float(i) / (n - 1) - 0.5) * spread if n > 1 else 0.0), sp, kind, o)

## 전방위 n 발. off 는 시작 각도.
static func ring(g, e, n: int, sp: float, off: float, kind: String, o := {}) -> void:
	for i in n:
		g.shoot(e.x, e.y, off + float(i) / n * TAU, sp, kind, o)

static func ring_at(g, x: float, y: float, n: int, sp: float, off: float, kind: String, o := {}) -> void:
	for i in n:
		g.shoot(x, y, off + float(i) / n * TAU, sp, kind, o)

## 화면 위쪽 무작위 위치에서 아래로 떨어지는 탄.
static func rain(g, sp: float, kind: String) -> void:
	g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, DOWN, sp, kind)

# ── 예고 도구 (중간보스 패턴이 주로 쓴다). 큰 공격은 반드시 이것들로 먼저 보여 준다

## t 초 뒤에 fn(g, e) 를 부른다. 이것을 쓰는 페이즈는 매 걸음 맨 앞에서 run_later(g, e) 를 부른다.
## 페이즈가 바뀌면 e.v 와 함께 비워진다
static func later(g, e, t: float, fn: Callable) -> void:
	if not e.v.has("_q"): e.v["_q"] = []
	e.v["_q"].append([e.pt + t, fn])

static func run_later(g, e) -> void:
	var q = e.v.get("_q")
	if q == null: return
	for i in range(q.size() - 1, -1, -1):
		if e.pt >= q[i][0]:
			var f: Callable = q[i][1]
			q.remove_at(i)
			f.call(g, e)

## 예고선: (x, y)에서 ang 쪽으로 폭 w 의 띠가 t 초 깜빡인다. 맞지 않는다 (광선의 예고만 쓴다)
static func warn_line(g, x: float, y: float, ang: float, t: float, w := 6.0, col := "ffffff", ln := 700.0) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": w, "color": col, "len": ln})

## 예고 표식: (x, y)에 흐린 탄이 t 초 맺혔다가(맞지 않음) 사라지며 then(g, x, y) 를 부른다
## 맺힐 때 그 탄 색으로 빛이 모이고(efx-gather-색), 터질 때 퍼진다(efx-pop-색). 세계 파일에서 더 맞는 이펙트를 따로 붙여도 된다
## fx false 면 기본 이펙트를 붙이지 않는다 (세계 파일이 고유 이펙트를 직접 붙일 때)
static func mark(g, x: float, y: float, t: float, kind: String, then: Callable, fx := true) -> void:
	var cn: String = g.efx_col(kind)
	if fx: g.efx("efx-gather-" + cn, x, y, {"sp": clampf(0.5 / max(t, 0.1), 0.4, 2.0)})
	g.shoot(x, y, DOWN, 0.0, kind, {"ghost": t + 0.05, "fuse": t, "on_fuse": func(g2, b):
		if fx: g2.efx("efx-pop-" + cn, b.x, b.y)
		then.call(g2, b.x, b.y)})

## 모아 쏘기: 탄이 제자리에서 t 초 흐리게 맺혔다가(맞지 않음) 날아간다. o 에 다른 탄 설정을 더할 수 있다
static func charged(g, x: float, y: float, a: float, sp: float, kind: String, t: float, o := {}) -> void:
	var oo := o.duplicate()
	oo["halt"] = 0.001; oo["hold"] = t; oo["ghost"] = t
	if not o.get("no_fx", false): g.efx("efx-gather-" + g.efx_col(kind), x, y, {"sp": clampf(0.5 / max(t, 0.1), 0.4, 2.0)})
	oo.erase("no_fx")
	g.shoot(x, y, a, sp, kind, oo)

static func charged_fan(g, e, a: float, n: int, spread: float, sp: float, kind: String, t: float, o := {}) -> void:
	for i in n:
		charged(g, e.x, e.y, a + ((float(i) / (n - 1) - 0.5) * spread if n > 1 else 0.0), sp, kind, t, o)

static func charged_ring(g, x: float, y: float, n: int, sp: float, off: float, kind: String, t: float, o := {}) -> void:
	for i in n:
		charged(g, x, y, off + float(i) / n * TAU, sp, kind, t, o)

## 가로 탄 줄: 높이 y 에서 아래로(ang) 내려오는 n 발의 줄. 가운데가 gx 이고 폭 gw 인 틈을 비운다
static func row_gap(g, y: float, ang: float, sp: float, n: int, gx: float, gw: float, kind: String, o := {}) -> void:
	for i in n:
		var x: float = 6.0 + (g.W - 12.0) * float(i) / (n - 1)
		if abs(x - gx) < gw / 2.0: continue
		g.shoot(x, y, ang, sp, kind, o)
