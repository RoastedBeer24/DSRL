# 회상록: 본 이야기를 다시 보고, 들어 본 곡을 다시 듣는다. 타이틀 화면의 '회상록' 단추로 연다.
#   이야기  캐릭터(◀▶)마다 구역 입장·보스·후일담. 보스 한 줄에 만남·전환·격파가 들어 있고, 본 장면만 이어서 나온다.
#           본 기록은 save.d.seen (줄 id). 첫 줄을 봤으면 본 장면으로 친다
#   음악    들은 기록은 save.d.heard (sound.gd 의 music 이 적는다). 기록이 생기기 전에 만난 보스의 곡은 도감 기록으로 연다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Story = preload("res://game/core/story.gd")
const Dialogue = preload("res://game/scenes/dialogue.gd")
const Shop = preload("res://game/content/shop.gd")
const Bg = preload("res://game/run/bg.gd")

var app
var opaque := true
var tab := 0                # 0 이야기, 1 음악
var ci := 0                 # 이야기: 보는 캐릭터 번호
var rows: Array = []        # 이야기 { head } 또는 { name, face, parts: [본 장면인가…], lines, def, world } / 음악 { head } 또는 { name, track, open }
var sel := -1
var have := 0
var total := 0
var playing := ""           # 음악: 틀어 놓은 곡
var scroll := 0.0
var vel := 0.0
var t := 0.0
var _ptr := {}
var _moved := 0.0
const VIEW := Rect2(0, 78, C.W, 354)
const RH := 22.0
const TABS := [Rect2(14, 34, 118, 20), Rect2(138, 34, 118, 20)]
const LEFT := Rect2(6, 55, 30, 22)
const RIGHT := Rect2(C.W - 36, 55, 30, 22)
const CLOSE := Rect2(85, 446, 100, 24)
const GOLD := Color("ffd24a")
const DIM := Color("6a5a7a")

func _init(a) -> void:
	app = a
	for i in Content.characters().size():
		if Content.characters()[i].id == str(app.save.d["char"]): ci = i
	_build()

func _met(id: String) -> bool:
	return int(app.save.d.codex.get(id, {}).get("met", 0)) > 0

## 세계 차례: 보통 구역 → 최종 구역 → 히든 구역
func _worlds() -> Array:
	return Content.worlds() + [Content.final_world()] + Content.hidden_worlds()

func _bosses(w) -> Array:
	var ms = w.get("midbosses")
	return (ms if ms != null else []) + Content.zone_bosses(w)

func _build() -> void:
	rows = []
	have = 0
	total = 0
	if tab == 0: _build_story()
	else: _build_music()
	sel = -1
	_move(1)
	scroll = 0.0

# ── 이야기

func _seen(ls: Array) -> bool:
	return not ls.is_empty() and app.save.d.seen.has(ls[0].id)

## 한 줄 추가. scenes: 장면마다의 줄 묶음
func _add(nm: String, scenes: Array, def: Dictionary, w, known: bool) -> void:
	scenes = scenes.filter(func(s): return not s.is_empty())
	if scenes.is_empty(): return
	var parts: Array = scenes.map(func(s): return _seen(s))
	var lines: Array = []
	for i in scenes.size():
		if parts[i]: lines.append_array(scenes[i])
	have += parts.count(true)
	total += parts.size()
	rows.append({"name": nm if known or not lines.is_empty() else "???", "parts": parts, "lines": lines, "def": def, "world": w})

func _build_story() -> void:
	var cid: String = Content.characters()[ci].id
	for w in _worlds():
		var bs: Array = _bosses(w)
		rows.append({"head": w.name if not w.get("hidden") or bs.any(func(b): return _met(b.id)) else "???"})
		_add("구역에 들어서며", [Story.zone_lines(cid, w.id)], {}, w, true)
		for b in bs:
			var n: int = Story.shifts(cid, b.id)
			var ids: Array = ["meet"]
			for i in n: ids.append("shift%d" % (i + 1))
			ids.append("defeat")
			var reacts: Array = Story.REACTS.map(func(k): return Story.react(cid, b.id, k))   # 싸움 중의 반응은 격파 앞에
			var sc: Array = ids.map(func(s): return _pick(cid, b.id, s))
			_add(b.name, sc.slice(0, -1) + reacts + sc.slice(-1), b, w, _met(b.id))
			for k in Story.met_for(cid, b.id):    # 장면이 통째로 다른 판은 한 줄 더 (전환 대사는 같으므로 뺀다)
				_add(b.name + _tag([k]), ["meet", "defeat"].map(func(s): return Story.lines(cid, b.id, s, [k])).filter(func(ls): return "-met-" in ls[0].id), b, w, _met(b.id))
	for last in Story.ending_bosses(cid):        # 후일담은 장면마다 한 줄
		var lb = Content.find_boss(last)
		rows.append({"head": "그 뒤" if last == "nihil" else "그 뒤 · " + (lb.name if _met(last) else "???")})
		for s in Story.ending_all(cid, last):
			_add(s.cap + _tag(s.get("when", [])), [s.lines], {}, Content.world(s.at), true)
			rows[-1].scene = s

## 먼저 쓰러뜨려야 나오는 보스들의 꼬리표
func _tag(ids: Array) -> String:
	return "" if ids.is_empty() else " (%s 뒤)" % "·".join(ids.map(func(k): return Content.find_boss(k).name if _met(k) else "???"))

## 줄 몇 개만 다른 장면은 본 쪽으로 (둘 다 봤으면 바뀐 쪽)
func _pick(cid: String, bid: String, scene: String) -> Array:
	for k in Story.met_any(cid, bid):
		if Story.met_for(cid, bid).has(k): continue
		var l2: Array = Story.lines(cid, bid, scene, [k])
		if l2.any(func(l): return "-met-" in str(l.id) and app.save.d.seen.has(l.id)): return l2
	return Story.lines(cid, bid, scene)

func _play_story(r: Dictionary) -> void:
	var opt := {"caption": r.name}
	if r.world != null:
		opt.backdrop = Bg.new(r.world, 3)
		app.snd.music(r.def.get("music", r.world.music) if not r.def.is_empty() else r.world.music)
	var ch = Content.characters()[ci]
	if r.has("scene"):
		app.push(Dialogue.new(app, ch, {}, Dialogue.staged(app, [r.scene]), func(): app.snd.music("title"), Shop.look(app.save.d, ch.id)))
		return
	app.push(Dialogue.new(app, ch, r.def, Dialogue.speakers(app, r.lines, r.def), func(): app.snd.music("title"), Shop.look(app.save.d, ch.id), opt))

# ── 음악

func _track(nm: String, tr: String, open: bool) -> void:
	if not ResourceLoader.exists("res://assets/audio/music-%s.ogg" % tr) or rows.any(func(r): return r.get("track", "") == tr): return
	open = open or app.save.d.heard.has(tr) or app.save.d.codex_all
	have += 1 if open else 0
	total += 1
	rows.append({"name": nm if open else "???", "track": tr, "open": open})

func _build_music() -> void:
	rows.append({"head": "타이틀"})
	_track("타이틀 화면", "title", true)
	rows.append({"head": "구역"})
	for w in _worlds(): _track(w.name, w.music, _bosses(w).any(func(b): return _met(b.id)))
	rows.append({"head": "보스"})
	for w in _worlds():
		for b in Content.zone_bosses(w):
			_track(b.name, b.get("music", "boss-" + b.id), _met(b.id))
			var mp: Dictionary = b.get("music_phase", {})
			for k in mp: _track(b.name + " · 후반", mp[k], int(app.save.d.codex.get(b.id, {}).get("down", 0)) > 0)

func _play_music(r: Dictionary) -> void:
	playing = "" if playing == r.track else r.track
	app.snd.music(playing if playing != "" else "title")

# ── 조작

func _row(i: int) -> Rect2:
	return Rect2(8, VIEW.position.y + i * RH - scroll, C.W - 16, RH - 2)

func _can(i: int) -> bool:
	var r: Dictionary = rows[i]
	return not r.has("head") and (r.open if tab == 1 else not r.lines.is_empty())

## 고른 줄을 d 방향의 다음 줄로 (제목 줄은 건너뛴다)
func _move(d: int) -> void:
	var i := sel + d
	while i >= 0 and i < rows.size() and rows[i].has("head"): i += d
	if i < 0 or i >= rows.size():
		if d < 0: scroll = 0.0
		return
	sel = i
	var r := _row(i)
	if r.position.y - RH < VIEW.position.y: scroll -= VIEW.position.y - r.position.y + RH
	if r.end.y > VIEW.end.y: scroll += r.end.y - VIEW.end.y

func _open(i: int) -> void:
	sel = i
	if not _can(i):
		app.snd.play("pop")
		return
	app.snd.play("select")
	if tab == 0: _play_story(rows[i])
	else: _play_music(rows[i])

func _set_tab(k: int) -> void:
	if k == tab: return
	tab = k
	if playing != "":
		playing = ""
		app.snd.music("title")
	app.snd.play("select")
	_build()

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if VIEW.has_point(p.start): _ptr[id] = p.pos.y
			_moved = 0.0
			continue
		var dy: float = p.pos.y - _ptr[id]
		scroll -= dy
		_moved += absf(dy)
		if dt > 0.0: vel = lerpf(vel, -dy / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	if _ptr.is_empty() and absf(vel) > 20.0:
		scroll += vel * dt
		vel *= exp(-5.0 * dt)
	elif _ptr.is_empty(): vel = 0.0
	if inp.wheel != 0.0: scroll += inp.wheel * RH * 2.0
	var nv: Vector2i = inp.nav()
	if nv.y != 0: _move(nv.y)
	scroll = clampf(scroll, 0.0, maxf(0.0, rows.size() * RH - VIEW.size.y))
	if inp.back() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.snd.music("title")
		app.pop()
		return
	if inp.key_hit(KEY_TAB): _set_tab(1 - tab)
	for k in 2:
		if inp.tapped(TABS[k]): _set_tab(k)
	if tab == 0:
		var turn: int = nv.x
		if inp.tapped(LEFT): turn = -1
		elif inp.tapped(RIGHT): turn = 1
		if turn != 0:
			ci = posmod(ci + turn, Content.characters().size())
			app.snd.play("pop")
			_build()
			return
	if inp.confirm() and sel >= 0:
		_open(sel)
		return
	if _moved < 6.0:
		for tp in inp.taps:
			if not VIEW.has_point(tp): continue
			for i in rows.size():
				if not rows[i].has("head") and _row(i).has_point(tp):
					_open(i)
					return

# ── 그리기

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.05, 0.03, 0.09))
	ui.clip = VIEW
	for i in rows.size():
		var r := _row(i)
		if r.end.y < VIEW.position.y or r.position.y > VIEW.end.y: continue
		var row: Dictionary = rows[i]
		if row.has("head"):
			ui.text(row.head, 14, r.position.y + 6, {"size": "s", "color": Color("8ad4ff")})
			c.draw_rect(Rect2(20.0 + ui.width(row.head, "s"), r.position.y + 12, C.W - 34.0 - ui.width(row.head, "s"), 1), Color("3a2a4a"))
			continue
		var ok := _can(i)
		var on: bool = tab == 1 and row.track == playing
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, GOLD if i == sel else Color("3a2a4a"))
		var col: Color = DIM if not ok else GOLD if on else Color(row.def.color) if tab == 0 and not row.def.is_empty() else Color("d8c8e8")
		ui.text(row.name, 18, r.position.y + 4, {"size": "s", "color": col})
		if tab == 1:
			if on: ui.text("♪ 듣는 중", r.end.x - 8, r.position.y + 4, {"size": "s", "align": "right", "color": Color(GOLD, 0.65 + 0.35 * sin(t * 5.0))})
			continue
		# 장면마다 점 하나: 본 장면은 밝게
		var n: int = row.parts.size()
		for k in n:
			var o := Vector2(r.end.x - 12.0 - (n - 1 - k) * 9.0, r.position.y + 10.0)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -3), o + Vector2(3, 0), o + Vector2(0, 3), o + Vector2(-3, 0)]), GOLD if row.parts[k] else Color("3a3048"))
	ui.clip = Rect2()
	# 목록이 위아래로 넘치지 않게 가린다
	c.draw_rect(Rect2(0, 0, C.W, VIEW.position.y), Color(0.05, 0.03, 0.09))
	c.draw_rect(Rect2(0, VIEW.end.y, C.W, C.H - VIEW.end.y), Color(0.05, 0.03, 0.09))
	ui.text("회상록", C.W / 2, 8, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	ui.button(TABS[0], "이야기", tab == 0, {"size": "s"})
	ui.button(TABS[1], "음악", tab == 1, {"size": "s"})
	if tab == 0:
		var ch = Content.characters()[ci]
		ui.text("◀", LEFT.get_center().x, 60, {"align": "center", "color": ch.color})
		ui.text("▶", RIGHT.get_center().x, 60, {"align": "center", "color": ch.color})
		ui.text("%s   %d / %d 장면" % [ch.name, have, total], C.W / 2, 61, {"size": "s", "align": "center", "color": ch.color})
	else: ui.text("%d / %d 곡" % [have, total], C.W / 2, 61, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	ui.button(CLOSE, "닫기", false, {"size": "s"})

func state() -> Dictionary:
	return {"screen": "memoir", "tab": tab, "have": have, "total": total, "playing": playing, "sel": sel}
