# 앱 뼈대: 화면 배치(PC·모바일), 고정 간격 갱신, 장면 스택, 공용 도구.
# 게임 화면은 270×480 SubViewport 에 그리고, 창에는 정수 배율(또는 화면 맞춤)로 확대해 보여 준다.
extends Control

const C = preload("res://game/core/cfg.gd")
const Save = preload("res://game/core/save.gd")
const Inp = preload("res://game/core/inp.gd")
const Ui = preload("res://game/core/ui.gd")
const Assets = preload("res://game/core/assets.gd")
const Sound = preload("res://game/core/sound.gd")
const Net = preload("res://game/core/net.gd")
const Content = preload("res://game/content/index.gd")
const Title = preload("res://game/scenes/title.gd")
const Tester = preload("res://game/core/tester.gd")
const D = preload("res://game/run/draw.gd")
const Console = preload("res://game/scenes/console.gd")
const Keywords = preload("res://game/content/keywords.gd")
const Shop = preload("res://game/content/shop.gd")

## 시간 정지 화면: 물결(반지름 r, 게임 좌표) 안쪽은 차가운 잿빛, 물결 띠는 색이 뒤집힌다
const GRAY := "shader_type canvas_item;\nuniform sampler2D scr : hint_screen_texture, filter_nearest;\nuniform vec2 ctr = vec2(135.0, 84.0);\nuniform float rad = 0.0;\nuniform float band = 14.0;\nvoid fragment() {\n\tvec3 c = texture(scr, SCREEN_UV).rgb;\n\tvec2 p = SCREEN_UV * vec2(270.0, 480.0);\n\tfloat d = distance(p, ctr);\n\tfloat l = dot(c, vec3(0.3, 0.59, 0.11));\n\tvec3 g = vec3(l * 0.86, l * 0.92, l * 1.08);\n\tfloat inside = step(d, rad);\n\tfloat edge = (1.0 - smoothstep(0.0, band, abs(d - rad))) * step(1.0, rad);\n\tvec3 o = mix(c, g, inside);\n\to = mix(o, vec3(1.0) - c * vec3(0.9, 0.8, 0.6), edge * 0.85);\n\tCOLOR = vec4(o, 1.0);\n}\n"
const SHARP := "shader_type canvas_item;\nuniform vec2 tex_size = vec2(270.0, 480.0);\nuniform float px = 2.0;\nvoid fragment() {\n\tvec2 p = UV * tex_size;\n\tvec2 i = floor(p);\n\tvec2 c = fract(p) - 0.5;\n\tvec2 f = sign(c) * max(abs(c) - (0.5 - 0.5 / px), 0.0) * px + 0.5;\n\tCOLOR = texture(TEXTURE, (i + f) / tex_size);\n}\n"

var save
var inp
var ui
var assets
var snd
var net
var vp: SubViewport
var screen: Node2D
var under_layer: Node2D           # 게임 화면 맨 아래: 바탕색과 전장 배경
var glow_layer: Node2D            # 그 위: 빛 번짐(더하기 합성). 그 위에 screen 이 본체를 그린다
var mine_layer: Node2D            # glow 와 screen 사이: 흐리게 그리는 내 공격 (설정 '내 공격 흐리게'일 때만)
var glow_mine: Node2D             # 그 공격의 빛 번짐
var gray_rect: ColorRect          # screen 위: 시간 정지 때 그 아래를 잿빛으로 (물결 안쪽만, 물결 띠는 반전)
var post_layer: Node2D            # 맨 위: 잿빛이 되지 않는 것 (ui.post)
var view: TextureRect
var overlay: Control
var scenes: Array = []
var acc := 0.0
var px := 2.0                     # 게임 1픽셀이 화면에서 차지하는 크기
var view_rect := Rect2()
var mobile := false
var build := 0
var btn_only: Array = []          # 화면 버튼 중 이것만 쓴다 (비어 있으면 모두). 플레이 장면이 정한다
var btn_area := Rect2()          # 화면 버튼을 놓을 수 있는 창 영역 (노치를 뺀 곳)
var btn_base := {}               # 화면 버튼의 기본 자리
var btn_edit := ""               # 단추 배치 화면: 고른 버튼 id (비어 있으면 배치 중이 아니다)
var buttons_on := false           # 플레이 중에만 화면 버튼을 보인다
var burst_fill := 0.0             # 버스트 버튼 충전 표시 (0~1)
var burst_icon := ""              # 버스트 버튼 아이콘 (assets/ui 의 이름)
var backdrop := Color("0c0814")
var tester
var dbg := {"god": false, "hitbox": false}   # 콘솔 테스트 켜짐 (/god 무적, /hitbox 판정 표시). 저장하지 않는다

func _ready() -> void:
	mobile = OS.has_feature("mobile")
	build = int(Engine.get_meta("dsrl_build", 0))
	save = Save.new()
	inp = Inp.new(save)
	ui = Ui.new()
	ui.inp = inp
	ui.load_fonts()
	ui.load_frames()
	ui.kw = Keywords.table()
	assets = Assets.new()
	assets.load_all()
	for ch in Content.characters(): assets.load_char(ch.id, ch.asset, ch.get("face_alias") if ch.get("face_alias") != null else {})
	Shop.load_art(assets)   # 스킨: 그림이 없는 것은 기본 모습으로 불린다
	for w in Content.all_worlds():
		for bid in Content.boss_ids(w): assets.load_boss(bid)
	snd = Sound.new()
	add_child(snd)
	snd.setup(save)
	net = Net.new()
	net.name = "Net"
	add_child(net)
	net.setup(self)

	vp = SubViewport.new()
	vp.size = Vector2i(C.W * C.DENSITY, C.H * C.DENSITY)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	vp.gui_disable_input = true
	add_child(vp)
	# 그리기 층: screen 의 _draw 가 먼저 불려 그림을 모으고(아래 queue_redraw 순서), z 순서로 겹친다:
	# under(바탕·배경) → glow(빛 번짐, 더하기) → screen(본체·화면 글자·메뉴)
	screen = Node2D.new()
	screen.set_script(preload("res://game/core/screen.gd"))
	screen.app = self
	screen.scale = Vector2(C.DENSITY, C.DENSITY)
	vp.add_child(screen)
	under_layer = Node2D.new()
	under_layer.set_script(preload("res://game/core/layer.gd"))
	under_layer.app = self
	under_layer.kind = "under"
	under_layer.z_index = -2
	under_layer.scale = Vector2(C.DENSITY, C.DENSITY)
	vp.add_child(under_layer)
	glow_layer = Node2D.new()
	glow_layer.set_script(preload("res://game/core/layer.gd"))
	glow_layer.app = self
	glow_layer.kind = "glow"
	glow_layer.z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = add
	glow_layer.scale = Vector2(C.DENSITY, C.DENSITY)
	vp.add_child(glow_layer)
	mine_layer = Node2D.new()
	glow_mine = Node2D.new()
	for q in [[glow_mine, "glow_mine"], [mine_layer, "mine"]]:
		q[0].set_script(preload("res://game/core/layer.gd"))
		q[0].app = self
		q[0].kind = q[1]
		q[0].z_index = -1
		q[0].scale = Vector2(C.DENSITY, C.DENSITY)
		vp.add_child(q[0])
	glow_mine.material = add
	D.glow = ui.glow
	gray_rect = ColorRect.new()
	gray_rect.size = Vector2(C.W, C.H) * C.DENSITY
	gray_rect.z_index = 1
	gray_rect.visible = false
	gray_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsh := Shader.new()
	gsh.code = GRAY
	var gmat := ShaderMaterial.new()
	gmat.shader = gsh
	gray_rect.material = gmat
	vp.add_child(gray_rect)
	post_layer = Node2D.new()
	post_layer.set_script(preload("res://game/core/layer.gd"))
	post_layer.app = self
	post_layer.kind = "post"
	post_layer.z_index = 2
	post_layer.scale = Vector2(C.DENSITY, C.DENSITY)
	vp.add_child(post_layer)
	view = TextureRect.new()
	view.texture = vp.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHARP
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tex_size", Vector2(C.W, C.H) * C.DENSITY)
	view.material = mat
	add_child(view)
	overlay = Control.new()
	overlay.set_script(preload("res://game/core/overlay.gd"))
	overlay.app = self
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	_make_field()

	get_viewport().size_changed.connect(layout)
	_init_window()
	layout()
	get_tree().set_auto_accept_quit(true)
	scenes = [Title.new(self)]
	tester = Tester.new(self)

## PC: 모니터에 맞는 가장 큰 정수 배율로 창을 연다. 양옆에 안내를 둘 자리를 조금 남긴다.
func _init_window() -> void:
	if mobile or OS.has_feature("web"): return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			var wh := a.trim_prefix("--size=").split("x")
			get_window().size = Vector2i(int(wh[0]), int(wh[1]))
			return
	var scr := DisplayServer.screen_get_usable_rect()
	var k: int = max(1, int(floor((scr.size.y - 60) / float(C.H))))
	var sz := Vector2i(min(scr.size.x, int(C.H * k * 1.3)), C.H * k)
	get_window().size = sz
	get_window().position = scr.position + (scr.size - sz) / 2
	get_window().min_size = Vector2i(C.W, C.H)
	apply_display()

func apply_display() -> void:
	if mobile: return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if save.d.display.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)

## 창 크기에 맞춰 게임 화면과 화면 버튼의 자리를 다시 잡는다.
func layout() -> void:
	var win := get_viewport_rect().size
	var top := 0.0
	var bottom := 0.0
	if mobile:
		# 노치·홈 표시줄을 피한다
		var safe := DisplayServer.get_display_safe_area()
		var full := DisplayServer.screen_get_size()
		if safe.size.y > 0 and full.y > 0:
			top = safe.position.y * win.y / full.y
			bottom = max(0.0, (full.y - safe.end.y) * win.y / full.y)
	var avail := Rect2(0, top, win.x, win.y - top - bottom)
	var fit: float = min(avail.size.x / C.W, avail.size.y / C.H)
	var whole: float = max(1.0, floor(fit))
	var mode: String = save.d.display.fit
	# 자동: 정수 배율이 화면을 충분히 채우면 정수로, 너무 작아지면(주로 휴대폰) 화면에 맞춘다
	if mode == "integer" or (mode == "auto" and whole / fit >= 0.86): px = whole
	else: px = fit
	var size := Vector2(C.W, C.H) * px
	var pos := Vector2(avail.position.x + (avail.size.x - size.x) / 2.0, avail.position.y + (avail.size.y - size.y) / 2.0)
	var spare: float = avail.size.y - size.y
	# 모바일: 남는 세로 공간은 아래로 몰아 엄지를 올려 둘 자리로 쓴다
	if mobile or inp.touch_seen: pos.y = avail.position.y + min(spare, max(0.0, spare * 0.15))
	pos = pos.round()
	view_rect = Rect2(pos, size)
	view.position = pos
	view.size = size
	(view.material as ShaderMaterial).set_shader_parameter("px", max(1.0, px / C.DENSITY))
	inp.view_pos = pos
	inp.view_scale = px
	_place_field()
	# 화면 버튼은 오른쪽 아래에 모은다: 버스트(크게, 구석), 그 왼쪽에 대시, 위에 저속.
	# 아래에 빈 공간이 넉넉하면 게임 화면 밖에, 아니면 화면 아래쪽에 겹쳐 둔다. 왼쪽 아래는 조이스틱 자리
	var r := 24.0 * px
	var rs := 17.0 * px
	var below: float = avail.end.y - view_rect.end.y
	var by: float = view_rect.end.y + below / 2.0 if below >= r * 2.0 + 12.0 else view_rect.end.y - 34.0 * px
	var bx: float = view_rect.end.x - 34.0 * px
	btn_area = avail
	btn_base = {
		"burst": {"pos": Vector2(bx, by), "r": r, "label": "버스트"},
		"dash": {"pos": Vector2(bx - 58.0 * px, by + 8.0 * px), "r": rs, "label": "대시"},
		"focus": {"pos": Vector2(bx + 4.0 * px, by - 52.0 * px), "r": rs, "label": "저속"},
		"pause": {"pos": Vector2(view_rect.end.x - 14.0 * px, view_rect.position.y + 14.0 * px), "r": 11.0 * px, "label": ""},
	}
	var mir: bool = save.d.touch.get("mirror", false)
	inp.stick_right = mir
	if mir:   # 왼손잡이: 기본 자리를 좌우로 뒤집는다 (일시정지는 왼쪽 위의 체력 칸과 겹치므로 그대로)
		for id in ["burst", "dash", "focus"]: btn_base[id].pos.x = 2.0 * view_rect.get_center().x - btn_base[id].pos.x
	place_buttons()
	# 조이스틱을 쥐지 않았을 때 자리를 알려 주는 흐린 표시 (게임 좌표)
	overlay.stick_home = Vector2(52.0, C.H - 52.0) if below < r * 2.0 + 12.0 else (Vector2(view_rect.position.x + 52.0 * px, by) - view_rect.position) / px
	if mir: overlay.stick_home.x = C.W - overlay.stick_home.x
	inp.win_w = win.x
	queue_redraw()

## 화면 버튼의 실제 자리: 기본 자리(btn_base)에 설정의 단추 배치를 얹는다. 화면 밖으로는 나가지 않는다
func place_buttons() -> void:
	overlay.btn = {}
	for id in btn_base:
		var b: Dictionary = btn_base[id].duplicate()
		var o: Array = save.d.touch.get("btn", {}).get(id, [])
		if o.size() == 3:
			b.r *= clampf(float(o[2]), C.PAD_EDIT.min, C.PAD_EDIT.max)
			b.pos = btn_area.position + Vector2(float(o[0]), float(o[1])) * btn_area.size
			b.pos = Vector2(clampf(b.pos.x, btn_area.position.x + b.r, btn_area.end.x - b.r), clampf(b.pos.y, btn_area.position.y + b.r, btn_area.end.y - b.r))
		overlay.btn[id] = b

func _input(ev: InputEvent) -> void:
	var seen: bool = inp.touch_seen
	inp.handle(ev)
	if inp.touch_seen != seen: layout()

func _process(delta: float) -> void:
	inp.now += delta
	inp.buttons = overlay.btn if (buttons_on and inp.touch_seen) else {}
	if not btn_only.is_empty() and not inp.buttons.is_empty():
		var few := {}
		for id in btn_only: few[id] = overlay.btn[id]
		inp.buttons = few
	inp.stick_on = buttons_on and inp.touch_seen and save.d.touch.get("move", "stick") == "stick"
	acc += min(delta, 0.1)
	while acc >= C.STEP:
		acc -= C.STEP
		_step()
	screen.queue_redraw()
	under_layer.queue_redraw()
	var gk: float = C.GLOW_LEVELS[clampi(int(save.d.display.glow), 0, 2)]
	glow_layer.modulate = Color(gk, gk, gk)
	glow_layer.queue_redraw()
	var mk: float = clampf(float(save.d.display.get("mine", 1.0)), 0.2, 1.0)
	mine_layer.modulate = Color(1, 1, 1, mk)
	glow_mine.modulate = Color(gk * mk, gk * mk, gk * mk)
	mine_layer.queue_redraw()      # 그리면서 glow_mine 에 쌓으므로 이 차례여야 한다
	glow_mine.queue_redraw()
	post_layer.queue_redraw()
	overlay.queue_redraw()
	if tester: tester.process(delta)

func _step() -> void:
	# 이름을 입력하는 중에는 전역 단축키를 받지 않는다
	var typing: bool = scenes.size() > 0 and scenes[-1].get("editing") == true
	if typing: pass
	elif inp.hit("mute"): snd.toggle_mute()
	elif inp.hit("console"): open_console()
	if not typing and inp.key_hit(KEY_F11) or (inp.key_hit(KEY_ENTER) and inp.down.has(KEY_ALT)):
		save.d.display.fullscreen = not save.d.display.fullscreen
		save.flush()
		apply_display()
	buttons_on = false
	if scenes.size() > 0: scenes[-1].update(C.STEP)
	inp.end_step()

## 모아 둔 내 공격을 흐린 층에 그린다 (run/draw.gd _mine)
func draw_mine(c: CanvasItem) -> void:
	D.glow = ui.glow_mine
	D.mine_k = 0.5            # 그리는 동안만: '내 공격만 골라 그린다'는 표시 (진하기는 층의 modulate)
	for q in D.mine:
		D.off = q[0]
		c.draw_set_transform(q[0], 0.0, Vector2.ONE)
		q[1].call(c)
	D.off = Vector2.ZERO
	D.mine_k = 1.0
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	D.glow = ui.glow

func draw_game(c: CanvasItem) -> void:
	ui.c = c
	ui.hires.clear()
	ui.rich_on = bool(save.d.display.get("kw", true))
	ui.glow.clear()
	ui.glow_mine.clear()
	D.mine.clear()
	ui.under.clear()
	ui.post.clear()
	ui.gray = {}
	D.off = Vector2.ZERO
	# 화면을 다 덮는 장면(opaque := true)이 있으면 그 아래 장면은 그리지 않는다
	var first := 0
	for i in range(scenes.size() - 1, -1, -1):
		if scenes[i].get("opaque") == true:
			first = i
			break
	for i in range(first, scenes.size()):
		var s = scenes[i]
		ui.top = s == scenes[-1]
		s.draw(c)
	ui.top = true
	# 시간 정지 잿빛 화면 (장면이 ui.gray 를 채웠을 때만)
	gray_rect.visible = not ui.gray.is_empty()
	if gray_rect.visible:
		var gm := gray_rect.material as ShaderMaterial
		gm.set_shader_parameter("ctr", Vector2(ui.gray.x, ui.gray.y))
		gm.set_shader_parameter("rad", float(ui.gray.r))
		gm.set_shader_parameter("band", float(ui.gray.get("band", 14.0)))
	if save.d.display.fps: ui.text("%d" % Engine.get_frames_per_second(), 2, C.H - 12, {"size": "s", "color": Color("8a8aa0")})
	if dbg.god: ui.text("무적", 2, C.H - 24, {"size": "s", "color": Color("9affc8")})

## 글자 입력칸 (이름·콘솔). 글자를 직접 받으면 한글처럼 조합하는 입력(PC 입력기, 휴대폰 키보드)이
## 깨지므로 Godot 의 LineEdit 에 맡긴다. 입력하는 동안만 게임 화면의 그 자리에 게임 글꼴로 띄운다.
var field: LineEdit
var field_rect := Rect2()      # 게임 좌표
var field_done := false        # 엔터(휴대폰 키보드의 완료 포함)로 확정했다

func _make_field() -> void:
	field = LineEdit.new()
	field.visible = false
	field.flat = true
	field.context_menu_enabled = false
	field.caret_blink = true
	for st in ["normal", "focus", "read_only"]: field.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	field.add_theme_color_override("font_color", Color("9affc8"))
	field.add_theme_color_override("caret_color", Color.WHITE)
	field.add_theme_color_override("selection_color", Color(0.6, 0.4, 1.0, 0.5))
	field.text_submitted.connect(func(_t): field_done = true)
	add_child(field)

func _place_field() -> void:
	if field == null: return
	field.add_theme_font_override("font", ui.font)
	field.add_theme_font_size_override("font_size", int(round(12.0 * px)))
	field.position = view_rect.position + field_rect.position * px
	field.size = field_rect.size * px

## 입력칸을 연다. r 는 게임 좌표, align 은 HORIZONTAL_ALIGNMENT_*.
## keep: 엔터로 확정해도 편집을 끝내지 않는다 (콘솔처럼 이어서 입력하는 곳)
func field_open(text: String, max_len: int, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT, color := Color("9affc8"), keep := false) -> void:
	field_rect = r
	field_done = false
	field.keep_editing_on_text_submit = keep
	field.max_length = max_len
	field.text = text
	field.alignment = align
	field.add_theme_color_override("font_color", color)
	_place_field()
	field.visible = true
	field.grab_focus.call_deferred()
	field.edit.call_deferred()
	field.caret_column = text.length()

## 확정 뒤 다시 입력을 받는다 (편집이 끝났으면 다시 켠다. 휴대폰 키보드도 다시 뜬다)
func field_resume() -> void:
	if not field.visible: return
	if not field.has_focus(): field.grab_focus()
	if not field.is_editing(): field.edit()

func field_close() -> void:
	field.release_focus()
	field.visible = false
	field_done = false
	if mobile: DisplayServer.virtual_keyboard_hide()

## 콘솔(테스트용 명령 창)을 연다. 같이 하기 중에는 상대 화면이 멈추지 않도록 열지 않는다.
func open_console() -> void:
	if scenes.size() > 0 and scenes[-1].get_script() == Console: return
	if net.role != "": return
	push(Console.new(self))

## 게임이 끝날 때(창 닫기·끝내기 모두): 람다를 든 콘텐츠를 스크립트보다 먼저 치운다 (Content.release 설명 참고)
func _exit_tree() -> void:
	Content.release()

## 휴대폰에서 앱을 내리면(다른 앱으로 가거나 화면을 끄면) 게임을 멈춘다. 코옵 게스트는 멈출 수 없으므로 그대로
func _notification(what: int) -> void:
	if not OS.has_feature("mobile"): return
	if what != NOTIFICATION_APPLICATION_PAUSED and what != NOTIFICATION_APPLICATION_FOCUS_OUT: return
	if scenes.is_empty(): return
	var top = scenes[-1]
	if not top.has_method("can_restart") or top.g == null or top.g.ended != "" or top.host_paused: return
	if top.coop and top.g.mode != "host": return
	push(load("res://game/scenes/pause.gd").new(self, top))

func push(s) -> void:
	scenes.append(s)

func pop() -> void:
	scenes.pop_back()

func replace(s) -> void:
	scenes = [s]

## 창의 남는 곳: 어두운 바탕. PC 에서 양옆이 넓으면 조작 안내를 적는다.
func _draw() -> void:
	var win := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, win), backdrop.darkened(0.55))
	draw_rect(view_rect.grow(px), Color(0, 0, 0, 0.6))
	var side: float = view_rect.position.x
	if mobile or inp.touch_seen or side < 110.0 * px: return
	var k: int = max(1, int(round(px * 0.75)))
	var f: Font = ui.font
	var sz := 12 * k
	var x: float = side - 20.0 * k
	var y: float = view_rect.position.y + 40.0 * k
	var keys: Dictionary = save.d["keys"]
	var rows := [["이동", "up"], ["저속(집중)", "focus"], ["대시", "dash"], ["버스트", "burst"], ["일시정지", "pause"], ["음소거", "mute"]]
	draw_string(f, Vector2(x - 150 * k, y), "조작", HORIZONTAL_ALIGNMENT_RIGHT, 150 * k, sz, Color("ffd24a"))
	y += 22 * k
	for r in rows:
		var kn: String = "방향키 / WASD" if r[1] == "up" and keys.up == [KEY_UP, KEY_W] else Inp.key_name(int(keys[r[1]][0]))
		draw_string(f, Vector2(x - 150 * k, y), "%s  %s" % [r[0], kn], HORIZONTAL_ALIGNMENT_RIGHT, 150 * k, sz, Color("b8a8c8"))
		y += 18 * k
	draw_string(f, Vector2(view_rect.end.x + 20 * k, view_rect.position.y + 40.0 * k), "F11  전체 화면", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("6a5a7a"))
	draw_string(f, Vector2(view_rect.end.x + 20 * k, view_rect.end.y - 12 * k), "빌드 %d" % build, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("4a3a5a"))
