# 더 깊은 균열: 최종보스를 쓰러뜨린 뒤(혼자는 후일담 뒤) '여기서 마치기'와 '더 내려가기'(보스 러시는 '더 이어 가기') 가운데 고른다 (수치는 cfg DEEPER, 규칙은 run.gd deep_n).
# 여기 왔을 때 이번 판의 완주·차원석·심도·최고 점수는 이미 받았다 (play.gd _settle). 코옵에서는 방장이 고르고 게스트는 기다린다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const ROWS := [Rect2(20, 356, 230, 34), Rect2(20, 398, 230, 34)]

var app
var play
var g
var sel := 0
var t := 0.0
var lost := false

func _init(a, play_) -> void:
	app = a
	play = play_
	g = play.g
	app.snd.duck(false)
	app.snd.play("clear")

func update(dt: float) -> void:
	t += dt
	if play.coop:
		play.pump_in()
		play.pump_out()
		if g.mode == "guest":
			if g.ended == "": app.pop()                     # 방장이 내려갔다 ("z" 사건)
			elif g.ended == "quit" or not app.net.coop(): play.close_run()
			return
		if not app.net.coop() and not lost:   # 상대가 나갔다: 혼자 이어 갈 수 있다
			lost = true
			for p in g.players: if not p.local: p.gone = true
	if t < 0.8: return
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, 2)
	var go: bool = inp.confirm()
	for i in 2:
		if inp.tapped(ROWS[i]):
			sel = i
			go = true
	if not go: return
	app.snd.play("select")
	if sel == 0:
		g.out.append(["dq"])
		play.pump_out()
		play.close_run()
		return
	g.deep_on = true
	app.pop()
	if g.rush:   # 러시는 고를 구역이 없다: 바로 다음 보스로
		g.next_zone()
		play.pump_out()
		play.handled_end = false
		return
	app.push(load("res://game/scenes/zonepick.gd").new(app, play))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	var s: Dictionary = play.settled
	ui.dim(0.93)
	ui.text("러시 완주!" if g.rush else "균열을 꿰맸다!", C.W / 2, 40, {"size": "l", "align": "center", "color": Color("ffe46a")})
	ui.text("이 판의 보상은 이미 받았습니다", C.W / 2, 76, {"size": "s", "align": "center", "color": Color("9affc8")})
	var rows: Array = [["점수", "%07d" % s.score, Color.WHITE], ["차원석", "+%d" % s.stones, Color("7fe8ff")]]
	if s.depth_up > 0: rows.append(["새 심도", "심도 %d 열림!" % s.depth_up, Color("ffd24a")])
	var best: int = int(app.save.d.rush_rec.get(g.me.def.id, {}).get(str(g.depth), {}).get("deep", 0)) if g.rush else int(app.save.d.deep.get("by", {}).get(g.me.def.id, {}).get("n", 0))
	rows.append(["이어 간 단계" if g.rush else "가장 깊은 층", ("%d단계" if g.rush else "%d층") % best if best > 0 else "아직 없음", Color("c8a0ff")])
	ui.panel(30, 98, C.W - 60, rows.size() * 18 + 10)
	for i in rows.size():
		ui.text(rows[i][0], 42, 104 + i * 18, {"color": Color("b8a8c8")})
		ui.text(rows[i][1], C.W - 42, 104 + i * 18, {"align": "right", "color": rows[i][2]})
	var txt := "꿰맨 자리 아래로 더 깊은 균열이 보인다.\n내려갈수록 적이 질겨지고, 목숨은 층마다 하나만 돌아온다. %d층마다 최종보스가 막아선다. 쓰러져도 받은 것은 잃지 않는다." % C.DEEPER.final
	if g.rush: txt = "아직 끝나지 않은 싸움이 있다.\n보스가 갈수록 질겨지고, 네 번째마다 히든 보스가 나온다. 쓰러져도 받은 것은 잃지 않는다."
	ui.text(ui.wrap(txt, C.W - 44, "s"), 22, 200, {"size": "s", "color": Color("d8c8e8"), "lh": 13})
	var h = g.heir_of(g.me)   # 더 가면 받는 카드
	if h != null:
		var ds: String = ui.wrap(h.desc.call(1), 218, "s")
		ui.panel(18, 266, C.W - 36, 34 + (ds.count("\n") + 1) * 12, Color(h.col), Color(0.07, 0.05, 0.11, 0.94))
		ui.text("더 가면 받는 카드: " + h.name, 26, 271, {"size": "s", "color": Color("ffe9a0")})
		ui.text(ds, 26, 287, {"size": "s", "color": Color("d8c8e8"), "lh": 12})
	if g.mode == "guest":
		ui.text("방장이 고르는 중…", C.W / 2, 376, {"size": "s", "align": "center", "color": Color("b8a8c8")})
		return
	ui.button(ROWS[0], "여기서 마치기", sel == 0)
	ui.button(ROWS[1], "더 이어 가기" if g.rush else "더 내려가기", sel == 1)

func state() -> Dictionary:
	return {"screen": "deeper", "sel": sel, "settled": play.settled, "ended": g.ended}
