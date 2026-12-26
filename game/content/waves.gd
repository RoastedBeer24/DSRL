# 웨이브 배치: 한 무리가 누가(적 칸 a 약한 적·b 버티는 적·c 중간 적) 언제 어디에서 어떤 움직임(run/wavemove.gd)으로 나오나.
# 공용 배치(COMMON) 14가지와 구역 전용 배치(ZONE, 중간보스 앞·뒤 하나씩)가 있다. 한 구역에서 같은 배치는 되풀이하지 않는다.
# 한 무리의 체력 합은 첫 구역에서 50~150(평균 85쯤)에 맞춘다: a 8, b 50, c 18 안팎 (scripts/wave-sim.gd 의 hp 로 잰다). 수치는 모두 임시값.
# 무리 하나는 적 목록(Array)이다. 적: { t 나오는 시각(초), e 적 칸, x·y 처음 자리, m 움직임, v 움직임 변수,
#   hpk 체력 배율, lead 지킬 적의 번호(목록 순서), from 이 적의 자리에서 나옴(이미 쓰러졌으면 안 나온다), 
#   lane e 가 빈 줄: 적 없이 아래에서 위로 띠만 그 초 동안 보인다(추월하는 무리의 예고) }
extends RefCounted

const C = preload("res://game/core/cfg.gd")

const COMMON := ["col", "rain", "sweep", "dive2", "dive3", "float", "vee", "stair", "pincer", "cross", "arc", "zig", "escort", "over"]
const FIRST := "col"      # 구역의 첫 무리는 가장 쉬운 것으로
const ZONE := {           # 구역 id → [중간보스 앞, 뒤]
	"youkai": ["yk_chase", "yk_brolly"], "fantasy": ["fa_circle", "fa_summon"], "scifi": ["sf_patrol", "sf_mines"],
	"temple": ["te_school", "te_pillar"], "clockwork": ["cw_gears", "cw_convoy"], "underworld": ["uw_march", "uw_hide"],
	"desert": ["de_spiral", "de_pillars"], "dokkaebi": ["do_dance", "do_purse"], "aurora": ["au_herd", "au_swoop"],
	"dragon": ["dr_wall", "dr_block"], "library": ["li_fold", "li_candle"], "forest": ["fo_petal", "fo_charge"],
}

## 구역 하나에 쓸 무리 이름 목록. mid_after 번째까지가 중간보스 앞이다
static func pick(rng: RandomNumberGenerator, count: int, wid: String) -> Array:
	var pool: Array = COMMON.filter(func(x): return x != FIRST)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = pool[i]; pool[i] = pool[j]; pool[j] = t
	var out: Array = [FIRST]
	for i in count - 1: out.append(pool[i % pool.size()])
	var zs: Array = ZONE.get(wid, [])
	var half: int = C.PICK.mid_after
	if zs.size() == 2 and count > half:
		out[1 + rng.randi() % (half - 1)] = zs[0]
		out[half + rng.randi() % (count - half)] = zs[1]
	return out

static func _u(t: float, e: String, x: float, y: float, m: String, v: Dictionary, o := {}) -> Dictionary:
	var u := {"t": t, "e": e, "x": x, "y": y, "m": m, "v": v}
	u.merge(o)
	return u

## 위에서 자리를 잡고 버티다 빠진다
static func _post(t: float, e: String, tx: float, ty: float, o := {}, u := {}) -> Dictionary:
	var v := {"tx": tx, "ty": ty, "tin": 1.0, "stay": 5.5}
	v.merge(o, true)
	return _u(t, e, float(v.get("x0", tx)), float(v.get("y0", -16.0)), "post", v, u)

static func _fall(t: float, e: String, x: float, sp: float, o := {}, u := {}) -> Dictionary:
	var v := {"bx": x, "sp": sp}
	v.merge(o, true)
	return _u(t, e, x, -16.0, "fall", v, u)

## 무리 id 의 적 목록. zone 이 깊을수록 수가 는다
static func units(id: String, r: RandomNumberGenerator, zone: int) -> Array:
	var W := float(C.W)
	var cx := W / 2.0
	var s: float = 1.0 if r.randf() < 0.5 else -1.0   # 좌우 뒤집기
	var more := int(zone * 1.5)                        # 구역이 깊을수록 늘어나는 수: 0, 1, 3
	var o: Array = []
	match id:
		# ── 공용
		"col":        # 한 줄로 흔들리며
			var x := 36.0 + r.randf() * (W - 72.0)
			for i in 6 + more: o.append(_fall(i * 0.42, "a", x, 46.0 + r.randf() * 12.0, {"amp": 10.0, "w": 1.5, "ph": r.randf() * TAU}))
		"rain":       # 흩어져서
			for i in 8 + more: o.append(_fall(i * 0.3, "a", 20.0 + r.randf() * (W - 40.0), 46.0 + r.randf() * 12.0, {"amp": 10.0, "w": 1.5, "ph": r.randf() * TAU}))
		"sweep":      # 좌우에서 번갈아 가로지른다
			for i in 5 + more:
				var d := -1.0 if i % 2 else 1.0
				o.append(_u(i * 0.55, "c", -14.0 if d > 0.0 else W + 14.0, 50.0 + r.randf() * 100.0 + i * 5.0, "line", {"vx": d * 62.0, "vy": 0.0, "amp": 12.0, "w": 2.0}))
		"dive2", "dive3":   # 버티는 적이 자리를 잡는다
			var n: int = (2 if id == "dive2" else 3) + zone / 2
			for i in n: o.append(_post(i * 0.6, "b", 40.0 + i * (W - 80.0) / (n - 1), 56.0 + r.randf() * 90.0))
		"float":      # 중간 적이 넓게 벌려 내려온다
			var n2 := 4 + more
			for i in n2: o.append(_fall(i * 0.5, "c", 40.0 + i * (W - 80.0) / (n2 - 1), 34.0 + r.randf() * 12.0, {"amp": 10.0, "w": 1.5, "ph": r.randf() * TAU}))
		"vee":        # V자 편대: 대형을 지키며 천천히 휘어 내려온다
			for k in 2 + zone / 2:
				var x2 := 80.0 + r.randf() * (W - 160.0)
				var sg := s * (1.0 if k % 2 else -1.0)
				for i in 5:
					var j := i - 2
					o.append(_u(k * 2.4, "c" if j == 0 else "a", x2 + j * 20.0, -14.0 - absf(j) * 15.0, "fall", {"bx": x2 + j * 20.0, "sp": 50.0, "amp": 26.0 * sg, "w": 0.9}))
		"stair":      # 계단: 한쪽 끝에서 반대쪽 끝까지 차례로
			var n3 := 8 + more
			for i in n3: o.append(_fall(i * 0.26, "a", cx - s * (W / 2.0 - 26.0) + s * i * (W - 52.0) / (n3 - 1), 56.0))
		"pincer":     # 양옆 협공: 좌우에서 들어와 가운데 쪽에 멈춘다
			for i in 4 + mini(more, 2):
				var d2 := -1.0 if i % 2 else 1.0
				var row: int = i / 2
				o.append(_post(row * 0.7, "c", cx - d2 * (34.0 + row * 26.0), 74.0 + row * 34.0, {"x0": cx - d2 * (cx + 14.0), "y0": 60.0 + row * 34.0, "tin": 1.3, "stay": 5.0, "out": "side"}))
			for i in 2 + more: o.append(_fall(1.8 + i * 0.5, "a", cx + (i % 2 * 2 - 1) * 14.0, 50.0))
		"cross":      # 교차: 두 줄이 엇갈려 가로지른다
			for i in 5 + (more + 1) / 2:
				for d3 in [1.0, -1.0]:
					o.append(_u(i * 0.45, "a", cx - d3 * (cx + 14.0), 62.0 if d3 > 0.0 else 122.0, "line", {"vx": d3 * 66.0, "vy": 9.0 * d3, "amp": 6.0, "w": 2.4}))
		"arc":        # 포위: 위쪽에 반원으로 자리를 잡고 차례로 쏜다
			var n4 := 8 + more
			for i in n4:
				var a := PI * (0.06 + 0.88 * i / (n4 - 1))
				o.append(_post(i * 0.16, "a", cx - s * cos(a) * 112.0, 176.0 - sin(a) * 118.0, {"x0": cx - s * cos(a) * 160.0, "y0": -16.0, "tin": 0.9, "stay": 4.6}))
		"zig":        # 지그재그: 크게 꺾으며
			for i in 5 + more: o.append(_u(i * 0.5, "c", cx - s * 90.0, -16.0, "zig", {"x0": cx - s * 90.0, "x1": cx + s * 90.0, "sp": 32.0, "per": 3.2}))
		"escort":     # 호위대: 버티는 적 하나를 약한 적들이 돌며 지킨다
			o.append(_post(0.0, "b", cx + s * 30.0, 96.0, {"tin": 1.4, "stay": 6.5, "sx": 40.0, "sw": 0.7}))
			var n5 := 4 + more
			for i in n5: o.append(_u(0.0, "a", cx, -16.0, "guard", {"r": 27.0, "a": TAU * i / n5, "w": 1.8 * s}, {"lead": 0}))
		"over":       # 추월: 화면 아래에서 띠로 알린 뒤 가장자리를 스쳐 올라간다
			for i in 6 + more:
				var d4 := -s if i % 2 else s
				if i < 2: o.append(_u(i * 0.4, "", cx + d4 * (cx - 15.0), C.H, "", {}, {"lane": 1.4 + (5 + more) * 0.4}))   # 마지막 적이 올라올 때까지 길을 보여 준다
				o.append(_u(0.9 + i * 0.4, "a", cx + d4 * (cx - 15.0), C.H + 14.0, "line", {"vx": -d4 * 5.0, "vy": -92.0}))
			for i in 2: o.append(_post(0.6 + i * 0.6, "c", cx + (i * 2 - 1) * 46.0, 78.0, {"stay": 4.5}))
		# ── 구역 전용
		"yk_chase":   # 요괴의 산: 도깨비불 꼬리잡기 (앞 불의 길을 그대로 따라 굽이친다)
			for i in 9 + more: o.append(_fall(i * 0.24, "a", cx, 34.0, {"amp": 96.0 * s, "w": 1.35}))
		"yk_brolly":  # 우산 요괴 낙하 행렬: 두 줄로 살랑이며
			for i in 5 + more: o.append(_fall(i * 0.6, "c", cx + (i % 2 * 2 - 1) * 58.0, 30.0, {"amp": 26.0 * (i % 2 * 2 - 1), "w": 1.7}))
		"fa_circle":  # 마법 왕국: 마법진 (둥글게 늘어서 돌고, 가운데에 수정)
			o.append(_post(0.0, "c", cx, 108.0, {"tin": 1.0, "stay": 6.5}))
			var n6 := 8 + more
			for i in n6: o.append(_u(0.2, "a", cx, -16.0, "orbit", {"cx": cx, "cy": 108.0, "tin": 1.4, "a": TAU * i / n6, "w": 0.7 * s, "r0": 8.0, "r": 56.0, "stay": 6.0, "sp": -90.0}))
		"fa_summon":  # 책이 수정을 차례로 불러낸다 (책을 먼저 쓰러뜨리면 더 나오지 않는다)
			o.append(_post(0.0, "b", cx, 74.0, {"stay": 7.0}, {"hpk": 1.7}))   # 불러내는 동안은 버틴다
			for i in 4 + more: o.append(_u(1.0 + i * 0.6, "c", cx, 74.0, "post", {"tx": cx + s * (i % 2 * 2 - 1) * (42.0 + 24.0 * (i / 2)), "ty": 104.0 + (i / 2) * 22.0, "tin": 0.6, "stay": 5.0}, {"from": 0}))
		"sf_patrol":  # 폐허 도시: 드론 격자 순찰 (격자째 좌우로 훑는다)
			for i in 10 + more:
				o.append(_post(0.0, "a", cx - 64.0 + (i % 5) * 32.0, 64.0 + (i / 5) * 28.0, {"y0": -44.0 + (i / 5) * 28.0, "tin": 1.4, "stay": 6.4, "sx": 44.0 * s, "sw": 1.1}))
		"sf_mines":   # 지뢰밭과 포탑
			o.append(_post(0.0, "b", cx, 66.0, {"stay": 7.0}))
			for i in 5 + more: o.append(_fall(0.4 + i * 0.35, "c", 36.0 + fmod(i * 87.0, W - 72.0), 30.0))
		"te_school":  # 가라앉은 신전: 물고기 떼 (한 덩어리로 물결친다)
			for i in 11 + more:
				var y3 := 84.0 + sin(i * 2.4) * 30.0
				o.append(_u(0.12 * i, "a", cx - s * (cx + 14.0), y3, "line", {"vx": s * (52.0 + 3.0 * sin(i * 1.7)), "vy": 0.0, "amp": 22.0, "w": 1.6, "ph": -0.19 * i}))
		"te_pillar":  # 해파리 기둥: 한 줄로 늘어서 너울거린다
			for i in 3 + zone / 2: o.append(_post(i * 0.5, "b", cx, 52.0 + i * 46.0, {"tin": 1.2 + i * 0.3, "stay": 6.0, "sx": 62.0 * s, "sw": 1.0, "sph": -0.8 * i}, {"hpk": 0.7}))
		"cw_gears":   # 태엽 공중 도시: 맞물려 도는 두 톱니
			var n7 := 5 + (more + 1) / 2
			for k in 2:
				for i in n7: o.append(_u(0.0, "a", cx, -40.0, "orbit", {"cx": cx + (k * 2 - 1) * 39.0, "cy": 104.0, "tin": 1.5, "a": TAU * (i + 0.5 * k) / n7, "w": 1.15 * (k * 2 - 1) * s, "r0": 36.0, "r": 36.0, "stay": 6.5, "sp": -80.0}))
		"cw_convoy":  # 비행선과 호위 편대: 비행선이 가로지르고 둘레를 태엽 인형이 지킨다
			o.append(_u(0.0, "b", cx - s * (cx + 18.0), 72.0, "line", {"vx": s * 30.0, "vy": 0.0, "amp": 5.0, "w": 1.4}))
			for i in 3 + more: o.append(_u(0.0, "c", cx - s * (cx + 18.0), 72.0, "guard", {"ox": s * (-24.0 + 24.0 * (i % 3)), "oy": 28.0 + 18.0 * (i / 3)}, {"lead": 0}))
		"uw_march":   # 저승 등불 거리: 혼불 등불 행렬 (두 줄이 마주 지나간다)
			for i in 10 + more:
				var d5 := s if i % 2 else -s
				o.append(_u((i / 2) * 0.62, "a", cx - d5 * (cx + 14.0), 70.0 if d5 > 0.0 else 108.0, "line", {"vx": d5 * 40.0, "vy": 4.0, "amp": 5.0, "w": 3.2, "ph": i * 0.8}))
		"uw_hide":    # 망령 뒤에 숨은 오니: 망령이 쓰러지면 흩어져 내려온다
			o.append(_post(0.0, "b", cx - s * 40.0, 112.0, {"tin": 1.6, "stay": 6.5, "sx": 56.0 * s, "sw": 0.6}))
			for i in 2 + more: o.append(_u(0.3, "c", cx, -16.0, "guard", {"ox": (i - (1.0 + more) / 2.0) * 21.0, "oy": -27.0}, {"lead": 0}))
		"de_spiral":  # 태양의 사막: 딱정벌레 나선 (돌며 넓어지다 흩어진다)
			var n8 := 10 + more
			for i in n8: o.append(_u(i * 0.2, "a", cx, -16.0, "orbit", {"cx": cx, "cy": 112.0, "tin": 0.9, "a": -PI / 2.0, "w": 1.9 * s, "r0": 4.0, "r": 92.0, "rin": 5.5, "stay": 6.0, "sp": 60.0, "sq": 0.72}))
		"de_pillars": # 오벨리스크 네 기둥
			for i in 4: o.append(_post((i / 2) * 0.8, "b", cx + (i % 2 * 2 - 1) * (92.0 if i < 2 else 44.0), 62.0 if i < 2 else 112.0, {"stay": 6.0}, {"hpk": 0.5}))
			for i in more: o.append(_fall(1.6 + i * 0.5, "a", cx, 50.0))
		"do_dance":   # 달밤 장터: 탈춤 원무 (원이 커졌다 작아지며 내려온다)
			var n9 := 5 + more
			for i in n9: o.append(_u(0.0, "c", cx, -50.0, "orbit", {"cx": cx, "cy": 110.0, "tin": 1.8, "a": TAU * i / n9, "w": 0.95 * s, "r0": 46.0, "r": 46.0, "rp": 16.0, "rw": 2.2, "stay": 6.5, "sp": 48.0}))
		"do_purse":   # 도망치는 돈주머니: 잡으면 보상 (run.gd kill 의 prize)
			o.append(_post(0.0, "b", cx, 84.0, {"tin": 0.9, "stay": 7.5, "sx": 98.0 * s, "sw": 1.5, "sy": 14.0}, {"hpk": 1.2, "prize": true}))
			for i in 4 + more: o.append(_fall(0.8 + i * 0.6, "a", 36.0 + r.randf() * (W - 72.0), 48.0, {"amp": 12.0, "w": 1.5}))
		"au_herd":    # 빙하 성채: 늑대 몰이 (양옆에서 좁혀 오고 가운데로 얼음 정령)
			for i in 2: o.append(_post(0.0, "b", cx + (i * 2 - 1) * 100.0, 150.0, {"y0": -16.0, "tin": 1.6, "stay": 6.0, "sx": -(i * 2 - 1) * 26.0, "sw": 1.2}, {"hpk": 0.75}))
			for i in 4 + more: o.append(_fall(0.8 + i * 0.55, "a", cx + (i % 2 * 2 - 1) * 20.0, 52.0, {"amp": 14.0, "w": 2.0}))
		"au_swoop":   # 까마귀 급강하: 위에서 내리꽂았다가 솟구친다
			for i in 5 + more:
				var d6 := s if i % 2 else -s
				o.append(_u(i * 0.7, "c", cx - d6 * 110.0, -16.0, "swoop", {"x0": cx - d6 * 110.0, "x1": cx + d6 * 110.0, "depth": 205.0, "dur": 3.4}))
		"dr_wall":    # 용의 둥지: 도마뱀 화염 줄 (한 칸이 빈 가로줄이 차례로)
			for k in 2:
				var gap := r.randi() % 6
				for i in 6:
					if i == gap: continue
					o.append(_fall(k * 2.2, "a", 27.0 + i * 43.2, 44.0))
			o.append(_post(1.0, "c", cx, 64.0, {"stay": 5.0}))
			for i in more: o.append(_fall(4.0 + i * 0.4, "a", 36.0 + r.randf() * (W - 72.0), 50.0))
		"dr_block":   # 비늘 기사 방진: 발맞춰 한 걸음씩 내려온다
			for i in 5 + more: o.append(_u(0.0, "c", cx, -16.0, "march", {"bx": cx - 36.0 + (i % 3) * 36.0 + (18.0 if i / 3 % 2 else 0.0), "y0": -16.0 - (i / 3) * 30.0, "step": 30.0, "gap": 0.95}))
		"li_fold":    # 별의 도서관: 책장 넘기듯 접히는 두 줄
			for i in 10 + (more + 1) / 2 * 2:
				var d7 := i % 2 * 2 - 1
				o.append(_u(0.0, "a", cx, -20.0, "fold", {"cx": cx, "cy": 74.0, "tin": 1.4, "d": 20.0 * (i / 2 + 1), "sd": d7, "w": 1.3, "stay": 6.8}))
		"li_candle":  # 촛불 골렘과 잉크 요정: 요정이 불빛 둘레를 돈다
			o.append(_post(0.0, "b", cx, 100.0, {"tin": 1.4, "stay": 6.5}))
			var n10 := 3 + more
			for i in n10: o.append(_u(0.0, "c", cx, -16.0, "guard", {"r": 46.0, "a": TAU * i / n10, "w": 1.1 * s}, {"lead": 0}))
		"fo_petal":   # 세계수의 숲: 꽃잎 모양으로 펼쳐졌다 오므라든다
			var n11 := 9 + more
			for i in n11: o.append(_u(0.0, "a", cx, -16.0, "orbit", {"cx": cx, "cy": 112.0, "tin": 1.2, "a": TAU * i / n11, "w": 0.5 * s, "r0": 6.0, "r": 46.0, "rp": 24.0, "rw": 1.6, "rk": 3.0, "stay": 6.5, "sp": -90.0}))
		"fo_charge":  # 기사 돌격: 위에 늘어섰다가 하나씩 내려꽂힌다 (띠로 먼저 알린다)
			var n12 := 5 + more
			for i in n12: o.append(_u(i * 0.12, "c", 34.0 + i * (W - 68.0) / (n12 - 1), -16.0, "charge", {"tx": 34.0 + i * (W - 68.0) / (n12 - 1), "ty": 58.0, "wait": 1.3 + float((i * 2) % n12) * 0.6}))
	for i in o.size(): o[i].i = i   # lead·from 은 이 번호를 가리킨다
	o.sort_custom(func(a, b): return a.t < b.t if a.t != b.t else a.i < b.i)
	return o
