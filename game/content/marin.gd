# 마린 — 산호의 인어 기사. 리라의 소꿉친구 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 가까이 붙을수록 센 산탄 작살을 쏘는 근접 화력형. 저속 중에는 산탄이 모이고 멀리서도 덜 약해진다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/marin-*.js → assets/fx/).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0

var id := "marin"
var name := "마린"
var title := "산호의 인어 기사"
var asset := "marin"
var color := Color("4fd0e8")
var unlock := true          # 차원석으로 해금
# 대시: 파도를 타고 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "charge"}
# 파도 돌진: 닿은 적 하나에 한 번 dmg, 판정 반지름 hit_r(기체 중심), 파도 머리가 앞에 나온 거리 front (임시값)
const SURF := {"dmg": 55.0, "hit_r": 14.0, "front": 8.0}
# 꿰뚫는 작살(메인): 간격과 한 발의 피해. 산탄 작살(서브): 간격 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const LANCE_GAP := 0.2
const LANCE_DMG := 13.0
const SPREAD_GAP := 0.5
# 강화 수치 (임시값)
const HOOK := {"every": 4, "stun": 0.6, "boss_k": 2.0}
const WHIRL := {"t": 1.0, "r": 18.0, "dps": 12.0, "max": 2}
const DEEP := {"pen": 4, "per": 0.2, "splash_r": 20.0, "splash": 8.0}
const FOAM := {"every": 1.0, "n": 2, "life": 2.5, "dmg": 15.0}
const WHALER := {"every": 0.9, "dmg": 27.0, "shards": 4, "shard_dmg": 5.0}
const RIPPLE := {"every": 0.5, "n": 8, "reach": 0.7}
const BARB := {"t": 1.0, "k": 1.6, "pop": 6}
const EBB := {"slow_t": 4.0, "slow": 0.3}
const WHALE := {"t": 1.2, "w": 60.0, "dps": 900.0, "sp": 420.0}
const SPRING := {"t": 6.0, "k": 1.9, "twin": 0.75}
const BIGWAVE := {"r": 22.0, "push": 40.0}
const CLEAVE := {"n": 7, "fan": 0.9, "k": 1.9}
# ── 상점 카드 (extras)
# 파도 부르기: 해일이 좁은 파도 n 개로 나뉜다. 하나는 바로, 나머지는 t 초 안에 대시할 때마다 떠난 자리에서. 반폭 hw, 해일 피해의 k 배
const CALL := {"n": 3, "t": 10.0, "hw": 46.0, "k": 0.75}
# 물마루: 돌진 거리의 at 넘게 달려 부딪히면 피해가 더해진다(단계별)
const CREST := {"at": 0.5, "dmg": [35.0, 60.0]}
# 진화 '심해 와류'(소용돌이 작살 + 깊은 관통): 소용돌이가 커지고(반지름 k 배),
# 사라질 때 안쪽으로 무너져 반지름 r 안의 적에게 dmg, 탄을 지운다 (임시값)
const MAELSTROM := {"k": 1.3, "r": 26.0, "dmg": 6.0}
var stats := {"speed": 152.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var form_name := "산탄 작살"   # 첫 번째 전투 방식의 이름 (두 번째는 marin_b.gd)
var quotes := {"win": "\"끝났다. ……리라에게 들려줄 이야기가 하나 늘었군.\"", "lose": "\"……아직이다. 파도는 다시 온다.\""}
var info := {
	"world": "가라앉은 신전의 하늘",
	"intro": "가라앉은 신전을 지키던 인어 기사. 말수가 아주 적지만 성실하다. 균열을 막으라는 명을 받고 홀로 파견되었다. 무대에서 내려오지 않는 소꿉친구 리라가 마음에 걸린다.",
	"trait": "멀리서도 작살이 적을 쫓아 꿰뚫고, 가까이 붙으면 산탄 작살이 더해진다. 위험을 무릅쓰는 만큼 빨리 끝낸다.",
	"skills": [
		["기본 공격", "꿰뚫는 작살. 쉬지 않고 던지며, 멀리 있는 적까지 따라가 꿰뚫는다."],
		["보조", "산탄 작살. 일정 간격으로 부채꼴로 퍼지며, 가까운 적일수록 큰 피해를 준다. 저속 중에는 모인다."],
		["버스트", "해일. 화면 아래에서 거대한 파도가 밀려 올라가며 탄을 쓸어 낸다."],
		["대시", "파도를 타고 돌진한다. 부딪힌 적에게 피해를 준다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "hookline", "branch": "기본 · 변형", "cat": "atk", "name": "낚시 작살", "max": 1,
			"desc": func(_lv): return "4번째 작살마다 사슬 작살: 맞은 적을 0.6초 묶는다. 보스에게는 피해 2배."},
		{"id": "whirl", "branch": "기본 · 변형", "cat": "atk", "name": "소용돌이 작살", "max": 1,
			"desc": func(_lv): return "작살이 꿰뚫은 자리에 1초 동안 소용돌이: 안의 적 초당 %d, 들어온 탄은 빨려 사라진다." % WHIRL.dps},
		{"id": "deeppierce", "branch": "기본", "cat": "atk", "name": "깊은 관통", "max": 2,
			"desc": func(lv): return "작살이 %d명까지 꿰뚫고, 꿰뚫을 때마다 다음 피해 +20%%." % DEEP.pen + (" 꿰뚫을 때마다 물보라가 터진다." if lv >= 2 else "")},
		{"id": "foamtrail", "branch": "기본", "cat": "util", "name": "물거품 길", "max": 2,
			"desc": func(lv): return "작살이 지나간 길에 물거품이 남아 닿는 탄을 지운다." + (" 물거품이 적에 닿으면 터져 %d 피해." % FOAM.dmg if lv >= 2 else "")},
		{"id": "whaler", "branch": "보조 · 변형", "cat": "atk", "name": "포경포", "max": 1, "excl": ["ripple"],
			"desc": func(_lv): return "산탄 대신 0.9초마다 굵은 작살 한 발(가까울수록 셈). 맞으면 파편 4발이 튄다."},
		{"id": "ripple", "branch": "보조 · 변형", "cat": "atk", "name": "파문 찌르기", "max": 1, "excl": ["whaler"],
			"desc": func(_lv): return "산탄이 기체 둘레 8방향으로 퍼진다(사거리 0.7배). 저속 중에는 앞쪽 4방향만."},
		{"id": "barb", "branch": "보조 · 변형", "cat": "atk", "name": "미늘 작살", "max": 1,
			"desc": func(_lv): return "산탄 작살이 적에 박혔다가 1초 뒤 빠지며 1.6배 피해. 한 적에 6개가 박히면 바로 한꺼번에 빠진다."},
		{"id": "ebbflow", "branch": "버스트", "cat": "atk", "name": "밀물과 썰물", "max": 2, "excl": ["whale", "marin_call"],
			"desc": func(lv): return "해일이 위에 닿으면 썰물이 되어 한 번 더 쓸어 내려간다." + (" 그 뒤 4초 동안 적 탄이 느려진다." if lv >= 2 else "")},
		{"id": "whale", "branch": "버스트 · 변형", "cat": "atk", "name": "고래의 길", "max": 1, "excl": ["ebbflow", "marin_call"],
			"desc": func(_lv): return "해일 대신 물의 고래가 솟구쳐 가장 센 적에게 돌진한다. 지나는 길의 탄을 지우고 크게 친다."},
		{"id": "springtide", "branch": "버스트", "cat": "atk", "name": "만조", "max": 2,
			"desc": func(lv): return "버스트 뒤 6초 동안 산탄이 거리와 상관없이 가장 센 피해." + (" 그동안 꿰뚫는 작살이 두 갈래." if lv >= 2 else "")},
		{"id": "bigwave", "branch": "대시", "cat": "atk", "name": "큰 파도", "max": 2,
			"desc": func(lv): return "파도가 커지고 파도 머리에 닿은 탄을 지운다." + (" 돌진이 끝나도 파도가 앞으로 밀려가며 적에게 %d." % BIGWAVE.push if lv >= 2 else "")},
		{"id": "cleave", "branch": "대시 · 변형", "cat": "atk", "name": "물살 가르기", "max": 1,
			"desc": func(_lv): return "돌진이 끝나는 순간 진행 방향으로 산탄 작살 7발. 이 작살은 거리와 상관없이 1.9배."},
		# 진화: 소용돌이 작살과 깊은 관통을 모두 최대로 모으면 나온다
		{"id": "evo_marin", "branch": "진화", "cat": "atk", "name": "심해 와류", "max": 1, "evo": ["whirl", "deeppierce"],
			"desc": func(_lv): return "소용돌이가 커지고, 사라질 때 안으로 무너지며 둘레 적에게 %d 피해, 탄을 지운다." % MAELSTROM.dmg},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "marin_call", "branch": "버스트 · 변형", "cat": "atk", "name": "파도 부르기", "max": 1, "excl": ["ebbflow", "whale"],
			"desc": func(_lv): return "해일이 좁은 파도 %d개로 나뉜다. 하나는 바로, 나머지는 %d초 안에 대시할 때마다 떠난 자리에서 솟는다." % [CALL.n, CALL.t]},
		{"id": "marin_crest", "branch": "대시", "cat": "atk", "name": "물마루", "max": 2,
			"desc": func(lv): return "돌진 거리의 절반 넘게 달려 적에 부딪히면 피해 +%d. 너무 가까우면 듣지 않는다." % CREST.dmg[lv - 1]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "lance_cd": 0.0, "foam_cd": 0.0, "n": 0, "ln": 0, "waves": [], "surf_hit": {},
		"whirls": [], "barbs": [], "spring": 0.0, "whale": {}, "calls": 0, "calls_t": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_harpoon = func(c, s): D.fx_rot(c, fxs["marin-harpoon"], D.loop_frame(g, fxs["marin-harpoon"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))
	k.draw_bubble = func(c, s):
		D.ring(c, Vector2(s.x, s.y), 2.6 * s.get("sc", 1.0), Color(0.55, 0.95, 1.0, 0.75), 0.5, 0.0, TAU, 1.0)
		D.dot(c, Rect2(roundf(s.x) - 2.0, roundf(s.y) - 2.0, 1, 1), Color(1, 1, 1, 0.9))
	k.draw_surf = func(c, s): D.fx_rot(c, fxs["marin-surf"], D.loop_frame(g, fxs["marin-surf"]), s.ang + PI / 2.0, s.x, s.y)
	# 가까울수록 센 산탄: 날아간 거리로 피해를 정한다 (flat 이면 거리와 상관없이 그 배율)
	k.harpoon_hit = func(s, e):
		var mul: float = s.get("flat", 0.0)
		if mul <= 0.0:
			if k.spring > 0.0: mul = SPRING.k
			else:
				var dist: float = Vector2(s.x - s.x0, s.y - s.y0).length()
				mul = lerp(1.9, 0.45, clamp(dist / 150.0, 0.0, 1.0))
		s.dmg *= mul
		# 미늘 작살: 바로 피해를 주지 않고 박힌다
		if p.up.barb > 0 and s.get("barb", false):
			k.barbs.append({"id": e.id, "t": BARB.t, "dmg": s.dmg * BARB.k})
			s.dmg = 0.0
			if k.barbs.filter(func(b): return b.id == e.id).size() >= BARB.pop:
				for b in k.barbs:
					if b.id == e.id: b.t = 0.0
		if g.fx.size() < 60 and k.n % 3 == 0: g.add_fx("hit", s.x, s.y, p.fx)
	# 포경포: 맞으면 뒤쪽으로 파편
	k.whaler_hit = func(s, e):
		k.harpoon_hit.call(s, e)
		for i in WHALER.shards:
			g.add_shot(_harpoon(g, p, s.x, s.y + 6.0, PI / 2.0 + (i - 1.5) * 0.45, {"dmg": WHALER.shard_dmg, "flat": 1.0, "life": 0.3, "src": "sub"}))
	# 꿰뚫는 작살: 낚시·소용돌이·깊은 관통
	k.lance_hit = func(s, e):
		if s.get("hook", false):
			g.stun(e, HOOK.stun)
			if e.boss: s.dmg *= HOOK.boss_k
		if p.up.deeppierce > 0:
			s.dmg *= 1.0 + DEEP.per * s.get("pierced", 0)
			s.pierced = s.get("pierced", 0) + 1
			if p.up.deeppierce >= 2:
				g.add_fx("hit", e.x, e.y, p.fx)
				for f in g.foes:
					if not f.dead and f != e and Vector2(f.x - e.x, f.y - e.y).length() < DEEP.splash_r + f.r: g.hurt(f, DEEP.splash, p.idx, "main")
		if p.up.whirl > 0 and k.whirls.size() < WHIRL.max: k.whirls.append({"x": e.x, "y": e.y, "t": WHIRL.t})

## 소용돌이 반지름 (심해 와류면 커진다)
func _whirl_r(p) -> float:
	return WHIRL.r * (MAELSTROM.k if p.up.get("evo_marin", 0) > 0 else 1.0)

func _harpoon(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "x0": x, "y0": y, "ang": ang, "sp": 400.0, "dmg": 5.0, "r": 4.0, "seed": k.n % 4,
		"life": 0.42, "owner": p.idx, "src": "sub", "draw": k.draw_harpoon, "on_hit": k.harpoon_hit}
	s.merge(o, true)
	return s

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.spring = max(0.0, k.spring - dt)
	_update_extras(g, p, dt)
	# 서브웨폰: 산탄 작살 (가까울수록 세다). 변형: 포경포, 파문 찌르기
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		if p.up.whaler > 0:
			k.fire_cd += WHALER.every
			g.add_shot(_harpoon(g, p, p.x, p.y - 14.0, UP, {"dmg": WHALER.dmg, "r": 6.0, "sc": 2.0, "life": 0.55, "on_hit": k.whaler_hit}))
		elif p.up.ripple > 0:
			k.fire_cd += RIPPLE.every
			var n: int = 4 if p.focus_in else RIPPLE.n
			for i in n:
				var a: float = UP + (i - 1.5) * 0.35 if p.focus_in else UP + i * TAU / RIPPLE.n
				var s := _harpoon(g, p, p.x, p.y - 4.0, a, {"life": 0.42 * RIPPLE.reach})
				if p.up.barb > 0: s.barb = true
				g.add_shot(s)
		else:
			k.fire_cd += SPREAD_GAP
			var n: int = 5
			var fan: float = lerp(0.85, 0.28, p.focus)
			for i in n:
				var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
				var s := _harpoon(g, p, p.x + o * 4.0, p.y - 14.0, UP + o * fan * 0.5)
				if p.focus_in: s.life *= 1.35
				if p.up.barb > 0: s.barb = true
				g.add_shot(s)
	_lance(g, p, dt)
	_foam(g, p, dt)
	_waves(g, p, dt)

## 꿰뚫는 작살 한 발의 피해
func _lance_dmg() -> float:
	return LANCE_DMG

func _lance(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 메인 샷: 꿰뚫는 작살. 기본 공격 몫의 유도형 장거리 탄이라 쉬지 않고 나가고, 멀리 있는 적까지 따라간다
	k.lance_cd -= dt
	if not p.firing: k.lance_cd = max(k.lance_cd, 0.0)
	elif k.lance_cd <= 0.0:
		k.lance_cd += LANCE_GAP * p.mods.rate
		k.ln += 1
		var twin: bool = p.up.springtide >= 2 and k.spring > 0.0
		var xs: Array = [p.x - 6.0, p.x + 6.0] if twin else [p.x]
		var hook: bool = p.up.hookline > 0 and k.ln % HOOK.every == 0
		for i in xs.size():
			k.n += 1
			g.add_shot({"x": xs[i], "y": p.y - 18.0, "ang": UP + (i - (xs.size() - 1) / 2.0) * 0.2, "sp": 460.0,
				"dmg": _lance_dmg() * (SPRING.twin if twin else 1.0), "r": 5.0, "turn": 3.5, "range": 420.0,
				"pen": DEEP.pen if p.up.deeppierce > 0 else 2, "sc": 1.8 if hook else 1.5, "seed": k.n % 4, "hook": hook,
				"owner": p.idx, "src": "main", "on_hit": k.lance_hit, "draw": k.draw_harpoon})

func _foam(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 물거품 길: 앞쪽 길에 남겨 두고, 닿는 탄을 지운다 (2단계: 적에 닿으면 터진다)
	k.foam_cd -= dt
	if p.firing and p.up.foamtrail > 0 and k.foam_cd <= 0.0:
		k.foam_cd = FOAM.every
		for j in FOAM.n:
			var fs := {"x": p.x + g.vrng.randf_range(-8.0, 8.0), "y": p.y - 40.0 - j * 34.0, "ang": UP, "sp": 14.0, "dmg": 0.0, "r": -999.0,
				"clear": 7.0, "life": FOAM.life, "owner": p.idx, "draw": k.draw_bubble}
			if p.up.foamtrail >= 2:
				fs.r = 6.0; fs.dmg = FOAM.dmg; fs.sc = 1.5; fs.clear = 10.0; fs.src = "main"
			g.add_shot(fs)

func _waves(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.calls_t = max(0.0, k.calls_t - dt)
	if k.calls_t <= 0.0: k.calls = 0
	# 버스트 해일: 화면 아래에서 위로 (썰물이면 위에서 다시 아래로). hw 가 있으면 x 둘레의 좁은 파도다 (파도 부르기)
	for w in k.waves:
		w.t += dt
		if w.t < 0.0: continue
		w.y += w.get("dir", -1.0) * 300.0 * dt
		if g.auth:
			for b in g.bul:
				if not b.dead and b.y > w.y - 6.0 and b.y < w.y + 26.0 and (not w.has("hw") or absf(b.x - w.x) < w.hw + b.b.r): g.clear_bullet(b)
		for e in g.foes:
			if e.dead or abs(e.y - (w.y + 10.0)) >= 18.0 + e.r or (w.has("hw") and absf(e.x - w.x) >= w.hw + e.r): continue
			g.hurt(e, 420.0 * w.get("k", 1.0) * dt, p.idx, "burst")
		if w.get("dir", -1.0) < 0.0 and w.y <= -60.0 and p.up.ebbflow > 0 and not w.get("ebb", false):
			w.ebb = true
			k.waves.append({"y": -40.0, "t": 0.0, "dir": 1.0, "ebb": true})
		elif w.get("dir", -1.0) > 0.0 and w.y > g.H + 30.0 and p.up.ebbflow >= 2 and not w.get("slowed", false):
			w.slowed = true
			g.slow_bullets(EBB.slow_t, EBB.slow)
	k.waves = k.waves.filter(func(w): return w.y > -60.0 and w.y < g.H + 40.0)

## 소용돌이·미늘·고래
func _update_extras(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var deep: bool = p.up.get("evo_marin", 0) > 0
	var wr: float = _whirl_r(p)
	for v in k.whirls:
		v.t -= dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - v.x, b.y - v.y).length() < wr: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - v.x, e.y - v.y).length() < wr + e.r: g.hurt(e, WHIRL.dps * dt, p.idx, "main")
		# 심해 와류: 사라지는 순간 안쪽으로 무너진다
		if deep and v.t <= 0.0:
			if g.fx.size() < 60: g.add_fx("hit", v.x, v.y, p.fx)
			for b in g.bul:
				if not b.dead and Vector2(b.x - v.x, b.y - v.y).length() < MAELSTROM.r + b.b.r: g.block_bullet(b)
			for e in g.foes:
				if not e.dead and Vector2(e.x - v.x, e.y - v.y).length() < MAELSTROM.r + e.r: g.hurt(e, MAELSTROM.dmg, p.idx, "main")
	k.whirls = k.whirls.filter(func(v): return v.t > 0.0)
	for b in k.barbs:
		b.t -= dt
		if b.t <= 0.0:
			var e = g._foe_by_id.get(b.id)
			if e and not e.dead:
				g.hurt(e, b.dmg, p.idx, "sub")
				if g.fx.size() < 60: g.add_fx("hit", e.x, e.y, p.fx)
	k.barbs = k.barbs.filter(func(b): return b.t > 0.0)
	var wh: Dictionary = k.whale
	if not wh.is_empty():
		wh.t -= dt
		wh.x += wh.dx * WHALE.sp * dt
		wh.y += wh.dy * WHALE.sp * dt
		var pos := Vector2(wh.x, wh.y)
		var dir := Vector2(wh.dx, wh.dy)
		for b in g.bul:
			if not b.dead and absf((Vector2(b.x, b.y) - pos).cross(dir)) < WHALE.w / 2.0 and (Vector2(b.x, b.y) - pos).dot(dir) < 20.0 and (Vector2(b.x, b.y) - pos).dot(dir) > -50.0: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x, e.y).distance_to(pos) < WHALE.w / 2.0 + e.r: g.hurt(e, WHALE.dps * dt, p.idx, "burst")
		if wh.t <= 0.0: k.whale = {}

## 버스트: 해일. 화면 폭 전체의 파도가 아래에서 밀려 올라가며 탄을 쓸어 내고 적을 친다. (변형: 고래의 길)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.35
	if p.up.springtide > 0: k.spring = SPRING.t * p.mods.bdur
	if p.up.whale > 0:
		# 가장 체력이 많은 적을 향해 아래에서 비스듬히 솟구친다 (없으면 곧장 위로)
		var tgt = null
		for e in g.foes:
			if not e.dead and (tgt == null or e.hp > tgt.hp): tgt = e
		var from := Vector2(p.x, g.H + 30.0)
		var to: Vector2 = Vector2(tgt.x, tgt.y) if tgt else Vector2(p.x, 0.0)
		var d: Vector2 = (to - from).normalized()
		k.whale = {"x": from.x, "y": from.y, "dx": d.x, "dy": d.y, "t": WHALE.t * p.mods.bdur}
		return
	if p.up.marin_call > 0:
		k.calls = CALL.n - 1
		k.calls_t = CALL.t * p.mods.bdur
		_call_wave(p, Vector2(p.x, p.y))
		return
	k.waves.append({"y": g.H + 20.0, "t": 0.0, "dir": -1.0})

## 파도 부르기: at 에서 좁은 파도 하나가 솟아 위로 밀려간다
func _call_wave(p, at: Vector2) -> void:
	p.kit.waves.append({"y": at.y - 6.0, "t": 0.0, "dir": -1.0, "x": at.x, "hw": CALL.hw, "k": CALL.k})

## 대시: 파도를 타고 돌진. 몸과 파도 머리에 닿은 적에게 대시 한 번에 한 번씩 피해를 준다.
## 양쪽 화면에서 불리고 위치는 출발·도착점으로 똑같이 계산한다. 피해는 g.hurt 가 호스트에서만 준다.
func on_dash(g, p) -> void:
	p.kit.surf_hit = {}
	if p.kit.calls > 0:
		p.kit.calls -= 1
		_call_wave(p, p.dash_from)
	g.add_fx("hit", p.dash_from.x, p.dash_from.y + 6.0, p.fx)

func dash_tick(g, p, k: float) -> void:
	var pos: Vector2 = g.dash_at(p, k)
	var front: Vector2 = pos + (p.dash_to - p.dash_from).normalized() * SURF.front
	var hr: float = BIGWAVE.r if p.up.bigwave > 0 else SURF.hit_r
	if p.up.bigwave > 0:
		for b in g.bul:
			if not b.dead and front.distance_to(Vector2(b.x, b.y)) < hr + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
	for e in g.foes:
		if e.dead or p.kit.surf_hit.has(e.id): continue
		if pos.distance_to(Vector2(e.x, e.y)) < hr + e.r or front.distance_to(Vector2(e.x, e.y)) < hr + e.r:
			p.kit.surf_hit[e.id] = true
			var crest: bool = p.up.marin_crest > 0 and pos.distance_to(p.dash_from) >= p.dash_to.distance_to(p.dash_from) * CREST.at
			g.hurt(e, SURF.dmg + (CREST.dmg[p.up.marin_crest - 1] if crest else 0.0), p.idx, "dash")
			g.add_fx("pop" if crest else "hit", e.x, e.y, p.fx)

func on_dash_end(g, p) -> void:
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	if p.up.bigwave >= 2:
		g.add_shot({"x": p.dash_to.x, "y": p.dash_to.y, "ang": dir.angle(), "sp": 240.0, "dmg": BIGWAVE.push, "r": 14.0, "pen": 99, "clear": 16.0,
			"life": 0.25, "owner": p.idx, "src": "dash", "draw": p.kit.draw_surf})
	if p.up.cleave > 0:
		for i in CLEAVE.n:
			var o: float = (i - (CLEAVE.n - 1) / 2.0) / ((CLEAVE.n - 1) / 2.0)
			g.add_shot(_harpoon(g, p, p.dash_to.x, p.dash_to.y, dir.angle() + o * CLEAVE.fan * 0.5, {"flat": CLEAVE.k, "src": "dash"}))

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	# 소용돌이
	for v in k.whirls:
		for j in 3:
			var a0: float = g.time * 7.0 + j * TAU / 3.0
			D.ring(c, Vector2(v.x, v.y), _whirl_r(p) * (0.45 + 0.25 * j), Color(0.5, 0.9, 1.0), clamp(v.t, 0.0, 1.0) * 0.7, a0, a0 + 2.2, 1.0)
	# 미늘: 박힌 적 위에 작은 점
	for b in k.barbs:
		var e = g._foe_by_id.get(b.id)
		if e: D.dot(c, Rect2(roundf(e.x) - 1.0 + (int(b.t * 50.0) % 5) - 2.0, roundf(e.y) - 1.0, 2, 2), Color(0.6, 1.0, 1.0))
	# 고래: 물빛 덩어리와 물보라 (그림 자원 대신 파도 시트를 크게)
	if not k.whale.is_empty():
		var wh: Dictionary = k.whale
		var sf: Dictionary = p.fx["marin-surf"]
		D.fx_rot(c, sf, D.loop_frame(g, sf), atan2(wh.dy, wh.dx) + PI / 2.0, wh.x, wh.y, Color(0.8, 1.0, 1.2), 3.0)
		D.ring(c, Vector2(wh.x, wh.y), WHALE.w / 2.0, Color(0.55, 0.95, 1.0), 0.6, 0.0, TAU, 2.0)
	if p.dash_t > 0.0:
		# 파도 타기: 진행 방향으로 돌린 파도가 발밑에서 밀어 준다. 끝나 갈수록 잦아든다
		var sf2: Dictionary = p.fx["marin-surf"]
		var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
		var at: Vector2 = Vector2(p.x, p.y + 10.0) + dir * 8.0   # 발치에서 조금 앞: 마루와 양 끝이 몸 밖으로 보이게
		var kk: float = g.dash_k(p)
		D.fx_rot(c, sf2, D.loop_frame(g, sf2), dir.angle() + PI / 2.0, at.x, at.y, Color(1, 1, 1, 1.0 - kk * kk * 0.6), 1.5 if p.up.bigwave > 0 else 1.0)
	# 해일: 뒤쪽 물결(느리고 어둡다)과 앞쪽 물마루 두 겹이 서로 반대로 흐른다. 썰물은 위아래를 뒤집는다
	var wv: Dictionary = p.fx["strip-tide"]
	for w in k.waves:
		if w.has("hw"):   # 좁은 파도: 돌진 파도 그림을 크게
			var sf3: Dictionary = p.fx["marin-surf"]
			D.fx_rot(c, sf3, D.loop_frame(g, sf3), 0.0, w.x, w.y + 8.0, Color(0.9, 1.05, 1.2), w.hw / 22.0)
			D.halo(g, Vector2(w.x - w.hw, w.y + 4.0), 0.0, w.hw * 2.0, 26.0, Color(0.3, 0.8, 1.0), 0.5)
			continue
		var dn: float = w.get("dir", -1.0)
		var at := Vector2(-4.0, w.y - 12.0) if dn < 0.0 else Vector2(C.W + 4.0, w.y + 32.0)
		var wa: float = 0.0 if dn < 0.0 else PI
		var up := Vector2(0, 7.0 * dn)
		D.strip(c, wv, at + up, wa, C.W + 8.0, 64.0, g.time * -34.0 + 60.0, Color(0.55, 0.75, 0.95, 0.7), true)
		D.strip(c, wv, at, wa, C.W + 8.0, 64.0, g.time * 58.0, Color.WHITE, true)
		D.halo(g, Vector2(-4.0, w.y - 2.0), 0.0, C.W + 8.0, 34.0, Color(0.3, 0.8, 1.0), 0.6)
	# 파도 부르기: 남은 파도 수만큼 발밑에 물결 호
	for i in k.calls: D.ring(c, Vector2(p.x, p.y + 10.0), 11.0 + i * 4.0, Color(0.5, 0.95, 1.0), 0.8, 0.5, PI - 0.5, 1.5)
	# 만조: 발밑에 물빛 점
	if k.spring > 0.0:
		for i in 6:
			D.dot(c, Rect2(roundf(p.x) - 5.0 + i * 2.0, roundf(p.y) + 14.0, 1, 1), Color(0.5, 0.95, 1.0, 0.9))
