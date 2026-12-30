# 결과 화면. 두 쪽: 결과(점수·차원석·강화)와 기록(딜량 그래프·받은 피해·지운 탄 등).
#   코옵은 연결을 유지한다: '방으로'를 누르면 둘 다 방(로비)으로 돌아가고, 방장이 다시 시작한다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var app
var r: Dictionary
var t := 0.0
var page := 0             # 0 결과, 1 기록
var sel := 1
var btns: Array = []      # [[Rect2, 할 일]]
var btn := Rect2(55, 430, 160, 26)   # 강화 목록이 내려갈 수 있는 한계 (단추 줄의 위치)

func _init(a, res: Dictionary) -> void:
	app = a
	r = res
	app.snd.duck(false)
	app.snd.music("title" if r.won else "")
	if r.won: app.snd.play("clear")
	if r.get("coop", false): btns = [[Rect2(14, 430, 76, 26), "page"], [Rect2(97, 430, 76, 26), "room"], [Rect2(180, 430, 76, 26), "quit"]]
	elif not r.get("again", []).is_empty(): btns = [[Rect2(14, 430, 76, 26), "page"], [Rect2(97, 430, 76, 26), "again"], [Rect2(180, 430, 76, 26), "title"]]
	else: btns = [[Rect2(20, 430, 110, 26), "page"], [Rect2(140, 430, 110, 26), "title"]]

func _label(what: String) -> String:
	match what:
		"page": return "결과" if page == 1 else "기록"
		"room": return "방으로"
		"again": return "다시 하기"
		"quit": return "나가기"
	return "타이틀로"

func update(dt: float) -> void:
	t += dt
	if t < 0.8: return
	var inp = app.inp
	if inp.key_hit(KEY_LEFT) or inp.key_hit(KEY_A): sel = posmod(sel - 1, btns.size())
	if inp.key_hit(KEY_RIGHT) or inp.key_hit(KEY_D): sel = posmod(sel + 1, btns.size())
	var go := ""
	if inp.confirm(): go = btns[sel][1]
	for i in btns.size():
		if inp.tapped(btns[i][0]):
			sel = i
			go = btns[i][1]
	if go == "": return
	app.snd.play("select")
	match go:
		"page": page = 1 - page
		"room":
			# 로비는 타이틀 화면 위에 쌓인다 (로비의 '뒤로'가 타이틀로 돌아간다)
			app.replace(load("res://game/scenes/title.gd").new(app))
			app.push(load("res://game/scenes/lobby.gd").new(app, true, r.get("rush", false)))
		"again":
			var ag: Array = r.again
			load("res://game/scenes/play.gd").restart(app, ag[0], int(ag[1]), bool(ag[2]))
		"quit":
			app.net.close()
			app.replace(load("res://game/scenes/title.gd").new(app))
		_: app.replace(load("res://game/scenes/title.gd").new(app))

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.93)
	if page == 1: _draw_stats(ui)
	else: _draw_result(ui)
	for i in btns.size(): ui.button(btns[i][0], _label(btns[i][1]), i == sel)

func _draw_result(ui) -> void:
	var ch = r.char
	ui.text("균열을 꿰맸다!" if r.won else "쓰러졌다…", C.W / 2, 22, {"size": "l", "align": "center", "color": Color("ffe46a") if r.won else Color("ff8a7a")})
	var por: Dictionary = app.assets.chars[r.get("look", ch.id)].portraits
	ui.portrait(por.get("laugh" if r.won else "sad", por.base), 71, 60, 128, Color.WHITE, ch.color)
	# 대사는 폭에 맞춰 감싼다 (3줄까지 생각해 둔 자리). 아래 표·강화 목록은 대사 줄 수만큼 내려간다
	var q: String = ui.wrap(ch.quotes.win if r.won else ch.quotes.lose, C.W - 24, "s")
	ui.text(q, C.W / 2, 194, {"size": "s", "align": "center", "color": ch.color, "lh": 13})
	var top: float = 194 + (q.count("\n") + 1) * 13 + 6
	# 표: 왼쪽 이름, 오른쪽 값
	var rows: Array = [
		["점수", "%07d" % r.score, Color.WHITE],
		["최고 점수", "새 기록!" if r.best else "%07d" % app.save.d.best, Color("ffd24a") if r.best else Color("b8a8c8")] if not r.get("rush", false) else _rush_row(),
		["도달", "끝까지" if r.won else ("최종 구역" if r.final else "구역 %d" % (r.zone + 1)), Color.WHITE],
		["차원석", "+%d" % r.stones, Color("7fe8ff")],
		["보유 차원석", "%d" % app.save.d.stones, Color("7fe8ff")],
	]
	if int(r.get("depth", 0)) > 0: rows.insert(3, ["심도", "%d" % int(r.depth), Color("ff9a6a")])
	if int(r.get("deep", 0)) > 0: rows.insert(3, ["이어 가기" if r.get("rush", false) else "더 깊은 균열", ("%d단계 돌파%s" if r.get("rush", false) else "%d층 돌파%s") % [int(r.deep_clear), "  새 기록!" if r.deep_new else ""], Color("ffd24a") if r.deep_new else Color("c8a0ff")])
	var rr: Dictionary = r.get("rush_rec", {})
	if not rr.is_empty() and r.won:
		rows.insert(2, ["러시 완주", "%s%s" % [_clock(int(r.get("clear_time", 0))), "  새 기록!" if rr.new_time else "  (최고 %s)" % _clock(rr.time)], Color("ffd24a") if rr.new_time else Color("b8a8c8")])
	if int(r.get("depth_up", 0)) > 0: rows.append(["새 심도", "심도 %d 열림!" % int(r.depth_up), Color("ffd24a")])
	ui.panel(30, top, C.W - 60, rows.size() * 18 + 10)
	for i in rows.size():
		var y: float = top + 6 + i * 18
		ui.text(rows[i][0], 42, y, {"color": Color("b8a8c8")})
		ui.text(rows[i][1], C.W - 42, y, {"align": "right", "color": rows[i][2]})
	if r.picked.size() > 0:
		var py: float = top + rows.size() * 18 + 18
		ui.text("고른 강화", C.W / 2, py, {"size": "s", "align": "center", "color": Color("8ad4ff")})
		# 단추 위까지 들어가는 줄만 (넘치면 마지막 줄 끝을 …로)
		var ls: Array = _wrap_items(ui, r.picked, C.W - 40)
		var room: int = max(1, int((btn.position.y - 4 - (py + 14)) / 13))
		if ls.size() > room:
			ls = ls.slice(0, room)
			ls[room - 1] += " …"
		ui.text("\n".join(ls), C.W / 2, py + 14, {"size": "s", "align": "center", "color": Color("d8c8e8"), "lh": 13})

## 기록 쪽: 위에 시간에 따른 누적 딜량 그래프, 가운데 사람별 딜량 막대(보스·일반 적), 아래 표
func _draw_stats(ui) -> void:
	var st: Array = r.get("stats", [])
	var who: Array = r.get("who", [])
	ui.text("기록", C.W / 2, 22, {"size": "l", "align": "center"})
	if st.is_empty(): return
	var n: int = min(st.size(), who.size())
	# 그래프
	var gx := 40.0
	var gy := 62.0
	var gw := C.W - 56.0
	var gh := 110.0
	ui.panel(gx - 30, gy - 12, gw + 42, gh + 34)
	var top := 1.0
	var len_ := 1
	for i in n:
		var tl: Array = st[i].get("tl", [])
		len_ = max(len_, tl.size())
		for v in tl: top = max(top, float(v))
	ui.text("딜량", gx - 26, gy - 8, {"size": "s", "color": Color("8a7a9a")})
	ui.c.draw_line(Vector2(gx, gy + gh), Vector2(gx + gw, gy + gh), Color("5a4a7a"), 1.0)
	ui.c.draw_line(Vector2(gx, gy), Vector2(gx, gy + gh), Color("5a4a7a"), 1.0)
	ui.text(_num(top), gx - 3, gy - 2, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	var secs: float = (len_ - 1) * C.STATS.step
	ui.text("%d분 %02d초" % [int(secs) / 60, int(secs) % 60], gx + gw, gy + gh + 4, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	for i in n:
		var tl2: Array = st[i].get("tl", [])
		if tl2.size() < 2: continue
		var pts := PackedVector2Array()
		for k in tl2.size():
			pts.append(Vector2(gx + gw * k / float(len_ - 1), gy + gh - gh * float(tl2[k]) / top))
		ui.c.draw_polyline(pts, who[i].color, 1.5 if who[i].me else 1.0)
	# 사람별 딜량 막대 (보스는 진하게, 일반 적은 옅게)
	var y := gy + gh + 30.0
	var best := 1.0
	for i in n: best = max(best, float(st[i].dmg_b) + float(st[i].dmg_f))
	for i in n:
		var col: Color = who[i].color
		var b: float = st[i].dmg_b
		var f: float = st[i].dmg_f
		ui.text(who[i].name, 16, y, {"size": "s", "color": col})
		ui.text(_num(b + f), C.W - 16, y, {"size": "s", "align": "right"})
		var bw := C.W - 32.0
		ui.rect(16, y + 14, bw, 6, Color(0.2, 0.15, 0.3))
		ui.rect(16, y + 14, roundf(bw * b / best), 6, col)
		ui.rect(16 + roundf(bw * b / best), y + 14, roundf(bw * f / best), 6, Color(col, 0.45))
		y += 28.0
	ui.text("진한 칸 보스 · 옅은 칸 일반 적", C.W / 2, y - 2, {"size": "s", "align": "center", "color": Color("6a5a7a")})
	# 표
	y += 16.0
	var rows: Array = [["받은 피해", "hit"], ["결계로 막음", "ward"], ["지운 탄", "clr"], ["스침", "graze"], ["대시", "dash"], ["버스트", "burst"]]
	ui.panel(16, y - 6, C.W - 32, rows.size() * 18 + (24 if n > 1 else 8))
	var cx: Array = [C.W - 28.0] if n == 1 else [C.W - 92.0, C.W - 28.0]
	if n > 1:
		for i in n: ui.text(who[i].name, cx[i], y, {"size": "s", "align": "right", "color": who[i].color})
		y += 16.0
	for row in rows:
		ui.text(row[0], 28, y, {"size": "s", "color": Color("b8a8c8")})
		for i in n: ui.text("%d" % int(st[i].get(row[1], 0)), cx[i], y, {"size": "s", "align": "right"})
		y += 18.0

func _num(v: float) -> String:
	if v >= 100000.0: return "%.1f만" % (v / 10000.0)
	return "%d" % int(v)

## 강화 이름을 " · " 로 잇되, 이름 가운데서는 줄을 바꾸지 않는다
func _wrap_items(ui, names: Array, w: float) -> Array:
	var out: Array = []
	var line := ""
	for n in names:
		var t: String = n if line == "" else line + " · " + n
		if line != "" and ui.width(t, "s") > w:
			out.append(line)
			t = n
		line = t
	if line != "": out.append(line)
	return out

func state() -> Dictionary:
	return {"screen": "result", "won": r.won, "score": r.score, "stones": r.stones}

## 보스 러시는 일반 최고 점수와 따로 (캐릭터·심도마다)
func _rush_row() -> Array:
	var rr: Dictionary = r.get("rush_rec", {})
	if rr.is_empty(): return ["러시 최고", "-", Color("b8a8c8")]
	if rr.new_score: return ["러시 최고", "새 기록!", Color("ffd24a")]
	return ["러시 최고", "%07d" % int(rr.score), Color("b8a8c8")]

func _clock(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]
