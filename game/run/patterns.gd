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
