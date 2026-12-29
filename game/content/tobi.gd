# 토비 — 눈토끼 배달부. 오로라 빙하 성채를 오가는 수다쟁이 우편 토끼 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 발이 빠르다. 달리는 동안 '기세'가 천천히 올라 편지를 더 빨리 던진다. 기세가 가득할 때 저속을 누르면
# 미끄러지며 멈춰 가방의 편지를 한꺼번에 쏟는다(기세는 0). 쏟는 순간은 자기 기체에서 정하고 상대에게 알린다 (on_kit). 대시하면 지나온 자리에 탄을 막는 얼음 결정이 솟는다.
# 이펙트: fx/dsrl/tobi-snow.js, tobi-crystal.js (pixelfx → assets/fx/).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const ICE := Color("bfe8ff")
const MAIL := Color("ff8a9a")

var id := "tobi"
var name := "토비"
var title := "눈토끼 배달부"
var asset := "tobi"
var color := Color("ff8a9a")
var unlock := true          # 차원석으로 해금
# 대시: 돌진. 눈보라를 일으키며 그 거리를 빠르게 달려 지나간다 (거리·시간은 cfg.gd 의 공용 값)
var dash := {"kind": "charge"}
# 눈뭉치 편지: 간격과 한 통의 피해. 기세가 가득하면 간격이 MOMENTUM 만큼 줄어든다 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const LETTER_GAP := 0.11
const LETTER_DMG := 6.6
const MOMENTUM := 0.2
# 기세가 오르고(달릴 때) 식는(멈췄을 때) 빠르기, 1초당. 처음부터 가득 차는 데 2.5초 (임시값)
const RISE := 0.4
const COOL := 0.35
# 미끄러지며 멈추기: 쏟는 편지 수, 한 통 피해, 미끄러지는 시간(그동안 저속보다 빠르게 움직인다),
# 한 번 가득 찬 뒤 쏟을 수 있는 기세의 아래 끝(잠깐 멈칫해도 기회를 잃지 않게) (임시값)
const SLIDE := {"n": 12, "dmg": 4.0, "t": 0.35, "keep": 0.7}
# 얼음 결정: 남는 시간, 막는 탄 수
const CRYSTAL_LIFE := 4.0
const CRYSTAL_GUARD := 3
# 눈사태: 눈덩이 수, 굴러 내려오는 데 걸리는 시간, 초당 피해
const AVALANCHE := {"n": 12, "spread": 1.6, "dps": 300.0}
# ── 고유 강화 수치 (전부 임시값)
const ADDR := {"step": 0.04, "max": 8, "turn": 6.0}                       # 수신인 지정: 연속 한 번에 +4%, 8번까지
const SNOWBALL := {"dmg": 110.0, "sp": 300.0, "splash": 30.0}              # 눈덩이 굴리기: 편지 대신 던지는 눈덩이
const REDELIVER := {"min": 0.5, "split": 0.7, "range": 200.0}             # 재배송: 넘친 피해 최소 50%, 2단계 두 통 70%씩
const WALL := {"life": 3.0, "guard": 8, "w": 6.0}                          # 얼음 벽
const POSTBOX := {"life": 6.0, "guard": 3, "rate": 3.0, "max": 9, "near": 26.0, "dmg": 1.2, "n": 3}   # 우체통
const FROST := {"life": 3.0, "w": 20.0, "slow": 0.5, "dps": 15.0, "n": 3, "rise": 1.5}  # 서리 길
const BIGBALL := {"r0": 24.0, "rmax": 56.0, "grow": 0.4, "sp": 110.0, "sp_hit": 70.0, "dps": 200.0, "pop": 80.0, "pull": 40.0}   # 큰 눈덩이
const MAILSTORM := {"t": 3.0, "rate": 36.0, "rate_full": 50.0, "dmg": 4.5, "spin": 2.0}   # 우편 대방출
const SNOWFIELD := {"life": 4.0, "guard": 6, "r": 12.0, "letters": 16}    # 설원
const ROLL := {"dmg": 24.0, "body": 10.0, "dist": 140.0, "sp": 260.0, "guard": 5, "ball_dmg": 20.0, "r": 9.0}   # 데굴데굴
const TAIL := {"life": 0.5, "w": 12.0, "back": 20.0, "guard": 8, "letters": 4, "dmg": 1.5}   # 눈보라 꼬리
const JOG := {"rise": 0.75}                                                 # 제자리 뜀박질: 저속 중 기세가 오르는 빠르기 배율
# ── 상점 카드 (extras)
# 우편 분류: 편지가 결정의 r 안을 지나면 두 통으로 갈라진다(사이 각 fan, 한 통 피해 k 배). 결정이 막는 탄은 guard 발이고, 다 막아도 녹을 때까지 남는다
const SORT := {"r": 14.0, "fan": 0.22, "k": 0.7, "guard": 1}
# 속달: 기세가 가득한 동안 편지 피해 +k(단계별)
const EXPRESS := [0.18, 0.3]
const FROSTBALL := {"half": 26.0, "mul": 1.3}                              # 진화 '서리 눈덩이': 터진 자리 서리 길 반길이, 눈덩이 피해 배율 (임시값)
var stats := {"speed": 176.0, "focus_speed": 80.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"배달 완료! 서명은 여기, 아 여기도, 그리고 여기!\"", "lose": "\"편지가 다 젖었네. ……다시 쓰면 돼. 반송은 없으니까.\""}
var info := {
	"world": "오로라 빙하 성채의 하늘",
	"intro": "빙하 성채와 아랫마을을 오가는 눈토끼 배달부. 말이 많고 발이 아주 빠르다. 하늘길이 온통 꼬여 편지가 닿지 않자, 균열을 막으러 용기를 내어 나섰다. 반송은 없다.",
	"trait": "달릴수록 기세가 올라 편지가 빨라진다. 기세가 가득하면 저속으로 멈추며 편지를 한꺼번에 쏟는다. 계속 달릴지, 지금 쏟을지 고른다.",
	"skills": [
		["기본 공격", "눈뭉치 편지. 쉬지 않고 던지며, 멀리 있는 적까지 따라간다. 달리는 동안에는 기세가 올라 더 빨리 던진다. 기세가 가득할 때 저속을 누르면 미끄러지며 멈춰 편지 %d통을 한꺼번에 쏟고, 기세는 처음부터 다시 찬다." % SLIDE.n],
		["보조", "얼음 결정. 대시로 돌진하면 떠난 자리에 결정이 솟아 닿는 탄을 막는다. 결정은 잠시 뒤 녹는다."],
		["버스트", "눈사태. 큰 눈덩이들이 화면 위에서 굴러 내려오며 탄을 덮어 지우고 적을 짓누른다."],
		["대시", "돌진. 눈보라를 일으키며 짧은 거리를 빠르게 달려 지나간다. 지나는 동안 무적이고, 떠난 자리에 얼음 결정을 남긴다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "addressee", "branch": "기본 · 변형", "name": "수신인 지정", "max": 1, "cat": "atk",
			"desc": func(_lv): return "편지가 처음 맞힌 적만 쫓는다. 연달아 닿을수록 +%d%%씩 (최대 +%d%%)." % [roundi(ADDR.step * 100), roundi(ADDR.step * ADDR.max * 100)]},
		{"id": "snowball", "branch": "기본 · 변형", "name": "눈덩이 굴리기", "max": 1, "cat": "atk",
			"desc": func(_lv): return "기세와 함께 머리 위 눈덩이가 커진다. 멈추며 쏟을 때 편지 대신 눈덩이를 던져 %d 피해, 둘레에 절반." % SNOWBALL.dmg},
		{"id": "redeliver", "branch": "기본", "name": "재배송", "max": 2, "cat": "atk",
			"desc": func(lv): return "적을 쓰러뜨린 편지가 넘친 피해로 다음 적에게 간다." if lv < 2 else "다시 가는 편지가 두 통으로 나뉘어 서로 다른 적을 쫓는다."},
		{"id": "icewall", "branch": "보조 · 변형", "name": "얼음 벽", "max": 1, "cat": "def", "excl": ["postbox", "tobi_sort"],
			"desc": func(_lv): return "결정 대신 대시한 길 전체에 얼음 벽이 %d초 선다. 탄 %d발까지 막는다." % [WALL.life, WALL.guard]},
		{"id": "postbox", "branch": "보조 · 변형", "name": "우체통", "max": 1, "cat": "atk", "excl": ["icewall", "tobi_sort"],
			"desc": func(_lv): return "결정 대신 우체통이 선다. 편지가 초당 %d통 쌓이고, 토비가 다가가면 한꺼번에 발송." % POSTBOX.rate},
		{"id": "frostpath", "branch": "보조", "name": "서리 길", "max": 2, "cat": "atk",
			"desc": func(lv): return ("대시한 길이 %d초 얼어, 그 위 적은 느려지고 초당 %d 피해." % [FROST.life, FROST.dps]) if lv < 2 else "서리 길 위에서는 서 있어도 기세가 %.1f배로 차고, 결정·벽·우체통이 녹지 않는다." % FROST.rise},
		{"id": "bigball", "branch": "버스트 · 변형", "name": "큰 눈덩이", "max": 1, "cat": "atk", "excl": ["mailstorm"],
			"desc": func(_lv): return "거대한 눈덩이 하나가 위로 굴러가며 탄을 휘말아 커진다. 끝에서 터진다."},
		{"id": "mailstorm", "branch": "버스트 · 변형", "name": "우편 대방출", "max": 1, "cat": "atk", "excl": ["bigball"],
			"desc": func(_lv): return "%d초 동안 편지를 사방으로 쏟는다. 초당 %d통, 기세가 가득하면 %d통." % [MAILSTORM.t, MAILSTORM.rate, MAILSTORM.rate_full]},
		{"id": "snowfield", "branch": "버스트", "name": "설원", "max": 2, "cat": "util",
			"desc": func(lv): return ("버스트가 지나간 자리에 눈이 %d초 쌓여 탄을 막는다." % SNOWFIELD.life) if lv < 2 else ("눈이 녹을 때 편지 %d통으로 뭉쳐 적을 쫓는다." % SNOWFIELD.letters)},
		{"id": "rolling", "branch": "대시 · 변형", "name": "데굴데굴", "max": 1, "cat": "atk",
			"desc": func(_lv): return "몸을 말아 돌진해 닿은 적에게 %d. 끝나면 눈덩이가 앞으로 굴러가 탄을 지우고 적에게 %d." % [ROLL.dmg, ROLL.ball_dmg]},
		{"id": "blizzardtail", "branch": "대시", "name": "눈보라 꼬리", "max": 2, "cat": "util",
			"desc": func(lv): return ("돌진한 길에 눈보라가 %.1f초 남아 탄 %d발까지 지운다." % [TAIL.life, TAIL.guard]) if lv < 2 else ("눈보라가 가라앉으며 편지 %d통이 되어 적을 쫓는다." % TAIL.letters)},
		{"id": "jog", "branch": "특성 · 변형", "name": "제자리 뜀박질", "max": 1, "cat": "atk",
			"desc": func(_lv): return "저속 중에도 제자리에서 뛰어 기세가 끝까지 찬다(조금 느리게). 저속을 다시 누르면 또 쏟는다."},
		# 진화: 눈덩이 굴리기와 서리 길을 모두 최대로 모으면 나온다
		{"id": "evo_tobi", "branch": "진화", "cat": "atk", "name": "서리 눈덩이", "max": 1, "evo": ["snowball", "frostpath"],
			"desc": func(_lv): return "눈덩이가 %d%% 더 세고, 터진 자리에 서리 길이 깔려 적을 느리게 하고 피해를 준다." % roundi((FROSTBALL.mul - 1.0) * 100)},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "tobi_sort", "branch": "보조 · 변형", "name": "우편 분류", "max": 1, "cat": "atk", "excl": ["icewall", "postbox"],
			"desc": func(_lv): return "편지가 얼음 결정을 지나면 두 통으로 나뉜다(한 통 피해 %.1f배). 결정은 탄을 %d발만 막지만 녹을 때까지 남는다." % [SORT.k, SORT.guard]},
		{"id": "tobi_express", "branch": "기본", "name": "속달", "max": 2, "cat": "atk",
			"desc": func(lv): return "기세가 가득한 동안 편지 피해 +%d%%. 쏟으면 다시 찰 때까지 없다." % roundi(EXPRESS[lv - 1] * 100.0)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "n": 0, "vol": 0, "side": 1, "mom": 0.0, "last": Vector2(p.x, p.y), "crystals": [], "balls": [], "spray": [],
		"addr": -1, "streak": 0, "slide": 0.0, "full": false, "was_focus": false, "redo": [], "wall": {}, "boxes": [], "frost": [], "big": {},
		"storm": 0.0, "storm_t": 0.0, "storm_cd": 0.0, "cells": [], "rolled": {}, "rolls": [], "tails": [], "frozen": false}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_snow = func(c, s):   # 크게 던지는 눈덩이는 네 배로 곱게 구운 그림(tobi-snow-big)
		var sc: float = s.get("sc", 1.0)
		var big: bool = sc > 1.4
		var sh: Dictionary = fxs["tobi-snow-big" if big else "tobi-snow"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, sc / 4.0 if big else sc)
	# 편지 명중: 수신인 지정과 재배송 (on_hit 은 피해 전에 불린다. s.dmg 를 바꾸면 이번 피해가 바뀐다)
	k.letter_hit = func(s, e):
		if p.up.addressee > 0 and s.get("src", "") == "main":
			if k.addr < 0 or not g._foe_by_id.has(k.addr):
				k.addr = e.id
				k.streak = k.streak / 2
			if e.id == k.addr:
				k.streak = mini(k.streak + 1, ADDR.max)
				s.dmg *= 1.0 + ADDR.step * k.streak
		if p.up.redeliver > 0 and not s.get("re", false) and not e.boss:
			var real: float = s.dmg * p.mods.dmg
			if real >= e.hp:
				s.re = true
				s.pen = s.get("pen", 0) + 1     # 엔진이 이 적을 꿰뚫은 것으로 치고 편지는 남는다
				s.redo = max(real - e.hp, s.dmg * p.mods.dmg * REDELIVER.min) / p.mods.dmg
				k.redo.append(s)
	# 던진 눈덩이: 맞은 적에게 전부, 둘레 적에게 절반
	k.snow_hit = func(s, e):
		g.add_fx("pop", s.x, s.y, p.fx)
		# 서리 눈덩이: 터진 자리에 가로로 서리 길 (서리 길 강화의 피해·감속을 그대로 쓴다)
		if p.up.get("evo_tobi", 0) > 0:
			k.frost.append({"a": Vector2(e.x - FROSTBALL.half, e.y), "b": Vector2(e.x + FROSTBALL.half, e.y), "t": 0.0})
			if k.frost.size() > FROST.n + 1: k.frost.pop_front()
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < SNOWBALL.splash + f.r: g.hurt(f, s.dmg * 0.5, p.idx, "sub")

func _letter(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 470.0, "dmg": LETTER_DMG, "r": 4.0, "turn": 4.5, "range": 360.0,
		"seed": k.n % 6, "owner": p.idx, "draw": k.draw_snow, "src": "main", "on_hit": k.letter_hit}
	if p.up.addressee > 0 and k.addr >= 0 and g._foe_by_id.has(k.addr):
		s.lock = k.addr
		s.turn = ADDR.turn
	s.merge(o, true)
	return s

## 편지 n 통을 부채꼴로 띄운다 (우체통·설원·눈보라 꼬리)
func _fan(g, p, x: float, y: float, n: int, o := {}) -> void:
	for i in n:
		var a: float = UP + (i - (n - 1) / 2.0) * min(0.4, 2.4 / max(n, 1))
		g.add_shot(_letter(g, p, x, y, a, o))

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 서리 길 2단계: 토비가 서리 길 위에 있으면 기세가 빨리 차고, 결정·벽·우체통이 녹지 않는다
	k.frozen = false
	if p.up.frostpath >= 2:
		for fr in k.frost:
			if _seg_d(Vector2(p.x, p.y), fr.a, fr.b) < FROST.w * 0.5 + 4.0: k.frozen = true
	var age: float = 0.0 if k.frozen else dt
	# 기세: 움직인 빠르기로 오르고, 멈추면 천천히 식는다
	var here := Vector2(p.x, p.y)
	var v: float = here.distance_to(k.last) / max(dt, 0.0001)
	k.last = here
	if p.dash_t <= 0.0:
		var want: float = clamp(v / (p.def.stats.speed * 0.6), 0.0, 1.0)
		var rise := RISE
		if k.frozen:
			want = 1.0
			rise *= FROST.rise
		elif p.up.jog > 0 and p.focus_in:
			want = 1.0
			rise *= JOG.rise
		k.mom = move_toward(k.mom, want, dt * (rise if want > k.mom else COOL))
	if k.mom >= 0.99: k.full = true
	elif k.mom < SLIDE.keep: k.full = false
	# 미끄러지며 멈추기: 기세가 가득할 때 저속을 새로 누르면 쏟는다. 자기 기체에서 정하고 상대에게 알린다
	if p.local and p.focus_in and not k.was_focus and k.full and p.firing:
		g.kit_tell(p, ["d"])
		_dump(g, p)
	k.was_focus = p.focus_in
	# 미끄러지는 동안은 달리던 빠르기에서 저속으로 서서히 준다. 저속을 놓으면 바로 끝난다
	k.slide = max(0.0, k.slide - dt) if p.focus_in or not p.local else 0.0
	p.kit_sp = lerp(1.0, p.def.stats.speed / p.def.stats.focus_speed, k.slide / SLIDE.t) if p.focus_in else 1.0
	if k.slide > 0.0:
		k.spray.append({"x": p.x + g.vrng.randf_range(-8.0, 8.0), "y": p.y + 20.0, "vx": g.vrng.randf_range(-60.0, 60.0), "vy": g.vrng.randf_range(-50.0, -10.0), "t": 0.0, "seed": g.vrng.randi() % 6})
	# 메인 샷: 눈뭉치 편지. 양손을 번갈아 던진다
	k.fire_cd -= dt * (1.0 + MOMENTUM * k.mom)
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += LETTER_GAP * p.mods.rate
		k.vol += 1
		k.side = -k.side
		var ls: Dictionary = _letter(g, p, p.x + k.side * 7.0, p.y - 12.0, UP + k.side * (0.03 if p.focus_in else 0.12))
		if p.up.tobi_express > 0 and k.full:
			ls.dmg *= 1.0 + EXPRESS[p.up.tobi_express - 1]
			ls.sc = 1.35
			ls.sp = 540.0
		g.add_shot(ls)
	if p.up.tobi_sort > 0 and not k.crystals.is_empty(): _sort_mail(g, p)
	# 재배송: 적을 쓰러뜨린 편지가 넘친 피해를 싣고 다음 적에게
	for s in k.redo:
		if s.dead: continue
		var tg: Array = _near_two(g, s.x, s.y)
		if tg.is_empty(): continue
		var o := {"re": true, "turn": 8.0, "range": REDELIVER.range, "life": 1.2, "sc": 1.2}
		s.merge(o, true)
		s.t = 0.0
		s.dmg = s.redo
		s.lock = tg[0].id
		s.erase("on_hit")
		if p.up.redeliver >= 2:
			s.dmg = s.redo * REDELIVER.split
			s.ang -= 0.5
			var s2: Dictionary = _letter(g, p, s.x, s.y, s.ang + 1.0, o)
			s2.dmg = s.dmg
			s2.lock = tg[tg.size() - 1].id
			s2.erase("on_hit")
			g.add_shot(s2)
	k.redo.clear()
	# 얼음 결정 (또는 우체통·얼음 벽): 닿는 탄을 막는다
	for cr in k.crystals:
		cr.t += age
		_guard_circle(g, cr, 9.0)
	k.crystals = k.crystals.filter(func(cr):
		var on: bool = cr.t < cr.life and (cr.guard > 0 or p.up.tobi_sort > 0)
		if not on: g.add_fx("hit", cr.x, cr.y, p.fx)
		return on)
	_update_wall(g, p, k, age)
	_update_boxes(g, p, k, dt, age)
	# 서리 길: 그 위의 적이 느려지고 언다
	for fr in k.frost:
		fr.t += dt
		for e in g.foes:
			if e.dead or _seg_d(Vector2(e.x, e.y), fr.a, fr.b) > FROST.w * 0.5 + e.r: continue
			if e.slow_t < 0.1: g.slow(e, 0.3, FROST.slow)
			g.hurt(e, FROST.dps * dt, p.idx, "sub")
	k.frost = k.frost.filter(func(fr): return fr.t < FROST.life)
	_update_burst(g, p, k, dt)
	_update_dash_fx(g, p, k, dt)

## 우편 분류: 결정을 지나는 편지가 두 통으로 갈라진다 (한 편지는 한 번만)
func _sort_mail(g, p) -> void:
	var k: Dictionary = p.kit
	var more: Array = []
	for s in g.shots:
		if s.dead or s.owner != p.idx or s.src != "main" or s.get("sorted", false) or s.get("re", false) or s.get("draw") != k.draw_snow: continue
		for cr in k.crystals:
			if Vector2(s.x - cr.x, s.y - cr.y).length() > SORT.r: continue
			s.sorted = true
			s.dmg *= SORT.k
			var s2: Dictionary = _letter(g, p, s.x, s.y, s.ang + SORT.fan, {"dmg": s.dmg, "sc": s.get("sc", 1.0), "sp": s.sp, "sorted": true})
			s.ang -= SORT.fan
			more.append(s2)
			cr.flash = 0.06
			break
	for s2 in more: g.add_shot(s2)

## 가방의 편지를 한꺼번에 쏟는다 (눈덩이 굴리기면 큰 눈덩이 하나). 기세는 0이 된다
func _dump(g, p) -> void:
	var k: Dictionary = p.kit
	k.mom = 0.0
	k.full = false
	k.slide = SLIDE.t
	g.add_fx("hit", p.x, p.y - 10.0, p.fx)
	g.sfx("dash", 0.05, 0.8)
	if p.up.snowball > 0:
		var evo: bool = p.up.get("evo_tobi", 0) > 0
		g.add_shot(_letter(g, p, p.x, p.y - 28.0, UP, {"dmg": SNOWBALL.dmg * (FROSTBALL.mul if evo else 1.0), "sp": SNOWBALL.sp, "turn": 2.5, "range": 400.0, "r": 16.0,
			"sc": 4.0, "on_hit": k.snow_hit, "src": "sub", "lock": -1}))
	else: _fan(g, p, p.x, p.y - 12.0, SLIDE.n, {"dmg": SLIDE.dmg, "turn": 6.0, "range": 420.0, "src": "sub", "sc": 1.3})

## 상대 화면의 토비가 편지를 쏟았다
func on_kit(g, p, d: Array) -> void:
	if d[0] == "d": _dump(g, p)

## 가까운 적 둘 (하나뿐이면 하나)
func _near_two(g, x: float, y: float) -> Array:
	var l: Array = []
	for e in g.foes:
		if e.dead or e.y < -4.0: continue
		var d: float = Vector2(e.x - x, e.y - y).length()
		if d < REDELIVER.range: l.append([d, e])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, 2).map(func(a): return a[1])

static func _seg_d(q: Vector2, a: Vector2, b: Vector2) -> float:
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))

## 둥근 막이: 닿는 탄을 guard 발까지 막는다
func _guard_circle(g, o: Dictionary, rad: float) -> void:
	o.flash = max(0.0, o.get("flash", 0.0) - g.dt)
	if o.guard <= 0: return
	for b in g.bul:
		if b.dead or Vector2(b.x - o.x, b.y - o.y).length() > b.b.r + rad: continue
		g.block_bullet(b)
		o.guard -= 1
		o.flash = 0.1
		if o.guard <= 0: break

func _update_wall(g, p, k: Dictionary, age: float) -> void:
	var w: Dictionary = k.wall
	if w.is_empty(): return
	w.t += age
	w.flash = max(0.0, w.flash - g.dt)
	for b in g.bul:
		if w.guard <= 0: break
		if b.dead or _seg_d(Vector2(b.x, b.y), w.a, w.b) > b.b.r + WALL.w * 0.5: continue
		g.block_bullet(b)
		w.guard -= 1
		w.flash = 0.1
	if w.t >= w.life or w.guard <= 0:
		for i in 3: g.add_fx("hit", w.a.lerp(w.b, i / 2.0).x, w.a.lerp(w.b, i / 2.0).y, p.fx)
		k.wall = {}

func _update_boxes(g, p, k: Dictionary, dt: float, age: float) -> void:
	for bx in k.boxes:
		bx.t += age
		bx.acc = min(float(POSTBOX.max), bx.acc + POSTBOX.rate * dt)
		_guard_circle(g, bx, 10.0)
		var n: int = int(bx.acc)
		var gone: bool = bx.t >= bx.life or bx.guard <= 0
		if n > 0 and (gone or Vector2(p.x - bx.x, p.y - bx.y).length() < POSTBOX.near):
			bx.acc -= n
			_fan(g, p, bx.x, bx.y - 8.0, n, {"dmg": LETTER_DMG * POSTBOX.dmg, "turn": 6.0, "range": 400.0, "src": "sub", "sc": 1.2})
			g.add_fx("hit", bx.x, bx.y - 8.0, p.fx)
	k.boxes = k.boxes.filter(func(bx): return bx.t < bx.life and bx.guard > 0)

func _update_burst(g, p, k: Dictionary, dt: float) -> void:
	# 눈사태: 굴러 내려오는 눈덩이
	for bl in k.balls:
		bl.t += dt
		if bl.t < 0.0: continue
		bl.y += bl.sp * dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - bl.x, b.y - bl.y).length() < bl.r + b.b.r + 4.0: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - bl.x, e.y - bl.y).length() < bl.r + e.r: g.hurt(e, AVALANCHE.dps * dt, p.idx, "burst")
	k.balls = k.balls.filter(func(bl): return bl.y < g.H + 40.0)
	# 큰 눈덩이: 위로 굴러가며 탄을 휘말아 커진다. 토비의 좌우 이동을 절반만큼 따라간다
	var bg: Dictionary = k.big
	if not bg.is_empty():
		bg.x = clamp(bg.x + (p.x - bg.px) * 0.5, 0.0, g.W)
		bg.px = p.x
		var touching := false
		for e in g.foes:
			if e.dead or Vector2(e.x - bg.x, e.y - bg.y).length() > bg.r + e.r: continue
			touching = true
			g.hurt(e, BIGBALL.dps * dt, p.idx, "burst")
			if g.auth and not e.boss:
				e.x = move_toward(e.x, bg.x, BIGBALL.pull * dt)
				e.y = move_toward(e.y, bg.y, BIGBALL.pull * dt)
		bg.y -= (BIGBALL.sp_hit if touching else BIGBALL.sp) / p.mods.bdur * dt
		for b in g.bul:
			if not b.dead and Vector2(b.x - bg.x, b.y - bg.y).length() < bg.r + b.b.r:
				g.block_bullet(b)
				bg.r = min(BIGBALL.rmax, bg.r + BIGBALL.grow)
		if p.up.snowfield > 0 and bg.last.distance_to(Vector2(bg.x, bg.y)) > 32.0:
			bg.last = Vector2(bg.x, bg.y)
			_cell(k, bg.x, bg.y, bg.r * 0.6)
		bg.spin += dt * 4.0
		if bg.y - bg.r * 0.5 < 0.0:
			var rr: float = bg.r * 1.5
			for e in g.foes:
				if not e.dead and Vector2(e.x - bg.x, e.y - bg.y).length() < rr + e.r: g.hurt(e, BIGBALL.pop, p.idx, "burst")
			for b in g.bul:
				if not b.dead and Vector2(b.x - bg.x, b.y - bg.y).length() < rr: g.block_bullet(b)
			g.add_fx("burst", bg.x, max(bg.y, 10.0), p.fx)
			g.shake = 0.2
			k.big = {}
	# 우편 대방출: 둘레로 돌아가며 편지를 쏟는다 (각도는 경과 시간으로 정해 양쪽이 같다)
	if k.storm > 0.0:
		k.storm -= dt
		k.storm_t += dt
		k.storm_cd -= dt
		while k.storm_cd <= 0.0:
			k.storm_cd += 1.0 / (MAILSTORM.rate_full if k.mom >= 0.9 else MAILSTORM.rate)
			var a: float = k.storm_t * MAILSTORM.spin * TAU
			g.add_shot(_letter(g, p, p.x + cos(a) * 8.0, p.y + sin(a) * 8.0, a, {"dmg": MAILSTORM.dmg, "turn": 7.0, "range": 400.0, "clear": 5.0,
				"src": "burst", "life": 2.0, "lock": -1}))
	# 설원: 쌓인 눈이 탄을 막고, 2단계는 녹을 때 편지로 뭉친다
	for ce in k.cells:
		ce.t += dt
		if ce.t < 0.0: continue
		_guard_circle(g, ce, ce.r)
	var melt: Array = k.cells.filter(func(ce): return ce.t >= SNOWFIELD.life)
	if not melt.is_empty():
		k.cells = k.cells.filter(func(ce): return ce.t < SNOWFIELD.life)
		if p.up.snowfield >= 2:
			var each: int = ceili(float(SNOWFIELD.letters) / max(1, k.cell_n))
			for ce in melt:
				var n: int = mini(each, k.cell_left)
				k.cell_left -= n
				if n > 0: _fan(g, p, ce.x, ce.y, n, {"turn": 6.0, "range": 400.0, "src": "burst", "lock": -1})

func _cell(k: Dictionary, x: float, y: float, r: float, delay := 0.0) -> void:
	k.cells.append({"x": x, "y": y, "r": max(r, 8.0), "t": -delay, "guard": SNOWFIELD.guard, "flash": 0.0})

func _update_dash_fx(g, p, k: Dictionary, dt: float) -> void:
	# 데굴데굴: 돌진이 끝나고 앞으로 굴러가는 눈덩이
	for rl in k.rolls:
		var step: float = ROLL.sp * dt
		rl.x += rl.dir.x * step
		rl.y += rl.dir.y * step
		rl.d += step
		rl.spin += dt * 12.0
		_guard_circle(g, rl, ROLL.r)
		for e in g.foes:
			if e.dead or rl.hit.has(e.id) or Vector2(e.x - rl.x, e.y - rl.y).length() > ROLL.r + e.r: continue
			rl.hit[e.id] = true
			g.hurt(e, ROLL.ball_dmg, p.idx, "dash")
			g.add_fx("hit", rl.x, rl.y, p.fx)
	k.rolls = k.rolls.filter(func(rl):
		if rl.d >= ROLL.dist: g.add_fx("pop", rl.x, rl.y, p.fx)
		return rl.d < ROLL.dist and rl.x > -10.0 and rl.x < g.W + 10.0 and rl.y > -10.0 and rl.y < g.H + 10.0)
	# 눈보라 꼬리: 돌진한 길에 잠깐 남아 탄을 지운다. 2단계는 가라앉으며 편지가 된다
	for tl in k.tails:
		tl.t += dt
		for b in g.bul:
			if tl.guard <= 0: break
			if b.dead or _seg_d(Vector2(b.x, b.y), tl.a, tl.b) > b.b.r + TAIL.w: continue
			g.block_bullet(b)
			tl.guard -= 1
		if tl.t >= TAIL.life and p.up.blizzardtail >= 2:
			var m: Vector2 = tl.a.lerp(tl.b, 0.5)
			_fan(g, p, m.x, m.y, TAIL.letters, {"dmg": LETTER_DMG * TAIL.dmg, "turn": 7.0, "range": 400.0, "src": "dash", "sc": 1.2, "lock": -1})
	k.tails = k.tails.filter(func(tl): return tl.t < TAIL.life)
	# 돌진 눈보라: 그림만
	for sp in k.spray:
		sp.t += dt
		sp.x += sp.vx * dt
		sp.y += sp.vy * dt
	k.spray = k.spray.filter(func(sp): return sp.t < 0.4)

## 버스트: 눈사태(기본) · 큰 눈덩이 · 우편 대방출. 처음에 둘레 탄을 지우는 고리는 모두 같다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 420.0, 0.35)
	g.shake = 0.35
	k.cells.clear()
	if p.up.bigball > 0:
		k.big = {"x": p.x, "y": p.y - 30.0, "px": p.x, "r": BIGBALL.r0, "spin": 0.0, "last": Vector2(p.x, p.y - 30.0)}
		if p.up.snowfield > 0: _cell(k, p.x, p.y - 30.0, BIGBALL.r0 * 0.6)
	elif p.up.mailstorm > 0:
		k.storm = MAILSTORM.t * p.mods.bdur
		k.storm_t = 0.0
		k.storm_cd = 0.0
		if p.up.snowfield > 0:
			for i in 6: _cell(k, p.x + cos(TAU * i / 6.0) * 36.0, p.y + sin(TAU * i / 6.0) * 36.0, 16.0)
	else:
		var n: int = AVALANCHE.n
		var spread: float = AVALANCHE.spread * p.mods.bdur
		# 가로 칸을 고르게 섞어 쓴다 (칸 번호에 서로소를 곱해 차례를 섞는다: 무작위 없이 겹치지 않게)
		for i in n:
			var col: int = (i * 7) % n
			var x: float = 14.0 + (g.W - 28.0) * (col + 0.5) / n
			var delay: float = i * spread / n
			k.balls.append({"x": x, "y": -30.0, "t": -delay, "sp": 300.0 + 40.0 * (i % 3), "r": 15.0, "seed": i % 6})
			# 설원: 눈덩이가 지나간 줄의 아래쪽에 눈이 쌓인다 (눈덩이가 닿을 즈음부터)
			if p.up.snowfield > 0:
				for yy in [g.H * 0.72, g.H * 0.86]: _cell(k, x, yy, SNOWFIELD.r, delay + yy / 320.0)
	k.cell_n = k.cells.size()
	k.cell_left = SNOWFIELD.letters

## 대시: 떠난 자리에 얼음 결정 (또는 우체통·얼음 벽), 지나온 길에 서리.
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.rolled = {}
	var a: Vector2 = p.dash_from
	var b: Vector2 = p.dash_to
	if p.up.icewall > 0:
		k.wall = {"a": a, "b": b, "t": 0.0, "life": WALL.life, "guard": WALL.guard, "flash": 0.0}
	elif p.up.postbox > 0:
		k.boxes.append({"x": a.x, "y": a.y - 4.0, "t": 0.0, "life": POSTBOX.life, "guard": POSTBOX.guard, "acc": 0.0, "flash": 0.0})
		if k.boxes.size() > POSTBOX.n:
			var old: Dictionary = k.boxes.pop_front()
			old.t = old.life     # 가장 오래된 우체통은 남은 편지를 보내고 사라진다
			k.boxes.push_front(old)
	else:
		k.crystals.append({"x": a.x, "y": a.y - 4.0, "t": 0.0, "life": CRYSTAL_LIFE, "guard": SORT.guard if p.up.tobi_sort > 0 else CRYSTAL_GUARD, "flash": 0.0})
		if k.crystals.size() > 8: k.crystals = k.crystals.slice(k.crystals.size() - 8)
	g.add_fx("hit", a.x, a.y, p.fx)
	if p.up.frostpath > 0:
		k.frost.append({"a": a, "b": b, "t": 0.0})
		if k.frost.size() > FROST.n: k.frost.pop_front()

## 돌진하는 동안: 발밑에서 눈보라가 뒤로 흩날린다 (그림만, vrng). 데굴데굴이면 몸에 닿은 적을 친다
func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	if p.up.rolling > 0:
		var body: Vector2 = g.dash_at(p, kk)
		for e in g.foes:
			if e.dead or k.rolled.has(e.id) or Vector2(e.x - body.x, e.y - body.y).length() > ROLL.body + e.r: continue
			k.rolled[e.id] = true
			g.hurt(e, ROLL.dmg, p.idx, "dash")
			g.add_fx("hit", e.x, e.y, p.fx)
	var back: Vector2 = (p.dash_from - p.dash_to).normalized()
	for i in 2:
		var side: Vector2 = Vector2(-back.y, back.x) * g.vrng.randf_range(-7.0, 7.0)
		var v: Vector2 = back * g.vrng.randf_range(30.0, 90.0) + side * 3.0
		k.spray.append({"x": p.x + side.x, "y": p.y + 8.0 + side.y, "vx": v.x, "vy": v.y, "t": 0.0, "seed": g.vrng.randi() % 6})
	if k.spray.size() > 40: k.spray = k.spray.slice(k.spray.size() - 40)

func on_dash_end(_g, p) -> void:
	var k: Dictionary = p.kit
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	if dir == Vector2.ZERO: dir = Vector2.UP
	if p.up.rolling > 0:
		k.rolls.append({"x": p.dash_to.x + dir.x * 6.0, "y": p.dash_to.y + dir.y * 6.0, "dir": dir, "d": 0.0, "guard": ROLL.guard, "hit": {}, "spin": 0.0, "flash": 0.0})
	if p.up.blizzardtail > 0:
		k.tails.append({"a": p.dash_from - dir * TAIL.back, "b": p.dash_to, "t": 0.0, "guard": TAIL.guard})

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var snow: Dictionary = p.fx["tobi-snow"]
	var big: Dictionary = p.fx["tobi-snow-big"]   # 네 배로 곱게 구운 큰 눈덩이
	# 서리 길: 얼어붙은 띠
	for fr in k.frost:
		var a: float = clamp((FROST.life - fr.t) * 2.0, 0.0, 1.0)
		c.draw_line(fr.a, fr.b, D.tc(Color(ICE, 0.16 * a)), FROST.w)
		D.streak(c, fr.a, fr.b, ICE, 0.35 * a, 1.0)
	# 설원: 쌓인 눈
	for ce in k.cells:
		if ce.t < 0.0: continue
		var a2: float = clamp(ce.t * 4.0, 0.0, 1.0) * clamp((SNOWFIELD.life - ce.t) * 2.0, 0.0, 1.0)
		c.draw_circle(Vector2(ce.x, ce.y), ce.r, Color(1, 1, 1, 0.14 * a2))
		D.ring(c, Vector2(ce.x, ce.y), ce.r, ICE, (0.5 if ce.flash > 0.0 else 0.25) * a2, 0.0, TAU, 1.0)
	# 눈보라 꼬리
	for tl in k.tails:
		var a3: float = 1.0 - tl.t / TAIL.life
		c.draw_line(tl.a, tl.b, Color(1, 1, 1, 0.12 * a3), TAIL.w * 2.0)
		for i in 5:
			var q: Vector2 = tl.a.lerp(tl.b, (i + 0.5) / 5.0)
			D.fx_frame(c, snow, (i + int(g.time * 10.0)) % snow.n, q.x, q.y, 0.7, Color(1, 1, 1, 0.6 * a3))
	for sp in k.spray:
		var a4: float = 1.0 - sp.t / 0.4
		D.fx_frame(c, snow, sp.seed % snow.n, sp.x, sp.y, 0.5 + 0.5 * a4, Color(1, 1, 1, a4))
	# 얼음 결정
	var cf: Dictionary = p.fx["tobi-crystal"]
	for cr in k.crystals:
		if cr.life - cr.t < 0.8 and int(g.time * 12.0) % 2 == 0: continue
		var m := Color(1.6, 1.6, 1.6) if cr.flash > 0.0 else Color.WHITE
		D.fx_frame(c, cf, D.loop_frame(g, cf, int(cr.x) % 7), cr.x, cr.y, 1.0, m)
	# 얼음 벽: 결정을 줄지어 세운 벽
	var w: Dictionary = k.wall
	if not w.is_empty() and not (w.life - w.t < 0.8 and int(g.time * 12.0) % 2 == 0):
		c.draw_line(w.a, w.b, D.tc(Color(ICE, 0.35)), WALL.w)
		D.streak(c, w.a, w.b, ICE, 1.0 if w.flash > 0.0 else 0.6, 1.5)
		var n: int = maxi(2, int(w.a.distance_to(w.b) / 14.0))
		for i in n + 1:
			var q2: Vector2 = w.a.lerp(w.b, i / float(n))
			D.fx_frame(c, cf, D.loop_frame(g, cf, i), q2.x, q2.y, 0.6, Color(1.4, 1.4, 1.4) if w.flash > 0.0 else Color.WHITE)
	# 우체통: 빨간 통 위에 쌓인 편지 수
	for bx in k.boxes:
		if bx.life - bx.t < 0.8 and int(g.time * 12.0) % 2 == 0: continue
		var body := Rect2(bx.x - 4.0, bx.y - 8.0, 8.0, 12.0)
		c.draw_rect(body.grow(1.0), D.tc(Color("5a1a2a")))
		c.draw_rect(body, D.tc(Color("ffffff")) if bx.flash > 0.0 else D.tc(MAIL))
		c.draw_rect(Rect2(bx.x - 3.0, bx.y - 5.0, 6.0, 1.0), D.tc(Color("5a1a2a")))
		for i in int(bx.acc):
			D.dot(c, Rect2(bx.x - 9.0 + (i % 5) * 4.0, bx.y - 13.0 - (i / 5) * 3.0, 2.0, 2.0), Color.WHITE)
	# 눈사태 · 큰 눈덩이 · 데굴데굴: 편지 그림을 크게 굴린다
	for bl in k.balls:
		if bl.t < 0.0: continue
		D.fx_rot(c, big, D.loop_frame(g, big, bl.seed), PI / 2.0, bl.x, bl.y, Color.WHITE, bl.r / 16.0)
	if not k.big.is_empty():
		D.ring(c, Vector2(k.big.x, k.big.y), k.big.r, ICE, 0.5, 0.0, TAU, 1.5)
		D.fx_rot(c, big, D.loop_frame(g, big), k.big.spin, k.big.x, k.big.y, Color.WHITE, k.big.r / 16.0)
	for rl in k.rolls:
		D.fx_rot(c, big, D.loop_frame(g, big, 2), rl.spin, rl.x, rl.y, Color.WHITE, ROLL.r / 16.0)
	# 데굴데굴 돌진: 몸을 감싼 눈 고리
	if p.dash_t > 0.0 and p.up.rolling > 0:
		D.ring(c, Vector2(p.x, p.y), ROLL.body + 2.0, ICE, 0.8, g.time * 20.0, g.time * 20.0 + PI * 1.4, 2.0)
	# 우편 대방출: 둘레를 도는 편지 고리
	if k.storm > 0.0:
		D.ring(c, Vector2(p.x, p.y), 16.0, MAIL, 0.6, k.storm_t * TAU * 2.0, k.storm_t * TAU * 2.0 + PI, 1.5)
	# 눈덩이 굴리기: 머리 위에서 커지는 눈덩이
	if p.up.snowball > 0 and k.mom > 0.1:
		var f: float = k.mom
		D.fx_rot(c, big, D.loop_frame(g, big, 3), g.time * 3.0, p.x, p.y - 22.0 - 6.0 * f, Color(1, 1, 1, 0.5 + 0.5 * f), (0.8 + 2.5 * f) / 4.0)
	# 수신인: 머리 위 우표
	if p.up.addressee > 0 and k.addr >= 0 and g._foe_by_id.has(k.addr):
		var e = g._foe_by_id[k.addr]
		var st := Rect2(e.x - 3.0, e.y - e.r - 10.0, 6.0, 7.0)
		c.draw_rect(st.grow(1.0), Color.WHITE)
		c.draw_rect(st, D.tc(MAIL))
		for i in mini(k.streak, ADDR.max):
			D.dot(c, Rect2(e.x - 8.0 + i * 2.0, e.y - e.r - 13.0, 1.0, 1.0), ICE)
	# 기세: 발밑의 하늘빛 호 (제자리 뜀박질 중이면 통통 튄다)
	if k.mom > 0.05:
		var hop: float = abs(sin(g.time * 14.0)) * 2.0 if (p.up.jog > 0 and p.focus_in) else 0.0
		D.ring(c, Vector2(p.x, p.y + 2.0 - hop), 15.0, ICE, 0.25 + 0.5 * k.mom, PI * 0.25 + PI * 0.5 * (1.0 - k.mom), PI * 0.75, 1.0)
		# 가득 차면 호가 희게 반짝인다: 저속을 누르면 쏟는다
		if k.full: D.ring(c, Vector2(p.x, p.y + 2.0 - hop), 18.0, MAIL, 0.5 + 0.4 * sin(g.time * 12.0), PI * 0.2, PI * 0.8, 1.5)

## 등 가방 위로 삐져나오는 편지. 기세만큼 한 통씩 늘고, 가득 차면 들썩인다 (몸 그림 위에 그려야 해서 따로)
func draw_over(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.snowball > 0 or p.dash_t > 0.0: return
	var full: bool = k.full
	var n: int = 5 if full else int(k.mom * 5.0)
	for i in n:
		var j: int = [2, 0, 4, 1, 3][i]     # 가운데부터 양옆으로
		var up: float = 5.0 + (j % 2) * 1.5 + (abs(sin(g.time * 16.0 + j * 1.7)) * 2.0 if full else 0.0)
		var r := Rect2(p.x - 6.0 + j * 2.5, p.y - 5.0 - up, 3.5, 5.0)
		c.draw_rect(r.grow(0.5), D.tc(Color("3a2030")))
		c.draw_rect(r, D.tc(Color("fffaf0")))
		c.draw_rect(Rect2(r.position + Vector2(1.0, 1.0), Vector2(1.5, 1.5)), D.tc(MAIL))
