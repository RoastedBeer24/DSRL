# 강화 고르기 (구역마다 두 번: 중간 mid, 보스 뒤). 코옵에서는 각자 고르고, 모두 고르면 이어 가거나 다음 구역으로 간다.
# 구역 보스 뒤에는 그 보스의 카드가 한 자리 더 나온다(일반 + 1). 진화 재료 카드에는 진화 이름과 모은 단계가 적히고, 그 줄을 누르면 효과를 보여 준다.
# 다시 뽑기·제외 (한 판에 C.REROLL 번, 심도 7 이상은 없음). 구역 중간 강화 뒤에는 갈림길: 쉼터(목숨 +1) 또는 위험한 거래(저주를 받고 강화 하나 더)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Owned = preload("res://game/scenes/owned.gd")
const CARD := {"x": 8.0, "w": 254.0, "h": 84.0, "y0": 170.0, "gap": 92.0}
const CARD4 := {"x": 8.0, "w": 254.0, "h": 80.0, "y0": 110.0, "gap": 84.0}   # 보스 카드까지 넉 장일 때
const REROLL_BTN := Rect2(8, 448, 124, 24)
const BANISH_BTN := Rect2(138, 448, 124, 24)
const FORK := [Rect2(8, 176, 254, 100), Rect2(8, 286, 254, 120)]

var app
var play
var g
var p
var choices: Array = []
var sel := 0
var t := 0.0
var picked := false
var mid := false
var stage := "pick"      # pick 강화 고르기 → (구역 중간이면) fork 갈림길 → (거래면) extra 한 장 더
var fork := false        # 고른 뒤 갈림길이 남았다
var salt := 0            # 다시 뽑을 때마다 늘린다
var banning := false     # 제외할 카드를 누르는 중
var curse := ""          # 거래에서 받을 저주 id
var n_cards := 3

func _init(a, play_, mid_ := false) -> void:
	app = a
	play = play_
	mid = mid_
	g = play.g
	p = g.me
	n_cards = int(g.dep.cards)
	fork = mid and not g.rush and not g.test_tb
	choices = g.roll_upgrades(p, n_cards, 0, _loot())
	app.snd.duck(true)

## 방금 쓰러뜨린 구역 보스 (그 보스의 카드가 한 장 더 나온다). 구역 중간·최종 구역은 없다
func _loot() -> String:
	if mid or g.is_final or g.zone_boss.is_empty(): return ""
	return String(g.zone_boss.id)

func _rect(i: int) -> Rect2:
	var k: Dictionary = CARD4 if _tall() else CARD
	return Rect2(k.x, k.y0 + i * k.gap, k.w, k.h)

## 카드가 넉 장: 위쪽 초상화를 줄이고 카드를 낮게
func _tall() -> bool:
	return choices.size() > 3 and stage != "fork"

## 진화 안내 줄이 있는 자리 (없으면 빈 칸)
func _evo_rect(i: int) -> Rect2:
	if Owned.evo_of(p, choices[i].id) == null: return Rect2()
	var r := _rect(i)
	return Rect2(r.position.x + 4.0, r.end.y - 16.0, r.size.x - 8.0, 14.0)

func _show_evo(i: int) -> void:
	var v = Owned.evo_of(p, choices[i].id)
	if v == null: return
	app.snd.play("select")
	var w = load("res://game/scenes/cardlist.gd").new(app, "진화 안내", Color("ffb0ff"), [v], null, p)
	if play.coop: w.under = func(_dt):
		play.pump_in()
		play.pump_out()
	app.push(w)

func update(dt: float) -> void:
	t += dt
	if play.coop:
		play.pump_in()
		play.pump_out()
	if stage == "extra" and choices.is_empty() and not picked:
		_send("ev:rest")   # 더 고를 카드가 없으면 그대로 마친다
		picked = true
	if picked or choices.is_empty():
		_wait()
		return
	if t < 0.4: return
	var inp = app.inp
	if stage == "fork":
		_update_fork()
		return
	# 다시 뽑기·제외 (첫 고르기에서만. Q 다시 뽑기, E 제외)
	if stage == "pick" and p.rerolls > 0 and (inp.tapped(REROLL_BTN) or inp.key_hit(KEY_Q)):
		p.rerolls -= 1
		salt += 1
		banning = false
		choices = g.roll_upgrades(p, n_cards, salt, _loot())
		sel = 0
		app.snd.play("select")
		return
	if stage == "pick" and p.banish > 0 and (inp.tapped(BANISH_BTN) or inp.key_hit(KEY_E)):
		banning = not banning
		app.snd.play("pop")
		return
	sel = posmod(sel + inp.nav().y, choices.size())
	if inp.nav().x > 0 and not banning and _evo_rect(sel).has_area():
		_show_evo(sel)
		return
	var go: bool = inp.confirm()
	for i in choices.size():
		if not banning and inp.tapped(_evo_rect(i)):
			sel = i
			_show_evo(i)
			return
		if inp.tapped(_rect(i)):
			sel = i
			go = true
	if go and banning:
		_ban(sel)
		return
	if go:
		var u: Dictionary = choices[sel]
		if stage == "pick" and fork:
			_send("pre:" + u.id)
			stage = "fork"
			curse = g.deal_curse(p)
			sel = 0
			t = 0.2
			return
		_send(u.id)
		picked = true

## 고른 것을 적용하고 상대에게 알린다
func _send(id: String) -> void:
	g.apply_upgrade(p, id)
	# 카드 도감: 고른 카드를 적어 둔다 (연습·시험 전투도 센다)
	var cid := id.substr(4) if id.begins_with("pre:") else id
	if not cid.begins_with("ev:"):
		if not app.save.d.has("cards"): app.save.d.cards = {}
		if not app.save.d.cards.has(cid):
			app.save.d.cards[cid] = true
			app.save.flush()
	if play.coop and app.net.coop():
		if g.mode == "host": app.net.send("ev", [["up", p.idx, id]])
		else: app.net.send("req", [["up", id]])

## 카드 하나를 이 판에서 빼고 그 자리에 다른 카드를 채운다
func _ban(i: int) -> void:
	var u: Dictionary = choices[i]
	p.banned[u.id] = true
	p.banish -= 1
	banning = false
	salt += 1
	var ids: Array = choices.map(func(x): return x.id)
	var put = null
	for c in g.roll_upgrades(p, n_cards + 4, salt, _loot()):
		if not ids.has(c.id) and c.has("loot") == u.has("loot"):   # 보스 자리는 그 보스의 다른 카드로
			put = c
			break
	if put != null: choices[i] = put
	else: choices.remove_at(i)
	sel = clampi(sel, 0, maxi(0, choices.size() - 1))
	app.snd.play("pop")

## 갈림길: 0 쉼터, 1 위험한 거래
func _update_fork() -> void:
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, 2)
	var go: bool = inp.confirm()
	for i in 2:
		if inp.tapped(FORK[i]):
			sel = i
			go = true
	if not go: return
	if sel == 1 and curse == "":
		app.snd.play("pop")
		return
	app.snd.play("select")
	if sel == 0:
		_send("ev:rest")
		picked = true
		return
	_send("ev:deal:" + curse)
	stage = "extra"
	salt += 100
	choices = g.roll_upgrades(p, n_cards, salt)
	sel = 0
	t = 0.2

func _wait() -> void:
	if g.mode == "guest":
		# 호스트가 다음 구역을 열면 닫힌다
		if g.ended == "": _close()
		return
	for q in g.players:
		if not q.gone and int(q.get_meta("chose", -1)) != g.pick_n: return
	# 마지막 일반 구역 뒤: 히든 세계가 열려 있으면 갈림길에서 고른다 (코옵은 호스트가 고른다)
	if not mid and g.zone == C.ZONES - 1:
		var opts: Array = preload("res://game/content/index.gd").hidden_open(app.save.d, g.run_worlds, play.coop, g.rush)
		if not opts.is_empty():
			app.pop()
			app.push(load("res://game/scenes/fork.gd").new(app, play, opts))
			return
	if mid: g.resume_mid()
	else: g.next_zone()
	play.pump_out()
	_close()

func _close() -> void:
	app.snd.duck(false)
	play.handled_end = false
	app.pop()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.9)
	ui.text("숨 고르기" if mid else "구역 돌파!", C.W / 2, 16, {"size": "l", "align": "center", "color": Color("ffe46a")})
	var por: Dictionary = app.assets.chars[p.look].portraits
	var say := "힘이 하나 더 깨어나려 해. 어느 걸로 할까?"
	if stage == "fork": say = "길이 둘로 갈라져 있어. 쉬어 갈까, 대가를 치르고 힘을 더 얻을까?"
	elif stage == "extra": say = "대가는 치렀어. 하나 더 고르자."
	if _tall():
		ui.portrait(por.get("smile", por.base), 8, 46, 48, Color.WHITE, p.def.color)
		ui.panel(62, 46, C.W - 70, 48, p.def.color)
		ui.text(p.def.name, 68, 50, {"size": "s", "color": p.def.color})
		ui.text(ui.wrap("기다리는 중…" if picked else say, C.W - 82, "s"), 68, 64, {"size": "s"})
	else:
		ui.portrait(por.get("smile", por.base), 8, 50, 96, Color.WHITE, p.def.color)
		ui.panel(110, 60, C.W - 118, 76, p.def.color)
		ui.text(p.def.name, 116, 66, {"size": "s", "color": p.def.color})
		ui.text(ui.wrap("기다리는 중…" if picked else say, C.W - 132), 116, 82)
	if picked:
		var wt := "상대가 고르는 중…" if play.coop else ""
		if play.coop and g.mode == "guest" and not mid and g.zone == C.ZONES - 1: wt = "호스트가 고른 뒤 갈림길을 정합니다…"
		ui.text(wt, C.W / 2, 260, {"align": "center", "color": Color("b8a8c8")})
		return
	if stage == "fork":
		_draw_fork()
		return
	var head := "강화를 하나 고르세요"
	if banning: head = "이 판에서 뺄 카드를 누르세요"
	elif stage == "extra": head = "위험한 거래: 강화를 하나 더 고르세요"
	ui.text(head, C.W / 2, 97 if _tall() else 152, {"size": "s", "align": "center", "color": Color("ff8a7a") if banning else Color("b8a8c8")})
	if stage == "pick" and not g.dep.noreroll:
		ui.button(REROLL_BTN, "다시 뽑기 (%d)" % p.rerolls, false, {"size": "s", "color": Color("8a7a9a")} if p.rerolls <= 0 else {"size": "s"})
		ui.button(BANISH_BTN, ("취소" if banning else "제외 (%d)" % p.banish), banning, {"size": "s", "color": Color("8a7a9a")} if p.banish <= 0 else {"size": "s"})
	for i in choices.size():
		var u: Dictionary = choices[i]
		var r := _rect(i)
		var on: bool = i == sel
		var lv: int = p.up[u.id]
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else Color("5a4a7a"), Color(0.14, 0.09, 0.2, 0.96) if on else Color(0.07, 0.05, 0.11, 0.94))
		var spec: bool = u.has("evo") or u.has("loot")
		if spec:   # 진화·보스 카드는 테두리를 한 번 더 빛나게
			var pc: Color = Color("ffb0ff") if u.has("evo") else Color(u.get("col", "ffd24a"))
			c.draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), Color(pc.r, pc.g, pc.b, 0.35 + 0.25 * sin(t * 5.0)), false, 1.0)
		ui.text(u.branch, r.position.x + 8, r.position.y + 5, {"size": "s", "color": Color("ffb0ff") if u.has("evo") else Color("ffd24a") if u.has("loot") else Color("8ad4ff")})
		var tag := "공용" if u.get("common", false) else "새 강화"
		if u.has("evo"): tag = "진화!"
		elif u.has("loot"): tag = ""
		elif u.get("instant", false): tag = "바로 적용"
		elif lv > 0: tag = "%d단계 → %d단계" % [lv, lv + 1]
		ui.text(tag, r.end.x - 8, r.position.y + 5, {"size": "s", "align": "right", "color": Color("ffd24a") if lv == 0 else Color("9affc8")})
		ui.text(u.name, r.position.x + 8, r.position.y + 18, {"color": Color("ffe9a0") if on else Color.WHITE})
		var er := _evo_rect(i)
		var ds: String = ui.wrap(_cmp(u, lv), r.size.x - 16, "s")
		ui.text(ds, r.position.x + 8, r.position.y + 33, {"size": "s", "color": Color("d8c8e8"), "lh": 11 if er.has_area() and ds.count("\n") > 1 else 12, "rich": true})
		if er.has_area():
			c.draw_rect(er, Color(1.0, 0.69, 1.0, 0.12))
			var el: String = "★ " + Owned.evo_line(p, Owned.evo_of(p, u.id))
			var wide: bool = ui.width(el, "s") > er.size.x - 18.0
			ui.text(el.replace(" + ", "+").replace(": ", ":") if wide else el, er.position.x + 4, er.position.y + 1, {"size": "s", "color": Color("ffb0ff")})
			if not wide: ui.text(">", er.end.x - 4, er.position.y + 1, {"size": "s", "align": "right", "color": Color("ffb0ff")})

func _draw_fork() -> void:
	var ui = app.ui
	ui.text("갈림길", C.W / 2, 152, {"size": "s", "align": "center", "color": Color("b8a8c8")})
	var full: bool = g.lives >= g.max_lives
	var r0: Rect2 = FORK[0]
	ui.panel(r0.position.x, r0.position.y, r0.size.x, r0.size.y, Color("ffd24a") if sel == 0 else Color("5a4a7a"), Color(0.14, 0.09, 0.2, 0.96) if sel == 0 else Color(0.07, 0.05, 0.11, 0.94))
	ui.text("쉼터", r0.position.x + 8, r0.position.y + 7, {"size": "s", "color": Color("9affc8")})
	ui.text("목숨 +1", r0.position.x + 8, r0.position.y + 24, {"color": Color("ffe9a0") if sel == 0 else Color.WHITE})
	ui.text(ui.wrap("잠시 숨을 돌린다. 목숨이 하나 늘어난다 (최대를 넘지 않는다)." + (" 지금은 목숨이 가득해서 얻는 것이 없다." if full else ""), r0.size.x - 16, "s"), r0.position.x + 8, r0.position.y + 46, {"size": "s", "color": Color("d8c8e8"), "lh": 13, "rich": true})
	var r1: Rect2 = FORK[1]
	var cu: Dictionary = {}
	for c in C.CURSES:
		if c.id == curse: cu = c
	ui.panel(r1.position.x, r1.position.y, r1.size.x, r1.size.y, (Color("ff6a5a") if sel == 1 else Color("5a4a7a")) if curse != "" else Color("3a2a4a"), Color(0.16, 0.06, 0.1, 0.96) if sel == 1 else Color(0.07, 0.05, 0.11, 0.94))
	ui.text("위험한 거래", r1.position.x + 8, r1.position.y + 7, {"size": "s", "color": Color("ff8a7a")})
	ui.text("강화 하나 더 + 저주", r1.position.x + 8, r1.position.y + 24, {"color": Color("ffe9a0") if sel == 1 else Color.WHITE})
	if cu.is_empty():
		ui.text("받을 수 있는 저주가 더 없다", r1.position.x + 8, r1.position.y + 46, {"size": "s", "color": Color("8a7a9a")})
	else:
		ui.text("받을 저주: %s" % cu.name, r1.position.x + 8, r1.position.y + 46, {"size": "s", "color": Color("ff8a7a")})
		ui.text(ui.wrap(cu.text + " (이 판 끝까지)", r1.size.x - 16, "s"), r1.position.x + 8, r1.position.y + 62, {"size": "s", "color": Color("d8c8e8"), "lh": 13, "rich": true})
	if not p.curses.is_empty():
		var names: Array = []
		for c in C.CURSES:
			if p.curses.has(c.id): names.append(c.name)
		ui.text("지금 저주: " + ", ".join(names), C.W / 2, 418, {"size": "s", "align": "center", "color": Color("ff8a7a")})

func state() -> Dictionary:
	return {"screen": "upgrade", "stage": stage, "choices": choices.map(func(u): return u.id), "picked": picked}

## 효과 글: 이미 가진 카드면 바뀌는 숫자를 '지금→다음'으로 (글의 나머지가 같을 때만)
func _cmp(u: Dictionary, lv: int) -> String:
	var nxt: String = u.desc.call(lv + 1)
	if lv <= 0: return nxt
	var now: String = u.desc.call(lv)
	var re := RegEx.new()
	re.compile("\\d+(\\.\\d+)?")
	var a := re.search_all(now)
	var b := re.search_all(nxt)
	if a.size() != b.size() or a.is_empty(): return nxt
	if re.sub(now, "#", true) != re.sub(nxt, "#", true): return nxt
	var out_ := ""
	var at := 0
	for i in b.size():
		out_ += nxt.substr(at, b[i].get_start() - at)
		var x: String = a[i].get_string()
		var y: String = b[i].get_string()
		out_ += y if x == y else x + "→" + y
		at = b[i].get_end()
	return out_ + nxt.substr(at)
