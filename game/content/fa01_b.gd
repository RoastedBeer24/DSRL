# FA-01의 두 번째 전투 방식 '한계 출력'. 첫 번째(fa01.gd)의 저절로 차는 빔 대신, 저속을 누르는 동안 빔이 계속 나가고 열이 오른다. 수치는 모두 임시다.
# 뜨거울수록 빔이 굵고 세지만, 끝까지 오르면 과열되어 식을 때까지 빔이 멈춘다. 탄을 스치면 조금 식고, 대시하면 열을 산탄으로 뿜어낸다.
# 코옵: 과열·뿜기·한계 방전은 그 기체를 가진 쪽(p.local)이 정해 kit_tell 로 알리고, 피해는 g.hurt 가 호스트에서만 준다.
extends "res://game/content/fa01.gd"

const PULSE_B := 4.9           # 펄스탄 한 발 (첫 번째 방식 2.2. 빔을 쏘지 않을 때의 주력이라 세다)
const MISSILE_B := 8.4         # 소형 미사일 한 발 (펄스탄이 센 만큼 첫 번째 방식 6보다 세다)
# 빔: 차가울 때 lo, 다 달았을 때 hi 의 초당 피해(열의 제곱으로 오른다). 폭도 w0 → w1
const HOTBEAM := {"lo": 68.0, "hi": 172.0, "w0": 7.0, "w1": 13.0}
# 열: fill 초에 다 차고 cool 초에 다 식는다. 과열되면 lock 초 동안 빔이 멈춘다. 스치면 graze 만큼 식는다
const TEMP := {"fill": 3.0, "cool": 2.4, "lock": 2.4, "graze": 0.05}
# 대시로 뿜는 열: 열 min 부터. 앞쪽 부채꼴로 n0 + n1 × 열 발, 한 발 dmg
const GUSH := {"min": 0.25, "n0": 3, "n1": 7, "dmg": 6.0, "fan": 0.9, "sp": 420.0, "life": 0.75, "turn": 1.6}
const LIMIT := {"min": 0.5, "dmg": 45.0, "keep": 0.3}                # 한계 방전
const FIN := {"cool": 1.5, "lock": 0.5, "r": 46.0}                    # 냉각 핀
const GLOW := {"t": 3.0, "k": 1.9, "min": 0.4}                        # 잔열
const FEED_B := [0.012, 0.022]                                       # 피드백 회로: 펄스탄 명중마다 식는 양
const VENT_B := {"extra": 4, "r": 40.0}                               # 배기 대시
const EDGE := {"graze": 2.0, "at": 0.8}                               # 과부하

var form := 2

func _init() -> void:
	form_name = "한계 출력"
	info = info.duplicate(true)
	info.trait = "빔을 스스로 켜고 끈다. 뜨거울수록 세지만 끝까지 달구면 멈춘다. 넘치기 직전에 떼거나 대시로 열을 뿜어낸다."
	info.skills = [
		["기본 공격", "펄스탄. 저속이 아닐 때 나가며 적을 따라간다. 그동안 열이 식는다."],
		["보조", "한계 빔. 저속을 누르는 동안 빔이 계속 나가고 열이 오른다. 뜨거울수록 굵고 세다. 끝까지 오르면 과열되어 식을 때까지 멈춘다. 탄을 스치면 조금 식는다."],
		["버스트", "최대 출력. 2.2초 동안 굵은 빔을 쏘며 기둥 안의 탄을 지운다."],
		["대시", "도약. 진행 반대 방향으로 펄스탄을 흩뿌리고, 쌓인 열을 앞쪽으로 산탄처럼 모두 뿜어내 단번에 식는다. 대시 중에는 무적이다."],
	]

func upgrades() -> Array:
	var out: Array = []
	for u in super.upgrades():
		var v: Dictionary = u.duplicate()
		match u.id:
			"prism", "tracking":
				v.excl = u.excl.map(func(x): return "limitshot" if x == "railgun" else x)
			"railgun":
				v = {"id": "limitshot", "form": true, "branch": "기본 · 변형", "cat": "atk", "name": "한계 방전", "max": 1, "excl": ["prism", "tracking"],
					"desc": func(_lv): return "달아오른 채로 저속을 떼면 관통탄 한 발(피해 최대 %d, 열이 높을수록 셈). 지나는 길의 탄을 지우고, 그만큼 식는다." % LIMIT.dmg}
			"heatsink":
				v = {"id": "coolfin", "form": true, "branch": "기본", "cat": "util", "name": "냉각 핀", "max": 2,
					"desc": func(lv): return "열이 %.1f배 빨리 식는다." % FIN.cool + (" 과열되는 순간 둘레의 탄을 지우고, 멈추는 시간이 절반." if lv >= 2 else "")}
			"fullfire":
				v = {"id": "afterglow", "form": true, "branch": "보조 · 변형", "cat": "atk", "name": "잔열", "max": 1, "excl": ["missile"],
					"desc": func(_lv): return "달아오른 채로 저속을 떼면 %d초 동안 펄스탄도 달아오른다. 피해 최대 %.1f배, 적 하나를 꿰뚫는다." % [GLOW.t, GLOW.k]}
			"missile":
				v.excl = ["afterglow"]
				v.desc = func(_lv): return "펄스탄 대신 0.6초마다 미사일 4발. 옆으로 퍼졌다 적에게 꺾여 들어가 작게 터진다(발당 %.0f)." % MISSILE_B
			"feedback":
				v.form = true
				v.desc = func(lv): return "펄스탄이 적에 맞을 때마다 열이 더 식는다(명중마다 %.1f%%)." % (FEED_B[lv - 1] * 100.0) + (" 펄스탄 피해 +25%." if lv >= 2 else "")
			"ventjump":
				v.form = true
				v.desc = func(lv): return "대시로 열을 뿜을 때 산탄 +%d발." % VENT_B.extra + (" 뿜는 순간 둘레의 탄을 지우고, 도약 산탄도 +%d발." % VENT.extra if lv >= 2 else "")
			"overload":
				v.form = true
				v.desc = func(lv): return "빔을 쏘는 동안 탄을 스치면 두 배로 식는다." + (" 열이 80% 를 넘으면 빔이 붉어지고 피해 1.2배·폭 +4." if lv >= 2 else "")
		out.append(v)
	return out

func init(g, p) -> void:
	super.init(g, p)
	for id in ["railgun", "heatsink", "fullfire"]: p.up[id] = 0   # 첫 번째 방식의 카드. 함께 쓰는 코드가 읽는다
	# hot 열(0~1), lock 과열로 멈춘 남은 초, was 지난 갱신에 빔을 쏘았나, glow 잔열 남은 초, gk 잔열 세기
	p.kit.merge({"hot": 0.0, "lock": 0.0, "was": false, "glow": 0.0, "gk": 0.0}, true)
	var k: Dictionary = p.kit
	k.pulse_hit = func(_s, _e):
		if p.up.feedback > 0 and k.lock <= 0.0: k.hot = maxf(0.0, k.hot - FEED_B[p.up.feedback - 1])

func _on_graze(_g, p) -> void:
	var k: Dictionary = p.kit
	if k.lock > 0.0: return
	k.hot = maxf(0.0, k.hot - TEMP.graze * (EDGE.graze if p.up.overload > 0 and k.beam_t > 0.0 else 1.0))

func _pulse_dmg(p) -> float:
	return PULSE_B * (FEED.dmg2 if p.up.feedback >= 2 else 1.0) * (lerpf(1.0, GLOW.k, p.kit.gk) if p.kit.glow > 0.0 else 1.0)

func _missile_dmg() -> float:
	return MISSILE_B

func _pulse_pen(p) -> int:
	return 1 if p.kit.glow > 0.0 else 0

func _pulse_sc(p) -> float:
	return 1.4 if p.kit.glow > 0.0 else 1.0

func _width(p) -> float:
	var h: float = p.kit.hot
	var w: float = lerpf(HOTBEAM.w0, HOTBEAM.w1, h * h) if p.kit.od_t <= 0.0 else BEAM.w * OVERDRIVE.w
	return w + (4.0 if p.up.overload >= 2 and h >= EDGE.at else 0.0)

func _beam_dps(p) -> float:
	var h: float = p.kit.hot
	var d: float = lerpf(HOTBEAM.lo, HOTBEAM.hi, h * h) if p.kit.od_t <= 0.0 else BEAM.dps * OVERDRIVE.k
	if p.up.tracking > 0: d *= TRACK.k
	if p.up.overload >= 2 and h >= EDGE.at: d *= OVERLOAD.k
	return d

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.rail_t = maxf(0.0, k.rail_t - dt)
	k.glow = maxf(0.0, k.glow - dt)
	if k.orb_t > 0.0: _orbital(g, p, dt)
	if k.burst_t > 0.0:
		_burst_tick(g, p, dt)
		k.hot = 0.0      # 버스트가 끝나면 차가운 채로 다시 시작한다
		k.lock = 0.0
		k.was = false
		return
	_track(g, p, dt)
	if k.od_t > 0.0:
		# 오버드라이브: 저속과 상관없이 빔이 나가고 열은 오르지 않는다
		k.od_t -= dt
		if p.firing: _beams(g, p)
		return
	var fin: float = FIN.cool if p.up.coolfin > 0 else 1.0
	k.lock = maxf(0.0, k.lock - dt)
	var on: bool = p.firing and p.focus_in and k.lock <= 0.0
	k.beam_t = 1.0 if on else 0.0
	if on:
		k.hot += dt / TEMP.fill
		if k.hot >= 1.0:
			k.hot = 1.0
			if p.local:
				_overheat(g, p)
				g.kit_tell(p, ["o"])
				on = false
		if on: _beams(g, p)
	else:
		if k.was and p.local and k.lock <= 0.0 and k.hot > 0.0 and not p.focus_in:
			_release(g, p, k.hot)
			g.kit_tell(p, ["r", k.hot])
		if k.lock > 0.0: k.hot = k.lock / _lock_t(p)      # 과열: 막대가 다 줄면 풀린다
		else: k.hot = maxf(0.0, k.hot - dt * fin / TEMP.cool)
		if not k.heat.is_empty(): _melt(g, p)
		_side(g, p, dt)
	k.was = on

func _lock_t(p) -> float:
	return TEMP.lock * (FIN.lock if p.up.coolfin >= 2 else 1.0)

## 과열: 빔이 멈추고 식을 때까지 못 쏜다
func _overheat(g, p) -> void:
	p.kit.lock = _lock_t(p)
	p.kit.beam_t = 0.0
	p.kit.was = false
	g.add_fx("fa01-spark", p.x, p.y - 16.0, p.fx)
	if p.local: g.sfx("warn", 0.2, 0.7)
	if p.up.coolfin >= 2: _purge(g, p, FIN.r)

## 저속을 뗀 순간 (h: 그때의 열): 한계 방전, 잔열
func _release(g, p, h: float) -> void:
	var k: Dictionary = p.kit
	if p.up.limitshot > 0 and h >= LIMIT.min:
		k.rail_t = RAIL.flash
		k.rail_x = p.x
		g.shake = maxf(g.shake, 0.12)
		for e in g.foes:
			if not e.dead and e.y < p.y and absf(e.x - p.x) < RAIL.w / 2.0 + e.r: g.hurt(e, LIMIT.dmg * h * h, p.idx, "main")
		for b in g.bul:
			if not b.dead and b.y < p.y and absf(b.x - p.x) < RAIL.w / 2.0 + b.b.r: g.block_bullet(b)
		k.hot = maxf(0.0, h - LIMIT.keep)
	if p.up.afterglow > 0 and h >= GLOW.min:
		k.glow = GLOW.t
		k.gk = h

func on_dash(g, p) -> void:
	super.on_dash(g, p)
	var k: Dictionary = p.kit
	if not p.local or k.lock > 0.0 or k.burst_t > 0.0 or k.od_t > 0.0 or k.hot < GUSH.min: return
	var h: float = k.hot
	_gush(g, p, h)
	g.kit_tell(p, ["v", h])

## 대시로 열을 앞쪽으로 뿜는다 (대시 자체에 붙은 공격)
func _gush(g, p, h: float) -> void:
	var k: Dictionary = p.kit
	k.hot = 0.0
	k.was = false
	k.beam_t = 0.0
	var n: int = GUSH.n0 + roundi(GUSH.n1 * h) + (VENT_B.extra if p.up.ventjump > 0 else 0)
	for i in n:
		var o: float = (i - (n - 1) / 2.0) / maxf(1.0, (n - 1) / 2.0)
		g.add_shot({"x": p.dash_from.x, "y": p.dash_from.y - 12.0, "ang": UP + o * GUSH.fan * 0.5, "sp": GUSH.sp * (1.0 - 0.12 * (i % 2)), "dmg": GUSH.dmg, "r": 4.0,
			"turn": GUSH.turn, "range": 240.0, "life": GUSH.life, "sc": 1.5, "owner": p.idx, "src": "dash", "draw": k.draw_pulse})
	if p.up.ventjump >= 2: _purge(g, p, VENT_B.r)
	g.add_fx("fa01-spark", p.dash_from.x, p.dash_from.y - 18.0, p.fx)

## 상대 화면에서 온 소식: o 과열, v 뿜기, r 저속을 뗌
func on_kit(g, p, data) -> void:
	match data[0]:
		"o": _overheat(g, p)
		"v": _gush(g, p, clampf(float(data[1]), 0.0, 1.0))
		"r": _release(g, p, clampf(float(data[1]), 0.0, 1.0))

func _beam_tint(p) -> Color:
	var h: float = p.kit.hot
	if p.kit.od_t > 0.0: return Color(-1, 0, 0)
	if p.up.overload >= 2 and h >= EDGE.at: return Color(1.0, 0.6, 0.5)
	# 차가우면 옅은 호박색, 달아오를수록 붉은 기운
	return Color(1.0, 1.0, 1.15).lerp(Color(1.1, 0.72, 0.6), h * h)

## 열 막대: 차가우면 호박색, 달면 붉게. 끝에 가까우면 깜박이고 과열이면 잿빛으로 줄어든다
func _draw_charge(_c: CanvasItem, _g, _p) -> void:
	pass

func draw_under(c: CanvasItem, g, p) -> void:
	super.draw_under(c, g, p)
	var k: Dictionary = p.kit
	if k.burst_t > 0.0 or k.od_t > 0.0: return
	var x: float = roundf(p.x)
	var y: float = roundf(p.y) + 22.0
	var h: float = k.hot
	var col: Color = Color("8a8078") if k.lock > 0.0 else AMBER.lerp(Color("ff4a30"), clampf((h - 0.3) / 0.6, 0.0, 1.0))
	if h > 0.8 and k.lock <= 0.0 and fmod(g.time, 0.16) < 0.08: col = HOT
	c.draw_rect(Rect2(x - 9, y - 1, 18, 4), D.tc(Color(0.12, 0.08, 0.06, 0.85)))
	if h > 0.0: D.dot(c, Rect2(x - 8, y, maxf(1.0, roundf(16.0 * h)), 2), col, 0.25)
	# 과열: 포신에서 김이 피어오른다
	if k.lock > 0.0:
		for i in 6:
			var u: float = fmod(g.time * 1.4 + i * 0.37, 1.0)
			var s: float = 2.0 + 2.0 * u
			c.draw_rect(Rect2(roundf(p.x + 4.0 + sin(i * 2.1 + g.time * 3.0) * (2.0 + 4.0 * u)), roundf(p.y - 14.0 - 22.0 * u), s, s), D.tc(Color(0.86, 0.84, 0.82, 0.55 * (1.0 - u))))
	# 달아오르면 포구에 빛 알갱이가 모인다
	if h > 0.55 and k.lock <= 0.0:
		var ch: Dictionary = p.fx["fa01-charge"]
		D.fx_frame(c, ch, D.loop_frame(g, ch), p.x, p.y - 6.0, 1.0, Color(1, 1, 1, (h - 0.55) / 0.45))
