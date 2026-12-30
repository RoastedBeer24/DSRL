# 보스 맡기의 고르기·역할 교대·결과 화면 (규칙은 content/duel.gd). 싸움은 play.gd 가 그대로 굴리고, 끝나면 after() 로 여기에 온다.
#   혼자: 타이틀 화면의 '대전'. 첫 판은 내가 보스(봇이 내 캐릭터로 도전), 둘째 판은 내가 도전자(봇이 보스).
#   LAN: 방에서 모드 '보스 맡기'(lobby.gd). 첫 판은 방장이 보스. 두 사람이 모두 교대 화면에 오면 방장이 "dstart" 로 둘째 판을 연다.
# 판의 원래 값 data: { boss, cards, lan, round 1·2, r1 첫 판 결과, names, chars, looks }. 자리 0 은 방장(혼자면 나), 1 은 게스트(봇)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")
const Duel = preload("res://game/content/duel.gd")
const Shop = preload("res://game/content/shop.gd")

var app
var mode := "pick"        # pick 고르기 / swap 역할 교대 / end 결과
var data := {}
var me := 0               # LAN 에서 내 자리
var t := 0.0
var sel := 0
var bosses: Array = []
var bi := 0
var peer_in := false      # LAN 방장: 상대가 교대 화면에 왔다
var ping := 0.0
var btns: Array = []

func _init(a, mode_ := "pick", data_ := {}, me_ := 0) -> void:
	app = a
	mode = mode_
	data = data_
	me = me_
	bosses = Duel.open_list(app.save.d)
	bi = maxi(0, bosses.find(str(data.get("boss", app.save.d.get("duel_boss", "")))))
	app.snd.duck(false)
	if mode == "pick": app.snd.music("title")
	elif mode == "end":
		var w := winner()
		app.snd.music("title" if w >= 0 else "")
		if w >= 0: app.snd.play("clear")
		btns = [["방으로", "room"], ["나가기", "quit"]] if data.lan else [["다시 하기", "again"], ["보스 바꾸기", "pick"], ["타이틀로", "title"]]
	if data.get("lan", false):
		app.net.lost.connect(_on_lost)
		app.net.message.connect(_on_msg)

func _leave() -> void:
	if app.net.lost.is_connected(_on_lost): app.net.lost.disconnect(_on_lost)
	if app.net.message.is_connected(_on_msg): app.net.message.disconnect(_on_msg)

# ══ 판 열기
## 첫 판의 원래 값. 두 사람의 캐릭터·모습은 자리 차례
static func make(boss: String, lan: bool, names: Array, chars: Array, looks: Array, seed_: int) -> Dictionary:
	return {"boss": boss, "cards": Duel.pick_cards(seed_), "lan": lan, "round": 1, "r1": {}, "names": names, "chars": chars, "looks": looks}

## data 의 판을 연다 (지금 맨 위 장면을 바꿔 끼운다)
static func start(app_, data_: Dictionary, me_: int, seed_: int) -> void:
	var boss_seat: int = 0 if int(data_.round) == 1 else 1   # 첫 판은 자리 0 이 보스
	var side := "boss" if me_ == boss_seat else "ch"
	var opt := {"duel": {"boss": data_.boss, "side": side, "solo": not data_.lan, "cards": data_.cards, "data": data_, "out": boss_seat if data_.lan else -1}}
	var chs: Array = data_.chars.map(func(id):
		var c = Content.character(str(id))
		return c if c else Content.characters()[0])
	var g
	if data_.lan:
		app_.net.in_events.clear(); app_.net.in_reqs.clear()
		app_.net.snap = null; app_.net.gstate = null
		g = Run.new(app_, chs, seed_, "host" if me_ == 0 else "guest", me_, data_.names, data_.looks, false, opt)
	else:
		var seat := 1 - boss_seat   # 혼자: 기체는 도전자 하나뿐
		g = Run.new(app_, [chs[seat]], seed_, "solo", 0, [data_.names[seat]], [data_.looks[seat]], false, opt)
	app_.replace(load("res://game/scenes/play.gd").new(app_, g))

## 싸움이 끝났다 (play.gd _finish)
static func after(app_, g) -> void:
	var d: Dictionary = g.duel.data.duplicate(true)
	var me_: int = g.me.idx if d.lan else 0
	d["r%d" % int(d.round)] = g.duel.res
	app_.replace(load("res://game/scenes/title.gd").new(app_))
	app_.push(load("res://game/scenes/duel.gd").new(app_, "swap" if int(d.round) == 1 else "end", d, me_))

# ══ 통신
func _on_msg(kind: String, m) -> void:
	if kind == "duel_in": peer_in = true
	elif kind == "dstart" and me == 1 and mode == "swap": _second(int(m))

func _on_lost() -> void:
	_leave()
	if me == 1:
		app.net.close()
		app.replace(load("res://game/scenes/notice.gd").new(app, "호스트와 연결이 끊어졌습니다."))
	else: _room()

## 방으로 (로비는 타이틀 화면 위에 쌓인다)
func _room() -> void:
	app.replace(load("res://game/scenes/title.gd").new(app))
	app.push(load("res://game/scenes/lobby.gd").new(app, true, false, {}, str(data.boss) if me == 0 else ""))

func _second(seed_: int) -> void:
	_leave()
	data.round = 2
	start(app, data, me, seed_)

# ══ 갱신
func update(dt: float) -> void:
	t += dt
	match mode:
		"pick": _up_pick()
		"swap": _up_swap(dt)
		"end": _up_end()

func _arrow(i: int, dir: int) -> Rect2:
	if i == 0: return Rect2(24 if dir < 0 else C.W - 54, 96, 30, 30)
	return Rect2(24 if dir < 0 else C.W - 54, 208, 30, 30)

const START := Rect2(30, 432, 100, 26)
const CLOSE := Rect2(140, 432, 100, 26)

func _up_pick() -> void:
	var inp = app.inp
	if inp.back() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()
		return
	if bosses.is_empty(): return
	var nv: Vector2i = inp.nav()
	sel = posmod(sel + nv.y, 2)
	var turn := [0, 0]
	turn[sel] = nv.x
	for i in 2:
		for d in [-1, 1]:
			if inp.tapped(_arrow(i, d)):
				sel = i
				turn[i] = d
	if turn[0] != 0:
		bi = posmod(bi + turn[0], bosses.size())
		app.snd.play("pop")
	if turn[1] != 0:
		var all: Array = Content.characters().filter(func(c): return not Content.locked(app.save.d, c))
		var ci: int = all.map(func(c): return c.id).find(str(app.save.d["char"]))
		app.save.d["char"] = all[posmod(ci + turn[1], all.size())].id
		app.save.flush()
		app.snd.play("pop")
	if inp.confirm() or inp.tapped(START): _solo()

func _solo() -> void:
	var d: Dictionary = app.save.d
	if Content.locked(d, Content.character(str(d["char"]))): d["char"] = Content.characters()[0].id
	d.duel_boss = bosses[bi]
	app.save.flush()
	app.snd.play("select")
	var cid: String = Content.form_key(d, str(d["char"]))
	var lk: String = Shop.look(d, str(d["char"]))
	var s := randi()
	start(app, make(bosses[bi], false, [d["name"], "봇"], [cid, cid], [lk, lk], s), 0, s)

func _btn(i: int) -> Rect2:
	var n := btns.size()
	var w: float = (C.W - 28.0 - 7.0 * (n - 1)) / n
	return Rect2(14 + i * (w + 7), 430, w, 26)

const GO := Rect2(75, 400, 120, 28)

func _up_swap(dt: float) -> void:
	var inp = app.inp
	if data.lan and me == 1:   # 게스트: 와 있다고 알리고 기다린다
		ping -= dt
		if ping <= 0.0:
			ping = 1.0
			app.net.send("duel_in", null)
		return
	if data.lan and not peer_in: return
	if t < 1.0 or not (inp.confirm() or inp.tapped(GO)): return
	app.snd.play("select")
	var s := randi()
	if data.lan: app.net.send("dstart", s)
	_second(s)

func _up_end() -> void:
	if t < 0.8: return
	var inp = app.inp
	sel = posmod(sel + inp.nav().x, btns.size())
	var go := ""
	if inp.confirm(): go = btns[sel][1]
	for i in btns.size():
		if inp.tapped(_btn(i)): go = btns[i][1]
	if inp.back(): go = "room" if data.lan else "title"
	if go == "": return
	app.snd.play("select")
	_leave()
	match go:
		"again":
			var s := randi()
			start(app, make(data.boss, false, data.names, data.chars, data.looks, s), 0, s)
		"pick":
			mode = "pick"
			app.snd.music("title")
			sel = 0
			t = 0.0
		"room": _room()
		"quit":
			app.net.close()
			app.pop()
		_:
			app.pop()
			app.snd.music("title")

# ══ 결과
## 첫 판의 도전자는 자리 1, 둘째 판의 도전자는 자리 0. 내가 도전한 판과 상대가 도전한 판
func mine() -> Dictionary:
	return data.r2 if me == 0 else data.r1

func theirs() -> Dictionary:
	return data.r1 if me == 0 else data.r2

func winner() -> int:
	return Duel.compare(mine(), theirs())

func _res_text(r: Dictionary) -> String:
	return "%.1f초 만에 격파" % r.t if r.down else "%.1f%% 깎음" % (r.dmg * 100.0)

func _seat_name(i: int) -> String:
	return "나" if i == me else ("봇" if not data.lan else str(data.names[i]))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("보스 맡기", C.W / 2, 16, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	match mode:
		"pick": _draw_pick(ui)
		"swap": _draw_swap(ui)
		"end": _draw_end(ui)

func _draw_pick(ui) -> void:
	if bosses.is_empty():
		ui.text(ui.wrap("쓰러뜨린 적이 있는 보스를 맡을 수 있습니다. 쿠로하, 노엘, FA-00, 리라, 시오리, 네페르, 이그나, 아스트레아 가운데 하나를 먼저 쓰러뜨려 보세요.", C.W - 50), C.W / 2, 150, {"align": "center", "color": Color("b8a8c8")})
		ui.button(CLOSE, "닫기", true)
		return
	var bd: Dictionary = Run.find_fight(bosses[bi]).def
	var ch = Content.formed(app.save.d, Content.character(str(app.save.d["char"])))
	var bc := Color(bd.color)
	ui.portrait(app.assets.bosses[bd.id].portraits.base, C.W / 2 - 40, 52, 80, Color.WHITE, bc if sel == 0 else Color("5a4a7a"))
	ui.text("%s  %s" % [bd.title, bd.name], C.W / 2, 136, {"align": "center", "color": bc})
	var lk: String = Shop.look(app.save.d, ch.id)
	ui.portrait(app.assets.chars[lk].portraits.base, C.W / 2 - 40, 166, 80, Color.WHITE, Color(ch.color) if sel == 1 else Color("5a4a7a"))
	ui.text(ch.name, C.W / 2, 250, {"align": "center", "color": ch.color})
	for i in 2:
		for d in [-1, 1]: ui.button(_arrow(i, d), "◀" if d < 0 else "▶", sel == i)
	var tc: bool = app.inp.touch_seen
	var lines := [
		"한 번은 보스를 맡고, 한 번은 도전합니다.",
		"보스를 더 많이 깎은 쪽이 이깁니다.",
		"둘 다 쓰러뜨렸으면 빠른 쪽이 이깁니다.",
		"",
		"보스는 좌우로 움직이며 싸웁니다.",
		"아래 단추로 기술, 기믹, 쏘기를 씁니다." if tc else "1·2·3 기술  4 기믹  Space 쏘기(누르고 있기)",
		"",
		"도전자는 목숨 %d개, 무작위 공용 카드 %d장," % [C.DUEL.lives, C.DUEL.cards],
		"제한 시간은 %d초입니다. 보상은 없습니다." % int(C.DUEL.time),
	]
	for i in lines.size(): ui.text(lines[i], C.W / 2, 278 + i * 15, {"size": "s", "align": "center", "color": Color("d8c8e8") if i < 3 else Color("a898b8")})
	ui.button(START, "시작", true)
	ui.button(CLOSE, "닫기", false)

## 한 판의 결과 상자: 누가 누구에게 도전해 얼마나 깎았나
func _box(ui, y: float, seat: int, r: Dictionary, hi: bool) -> void:
	var bd: Dictionary = Run.find_fight(data.boss).def
	var ch = Content.character(str(data.chars[seat]))
	var col := Color("ffd24a") if hi else Color("5a4a7a")
	ui.panel(16, y, C.W - 32, 74, col)
	var lk: String = str(data.looks[seat])
	ui.portrait(app.assets.chars[lk if app.assets.chars.has(lk) else ch.id].portraits.base, 24, y + 9, 56, Color.WHITE, ch.color)
	ui.text("%s · %s" % [_seat_name(seat), ch.name], 90, y + 9, {"size": "s", "color": ch.color})
	ui.text(_res_text(r), 90, y + 24, {"color": Color("ffe46a") if r.down else Color.WHITE})
	ui.rect(90, y + 45, 150, 6, Color("08060c"))
	ui.rect(91, y + 46, roundf(148.0 * r.dmg), 4, Color("ff5a6a"))
	ui.text("보스: %s" % _seat_name(1 - seat), 90, y + 56, {"size": "s", "color": Color(bd.color)})

func _draw_cards(ui, y: float) -> void:
	ui.text("도전자의 카드", C.W / 2, y, {"size": "s", "align": "center", "color": Color("8ad4ff")})
	ui.text(" · ".join(data.cards.map(func(id): return Duel.card_name(id))), C.W / 2, y + 14, {"size": "s", "align": "center", "color": Color("d8c8e8")})

func _draw_swap(ui) -> void:
	ui.text("첫 판이 끝났습니다", C.W / 2, 70, {"align": "center", "color": Color("d8c8e8")})
	_box(ui, 96, 1, data.r1, true)
	ui.text("역할을 바꿉니다", C.W / 2, 200, {"size": "l", "align": "center", "color": Color("ffe46a")})
	var goal: String = "%.1f초보다 빨리 쓰러뜨리면" % data.r1.t if data.r1.down else "%.1f%%보다 많이 깎으면" % (data.r1.dmg * 100.0)
	if me == 0: ui.text("이번에는 도전자입니다.\n%s 이깁니다." % goal, C.W / 2, 238, {"size": "s", "align": "center", "color": Color("9affc8")})
	else: ui.text("이번에는 보스입니다. 버텨 보세요.", C.W / 2, 238, {"size": "s", "align": "center", "color": Color("9affc8")})
	_draw_cards(ui, 276)
	var dots := ".".repeat(1 + int(t * 2.0) % 3)
	if data.lan and me == 1: ui.text("방장이 시작하기를 기다리는 중" + dots, C.W / 2, 406, {"size": "s", "align": "center"})
	elif data.lan and not peer_in: ui.text("%s 님을 기다리는 중%s" % [data.names[1], dots], C.W / 2, 406, {"size": "s", "align": "center"})
	else: ui.button(GO, "둘째 판 시작", true)

func _draw_end(ui) -> void:
	var w := winner()
	ui.text("승리!" if w > 0 else ("무승부" if w == 0 else "패배…"), C.W / 2, 62, {"size": "l", "align": "center", "color": Color("ffe46a") if w >= 0 else Color("ff8a7a")})
	_box(ui, 104, me, mine(), w > 0)
	_box(ui, 188, 1 - me, theirs(), w < 0)
	_draw_cards(ui, 284)
	for i in btns.size(): ui.button(_btn(i), btns[i][0], i == sel, {"size": ui.fit(btns[i][0], _btn(i).size.x - 12, ["m", "s"])})

func state() -> Dictionary:
	return {"screen": "duel", "mode": mode, "boss": bosses[bi] if bi < bosses.size() else "", "peer": peer_in, "r1": data.get("r1", {}), "r2": data.get("r2", {})}

func test(cmd: String) -> void:
	match cmd:
		"go": _solo()
		"next":   # 둘째 판으로
			t = 9.0
			app.inp.taps.append(GO.get_center())
			_up_swap(0.0)
