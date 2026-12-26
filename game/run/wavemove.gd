# 웨이브 적의 움직임 (호스트만 계산한다. 게스트는 위치를 받는다). 적의 e.v.wv 에 배치(content/waves.gd)가 적어 둔 변수가 있다.
# 자리는 '이 적이 산 시간' q 의 함수로 정한다: 묶이거나 느려진 적은 q 가 천천히 흐른다. 참을 돌려주면 화면을 떠난 것이다.
#   fall   내려오며 좌우로 흔들린다 {bx, sp, amp, w, ph}
#   post   (tx, ty)에 tin 초 만에 자리를 잡고 stay 초 버티다 빠진다 {sx·sw·sph 좌우로 오가기, sy 위아래, out up·side}
#   line   곧게 가로지른다 {vx, vy, amp, w, ph 물결}
#   zig    x0 과 x1 사이를 꺾으며 내려온다 {sp, per}
#   orbit  중심 (cx, cy) 둘레를 돈다 {tin, a, w, r0→r(rin 초), rp·rw·rk 출렁임, sq 납작함, stay, sp 떠나는 빠르기(+아래, -위)}
#   guard  지키는 적(l) 곁을 따라다닌다 {r·a·w 돌기 또는 ox·oy 자리}. 그 적이 쓰러지면 흩어져 내려온다
#   swoop  내리꽂았다가 솟구친다 {x0, x1, depth, dur}
#   march  gap 초마다 step 만큼 한 걸음 {bx, y0}
#   fold   가운데를 축으로 두 줄이 접혔다 펴진다 {cx, cy, d, sd, w, stay}
#   charge 자리에 섰다가 wait 초 뒤 띠로 알리고 내려꽂힌다 {tx, ty}
extends RefCounted

static func _in(q: float, t: float) -> float:
	return 1.0 - pow(1.0 - clampf(q / maxf(t, 0.01), 0.0, 1.0), 3.0)

static func step(g, e) -> bool:
	var v: Dictionary = e.v.wv
	v.q = v.get("q", 0.0) + g.dt
	var q: float = v.q
	var W: float = g.W
	var H: float = g.H
	match v.m:
		"fall":
			e.y = v.get("y0", -16.0) + v.sp * q
			e.x = clampf(v.bx + v.get("amp", 0.0) * (sin(v.get("w", 1.0) * q + v.get("ph", 0.0))), 8.0, W - 8.0)
			return e.y > H + 24.0
		"post":
			var tin: float = v.tin
			var k := _in(q, tin)
			var sway: float = v.get("sx", 0.0) * sin(maxf(0.0, q - tin) * v.get("sw", 1.0) + v.get("sph", 0.0) * smoothstep(tin, tin + 1.0, q))
			e.x = lerpf(v.x0, v.tx, k) + sway
			e.y = lerpf(v.y0, v.ty, k) + sin(maxf(0.0, q - tin) * 2.0) * v.get("sy", 3.0)
			var l: float = q - tin - v.stay
			if l > 0.0:
				if v.get("out", "up") == "side": e.x += (1.0 if v.tx > W / 2.0 else -1.0) * l * l * 70.0
				else: e.y -= l * l * 55.0
			return l > 0.0 and (e.y < -24.0 or e.x < -24.0 or e.x > W + 24.0)
		"line":
			e.x = v.x0 + v.vx * q
			e.y = v.y0 + v.vy * q + v.get("amp", 0.0) * sin(v.get("w", 1.0) * q + v.get("ph", 0.0))
			return q > 1.0 and (e.x < -26.0 or e.x > W + 26.0 or e.y < -26.0 or e.y > H + 26.0)
		"zig":
			var u: float = fposmod(q / v.per, 2.0)
			e.x = lerpf(v.x0, v.x1, u if u < 1.0 else 2.0 - u)
			e.y = -16.0 + v.sp * q
			return e.y > H + 24.0
		"orbit":
			var a: float = v.a + v.w * q
			var r: float = lerpf(v.r0, v.r, smoothstep(0.0, 1.0, clampf(q / v.get("rin", v.tin + 0.6), 0.0, 1.0)))
			r += v.get("rp", 0.0) * sin(v.get("rw", 1.0) * q + v.get("rk", 0.0) * v.a)
			var cy: float = lerpf(-60.0, v.cy, _in(q, v.tin))
			var l2: float = q - v.tin - v.stay
			if l2 > 0.0: cy += v.sp * l2 * (0.4 + minf(l2, 1.0) * 0.6)
			e.x = clampf(v.cx + cos(a) * r, 6.0, W - 6.0)
			e.y = cy + sin(a) * r * v.get("sq", 1.0)
			return l2 > 0.0 and ((v.sp < 0.0 and e.y < -26.0) or e.y > H + 24.0)
		"guard":
			var ld = g.foe_by(v.get("l", 0))
			if ld == null or v.has("free"):
				# 지키던 적이 쓰러졌다: 바깥으로 흩어지며 내려온다
				if not v.has("free"):
					v.free = q
					v.fx = e.x; v.fy = e.y
					v.dx = signf(e.x - v.get("lx", e.x - 0.01)) * 16.0
				var f: float = q - v.free
				e.x = clampf(v.fx + v.dx * minf(f, 2.0), 8.0, W - 8.0)
				e.y = v.fy + 14.0 * f * f if f < 2.0 else v.fy + 56.0 + 56.0 * (f - 2.0)
				return e.y > H + 24.0
			v.lx = ld.x
			if v.has("r"):
				var ga: float = v.a + v.w * q
				e.x = ld.x + cos(ga) * v.r
				e.y = ld.y + sin(ga) * v.r
			else:
				e.x = ld.x + v.ox
				e.y = ld.y + v.oy
			return q > 2.0 and (e.y < -60.0 or e.x < -60.0 or e.x > W + 60.0)
		"swoop":
			var k2: float = q / v.dur
			e.x = lerpf(v.x0, v.x1, smoothstep(0.0, 1.0, k2))
			e.y = -16.0 + v.depth * sin(PI * minf(k2, 1.0))
			return k2 >= 1.0
		"march":
			var n: float = floorf(q / v.gap)
			e.x = v.bx
			e.y = v.y0 + v.step * (n + smoothstep(0.0, 0.3, q - n * v.gap))
			return e.y > H + 24.0
		"fold":
			var hy: float = lerpf(-30.0, v.cy, _in(q, v.tin))
			var fa: float = 0.62 + 0.62 * sin(v.w * maxf(0.0, q - v.tin * 0.6) - PI / 2.0)   # 0 펴짐 ~ 1.24 접힘
			var l3: float = q - v.tin - v.stay
			if l3 > 0.0: hy -= l3 * l3 * 55.0
			e.x = v.cx + v.sd * cos(fa) * v.d
			e.y = hy + sin(fa) * v.d
			return l3 > 0.0 and e.y < -24.0
		"charge":
			var c: float = q - v.wait
			var y2: float = lerpf(-16.0, v.ty, _in(q, 1.0))
			e.x = v.tx
			if c > -0.8 and not v.has("told"):
				v.told = true
				g.beam(e.x, e.y + 8.0, PI / 2.0, {"warn": 0.8, "life": 0.0, "width": e.r * 2.0, "color": "ff9a5a", "noflash": true})
			if c > -0.8 and c < 0.0: e.x += sin(q * 46.0) * 1.2   # 떨며 힘을 모은다
			e.y = y2 if c < 0.0 else y2 + 130.0 * c * c + 60.0 * c
			return e.y > H + 24.0
	return true
