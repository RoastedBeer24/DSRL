# 카드 구성(game/content/deck.gd)과 상점 카드 점검. 화면 없이 돈다:
#   godot --headless --path . -s scripts/deck-check.gd
# 뒤에 -- 캐릭터 id 들(common 은 공용 조건)을 주면 굴리기는 그것만 (네 묶음으로 나눠 동시에 돌리면 빠르다)
# 보는 것: 카드 id 가 겹치지 않는가, 상점 카드마다 끼울 자리가 있는가, 다 갈아 끼워도 카드 수와 갈래 수가 그대로인가,
# 모든 상점 카드를 단 채 20초를 굴려 오류가 없는가(버스트·대시·저속 포함), 공용 조건 카드가 말한 대로 듣는가
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const Run = preload("res://game/run/run.gd")

class App:
	var assets
	var dbg := {"god": false}

var app := App.new()
var bad := 0

func _initialize() -> void:
	app.assets = preload("res://game/core/assets.gd").new()
	app.assets.load_all()
	for ch in Content.characters(): app.assets.load_char(ch.id, ch.asset)
	for w in Content.all_worlds():
		for bid in Content.boss_ids(w): app.assets.load_boss(bid)
	print("읽기 %.0f초" % (Time.get_ticks_msec() / 1000.0))
	var only := OS.get_cmdline_user_args()
	var defs: Array = []
	for ch in Content.characters():
		defs.append(ch)
		if Content.second(ch.id) != null: defs.append(Content.second(ch.id))
	var ids := {}
	for u in Deck.common_extras() + Content.common_upgrades(): _uniq(ids, u, "공용")
	var n := 0
	for d in defs:
		var mine := {}
		for u in d.upgrades() + Deck.own_extras(d):
			if mine.has(u.id): _err("%s 안에서 카드 id 가 겹친다: %s" % [d.id, u.id])
			mine[u.id] = true
			_uniq(ids, u, d.id)
		n += Deck.own_extras(d).filter(func(u): return not u.has("evo")).size()
		_structure(d)
		if only.is_empty() or only.has(d.id): _roll(d)
	if only.is_empty() or only.has("common"): _common()
	print("%.0f초" % (Time.get_ticks_msec() / 1000.0))
	print("전용 상점 카드 %d장 (방식마다 셈)  ·  문제 %d" % [n, bad])
	Content.release()
	quit()

func _err(s: String) -> void:
	bad += 1
	print("문제: ", s)

## 상점 카드의 id 는 온 게임에서 하나뿐이어야 한다 (산 카드를 id 로 적는다). 기본 카드는 캐릭터끼리 겹쳐도 된다
func _uniq(ids: Dictionary, u: Dictionary, who: String) -> void:
	var sh: bool = u.get("shop", false)
	if ids.has(u.id) and ids[u.id][0] != who and (sh or ids[u.id][1]): _err("상점 카드 id 가 겹친다: %s (%s, %s)" % [u.id, ids[u.id][0], who])
	ids[u.id] = [who, sh]

func _count(l: Array) -> Dictionary:
	var c := {}
	for u in l:
		if u.has("evo"): continue
		var k: String = ("공용 " if u.get("common", false) else "전용 ") + Deck.branch(u)
		c[k] = int(c.get(k, 0)) + 1
	return c

func _structure(d) -> void:
	var sw := {}
	for s in Deck.slots(d, false) + Deck.slots(d, true):
		for o in Deck.options(d, s):
			if not sw.values().has(o.id) and not sw.has(s.id): sw[s.id] = o.id
	for u in Deck.own_extras(d) + Deck.common_extras():
		if not u.has("evo") and not sw.values().has(u.id): _err("%s: 끼울 자리가 없는 카드 %s (%s)" % [Deck.key(d), u.id, u.branch])
	if Deck.clean(d, sw) != sw: _err("%s: 바꿈표가 걸러진다" % Deck.key(d))
	var a := _count(Deck.pool(d, {}))
	var b := _count(Deck.pool(d, sw))
	if a != b: _err("%s: 갈래 수가 달라진다 %s → %s" % [Deck.key(d), a, b])

## 상점 카드를 모두 최대로 달고 보스 앞에서 굴린다 (오류는 엔진이 찍는다)
func _roll(d) -> void:
	for both in [false, true]:   # 상점 카드만 / 기본 전용 카드까지 모두
		var g = Run.new(app, [d], 7, "solo", 0, [], [], false, {"all": true})
		g.god = true
		for u in g.me.upgrades.duplicate():
			if u.has("loot") or (u.get("common", false) and not u.get("shop", false)) or (not both and not u.get("shop", false)): continue
			for i in int(u.max): if g.can_pick(g.me, u): g.apply_upgrade(g.me, u.id)
		g.mid_done = true
		g.queue.clear()
		g.phase = "waves"
		g.wave_t = -9.0
		for i in int(20.0 / C.STEP):
			var t: float = i * C.STEP
			g.update(C.STEP, {"ax": sin(t * 1.3), "ay": cos(t * 0.7) if g.boss == null or g.me.y > 200.0 else 1.0, "drag": Vector2.ZERO, "focus": fmod(t, 3.0) > 1.5, "dash": fmod(t, 1.1) < C.STEP * 1.5,
				"dash_dir": Vector2.from_angle(t), "burst": fmod(t, 6.0) < C.STEP * 1.5, "pause": false})
			g.out.clear()
			if g.boss: g.boss.hp = g.boss.mx

func _idle(extra := {}) -> Dictionary:
	var c := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}
	c.merge(extra, true)
	return c

func _is(what: String, got, want) -> void:
	if (absf(got - want) > 0.011) if want is float else got != want: _err("%s: %s (기대 %s)" % [what, got, want])

func _common() -> void:
	var mk := func(ids: Array):
		var g = Run.new(app, [Content.character("kohaku")], 7, "solo", 0, [], [], false, {"all": true})
		for id in ids: g.apply_upgrade(g.me, id)
		g.queue.clear()
		return g
	var foe := func(g, y: float, hp := 1.0):
		var e = g.Foe.new()
		e.def = {"id": "x"}
		e.mx = 100.0; e.hp = 100.0 * hp
		e.x = g.me.x; e.y = g.me.y - y
		return e
	var g = mk.call(["opener"])
	_is("선제 위", g._cond(g.me, foe.call(g, 300.0), "main"), 1.3)
	_is("선제 아래", g._cond(g.me, foe.call(g, 300.0, 0.6), "main"), 1.0)
	g = mk.call(["opener", "aimed", "aimed", "evo_pierce"])
	g.me.focus_in = true
	_is("첫 수", g._cond(g.me, foe.call(g, 300.0, 0.5), "main"), 1.45 * 1.3)
	g = mk.call(["brawl", "brawl"])
	_is("근접전 앞", g._cond(g.me, foe.call(g, 60.0), "main"), 1.35)
	_is("근접전 멀리", g._cond(g.me, foe.call(g, 300.0), "main"), 1.0)
	g = mk.call(["laststand"])
	g.lives = 1
	_is("배수진", g._cond(g.me, foe.call(g, 300.0), "main"), 1.5)
	g = mk.call(["afterheat", "afterheat"])
	g.me.gauge = 100.0
	g.do_burst(g.me)
	_is("남은 열기", g._cond(g.me, foe.call(g, 300.0), "main"), 1.35)
	_is("남은 열기 (버스트)", g._cond(g.me, foe.call(g, 300.0), "burst"), 1.0)
	for i in int(8.1 / C.STEP): g.update(C.STEP, _idle())
	_is("남은 열기 끝", g._cond(g.me, foe.call(g, 300.0), "main"), 1.0)
	# 두 걸음: 처음 한 번, 한 대기만큼 지나면 하나를 더 모아 잇달아 두 번
	g = mk.call(["twostep"])
	for i in int(C.DASH.cd * 1.4 / C.STEP): g.update(C.STEP, _idle())
	_is("두 걸음 모음", g.me.dash_two, 1)
	var n := {"d": 0}
	g.on("dash", func(_p, _b): n.d += 1)
	for i in int(0.9 / C.STEP): g.update(C.STEP, _idle({"dash": true}))
	_is("두 걸음 잇달아", n.d, 2)
	# 무결
	g = mk.call(["flawless"])
	g.lives = 2
	g._flaw(1); g._flaw(1)
	_is("무결 둘", g.lives, 2)
	g._flaw(1)
	_is("무결 셋", g.lives, 3)
	g._flaw(3)
	_is("무결 한 번만", g.me.ward, 0)
	g._enter_zone()
	g.me.flaw_hit = true
	g._flaw(3)
	_is("무결 맞음", g.me.ward, 0)
	g._flaw(3)
	_is("무결 가득", g.me.ward, 1)
