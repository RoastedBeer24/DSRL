# 같이 하기(LAN) 로비: 방 만들기, 방 찾기, 참여 요청과 승인.
#   게스트는 같은 네트워크의 방 목록에서 골라 요청하고, 호스트가 수락해야 들어간다. 거절당하면 그 방에는 1분 동안 다시 요청할 수 없다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Run = preload("res://game/run/run.gd")
const Net = preload("res://game/core/net.gd")
const Shop = preload("res://game/content/shop.gd")

var app
var net
var mode := "menu"        # menu / host / browse / ip / asking / ready
var sel := 0
var msg := ""
var req := {}             # 호스트: 지금 답해야 하는 참여 요청
var ip_text := ""
var t := 0.0
var rush := false         # 호스트가 고른 모드 (보스 러시)
var peer_in := true       # 상대도 방(로비)에 있다. 한 판이 끝나고 돌아오면 상대가 올 때까지 false

## room: 한 판이 끝나고 연결을 유지한 채 방으로 돌아왔다
func _init(a, room := false, rush_ := false) -> void:
	app = a
	net = app.net
	rush = rush_
	if room:
		if net.coop():
			mode = "ready"
			peer_in = false
			net.send("room", null)   # 상대가 방에 와 있으면 "room2" 로 답한다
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
		if kind == "room": net.send("room2", null)
	elif kind == "start" and net.role == "guest": _start(int(data.seed), data.names, 1, data.chars, data.get("looks", []), bool(data.get("rush", false)))

## 시작 신호에 실어 보낼 두 사람의 캐릭터 id (호스트, 게스트).
func _chars() -> Array:
	return [app.save.d["char"], net.partner_char]

## 시작 신호에 실어 보낼 두 사람의 모습 id (장착한 스킨, 없으면 캐릭터 id). 받는 쪽은 Shop.valid_look 으로 확인하고, 그림이 없으면 기본 그림
func _looks() -> Array:
	return [Shop.look(app.save.d, str(app.save.d["char"])), net.partner_look if net.partner_look != "" else net.partner_char]

func _start(seed_: int, names: Array, me: int, char_ids: Array, looks: Array = [], rush_ := false) -> void:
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
	app.replace(Play.new(app, Run.new(app, chs, seed_, "host" if me == 0 else "guest", me, names, lk, rush_)))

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
			if net.role == "host" and Content.rush_open(app.save.d) and inp.tapped(_btn(2)):
				rush = not rush
				app.snd.play("select")
			elif net.role == "host" and peer_in and (inp.confirm() or inp.tapped(_btn(3))):
				var seed_ := randi()
				var names := [app.save.d["name"], net.partner_name]
				net.send("start", {"seed": seed_, "names": names, "chars": _chars(), "looks": _looks(), "rush": rush})
				_start(seed_, names, 0, _chars(), _looks(), rush)
			elif back:
				net.close()
				mode = "menu"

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
			ui.text("%s 님과 연결됐습니다" % net.partner_name, C.W / 2, 150, {"align": "center", "color": Color("9affc8")})
			var mine = Content.character(app.save.d["char"])
			ui.text("내 캐릭터  %s" % (mine.name if mine else ""), C.W / 2, 172, {"size": "s", "align": "center", "color": Color("b8a8c8")})
			if net.role == "host":
				if Content.rush_open(app.save.d): ui.button(_btn(2), "모드: " + ("보스 러시" if rush else "일반"), false)
				if peer_in: ui.button(_btn(3), "시작하기", true)
				else: ui.text("%s 님이 방으로 돌아오기를 기다리는 중%s" % [net.partner_name, dots], C.W / 2, 254, {"size": "s", "align": "center", "color": Color("b8a8c8")})
			else: ui.text("방 주인이 시작하기를 기다리는 중" + dots, C.W / 2, 200, {"size": "s", "align": "center"})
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
		"start":
			var seed_ := 1234
			var names := [app.save.d["name"], net.partner_name]
			net.send("start", {"seed": seed_, "names": names, "chars": _chars(), "looks": _looks()})
			_start(seed_, names, 0, _chars(), _looks())
