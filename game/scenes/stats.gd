# 통계: 캐릭터마다 (1구역 이상 돌파한 판만. play.gd 의 _stats 가 모은다). 판 수·끝까지 간 수·돌파한 구역·시간,
# 자주 고른 카드, 보스전 시간(가장 오래 걸린 보스), 보스 러시 기록(심도마다 최고 점수·가장 빠른 완주).
# 좌우(또는 위쪽 화살표 단추)로 캐릭터를 넘긴다. 맨 앞은 '전체'.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const PREV := Rect2(8, 40, 30, 22)
const NEXT := Rect2(232, 40, 30, 22)
const CLOSE := Rect2(85, 446, 100, 24)

var app
var opaque := true
var ids: Array = []       # "" 은 전체
var cur := 0

func _init(a) -> void:
	app = a
	ids = [""]
	var st: Dictionary = app.save.d.get("stats", {})
	var rr: Dictionary = app.save.d.get("rush_rec", {})
	for ch in Content.characters():
		if st.has(ch.id) or rr.has(ch.id): ids.append(ch.id)

func update(_dt: float) -> void:
	var inp = app.inp
	var n: int = inp.nav().x
	if inp.tapped(PREV): n = -1
	if inp.tapped(NEXT): n = 1
	if n != 0:
		cur = posmod(cur + n, ids.size())
		app.snd.play("select")
	if inp.back() or inp.confirm() or inp.tapped(CLOSE):
		app.snd.play("select")
		app.pop()

## 고른 캐릭터(또는 전체)의 통계를 하나로 모은다
func _sum(id: String) -> Dictionary:
	var all: Dictionary = app.save.d.get("stats", {})
	var out_ := {"runs": 0, "clears": 0, "zones": 0, "time": 0, "boss": {}, "picks": {}}
	for k in all:
		if id != "" and k != id: continue
		var s: Dictionary = all[k]
		for f in ["runs", "clears", "zones", "time"]: out_[f] += int(s.get(f, 0))
		for b in s.get("boss", {}):
			var v: Dictionary = s.boss[b]
			var o: Dictionary = out_.boss.get(b, {"n": 0, "sum": 0.0, "max": 0.0})
			o.n += int(v.n); o.sum += float(v.sum); o.max = maxf(o.max, float(v.max))
			out_.boss[b] = o
		for c in s.get("picks", {}): out_.picks[c] = int(out_.picks.get(c, 0)) + int(s.picks[c])
	return out_

func _card_name(id: String) -> String:
	for u in Content.common_upgrades() + Deck.common_extras() + preload("res://game/content/loot.gd").list():
		if u.id == id: return u.name
	for ch in Content.characters():
		for u in ch.upgrades() + Deck.own_extras(ch) + (Content.second(ch.id).upgrades() + Deck.own_extras(Content.second(ch.id)) if Content.second(ch.id) else []):
			if u.id == id: return u.name
	return id

static func _clock(sec: int) -> String:
	if sec >= 3600: return "%d시간 %d분" % [sec / 3600, (sec % 3600) / 60]
	return "%d:%02d" % [sec / 60, sec % 60]

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(0.05, 0.03, 0.09))
	ui.text("통계", C.W / 2, 8, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	var id: String = ids[cur]
	var ch = Content.character(id) if id != "" else null
	ui.button(PREV, "<", false, {"size": "s"})
	ui.button(NEXT, ">", false, {"size": "s"})
	ui.text(ch.name if ch else "모든 캐릭터", C.W / 2, 43, {"align": "center", "color": ch.color if ch else Color.WHITE})
	var s := _sum(id)
	var y := 70.0
	if s.runs == 0 and s.boss.is_empty():
		ui.text("아직 기록이 없습니다.\n구역을 하나 이상 돌파한 판이 쌓입니다.", C.W / 2, 160, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	else:
		var rows := [
			["판", "%d" % s.runs],
			["끝까지", "%d (%d%%)" % [s.clears, roundi(100.0 * s.clears / maxf(1.0, s.runs))]],
			["돌파한 구역", "%d (판마다 %.1f)" % [s.zones, s.zones / maxf(1.0, s.runs)]],
			["플레이 시간", _clock(s.time)],
		]
		ui.panel(16, y, C.W - 32, rows.size() * 15 + 8)
		for i in rows.size():
			ui.text(rows[i][0], 24, y + 4 + i * 15, {"size": "s", "color": Color("b8a8c8")})
			ui.text(rows[i][1], C.W - 24, y + 4 + i * 15, {"size": "s", "align": "right"})
		y += rows.size() * 15 + 16
		# 자주 고른 카드 다섯
		var pk: Array = s.picks.keys()
		pk.sort_custom(func(a, b): return s.picks[a] > s.picks[b])
		ui.text("자주 고른 카드", 16, y, {"size": "s", "color": Color("8ad4ff")})
		y += 15
		for i in mini(5, pk.size()):
			ui.text(_card_name(pk[i]), 24, y, {"size": "s"})
			ui.text("%d번" % s.picks[pk[i]], C.W - 24, y, {"size": "s", "align": "right", "color": Color("d8c8e8")})
			y += 13
		y += 8
		# 보스전: 평균 시간이 긴 보스 셋
		var bk: Array = s.boss.keys()
		bk.sort_custom(func(a, b): return s.boss[a].sum / maxf(1, s.boss[a].n) > s.boss[b].sum / maxf(1, s.boss[b].n))
		ui.text("오래 걸린 보스 (평균 · 가장 길게)", 16, y, {"size": "s", "color": Color("ff9a8a")})
		y += 15
		for i in mini(4, bk.size()):
			var bd = Content.find_boss(bk[i])
			var b: Dictionary = s.boss[bk[i]]
			ui.text("%s ×%d" % [bd.name if bd else bk[i], b.n], 24, y, {"size": "s"})
			ui.text("%s · %s" % [_clock(roundi(b.sum / maxf(1, b.n))), _clock(roundi(b.max))], C.W - 24, y, {"size": "s", "align": "right", "color": Color("d8c8e8")})
			y += 13
		y += 8
	# 더 깊은 균열
	var dp: Dictionary = app.save.d.deep.by.get(id, {}) if id != "" else {"n": app.save.d.deep.best}
	if int(dp.get("n", 0)) > 0:
		ui.text("가장 깊은 층", 16, y, {"size": "s", "color": Color("c8a0ff")})
		ui.text("%d층%s" % [int(dp.n), " · 심도 %d" % int(dp.depth) if int(dp.get("depth", 0)) > 0 else ""], C.W - 24, y, {"size": "s", "align": "right"})
		y += 17
	# 보스 러시 기록
	var rr: Dictionary = app.save.d.get("rush_rec", {})
	var lines: Array = []
	for k in rr:
		if id != "" and k != id: continue
		for dk in rr[k]:
			var v: Dictionary = rr[k][dk]
			var nm: String = (Content.character(k).name + " ") if id == "" and Content.character(k) else ""
			lines.append(["%s심도 %s" % [nm, dk], "%07d · %s%s" % [int(v.get("score", 0)), _clock(int(v.time)) if int(v.get("time", 0)) > 0 else "완주 없음", " · +%d단계" % int(v.deep) if int(v.get("deep", 0)) > 0 else ""]])
	if not lines.is_empty():
		ui.text("보스 러시 (점수 · 완주 · 이어 간 단계)", 16, y, {"size": "s", "color": Color("ffd24a")})
		y += 15
		for l in lines:
			if y > CLOSE.position.y - 16: break
			ui.text(l[0], 24, y, {"size": "s"})
			ui.text(l[1], C.W - 24, y, {"size": "s", "align": "right", "color": Color("d8c8e8")})
			y += 13
	ui.button(CLOSE, "닫기", false, {"size": "s"})
