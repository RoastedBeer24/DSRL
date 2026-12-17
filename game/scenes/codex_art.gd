# 보스 도감: 도트·초상화 보기. 도감 상세(codex_entry.gd)의 [도트·초상화] 버튼으로 연다.
# 도트: 시트의 모션(대기·페이즈별 공격·전환·쓰러짐)을 골라 재생/정지, 한 프레임씩 넘기기, 빠르기, 반복, 크기(맞춤·실제 크기)
# 초상화: 표정마다 크게 본다
# 키: Tab 도트/초상화 전환, 위아래 모션(초상화는 표정), 좌우 한 프레임(재생 중이면 멈춘다), 엔터·스페이스 재생/정지, Esc 닫기
extends RefCounted

const C = preload("res://game/core/cfg.gd")

## 모션 이름 → 화면 이름 (시트에 있는 것만 차례대로 보인다)
const ANIMS := [["idle", "대기"], ["attack", "공격 1"], ["attack2", "공격 2"], ["attack3", "공격 3"], ["attack4", "공격 4"], ["shift", "페이즈 전환"], ["down", "쓰러짐"]]
## 표정 id → 화면 이름 (없는 이름은 id 그대로)
const FACES := {"base": "기본", "angry": "화남", "smug": "의기양양", "laugh": "웃음", "cold": "냉담", "smile": "미소", "sad": "슬픔",
	"soft": "온화", "smirk": "비웃음", "pout": "뾰로통", "flustered": "당황", "grin": "씩 웃음", "weary": "지침", "stern": "엄격",
	"sorrow": "비탄", "shock": "놀람", "lewd": "요염", "damaged": "상처", "cry": "울음"}
const SPEEDS := [1.0, 0.5, 0.25]

var app
var opaque := true
var it: Dictionary
var def: Dictionary
var col := Color.WHITE
var mode := "sprite"       # sprite | portrait
var anims: Array = []      # [id, 이름]
var ai := 0                # 고른 모션
var fi := 0                # 모션 안의 프레임 번호
var acc := 0.0
var playing := true
var loop := true
var spd := 0
var fit := true            # 맞춤 / 실제 크기(게임 화면 크기)
var faces: Array = []      # 표정 id (기본이 먼저)
var face := 0
var t := 0.0
var _big := {}             # 표정 → 크게 키운 초상화 (부드럽게 키워 둔다)

var box := Rect2(6, 6, C.W - 12, C.H - 12)
var tab_spr := Rect2(14, 30, 118, 20)
var tab_por := Rect2(138, 30, 118, 20)
var stage := Rect2(14, 56, C.W - 28, 236)
var b_prev := Rect2(14, 344, 34, 22)
var b_play := Rect2(52, 344, 62, 22)
var b_next := Rect2(118, 344, 34, 22)
var b_spd := Rect2(156, 344, 48, 22)
var b_loop := Rect2(208, 344, 48, 22)
var b_fit := Rect2(14, 394, 100, 20)
var close_btn := Rect2(170, 442, 86, 24)

func _init(a, entry: Dictionary) -> void:
	app = a
	it = entry
	def = it.def
	col = Color(def.color)
	var m: Dictionary = _sheet().meta
	for an in ANIMS:
		if m.animations.has(an[0]): anims.append(an)
	var por: Dictionary = app.assets.bosses[def.id].portraits
	if por.has("base"): faces.append("base")
	var rest: Array = por.keys()
	rest.sort()
	for k in rest:
		if k != "base" and por[k] != null: faces.append(k)

func _sheet() -> Dictionary:
	return app.assets.bosses[def.id].sheet

func _anim() -> Dictionary:
	return _sheet().meta.animations[anims[ai][0]]

## 모션 버튼 자리: 한 줄에 넷, 두 줄
func _anim_btn(i: int) -> Rect2:
	var w := (stage.size.x - 3 * 4.0) / 4.0
	return Rect2(stage.position.x + (i % 4) * (w + 4.0), 298.0 + (i / 4) * 22.0, w, 18)

## 표정 버튼 자리: 한 줄에 넷
func _face_btn(i: int) -> Rect2:
	var w := (stage.size.x - 3 * 4.0) / 4.0
	return Rect2(stage.position.x + (i % 4) * (w + 4.0), 300.0 + (i / 4) * 22.0, w, 18)

func _pick_anim(i: int) -> void:
	ai = clampi(i, 0, anims.size() - 1)
	fi = 0
	acc = 0.0
	playing = true
	loop = anims[ai][0] != "down"   # 쓰러짐은 한 번만
	app.snd.play("pop")

func _step_frame(d: int) -> void:
	playing = false
	var n: int = _anim().frames.size()
	fi = posmod(fi + d, n)
	app.snd.play("pop")

func update(dt: float) -> void:
	t += dt
	var inp = app.inp
	if inp.back() or inp.tapped(close_btn):
		app.snd.play("select")
		app.pop()
		return
	if inp.key_hit(KEY_TAB):
		mode = "portrait" if mode == "sprite" else "sprite"
		app.snd.play("pop")
	if inp.tapped(tab_spr) and mode != "sprite":
		mode = "sprite"; app.snd.play("pop")
	if inp.tapped(tab_por) and mode != "portrait":
		mode = "portrait"; app.snd.play("pop")
	var nv: Vector2i = inp.nav()
	if mode == "sprite":
		if nv.y != 0: _pick_anim(posmod(ai + nv.y, anims.size()))
		if nv.x != 0: _step_frame(nv.x)
		for i in anims.size():
			if inp.tapped(_anim_btn(i)): _pick_anim(i)
		if inp.tapped(b_prev): _step_frame(-1)
		if inp.tapped(b_next): _step_frame(1)
		if inp.confirm() or inp.tapped(b_play):
			# 반복 없이 끝까지 간 모션은 처음부터 다시
			if not playing and not loop and fi == _anim().frames.size() - 1: fi = 0
			playing = not playing
			acc = 0.0
			app.snd.play("pop")
		if inp.tapped(b_spd):
			spd = (spd + 1) % SPEEDS.size(); app.snd.play("pop")
		if inp.tapped(b_loop):
			loop = not loop; app.snd.play("pop")
		if inp.tapped(b_fit):
			fit = not fit; app.snd.play("pop")
		if playing:
			var an: Dictionary = _anim()
			var n: int = an.frames.size()
			acc += dt * SPEEDS[spd]
			var per: float = 1.0 / maxf(1.0, float(an.fps))
			while acc >= per:
				acc -= per
				if fi + 1 < n: fi += 1
				elif loop: fi = 0
				else:
					playing = false
					acc = 0.0
					break
	else:
		var d: int = nv.x + nv.y
		if d != 0 and not faces.is_empty():
			face = posmod(face + d, faces.size()); app.snd.play("pop")
		for i in faces.size():
			if inp.tapped(_face_btn(i)) and face != i:
				face = i; app.snd.play("pop")

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.9)
	ui.panel(box.position.x, box.position.y, box.size.x, box.size.y, col, Color(0.06, 0.04, 0.1, 0.98))
	ui.text(def.name, C.W / 2.0, 12, {"align": "center", "size": "s", "color": col})
	ui.button(tab_spr, "도트", mode == "sprite", {"size": "s"})
	ui.button(tab_por, "초상화", mode == "portrait", {"size": "s"})
	if mode == "sprite": _draw_sprite(c)
	else: _draw_portrait(c)
	ui.text("Tab 전환 · ↑↓ 고르기 · ←→ 프레임" if mode == "sprite" else "Tab 전환 · ←→ 표정", 14, 448, {"size": "s", "color": Color("6a5a7a")})
	ui.button(close_btn, "닫기", false, {"size": "s"})

func _draw_sprite(c: CanvasItem) -> void:
	var ui = app.ui
	var w = it.world
	var top := Color(w.bg[0]); var bot := Color(w.bg[2])
	var n := 12
	for i in n:
		c.draw_rect(Rect2(stage.position.x, stage.position.y + stage.size.y * i / n, stage.size.x, ceilf(stage.size.y / n)), top.lerp(bot, float(i) / (n - 1)))
	c.draw_rect(stage, Color(col, 0.5), false, 1.0)
	var B: Dictionary = _sheet()
	var m: Dictionary = B.meta
	var fw: float = m.frame[0]
	var fh: float = m.frame[1]
	var den: float = app.assets.density(B)
	# 시트 1픽셀이 화면(2배 밀도 버퍼)에서 차지하는 픽셀 s 를 정수나 1/정수로 맞춰 픽셀이 고르게 보이게 한다
	var s: float = 2.0 / den   # 실제 크기: 게임 화면에서 보이는 그대로
	if fit:
		var want: float = minf((stage.size.x - 8.0) / fw, (stage.size.y - 8.0) / fh) * 2.0
		s = floorf(want) if want >= 1.0 else 1.0 / ceilf(1.0 / want)
	var k: float = s / 2.0     # 게임 좌표 / 시트 픽셀
	var an: Dictionary = _anim()
	var fr: int = an.frames[clampi(fi, 0, an.frames.size() - 1)]
	var size := Vector2(fw, fh) * k
	var o := (stage.get_center() - size / 2.0).round()
	var full := Rect2(o, size)
	var vis := full.intersection(stage.grow(-1.0))
	if vis.has_area():
		var src := Rect2(app.assets.boss_src(B, fr).position + (vis.position - o) / k, vis.size / k)
		c.draw_texture_rect_region(B.tex, vis, src)
	# 칸 테두리 (프레임 크기를 알 수 있게, 옅게)
	c.draw_rect(vis, Color(1, 1, 1, 0.08), false, 1.0)
	ui.text("%d / %d" % [fi + 1, an.frames.size()], stage.end.x - 4, stage.position.y + 4, {"align": "right", "size": "s", "color": Color(1, 1, 1, 0.75)})
	ui.text("%d fps" % int(an.fps), stage.position.x + 4, stage.position.y + 4, {"size": "s", "color": Color(1, 1, 1, 0.6)})
	for i in anims.size():
		ui.button(_anim_btn(i), anims[i][1], i == ai, {"size": "s"})
	ui.button(b_prev, "◀", false, {"size": "s"})
	ui.button(b_play, "정지" if playing else "재생", playing, {"size": "s"})
	ui.button(b_next, "▶", false, {"size": "s"})
	ui.button(b_spd, "%s×" % str(SPEEDS[spd]), spd != 0, {"size": "s"})
	ui.button(b_loop, "반복", loop, {"size": "s"})
	ui.button(b_fit, "맞춤" if fit else "실제 크기", false, {"size": "s"})
	ui.text("%d×%d (게임 %d×%d)" % [int(fw), int(fh), int(fw / den), int(fh / den)], b_fit.end.x + 8, b_fit.position.y + 4, {"size": "s", "color": Color("8a7a9a")})

func _draw_portrait(c: CanvasItem) -> void:
	var ui = app.ui
	if faces.is_empty():
		ui.text("초상화가 없다", C.W / 2.0, 160, {"align": "center", "size": "s", "color": Color("8a7a9a")})
		return
	var id: String = faces[face]
	var tex: Texture2D = app.assets.bosses[def.id].portraits[id]
	var sz := 236.0
	var x := (C.W - sz) / 2.0
	var y := 58.0
	c.draw_rect(Rect2(x - 1, y - 1, sz + 2, sz + 2), Color(col, 0.6), false, 1.0)
	c.draw_texture_rect(_grow(id, tex, int(sz * 2.0)), Rect2(x, y, sz, sz), false)
	for i in faces.size():
		ui.button(_face_btn(i), FACES.get(faces[i], faces[i]), i == face, {"size": "s"})

## 초상화를 화면 크기(px)에 맞게 부드럽게 키운 그림 (최근접으로 키우면 고르지 않은 배율에서 픽셀이 들쭉날쭉해진다)
func _grow(id: String, tex: Texture2D, px: int) -> Texture2D:
	if tex == null or tex.get_width() >= px: return tex
	if not _big.has(id):
		var im: Image = tex.get_image()
		if im == null: return tex
		if im.is_compressed(): im.decompress()
		im.resize(px, px, Image.INTERPOLATE_LANCZOS)
		_big[id] = ImageTexture.create_from_image(im)
	return _big[id]

func state() -> Dictionary:
	return {"screen": "codex_art", "id": def.id, "mode": mode, "anim": anims[ai][0] if not anims.is_empty() else "", "frame": fi, "playing": playing, "face": faces[face] if not faces.is_empty() else ""}
