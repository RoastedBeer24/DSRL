# 제목 화면: 혼자 하기, 같이 하기(LAN), 보스 도감, 상점, 설정.
# 캐릭터는 초상화 양옆 화살표(좌우 키)로 하나씩 넘기거나, 초상화 아래 얼굴 아이콘 줄에서 눌러 바로 고른다
# (줄은 끌어서 넘겨 볼 수 있고, 고른 캐릭터가 가운데로 온다).
# '무작위'(R, 패드 Y)는 해금한 캐릭터를 잠깐 돌리다가 하나를 고른다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Bg = preload("res://game/run/bg.gd")
const Run = preload("res://game/run/run.gd")
const Shop = preload("res://game/content/shop.gd")

var app
var t := 0.0
var sel := 0
var bg
var ch
var items: Array = []
var msg := ""
var msg_t := 0.0
var buy := false          # 해금: 한 번 더 누르면 산다
var strip_o := 0.0        # 아이콘 줄에서 가운데에 오는 자리 (캐릭터 번호, 소수)
var _sp := {}             # 아이콘 줄을 끄는 손가락: id → 지난 x
var _roll := {}           # 무작위로 도는 중: {t 지난 시간, n 바뀐 수, to 뽑힌 캐릭터}
var _sdrag := 0.0         # 끈 뒤 잠시 그 자리에 둔다 (남은 초)
const STRIP := Rect2(8, 236, 254, 22)   # 아이콘 줄 칸
const SLOT := 22.0                      # 아이콘 사이 (아이콘은 18)
const FACE := Rect2(64, 30, 128, 128)   # 초상화(256)에서 아이콘에 쓸 얼굴 부분
const BADGE_BTN := Rect2(4, 92, 46, 18)       # 배지 (badges.gd)
const DUEL_BTN := Rect2(4, 114, 46, 18)       # 보스 맡기 (duel.gd)
const LAB_BTN := Rect2(4, 70, 46, 18)         # 시험장 (lab.gd): 허수아비 상대로 캐릭터·카드 써 보기
const HIST_BTN := Rect2(220, 92, 46, 18)      # 판 기록 (history.gd)
const MEMO_BTN := Rect2(220, 70, 46, 18)      # 회상록 (memoir.gd): 이야기 다시 보기·음악
const RAND_BTN := Rect2(220, 190, 46, 24)     # 무작위 고르기. 심도 단추의 맞은편
const ROLL := {"t": 0.55, "gap": 0.06}          # 무작위: 도는 시간과 얼굴이 바뀌는 간격 (임시값)
const DEPTH_BTN := Rect2(4, 190, 46, 24)      # 심도: 누르면 심도 창(depth.gd). 키 [ ] 는 바로 한 단계씩

func _init(a) -> void:
	app = a
	ch = Content.character(app.save.d["char"])
	if ch == null: ch = Content.characters()[0]
	bg = Bg.new(Content.final_world(), 3)
	items = [["혼자 하기", "solo"], ["보스 러시", "rush"], ["같이 하기 (LAN)", "coop"], ["보스 도감", "codex"], ["상점", "shop"], ["설정", "settings"]]
	if not app.mobile: items.append(["끝내기", "quit"])
	strip_o = float(Content.characters().find(ch))
	app.snd.music("title")
	app.snd.duck(false)
	app.backdrop = Color("221030")
	app.queue_redraw()
	if app.save.note != "":      # 켤 때 저장을 되살렸다 (save.gd)
		_say(app.save.note)
		msg_t = 7.0
		app.save.note = ""

## 메뉴 줄. 줄이 여섯 개(PC: 끝내기까지)면 간격을 조금 줄여 아래 안내 글자 자리를 남긴다
func _row(i: int) -> Rect2:
	return Rect2(55, 262 + i * (30 if items.size() <= 5 else 27 if items.size() <= 6 else 25), 160, 24)

func _arrow(dir: int) -> Rect2:
	return Rect2(39, 124, 28, 52) if dir < 0 else Rect2(203, 124, 28, 52)

## 캐릭터를 바꾼다. 고른 캐릭터는 저장되고 같이 하기에서도 쓴다.
func _pick(dir: int) -> void:
	var all: Array = Content.characters()
	_pick_to(posmod(all.find(ch) + dir, all.size()))

func _pick_to(i: int) -> void:
	var all: Array = Content.characters()
	if all[i] == ch: return
	ch = all[i]
	_sdrag = 0.0
	app.save.d["char"] = ch.id
	app.save.flush()
	app.snd.play("select")
	buy = false
	msg = ""

## 무작위 고르기를 시작한다
func _random() -> void:
	var to = Content.random_char(app.save.d, ch.id)
	app.snd.play("select")
	if to == null:
		_say("고를 수 있는 다른 캐릭터가 없습니다")
		return
	buy = false
	msg = ""
	_sdrag = 0.0
	_roll = {"t": 0.0, "n": 0, "to": to}

## 도는 동안: 해금한 얼굴들을 스쳐 지나가다가 뽑힌 캐릭터에서 멈춘다. 저장은 멈출 때 한 번만
func _step_roll(dt: float) -> void:
	_roll.t += dt
	if _roll.t >= ROLL.t:
		var to = _roll.to
		_roll = {}
		ch = Content.character(str(app.save.d["char"]))   # 스쳐 간 얼굴을 지우고 정식으로 고른다
		_pick_to(Content.characters().find(to))
		return
	var n: int = int(_roll.t / ROLL.gap)
	if n == _roll.n: return
	_roll.n = n
	var c = Content.random_char(app.save.d, ch.id)
	if c != null: ch = c
	app.snd.play("tick")

## 고른 심도 (연 단계를 넘지 않게)
func _depth() -> int:
	return clampi(int(app.save.d.get("depth", 0)), 0, int(app.save.d.get("depth_max", 0)))

func _locked() -> bool:
	return Content.locked(app.save.d, ch)

## 해금 전에 쓰러뜨려야 하는 보스 이름
func _need_boss() -> String:
	var left: Array = Content.unlock_left(app.save.d, ch)
	if left.is_empty(): return ""
	var d = Content.find_boss(str(left[0]))
	var nm: String = d.name if d != null else str(left[0])
	return nm if left.size() == 1 else "보스 %d명" % left.size()

func _say(s: String) -> void:
	msg = s
	msg_t = 2.5

## 잠긴 캐릭터를 차원석으로 해금한다. 한 번 더 눌러야 산다.
func _unlock() -> void:
	var price: int = Content.price(ch)
	if not Content.unlock_ready(app.save.d, ch):
		app.snd.play("select")
		var left: Array = Content.unlock_left(app.save.d, ch)
		if left.size() > 1:
			var names: Array = left.map(func(id):
				var d = Content.find_boss(str(id))
				return d.name if d != null else str(id))
			# 한 줄에 다 안 들어가서 둘까지만 적는다
			var more := names.size() - 2
			_say("남은 보스 %d: %s%s" % [names.size(), ", ".join(names.slice(0, 2)), " 외 %d" % more if more > 0 else ""])
		else:
			_say("%s 을(를) 한 번 쓰러뜨리면 해금할 수 있습니다" % _need_boss())
		return
	if app.save.d.stones < price:
		app.snd.play("select")
		_say("차원석이 부족합니다 (%d / %d)" % [app.save.d.stones, price])
		return
	if not buy:
		buy = true
		app.snd.play("select")
		_say("한 번 더 누르면 차원석 %d 개로 해금합니다" % price if price > 0 else "한 번 더 누르면 해금합니다")
		return
	buy = false
	app.save.d.stones -= price
	app.save.d.unlocked.append(ch.id)
	app.save.flush()
	app.snd.play("powerup")
	_say("%s 해금!" % ch.name)

func update(dt: float) -> void:
	t += dt
	msg_t = max(0.0, msg_t - dt)
	if msg_t <= 0.0:
		msg = ""
		buy = false
	if not _roll.is_empty():
		_step_roll(dt)
		_update_strip(dt)
		return
	# 설정에서 초기화하고 돌아오면 저장된 캐릭터가 바뀌어 있을 수 있다
	if ch.id != app.save.d["char"] and Content.character(app.save.d["char"]) != null: ch = Content.character(app.save.d["char"])
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, items.size())
	var turn: int = inp.nav().x
	if inp.tapped(_arrow(-1)): turn = -1
	elif inp.tapped(_arrow(1)): turn = 1
	if turn != 0: _pick(turn)
	if inp.random_hit() or inp.tapped(RAND_BTN):
		_random()
		return
	_update_strip(dt)
	# 초상화를 누르면 캐릭터 정보창
	if inp.tapped(Rect2(71, 86, 128, 128)):
		app.snd.play("select")
		app.push(load("res://game/scenes/charinfo.gd").new(app, ch))
		return
	if inp.tapped(BADGE_BTN):
		app.snd.play("select")
		app.push(load("res://game/scenes/badges.gd").new(app))
		return
	if inp.tapped(LAB_BTN):
		app.snd.play("select")
		app.push(load("res://game/scenes/lab.gd").new(app))
		return
	if inp.tapped(DUEL_BTN):
		app.snd.play("select")
		app.push(load("res://game/scenes/duel.gd").new(app))
		return
	if inp.tapped(MEMO_BTN):
		app.snd.play("select")
		app.push(load("res://game/scenes/memoir.gd").new(app))
		return
	if inp.tapped(HIST_BTN):
		app.snd.play("select")
		app.push(load("res://game/scenes/history.gd").new(app))
		return
	var dmax: int = int(app.save.d.get("depth_max", 0))
	if dmax > 0:
		var dd := 0
		if inp.tapped(DEPTH_BTN):
			app.snd.play("select")
			app.push(load("res://game/scenes/depth.gd").new(app))
			return
		if inp.key_hit(KEY_BRACKETRIGHT): dd = 1
		elif inp.key_hit(KEY_BRACKETLEFT): dd = -1
		if dd != 0:
			app.save.d.depth = posmod(int(app.save.d.get("depth", 0)) + dd, dmax + 1)
			app.save.flush()
			app.snd.play("pop")
			var rules: Array = C.DEPTH.rules.filter(func(ru): return ru.lv == int(app.save.d.depth))
			_say("심도 %d: %s" % [app.save.d.depth, rules[0].text] if not rules.is_empty() else "심도 끔")
	var go := ""
	if inp.confirm(): go = items[sel][1]
	for i in items.size():
		if inp.tapped(_row(i)):
			sel = i
			go = items[i][1]
	if go == "rush" and not Content.rush_open(app.save.d):
		app.snd.play("select")
		_say("니힐을 한 번 쓰러뜨리면 열립니다")
		return
	if _locked() and go in ["solo", "coop", "rush"]:
		if go == "solo": _unlock()
		else: _say("먼저 해금해야 같이 할 수 있습니다" if go == "coop" else "먼저 해금해야 합니다")
		return
	match go:
		"solo":
			app.snd.play("select")
			var Play = load("res://game/scenes/play.gd")
			app.replace(Play.new(app, Run.new(app, [Content.formed(app.save.d, ch)], randi(), "solo", 0, [app.save.d["name"]], [], false, {"depth": _depth()})))
		"rush":
			app.snd.play("select")
			var PlayR = load("res://game/scenes/play.gd")
			app.replace(PlayR.new(app, Run.new(app, [Content.formed(app.save.d, ch)], randi(), "solo", 0, [app.save.d["name"]], [], true, {"depth": _depth()})))
		"coop":
			app.snd.play("select")
			app.push(load("res://game/scenes/lobby.gd").new(app))
		"codex":
			app.snd.play("select")
			app.push(load("res://game/scenes/codex.gd").new(app))
		"shop":
			app.snd.play("select")
			app.push(load("res://game/scenes/shop.gd").new(app))
		"settings":
			app.snd.play("select")
			app.push(load("res://game/scenes/settings.gd").new(app))
		"quit": app.get_tree().quit()

## 아이콘 i 의 칸 (게임 좌표)
func _icon(i: int) -> Rect2:
	var cx: float = STRIP.get_center().x + (i - strip_o) * SLOT
	return Rect2(roundf(cx - 9.0), STRIP.position.y + 2.0, 18, 18)

## 아이콘 줄: 끌면 넘겨 보고, 누르면 그 캐릭터. 손을 떼고 잠시 뒤(또는 캐릭터가 바뀌면) 고른 캐릭터가 가운데로
func _update_strip(dt: float) -> void:
	var inp = app.inp
	var n: int = Content.characters().size()
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _sp.has(id):
			if STRIP.has_point(p.start): _sp[id] = p.pos.x
			continue
		strip_o = clampf(strip_o - (p.pos.x - _sp[id]) / SLOT, 0.0, n - 1.0)
		_sp[id] = p.pos.x
		_sdrag = 2.5
	for id in _sp.keys():
		if not inp.pointers.has(id): _sp.erase(id)
	for tp in inp.taps:
		if not STRIP.has_point(tp): continue
		for i in n:
			if _icon(i).grow(2.0).has_point(tp):
				_pick_to(i)
				break
	_sdrag = maxf(0.0, _sdrag - dt)
	if _sp.is_empty() and _sdrag <= 0.0:
		var want := float(Content.characters().find(ch))
		strip_o = lerpf(strip_o, want, 1.0 - exp(-12.0 * dt))
		if absf(strip_o - want) < 0.01: strip_o = want

func _draw_strip(c: CanvasItem) -> void:
	var ui = app.ui
	var all: Array = Content.characters()
	c.draw_rect(STRIP, Color(0.06, 0.04, 0.1, 0.55))
	ui.clip = STRIP
	for i in all.size():
		var r := _icon(i)
		if r.end.x < STRIP.position.x or r.position.x > STRIP.end.x: continue
		var cc = all[i]
		var lk: bool = Content.locked(app.save.d, cc)
		var on: bool = cc == ch
		var por: Dictionary = app.assets.chars[Shop.look(app.save.d, cc.id)].portraits
		var fr: Rect2 = r.grow(1.0).intersection(STRIP)
		if fr.has_area(): c.draw_rect(fr, Color(0.04, 0.03, 0.08))
		var mod: Color = Color(0.3, 0.28, 0.38) if lk else (Color.WHITE if on else Color(0.72, 0.7, 0.8))
		ui.face(por.get("base"), r, FACE, mod)
	ui.clip = Rect2()
	# 고른 캐릭터 테 (아이콘 위, 창 해상도 층이 아니라 게임 층이라 초상화 층보다 먼저 그려진다 → 테는 아이콘 바깥에)
	var rs := _icon(all.find(ch))
	if STRIP.grow(1.0).encloses(rs): c.draw_rect(rs.grow(1.5), ch.color, false, 1.0)
	# 양 끝이 더 있으면 흐린 화살
	if strip_o > 5.0: ui.text("‹", STRIP.position.x + 1, STRIP.position.y + 4, {"size": "s", "color": Color(1, 1, 1, 0.5)})
	if strip_o < all.size() - 6.0: ui.text("›", STRIP.end.x - 5, STRIP.position.y + 4, {"size": "s", "color": Color(1, 1, 1, 0.5)})

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	bg.draw(c, t)
	ui.text("DSRL", C.W / 2, 34, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	ui.text("차원을 꿰매는 탄막 로그라이트", C.W / 2, 64, {"size": "s", "align": "center", "color": Color("d8c8e8")})
	var por: Dictionary = app.assets.chars[Shop.look(app.save.d, ch.id)].portraits
	var lk := _locked()
	ui.portrait(por.get("smile", por.base), 71, 86, 128, Color(0.32, 0.3, 0.4) if lk else Color.WHITE, ch.color)
	if lk:
		# 잠김 표시는 초상화 위에 얹어야 한다. 맨 위 장면이면 초상화가 창 해상도 층에 그려지므로 그 층에 함께 그린다
		var price: int = Content.price(ch)
		var col: Color = ch.color
		var stone: Texture2D = app.assets.icons.stone
		var lock: Texture2D = app.assets.icons.get("lock")
		var font: Font = ui.font
		var font_s: Font = ui.font_s
		if ui.top:
			ui.hires.append(func(o2: CanvasItem, o: Vector2, px: float):
				var r := Rect2(o + Vector2(95, 136) * px, Vector2(80, 34) * px)
				o2.draw_rect(r, Color(0.06, 0.04, 0.1, 0.9))
				o2.draw_rect(r, col, false, max(1.0, floorf(px)))
				var k := maxf(1.0, floorf(px))
				var s12 := int(12 * k)
				var s10 := int(10 * k)
				o2.draw_string(font, o + Vector2(110 * px, 139 * px + font.get_ascent(s12) * px / k), "잠김", HORIZONTAL_ALIGNMENT_CENTER, 65 * px, s12, Color("ffe9a0"))
				if lock: o2.draw_texture_rect(lock, Rect2(o + Vector2(100, 143) * px, lock.get_size() * px), false)
				if price > 0: o2.draw_texture_rect(stone, Rect2(o + Vector2(114, 153) * px, stone.get_size() * px), false)
				if price > 0: o2.draw_string(font_s, o + Vector2(127 * px, 155 * px + font_s.get_ascent(s10) * px / k), "%d" % price, HORIZONTAL_ALIGNMENT_LEFT, -1, s10, Color("7fe8ff")))
		else:
			ui.panel(95, 136, 80, 34, col, Color(0.06, 0.04, 0.1, 0.9))
			ui.text("잠김", 142, 139, {"align": "center", "color": Color("ffe9a0")})
			if lock: ui.tex(lock, 100, 143)
			if price > 0:
				ui.tex(stone, 114, 153)
				ui.text("%d" % price, 127, 155, {"size": "s", "color": Color("7fe8ff")})
	var nm: String = "%s  %s" % [ch.title, ch.name]
	var fm = Content.formed(app.save.d, ch)
	if fm.get("form") == 2: nm += " · " + fm.form_name
	ui.text(nm, C.W / 2, 222, {"size": ui.fit(nm, C.W - 8.0, ["m", "s"]), "align": "center", "color": ch.color})
	# 초상화를 누를 수 있다는 표시
	ui.panel(186, 87, 12, 12, ch.color, Color(0.06, 0.04, 0.1, 0.85))
	ui.text("i", 192, 88, {"size": "s", "align": "center", "color": ch.color})
	var bob: float = roundf(sin(t * 5.0))
	ui.text("◀", 53 - bob, 142, {"align": "center", "color": ch.color})
	ui.text("▶", 217 + bob, 142, {"align": "center", "color": ch.color})
	# 차원석·최고 점수는 위 양 귀퉁이 (가운데는 아이콘 줄)
	ui.tex(app.assets.icons.stone, 6, 6)
	ui.text("%d" % app.save.d.stones, 20, 7, {"size": "s", "color": Color("7fe8ff")})
	ui.text("최고 %07d" % app.save.d.best, C.W - 6, 7, {"size": "s", "align": "right", "color": Color("b8a8c8")})
	_draw_strip(c)
	ui.button(LAB_BTN, "시험장", false, {"size": "s"})
	ui.button(DUEL_BTN, "대전", false, {"size": "s"})
	ui.button(BADGE_BTN, "배지", false, {"size": "s"})
	ui.button(MEMO_BTN, "회상록", false, {"size": "s"})
	ui.button(HIST_BTN, "기록", false, {"size": "s"})
	ui.button(RAND_BTN, "무작위", not _roll.is_empty(), {"size": "s"})
	if int(app.save.d.get("depth_max", 0)) > 0:
		var dv: int = _depth()
		ui.button(DEPTH_BTN, "심도 %d" % dv if dv > 0 else "심도 끔", dv > 0, {"size": "s", "color": Color("ff9a6a") if dv > 0 else Color("8a7a9a")})
	for i in items.size():
		var label: String = items[i][0]
		if lk and items[i][1] == "solo":
			label = ("해금하기 (차원석 %d)" % Content.price(ch) if Content.price(ch) > 0 else "해금하기") if Content.unlock_ready(app.save.d, ch) else "%s 격파 후 해금" % _need_boss()
		if items[i][1] == "rush" and not Content.rush_open(app.save.d): label = "보스 러시 (니힐 격파 후)"
		ui.button(_row(i), label, i == sel, {"color": Color("8a7a9a")} if (lk and items[i][1] == "coop") or (items[i][1] == "rush" and (lk or not Content.rush_open(app.save.d))) else {})
	var help: String
	if app.inp.touch_seen: help = "조이스틱으로 이동 · 빈 곳을 쓸거나 대시 버튼으로 대시\n버스트 버튼으로 버스트"
	else: help = "방향키 이동 · Ctrl 저속 · Shift 대시 · %s 버스트\n키는 설정에서 바꿀 수 있습니다" % app.inp.key_name(int(app.save.d["keys"].burst[0]))
	if msg != "": ui.text(msg, C.W / 2, _row(items.size() - 1).end.y + 10, {"size": "s", "align": "center", "color": Color("ffd24a")})
	else: ui.text(help, C.W / 2, _row(items.size() - 1).end.y + 10, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	ui.text("빌드 %d" % app.build, C.W - 4, C.H - 13, {"size": "s", "align": "right", "color": Color("5a4a6a")})

func state() -> Dictionary:
	return {"screen": "title", "sel": sel, "char": ch.id, "locked": _locked(), "stones": app.save.d.stones, "msg": msg}
