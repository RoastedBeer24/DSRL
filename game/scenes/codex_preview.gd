# 보스 도감: 패턴 미리보기. 실제 전투 규칙(run.gd)을 그대로 돌리고, 기체는 회피 봇(run/bot.gd)이 움직인다.
# 캐릭터는 해금된 캐릭터 중에서 무작위. 보스는 피해를 입지 않고 고른 페이즈에 머문다. 맞아도 죽지 않고 맞은 수만 센다.
# ◀ ▶ 페이즈(마지막은 '바닥' 패턴), 구역(난이도), 최종보스는 열린 차원을 고른다. 패턴 검토에도 쓴다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")
const D = preload("res://game/run/draw.gd")
const Bg = preload("res://game/run/bg.gd")
const Bot = preload("res://game/run/bot.gd")

var app
var opaque := true     # 아래 장면(도감)은 그리지 않는다
var it: Dictionary
var def: Dictionary
var col := Color.WHITE
var has_low := false
var ph := 0                # 페이즈 번호. def.phases.size() 이면 바닥 패턴
var zone := 1              # 난이도: 구역 번호 0~2 (최종보스는 언제나 마지막 구역)
var dim := ""              # 최종보스가 연 차원 (세계 id)
var ch
var g
var bg
var dim_bg
var low_dim := ""
var hits := 0
var t := 0.0
var bar := Rect2(0, C.H - 30, C.W, 30)
var b_prev := Rect2(4, C.H - 27, 26, 24)
var b_next := Rect2(34, C.H - 27, 26, 24)
var b_zone := Rect2(64, C.H - 27, 52, 24)
var b_dim := Rect2(64, C.H - 27, 118, 24)    # 최종보스만: 구역 버튼 자리까지 쓴다
var b_again := Rect2(186, C.H - 27, 36, 24)
var b_close := Rect2(226, C.H - 27, 40, 24)

func _init(a, entry: Dictionary, phase := 0) -> void:
	app = a
	it = entry
	def = it.def
	col = Color(def.color)
	has_low = Content.codex_text().get(def.id, {}).has("low")
	ph = clampi(phase, 0, _count() - 1)
	bg = Bg.new(it.world, 3, true, def.id)
	if def.has("dims"): dim = Content.worlds()[0].id
	var chars: Array = Content.characters().filter(func(c): return not Content.locked(app.save.d, c))
	ch = chars[randi() % chars.size()]
	_build()

func _count() -> int:
	return def.phases.size() + (1 if has_low else 0)

func _low() -> bool:
	return ph >= def.phases.size()

## 처음부터 다시 세운다: 보스를 부르고, 고른 페이즈까지 전환 연출을 빨리 넘긴다
func _build() -> void:
	g = Run.new(app, [ch], randi())
	g.no_env = true   # 패턴만 보인다: 환경 기믹 없이
	g.world = it.world
	g.queue = []
	g.mid_done = true
	g.zone = C.ZONES if it.kind == "final" or it.kind == "hidden" else zone
	g.diff = 1.0 + g.zone * C.DIFF_SCALE
	var mid := -1
	if it.kind == "mid": mid = it.world.midbosses.find(def)
	g.spawn_boss(mid, def if mid < 0 else {})
	g.phase = "mid" if mid >= 0 else "boss"
	var e = g.boss
	if def.has("dims"): e.dims = [dim]
	var target: int = mini(ph, def.phases.size() - 1)
	var mk: Array = g.phase_marks(e.def)
	var idle := {"ax": 0.0, "ay": 0.0, "drag": Vector2.ZERO, "focus": false, "dash": false, "dash_dir": Vector2.UP, "burst": false, "pause": false}
	g.god = true
	var guard := 0
	while (e.state != "fight" or e.phase != target) and guard < 1500:
		if e.state == "fight" and e.phase < target: e.hp = e.mx * (1.0 - mk[target] - 0.002)
		g.update(C.STEP, idle)
		g.out.clear(); g.req.clear()
		guard += 1
	if _low(): e.hp = e.mx * 0.08
	g.boss_hold = true
	g.god = false
	g.bul.clear(); g.beams.clear(); g.fx.clear()
	g.me.x = C.W / 2.0; g.me.y = C.H - 80.0
	g.on("playerHit", func(_a, _b):
		hits += 1
		g.lives = g.max_lives)
	hits = 0
	t = 0.0
	low_dim = ""
	dim_bg = Bg.new(Content.world(dim), 7, true) if dim != "" and target > 0 else null
	app.snd.music(_music())

## 실제 전투와 같은 곡: 보스 전용 곡(페이즈에 따라 바뀌면 그 곡), 중간보스는 그 세계 곡
func _music() -> String:
	if it.kind == "mid": return it.world.music
	var m: String = def.get("music", "boss-" + def.id)
	var mp: Dictionary = def.get("music_phase", {})
	for k in mp:
		if mini(ph, def.phases.size() - 1) >= int(k): m = mp[k]
	return m

func update(dt: float) -> void:
	var inp = app.inp
	if inp.back() or inp.tapped(b_close):
		app.snd.play("select")
		app.snd.music("title")
		app.pop()
		return
	var nv: Vector2i = inp.nav()
	var rebuild := false
	var dp: int = nv.x
	if inp.tapped(b_prev): dp = -1
	if inp.tapped(b_next): dp = 1
	if dp != 0:
		ph = posmod(ph + dp, _count())
		rebuild = true
	if it.kind != "final" and it.kind != "hidden" and inp.tapped(b_zone):
		zone = (zone + 1) % C.ZONES
		rebuild = true
	if dim != "" and (nv.y != 0 or inp.tapped(b_dim)):
		var ws: Array = Content.worlds()
		var i: int = ws.map(func(w): return w.id).find(dim)
		dim = ws[posmod(i + (nv.y if nv.y != 0 else 1), ws.size())].id
		rebuild = true
	if inp.confirm() or inp.tapped(b_again): rebuild = true
	if rebuild:
		app.snd.play("select")
		_build()
		return
	t += dt
	if g.dead:
		g.dead = false
		g.lives = g.max_lives
	g.update(dt, Bot.decide(g, g.me, {"burst": false}))
	g.out.clear(); g.req.clear()
	g.ended = ""
	# 마지막 페이즈에서 차원이 계속 바뀌는 보스(니힐): 배경도 지금 열린 하늘로
	if ph >= def.phases.size() - 1 and g.dim_id != "" and g.dim_id != low_dim:
		low_dim = g.dim_id
		dim_bg = Bg.new(Content.world(low_dim), 7, true)

func _phase_label() -> String:
	if _low():
		var lo: String = Content.codex_text().get(def.id, {}).get("low", "")
		var k: int = lo.find(":")
		return "바닥 · " + (lo.substr(0, k) if k > 0 else "체력 바닥")
	var names: Array = def.get("phase_names", [])
	return "%d/%d  %s" % [ph + 1, def.phases.size(), names[ph] if ph < names.size() else ""]

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	var bgt := t
	var b = bg; var db = dim_bg
	ui.under.append(func(c2: CanvasItem):
		b.draw(c2, bgt)
		if db:
			db.draw(c2, bgt, 0.85)
			c2.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.42, 0.18, 0.62, 0.1)))
	D.field(c, g)
	# 위: 보스와 페이즈, 맞은 수
	c.draw_rect(Rect2(0, 0, C.W, 30), Color(0.04, 0.02, 0.08, 0.78))
	c.draw_rect(Rect2(0, 30, C.W, 1), Color(col, 0.6))
	ui.text(def.name, 6, 3, {"size": "s", "color": col})
	ui.text(_phase_label(), 6, 16, {"size": "s", "color": Color("ffd24a") if _low() else Color.WHITE})
	ui.text("맞음 %d" % hits, C.W - 6, 3, {"size": "s", "align": "right", "color": Color("ff8a8a") if hits > 0 else Color("b8a8c8")})
	ui.text("%s · %.0f초" % [ch.name, t], C.W - 6, 16, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	# 아래: 조작 줄
	c.draw_rect(bar, Color(0.04, 0.02, 0.08, 0.7))
	ui.button(b_prev, "◀", false, {"size": "s"})
	ui.button(b_next, "▶", false, {"size": "s"})
	if it.kind != "final" and it.kind != "hidden": ui.button(b_zone, "구역 %d" % (zone + 1), false, {"size": "s"})
	if dim != "":
		ui.button(b_dim, "차원 · " + Content.world(dim).nihil.name, false, {"size": "s", "color": Color(Content.world(dim).bg[3])})
	ui.button(b_again, "다시", false, {"size": "s"})
	ui.button(b_close, "닫기", false, {"size": "s"})

func state() -> Dictionary:
	var e = g.boss
	return {"screen": "codex_preview", "id": def.id, "ph": ph, "low": _low(), "zone": g.zone, "dim": dim, "hits": hits,
		"boss_phase": e.phase if e else -1, "boss_state": e.state if e else "", "bullets": g.bul.size(), "char": ch.id}
