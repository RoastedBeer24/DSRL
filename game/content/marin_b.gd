# 마린의 두 번째 전투 방식 '외줄 작살'. 첫 번째(marin.gd)에서 산탄 작살을 빼고, 밧줄 달린 작살을 적에게 박는다. 수치는 모두 임시다.
# 멀어질수록 줄이 팽팽해지고(긴장 0~1), 대시하면 당겨진 만큼 크게 잡아챈다. 다 팽팽해진 채 오래 두면 줄이 끊어져 헛일이 된다.
# 코옵: 박힘·잡아챔·끊어짐은 그 기체를 가진 쪽(p.local)이 정해 kit_tell 로 알리고, 피해는 g.hurt 가 호스트에서만 준다.
extends "res://game/content/marin.gd"

const LANCE_DMG_B := 10.4      # 꿰뚫는 작살: 줄 몫만큼 첫 번째 방식(13)보다 약하다
# 줄 작살: 나는 빠르기 sp, 찾는 거리 range, 던지고 다시 던지기까지 wait 초(끊어졌으면 snap_wait)
# 긴장: 거리 near 이하면 slack/초로 풀리고, far 이상이면 1/fill 초로 찬다(그 사이는 고르게). 다 찬 뒤 grace 초를 넘기면 끊어진다
const ROPE := {"sp": 560.0, "range": 430.0, "wait": 0.45, "snap_wait": 1.8, "near": 80.0, "far": 190.0, "slack": 0.3, "fill": 2.0, "grace": 1.3}
# 줄에 닿은 적: 초당 cut × (0.5 + 긴장), 판정 폭 w
const CUT := {"dps": 9.0, "w": 5.0}
# 잡아채기: 긴장 min 부터. 피해 dmg × 긴장², 보통 적은 stun 초 묶인다. 줄에서 clear 안의 탄을 지운다
const YANK := {"min": 0.3, "dmg": 78.0, "stun": 0.6, "clear": 7.0}
const SWEEP := {"k": 2.2, "grace": 0.8, "clear_every": 0.22}     # 벼린 밧줄
const CHAIN := {"range": 170.0, "keep": 0.15}                     # 연쇄 잡아채기
const ANCHOR := {"fill": 1.7, "k": 1.9, "r": 42.0, "splash": 0.5}   # 닻 작살
const FLASH := 0.26                                              # 잡아챈 줄과 되돌아오는 작살이 보이는 초
const TIDE := 2.0                                                # 만조: 줄이 팽팽해지는 빠르기

var form := 2

func _init() -> void:
	form_name = "외줄 작살"
	info = info.duplicate(true)
	info.trait = "밧줄 작살을 적에게 박고 멀리서 버틴다. 줄이 가장 팽팽할 때 대시로 잡아채면 크게 다치고, 욕심을 내면 줄이 끊어진다."
	info.skills[1] = ["보조", "외줄 작살. 적에게 박혀 줄로 이어진다. 멀어질수록 줄이 팽팽해지고, 줄에 닿은 적은 베인다. 다 팽팽해진 채 오래 두면 끊어진다."]
	info.skills[3] = ["대시", "파도를 타고 돌진한다. 줄이 이어져 있으면 당겨진 만큼 세게 잡아채고, 그 순간 줄에 닿은 탄을 지운다. 대시 중에는 무적이다."]

func upgrades() -> Array:
	var out: Array = []
	for u in super.upgrades():
		match u.id:
			"whaler":
				out.append({"id": "ropesweep", "form": true, "branch": "보조", "cat": "atk", "name": "벼린 밧줄", "max": 2,
					"desc": func(lv): return "줄에 닿은 적의 피해 %.1f배. 줄이 끊어지기까지 %.1f초 더 버틴다." % [SWEEP.k, SWEEP.grace] + (" 팽팽한 줄에 닿은 탄이 하나씩 잘려 사라진다." if lv >= 2 else "")})
			"ripple":
				out.append({"id": "ropechain", "form": true, "branch": "보조 · 변형", "cat": "atk", "name": "연쇄 잡아채기", "max": 1, "excl": ["ropeanchor"],
					"desc": func(_lv): return "잡아챈 작살이 돌아오지 않고 가까운 다른 적에게 옮겨 박힌다. 다른 적이 없으면 그대로 박혀 있다. 둘 다 조금 팽팽한 채로 이어진다."})
			"barb":
				out.append({"id": "ropeanchor", "form": true, "branch": "보조 · 변형", "cat": "atk", "name": "닻 작살", "max": 1, "excl": ["ropechain"],
					"desc": func(_lv): return "줄이 %.1f배 느리게 팽팽해지는 대신 끊어지지 않는다. 잡아채는 피해 %.1f배, 둘레 적도 함께 다친다." % [ANCHOR.fill, ANCHOR.k]})
			"springtide":
				var v: Dictionary = u.duplicate()
				v.form = true
				v.desc = func(lv): return "버스트 뒤 6초 동안 줄이 두 배 빨리 팽팽해지고, 거리와 상관없이 풀리지 않는다." + (" 그동안 꿰뚫는 작살이 두 갈래." if lv >= 2 else "")
				out.append(v)
			_: out.append(u)
	return out

func init(g, p) -> void:
	super.init(g, p)
	for id in ["whaler", "ripple", "barb"]: p.up[id] = 0   # 첫 번째 방식의 산탄 카드. 함께 쓰는 코드가 읽는다
	# st: "" 없음, "fly" 날아가는 중, "on" 박힘. ten 긴장, over 다 찬 뒤 지난 초, flash 잡아챈 줄이 번쩍이는 초
	p.kit.rope = {"st": "", "id": -1, "x": 0.0, "y": 0.0, "ang": UP, "t": 0.0, "ten": 0.0, "over": 0.0, "cd": 0.6, "cut": 0.0, "flash": 0.0, "fk": 0.0, "fa": Vector2.ZERO, "fb": Vector2.ZERO}

func _lance_dmg() -> float:
	return LANCE_DMG_B

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.spring = max(0.0, k.spring - dt)
	_update_extras(g, p, dt)
	_lance(g, p, dt)
	_foam(g, p, dt)
	_waves(g, p, dt)
	_rope(g, p, dt)

func _hand(p) -> Vector2:
	return Vector2(p.x + 5.0, p.y - 12.0)

func _target(g, p):
	var e = g._foe_by_id.get(p.kit.rope.id)
	return null if e == null or e.dead else e

func _grace(p) -> float:
	return ROPE.grace + (SWEEP.grace if p.up.ropesweep > 0 else 0.0)

func _rope(g, p, dt: float) -> void:
	var r: Dictionary = p.kit.rope
	r.flash = maxf(0.0, r.flash - dt)
	match r.st:
		"":
			r.cd -= dt
			if r.cd > 0.0 or not p.firing: return
			if g.nearest(p.x, p.y - 30.0, ROPE.range) == null: return
			var h := _hand(p)
			r.merge({"st": "fly", "x": h.x, "y": h.y, "ang": UP, "t": 0.0}, true)
		"fly":
			r.t += dt
			var e = g.nearest(r.x, r.y, ROPE.range)
			var at := Vector2(r.x, r.y)
			if e != null:
				var to: Vector2 = Vector2(e.x, e.y) - at
				r.ang = to.angle()
				# 박히는 것은 그 기체를 가진 쪽에서만 정한다
				if p.local and to.length() < e.r + ROPE.sp * dt:
					_stick(g, p, e.id, 0.0)
					g.kit_tell(p, ["h", e.id, 0.0])
					return
			at += Vector2.from_angle(r.ang) * ROPE.sp * dt
			r.x = at.x
			r.y = at.y
			if r.t > 1.2 or at.y < -20.0: _drop(p, ROPE.wait)
		"on":
			var e = _target(g, p)
			if e == null:
				_drop(p, ROPE.wait)
				return
			_pull(g, p, e, dt)

func _pull(g, p, e, dt: float) -> void:
	var r: Dictionary = p.kit.rope
	r.x = e.x
	r.y = e.y
	var a := _hand(p)
	var b := Vector2(e.x, e.y)
	# 줄에 닿은 적을 벤다 (박힌 적도 닿아 있다)
	var dps: float = CUT.dps * (0.5 + r.ten) * (SWEEP.k if p.up.ropesweep > 0 else 1.0)
	for f in g.foes:
		if not f.dead and Geometry2D.get_closest_point_to_segment(Vector2(f.x, f.y), a, b).distance_to(Vector2(f.x, f.y)) < CUT.w + f.r: g.hurt(f, dps * dt, p.idx, "sub")
	if not p.firing: return
	# 긴장: 멀수록 빨리 찬다
	var was: float = r.ten
	var tide: bool = p.kit.spring > 0.0
	var fk: float = clampf((a.distance_to(b) - ROPE.near) / (ROPE.far - ROPE.near), 0.0, 1.0)
	var sp: float = 1.0 / (ROPE.fill * (ANCHOR.fill if p.up.ropeanchor > 0 else 1.0))
	if tide: r.ten += dt * sp * TIDE
	elif fk <= 0.0: r.ten -= dt * ROPE.slack
	else: r.ten += dt * sp * fk
	r.ten = clampf(r.ten, 0.0, 1.0)
	if r.ten >= 1.0:
		if was < 1.0 and p.local: g.sfx("ready", 0.1, 0.6)
		r.over += dt
	else: r.over = 0.0
	# 벼린 밧줄 2단계: 팽팽한 줄이 탄을 하나씩 자른다
	r.cut -= dt
	if p.up.ropesweep >= 2 and r.ten >= 0.6 and r.cut <= 0.0 and _cut_bullets(g, a, b, 3.0, 1) > 0: r.cut = SWEEP.clear_every
	if p.local and p.up.ropeanchor <= 0 and r.over > _grace(p):
		_snap(g, p)
		g.kit_tell(p, ["s"])

## 줄(a-b)에서 w 안에 든 탄을 많아야 n 개 지운다. 지운 수를 돌려준다
func _cut_bullets(g, a: Vector2, b: Vector2, w: float, n: int) -> int:
	var c := 0
	for bl in g.bul:
		if bl.dead: continue
		var at := Vector2(bl.x, bl.y)
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) >= w + bl.b.r: continue
		g.block_bullet(bl)
		c += 1
		if c >= n: break
	return c

func _stick(g, p, id: int, ten: float) -> void:
	var r: Dictionary = p.kit.rope
	r.merge({"st": "on", "id": id, "ten": ten, "over": 0.0, "cut": 0.0}, true)
	var e = _target(g, p)
	if e != null:
		r.x = e.x
		r.y = e.y
		g.add_fx("hit", e.x, e.y, p.fx)

func _drop(p, wait: float) -> void:
	p.kit.rope.merge({"st": "", "id": -1, "ten": 0.0, "over": 0.0, "cd": wait}, true)

func _snap(g, p) -> void:
	var r: Dictionary = p.kit.rope
	var m: Vector2 = _hand(p).lerp(Vector2(r.x, r.y), 0.5)
	g.add_fx("hit", m.x, m.y, p.fx)
	if p.local: g.sfx("ouro-snap", 0.1, 0.5)
	_drop(p, ROPE.snap_wait)

## 잡아채기: ten 만큼 당겨진 줄을 놓는다
func _yank(g, p, id: int, ten: float) -> void:
	var r: Dictionary = p.kit.rope
	r.id = id
	var e = _target(g, p)
	if e == null:
		_drop(p, ROPE.wait)
		return
	var a := _hand(p)
	var b := Vector2(e.x, e.y)
	r.merge({"flash": FLASH, "fa": a, "fb": b, "fk": ten}, true)
	_cut_bullets(g, a, b, YANK.clear, 999)
	var dmg: float = YANK.dmg * ten * ten * (ANCHOR.k if p.up.ropeanchor > 0 else 1.0)
	g.hurt(e, dmg, p.idx, "sub")
	g.stun(e, YANK.stun)
	for i in 1 + roundi(ten * 3.0): g.add_fx("hit", b.x + g.vrng.randf_range(-9.0, 9.0), b.y + g.vrng.randf_range(-9.0, 9.0), p.fx)
	if ten >= 1.0: g.shake = maxf(g.shake, 0.12)
	if p.local: g.sfx("ouro-snap" if ten < 1.0 else "clear", 0.05, 0.7)
	if p.up.ropeanchor > 0:
		for f in g.foes:
			if not f.dead and f != e and Vector2(f.x, f.y).distance_to(b) < ANCHOR.r + f.r: g.hurt(f, dmg * ANCHOR.splash, p.idx, "sub")
	if p.up.ropechain > 0:
		var nx = null
		var bd: float = CHAIN.range
		for f in g.foes:
			if f.dead or f == e or f.nohome: continue
			var d: float = Vector2(f.x, f.y).distance_to(b)
			if d < bd:
				bd = d
				nx = f
		_stick(g, p, nx.id if nx != null else e.id, CHAIN.keep)
		return
	_drop(p, ROPE.wait)

func on_dash(g, p) -> void:
	super.on_dash(g, p)
	var r: Dictionary = p.kit.rope
	if not p.local or r.st != "on" or r.ten < YANK.min: return
	var id: int = r.id
	var ten: float = r.ten
	_yank(g, p, id, ten)
	g.kit_tell(p, ["y", id, ten])

## 상대 화면에서 온 소식: h 박힘, y 잡아챔, s 끊어짐
func on_kit(g, p, data) -> void:
	match data[0]:
		"h": _stick(g, p, int(data[1]), float(data[2]))
		"y": _yank(g, p, int(data[1]), clampf(float(data[2]), 0.0, 1.0))
		"s": _snap(g, p)

func draw_under(c: CanvasItem, g, p) -> void:
	super.draw_under(c, g, p)
	var r: Dictionary = p.kit.rope
	var hp: Dictionary = p.fx["marin-harpoon"]
	if r.flash > 0.0:
		# 잡아챔: 번쩍이는 줄, 박혔던 자리에서 터지는 물보라, 손으로 되돌아오는 작살
		var u: float = 1.0 - r.flash / FLASH
		var hand := _hand(p)
		var back: Vector2 = r.fb.lerp(hand, 1.0 - (1.0 - u) * (1.0 - u))
		D.streak(c, r.fb.lerp(hand, u * 0.5), back, Color("7fe8ff"), 1.0 - u * 0.5, 2.0 + 3.0 * r.fk)
		D.ring(c, r.fb, 6.0 + (12.0 + 16.0 * r.fk) * u, Color("8ff0ff"), (1.0 - u) * 0.9, 0.0, TAU, 2.0)
		for i in 5 + int(r.fk * 6.0):
			var sa: float = i * 2.4
			var sp: Vector2 = r.fb + Vector2.from_angle(sa) * (8.0 + (14.0 + 5.0 * (i % 3)) * u) + Vector2(0, 14.0 * u * u)
			D.dot(c, Rect2(sp.round(), Vector2(2, 2) if i % 2 == 0 else Vector2.ONE), Color(0.75, 0.97, 1.0, 1.0 - u))
		D.fx_rot(c, hp, D.loop_frame(g, hp), (r.fb - hand).angle(), back.x, back.y, Color.WHITE, 1.6)
	if r.st == "": return
	var a := _hand(p)
	var b := Vector2(r.x, r.y)
	# 끊어지기 직전에는 붉게 깜박인다
	var warn: bool = r.over > 0.0 and p.up.ropeanchor <= 0 and fmod(r.over, 0.2) < 0.1
	var col: Color = Color("ff7a50") if warn else Color("8a9c94").lerp(Color("d8fbff"), r.ten)
	# 느슨하면 아래로 처지고, 팽팽할수록 곧아지며 떤다
	var sag: float = (1.0 - r.ten) * minf(34.0, a.distance_to(b) * 0.22)
	var side: Vector2 = (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	var n: int = maxi(8, int(a.distance_to(b) / 5.0))
	for i in n + 1:
		var u: float = float(i) / n
		var q: Vector2 = a.lerp(b, u)
		q.y += sag * 4.0 * u * (1.0 - u)
		q += side * sin(u * TAU * 1.5 + g.time * 40.0) * r.ten * 0.8 * sin(u * PI)
		pts.append(q)
	# 꼬인 밧줄: 어두운 테 위에 밝은 마디와 어두운 마디를 번갈아 놓는다
	c.draw_polyline(pts, D.tc(Color(0.04, 0.1, 0.17, 0.9)), 4.0)
	var dk: Color = col.darkened(0.45)
	for i in n: c.draw_line(pts[i], pts[i + 1], col if i % 2 == 0 else dk, 2.0)
	if r.ten >= 0.6: D.halo(g, a, (b - a).angle(), a.distance_to(b), 7.0, Color("ff7a50") if warn else Color("4fd0e8"), (r.ten - 0.5) * 0.9)
	D.fx_rot(c, hp, D.loop_frame(g, hp), r.ang if r.st == "fly" else (b - a).angle(), b.x, b.y, Color.WHITE, 1.6)
	# 발밑의 긴장 막대
	if r.st == "on":
		var x: float = roundf(p.x)
		var y: float = roundf(p.y) + 22.0
		c.draw_rect(Rect2(x - 9, y - 1, 18, 4), D.tc(Color(0.04, 0.08, 0.14, 0.85)))
		D.dot(c, Rect2(x - 8, y, roundf(16.0 * r.ten), 2), Color("ff7a50") if warn else Color("ffffff") if r.ten >= 1.0 else Color("4fd0e8"), 0.25)
