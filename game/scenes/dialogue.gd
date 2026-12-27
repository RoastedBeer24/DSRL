# 대화 장면: 초상화 두 장과 대사 상자. 눌러서 넘기고, 건너뛸 수 있다.
# 줄의 who 가 "me" 면 내 캐릭터, 아니면 그 줄의 sp(말하는 이 { id, name, color }. 아래 speakers 가 붙인다)가 오른쪽에 선다.
# 오른쪽에는 가장 최근에 말한 상대가 선다. 아직 아무도 말하지 않았으면 boss(있을 때)가 선다. 혼잣말이면 비어 있다.
# opt: backdrop(화면을 덮을 배경, bg.gd), caption(위쪽 작은 글)
# 후일담처럼 장면이 여럿이면 staged 로 줄마다 무대(stage: { bd 배경, cap 작은 글, music })를 붙인다. 무대가 바뀌면 어두워졌다가 새 배경으로 열린다
# 줄마다 음성 파일(assets/voice/<줄 id>.mp3)이 있으면 함께 튼다. 넘기면 음성도 끊긴다.
# 자동 진행을 켜면 음성이 끝난 뒤(음성이 없으면 글자 수에 맞춘 시간 뒤) 스스로 넘어간다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const CPS := [22.0, 38.0, 70.0, 9999.0]     # 글자 속도 (설정: 느리게 / 보통 / 빠르게 / 즉시)

var app
var me
var look := ""            # 내 캐릭터의 모습 id (장착한 스킨). 초상화는 assets.chars[look]
var boss: Dictionary
var lines: Array
var done: Callable
var i := 0
var t := 0.0
var shown := 0.0
var wait := 0.0
var has_voice := false
var backdrop = null       # 후일담: 전투 화면 대신 이 배경을 깐다
var caption := ""
var stage = null           # 지금 무대 (줄의 stage)
var from := 0              # 지금 무대의 첫 줄
var cap_t := 0.0           # 무대가 열린 뒤 지난 시간
const OPEN_T := 0.7        # 무대가 열리는 시간 초
var skip_rect := Rect2(C.W - 62, 44, 56, 18)
var auto_rect := Rect2(C.W - 122, 44, 56, 18)

func _init(a, me_def, boss_def: Dictionary, lines_: Array, done_: Callable, look_ := "", opt := {}) -> void:
	backdrop = opt.get("backdrop")
	caption = opt.get("caption", "")
	app = a
	me = me_def
	look = look_ if app.assets.chars.has(look_) else me.id
	boss = boss_def
	lines = lines_
	done = done_
	app.snd.duck(true)
	_start()

## 줄마다 말하는 이(sp: { id, name, color })를 붙인다. who 가 "boss" 면 그 장면의 보스, 그 밖의 id 면 그 인물(보스·중간보스·캐릭터)
static func speakers(app_, ls: Array, boss_def: Dictionary) -> Array:
	var Index = load("res://game/content/index.gd")
	var out: Array = []
	for l in ls:
		if l.who == "me": out.append(l); continue
		var sp: Dictionary = boss_def
		if l.who != "boss":
			var b = Index.find_boss(l.who)
			var ch = Index.character(l.who)
			if b != null: sp = {"id": b.id, "name": b.name, "color": b.color}
			elif ch != null: sp = {"id": ch.id, "name": ch.name, "color": ch.color}
			else: continue   # 모르는 인물의 줄은 뺀다
			if not (app_.assets.bosses.has(sp.id) or app_.assets.chars.has(sp.id)): continue
		l.sp = {"id": sp.id, "name": sp.name, "color": sp.color}
		out.append(l)
	return out

## 후일담 장면들(Story.ending)을 무대가 붙은 줄로 잇는다
static func staged(app_, scenes: Array) -> Array:
	var Index = load("res://game/content/index.gd")
	var Bg = load("res://game/run/bg.gd")
	var out: Array = []
	for s in scenes:
		var ls: Array = speakers(app_, s.lines, {})
		var w = Index.world(s.at)
		var st := {"bd": Bg.new(w, 3, s.get("late", false), s.get("map", "")) if w != null else null, "cap": s.get("cap", ""), "music": w.music if w != null else ""}
		for l in ls: l.stage = st
		out.append_array(ls)
	return out

func _start() -> void:
	t = 0.0; shown = 0.0; wait = 0.0
	var l: Dictionary = lines[i]
	var st = l.get("stage")
	if st != null and not is_same(st, stage):
		stage = st
		from = i
		cap_t = 0.0
		backdrop = st.bd
		caption = st.cap
		if st.music != "": app.snd.music(st.music)
	has_voice = app.snd.voice(l.voice)
	app.save.d.seen[l.id] = true

func _finish() -> void:
	app.snd.voice_stop()
	app.snd.duck(false)
	app.save.flush()
	app.pop()
	if done.is_valid(): done.call()

func update(dt: float) -> void:
	var inp = app.inp
	var d: Dictionary = app.save.d.dialogue
	t += dt
	cap_t += dt
	var l: Dictionary = lines[i]
	var n: int = l.text.length()
	shown = min(float(n), shown + CPS[clampi(int(d.speed), 0, 3)] * dt)
	if inp.tapped(skip_rect) or inp.back():
		_finish()
		return
	if inp.tapped(auto_rect):
		d.auto = not d.auto
		inp.taps.clear()
	var next: bool = inp.confirm() or inp.any_tap() or inp.hit("burst")
	if next and shown < n:
		shown = n
		next = false
	if shown >= n and d.auto and not next:
		# 자동 진행: 음성이 있으면 끝날 때까지, 없으면 읽을 시간만큼 기다린다
		if has_voice and app.snd.voice_playing(): wait = 0.0
		else:
			wait += dt
			if wait > (0.6 if has_voice else 1.0 + n * 0.06): next = true
	if next:
		i += 1
		if i >= lines.size(): _finish()
		else: _start()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	if backdrop:
		backdrop.draw(c, cap_t)
		ui.dim(0.3)
		if caption != "": ui.text(caption, C.W / 2, 84, {"size": "s", "align": "center", "color": Color("ffe2b8"), "alpha": clampf(cap_t / 0.6, 0.0, 1.0)})
	else: ui.dim(0.45)
	var l: Dictionary = lines[i]
	var mine: bool = l.who == "me"
	var mp: Dictionary = app.assets.chars[look].portraits
	# 지금 말하는 쪽 표정만 바뀐다. 듣는 쪽은 직전 표정을 유지한 채 어두워진다.
	var mf := "base"
	var bf := "base"
	var sp: Dictionary = boss      # 오른쪽에 설 상대
	for k in range(from, i + 1):
		if lines[k].who == "me": mf = lines[k].face
		else:
			var s2: Dictionary = lines[k].get("sp", boss)
			if s2.get("id", "") != sp.get("id", ""): bf = "base"
			sp = s2
			bf = lines[k].face
	var dimc := Color(0.45, 0.45, 0.55)
	var bc := Color(sp.color) if not sp.is_empty() else Color("3a3048")
	ui.portrait(mp.get(mf, mp.base), 4, 190, 128, Color.WHITE if mine else dimc, me.color if mine else Color("3a3048"))
	if not sp.is_empty():
		var bp: Dictionary = app.assets.bosses[sp.id].portraits if app.assets.bosses.has(sp.id) else app.assets.chars[sp.id].portraits
		ui.portrait(bp.get(bf, bp.base), C.W - 132, 190, 128, dimc if mine else Color.WHITE, Color("3a3048") if mine else bc)
	var col: Color = me.color if mine else bc
	ui.panel(6, 338, C.W - 12, 84, col)
	var nm: String = me.name if mine else sp.name
	var nw: float = ui.width(nm, "s") + 12
	var nx: float = 10.0 if mine else C.W - 10.0 - nw
	ui.panel(nx, 324, nw, 15, col, Color(0.1, 0.06, 0.16, 1))
	ui.text(nm, nx + 6, 326, {"size": "s", "color": col})
	# 보통 글씨로 상자(4줄)를 넘기면 작은 글씨로
	var big: bool = ui.wrap(l.text, C.W - 32).count("\n") < 4
	var full: String = ui.wrap(l.text, C.W - 32, "m" if big else "s")
	# 줄바꿈 위치가 글자가 찍히는 동안 바뀌지 않도록, 다 줄바꿈한 뒤 앞에서부터 보인다
	var vis := ""
	var left := int(shown)
	for ch in full:
		if ch == "\n": vis += ch
		elif left > 0:
			vis += ch
			left -= 1
		else: break
	ui.text(vis, 16, 352, {"lh": 17} if big else {"size": "s", "lh": 13})
	if shown >= l.text.length() and int(t * 2.5) % 2 == 0: ui.text("▼", C.W - 20, 406, {"size": "s", "color": col})
	if stage != null and cap_t < OPEN_T: ui.dim(1.0 - cap_t / OPEN_T)
	ui.button(skip_rect, "건너뛰기", false, {"size": "s"})
	ui.button(auto_rect, "자동 켬" if app.save.d.dialogue.auto else "자동 끔", app.save.d.dialogue.auto, {"size": "s"})

func state() -> Dictionary:
	return {"screen": "dialogue", "line": i, "id": lines[i].id}
