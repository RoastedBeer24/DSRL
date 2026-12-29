# 콘솔: 테스트용 명령 입력 창. PC 는 콘솔 키(기본 `), 휴대폰은 설정의 빌드 글자를 다섯 번 누르면 열린다.
# 열려 있는 동안 아래 장면은 멈춘다 (같이 하기 중에는 열지 않는다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const Shop = preload("res://game/content/shop.gd")

## 명령 표: 이름, 사용법, 설명, 예시. /help·자동완성·실행이 모두 이 표를 본다.
## 새 명령은 여기에 한 줄 넣고 run() 의 match 에 분기를 더한다.
const CMDS := [
	{"n": "/help", "u": "/help [명령]", "d": "명령 목록. 명령 이름을 주면 그 사용법", "e": "/help tb"},
	{"n": "/unlock", "u": "/unlock <종류> [대상|all] · /unlock all · /unlock 이름", "d": "해금. 종류: 캐릭터·스킨·방식(두 번째 전투 방식)·카드(상점 카드. 카드 이름, 캐릭터 이름, 공용)·도감(보이게)·격파(쓰러뜨린 것으로)·러시·심도 N·배지 [보스] [캐릭터] [배지]. 종류 없이 이름만 쓰면 캐릭터·스킨에서 찾는다. 1·2 는 캐릭터 all·스킨 all. all 은 캐릭터·스킨·카드·도감·격파·러시만(배지·심도는 따로)", "e": "/unlock 배지 쿠로하 코하쿠 노히트"},
	{"n": "/lock", "u": "/lock <종류> [대상|all] · /lock all · /lock 이름", "d": "/unlock 을 되돌린다. /lock 심도 3 은 심도를 3까지로 낮춘다", "e": "/lock 격파 이그나"},
	{"n": "/stones", "u": "/stones 수", "d": "차원석을 그 수로 맞춘다", "e": "/stones 1000"},
	{"n": "/tb", "u": "/tb 보스 [구역] [심도 N]", "d": "지금 고른 캐릭터로 그 보스와 테스트 전투. 구역 1~3, 최종보스는 4. 심도를 붙이면 그 심도의 조건으로. 보상·도감 기록 없음", "e": "/tb 메아리 2 심도 8"},
	{"n": "/god", "u": "/god [on|off]", "d": "무적. 피해를 받지 않는다. 껐다 켜지 않으면 게임을 닫을 때까지 유지", "e": "/god on"},
	{"n": "/fps", "u": "/fps [on|off]", "d": "화면 왼쪽 아래에 프레임 수 표시 (설정의 화면 항목과 같다)", "e": "/fps"},
	{"n": "/hitbox", "u": "/hitbox [on|off]", "d": "판정점과 피격 반경을 항상 보인다 (평소엔 저속 중에만)", "e": "/hitbox on"},
]

var app
var editing := true       # main 이 전역 단축키(음소거 등)를 받지 않게 한다
var line := ""
var lines: Array = []       # [글, 색]
var t := 0.0
var skip := true          # 연 직후의 콘솔 키 글자(`)는 받지 않는다
var _tab_base := ""       # Tab 으로 돌아가며 채우는 중인 원래 입력
var _tab_last := ""       # 마지막으로 채운 결과 (이것이 그대로면 다음 후보로)
var _tab_i := 0
var cands: Array = []     # 지금 입력에 맞는 후보 (입력줄 위에 보인다)

func _init(a) -> void:
	app = a
	_out("명령을 입력하세요. /help 로 목록을 봅니다.", Color("8a7a9a"))
	app.field_open("", 40, Rect2(20, 207, C.W - 28, 18), HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE, true)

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
	if inp.key_hit(KEY_TAB):
		_tab(f)
		line = f.text
	if line != _tab_last: cands = _cands(line)
	if app.field_done or inp.key_hit(KEY_ENTER) or inp.key_hit(KEY_KP_ENTER):
		app.field_done = false
		var cmd := line.strip_edges()
		line = ""
		f.text = ""
		_tab_last = ""
		cands = []
		if cmd != "":
			_out("> " + cmd, Color("ffe9a0"))
			run(cmd)
		if app.scenes.size() > 0 and app.scenes[-1] == self: app.field_resume.call_deferred()

## on/off 인자를 읽는다. 없으면 지금 값을 뒤집는다.
func _flag(w: PackedStringArray, cur: bool) -> bool:
	if w.size() < 2: return not cur
	return w[1] in ["on", "1", "켜", "켬", "true"]

## /help: 목록, 또는 명령 하나의 사용법
func _help(q: String) -> void:
	if q == "":
		for c in CMDS: _out("%s  %s" % [c.u, c.d])
		_out("Tab 으로 명령·이름을 자동완성합니다. /help 명령 으로 자세히.", Color("8a7a9a"))
		return
	if not q.begins_with("/"): q = "/" + q
	for c in CMDS:
		if c.n == q:
			_out("사용법: " + c.u, Color("ffe9a0"))
			_out(c.d)
			_out("예: " + c.e, Color("b8a8c8"))
			return
	_out("그런 명령이 없습니다: %s" % q, Color("ff8a7a"))

## 이름 후보: 명령별로 인자에 들어갈 수 있는 것
func _arg_names(cmd: String, q := "") -> Array:
	var out: Array = []
	match cmd:
		"/help":
			for c in CMDS: out.append(c.n.substr(1))
		"/tb":
			for b in _bosses():
				if not out.has(b.def.name): out.append(b.def.name)
		"/unlock", "/lock":
			out = _unlock_names(q)
		"/god", "/fps", "/hitbox":
			out = ["on", "off"]
	return out

## 지금 입력에 맞는 후보. 명령 이름이면 이름 전체, 띄어쓰기 뒤면 인자 전체 (앞부분이 맞는 것을 먼저, 이어 포함하는 것)
func _cands(text: String) -> Array:
	var t := text.strip_edges(false, true)
	if t == "": return []
	var sp := t.find(" ")
	if sp < 0:
		var out: Array = []
		for c in CMDS:
			if c.n.begins_with(t.to_lower()): out.append(c.n)
		return out
	var cmd := t.substr(0, sp).to_lower()
	var q := _norm(t.substr(sp + 1))
	var first: Array = []
	var rest: Array = []
	for nm in _arg_names(cmd, q):
		var n := _norm(str(nm))
		if q == "" or n.begins_with(q): first.append(nm)
		elif n.contains(q): rest.append(nm)
	return first + rest

## Tab: 후보를 입력에 채운다. 이어 누르면 다음 후보로 돌아간다.
func _tab(f: LineEdit) -> void:
	if line != _tab_last:
		_tab_base = line
		_tab_i = 0
	else:
		_tab_i += 1
	var cs: Array = _cands(_tab_base)
	if cs.is_empty():
		_tab_last = ""
		return
	var pick: String = str(cs[_tab_i % cs.size()])
	var sp := _tab_base.find(" ")
	var res: String = pick + " " if sp < 0 else _tab_base.substr(0, sp) + " " + pick
	f.text = res
	f.caret_column = res.length()
	_tab_last = res
	cands = cs

## 명령 하나를 실행한다.
func run(cmd: String) -> void:
	var w: PackedStringArray = cmd.to_lower().split(" ", false)
	var d: Dictionary = app.save.d
	match w[0]:
		"/help":
			_help(w[1] if w.size() > 1 else "")
		"/god":
			app.dbg.god = _flag(w, app.dbg.god)
			_out("무적: %s" % ("켬" if app.dbg.god else "끔"), Color("9affc8"))
		"/hitbox":
			app.dbg.hitbox = _flag(w, app.dbg.hitbox)
			_out("판정 표시: %s" % ("켬" if app.dbg.hitbox else "끔"), Color("9affc8"))
		"/fps":
			d.display.fps = _flag(w, d.display.fps)
			app.save.flush()
			_out("프레임 표시: %s" % ("켬" if d.display.fps else "끔"), Color("9affc8"))
		"/unlock", "/lock":
			var on: bool = w[0] == "/unlock"
			var arg: String = " ".join(cmd.split(" ", false).slice(1)).strip_edges()
			if arg == "":
				_out("쓰는 법: %s <종류> [대상|all] · all · 이름 (/help %s)" % [w[0], w[0].substr(1)], Color("ff8a7a"))
				return
			_unlock(arg, on)
		"/tb":
			var parts: PackedStringArray = cmd.split(" ", false).slice(1)
			var zn := 0
			# 끝의 '심도 N'(또는 '심도N')
			var dp := 0
			for i in parts.size():
				if i == 0 or not parts[i].begins_with("심도"): continue
				var ds: String = parts[i].substr(2) if parts[i].length() > 2 else (parts[i + 1] if i + 1 < parts.size() else "")
				if not ds.is_valid_int(): break
				dp = clampi(int(ds), 0, int(C.DEPTH.max))
				parts = parts.slice(0, i)
				break
			if parts.size() > 1 and parts[-1].is_valid_int():
				zn = int(parts[-1])
				parts = parts.slice(0, parts.size() - 1)
			var q: String = " ".join(parts).strip_edges()
			if q == "":
				_out("쓰는 법: /tb 보스 이름 [구역 1~%d] [심도 1~%d]" % [C.ZONES + 1, int(C.DEPTH.max)], Color("ff8a7a"))
				return
			_test_battle(q, zn, dp)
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
func _test_battle(arg: String, zn: int, dp := 0) -> void:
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
	var g = Run.new(app, [Content.formed(app.save.d, ch)], randi(), "solo", 0, [app.save.d["name"]], [], false, {"depth": dp})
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

## 해금 종류: 입력 낱말 → 종류 id
const KINDS := {"캐릭터": "char", "char": "char", "스킨": "skin", "skin": "skin", "도감": "codex", "codex": "codex",
	"격파": "down", "down": "down", "러시": "rush", "rush": "rush", "심도": "depth", "depth": "depth", "배지": "badge", "badge": "badge",
	"방식": "form", "form": "form", "카드": "card", "card": "card"}
const KIND_KO := ["캐릭터", "스킨", "방식", "카드", "도감", "격파", "러시", "심도", "배지"]

## 보스 대상: [{id, name(칭호 이름), short(이름)}] (도감 차례)
func _boss_targets() -> Array:
	return Content.codex_entries().map(func(en): return {"id": en.def.id, "name": ("%s %s" % [en.def.get("title", ""), en.def.name]).strip_edges(), "short": en.def.name})

## 두 번째 전투 방식 대상: 캐릭터 이름이나 방식 이름으로 찾는다
func _form_targets() -> Array:
	return Content.FORM_SCRIPTS.keys().map(func(id): return {"id": id, "name": "%s %s" % [Content.character(id).name, Content.second(id).form_name], "short": Content.character(id).name})

## 상점 카드 대상: 카드 하나씩, 그리고 캐릭터(또는 '공용') 이름으로 한꺼번에
func _card_targets() -> Array:
	var out: Array = []
	var seen := {}
	var gs: Array = [["공용", Deck.common_extras()]]
	for c in Content.characters():
		var f = Content.second(c.id)
		gs.append([c.name, Deck.own_extras(c) + (Deck.own_extras(f) if f != null else [])])
	for g in gs:
		var l: Array = g[1].filter(func(u): return not u.has("evo"))
		if l.is_empty(): continue
		out.append({"id": "@" + g[0], "name": g[0] + " 카드", "short": g[0], "ids": l.map(func(u): return u.id)})
		for u in l:
			if seen.has(u.id): continue
			seen[u.id] = true
			out.append({"id": u.id, "name": u.name, "short": u.name, "ids": [u.id]})
	return out

## 배지 이름 대상
static func _badge_targets() -> Array:
	return C.BADGES.map(func(b): return {"id": b.id, "name": b.name, "short": b.id})

## /unlock·/lock 의 자동완성 후보 (q: 지금까지 쓴 인자, 띄어쓰기 뺀 소문자). 종류를 쓰면 그 종류의 대상이 이어진다
func _unlock_names(q: String) -> Array:
	var out: Array = ["all"] + KIND_KO
	for tg in _targets(): out.append(tg.name)
	for ko in KIND_KO:
		var kn := _norm(ko)
		if not q.begins_with(kn): continue
		var kid: String = KINDS[ko]
		match kid:
			"char":
				out.append(ko + " all")
				for tg in _targets(): if tg.kind == "char": out.append("%s %s" % [ko, tg.name])
			"skin":
				out.append(ko + " all")
				for tg in _targets(): if tg.kind != "char": out.append("%s %s" % [ko, tg.name])
			"form":
				out.append(ko + " all")
				for tg in _form_targets(): out.append("%s %s" % [ko, tg.short])
			"codex", "down":
				out.append(ko + " all")
				for b in _boss_targets(): out.append("%s %s" % [ko, b.short])
			"depth":
				out.append(ko + " all")
				for i in range(1, C.DEPTH.max + 1): out.append("%s %d" % [ko, i])
			"badge":
				out.append(ko + " all")
				var rest := q.substr(kn.length())
				for b in _boss_targets():
					out.append("%s %s" % [ko, b.short])
					var bn := _norm(b.short)
					if rest.begins_with(bn):
						var r2 := rest.substr(bn.length())
						for ch in Content.characters():
							out.append("%s %s %s" % [ko, b.short, ch.name])
							if r2.begins_with(_norm(ch.name)):
								for bd in C.BADGES: out.append("%s %s %s %s" % [ko, b.short, ch.name, bd.name])
	return out

## 이름 하나를 고른다: 1) 풀네임(또는 이름만)이 그대로 맞으면 그것 2) 일부가 맞는 후보가 하나면 그것, 여럿이면 후보를 보여 준다
## 3) 없으면 비슷한 이름을 권한다. 못 고르면 빈 사전
func _choose(all: Array, q: String, arg: String) -> Dictionary:
	for tg in all:
		if _norm(tg.name) == q or _norm(tg.short) == q: return tg
	var hit: Array = all.filter(func(tg): return _norm(tg.name).contains(q))
	if hit.size() == 1: return hit[0]
	if hit.size() > 1:
		_out("후보가 여럿입니다: " + ", ".join(hit.map(func(tg): return tg.name)), Color("ffd24a"))
		return {}
	var best: Array = []
	for tg in all:
		var last: String = tg.name.split(" ", false)[-1]
		var dist: int = mini(mini(_dist(q, _norm(tg.name)), _dist(q, _norm(tg.short))), _dist(q, _norm(last)))
		if dist <= maxi(1, q.length() / 3): best.append([dist, tg.name])
	best.sort_custom(func(x, y): return x[0] < y[0])
	if best.is_empty(): _out("그런 이름이 없습니다: %s" % arg, Color("ff8a7a"))
	else: _out("그런 이름이 없습니다. 혹시: " + ", ".join(best.slice(0, 4).map(func(b): return b[1])), Color("ff8a7a"))
	return {}

## 붙여 쓴 글(q)의 앞에서 대상 이름을 떼어 낸다: 가장 길게 맞는 것. [대상, 남은 글]. 없으면 [{}, q]
static func _take(all: Array, q: String) -> Array:
	var best: Dictionary = {}
	var bl := 0
	for tg in all:
		for nm in [tg.name, tg.short]:
			var n := _norm(str(nm))
			if n != "" and q.begins_with(n) and n.length() > bl:
				best = tg
				bl = n.length()
	return [best, q.substr(bl)]

func _done(what: String, on: bool) -> void:
	app.save.flush()
	_out("%s %s" % [what, "해금했습니다" if on else "되돌렸습니다"], Color("9affc8"))

## 종류별 해금. rest: 종류 뒤에 쓴 글 (원문)
func _unlock_kind(kind: String, rest: String, on: bool) -> void:
	var d: Dictionary = app.save.d
	var q := _norm(rest)
	var all_: bool = q == "" or q == "all"
	match kind:
		"char":
			if all_:
				if on:
					for id in Content.lockables():
						if not d.unlocked.has(id): d.unlocked.append(id)
				else: d.unlocked = []
				_done("모든 캐릭터를", on)
				return
			var tg := _choose(_targets().filter(func(x): return x.kind == "char"), q, rest)
			if not tg.is_empty(): _apply(tg, on)
		"skin":
			if all_:
				if on:
					for it in Shop.skins(): Shop.grant(d, it)
				else:
					d.owned = []
					d.skin = {}
				_done("모든 스킨을", on)
				return
			var tg := _choose(_targets().filter(func(x): return x.kind != "char"), q, rest)
			if not tg.is_empty(): _apply(tg, on)
		"form":
			var ft: Array = _form_targets()
			if not all_:
				var tg := _choose(ft, q, rest)
				if tg.is_empty(): return
				ft = [tg]
			for tg in ft:
				if on and not d.forms.has(tg.id): d.forms.append(tg.id)
				if not on:
					d.forms.erase(tg.id)
					d.form.erase(tg.id)
			_done("모든 전투 방식을" if all_ else "%s:" % ft[0].name, on)
		"card":
			var ct: Array = _card_targets()
			var tg: Dictionary = {"name": "모든 상점 카드", "ids": ct.filter(func(x): return x.ids.size() == 1).map(func(x): return x.ids[0])} if all_ else _choose(ct, q, rest)
			if tg.is_empty(): return
			for id in tg.ids:
				if on and not d.cards_own.has(id): d.cards_own.append(id)
				if not on: d.cards_own.erase(id)
			_done("%s:" % tg.name, on)
		"codex", "down":
			var ids: Array = []
			if all_: ids = _boss_targets().map(func(b): return b.id)
			else:
				var tg := _choose(_boss_targets(), q, rest)
				if tg.is_empty(): return
				ids = [tg.id]
			if kind == "codex" and all_: d.codex_all = on
			for id in ids:
				var r: Dictionary = d.codex.get(id, {"met": 0, "down": 0, "by": []})
				if kind == "codex":
					r.met = maxi(1, int(r.get("met", 0))) if on else 0
					if not on: r.down = 0
				else:
					if on:
						r.met = maxi(1, int(r.get("met", 0)))
						r.down = maxi(1, int(r.get("down", 0)))
					else:
						r.down = 0
						r.by = []
				d.codex[id] = r
			var nm: String = "모든 보스" if all_ else str(Content.find_boss(ids[0]).name if Content.find_boss(ids[0]) != null else ids[0])
			_done("%s%s" % [nm, " 도감을" if kind == "codex" else " 격파 기록을"], on)
		"rush":
			d.rush_open = on
			app.save.flush()
			if on: _out("보스 러시를 열었습니다", Color("9affc8"))
			else: _out("보스 러시 해금을 되돌렸습니다 (니힐을 쓰러뜨린 기록이 있으면 그대로 열립니다)", Color("9affc8"))
		"depth":
			var n: int = C.DEPTH.max if all_ else int(q) if q.is_valid_int() else -1
			if n < 0 or n > C.DEPTH.max:
				_out("쓰는 법: %s 심도 1~%d 또는 all" % ["/unlock" if on else "/lock", C.DEPTH.max], Color("ff8a7a"))
				return
			if on: d.depth_max = maxi(int(d.depth_max), n)
			else: d.depth_max = 0 if all_ else mini(int(d.depth_max), n)
			d.depth = mini(int(d.depth), int(d.depth_max))
			app.save.flush()
			_out("심도: %d 까지 열림" % int(d.depth_max), Color("9affc8"))
		"badge":
			# 배지 [보스] [캐릭터] [배지]: 생략하면 그 아래 전부
			var bosses: Array = _boss_targets()
			var chars: Array = Content.characters().map(func(c): return {"id": c.id, "name": c.name, "short": c.name})
			var kinds: Array = _badge_targets()
			var rq := q if not all_ else ""
			if rq != "":
				var tb: Array = _take(bosses, rq)
				if tb[0].is_empty():
					_choose(bosses, rq, rest)
					return
				bosses = [tb[0]]
				rq = tb[1]
			if rq != "":
				var tc: Array = _take(chars, rq)
				if tc[0].is_empty():
					_out("그런 캐릭터가 없습니다: %s" % rq, Color("ff8a7a"))
					return
				chars = [tc[0]]
				rq = tc[1]
			if rq != "" and rq != "all":
				var tk: Array = _take(kinds, rq)
				if tk[0].is_empty():
					_out("배지는 %s 중 하나입니다" % ", ".join(C.BADGES.map(func(b): return b.name)), Color("ff8a7a"))
					return
				kinds = [tk[0]]
			var n := 0
			for b in bosses:
				var byb: Dictionary = d.badges.get(b.id, {})
				for ch in chars:
					var mine: Dictionary = byb.get(ch.id, {})
					for k in kinds:
						if on and not mine.has(k.id):
							mine[k.id] = 0
							n += 1
						elif not on and mine.has(k.id):
							mine.erase(k.id)
							n += 1
					if mine.is_empty(): byb.erase(ch.id)
					else: byb[ch.id] = mine
				if byb.is_empty(): d.badges.erase(b.id)
				else: d.badges[b.id] = byb
			app.save.flush()
			var what: String = "%s × %s × %s" % ["모든 보스" if bosses.size() > 1 else bosses[0].short, "모든 캐릭터" if chars.size() > 1 else chars[0].short, "모든 배지" if kinds.size() > 1 else kinds[0].name]
			_out("배지 %d개 %s: %s" % [n, "해금" if on else "되돌림", what], Color("9affc8"))

func _unlock(arg: String, on: bool) -> void:
	var d: Dictionary = app.save.d
	var q := _norm(arg)
	var words: PackedStringArray = arg.split(" ", false)
	var k0: String = words[0].to_lower() if words.size() > 0 else ""
	if KINDS.has(k0):
		_unlock_kind(KINDS[k0], " ".join(words.slice(1)), on)
		return
	if q == "1":
		_unlock_kind("char", "all", on)
		return
	if q == "2":
		_unlock_kind("skin", "all", on)
		return
	if q == "all":
		# 요소(캐릭터·스킨·방식·카드·도감·격파·러시)만. 배지·심도는 따로 (/unlock 심도 all, /unlock 배지 all)
		for kd in ["char", "skin", "form", "card", "codex", "down", "rush"]:
			_unlock_kind(kd, "all", on)
		_out("캐릭터·스킨·방식·카드·도감·격파·러시를 %s (배지·심도는 따로)" % ("해금했습니다" if on else "되돌렸습니다"), Color("ffe9a0"))
		return
	# 종류 없이 이름만: 캐릭터·스킨에서 찾는다
	var tg := _choose(_targets(), q, arg)
	if not tg.is_empty(): _apply(tg, on)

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
	if not cands.is_empty():
		ui.rect(0, 196, C.W, 11, Color(0.12, 0.09, 0.2, 0.96))
		var cur := -1
		if line == _tab_last: cur = _tab_i % cands.size()
		var x := 6
		for i in cands.size():
			var nm: String = str(cands[i])
			var wd: int = int(ui.width(nm, "s")) + 8
			if x + wd > C.W - 4:
				ui.text("…", x, 197, {"size": "s", "color": Color("8a7a9a")})
				break
			ui.text(nm, x, 197, {"size": "s", "color": Color("ffe9a0") if i == cur else Color("b8a8c8")})
			x += wd
	ui.text(">", 8, 212, {"color": Color.WHITE})   # 입력 글자는 app.field 가 그린다

func state() -> Dictionary:
	return {"screen": "console", "lines": lines.map(func(l): return l[0])}
