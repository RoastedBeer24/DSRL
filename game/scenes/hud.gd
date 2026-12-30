# 플레이 화면 위의 표시: 체력, 점수, 구역, 버스트·대시 게이지, 보스 체력, 구역 연출, 페이즈 한마디.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Envs = preload("res://game/content/envs.gd")
const Story = preload("res://game/core/story.gd")
const Lab = preload("res://game/content/lab.gd")
const Duel = preload("res://game/content/duel.gd")

static func draw(app, g, play) -> void:
	var ui = app.ui
	var du: bool = not g.duel.is_empty()
	var p = Duel.foe(g) if du else g.me
	var touch: bool = app.inp.touch_seen
	var ic: Dictionary = app.assets.icons
	var coop: bool = g.players.size() > 1
	# 초상화는 화면 해상도 층(overlay)에 따로 그려져 컷인 띠보다 위에 온다: 컷인 동안은 감춘다
	var pk: float = 0.0 if not play.cutin.is_empty() else 1.0
	for i in g.max_lives: ui.tex(ic["heart"] if i < g.lives else ic["heart-empty"], 4 + i * 15, 3)
	ui.text(("보스 맡음" if play.boss_side() else "도전자") if du else "%07d" % g.score, C.W - 30 if touch else C.W - 5, 4, {"size": "s", "align": "right"})
	var dl: float = Duel.left(g) if du else 0.0
	if du: ui.text("%d초" % int(ceilf(dl)), C.W / 2 + 10, 3, {"align": "center", "color": Color("ff8a7a") if dl <= 15.0 else Color("ffe46a")})
	else: ui.text("시험장" if not g.lab.is_empty() else g.deep_name(g.deep_n) if g.deep_n > 0 else "최종 구역" if g.is_final else "구역 %d/%d" % [g.zone + 1, g.zones], C.W / 2 + 10, 4, {"size": "s", "align": "center", "color": Color("d8c8e8")})

	# 버스트 게이지 (코옵은 두 사람 것을 나란히)
	var gx := 62.0
	var gw := C.W - 124.0
	var gy := C.H - 9.0
	var n: int = g.players.size()
	if play.boss_side():
		n = 0
		Duel.draw_boss(app, g)
	elif du: n = 1
	for q in g.players if n == g.players.size() else ([p] if n == 1 else []):
		var x0: float = gx + (gw / n) * (q.idx if n > 1 else 0) + (1 if q.idx > 0 and n > 1 else 0)
		var w0: float = gw / n - (1 if n > 1 else 0)
		var full: bool = q.gauge >= 100.0
		ui.rect(x0 - 2, gy - 2, w0 + 4, 8, Color("8a6a32"))      # 금테 (UI 틀과 같은 색)
		ui.rect(x0 - 1, gy - 1, w0 + 2, 6, Color("08060c"))
		ui.rect(x0, gy, w0, 4, Color("2a2444"))
		var col: Color = (Color.WHITE if int(g.time * 6.0) % 2 == 1 else Color("ff8ab8")) if full else (C.P_COLORS[q.idx] if coop else Color("5fb4ff"))
		ui.rect(x0, gy, roundf(w0 * q.gauge / 100.0), 4, col)
	# 대시: 다시 쓸 수 있을 때까지 차오르는 작은 막대
	var dk: float = 1.0 - clamp(p.dash_cd / g.dash_wait(p), 0.0, 1.0)
	# 대시 금지 구역 안에서는 붉게 잠긴다 (금지된 대시를 누르면 깜빡인다)
	var lock: bool = p.deny_dash
	var lk: bool = lock and (p.deny_t <= 0.0 or int(g.time * 20.0) % 2 == 0)
	if n > 0:
		ui.tex(ic["dash"], gx - 14, gy - 12, Color("ff4a6a") if lk else Color(1, 1, 1, 1.0 if dk >= 1.0 and not lock else 0.4))
		ui.rect(gx, gy - 8, 40, 3, Color("08060c"))
		ui.rect(gx, gy - 8, roundf(40 * dk), 3, (Color("ff4a6a") if lk else Color("5a1a2a")) if lock else (Color("9affc8") if dk >= 1.0 else Color("4a7a6a")))
		if p.mods.dash_two > 0.0:   # 두 걸음: 하나 더 모은 대시
			ui.rect(gx + 42, gy - 8, 20, 3, Color("08060c"))
			ui.rect(gx + 42, gy - 8, 20 if p.dash_two > 0 else roundf(20 * (1.0 - clampf(p.dash_two_t / g.dash_wait(p), 0.0, 1.0))), 3, Color("9affc8") if p.dash_two > 0 else Color("4a7a6a"))

	if not g.lab.is_empty(): _lab(ui, g)
	elif g.boss:
		var e = g.boss
		var bw := C.W - 20.0
		var pn: int = e.def.phases.size()
		var inv: bool = g.boss_invuln(e)
		ui.text("%s  %s" % [e.def.title, e.def.name], 10, 18, {"size": "s", "color": Color("ffe2b8")})
		var pn_s: String = g.phase_name(e)
		if pn_s != "" and e.state != "enter":
			ui.text(pn_s, C.W - 10, 18, {"size": "s", "align": "right", "color": Color(e.def.color)})
		ui.rect(8, 30, bw + 4, 8, Color("8a6a32"))
		ui.rect(9, 31, bw + 2, 6, Color("08060c"))
		ui.rect(10, 32, bw, 4, Color("4a1a2a"))
		var hpk: float = clamp(e.hp / e.mx, 0.0, 1.0) if e.mx > 0.0 else 1.0
		# 무적일 때는 체력 막대가 하얗게 깜빡인다
		var hc := Color("ff5a6a")
		if inv and e.state != "down": hc = Color.WHITE if int(g.time * 8.0) % 2 == 0 else Color("b8b8d8")
		ui.rect(10, 32, roundf(bw * hpk), 4, hc)
		var marks: Array = g.phase_marks(e.def)
		# 페이즈 경계 눈금: 아직 남은 경계는 막대 위아래로 튀어나온 금색, 지난 경계는 어두운 금
		if du:   # 셋째 기술이 열리는 자리
			ui.rect(10 + roundf(bw * C.DUEL.third), 29, 1, 10, Color("ffd24a"))
		for i in range(1, pn if not du else 0):
			var mx: float = 10 + roundf(bw * (1.0 - marks[i]))
			if i > e.phase:
				ui.rect(mx - 1, 28, 3, 12, Color("08060c"))
				ui.rect(mx, 29, 1, 10, Color("ffd24a"))
			else: ui.rect(mx, 32, 1, 4, Color("08060c"))
		if e.state == "shift": ui.text("무적", C.W / 2, 40, {"size": "s", "align": "center", "color": Color.WHITE, "alpha": 0.6 + 0.4 * sin(g.time * 10.0)})
		# 차원이 열릴 때: 가운데에 연 세계의 이름
		if g.portal > 0.35:
			var dw = preload("res://game/content/index.gd").world(g.portal_id)
			if dw:
				var pa: float = clamp((g.portal - 0.35) / 0.2, 0.0, 1.0) * clamp((1.0 - g.portal) / 0.15 + 0.3, 0.0, 1.0)
				ui.text("차원이 열린다", C.W / 2, 196, {"size": "s", "align": "center", "color": Color("d8c8e8"), "alpha": pa})
				ui.text(dw.nihil.name if dw.get("nihil") else "공허 개화", C.W / 2, 210, {"size": "l", "align": "center", "color": Color(dw.bg[3]), "alpha": pa})

	if coop:
		for q in g.players:
			if q.gone or g.dead: continue
			var qn: String = q.name if q.name != "" else "P%d" % (q.idx + 1)
			var qw: float = ui.width(qn, "s") / 2.0 + 2.0
			ui.text(qn, clamp(q.x, qw, C.W - qw), q.y + 20, {"size": "s", "align": "center", "color": C.P_COLORS[q.idx], "alpha": 0.8 if q.local else 0.55})
	if not play.heir.is_empty(): _heir(app, play)
	if play.notice_t > 0.0: ui.text(play.notice, C.W / 2, 60, {"size": "s", "align": "center", "color": Color("ffd24a")})

	if p.gauge >= 100.0 and g.phase != "intro" and not play.boss_side():
		var hint: String = ("버스트 준비 · 화면 두 번 누르기" if app.save.d.touch.double_tap else "버스트 준비") if touch else "버스트 준비 · %s" % app.inp.key_name(int(app.save.d["keys"].burst[0]))
		ui.text(hint, C.W / 2, gy - 24, {"size": "s", "align": "center", "color": Color("ffd0e4")})

	var eh: Array = Envs.hint(g)   # 구역 환경 기믹 안내 (입장 때는 이득·손해 두 줄)
	for i in eh.size(): ui.text(eh[i][0], C.W / 2, (94 if g.phase == "intro" else (40 if g.boss else 20)) + i * 13, {"size": "s", "align": "center", "color": eh[i][1], "alpha": eh[i][2]})

	match g.phase:
		"intro":
			var rz: bool = g.rush and not g.is_final   # 보스 러시는 니힐 맵에서 단계만 센다
			var w = load("res://game/content/index.gd").final_world() if rz else g.world
			var a: float = clamp(min(g.pt / 0.3, (C.INTRO_TIME - g.pt) / 0.3), 0.0, 1.0)
			ui.text("보스 맡기" if du else g.deep_name(g.deep_n) if g.deep_n > 0 else "최종 구역" if g.is_final else ("보스 러시 %d단계" if rz else "구역 %d") % (g.zone + 1), C.W / 2, 50, {"size": "s", "align": "center", "color": Color("ffd24a"), "alpha": a})
			var wsz: String = ui.fit(w.name, C.W - 20.0, ["l", "m"])
			ui.text(w.name, C.W / 2, 64 if wsz == "l" else 70, {"size": wsz, "align": "center", "alpha": a})
			if not coop and not g.rush and g.deep_n == 0 and not play.zone_talk and Story.zone_line(p.def.id, w.id).get("text", "") != "":
				# 초상화와 한마디 (옛 형식. 새 형식은 대화 장면으로 나온다)
				var por: Dictionary = app.assets.chars[p.look].portraits
				var zl: Dictionary = Story.zone_line(p.def.id, w.id)
				ui.portrait(por.get(zl.get("face", "base"), por.base), 8, 104, 128, Color(1, 1, 1, a * pk), p.def.color)
				# 상자 높이는 줄 수에 맞춘다 (이름 22 + 줄마다 15 + 아래 여백). 3줄보다 낮아지지는 않는다
				var zt: String = ui.wrap(zl.get("text", ""), C.W - 160)
				var zn: int = max(3, zt.count("\n") + 1)
				ui.panel(142, 130, C.W - 148, 22 + zn * 15 + 11, Color(p.def.color, a), Color(0.06, 0.04, 0.1, 0.9 * a))
				ui.text(p.def.name, 148, 136, {"size": "s", "color": p.def.color, "alpha": a})
				ui.text(zt, 148, 152, {"alpha": a})
		"warn":
			if int(g.pt * 5.0) % 2 == 0: ui.text("강한 기척이 다가온다…!", C.W / 2, 150, {"align": "center", "color": Color("ff8a7a")})
		"clear":
			ui.text("보스 격파!" if du else g.deep_name(g.deep_n) + " 돌파!" if g.deep_n > 0 else "균열이 닫힌다…" if g.is_final else "구역 돌파!", C.W / 2, 180, {"size": "l", "align": "center", "color": Color("ffe46a")})

	# 큰 글자 알림 (윷 결과, 계절 이름 등)
	if not g.ann.is_empty():
		var at: float = g.ann.t
		var aa: float = clamp(min(at / 0.12, (g.ann.dur - at) / 0.25), 0.0, 1.0)
		var sc: float = 1.0 + max(0.0, 0.12 - at) * 3.0
		ui.text(g.ann.text, C.W / 2, 214 - 6.0 * (sc - 1.0) * 10.0, {"size": "l", "align": "center", "color": g.ann.color, "alpha": aa})

	# 중간보스 이름표: 왼쪽에서 미끄러져 들어와 잠시 머문다
	var mc = play.mid_card
	if mc:
		var ct: float = mc.t
		var ca: float = clamp(min(ct / 0.25, (C.MIDBOSS.card - ct) / 0.4), 0.0, 1.0)
		var ox: float = -40.0 * pow(1.0 - clamp(ct / 0.3, 0.0, 1.0), 2.0)
		var md: Dictionary = mc.def
		var mcol := Color(md.color)
		var mpor: Dictionary = app.assets.bosses[md.id].portraits
		ui.panel(ox + 60, 152, C.W - 76, 50, Color(mcol, ca), Color(0.06, 0.04, 0.1, 0.88 * ca))
		ui.portrait(mpor.base, ox + 10, 140, 64, Color(1, 1, 1, ca * pk), mcol)
		ui.text("중간보스", ox + 82, 156, {"size": "s", "color": Color("ffe2b8"), "alpha": ca})
		ui.text(md.title, ox + 82, 169, {"size": "s", "color": mcol, "alpha": ca})
		ui.text(md.name, ox + 82, 182, {"size": "m", "alpha": ca})

	# 페이즈가 바뀔 때 보스의 한마디
	var b = play.banner
	if b:
		var a2: float = clamp(min(b.t / 0.2, (b.dur - b.t) / 0.3), 0.0, 1.0)
		var mine2: bool = b.line.who == "me"
		var por2: Dictionary = app.assets.chars[p.look].portraits if mine2 else app.assets.bosses[b.boss.id].portraits
		var bc := Color(p.def.color) if mine2 else Color(b.boss.color)
		ui.portrait(por2.get(b.line.face, por2.base), 8, 126, 56, Color(1, 1, 1, a2 * pk), bc)
		# 상자 높이는 줄 수에 맞춘다 (이름 16 + 줄마다 13 + 아래 여백). 2줄보다 낮아지지는 않는다
		var bt: String = ui.wrap(b.line.text, C.W - 88, "s")
		var bn: int = max(2, bt.count("\n") + 1)
		ui.panel(68, 130, C.W - 76, 16 + bn * 13 + 6, Color(bc, a2), Color(0.06, 0.04, 0.1, 0.88 * a2))
		ui.text(p.def.name if mine2 else b.boss.name, 73, 133, {"size": "s", "color": bc, "alpha": a2})
		ui.text(bt, 73, 146, {"size": "s", "alpha": a2})

## 시험장: 초당 피해(최근 몇 초)와 최고·평균, 어디서 나온 피해인지
static func _lab(ui, g) -> void:
	var l: Dictionary = g.lab
	var now: float = Lab.recent(g)
	ui.panel(8, 20, C.W - 16, 58, Color("e0b060"), Color(0.06, 0.04, 0.1, 0.8))
	ui.text("초당 피해 (최근 %d초)" % int(C.LAB.win), 15, 24, {"size": "s", "color": Color("ffe2b8")})
	ui.text("%.1f" % now, 15, 36, {"size": "l", "color": Color("ffe46a")})
	ui.text("최고 %.1f" % l.best, C.W - 15, 24, {"size": "s", "align": "right", "color": Color("ffb07a")})
	ui.text("평균 %.1f" % Lab.average(g), C.W - 15, 36, {"size": "s", "align": "right", "color": Color("d8c8e8")})
	ui.text("%d초" % int(l.t), C.W - 15, 48, {"size": "s", "align": "right", "color": Color("8a7a9a")})
	if l.sum <= 0.0:
		ui.text("허수아비를 때리면 재기 시작합니다", 15, 63, {"size": "s", "color": Color("8a7a9a")})
		return
	var x := 15.0
	for k in [["main", "기본", "8ad4ff"], ["sub", "보조", "9affc8"], ["burst", "버스트", "ff8ab8"], ["dash", "대시", "ffe46a"], ["etc", "그 밖", "c8b8d8"]]:
		var r: float = float(l.src.get(k[0], 0.0)) / l.sum
		if r <= 0.0: continue
		var s: String = "%s %d%%" % [k[1], int(roundf(r * 100.0))]
		ui.text(s, x, 63, {"size": "s", "color": Color(k[2])})
		x += ui.width(s, "s") + 8.0

## 방금 받은 최종보스 카드: 화면 아래쪽에 잠시 띄운다 (게임은 멈추지 않는다)
static func _heir(app, play) -> void:
	var ui = app.ui
	var u: Dictionary = play.heir.u
	var k: float = clampf(minf(play.heir.t / 0.25, (C.HEIR_CARD - play.heir.t) / 0.4), 0.0, 1.0)
	var ds: String = ui.wrap(u.desc.call(1), 218, "s")
	var h: float = 40.0 + (ds.count("\n") + 1) * 12.0
	var y := 232.0 + (1.0 - k) * 10.0
	var col := Color(u.col)
	ui.panel(18, y, C.W - 36, h, Color(col, k), Color(0.07, 0.05, 0.11, 0.88 * k))
	ui.text("최종보스 카드를 받았다", 26, y + 5, {"size": "s", "color": col, "alpha": k})
	ui.text(u.name, 26, y + 18, {"color": Color("ffe9a0"), "alpha": k})
	ui.text(ds, 26, y + 35, {"size": "s", "color": Color("d8c8e8"), "lh": 12, "alpha": k})
