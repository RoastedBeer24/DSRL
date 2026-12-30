# 강화 고르기 (구역마다 두 번: 중간 mid, 보스 뒤. 첫 구역 앞에서는 start: 그 캐릭터의 고유 카드 중 하나로 출발). 코옵에서는 각자 고르고, 모두 고르면 이어 가거나 다음 구역으로 간다.
# 구역 보스 뒤에는 그 보스의 카드가 한 자리 더 나온다(일반 + 1). 진화 재료 카드에는 진화 이름과 모은 단계가 적히고, 그 줄을 누르면 효과를 보여 준다.
# 다시 뽑기·제외 (한 판에 C.REROLL 번, 심도 7 이상은 없음). 구역 보스를 맞지 않고 쓰러뜨렸으면 화면 위쪽에서 둘 중 하나를 +1 (play.gd bonus). 구역 중간 강화 뒤에는 갈림길: 일곱 가지 중 지금 고를 수 있는 셋이 무작위로 나온다 (WAYS)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Owned = preload("res://game/scenes/owned.gd")
const CARD := {"x": 8.0, "w": 254.0, "h": 84.0, "y0": 170.0, "gap": 92.0}
const CARD4 := {"x": 8.0, "w": 254.0, "h": 80.0, "y0": 110.0, "gap": 84.0}   # 보스 카드까지 넉 장일 때
const REROLL_BTN := Rect2(8, 448, 124, 24)
const BANISH_BTN := Rect2(138, 448, 124, 24)
const BACK_BTN := Rect2(73, 448, 124, 24)
# 갈림길: 이름, 색, 한 줄, 설명. 나오는 조건은 _way_ok. {c} 자리에는 저주 이름이 들어간다
const WAYS := {
	"rest": ["쉼터", "9affc8", "목숨 +1", "잠시 숨을 돌린다. 목숨이 하나 늘어난다."],
	"deal": ["위험한 거래", "ff8a7a", "강화 하나 더 + 저주", "받을 저주는 {c} (이 판 끝까지)."],
	"forge": ["대장간", "ffb46a", "가진 카드 한 장 단계 +1", "이미 가진 카드 가운데 하나를 골라 한 단계 벼린다."],
	"trade": ["교환소", "ffd24a", "목숨 -1, 보스 카드 한 장", "목숨 하나를 내고 보스 카드 셋 중 하나를 고른다."],
	"cleanse": ["정화의 샘", "8ae8ff", "저주 하나 씻기", "샘물에 몸을 담근다. {c} 저주가 풀린다."],
	"supply": ["보급품", "c8e07a", "다시 뽑기 +1, 제외 +1, 버스트 가득", "누군가 두고 간 짐을 챙긴다."],
	"rift": ["수수께끼의 틈", "c8a0ff", "무엇이 나올지 모른다", "강화 하나나 목숨 하나. 때로는 강화와 저주가 함께 나온다."],
}

# 더 깊은 균열에서 더 고를 카드가 없을 때 (run.gd apply_upgrade 의 "ev:")
const SPARE := [{"id": "ev:rest", "branch": "덤", "name": "숨 돌리기", "max": 1, "text": "목숨 +1 (최대까지)."}, {"id": "ev:full", "branch": "덤", "name": "끓는 피", "max": 1, "text": "버스트 게이지가 가득 찬다."}]

var app
var play
var g
var p
var choices: Array = []
var sel := 0
var t := 0.0
var picked := false
var mid := false
var start := false       # 출발 카드 (다시 뽑기·제외 없음)
var stage := "pick"      # pick 강화 고르기 → (구역 중간이면) fork 갈림길 → (거래·대장간·교환소면) extra 한 장 더 / (틈이면) result 나온 것 보기
var fork := false        # 고른 뒤 갈림길이 남았다
var salt := 0            # 다시 뽑을 때마다 늘린다
var banning := false     # 제외할 카드를 누르는 중
var curse := ""          # 거래에서 받을 저주 id
var n_cards := 3
var bsel := 0            # 노히트 보상에서 고른 쪽 (0 다시 뽑기, 1 제외). sel 이 -1 이면 그 단추 위에 있다
var ways: Array = []     # 이번 갈림길에 나온 셋 (WAYS 의 id)
var way := ""            # 고른 길
var wash := ""           # 정화의 샘이 풀어 줄 저주 id
var found: Array = []    # 틈에서 나온 것: [제목, 설명, 색] 목록

func _init(a, play_, mid_ := false, start_ := false) -> void:
	app = a
	play = play_
	mid = mid_
	start = start_
	g = play.g
	p = g.me
	n_cards = int(g.dep.cards)
	fork = mid and not g.rush and not g.test_tb
	choices = g.roll_start(p, n_cards) if start else g.roll_upgrades(p, n_cards, 0, _loot())
	for u in SPARE: p.up[u.id] = 0
	_fill()
	app.snd.duck(true)

## 더 깊은 균열에서 고를 카드가 하나도 없으면 덤 둘을 내놓는다
func _fill() -> void:
	if choices.is_empty() and g.deep_n > 0: choices = SPARE.duplicate()

## 다시 뽑기·제외를 쓸 수 있는 화면인가
func _can_reroll() -> bool:
	return stage == "pick" and not start and not g.dep.noreroll and not choices.is_empty() and not choices[0].has("text")

func _has_bonus() -> bool:
	return play.bonus > 0 and _can_reroll()

func _bonus_rect(i: int) -> Rect2:
	return Rect2(68 + i * 96, 68, 92, 21) if _tall() else Rect2(115 + i * 73, 104, 70, 24)

func _take_bonus(i: int) -> void:
	play.bonus -= 1
	if i == 0: p.rerolls += 1
	else: p.banish += 1
	sel = maxi(sel, 0)
	t = 0.25
	app.snd.play("powerup")

## 방금 쓰러뜨린 구역 보스 (그 보스의 카드가 한 장 더 나온다). 구역 중간·최종 구역은 없다
func _loot() -> String:
	if mid or g.is_final or g.zone_boss.is_empty(): return ""
	return String(g.zone_boss.id)

func _rect(i: int) -> Rect2:
	var k: Dictionary = CARD4 if _tall() else CARD
	return Rect2(k.x, k.y0 + i * k.gap, k.w, k.h)

## 카드가 넉 장: 위쪽 초상화를 줄이고 카드를 낮게
func _tall() -> bool:
	return choices.size() > 3 and not stage in ["fork", "curse"]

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
		_send("ev:done")   # 더 고를 카드가 없으면 그대로 마친다
		picked = true
	if picked or (choices.is_empty() and stage in ["pick", "extra"]):
		_wait()
		return
	if t < 0.4: return
	var inp = app.inp
	if stage == "fork":
		_update_fork()
		return
	if stage == "curse":
		sel = posmod(sel + inp.nav().y, ways.size())
		var ok: bool = inp.confirm()
		for i in ways.size():
			if inp.tapped(_way_rect(i)):
				sel = i
				ok = true
		if ok:
			_send("ev:deal:" + ways[sel])
			_send("ev:done")
			picked = true
		return
	if stage == "result":
		if inp.confirm() or inp.tapped(Rect2(0, 0, C.W, C.H)):
			_send("ev:done")
			picked = true
		return
	if stage == "extra" and way in ["forge", "trade"] and (inp.tapped(BACK_BTN) or inp.back()):   # 아직 값을 치르지 않았으니 되돌아갈 수 있다
		stage = "fork"
		sel = maxi(0, ways.find(way))
		way = ""
		app.snd.play("pop")
		return
	# 다시 뽑기·제외 (첫 고르기에서만. Q 다시 뽑기, E 제외)
	if _can_reroll() and p.rerolls > 0 and (inp.tapped(REROLL_BTN) or inp.key_hit(KEY_Q)):
		p.rerolls -= 1
		salt += 1
		banning = false
		choices = g.roll_upgrades(p, n_cards, salt, _loot())
		sel = 0
		app.snd.play("select")
		return
	if _can_reroll() and p.banish > 0 and (inp.tapped(BANISH_BTN) or inp.key_hit(KEY_E)):
		banning = not banning
		app.snd.play("pop")
		return
	# 노히트 보상: 다시 뽑기나 제외 가운데 하나를 +1. 고르지 않고 넘어가면 다음 강화 화면에 다시 나온다. 첫 카드에서 위로 올리면 단추로 간다
	if _has_bonus():
		for i in 2:
			if inp.tapped(_bonus_rect(i)):
				_take_bonus(i)
				return
		var ny: int = inp.nav().y
		if sel < 0:
			if inp.nav().x != 0: bsel = 1 - bsel
			if inp.confirm():
				_take_bonus(bsel)
				return
			if ny != 0: sel = 0 if ny > 0 else choices.size() - 1
			return
		if sel == 0 and ny < 0 and not banning:
			sel = -1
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
		if stage == "pick" and _curse_next():
			_send("pre:" + u.id)
			stage = "curse"
			sel = 0
			t = 0.2
			return
		if stage == "pick" and fork:
			_send("pre:" + u.id)
			stage = "fork"
			_open_fork()
			sel = 0
			t = 0.2
			return
		if way == "trade": _send("ev:trade")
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
	else:
		choices.remove_at(i)
		_fill()
	sel = clampi(sel, 0, maxi(0, choices.size() - 1))
	app.snd.play("pop")

## 더 깊은 균열의 최종보스 뒤: 아직 없는 저주 가운데 둘을 내놓고 하나를 받는다. 다 받았으면 false
func _curse_next() -> bool:
	if g.deep_n == 0 or not g.is_final: return false
	var ids: Array = C.CURSES.filter(func(cu): return not p.curses.has(cu.id)).map(func(cu): return cu.id)
	ways = _shuffled(ids, "deepcurse").slice(0, 2)
	return not ways.is_empty()

## 갈림길에 나올 셋을 고른다 (판의 시드·구역·사람으로 정해진다). 지금 얻을 것이 없는 길은 빼고, 모자라면 있는 만큼만
func _open_fork() -> void:
	curse = g.deal_curse(p)
	var r := RandomNumberGenerator.new()
	r.seed = hash([g.rng.seed, g.zone, p.idx, g.pick_n, "fork"])
	if not p.curses.is_empty(): wash = p.curses[r.randi() % p.curses.size()]
	var pool: Array = WAYS.keys().filter(_way_ok)
	for i in range(pool.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var x = pool[i]; pool[i] = pool[j]; pool[j] = x
	ways = pool.slice(0, 3)
	if g.has_meta("ways"): ways = g.get_meta("ways")   # 시험용 (play.gd "ways-")
	if ways.is_empty(): ways = ["rift"]

func _way_ok(id: String) -> bool:
	match id:
		"rest": return g.lives < g.max_lives
		"deal": return curse != ""
		"forge": return not _forge_cards().is_empty()
		"trade": return not play.coop and g.lives > 1 and not _trade_cards().is_empty()
		"cleanse": return wash != ""
		"supply": return not g.dep.noreroll
	return true

## 대장간: 가진 카드 가운데 단계를 더 올릴 수 있는 것 (최대 3장)
func _forge_cards() -> Array:
	return _shuffled(p.upgrades.filter(func(u): return int(p.up.get(u.id, 0)) > 0 and not u.get("instant", false) and not u.has("evo") and g.can_pick(p, u)), "forge").slice(0, 3)

## 교환소: 서로 다른 보스의 카드 3장. 만난 적 있는 보스를 먼저 내놓는다
func _trade_cards() -> Array:
	var all: Array = _shuffled(p.upgrades.filter(func(u): return u.has("loot") and not u.get("heir", false) and g.can_pick(p, u)), "trade")
	var met := func(u): return int(app.save.d.codex.get(u.loot, {}).get("met", 0)) > 0
	var out_: Array = []
	for pass_ in 2:
		for u in all:
			if out_.size() < 3 and met.call(u) == (pass_ == 0) and not out_.any(func(q): return q.loot == u.loot): out_.append(u)
	return out_

func _shuffled(a: Array, key: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([g.rng.seed, g.zone, p.idx, g.pick_n, key])
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var x = a[i]; a[i] = a[j]; a[j] = x
	return a

func _update_fork() -> void:
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, ways.size())
	var go: bool = inp.confirm()
	for i in ways.size():
		if inp.tapped(_way_rect(i)):
			sel = i
			go = true
	if not go: return
	app.snd.play("select")
	way = ways[sel]
	match way:
		"rest", "supply":
			_send("ev:" + way)
			picked = true
		"cleanse":
			_send("ev:cleanse:" + wash)
			picked = true
		"rift": _open_rift()
		_:
			if way == "deal": _send("ev:deal:" + curse)
			stage = "extra"
			salt += 100
			choices = _forge_cards() if way == "forge" else _trade_cards() if way == "trade" else g.roll_upgrades(p, n_cards, salt)
			sel = 0
			t = 0.2

func _way_rect(i: int) -> Rect2:
	return Rect2(CARD.x, CARD.y0 + i * CARD.gap, CARD.w, CARD.h)

## 수수께끼의 틈: 나온 것을 바로 적용하고 보여 준다
func _open_rift() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([g.rng.seed, g.zone, p.idx, g.pick_n, "rift"])
	var cards: Array = g.roll_upgrades(p, n_cards, salt + 100)
	var k: float = r.randf()
	var life: bool = g.lives < g.max_lives and (k < C.RIFT.life or cards.is_empty())
	found = []
	if life:
		found.append(["목숨 +1", "틈 너머에서 따뜻한 빛이 흘러나왔다.", "9affc8"])
		_send("pre:ev:rest")
	elif not cards.is_empty():
		var u: Dictionary = cards[r.randi() % cards.size()]
		found.append([u.name, _cmp(u, int(p.up.get(u.id, 0))), "ffe9a0"])
		_send("pre:" + u.id)
		if curse != "" and k > 1.0 - C.RIFT.curse:
			var cu: Dictionary = _curse_def(curse)
			found.append(["저주: " + cu.name, cu.text, "ff8a7a"])
			_send("ev:deal:" + curse)
	else: found.append(["빈 틈", "아무것도 나오지 않았다.", "b8a8c8"])
	stage = "result"
	t = 0.0

func _curse_def(id: String) -> Dictionary:
	for c in C.CURSES:
		if c.id == id: return c
	return {}

func _wait() -> void:
	if g.mode == "guest":
		# 호스트가 다음 구역을 열면 닫힌다
		if g.ended == "": _close()
		return
	for q in g.players:
		if not q.gone and int(q.get_meta("chose", -1)) != g.pick_n: return
	if start:
		g.resume_start()
		play.pump_out()
		_close()
		return
	# 더 깊은 균열: 다음 층이 최종보스면 바로, 아니면 구역을 고른다
	if not mid and g.deep_n > 0 and not g.rush and not g.deep_is_final(g.deep_n + 1):
		app.pop()
		app.push(load("res://game/scenes/zonepick.gd").new(app, play))
		return
	# 다음 일반 구역은 둘 중에서 고른다 (코옵은 호스트가 고른다. 보스 러시는 무작위)
	if not mid and not g.rush and g.deep_n == 0 and g.zone < C.ZONES - 1:
		app.pop()
		app.push(load("res://game/scenes/zonepick.gd").new(app, play))
		return
	# 마지막 일반 구역 뒤: 히든 세계가 열려 있으면 갈림길에서 고른다 (코옵은 호스트가 고른다)
	if not mid and g.deep_n == 0 and g.zone == C.ZONES - 1:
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
	ui.text("출발 준비" if start else "숨 고르기" if mid else g.deep_name(g.deep_n) + " 돌파!" if g.deep_n > 0 else "구역 돌파!", C.W / 2, 16, {"size": "l", "align": "center", "color": Color("ffe46a")})
	var por: Dictionary = app.assets.chars[p.look].portraits
	var say := "힘이 하나 더 깨어나려 해. 어느 걸로 할까?"
	if start: say = "떠나기 전에 하나만 챙겨 가자."
	if stage == "fork": say = "길이 갈라져 있어. 어느 쪽으로 갈까?"
	elif stage == "curse": say = "%s 몸에 들러붙어. 하나는 안고 가야 해." % ("쓰러진 자의 저주가" if g.rush else "깊은 곳의 공기가")
	elif stage == "result": say = "틈에서 무언가 나왔어."
	elif stage == "extra": say = {"forge": "어느 걸 더 벼려 볼까?", "trade": "목숨 하나와 바꾸는 거야. 신중하게 고르자."}.get(way, "대가는 치렀어. 하나 더 고르자.")
	var bon: bool = _has_bonus() and not picked
	if bon: say = "" if _tall() else "맞지 않고 이겼어! 하나 더 챙기자."
	if _tall():
		ui.portrait(por.get("smile", por.base), 8, 46, 48, Color.WHITE, p.def.color)
		ui.panel(62, 46, C.W - 70, 48, p.def.color)
		ui.text(p.def.name, 68, 50, {"size": "s", "color": p.def.color})
		if bon: ui.text("노히트 보상: 하나 고르기", C.W - 14, 50, {"size": "s", "align": "right", "color": Color("ffd24a")})
		ui.text(ui.wrap("기다리는 중…" if picked else say, C.W - 82, "s"), 68, 64, {"size": "s"})
	else:
		ui.portrait(por.get("smile", por.base), 8, 50, 96, Color.WHITE, p.def.color)
		ui.panel(110, 60, C.W - 118, 76, p.def.color)
		ui.text(p.def.name, 116, 66, {"size": "s", "color": p.def.color})
		ui.text(ui.wrap("기다리는 중…" if picked else say, C.W - 132), 116, 82)
	if picked:
		var wt := "상대가 고르는 중…" if play.coop else ""
		if play.coop and g.mode == "guest" and not mid and not start and not g.is_final and (not g.rush or g.zone == C.ZONES - 1): wt = "호스트가 고른 뒤 다음 구역을 정합니다…"
		ui.text(wt, C.W / 2, 260, {"align": "center", "color": Color("b8a8c8")})
		return
	if stage == "fork":
		_draw_fork()
		return
	if stage == "curse":
		_draw_curse()
		return
	if stage == "result":
		_draw_result()
		return
	var head := "출발할 때 지닐 고유 강화를 하나 고르세요" if start else "강화를 하나 고르세요"
	if banning: head = "이 판에서 뺄 카드를 누르세요"
	elif stage == "extra": head = {"forge": "대장간: 단계를 올릴 카드를 고르세요", "trade": "교환소: 고르면 목숨이 하나 줄어듭니다"}.get(way, "위험한 거래: 강화를 하나 더 고르세요")
	ui.text(head, C.W / 2, 97 if _tall() else 152, {"size": "s", "align": "center", "color": Color("ff8a7a") if banning else Color("b8a8c8")})
	if _can_reroll():
		ui.button(REROLL_BTN, "다시 뽑기 (%d)" % p.rerolls, false, {"size": "s", "color": Color("8a7a9a")} if p.rerolls <= 0 else {"size": "s"})
		ui.button(BANISH_BTN, ("취소" if banning else "제외 (%d)" % p.banish), banning, {"size": "s", "color": Color("8a7a9a")} if p.banish <= 0 else {"size": "s"})
	if bon:
		for i in 2: ui.button(_bonus_rect(i), ["다시 뽑기 +1", "제외 +1"][i], sel < 0 and bsel == i, {"size": "s", "color": Color(1.0, 0.82, 0.29).lerp(Color.WHITE, 0.4 + 0.4 * sin(t * 5.0))})
	if stage == "extra" and way in ["forge", "trade"]: ui.button(BACK_BTN, "돌아가기", false, {"size": "s"})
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
		if u.has("text"): tag = "바로 적용"
		elif u.has("evo"): tag = "진화!"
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
	for i in ways.size():
		var w: Array = WAYS[ways[i]]
		var r := _way_rect(i)
		var on: bool = i == sel
		var ds: String = w[3]
		if ways[i] == "deal":
			var cu: Dictionary = _curse_def(curse)
			ds = ds.replace("{c}", "%s: %s" % [cu.name, cu.text])
		elif ways[i] == "cleanse": ds = ds.replace("{c}", _curse_def(wash).name)
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if on else Color("5a4a7a"), Color(0.14, 0.09, 0.2, 0.96) if on else Color(0.07, 0.05, 0.11, 0.94))
		ui.text(w[0], r.position.x + 8, r.position.y + 7, {"size": "s", "color": Color(w[1])})
		ui.text(w[2], r.position.x + 8, r.position.y + 23, {"color": Color("ffe9a0") if on else Color.WHITE})
		ui.text(ui.wrap(ds, r.size.x - 16, "s"), r.position.x + 8, r.position.y + 45, {"size": "s", "color": Color("d8c8e8"), "lh": 13, "rich": true})
	ui.text("목숨 %d / %d" % [g.lives, g.max_lives], C.W / 2, 448, {"size": "s", "align": "center", "color": Color("ff9ab0")})
	if not p.curses.is_empty():
		var names: Array = p.curses.map(func(id): return _curse_def(id).name)
		ui.text("지금 저주: " + ", ".join(names), C.W / 2, 462, {"size": "s", "align": "center", "color": Color("ff8a7a")})

func _draw_curse() -> void:
	var ui = app.ui
	ui.text("안고 갈 저주를 고르세요 (이 판 끝까지)", C.W / 2, 152, {"size": "s", "align": "center", "color": Color("ff8a7a")})
	for i in ways.size():
		var cu: Dictionary = _curse_def(ways[i])
		var r := _way_rect(i)
		var on: bool = i == sel
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ff8a7a") if on else Color("5a4a7a"), Color(0.2, 0.08, 0.12, 0.96) if on else Color(0.07, 0.05, 0.11, 0.94))
		ui.text("저주", r.position.x + 8, r.position.y + 7, {"size": "s", "color": Color("ff8a7a")})
		ui.text(cu.name, r.position.x + 8, r.position.y + 23, {"color": Color("ffe9a0") if on else Color.WHITE})
		ui.text(cu.text, r.position.x + 8, r.position.y + 45, {"size": "s", "color": Color("d8c8e8"), "rich": true})

func _draw_result() -> void:
	var ui = app.ui
	ui.text("수수께끼의 틈", C.W / 2, 152, {"size": "s", "align": "center", "color": Color("c8a0ff")})
	for i in found.size():
		var r := _way_rect(i)
		var col := Color(found[i][2])
		ui.panel(r.position.x, r.position.y, r.size.x, r.size.y, col, Color(0.1, 0.06, 0.16, 0.95))
		ui.text(found[i][0], r.position.x + 8, r.position.y + 10, {"color": col})
		ui.text(ui.wrap(found[i][1], r.size.x - 16, "s"), r.position.x + 8, r.position.y + 32, {"size": "s", "color": Color("d8c8e8"), "lh": 12, "rich": true})
	if t > 0.4: ui.text("눌러서 계속", C.W / 2, 440, {"size": "s", "align": "center", "color": Color("b8a8c8"), "alpha": 0.6 + 0.4 * sin(t * 4.0)})

func state() -> Dictionary:
	return {"screen": "upgrade", "shop": play.g.players.map(func(q): return q.upgrades.filter(func(u): return u.get("shop", false)).map(func(u): return u.id)), "stage": stage, "choices": choices.map(func(u): return u.id), "picked": picked, "ways": ways, "way": way}

## 효과 글: 이미 가진 카드면 바뀌는 숫자를 '지금→다음'으로 (글의 나머지가 같을 때만)
func _cmp(u: Dictionary, lv: int) -> String:
	if u.has("text"): return u.text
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
