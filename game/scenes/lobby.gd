# 같이 하기(LAN) 로비: 방 만들기, 방 찾기, 참여 요청과 승인.
#   게스트는 같은 네트워크의 방 목록에서 골라 요청하고, 호스트가 수락해야 들어간다. 거절당하면 그 방에는 1분 동안 다시 요청할 수 없다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const Run = preload("res://game/run/run.gd")
const Net = preload("res://game/core/net.gd")
const Shop = preload("res://game/content/shop.gd")
const Duel = preload("res://game/content/duel.gd")

var app
var net
var mode := "menu"        # menu / host / browse / ip / asking / ready
var sel := 0
var msg := ""
var req := {}             # 호스트: 지금 답해야 하는 참여 요청
var ip_text := ""
var t := 0.0
var rush := false         # 호스트가 고른 모드가 보스 러시인가 (lmode 와 같이 움직인다)
var lmode := "normal"     # 호스트가 고른 모드: normal 일반, rush 보스 러시, practice 보스 연습, duel 보스 맡기
var depth := 0            # 호스트가 고른 심도 (일반·러시)
var pr := {}              # 보스 연습: { boss, phase } (호스트가 고른다. 고를 수 있는 보스는 호스트가 쓰러뜨린 보스)
var du_boss := ""         # 보스 맡기: 호스트가 고른 보스
var host_cfg := {}        # 게스트: 호스트가 알려 준 모드 요약 { text }
var peer_in := true       # 상대도 방(로비)에 있다. 한 판이 끝나고 돌아오면 상대가 올 때까지 false
var peer_char := ""       # 방: 상대가 고른 캐릭터 id 와 모습 (서로 "char" 로 알린다)
var peer_look := ""
var peer_busy := false    # 방: 상대가 정보·상점·도감·설정 화면을 보는 중 (방장은 시작할 수 없다)
var away := false         # 방: 내가 그런 화면을 열었다 (돌아오면 상대에게 알린다)
const TOOLS := [["정보", "info"], ["상점", "shop"], ["도감", "codex"], ["설정", "settings"]]

## room: 한 판이 끝나고 연결을 유지한 채 방으로 돌아왔다
func _init(a, room := false, rush_ := false, prac := {}, duel_ := "") -> void:
	app = a
	net = app.net
	rush = rush_
	lmode = "rush" if rush_ else "normal"
	depth = clampi(int(app.save.d.get("depth", 0)), 0, int(app.save.d.get("depth_max", 0)))
	if not prac.is_empty():
		lmode = "practice"
		pr = {"boss": str(prac.get("boss", "")), "phase": int(prac.get("phase", 0))}
	if duel_ != "":
		lmode = "duel"
		du_boss = duel_
	if room:
		if net.coop():
			mode = "ready"
			peer_in = false
			net.send("room", null)   # 상대가 방에 와 있으면 "room2" 로 답한다
			peer_char = net.partner_char
			peer_look = net.partner_look
		elif net.role == "host":
			mode = "host"
			msg = "상대와 연결이 끊어졌습니다."
		else:
			net.close()
			msg = "상대와 연결이 끊어졌습니다."
	net.join_request.connect(_on_request)
	net.joined.connect(_on_joined)
	net.refused.connect(_on_refused)
	net.lost.connect(_on_lost)
	net.message.connect(_on_message)
	net.my_look = Shop.look(app.save.d, str(app.save.d["char"]))

func _leave() -> void:
	for pair in [[net.join_request, _on_request], [net.joined, _on_joined], [net.refused, _on_refused], [net.lost, _on_lost], [net.message, _on_message]]:
		if pair[0].is_connected(pair[1]): pair[0].disconnect(pair[1])

func _on_request(info: Dictionary) -> void:
	req = info
	app.snd.play("ready")

func _on_joined(_info: Dictionary) -> void:
	mode = "ready"
	peer_in = true
	peer_busy = false
	if net.role == "host":
		peer_char = net.partner_char
		peer_look = net.partner_look
	_send_char()
	if net.role == "host": _send_cfg()
	msg = ""
	app.snd.play("powerup")

func _on_refused(reason: String, wait: float) -> void:
	mode = "browse"
	match reason:
		"rejected": msg = "참여가 거절됐습니다. %d초 뒤에 다시 요청할 수 있습니다." % ceil(wait)
		"locked": msg = "거절된 방입니다. %d초 뒤에 다시 요청할 수 있습니다." % ceil(wait)
		"version": msg = "게임 버전이 서로 다릅니다. 둘 다 최신으로 업데이트해 주세요."
		"full": msg = "이미 다른 사람이 들어가 있는 방입니다."
		_: msg = "연결하지 못했습니다."
	net.browse_start()

func _on_lost() -> void:
	if mode == "ready":
		msg = "상대와 연결이 끊어졌습니다."
		if net.role == "host": mode = "host"
		else:
			mode = "browse"
			net.browse_start()

func _on_message(kind: String, data) -> void:
	if kind == "cancel": req = {}
	elif kind == "room" or kind == "room2":
		peer_in = true
		peer_busy = false
		if kind == "room": net.send("room2", null)
		_send_char()
		if net.role == "host": _send_cfg()
	elif kind == "char" and data is Dictionary:
		peer_char = str(data.get("char", ""))
		peer_look = str(data.get("look", peer_char))
		if net.role == "host":
			net.partner_char = peer_char
			net.partner_look = peer_look
			net.partner_deck = data.deck if data.get("deck") is Dictionary else {}
	elif kind == "busy": peer_busy = bool(data)
	elif kind == "cfg" and data is Dictionary: host_cfg = data
	elif kind == "start" and net.role == "guest" and str(data.get("duel", "")) != "": _start_duel(str(data.duel), int(data.seed), data.names, 1, data.chars, data.looks)
	elif kind == "start" and net.role == "guest": _start(int(data.seed), data.names, 1, data.chars, data.get("looks", []), bool(data.get("rush", false)), {"depth": int(data.get("depth", 0)), "practice": data.get("practice", {}), "decks": data.get("decks", [])})

## 시작 신호에 실어 보낼 두 사람의 캐릭터 id (호스트, 게스트).
func _chars() -> Array:
	return [Content.form_key(app.save.d, str(app.save.d["char"])), net.partner_char]

## 시작 신호에 실어 보낼 두 사람의 모습 id (장착한 스킨, 없으면 캐릭터 id). 받는 쪽은 Shop.valid_look 으로 확인하고, 그림이 없으면 기본 그림
func _looks() -> Array:
	return [Shop.look(app.save.d, str(app.save.d["char"])), net.partner_look if net.partner_look != "" else net.partner_char.get_slice("#", 0)]

## 내 카드 구성 (deck.gd 바꿈표). 시작 신호에는 두 사람 것을 함께 싣는다. 양쪽이 같은 카드를 뽑아야 한다
func _my_deck() -> Dictionary:
	return Deck.of(app.save.d, Content.formed(app.save.d, Content.character(str(app.save.d["char"]))))

func _decks() -> Array:
	return [_my_deck(), net.partner_deck]

## 내 캐릭터와 모습을 상대에게 알린다 (방에서 바꿀 때마다)
func _send_char() -> void:
	var cid := str(app.save.d["char"])
	net.my_look = Shop.look(app.save.d, cid)
	net.send("char", {"char": Content.form_key(app.save.d, cid), "look": net.my_look, "deck": _my_deck()})

## 해금된 캐릭터 중에서 dir 쪽으로 넘긴다
func _pick(dir: int) -> void:
	var all: Array = Content.characters().filter(func(c): return not Content.locked(app.save.d, c))
	if all.is_empty(): return
	var cur = Content.character(str(app.save.d["char"]))
	var i: int = all.find(cur)
	app.save.d["char"] = all[posmod(i + dir, all.size()) if i >= 0 else 0].id
	app.save.flush()
	app.snd.play("select")
	_send_char()

## 무작위: 해금한 캐릭터 중 하나로 바꾸고 상대에게 알린다
func _random() -> void:
	app.snd.play("select")
	var c = Content.random_char(app.save.d, str(app.save.d["char"]))
	if c == null: return
	app.save.d["char"] = c.id
	app.save.flush()
	_send_char()

## 이름. 두 번째 전투 방식이면 방식 이름을 붙인다
static func _who(c) -> String:
	return "%s · %s" % [c.name, c.form_name] if c.get("form") == 2 else c.name

func _rand_btn() -> Rect2:
	return Rect2(C.W - 66, 146, 46, 17)

func _tool(i: int) -> Rect2:
	return Rect2(14 + i * 62, 300, 58, 22)

func _arrow(dir: int) -> Rect2:
	return Rect2(20, 166, 26, 26) if dir < 0 else Rect2(C.W - 46, 166, 26, 26)

## 방에서 정보·상점·도감·설정을 연다. 여는 동안 상대에게 알려 방장이 시작하지 못하게 한다
func _open_tool(what: String) -> void:
	var sc = null
	match what:
		"info":
			var ch = Content.character(str(app.save.d["char"]))
			if ch: sc = load("res://game/scenes/charinfo.gd").new(app, ch)
		"shop": sc = load("res://game/scenes/shop.gd").new(app)
		"codex": sc = load("res://game/scenes/codex.gd").new(app)
		"settings": sc = load("res://game/scenes/settings.gd").new(app)
	if sc == null: return
	app.snd.play("select")
	away = true
	net.send("busy", true)
	app.push(sc)

func _start(seed_: int, names: Array, me: int, char_ids: Array, looks: Array = [], rush_ := false, opt := {}) -> void:
	_leave()
	# 지난 판에 받아 두고 못 꺼낸 것을 비운다
	net.in_events.clear(); net.in_reqs.clear()
	net.snap = null; net.gstate = null
	var chs: Array = []
	for cid in char_ids:
		var ch = Content.character(str(cid))
		chs.append(ch if ch else Content.characters()[0])
	var Play = load("res://game/scenes/play.gd")
	# 모습 id 는 캐릭터 순서와 같다. 받은 값이 이상하면(옛 버전·모르는 스킨) Run 이 캐릭터 기본 모습으로 되돌린다
	var lk: Array = looks.slice(0, chs.size()) if looks.size() >= chs.size() else []
	app.replace(Play.new(app, Run.new(app, chs, seed_, "host" if me == 0 else "guest", me, names, lk, rush_, opt)))

## 보스 맡기: 첫 판은 방장이 보스를 맡는다 (scenes/duel.gd)
func _start_duel(boss: String, seed_: int, names: Array, me: int, chars: Array, looks: Array) -> void:
	_leave()
	var Dl = load("res://game/scenes/duel.gd")
	Dl.start(app, Dl.make(boss, true, names, chars, looks, seed_), me, seed_)

## 호스트가 연습에 고를 수 있는 보스 (호스트가 한 번 쓰러뜨린 보스, 도감 차례)
func _prac_list() -> Array:
	return Content.codex_entries().map(func(en): return en.def).filter(func(d): return int(app.save.d.codex.get(d.id, {}).get("down", 0)) > 0)

## 고를 수 있는 모드 차례
func _modes() -> Array:
	var m := ["normal"]
	if Content.rush_open(app.save.d): m.append("rush")
	if not _prac_list().is_empty(): m.append("practice")
	if not Duel.open_list(app.save.d).is_empty(): m.append("duel")
	return m

static func _mode_name(m: String) -> String:
	return {"normal": "일반", "rush": "보스 러시", "practice": "보스 연습", "duel": "보스 맡기"}.get(m, m)

## 모드 줄 아래의 고르기 칸 (심도, 또는 연습할 보스·페이즈)
func _opt(i: int) -> Rect2:
	return Rect2(20, 332 + i * 26, C.W - 40, 22)

func _oarr(i: int, dir: int) -> Rect2:
	var r := _opt(i)
	return Rect2(r.position.x + 2 if dir < 0 else r.end.x - 28, r.position.y, 26, 22)

func _prac_def() -> Dictionary:
	for d in _prac_list():
		if d.id == str(pr.get("boss", "")): return d
	return {}

## 호스트: 고른 모드를 상대 화면에 알린다
func _send_cfg() -> void:
	var tx: String = _mode_name(lmode)
	if lmode == "practice":
		var d := _prac_def()
		if not d.is_empty(): tx += " · %s %d페이즈" % [d.name, int(pr.get("phase", 0)) + 1]
	elif lmode == "duel": tx += " · %s" % Run.find_fight(du_boss).def.name
	elif depth > 0: tx += " · 심도 %d" % depth
	net.send("cfg", {"text": tx})

func _btn(i: int) -> Rect2:
	return Rect2(45, 150 + i * 32, 180, 26)

func _back() -> Rect2:
	return Rect2(75, C.H - 40, 120, 24)

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	var back: bool = inp.back() or inp.tapped(_back())
	match mode:
		"menu":
			var items := ["방 만들기", "방 찾기", "주소로 참여"]
			sel = posmod(sel + inp.nav().y, items.size())
			var go := -1
			if inp.confirm(): go = sel
			for i in items.size():
				if inp.tapped(_btn(i)): go = i
			if go == 0:
				if net.host_start():
					mode = "host"
					msg = ""
				else: msg = "방을 열지 못했습니다. 이미 열려 있는 게임이 있는지 확인해 주세요."
			elif go == 1:
				net.browse_start()
				mode = "browse"
				sel = 0
				msg = ""
			elif go == 2:
				net.browse_start()
				mode = "ip"
				ip_text = ""
				if app.mobile: DisplayServer.virtual_keyboard_show("", Rect2(), DisplayServer.KEYBOARD_TYPE_NUMBER_DECIMAL)
			if back:
				_leave()
				net.close()
				app.pop()
		"host":
			if not req.is_empty():
				# 참여 요청에 답한다
				var ans := 0
				if inp.confirm() or inp.tapped(_btn(2)): ans = 1
				elif back or inp.tapped(_btn(3)): ans = -1
				if ans != 0:
					net.answer(ans > 0)
					req = {}
			elif back:
				net.close()
				mode = "menu"
		"browse":
			var hs: Array = net.hosts.values()
			hs.sort_custom(func(a, b): return a.name < b.name)
			sel = clampi(sel + inp.nav().y, 0, max(0, hs.size() - 1))
			var go2 := -1
			if inp.confirm() and hs.size() > 0: go2 = sel
			for i in hs.size():
				if inp.tapped(_host_row(i)): go2 = i
			if go2 >= 0:
				var h: Dictionary = hs[go2]
				sel = go2
				var left: float = net.lock_left(h.id)
				if left > 0.0: msg = "거절된 방입니다. %d초 뒤에 다시 요청할 수 있습니다." % ceil(left)
				elif h.build != app.build: msg = "게임 버전이 서로 다릅니다. 둘 다 최신으로 업데이트해 주세요."
				elif h.full: msg = "이미 다른 사람이 들어가 있는 방입니다."
				else:
					mode = "asking"
					msg = ""
					net.join(h.ip, h.id)
			if back:
				net.close()
				mode = "menu"
		"ip":
			for ch in inp.text_input:
				if (ch in "0123456789.") and ip_text.length() < 15: ip_text += ch
			if inp.key_hit(KEY_BACKSPACE): ip_text = ip_text.substr(0, max(0, ip_text.length() - 1))
			elif inp.key_hit(KEY_ESCAPE) or inp.tapped(_back()):
				if app.mobile: DisplayServer.virtual_keyboard_hide()
				mode = "menu"
			elif (inp.key_hit(KEY_ENTER) or inp.key_hit(KEY_KP_ENTER) or inp.tapped(_btn(3))) and ip_text.is_valid_ip_address():
				if app.mobile: DisplayServer.virtual_keyboard_hide()
				mode = "asking"
				msg = ""
				net.join(ip_text, "ip:" + ip_text)
		"asking":
			if back:
				net.browse_start()
				mode = "browse"
		"ready":
			if away:   # 정보·상점 등에서 돌아왔다: 바뀐 캐릭터·모습을 알린다
				away = false
				net.send("busy", false)
				_send_char()
			# 상점에서 해금·초기화로 저장된 캐릭터가 잠겼으면 해금된 첫 캐릭터로
			var cur = Content.character(str(app.save.d["char"]))
			if cur == null or Content.locked(app.save.d, cur): _pick(0)
			var turn: int = inp.nav().x
			if inp.tapped(_arrow(-1)): turn = -1
			elif inp.tapped(_arrow(1)): turn = 1
			if turn != 0:
				_pick(turn)
				return
			if inp.random_hit() or inp.tapped(_rand_btn()):
				_random()
				return
			for i in TOOLS.size():
				if inp.tapped(_tool(i)):
					_open_tool(TOOLS[i][1])
					return
			var modes: Array = _modes()
			if not modes.has(lmode): lmode = "normal"
			if net.role == "host" and lmode == "practice" and _prac_def().is_empty(): pr = {"boss": _prac_list()[0].id, "phase": 0}
			if net.role == "host" and lmode == "duel" and not Duel.open_list(app.save.d).has(du_boss): du_boss = Duel.open_list(app.save.d)[0]
			if net.role == "host" and modes.size() > 1 and inp.tapped(_btn(2)):
				lmode = modes[posmod(modes.find(lmode) + 1, modes.size())]
				rush = lmode == "rush"
				if lmode == "duel" and du_boss == "": du_boss = Duel.open_list(app.save.d)[0]
				app.snd.play("select")
				_send_cfg()
			elif net.role == "host" and _host_opts(inp):
				_send_cfg()
			elif net.role == "host" and peer_in and not peer_busy and (inp.confirm() or inp.tapped(_btn(3))):
				var seed_ := randi()
				var names := [app.save.d["name"], net.partner_name]
				if lmode == "duel":
					net.send("start", {"seed": seed_, "names": names, "chars": _chars(), "looks": _looks(), "duel": du_boss})
					_start_duel(du_boss, seed_, names, 0, _chars(), _looks())
					return
				var prac: Dictionary = {"boss": pr.boss, "phase": int(pr.phase), "zone": 1, "ups": false} if lmode == "practice" else {}
				var dp: int = depth if lmode != "practice" else 0
				var dk := _decks()
				net.send("start", {"seed": seed_, "names": names, "chars": _chars(), "looks": _looks(), "rush": rush, "depth": dp, "practice": prac, "decks": dk})
				_start(seed_, names, 0, _chars(), _looks(), rush, {"depth": dp, "practice": prac, "decks": dk})
			elif back:
				net.close()
				mode = "menu"

## 호스트: 심도·연습 보스·페이즈의 ◀▶. 바뀌었으면 true
func _host_opts(inp) -> bool:
	var ch := false
	if lmode == "practice":
		var ls: Array = _prac_list()
		var bi: int = maxi(0, ls.map(func(d): return d.id).find(str(pr.get("boss", ""))))
		for d in [-1, 1]:
			if inp.tapped(_oarr(0, d)):
				pr = {"boss": ls[posmod(bi + d, ls.size())].id, "phase": 0}
				ch = true
			if inp.tapped(_oarr(1, d)):
				var pd := _prac_def()
				if not pd.is_empty(): pr.phase = posmod(int(pr.phase) + d, pd.phases.size())
				ch = true
	elif lmode == "duel":
		var bl: Array = Duel.open_list(app.save.d)
		for d in [-1, 1]:
			if inp.tapped(_oarr(0, d)):
				du_boss = bl[posmod(bl.find(du_boss) + d, bl.size())]
				ch = true
	elif int(app.save.d.get("depth_max", 0)) > 0:
		for d in [-1, 1]:
			if inp.tapped(_oarr(0, d)):
				depth = posmod(depth + d, int(app.save.d.depth_max) + 1)
				ch = true
	if ch: app.snd.play("pop")
	return ch

func _host_row(i: int) -> Rect2:
	return Rect2(20, 120 + i * 30, C.W - 40, 26)

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.94)
	ui.text("같이 하기", C.W / 2, 18, {"size": "l", "align": "center"})
	ui.text("같은 와이파이(공유기)에 있는 두 사람이 함께 합니다", C.W / 2, 50, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	ui.text("내 이름  %s" % app.save.d["name"], C.W / 2, 66, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	var dots := ".".repeat(1 + int(t * 2.0) % 3)
	match mode:
		"menu":
			var items := ["방 만들기", "방 찾기", "주소로 참여"]
			for i in items.size(): ui.button(_btn(i), items[i], i == sel)
			ui.text("체력은 둘이 함께 쓰고, 강화는 각자 고릅니다.\n같이 하는 동안에는 이야기 대화가 나오지 않습니다.", C.W / 2, 260, {"size": "s", "align": "center", "color": Color("8a7a9a")})
		"host":
			ui.text("방을 열었습니다", C.W / 2, 100, {"align": "center", "color": Color("9affc8")})
			var ip: String = Net.local_ip()
			ui.text("주소  %s" % (ip if ip != "" else "확인할 수 없음"), C.W / 2, 120, {"size": "s", "align": "center", "color": Color("b8a8c8")})
			if req.is_empty(): ui.text("참여를 기다리는 중" + dots, C.W / 2, 180, {"align": "center"})
			else:
				ui.panel(20, 150, C.W - 40, 60, Color("ffd24a"))
				ui.text("%s 님이\n들어오고 싶어 합니다" % req.name, C.W / 2, 162, {"align": "center"})
				ui.button(_btn(2), "수락", true)
				ui.button(_btn(3), "거절 (1분간 다시 요청 못 함)", false, {"size": "s"})
		"browse":
			var hs: Array = net.hosts.values()
			hs.sort_custom(func(a, b): return a.name < b.name)
			ui.text("열려 있는 방", C.W / 2, 96, {"size": "s", "align": "center", "color": Color("8ad4ff")})
			if hs.is_empty(): ui.text("찾는 중" + dots, C.W / 2, 150, {"align": "center", "color": Color("b8a8c8")})
			for i in hs.size():
				var h: Dictionary = hs[i]
				var left: float = net.lock_left(h.id)
				var tag := ""
				if left > 0.0: tag = "  (%d초 뒤)" % ceil(left)
				elif h.build != app.build: tag = "  (버전 다름)"
				elif h.full: tag = "  (가득 참)"
				var lb: String = "%s 님의 방%s" % [h.name, tag]
				ui.button(_host_row(i), lb, i == sel, {"size": ui.fit(lb, C.W - 48, ["m", "s"]), "color": Color("8a7a9a") if tag != "" else Color.WHITE})
			ui.text("방이 보이지 않으면 '주소로 참여'를 써 보세요.", C.W / 2, C.H - 76, {"size": "s", "align": "center", "color": Color("6a5a7a")})
		"ip":
			ui.text("방을 연 기기의 주소를 입력하세요", C.W / 2, 110, {"size": "s", "align": "center", "color": Color("b8a8c8")})
			ui.panel(45, 140, 180, 28, Color("ffd24a"))
			ui.text(ip_text + ("_" if int(t * 2.0) % 2 == 0 else ""), C.W / 2, 148, {"align": "center"})
			ui.button(_btn(3), "참여 요청", ip_text.is_valid_ip_address())
		"asking":
			ui.text("방 주인의 수락을 기다리는 중" + dots, C.W / 2, 180, {"align": "center"})
		"ready":
			ui.text("%s 님과 연결됐습니다" % net.partner_name, C.W / 2, 130, {"align": "center", "color": Color("9affc8")})
			var mine = Content.character(app.save.d["char"])
			ui.button(_arrow(-1), "◀", false)
			ui.button(_arrow(1), "▶", false)
			ui.button(_rand_btn(), "무작위", false, {"size": "s"})
			var mn: String = _who(Content.formed(app.save.d, mine)) if mine else ""
			ui.text("내 캐릭터", C.W / 2, 158, {"size": "s", "align": "center", "color": Color("8a7a9a")})
			ui.text(mn, C.W / 2, 172, {"size": ui.fit(mn, C.W - 104, ["m", "s"]), "align": "center", "color": mine.color if mine else Color.WHITE})
			var pc = Content.character(peer_char)
			if pc: ui.text("%s 님  %s" % [net.partner_name, _who(pc)], C.W / 2, 194, {"size": "s", "align": "center", "color": Color("b8a8c8")})
			for i in TOOLS.size(): ui.button(_tool(i), TOOLS[i][0], false, {"size": "s"})
			if peer_busy: ui.text("%s 님이 메뉴를 보는 중%s" % [net.partner_name, dots], C.W / 2, 280, {"size": "s", "align": "center", "color": Color("ffb8a0")})
			if net.role == "host":
				if _modes().size() > 1: ui.button(_btn(2), "모드: " + _mode_name(lmode), false)
				var rows: Array = []
				if lmode == "practice":
					var pd := _prac_def()
					if not pd.is_empty():
						var pn: Array = pd.get("phase_names", [])
						var ph: int = int(pr.get("phase", 0))
						rows = [["보스", pd.name, Color(pd.color)], ["시작 페이즈", "%d %s" % [ph + 1, pn[ph] if ph < pn.size() else ""], Color.WHITE]]
				elif lmode == "duel":
					var bd2: Dictionary = Run.find_fight(du_boss).get("def", {})
					if not bd2.is_empty(): rows = [["보스", bd2.name, Color(bd2.color)]]
					ui.text("첫 판은 방장이 보스, 둘째 판은 상대가 보스를 맡습니다", C.W / 2, 362, {"size": "s", "align": "center", "color": Color("b8a8c8")})
				elif int(app.save.d.get("depth_max", 0)) > 0:
					rows = [["심도", "%d" % depth if depth > 0 else "끔", Color("ff9a6a")]]
				for i in rows.size():
					var r := _opt(i)
					ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("5a4a7a"))
					ui.text("◀", _oarr(i, -1).get_center().x, r.position.y + 5, {"size": "s", "align": "center", "color": rows[i][2]})
					ui.text("▶", _oarr(i, 1).get_center().x, r.position.y + 5, {"size": "s", "align": "center", "color": rows[i][2]})
					var lb: String = "%s  %s" % [rows[i][0], rows[i][1]]
					ui.text(lb, C.W / 2, r.position.y + 5, {"size": "s", "align": "center", "color": rows[i][2]})
				if peer_in and not peer_busy: ui.button(_btn(3), "시작하기", true)
				else: ui.text("%s 님이 방으로 돌아오기를 기다리는 중%s" % [net.partner_name, dots], C.W / 2, 254, {"size": "s", "align": "center", "color": Color("b8a8c8")})
			else:
				ui.text("방 주인이 시작하기를 기다리는 중" + dots, C.W / 2, 254, {"size": "s", "align": "center"})
				if host_cfg.has("text"): ui.text("모드: " + str(host_cfg.text), C.W / 2, 222, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	if msg != "": ui.text(ui.wrap(msg, C.W - 40, "s"), C.W / 2, C.H - 100, {"size": "s", "align": "center", "color": Color("ffd24a")})
	ui.button(_back(), "뒤로", false)

func state() -> Dictionary:
	return {"screen": "lobby", "mode": mode, "hosts": net.hosts.size(), "msg": msg, "partner": net.partner_name}

func test(cmd: String) -> void:
	match cmd:
		"host":
			net.host_start()
			mode = "host"
		"browse":
			net.browse_start()
			mode = "browse"
		"joinlocal":
			mode = "asking"
			net.join("127.0.0.1", "local")
		"accept": 
			if not req.is_empty():
				net.answer(true)
				req = {}
		"reject":
			if not req.is_empty():
				net.answer(false)
				req = {}
		"duel":
			var nm := [app.save.d["name"], net.partner_name]
			net.send("start", {"seed": 77, "names": nm, "chars": _chars(), "looks": _looks(), "duel": "kuroha"})
			_start_duel("kuroha", 77, nm, 0, _chars(), _looks())
		"start":
			var seed_ := 1234
			var names := [app.save.d["name"], net.partner_name]
			net.send("start", {"seed": seed_, "names": names, "chars": _chars(), "looks": _looks(), "decks": _decks()})
			_start(seed_, names, 0, _chars(), _looks(), false, {"decks": _decks()})
