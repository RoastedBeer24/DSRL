# 콘솔: 테스트용 명령 입력 창. PC 는 콘솔 키(기본 `), 휴대폰은 설정의 빌드 글자를 다섯 번 누르면 열린다.
# 열려 있는 동안 아래 장면은 멈춘다 (같이 하기 중에는 열지 않는다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Shop = preload("res://game/content/shop.gd")

const HELP := [
	"/unlock all   모든 해금 요소 (캐릭터·스킨·도감 전부)",
	"/unlock 1     모든 캐릭터",
	"/unlock 2     모든 스킨",
	"/unlock 이름  캐릭터·스킨 하나 (예: 여우귀 무녀 코하쿠)",
	"/lock …       같은 방식으로 되돌린다",
	"/stones 수    차원석을 그 수로 맞춘다",
	"/tb 보스 [구역] 지금 고른 캐릭터로 그 보스와 테스트 전투 (예: /tb 메아리 2). 구역 1~3, 최종보스는 4",
	"/help         명령 목록",
]

var app
var editing := true       # main 이 전역 단축키(음소거 등)를 받지 않게 한다
var line := ""
var lines: Array = []       # [글, 색]
var t := 0.0
var skip := true          # 연 직후의 콘솔 키 글자(`)는 받지 않는다

func _init(a) -> void:
	app = a
	_out("명령을 입력하세요. /help 로 목록을 봅니다.", Color("8a7a9a"))
	app.field_open("", 40, Rect2(20, 207, C.W - 28, 18), HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE)

func _out(s: String, col := Color("d8c8e8")) -> void:
	for ln in app.ui.wrap(s, C.W - 16, "s").split("\n"): lines.append([ln, col])
	while lines.size() > 12: lines.pop_front()

func _close() -> void:
	app.field_close()
	app.pop()

func _close_rect() -> Rect2:
	return Rect2(C.W - 52, 6, 46, 18)

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	if inp.key_hit(KEY_ESCAPE) or inp.tapped(_close_rect()) or (not skip and inp.hit("console")):
		_close()
		return
	skip = false
	# 글자는 입력칸(app.field)이 받는다. 콘솔 키 글자(`)는 지운다
	var f: LineEdit = app.field
	if f.text.contains("`"):
		f.text = f.text.replace("`", "")
		f.caret_column = f.text.length()
	line = f.text
	if app.field_done or inp.key_hit(KEY_ENTER) or inp.key_hit(KEY_KP_ENTER):
		app.field_done = false
		var cmd := line.strip_edges()
		line = ""
		f.text = ""
		if cmd != "":
			_out("> " + cmd, Color("ffe9a0"))
			run(cmd)

## 명령 하나를 실행한다.
func run(cmd: String) -> void:
	var w: PackedStringArray = cmd.to_lower().split(" ", false)
	var d: Dictionary = app.save.d
	match w[0]:
		"/help":
			for h in HELP: _out(h)
		"/unlock", "/lock":
			var on: bool = w[0] == "/unlock"
			var arg: String = " ".join(cmd.split(" ", false).slice(1)).strip_edges()
			if arg == "":
				_out("쓰는 법: %s all · 1 · 2 · 이름" % w[0], Color("ff8a7a"))
				return
			_unlock(arg, on)
		"/tb":
			var parts: PackedStringArray = cmd.split(" ", false).slice(1)
			var zn := 0
			if parts.size() > 1 and parts[-1].is_valid_int():
				zn = int(parts[-1])
				parts = parts.slice(0, parts.size() - 1)
			var q: String = " ".join(parts).strip_edges()
			if q == "":
				_out("쓰는 법: /tb 보스 이름 [구역 1~%d]" % (C.ZONES + 1), Color("ff8a7a"))
				return
			_test_battle(q, zn)
		"/stones":
			if w.size() < 2 or not w[1].is_valid_int():
				_out("쓰는 법: /stones 수", Color("ff8a7a"))
				return
			d.stones = max(0, int(w[1]))
			app.save.flush()
			_out("차원석: %d" % d.stones, Color("9affc8"))
		_:
			_out("알 수 없는 명령입니다. /help 를 입력해 보세요.", Color("ff8a7a"))

## 싸울 수 있는 보스 전부: [{def, world, mid(중간보스 번호, 구역 보스는 -1), name}]
func _bosses() -> Array:
	var out: Array = []
	for w in Content.all_worlds():
		for d in Content.zone_bosses(w):
			out.append({"def": d, "world": w, "mid": -1, "name": "%s %s" % [d.get("title", ""), d.name]})
		var ms = w.get("midbosses")
		if ms == null: continue
		for i in ms.size():
			out.append({"def": ms[i], "world": w, "mid": i, "name": "%s %s" % [ms[i].get("title", ""), ms[i].name]})
	return out

## 콘솔 /tb: 지금 고른 캐릭터로 그 보스와 바로 싸운다 (보상·도감 기록 없음)
func _test_battle(arg: String, zn: int) -> void:
	var q := _norm(arg)
	var all: Array = _bosses()
	var hit: Array = all.filter(func(b): return _norm(b.name) == q or _norm(b.def.name) == q or b.def.id == q)
	if hit.is_empty(): hit = all.filter(func(b): return _norm(b.name).contains(q))
	if hit.size() > 1:
		_out("후보가 여럿입니다: " + ", ".join(hit.map(func(b): return b.def.name)), Color("ffd24a"))
		return
	if hit.is_empty():
		var best: Array = []
		for b in all:
			var dist: int = mini(_dist(q, _norm(b.name)), _dist(q, _norm(b.def.name)))
			if dist <= maxi(1, q.length() / 3): best.append([dist, b.def.name])
		best.sort_custom(func(x, y): return x[0] < y[0])
		if best.is_empty(): _out("그런 보스가 없습니다: %s" % arg, Color("ff8a7a"))
		else: _out("그런 보스가 없습니다. 혹시: " + ", ".join(best.slice(0, 4).map(func(b): return b[1])), Color("ff8a7a"))
		return
	var b: Dictionary = hit[0]
	if zn <= 0: zn = C.ZONES + 1 if b.world.final else 1
	var ch = Content.character(app.save.d["char"])
	if ch == null: ch = Content.characters()[0]
	var Run = load("res://game/run/run.gd")
	var g = Run.new(app, [ch], randi(), "solo", 0, [app.save.d["name"]])
	g.setup_test_battle(b.def, b.world, b.mid, zn)
	app.field_close()
	app.replace(load("res://game/scenes/play.gd").new(app, g))

## 이름 비교용: 띄어쓰기를 빼고 소문자로
static func _norm(s: String) -> String:
	return s.replace(" ", "").to_lower()

## 해금할 수 있는 것 하나하나: [{kind "char"·"skin"·"bundle", id, name(풀네임), short(이름만)}]
func _targets() -> Array:
	var out: Array = []
	for ch in Content.characters():
		out.append({"kind": "char", "id": ch.id, "name": "%s %s" % [ch.title, ch.name], "short": ch.name, "free": ch.get("unlock") != true})
	for it in Shop.all():
		out.append({"kind": it.kind, "id": it.id, "name": it.name, "short": it.name})
	return out

## 하나를 풀거나(on) 되돌린다
func _apply(tg: Dictionary, on: bool) -> void:
	var d: Dictionary = app.save.d
	if tg.kind == "char":
		if tg.free:
			_out("%s%s 처음부터 쓸 수 있는 캐릭터입니다" % [tg.name, Shop.josa(tg.name, "은", "는")], Color("b8a8c8"))
			return
		if on and not d.unlocked.has(tg.id): d.unlocked.append(tg.id)
		if not on: d.unlocked.erase(tg.id)
	else:
		var it: Dictionary = Shop.item(tg.id)
		if on: Shop.grant(d, it)
		else:
			for id in (it.items if it.kind == "bundle" else [it.id]):
				d.owned.erase(id)
				var s2: Dictionary = Shop.item(id)
				if s2.get("kind") == "skin" and str(d.skin.get(s2.char, "")) == id: d.skin.erase(s2.char)
	app.save.flush()
	_out("%s: %s" % [tg.name, "해금했습니다" if on else "되돌렸습니다"], Color("9affc8"))

func _unlock(arg: String, on: bool) -> void:
	var d: Dictionary = app.save.d
	var q := _norm(arg)
	if q in ["all", "1", "2"]:
		if q != "2":
			if on:
				for id in Content.lockables():
					if not d.unlocked.has(id): d.unlocked.append(id)
			else: d.unlocked = []
		if q != "1":
			if on:
				for it in Shop.skins(): Shop.grant(d, it)
			else:
				d.owned = []
				d.skin = {}
		if q == "all": d.codex_all = on
		app.save.flush()
		var what: String = {"all": "모든 요소(캐릭터·스킨·도감)를", "1": "모든 캐릭터를", "2": "모든 스킨을"}[q]
		_out("%s %s" % [what, "해금했습니다" if on else "되돌렸습니다"], Color("9affc8"))
		return
	var all: Array = _targets()
	# 1) 풀네임이 그대로 맞으면 그것 2) 이름 일부가 맞는 후보가 하나면 그것, 여럿이면 후보를 보여 준다 3) 없으면 비슷한 이름을 권한다
	for tg in all:
		if _norm(tg.name) == q:
			_apply(tg, on)
			return
	var hit: Array = all.filter(func(tg): return _norm(tg.name).contains(q))
	if hit.size() == 1:
		_apply(hit[0], on)
		return
	if hit.size() > 1:
		_out("후보가 여럿입니다: " + ", ".join(hit.map(func(tg): return tg.name)), Color("ffd24a"))
		return
	var best: Array = []
	for tg in all:
		var last: String = tg.name.split(" ", false)[-1]   # 마지막 말(이름)과도 견준다: "코하구" → 코하쿠 둘 다
		var dist: int = mini(mini(_dist(q, _norm(tg.name)), _dist(q, _norm(tg.short))), _dist(q, _norm(last)))
		if dist <= maxi(1, q.length() / 3): best.append([dist, tg.name])
	best.sort_custom(func(x, y): return x[0] < y[0])
	if best.is_empty(): _out("그런 이름이 없습니다: %s" % arg, Color("ff8a7a"))
	else: _out("그런 이름이 없습니다. 혹시: " + ", ".join(best.slice(0, 4).map(func(b): return b[1])), Color("ff8a7a"))

## 편집 거리 (글자 넣기·빼기·바꾸기 수)
static func _dist(a: String, b: String) -> int:
	var prev: Array = range(b.length() + 1)
	for i in a.length():
		var cur: Array = [i + 1]
		for j in b.length():
			cur.append(mini(mini(prev[j + 1] + 1, cur[j] + 1), prev[j] + (0 if a[i] == b[j] else 1)))
		prev = cur
	return prev[b.length()]

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.rect(0, 0, C.W, 230, Color(0.03, 0.02, 0.06, 0.93))
	ui.rect(0, 230, C.W, 1, Color("5a4a7a"))
	ui.text("콘솔", 8, 8, {"color": Color("ffe9a0")})
	ui.button(_close_rect(), "닫기", false, {"size": "s"})
	for i in lines.size():
		ui.text(lines[i][0], 8, 32 + i * 14, {"size": "s", "color": lines[i][1]})
	ui.text(">", 8, 212, {"color": Color.WHITE})   # 입력 글자는 app.field 가 그린다

func state() -> Dictionary:
	return {"screen": "console", "lines": lines.map(func(l): return l[0])}
