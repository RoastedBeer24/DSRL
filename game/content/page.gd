# 페이지 — 책벌레 요정. 별의 도서관 서가 사이에 사는 수줍은 요정 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 깃펜이 적을 따라간다. 쓰는 동안 앞에 '글자 덫'을 하나씩 써 두는데, 덫은 천천히 떠올라 닿는 적에게 터진다.
# 저속 중에 쓴 덫은 그 자리에 머물며 두 배로 오래 남는다. 순간이동하면 써 둔 덫이 책갈피처럼 도착한 자리 앞으로 따라와 떠오른다.
# 이펙트: fx/dsrl/page-quill.js, page-glyph.js, page-blink.js (pixelfx → assets/fx/). 책 폭풍의 종이는 코드로 그린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const INK := Color("a08aff")
const PAPER := Color("f4e8c8")

var id := "page"
var name := "페이지"
var title := "책벌레 요정"
var asset := "page"
var color := Color("e8c890")
var unlock := true          # 차원석으로 해금
# 깃펜 한 자루의 피해 (한 번에 2·3·4자루일 때). 글자 덫: 쓰는 간격, 터질 때 피해, 남는 시간 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const QUILL := [4.4, 3.5, 3.0]
const QUILL_GAP := 0.135
const GLYPH_GAP := 0.7
const GLYPH_DMG := 11.0
const GLYPH_LIFE := 3.2
# 책갈피: 따라오는 덫 수, 날아오는 시간, 도착한 자리 앞의 거리와 덫 사이 간격, 따라온 뒤 떠오르는 빠르기. still 은 저속 중에 쓴 덫이 남는 시간 배율 (임시값)
const MARK := {"n": 5, "t": 0.22, "ahead": 30.0, "gap": 13.0, "vy": -70.0, "still": 2.0}
# 강화 수치 (임시값)
const PLANE := {"gap": 0.2, "dmg": 13.0, "sp": 260.0, "turn": 2.2, "life": 2.4, "pen": 2, "reskip": 0.5}
const INKL := {"k": 0.9, "t": 0.6, "every": 0.04, "dps": 20.0, "w": 4.0}
const SENT := {"n": 16, "dmg": 20.0, "r": 20.0, "carry": 2, "carry_r": 120.0}
const OVER := {"r": 12.0, "max": 3, "k": 0.8, "small": 0.5}
const QUEST := {"k": 0.4, "t": 1.5, "boss_slow": 0.3, "vuln": 0.25, "again": 1.0}
const HEAD := {"gap": 2.0, "r": 34.0, "dmg": 32.0, "small": 8.0, "small_t": 2.0, "d": 20.0}
const TURN := {"t": 3.0, "every": 0.5, "sweep": 0.3, "R": 200.0, "dmg": 45.0}
const CONST := {"n": 8, "t": 2.5, "dps": 240.0, "min": 60.0, "w": 4.0, "quills": 3, "ring": 60.0}
const EPI := {"per": 6, "max": 24}
const HOP := {"dist": 87.0, "cone": 0.52, "k": 1.5, "cd": 0.7}
const SPARK := {"r": 30.0, "max": 10, "dmg": 35.0}
# 진화 '퇴고' (문장 완성 + 덧쓰기): 덫이 터지면 맞은 적마다 글자가 쌓이고, 완성된 문장 자리에 덫이 하나 새로 써진다 (임시값)
const EVO := {"letters": 2, "layer": 1}
# 상점 카드 (deck.gd). '낱장 날리기': 대시하면 덫 n 개까지 그 자리에서 sp 로 적에게 날아간다(피해 k 배). '묵힌 글자': 머무는 덫이 1초마다 +per, 최대 +max (임시값)
const FLING := {"n": 6, "k": 0.9, "sp": 250.0, "turn": 6.0, "life": 3.0, "step": 0.05}
const AGED := {"per": [0.4, 0.6], "max": [1.2, 1.8]}
# 대시: 반짝이는 빛과 함께 순간이동. 출발점과 도착점에 반짝임 (page-blink)
var dash := {"kind": "teleport"}
var stats := {"speed": 150.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"끝, 끝났어요…? 이 이야기, 꼭 적어 둘게요.\"", "lose": "\"죄, 죄송해요… 다음 장에서는 더 잘할게요…\""}
var info := {
	"world": "별의 도서관 하늘",
	"intro": "별의 도서관 서가 사이에서 사는 책벌레 요정. 수줍음이 많아 말끝을 흐리지만 책 이야기만 나오면 또렷해진다. 균열의 틈으로 빠져나간 책들을 되찾으러, 커다란 가방을 메고 나섰다.",
	"trait": "멀리서 글자 덫을 써 두었다가, 순간이동으로 뛰어들며 한꺼번에 터뜨린다. 저속으로 쓴 덫이 오래 남는다.",
	"skills": [
		["기본 공격", "깃펜. 쉬지 않고 날아가 가까운 적을 따라간다."],
		["보조", "글자 덫. 앞에 글자를 써 두면 천천히 떠오르다 닿은 적에게 터진다. 저속 중에 쓴 글자는 그 자리에 머물며 두 배로 오래 남는다."],
		["버스트", "책 폭풍. 책장이 페이지를 감싸고 휘몰아쳐 둘레의 탄을 지우고 적을 벤다. 끝나면 깃펜이 사방으로 흩어진다."],
		["대시", "별빛 순간이동. 반짝이는 빛과 함께 그 자리에서 사라져 조금 떨어진 곳에 나타난다. 써 둔 덫이 %d개까지 도착한 자리 앞으로 따라와 떠오른다. 사라진 동안 무적이다." % MARK.n],
	],
}

func upgrades() -> Array:
	return [
		{"id": "plane", "branch": "기본 · 변형", "cat": "atk", "name": "종이비행기", "max": 1, "excl": ["inkline"],
			"desc": func(_lv): return "깃펜 대신 0.2초마다 종이비행기(%.1f). 적 둘을 꿰뚫고 크게 돌아 다시 노린다." % PLANE.dmg},
		{"id": "inkline", "branch": "기본 · 변형", "cat": "atk", "name": "번지는 획", "max": 1, "excl": ["plane"],
			"desc": func(_lv): return "깃펜이 날아간 길에 잉크 획이 0.6초 남아 닿은 적을 태운다. 깃펜 피해는 조금 준다."},
		{"id": "sentence", "branch": "기본", "cat": "atk", "name": "문장 완성", "max": 2,
			"desc": func(lv): return "깃펜이 맞을 때마다 글자 하나. 16글자면 문장이 완성되어 터진다(%d)." % SENT.dmg + (" 마지막 두 글자가 옆 적에게 옮겨 적힌다." if lv >= 2 else "")},
		{"id": "overwrite", "branch": "보조", "cat": "atk", "name": "덧쓰기", "max": 2,
			"desc": func(lv): return "덫을 겹쳐 쓰면 하나로 합쳐져 겹마다 피해 +80%(3겹까지)." + (" 3겹 덫이 터지면 작은 덫 셋을 남긴다." if lv >= 2 else "")},
		{"id": "question", "branch": "보조 · 변형", "cat": "util", "name": "물음표", "max": 1, "excl": ["headword"],
			"desc": func(_lv): return "덫 피해가 줄고, 닿은 적이 1.5초 갸웃하며 멈춘다(보스는 느려짐). 갸웃한 적은 받는 피해 +25%."},
		{"id": "headword", "branch": "보조 · 변형", "cat": "atk", "name": "표제어", "max": 1, "excl": ["question"],
			"desc": func(_lv): return "2초마다 큰 표제 글자(%d, 넓게 터짐). 터지면 머무는 작은 덫 셋으로 갈라진다." % HEAD.dmg},
		{"id": "turnpage", "branch": "버스트 · 변형", "cat": "atk", "name": "책장 넘기기", "max": 1, "excl": ["constellation"],
			"desc": func(_lv): return "책 폭풍 대신 3초 동안 0.5초마다 큰 책장이 위쪽 반원을 쓸며 탄을 지우고 적에게 %d." % TURN.dmg},
		{"id": "constellation", "branch": "버스트 · 변형", "cat": "atk", "name": "별자리 색인", "max": 1, "excl": ["turnpage"],
			"desc": func(_lv): return "책 폭풍 대신 센 적 8을 별빛으로 이어 2.5초 동안 나눠 태운다. 선에 닿는 탄은 지운다."},
		{"id": "epilogue", "branch": "버스트", "cat": "atk", "name": "끝맺음", "max": 2,
			"desc": func(lv): return "버스트 동안 지운 탄 6발마다 끝에 흩어지는 깃펜 +1(24까지)." + (" 그 깃펜이 맞은 자리에 덫을 남긴다." if lv >= 2 else "")},
		{"id": "glyphhop", "branch": "대시 · 변형", "cat": "atk", "name": "글자 사이 이동", "max": 1, "excl": ["page_fling"],
			"desc": func(_lv): return "덫이 따라오는 대신, 대시 방향 가까이 머무는 덫으로 순간이동해 1.5배로 터뜨린다. 대시도 빨리 찬다."},
		{"id": "sparkle", "branch": "대시", "cat": "util", "name": "별빛 반짝", "max": 2,
			"desc": func(lv): return "떠나는 자리의 반짝임이 터지며 둘레 탄을 지운다." + (" 나타나는 자리도 터져 적에게 %d, 덫 하나를 남긴다." % SPARK.dmg if lv >= 2 else "")},
		{"id": "winged", "branch": "특성", "cat": "atk", "name": "날개 단 글자", "max": 1,
			"desc": func(_lv): return "떠오르는 덫이 깃펜에 닿으면 깃펜에 실려 날아가 맞은 적에게 터진다."},
		{"id": "evo_page", "branch": "진화", "cat": "atk", "name": "퇴고", "max": 1, "evo": ["sentence", "overwrite"],
			"desc": func(_lv): return "덫이 터지면 맞은 적에게 글자 %d개가 적힌다. 문장이 완성된 자리에는 덫이 하나 새로 써진다." % EVO.letters},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "page_fling", "branch": "대시 · 변형", "cat": "atk", "name": "낱장 날리기", "max": 1, "excl": ["glyphhop"],
			"desc": func(_lv): return "덫이 따라오는 대신, 대시하면 써 둔 덫이 %d개까지 그 자리에서 적에게 날아간다(피해 %d%%)." % [FLING.n, roundi(FLING.k * 100.0)]},
		{"id": "page_aged", "branch": "보조", "cat": "atk", "name": "묵힌 글자", "max": 2,
			"desc": func(lv): return "저속으로 쓴 덫은 제자리에 머무는 1초마다 피해 +%d%% (최대 +%d%%)." % [roundi(AGED.per[lv - 1] * 100.0), roundi(AGED.max[lv - 1] * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "glyph_cd": 0.3, "n": 0, "glyphs": [], "storm": 0.0, "storm_len": 0.0, "spin": 0.0, "arrived": false,
		"planes": [], "inks": [], "quills": [], "letters": {}, "qcd": {}, "turn": 0.0, "turn_i": 0, "sweeps": [], "stars": [], "star_t": 0.0,
		"cleared": 0, "bursting": false, "hop": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_quill = func(c, s): D.fx_rot(c, fxs["page-quill"], D.loop_frame(g, fxs["page-quill"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_plane = func(c, s):
		var a: float = s.ang
		var tip := Vector2(s.x, s.y) + Vector2(cos(a), sin(a)) * 5.0
		var l := Vector2(s.x, s.y) + Vector2(cos(a + 2.5), sin(a + 2.5)) * 5.0
		var r := Vector2(s.x, s.y) + Vector2(cos(a - 2.5), sin(a - 2.5)) * 5.0
		c.draw_colored_polygon(PackedVector2Array([tip + D.off, l + D.off, Vector2(s.x, s.y) + D.off, r + D.off]), D.tc(PAPER))
		c.draw_line(Vector2(s.x, s.y) + D.off, tip + D.off, D.tc(INK), 1.0)
	k.quill_hit = func(s, e):
		if s.has("ink_t"): k.inks.append({"a": Vector2(s.lx, s.ly), "b": Vector2(e.x, e.y), "t": INKL.t})
		if s.has("carry") and s.carry.pop < 0.0:
			var gl: Dictionary = s.carry
			gl.x = e.x; gl.y = e.y
			gl.erase("on")
			_pop(g, p, gl)
		if s.get("epi", false) and p.up.epilogue >= 2: _glyph(g, p, e.x, e.y, true)
		if p.up.sentence > 0 and not s.get("burst", false):
			var n: int = k.letters.get(e.id, 0) + 1
			if n >= SENT.n:
				n = 0
				g.add_fx("talisman-hit", e.x, e.y, p.fx)
				for f in g.foes:
					if not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < SENT.r + f.r: g.hurt(f, SENT.dmg, p.idx, "main")
				# 진화 퇴고: 완성된 문장 자리에 덫을 하나 써 둔다 (그 자리에 머문다)
				if p.up.get("evo_page", 0) > 0: _glyph(g, p, e.x, e.y, true, {"layer": EVO.layer})
				if p.up.sentence >= 2:
					var nx = null
					var bd: float = SENT.carry_r
					for f in g.foes:
						if f.dead or f == e: continue
						var d: float = Vector2(f.x - e.x, f.y - e.y).length()
						if d < bd: bd = d; nx = f
					if nx: k.letters[nx.id] = k.letters.get(nx.id, 0) + SENT.carry
			k.letters[e.id] = n
	g.on("kill", func(e, _o = null):
		k.letters.erase(e.id)
		k.qcd.erase(e.id))

func _quill(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 430.0, "dmg": QUILL[0], "r": 4.0, "turn": 3.4, "range": 300.0,
		"seed": k.n % 6, "owner": p.idx, "src": "main", "draw": k.draw_quill, "on_hit": k.quill_hit}
	s.merge(o, true)
	return s

## 글자 덫을 쓴다. still 이면 떠오르지 않고 그 자리에 머문다. o: 크기(sc)·범위(r)·피해(dmg)·남는 시간(life) 바꾸기
func _glyph(_g, p, x: float, y: float, still: bool, o := {}) -> void:
	var k: Dictionary = p.kit
	# 덧쓰기: 가까운 덫에 겹친다
	if p.up.overwrite > 0 and o.is_empty():
		for gl in k.glyphs:
			if gl.pop < 0.0 and not gl.has("on") and not gl.has("mv") and not gl.has("fly") and gl.get("layer", 1) < OVER.max and Vector2(gl.x - x, gl.y - y).length() < OVER.r:
				gl.layer = gl.get("layer", 1) + 1
				gl.t = 0.0
				return
	k.n += 1
	var gl := {"x": x, "y": y, "t": 0.0, "life": GLYPH_LIFE, "vy": 0.0 if still else -40.0, "seed": k.n % 16, "pop": -1.0, "layer": 1}
	if p.up.headword > 0 and o.is_empty():
		gl.sc = 2.0; gl.r = HEAD.r; gl.dmg = HEAD.dmg; gl.head = true
	if still and o.is_empty(): gl.life *= MARK.still
	gl.merge(o, true)
	k.glyphs.append(gl)
	if k.glyphs.size() > 18: k.glyphs.pop_front()

## 묵힌 글자: 머문 시간만큼 붙는 피해
func _aged(p, gl: Dictionary) -> float:
	if p.up.page_aged <= 0: return 0.0
	return minf(AGED.max[p.up.page_aged - 1], AGED.per[p.up.page_aged - 1] * gl.get("age", 0.0))

func _pop(g, p, gl: Dictionary, mul := 1.0) -> void:
	var k: Dictionary = p.kit
	gl.pop = 0.0
	var layer: int = gl.get("layer", 1)
	var rr: float = gl.get("r", 16.0) * (1.0 + 0.1 * (layer - 1))
	var dmg: float = gl.get("dmg", GLYPH_DMG) * (1.0 + OVER.k * (layer - 1)) * mul
	if p.up.question > 0: dmg *= QUEST.k
	dmg *= 1.0 + _aged(p, gl)
	if gl.has("fly"): dmg *= FLING.k
	for e in g.foes:
		if e.dead or Vector2(e.x - gl.x, e.y - gl.y).length() >= rr + e.r: continue
		g.hurt(e, dmg, p.idx, "sub")
		# 진화 퇴고: 터진 덫이 맞은 적에게 글자를 적는다 (다음 깃펜이 맞을 때 문장이 완성된다)
		if p.up.get("evo_page", 0) > 0 and p.up.sentence > 0: k.letters[e.id] = mini(SENT.n, k.letters.get(e.id, 0) + EVO.letters)
		if p.up.question > 0 and g.time >= k.qcd.get(e.id, -99.0):
			k.qcd[e.id] = g.time + QUEST.t + QUEST.again
			if e.boss: g.slow(e, QUEST.t, QUEST.boss_slow)
			else: g.stun(e, QUEST.t)
			g.vuln(e, QUEST.t, QUEST.vuln)
	if g.fx.size() < 60: g.add_fx("talisman-hit", gl.x, gl.y, p.fx)
	# 표제어·3겹 덫: 둘레에 머무는 작은 덫 셋
	if gl.get("head", false) or (p.up.overwrite >= 2 and layer >= OVER.max):
		var sd: float = gl.get("dmg", GLYPH_DMG) * OVER.small if not gl.get("head", false) else HEAD.small
		for i in 3:
			var a: float = UP + TAU * i / 3.0
			_glyph(g, p, gl.x + cos(a) * HEAD.d, gl.y + sin(a) * HEAD.d, true, {"dmg": sd, "life": HEAD.small_t, "sc": 0.8})

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 기본 공격: 깃펜 (변형: 종이비행기)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		if p.up.plane > 0:
			k.fire_cd += PLANE.gap * p.mods.rate
			var s0 := _quill(g, p, p.x, p.y - 14.0, UP + (0.3 if k.n % 2 == 0 else -0.3), {"dmg": PLANE.dmg, "sp": PLANE.sp, "turn": PLANE.turn,
				"life": PLANE.life, "pen": PLANE.pen, "range": 999.0, "draw": k.draw_plane, "plane": true})
			g.add_shot(s0)
			k.planes.append(s0)
		else:
			k.fire_cd += QUILL_GAP * p.mods.rate
			for i in 2:
				var o: float = i - 0.5
				var s := _quill(g, p, p.x + o * 6.0, p.y - 14.0, UP + o * (0.04 if p.focus_in else 0.14))
				if p.up.inkline > 0:
					s.dmg *= INKL.k
					s.ink_t = 0.0; s.lx = s.x; s.ly = s.y
				g.add_shot(s)
				k.quills.append(s)
	_update_shots(g, p, dt)
	# 보조: 글자 덫을 앞에 써 둔다 (표제어면 드물게 크게)
	k.glyph_cd -= dt
	if not p.firing: k.glyph_cd = max(k.glyph_cd, 0.0)
	elif k.glyph_cd <= 0.0:
		k.glyph_cd += HEAD.gap if p.up.headword > 0 else GLYPH_GAP
		_glyph(g, p, p.x, p.y - 30.0, p.focus_in)
	# 덫: 떠오르다(저속 중에 쓴 것은 머문다) 닿은 적에게 터진다. 깃펜에 실린 덫은 깃펜을 따라간다
	for gl in k.glyphs:
		if gl.pop >= 0.0:
			gl.pop += dt
			continue
		if gl.has("mv"):
			# 책갈피: 리본처럼 이어져 도착한 자리 앞으로 날아온다
			var mv: Dictionary = gl.mv
			mv.t += dt
			var u: float = clamp(mv.t / mv.dur, 0.0, 1.0)
			var q: Vector2 = mv.a.lerp(mv.b, 1.0 - pow(1.0 - u, 2.0)) + mv.side * sin(u * PI) * 22.0
			gl.x = q.x; gl.y = q.y
			if u < 1.0: continue
			gl.erase("mv")
			gl.vy = MARK.vy
		if gl.has("on"):
			var sh: Dictionary = gl.on
			if sh.dead:
				gl.erase("on")   # 빗나간 깃펜: 그 자리에 떨어져 다시 떠오른다
				gl.vy = -40.0
			else:
				gl.x = sh.x; gl.y = sh.y
				continue
		gl.t += dt
		if gl.has("fly"): _fly(g, gl, dt)
		elif gl.vy == 0.0: gl.age = gl.get("age", 0.0) + dt
		gl.y += gl.vy * dt
		gl.vy *= 1.0 - 0.2 * dt
		# 떠오르는 덫은 가까운 적 쪽으로 조금씩 옆걸음한다
		if gl.vy != 0.0:
			var tgt = g.nearest(gl.x, gl.y, 150.0)
			if tgt: gl.x = move_toward(gl.x, tgt.x, 26.0 * dt)
			# 날개 단 글자: 지나가는 깃펜에 실린다
			if p.up.winged > 0:
				for sh in k.quills:
					if not sh.dead and not sh.has("carry") and Vector2(sh.x - gl.x, sh.y - gl.y).length() < 8.0:
						sh.carry = gl
						gl.on = sh
						break
				if gl.has("on"): continue
		var rr: float = 8.0 * gl.get("sc", 1.0)
		for e in g.foes:
			if not e.dead and Vector2(e.x - gl.x, e.y - gl.y).length() < e.r + rr:
				_pop(g, p, gl)
				break
	k.glyphs = k.glyphs.filter(func(gl): return gl.has("on") or (gl.pop < 0.0 and gl.t < gl.life and gl.y > -12.0) or (gl.pop >= 0.0 and gl.pop < 0.2))
	_update_burst(g, p, dt)

## 낱장 날리기: 차례로 떠서 가까운 적을 쫓는다
func _fly(g, gl: Dictionary, dt: float) -> void:
	gl.fly.wait -= dt
	if gl.fly.wait > 0.0: return
	var e = g.nearest(gl.x, gl.y)
	if e: gl.fly.ang += clampf(angle_difference(gl.fly.ang, atan2(e.y - gl.y, e.x - gl.x)), -FLING.turn * dt, FLING.turn * dt)
	gl.x += cos(gl.fly.ang) * FLING.sp * dt
	gl.y += sin(gl.fly.ang) * FLING.sp * dt

## 대시: 써 둔 덫을 그 자리에서 날려 보낸다. 오래 머문 덫부터
func _fling(g, p) -> void:
	var list: Array = p.kit.glyphs.filter(func(gl): return gl.pop < 0.0 and not gl.has("on") and not gl.has("mv") and not gl.has("fly"))
	list.sort_custom(func(a, b): return a.get("age", 0.0) > b.get("age", 0.0))
	for i in mini(FLING.n, list.size()):
		var gl: Dictionary = list[i]
		var e = g.nearest(gl.x, gl.y)
		gl.fly = {"wait": FLING.step * i, "ang": atan2(e.y - gl.y, e.x - gl.x) if e else UP}
		gl.vy = 0.0
		gl.t = 0.2
		gl.life = FLING.life + FLING.step * i

## 종이비행기(가장자리에서 돌아오고, 같은 적을 0.5초 뒤 다시 맞힌다)·번지는 획
func _update_shots(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for s in k.planes:
		if s.dead: continue
		if s.x < 6.0 or s.x > g.W - 6.0: s.ang = PI - s.ang; s.x = clamp(s.x, 6.0, g.W - 6.0)
		if s.y < 6.0 or s.y > g.H - 6.0: s.ang = -s.ang; s.y = clamp(s.y, 6.0, g.H - 6.0)
		if s.has("skip"):
			s.reskip = s.get("reskip", PLANE.reskip) - dt
			if s.reskip <= 0.0:
				s.skip = {}
				s.reskip = PLANE.reskip
				s.pen = max(s.pen, 1)
	k.planes = k.planes.filter(func(s): return not s.dead)
	for s in k.quills:
		if s.dead or not s.has("ink_t"): continue
		s.ink_t += dt
		if s.ink_t >= INKL.every:
			s.ink_t = 0.0
			k.inks.append({"a": Vector2(s.lx, s.ly), "b": Vector2(s.x, s.y), "t": INKL.t})
			s.lx = s.x; s.ly = s.y
	k.quills = k.quills.filter(func(s): return not s.dead)
	for ik in k.inks: ik.t -= dt
	k.inks = k.inks.filter(func(ik): return ik.t > 0.0)
	if not k.inks.is_empty():
		for e in g.foes:
			if e.dead: continue
			var q := Vector2(e.x, e.y)
			for ik in k.inks:
				if Geometry2D.get_closest_point_to_segment(q, ik.a, ik.b).distance_to(q) < INKL.w + e.r:
					g.hurt(e, INKL.dps * dt, p.idx, "main")
					break

func _block(g, p, b) -> void:
	g.block_bullet(b)
	p.kit.cleared += 1

## 끝: 깃펜이 사방으로 흩어진다 (끝맺음이면 더)
func _scatter(g, p, at: Vector2, R: float) -> void:
	var k: Dictionary = p.kit
	var n: int = 16
	if p.up.epilogue > 0: n += mini(EPI.max, k.cleared / EPI.per)
	for i in n:
		g.add_shot(_quill(g, p, at.x + cos(TAU * i / n) * R, at.y + sin(TAU * i / n) * R, TAU * i / n,
			{"dmg": 14.0, "turn": 6.0, "range": 400.0, "life": 2.0, "src": "burst", "burst": true, "epi": i >= 16}))
	k.bursting = false

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 책 폭풍: 둘레를 휘도는 책장이 탄을 지우고 적을 벤다
	if k.storm > 0.0:
		k.storm -= dt
		k.spin += dt * 7.0
		var R: float = _storm_r(p)
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < R + 8.0: _block(g, p, b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - p.x, e.y - p.y).length() < R + 10.0 + e.r: g.hurt(e, 220.0 * dt, p.idx, "burst")
		if k.storm <= 0.0: _scatter(g, p, Vector2(p.x, p.y), R)
	# 책장 넘기기: 0.5초마다 한 장이 위쪽 반원을 쓸고 지나간다 (번갈아 반대 방향)
	if k.turn > 0.0:
		k.turn -= dt
		k.turn_cd = k.get("turn_cd", 0.0) - dt
		if k.turn_cd <= 0.0 and k.turn > TURN.sweep:
			k.turn_cd = TURN.every
			k.turn_i += 1
			k.sweeps.append({"t": 0.0, "dir": 1.0 if k.turn_i % 2 == 1 else -1.0, "hit": {}, "last": PI if k.turn_i % 2 == 1 else TAU})
		for sw in k.sweeps:
			sw.t += dt
			var u: float = clamp(sw.t / TURN.sweep, 0.0, 1.0)
			var cur: float = lerp(PI, TAU, u) if sw.dir > 0.0 else lerp(TAU, PI, u)
			var lo: float = min(sw.last, cur) - 0.05
			var hi: float = max(sw.last, cur) + 0.05
			sw.last = cur
			for b in g.bul:
				if b.dead: continue
				var rel := Vector2(b.x - p.x, b.y - p.y)
				var a: float = fposmod(rel.angle(), TAU)
				if rel.length() < TURN.R and a >= lo and a <= hi: _block(g, p, b)
			for e in g.foes:
				if e.dead or sw.hit.has(e.id): continue
				var rel2 := Vector2(e.x - p.x, e.y - p.y)
				var a2: float = fposmod(rel2.angle(), TAU)
				if rel2.length() < TURN.R + e.r and a2 >= lo and a2 <= hi:
					sw.hit[e.id] = true
					g.hurt(e, TURN.dmg, p.idx, "burst")
		k.sweeps = k.sweeps.filter(func(sw): return sw.t < TURN.sweep + 0.15)
		if k.turn <= 0.0: _scatter(g, p, Vector2(p.x, p.y - 20.0), 20.0)
	# 별자리 색인: 이은 적들을 나눠 태우고, 선에 닿는 탄을 지운다
	if k.star_t > 0.0:
		k.star_t -= dt
		var alive: Array = []
		for id in k.stars:
			var e = g._foe_by_id.get(id)
			if e and not e.dead: alive.append(e)
		if alive.is_empty():
			for b in g.bul:
				if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < CONST.ring + b.b.r: _block(g, p, b)
		else:
			var per: float = max(CONST.min, CONST.dps / alive.size())
			var prev := Vector2(p.x, p.y)
			for e in alive:
				g.hurt(e, per * dt, p.idx, "burst")
				var cur := Vector2(e.x, e.y)
				for b in g.bul:
					if b.dead: continue
					var q := Vector2(b.x, b.y)
					if Geometry2D.get_closest_point_to_segment(q, prev, cur).distance_to(q) < CONST.w + b.b.r: _block(g, p, b)
				prev = cur
		if k.star_t <= 0.0:
			for e in alive:
				for i in CONST.quills:
					g.add_shot(_quill(g, p, e.x, e.y, TAU * i / CONST.quills, {"dmg": 14.0, "turn": 6.0, "range": 400.0, "life": 2.0, "src": "burst", "burst": true}))
			_scatter(g, p, Vector2(p.x, p.y), 20.0)
			k.stars = []

func _storm_r(p) -> float:
	var k: Dictionary = p.kit
	var age: float = k.storm_len - k.storm
	return lerp(18.0, 92.0, clamp(age / 0.6, 0.0, 1.0))

## 버스트: 책 폭풍. 책장이 페이지를 둘러싸고 휘몰아친다. 끝나면 깃펜이 사방으로 흩어진다. (변형: 책장 넘기기, 별자리 색인)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.3
	k.cleared = 0
	k.bursting = true
	if p.up.turnpage > 0:
		k.turn = TURN.t * p.mods.bdur
		k.turn_cd = 0.0
		k.turn_i = 0
		return
	if p.up.constellation > 0:
		var list: Array = g.foes.filter(func(e): return not e.dead and e.y > -4.0)
		list.sort_custom(func(a, b): return a.hp > b.hp)
		k.stars = list.slice(0, CONST.n).map(func(e): return e.id)
		k.star_t = CONST.t * p.mods.bdur
		return
	k.storm_len = 2.6 * p.mods.bdur
	k.storm = k.storm_len

## 글자 사이 이동: 대시 방향 가까이 머무는 덫이 있으면 그 덫으로 간다
func dash_target(_g, p, to: Vector2) -> Vector2:
	var k: Dictionary = p.kit
	k.hop = {}
	if p.up.glyphhop <= 0: return to
	var dir: Vector2 = (to - Vector2(p.x, p.y)).normalized()
	var best = null
	var bd: float = HOP.dist
	for gl in k.glyphs:
		if gl.pop >= 0.0 or gl.vy != 0.0 or gl.has("on") or gl.has("mv"): continue
		var v := Vector2(gl.x - p.x, gl.y - p.y)
		var d: float = v.length()
		if d < 4.0 or d > bd or abs(angle_difference(dir.angle(), v.angle())) > HOP.cone: continue
		bd = d; best = gl
	if best == null: return to
	k.hop = best
	p.dash_cd *= HOP.cd
	return Vector2(best.x, best.y)

## 대시: 별빛 순간이동. 떠나는 자리에 반짝임 (도착점의 반짝임은 나타나는 순간 dash_tick 에서)
func on_dash(g, p) -> void:
	p.kit.arrived = false
	g.add_fx("page-blink", p.dash_from.x, p.dash_from.y, p.fx)
	if p.up.sparkle > 0: _spark(g, p, p.dash_from, false)
	if p.up.page_fling > 0: _fling(g, p)
	elif p.up.glyphhop <= 0: _bookmark(p)

## 책갈피: 써 둔 덫을 도착할 자리 앞에 나란히 불러온다. 머무는 덫을 먼저, 그다음은 오래 남을 덫부터
func _bookmark(p) -> void:
	var k: Dictionary = p.kit
	var list: Array = k.glyphs.filter(func(gl): return gl.pop < 0.0 and not gl.has("on") and not gl.has("mv"))
	list.sort_custom(func(a, b):
		if (a.vy == 0.0) != (b.vy == 0.0): return a.vy == 0.0
		return a.life - a.t > b.life - b.t)
	list = list.slice(0, MARK.n)
	list.sort_custom(func(a, b): return a.x < b.x)     # 왼쪽 덫은 왼쪽 자리로
	for i in list.size():
		var gl: Dictionary = list[i]
		var o: float = i - (list.size() - 1) / 2.0
		var a := Vector2(gl.x, gl.y)
		var b: Vector2 = p.dash_to + Vector2(o * MARK.gap, -MARK.ahead + absf(o) * 3.0)
		gl.mv = {"a": a, "b": b, "t": 0.0, "dur": MARK.t + 0.02 * i, "side": (b - a).normalized().orthogonal() * (1.0 if i % 2 == 0 else -1.0)}
		gl.t = clamp(gl.life - GLYPH_LIFE, 0.2, max(0.2, gl.t))          # 따라온 뒤에도 제 몫의 시간은 남는다

func _spark(g, p, at: Vector2, hit: bool) -> void:
	var n := 0
	for b in g.bul:
		if n >= SPARK.max: break
		if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < SPARK.r + b.b.r:
			g.dash_dodge(p, b)
			g.block_bullet(b)
			n += 1
	if hit:
		for e in g.foes:
			if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < SPARK.r + e.r: g.hurt(e, SPARK.dmg, p.idx, "dash")
		_glyph(g, p, at.x, at.y - 10.0, true)

## 순간이동 중: 절반이 지나 도착점에 나타나는 순간 반짝인다 (run.gd 의 teleport 와 같은 시점)
func dash_tick(g, p, k: float) -> void:
	if k >= 0.5 and not p.kit.arrived:
		p.kit.arrived = true
		g.add_fx("page-blink", p.dash_to.x, p.dash_to.y, p.fx)
		var hop: Dictionary = p.kit.hop
		if not hop.is_empty() and hop.pop < 0.0: _pop(g, p, hop, HOP.k)
		p.kit.hop = {}
		if p.up.sparkle >= 2: _spark(g, p, p.dash_to, true)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 번지는 획
	for ik in k.inks:
		D.streak(c, ik.a, ik.b, INK, clamp(ik.t / INKL.t, 0.0, 1.0) * 0.8, 1.5)
	# 사라진 동안: 출발점에서 도착점으로 별빛 줄기가 스친다
	if p.dash_t > 0.0 and not k.arrived:
		var dk: float = g.dash_k(p) * 2.0
		var head: Vector2 = p.dash_from.lerp(p.dash_to, clamp(dk, 0.0, 1.0))
		var tail: Vector2 = p.dash_from.lerp(p.dash_to, clamp(dk - 0.5, 0.0, 1.0))
		D.streak(c, tail, head, INK, 0.8, 1.5)
		D.dot(c, Rect2(head.x - 1.0, head.y - 1.0, 2.0, 2.0), Color("ffe9a0"), 0.6)
	# 책갈피: 날아오는 글자를 잇는 리본
	var rb = null
	for gl in k.glyphs:
		if not gl.has("mv"): continue
		var at := Vector2(gl.x, gl.y)
		D.streak(c, gl.mv.a.lerp(at, 0.55), at, INK, 0.8, 2.0)
		if rb != null: D.streak(c, rb, at, Color("ffe9a0"), 0.7, 1.0)
		rb = at
	# 낱장 날리기: 날아가는 글자의 꼬리
	for gl in k.glyphs:
		if gl.has("fly") and gl.pop < 0.0 and gl.fly.wait <= 0.0:
			D.streak(c, Vector2(gl.x, gl.y) - Vector2.from_angle(gl.fly.ang) * 14.0, Vector2(gl.x, gl.y), PAPER, 0.7, 1.5)
	var gf: Dictionary = p.fx["page-glyph"]
	for gl in k.glyphs:
		var sc: float = gl.get("sc", 1.0) * pow(1.2, gl.get("layer", 1) - 1)
		if gl.pop >= 0.0:
			# 터짐: 글자가 번쩍 커지며 사라진다
			var a: float = gl.pop / 0.2
			D.fx_frame(c, gf, D.loop_frame(g, gf, gl.seed), gl.x, gl.y, sc * (1.0 + a), Color(1.6, 1.5, 1.2, 1.0 - a))
			continue
		var left: float = gl.life - gl.t
		var fade: float = clamp(gl.t * 6.0, 0.0, 1.0) * clamp(left * 2.0, 0.0, 1.0)
		D.fx_frame(c, gf, D.loop_frame(g, gf, gl.seed), gl.x, gl.y, sc, Color(1, 1, 1, fade))
		# 묵힌 글자: 묵은 만큼 금빛 고리가 차오른다
		if p.up.page_aged > 0 and gl.get("age", 0.0) > 0.0:
			D.ring(c, Vector2(gl.x, gl.y), 9.0 * sc, Color("ffd27a"), 0.7 * fade, UP, UP + TAU * _aged(p, gl) / AGED.max[p.up.page_aged - 1], 1.0)
		if gl.get("layer", 1) > 1: D.ring(c, Vector2(gl.x, gl.y), 7.0 * sc, INK, 0.5 * fade, 0.0, TAU, 1.0)
	# 문장 완성: 적 머리 위 글자 칸
	for id in k.letters:
		var e = g._foe_by_id.get(id)
		if e == null or e.dead or k.letters[id] <= 0: continue
		var w: float = 16.0
		var x0: float = roundf(e.x - w / 2.0)
		var y0: float = roundf(e.y - e.r - 6.0)
		c.draw_rect(Rect2(x0, y0, w, 2), D.tc(Color(0.1, 0.08, 0.2, 0.6)))
		c.draw_rect(Rect2(x0, y0, w * k.letters[id] / float(SENT.n), 2), D.tc(Color(INK, 0.9)))
	# 물음표
	for id in k.qcd:
		var e2 = g._foe_by_id.get(id)
		if e2 and not e2.dead and g.time < k.qcd[id] - QUEST.again:
			var q2 := Vector2(roundf(e2.x), roundf(e2.y - e2.r - 9.0))
			c.draw_rect(Rect2(q2.x - 1, q2.y, 3, 1), D.tc(PAPER)); c.draw_rect(Rect2(q2.x + 1, q2.y + 1, 1, 1), D.tc(PAPER))
			c.draw_rect(Rect2(q2.x, q2.y + 2, 1, 1), D.tc(PAPER)); c.draw_rect(Rect2(q2.x, q2.y + 4, 1, 1), D.tc(PAPER))
	# 책장 넘기기: 큰 책장이 반원을 쓴다
	for sw in k.sweeps:
		var u: float = clamp(sw.t / TURN.sweep, 0.0, 1.0)
		var cur: float = lerp(PI, TAU, u) if sw.dir > 0.0 else lerp(TAU, PI, u)
		var tip := Vector2(p.x + cos(cur) * TURN.R, p.y + sin(cur) * TURN.R)
		var fa: float = 1.0 - clamp((sw.t - TURN.sweep) / 0.15, 0.0, 1.0)
		D.streak(c, Vector2(p.x, p.y), tip, PAPER, 0.8 * fa, 3.0)
		D.ring(c, Vector2(p.x, p.y), TURN.R, INK, 0.5 * fa, min(cur, cur - 0.5 * sw.dir), max(cur, cur - 0.5 * sw.dir), 2.0)
	# 별자리 색인
	if k.star_t > 0.0:
		var prev := Vector2(p.x, p.y)
		var any := false
		for id in k.stars:
			var e3 = g._foe_by_id.get(id)
			if e3 == null or e3.dead: continue
			any = true
			var cur2 := Vector2(e3.x, e3.y)
			D.streak(c, prev, cur2, Color("ffe9a0"), 0.8, 1.0)
			D.dot(c, Rect2(cur2.x - 1.0, cur2.y - 1.0, 3, 3), Color("ffe9a0"), 0.8)
			prev = cur2
		if not any: D.ring(c, Vector2(p.x, p.y), CONST.ring, Color("ffe9a0"), 0.7, 0.0, TAU, 1.5)
	# 책 폭풍: 둘레를 휘도는 책장 (두 겹, 안쪽은 반대로 돈다)
	if k.storm > 0.0:
		var R: float = _storm_r(p)
		var a0: float = clamp(k.storm * 3.0, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y), R, INK, 0.5 * a0, 0.0, TAU, 1.0)
		for layer in 2:
			var rr: float = R * (1.0 if layer == 0 else 0.62)
			var cnt: int = 14 if layer == 0 else 9
			for i in cnt:
				var a: float = (k.spin if layer == 0 else -k.spin * 1.3) + TAU * i / cnt
				var q := Vector2(p.x + cos(a) * rr, p.y + sin(a) * rr * 0.9)
				# 지나온 자리에 옅은 빛줄기, 그 위에 펄럭이는 책장
				var dir: float = 1.0 if layer == 0 else -1.3
				var back := Vector2(p.x + cos(a - 0.35 * dir) * rr, p.y + sin(a - 0.35 * dir) * rr * 0.9)
				D.streak(c, back, q, INK, 0.55 * a0, 1.0)
				var flap: float = sin(g.time * 14.0 + i) * 0.5 + 0.5
				c.draw_set_transform(q + D.off, a + PI / 2.0, Vector2(1.0, 0.45 + 0.55 * flap))
				c.draw_rect(Rect2(-5, -3.5, 10, 7), D.tc(Color(INK.darkened(0.4), a0)))
				c.draw_rect(Rect2(-4, -2.5, 8, 5), D.tc(Color(PAPER, a0)))
				c.draw_line(Vector2(-3, -1), Vector2(3, -1), D.tc(Color(INK, 0.8 * a0)), 1.0)
				c.draw_line(Vector2(-3, 1), Vector2(2, 1), D.tc(Color(INK, 0.8 * a0)), 1.0)
				c.draw_set_transform(D.off, 0.0, Vector2.ONE)
