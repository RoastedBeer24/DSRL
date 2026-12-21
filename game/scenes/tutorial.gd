# 첫 플레이 안내: 처음 한 판(혼자, 일반 판)에서만. 이동 → 저속 → 대시 → 자동 공격 → 버스트 → 강화 순서로 해 보면 넘어간다.
# 끝나거나 '건너뛰기'를 누르면 저장의 tut_done 을 켠다 (설정 > 기타에서 다시 볼 수 있다). 안내 중에는 구역 첫 웨이브를 붙잡아 둔다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const SKIP := Rect2(196, 368, 66, 20)

var app
var play
var g
var step := 0
var st := 0.0           # 이 단계에서 지난 시간
var acc := 0.0          # 이 단계의 진행 (이동 거리, 저속 시간)
var last := Vector2.ZERO
var done := false
var ok_t := 0.0         # '좋아요!' 표시 남은 시간

func _init(a, p) -> void:
	app = a
	play = p
	g = p.g
	last = Vector2(g.me.x, g.me.y)
	g.on("dash", func(q, _b): if q == g.me and step == 2: _next())
	g.on("burst", func(q, _b): if q == g.me and step == 4: _next())

func _steps() -> Array:
	var m: bool = app.mobile
	return [
		["이동", "왼쪽 아래를 누른 채 끌어 움직여요." if m else "방향키나 WASD 로 움직여요."],
		["저속", "오른쪽 아래 저속 버튼을 누르고 있으면 느리고 정밀하게 움직여요. 가운데 점만 맞지 않으면 돼요." if m else "Ctrl 을 누르고 있으면 느리고 정밀하게 움직여요. 가운데 점만 맞지 않으면 돼요."],
		["대시", "대시 버튼을 누르거나 빈 곳을 빠르게 쓸어 보세요. 대시하는 동안은 무적이에요." if m else "Shift 로 대시해 보세요. 대시하는 동안은 무적이고, 피한 탄만큼 버스트 게이지가 차요."],
		["공격", "공격은 저절로 나가 적을 따라가요. 탄을 피하는 데만 집중하세요."],
		["버스트", "게이지가 가득 찼어요. 버스트 버튼으로 탄을 지우고 큰 피해를 줘요." if m else "게이지가 가득 찼어요. R 로 버스트! 화면의 탄을 지우고 큰 피해를 줘요."],
		["강화", "구역 중간과 보스 뒤에 강화를 하나씩 골라요. 같은 카드를 겹치면 강해지고, 재료 두 장을 다 모으면 진화해요."],
	]

func _next() -> void:
	step += 1
	st = 0.0
	acc = 0.0
	ok_t = 0.8
	app.snd.play("select")
	if step == 4: g.me.gauge = 100.0   # 버스트를 바로 써 볼 수 있게
	if step >= _steps().size(): _finish()

func _finish() -> void:
	done = true
	app.save.d.tut_done = true
	app.save.flush()

func update(dt: float, c: Dictionary) -> void:
	if done: return
	st += dt
	ok_t = maxf(0.0, ok_t - dt)
	if app.inp.tapped(SKIP):
		_finish()
		return
	# 안내 중에는 첫 웨이브를 붙잡아 둔다 (버스트 단계까지)
	if step < 4 and g.phase == "intro": g.pt = 0.0
	var pos := Vector2(g.me.x, g.me.y)
	match step:
		0:
			acc += pos.distance_to(last)
			if acc > 90.0: _next()
		1:
			if c.get("focus", false) and pos.distance_to(last) > 0.0: acc += dt
			if acc > 0.8: _next()
		3:
			if st > 3.5: _next()
		5:
			if st > 6.0: _next()
	last = pos

func draw() -> void:
	if done: return
	var ui = app.ui
	var s: Array = _steps()[min(step, _steps().size() - 1)]
	var y := 300.0
	ui.panel(8, y, C.W - 16, 92, Color("ffd24a"), Color(0.07, 0.05, 0.11, 0.88))
	ui.text("안내 %d/%d · %s" % [step + 1, _steps().size(), s[0]], 16, y + 6, {"size": "s", "color": Color("ffd24a")})
	if ok_t > 0.0: ui.text("좋아요!", C.W - 16, y + 6, {"size": "s", "align": "right", "color": Color("9affc8")})
	ui.text(ui.wrap(s[1], C.W - 32, "s"), 16, y + 24, {"size": "s", "color": Color.WHITE, "lh": 14})
	# 진행 막대 (이동·저속)
	var k := -1.0
	if step == 0: k = acc / 90.0
	elif step == 1: k = acc / 0.8
	if k >= 0.0:
		ui.rect(16, y + 80, C.W - 110, 4, Color(1, 1, 1, 0.15))
		ui.rect(16, y + 80, (C.W - 110) * clampf(k, 0.0, 1.0), 4, Color("9affc8"))
	ui.button(SKIP, "건너뛰기", false, {"size": "s"})
