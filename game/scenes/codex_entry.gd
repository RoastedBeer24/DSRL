# 보스 도감: 한 보스의 상세. 초상화·이름·칭호·세계·전적, 도트 모션, 소개·페이즈·바닥 패턴 설명.
# 페이즈 줄을 누르면 그 페이즈부터 패턴 미리보기(codex_preview.gd). [도트·초상화](Tab)는 모션·표정 보기(codex_art.gd). 좌우 키나 도트 양옆 화살표로 앞뒤 보스
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const LH := 13.0
const PAD := 10.0

var app
var book                   # 목록 장면 (codex.gd): 항목과 '아는 보스' 판단을 빌린다
var idx := 0
var it: Dictionary
var def: Dictionary
var col := Color.WHITE
var box := Rect2(6, 6, C.W - 12, C.H - 12)
var stage := Rect2(14, 122, C.W - 28, 100)
var view := Rect2()
var prev_btn := Rect2(14, 122, 26, 100)
var next_btn := Rect2(C.W - 40, 122, 26, 100)
var pv_btn := Rect2(14, 442, 96, 24)
var art_btn := Rect2(114, 442, 86, 24)    # 도트·초상화 보기 (codex_art.gd). 키: Tab
var close_btn := Rect2(204, 442, 52, 24)
var prac_btn := Rect2(14, 414, 120, 22)    # 보스 연습 (한 번 쓰러뜨린 보스만, practice.gd)
var badge_btn := Rect2(138, 414, 118, 22)  # 이 보스의 배지 (badges.gd 보스별)
var body: Array = []       # [글, x, 영역 안 y, 색]
var hits: Array = []       # [영역 안 y0, y1, 페이즈 번호] 누르면 그 페이즈 미리보기
var body_h := 0.0
var scroll := 0.0
var goal := 0.0          # 휠이 옮기는 목표 (스크롤이 부드럽게 따라간다)
var vel := 0.0           # 끌다 놓았을 때의 관성
var t := 0.0
var _ptr := {}

func _init(a, list_scene, i: int) -> void:
	app = a
	book = list_scene
	_pick(i)

func _pick(i: int) -> void:
	idx = i
	it = book.list[i]
	def = it.def
	col = Color(def.color)
	body.clear(); hits.clear()
	scroll = 0.0
	goal = 0.0
	vel = 0.0
	t = 0.0
	_layout()

func _layout() -> void:
	var ui = app.ui
	var tx: Dictionary = Content.codex_text().get(def.id, {})
	view = Rect2(box.position.x + 4.0, 230.0, box.size.x - 8.0, prac_btn.position.y - 236.0)
	var bx: float = box.position.x + PAD
	var bw: float = box.size.x - PAD * 2.0 - 6.0
	var y := 0.0
	y = _para(tx.get("intro", ""), bx, y, bw, Color("e8dcf0")) + 8.0
	body.append(["패턴  (누르면 미리보기)", bx, y, Color("8a7a9a")])
	y += LH + 2.0
	var names: Array = def.get("phase_names", [])
	var ph: Array = tx.get("phases", [])
	for p in def.phases.size():
		var y0 := y
		var nm: String = names[p] if p < names.size() else "페이즈 %d" % (p + 1)
		body.append(["%d  %s" % [p + 1, nm], bx, y, col])
		y += LH
		if p < ph.size(): y = _para(ph[p], bx + 8.0, y, bw - 8.0, Color.WHITE)
		hits.append([y0, y, p])
		y += 5.0
	if tx.has("low"):
		var lo: String = tx.low
		var k: int = lo.find(":")
		var y0 := y
		body.append(["바닥  " + (lo.substr(0, k) if k > 0 else ""), bx, y, Color("ffd24a")])
		y += LH
		y = _para("체력이 거의 다 깎이면. " + (lo.substr(k + 1).strip_edges() if k > 0 else lo), bx + 8.0, y, bw - 8.0, Color.WHITE)
		hits.append([y0, y, def.phases.size()])
		y += 5.0
	# 깊은 구역에서 더해지는 패턴 겹 (cfg LAYERS: 겹 i 는 그 겹 수가 처음 i+1 이 되는 구역부터)
	var ly: Array = tx.get("layers", [])
	if not ly.is_empty() and not def.has("dims"):
		y += 3.0
		body.append(["깊은 구역에서 더해지는 패턴", bx, y, Color("8a7a9a")])
		y += LH + 2.0
		var tbl: Array = C.LAYERS.mid if def.get("mid", false) else C.LAYERS.zone
		for i in ly.size():
			var z := tbl.size()
			for k in tbl.size():
				if tbl[k] > i:
					z = k + 1
					break
			var s: String = ly[i]
			var k2: int = s.find(":")
			body.append(["+%d  %s  (%d구역부터)" % [i + 1, s.substr(0, k2) if k2 > 0 else "", z], bx, y, Color("8fd8ff")])
			y += LH
			y = _para(s.substr(k2 + 1).strip_edges() if k2 > 0 else s, bx + 8.0, y, bw - 8.0, Color("d8d0e0")) + 4.0
	# 최종보스: 열 수 있는 차원
	if def.has("dims"):
		y += 3.0
		body.append(["열리는 차원  (페이즈 2~4에 하나씩)", bx, y, Color("8a7a9a")])
		y += LH + 2.0
		var dt: Dictionary = Content.codex_text().get("_dims", {})
		for w in Content.worlds():
			body.append([w.name, bx, y, Color(w.bg[3])])
			y += LH
			y = _para(dt.get(w.id, ""), bx + 8.0, y, bw - 8.0, Color("d8d0e0")) + 4.0
	body_h = y

func _para(s: String, x: float, y: float, w: float, c: Color) -> float:
	if s == "": return y
	for ln in app.ui.wrap(s, w, "s").split("\n"):
		body.append([ln, x, y, c])
		y += LH
	return y

func _max_scroll() -> float:
	return max(0.0, body_h - view.size.y)

## 앞뒤의 아는 보스로 넘긴다
func _step(d: int) -> void:
	var n: int = book.list.size()
	var j := idx
	for k in n:
		j = posmod(j + d, n)
		if book.known(book.list[j].def.id):
			if j != idx:
				app.snd.play("select")
				_pick(j)
				book.sel = j
				book._show_sel()
			return

func _preview(ph: int) -> void:
	app.snd.play("select")
	app.push(load("res://game/scenes/codex_preview.gd").new(app, it, ph))

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	var ms: float = _max_scroll()
	var drag := false
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		var d: float = p.pos.y - _ptr[id]
		scroll -= d
		if dt > 0.0: vel = lerpf(vel, -d / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	drag = not _ptr.is_empty()
	if drag:
		scroll = clamp(scroll, 0.0, ms)
		goal = scroll
	elif absf(vel) > 20.0:
		scroll = clamp(scroll + vel * dt, 0.0, ms)
		vel *= exp(-5.0 * dt)
		if scroll <= 0.0 or scroll >= ms: vel = 0.0
		goal = scroll
	else:
		vel = 0.0
	if inp.wheel != 0.0:
		vel = 0.0
		goal = clamp(goal + inp.wheel * LH * 3.0, 0.0, ms)
	# 위아래 키: 누르고 있는 동안 넘긴다
	if inp.held("up"): goal = max(0.0, goal - 200.0 * dt); scroll = min(scroll, goal + 40.0)
	if inp.held("down"): goal = min(ms, goal + 200.0 * dt); scroll = max(scroll, goal - 40.0)
	if not drag and vel == 0.0:
		scroll = lerpf(scroll, goal, 1.0 - exp(-14.0 * dt))
		if absf(goal - scroll) < 0.3: scroll = goal
	scroll = clamp(scroll, 0.0, ms)
	var nv: Vector2i = inp.nav()
	if nv.x != 0: _step(nv.x)
	if inp.tapped(prev_btn): _step(-1)
	if inp.tapped(next_btn): _step(1)
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.confirm() or inp.tapped(pv_btn):
		_preview(0)
		return
	if inp.tapped(prac_btn):
		if _beaten():
			app.snd.play("select")
			app.push(load("res://game/scenes/practice.gd").new(app, {"boss": def.id, "phase": 0, "zone": 1, "ups": false}))
		else: app.snd.play("pop")
		return
	if inp.tapped(badge_btn):
		app.snd.play("select")
		app.push(load("res://game/scenes/badges.gd").new(app, def.id))
		return
	if inp.key_hit(KEY_TAB) or inp.tapped(art_btn):
		app.snd.play("select")
		app.push(load("res://game/scenes/codex_art.gd").new(app, it))
		return
	for tp in inp.taps:
		if not view.has_point(tp): continue
		var yy: float = tp.y - view.position.y + scroll
		for h in hits:
			if yy >= h[0] - 2.0 and yy < h[1] + 2.0:
				_preview(h[2])
				return

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.85)
	ui.panel(box.position.x, box.position.y, box.size.x, box.size.y, col, Color(0.06, 0.04, 0.1, 0.97))
	var por: Dictionary = app.assets.bosses[def.id].portraits
	ui.portrait(por.get("base"), 16, 18, 96, Color.WHITE, col)
	var x := 120.0
	var w = it.world
	ui.text({"zone": "구역 보스", "mid": "중간보스", "final": "최종 보스", "hidden": "히든 보스"}[it.kind], x, 18, {"size": "s", "color": Color("8a7a9a")})
	ui.text(def.title, x, 31, {"size": "s", "color": Color("d8c8e8")})
	# 긴 이름은 한 단계 작은 글씨로 (칸 안에서 세로 가운데)
	var nsz: String = ui.fit(def.name, box.end.x - 6.0 - x, ["l", "m"])
	ui.text(def.name, x, 43 if nsz == "l" else 49, {"size": nsz, "color": col})
	ui.text(w.name, x, 70, {"size": "s", "color": Color(w.bg[3])})
	var rec: Dictionary = app.save.d.codex.get(def.id, {})
	ui.text("만남 %d · 격파 %d" % [int(rec.get("met", 0)), int(rec.get("down", 0))], x, 84, {"size": "s", "color": Color("b8a8c8")})
	# 쓰러뜨린 캐릭터: 버스트 아이콘을 작게
	var by: Array = rec.get("by", [])
	var ix := x
	for cid in by:
		var ic: Texture2D = app.assets.icons.get("icon-burst-" + cid)
		if ic == null: continue
		c.draw_texture_rect(ic, Rect2(ix, 98, 13, 13), false)
		ix += 15.0
		if ix > box.end.x - 18.0: break
	_draw_stage(c, w)
	# 본문
	var hl := -1
	if not hits.is_empty():
		for tp in app.inp.pointers.values():
			if view.has_point(tp.pos):
				var yy: float = tp.pos.y - view.position.y + scroll
				for h in hits:
					if yy >= h[0] and yy < h[1]: hl = h[2]
	for h in hits:
		if h[2] != hl: continue
		var ry: float = view.position.y + h[0] - scroll
		c.draw_rect(Rect2(view.position.x, ry - 1, view.size.x - 6, h[1] - h[0] + 2), Color(col, 0.15))
	for b in body:
		var y: float = view.position.y + b[2] - scroll
		# 칸 경계에 걸친 줄은 흐리게 (줄이 갑자기 나타나거나 사라지지 않게)
		var a: float = clampf(minf(y - view.position.y, view.end.y - y - LH) / 6.0 + 1.0, 0.0, 1.0)
		if a <= 0.0: continue
		ui.text(b[0], b[1], y, {"size": "s", "color": Color(b[3], b[3].a * a)})
	var ms := _max_scroll()
	if ms > 0.0:
		var tx: float = box.end.x - 7.0
		c.draw_rect(Rect2(tx, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
		var th: float = max(16.0, view.size.y * view.size.y / body_h)
		c.draw_rect(Rect2(tx, view.position.y + (view.size.y - th) * scroll / ms, 2, th), col)
	ui.button(prac_btn, "보스 연습" if _beaten() else "연습 (격파 후)", false, {"size": "s"} if _beaten() else {"size": "s", "color": Color("8a7a9a")})
	ui.button(badge_btn, "배지", false, {"size": "s"})
	ui.button(pv_btn, "패턴 미리보기", true, {"size": "s"})
	ui.button(art_btn, "도트·초상화", false, {"size": "s"})
	ui.button(close_btn, "닫기", false, {"size": "s"})

## 도트 무대: 그 세계 하늘색 위에서 대기 모션, 몇 초마다 공격 모션
func _draw_stage(c: CanvasItem, w) -> void:
	var ui = app.ui
	var top := Color(w.bg[0]); var bot := Color(w.bg[2])
	var n := 10
	for i in n:
		c.draw_rect(Rect2(stage.position.x, stage.position.y + stage.size.y * i / n, stage.size.x, ceilf(stage.size.y / n)), top.lerp(bot, float(i) / (n - 1)))
	c.draw_rect(stage, Color(col, 0.5), false, 1.0)
	var B: Dictionary = app.assets.bosses[def.id].sheet
	var m: Dictionary = B.meta
	var fw: float = m.frame[0]
	var fh: float = m.frame[1]
	# 대기 몇 초 → 공격. 페이즈별 공격 모션(attack2, attack3…)이 있으면 차례로 돌려 보여 준다
	var atks: Array = []
	for nm in ["attack", "attack2", "attack3", "attack4"]:
		if m.animations.has(nm): atks.append(nm)
	var cyc: float = fmod(t, 4.0)
	var atk: bool = cyc > 2.8 and not atks.is_empty()
	var an: Dictionary = m.animations[atks[int(t / 4.0) % atks.size()]] if atk else m.animations.idle
	var at: float = cyc - 2.8 if atk else t
	var fr: int = an.frames[mini(int(at * an.fps), an.frames.size() - 1) if atk else int(at * an.fps) % an.frames.size()]
	# 크기는 대기 모습의 몸 범위로 정하고(프레임은 공격 이펙트용 여백이 크다), 몸이 무대 가운데에 오게 둔다.
	# 공격 이펙트가 무대 밖으로 나가는 부분은 잘라 그린다
	var bd: Rect2 = app.assets.boss_body(B)
	var den: float = app.assets.density(B)
	var bh: float = bd.size.y / den
	var k: float = 1.0 if bh <= stage.size.y - 12.0 else (stage.size.y - 12.0) / bh
	k /= den
	var bob: float = roundf(sin(t * 2.0) * 2.0)
	var o := Vector2(roundf(stage.get_center().x - bd.get_center().x * k), roundf(stage.get_center().y - bd.get_center().y * k + bob))
	var full := Rect2(o, Vector2(fw, fh) * k)
	var vis := full.intersection(stage.grow(-1.0))
	if vis.has_area():
		var src := Rect2(app.assets.boss_src(B, fr).position + (vis.position - o) / k, vis.size / k)
		c.draw_texture_rect_region(B.tex, vis, src)
	ui.text("◀", prev_btn.get_center().x, prev_btn.get_center().y - 7, {"align": "center", "color": Color(col, 0.8)})
	ui.text("▶", next_btn.get_center().x, next_btn.get_center().y - 7, {"align": "center", "color": Color(col, 0.8)})

func state() -> Dictionary:
	return {"screen": "codex_entry", "id": def.id, "scroll": scroll, "body_h": body_h}

## 한 번이라도 쓰러뜨린 보스인가 (연습은 그 뒤에 열린다)
func _beaten() -> bool:
	return int(app.save.d.codex.get(def.id, {}).get("down", 0)) > 0
