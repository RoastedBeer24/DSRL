# 그리기 도구: 글자, 패널, 초상화. 게임 화면(270×480) 위에 즉시 그리는 방식이다.
# c 는 지금 그리고 있는 CanvasItem. 초상화처럼 원본 해상도로 보여야 하는 그림은 hires 에 쌓아 두면 main 이 화면 해상도로 그린다.
extends RefCounted

var c: CanvasItem
var font: Font            # Galmuri11 (12px, 24px)
var font_s: Font          # Galmuri9 (10px)
var hires: Array = []     # [tex, Rect2(게임 좌표), Color, flip, 자르는 칸(Rect2, 비면 안 자름), 그림의 쓸 부분(Rect2 원본 픽셀, 비면 전부)]
var clip := Rect2()       # 이 칸이 있으면 hires 초상화를 그 안만 그린다 (스크롤 목록에서 칸 밖으로 걸친 초상화)
var inp
var glow: Array = []      # 빛 번짐 층에 그릴 것 (run/draw.gd 참고)
var glow_mine: Array = [] # 흐리게 그리는 내 공격의 빛 번짐 (run/draw.gd mine)
var under: Array = []     # 맨 아래 층에 그릴 것: Callable(c)
var post: Array = []      # 잿빛 화면(main.gd gray) 위에 그릴 것: Callable(c). 시간 정지 중 색이 남는 것들
var gray := {}            # 이번 그림에서 화면을 잿빛으로: {x, y, r(물결 반지름), band}. 비면 끈다
var top := true          # 지금 그리는 장면이 맨 위인지 (main 이 장면마다 정한다)
# 9칸 분할 틀 그림: assets/ui/frames.json 의 { 이름: { "file": "frame-panel.png", "margin": [왼, 위, 오른, 아래], "stretch": 늘림 여부 } }.
# 있으면 panel·button 이 그 그림으로 그리고, 없으면 코드로 그린 사각형을 쓴다.
var frames := {}
# 설명 강조 (o.rich): 낱말 표 [[낱말, 색, 뒤 글자까지 이어 칠하기]] 는 콘텐츠(game/content/keywords.gd)가 main 을 거쳐 넘긴다.
# rich_on 은 설정 > 화면 '설명 강조'. 수치는 숫자(부호·%까지)만 NUM 색 (단위 글자는 칠하지 않는다), '→' 뒤의 다음 단계 수치는 UP 색
var kw: Array = []
var rich_on := true
const NUM := Color("8fe4ff")
const UP := Color("9affa0")
var _num_re: RegEx

func load_fonts() -> void:
	font = load("res://assets/ui/fonts/Galmuri11.ttf")
	font_s = load("res://assets/ui/fonts/Galmuri9.ttf")
	for f in [font, font_s]:
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func load_frames() -> void:
	var path := "res://assets/ui/frames.json"
	if not FileAccess.file_exists(path): return
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not j is Dictionary: return
	for k in j:
		var f: Dictionary = j[k]
		var file := "res://assets/ui/" + String(f.file)
		if not ResourceLoader.exists(file): continue
		var sb := StyleBoxTexture.new()
		sb.texture = load(file)
		var m: Array = f.get("margin", [4, 4, 4, 4])
		sb.texture_margin_left = m[0]; sb.texture_margin_top = m[1]; sb.texture_margin_right = m[2]; sb.texture_margin_bottom = m[3]
		# stretch: 가운데를 늘린다(위아래로 색이 바뀌는 그림). 아니면 반복해 채운다
		var mode := StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH if f.get("stretch", false) else StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		sb.axis_stretch_horizontal = mode
		sb.axis_stretch_vertical = mode
		frames[k] = sb

## 9칸 분할 틀을 그린다. 그 이름의 그림이 없으면 false.
func nine(name: String, r: Rect2, mod := Color.WHITE) -> bool:
	if not frames.has(name): return false
	var sb: StyleBoxTexture = frames[name]
	sb.modulate_color = mod
	c.draw_style_box(sb, Rect2(r.position.round(), r.size.round()))
	return true

func _f(size: String) -> Array:
	match size:
		"s": return [font_s, 10]
		"l": return [font, 24]
	return [font, 12]

## 글자. o: size "s"/"m"/"l", align "left"/"center"/"right", color, alpha, outline(false 면 외곽선 없음), lh 줄 간격
func text(s: String, x: float, y: float, o := {}) -> void:
	var fs := _f(o.get("size", "m"))
	var f: Font = fs[0]
	var sz: int = fs[1]
	var col: Color = o.get("color", Color.WHITE)
	col.a *= float(o.get("alpha", 1.0))
	var lh: float = o.get("lh", sz + 3)
	var al: String = o.get("align", "left")
	var yy := y
	for line in s.split("\n"):
		var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var xx := x
		if al == "center": xx = x - w / 2.0
		elif al == "right": xx = x - w
		var p := Vector2(roundf(xx), roundf(yy) + f.get_ascent(sz))
		if o.get("outline", true):
			c.draw_string_outline(f, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 2 if sz >= 24 else 1, Color(0.04, 0.02, 0.07, col.a))
		if o.get("rich", false) and rich_on: _rich_line(f, sz, p, line, col)
		else: c.draw_string(f, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		yy += lh

## 한 줄을 조각으로 나눠 그린다: 낱말 표에 있는 말은 그 색 + 밑줄, 수치는 NUM 색('→' 뒤는 UP), 나머지는 col
func _rich_line(f: Font, sz: int, p: Vector2, line: String, col: Color) -> void:
	var n := line.length()
	var cols: Array = []      # 글자마다 색
	var kind: Array = []      # 0 보통, 1 낱말(밑줄), 2 수치
	for i in n:
		cols.append(col)
		kind.append(0)
	# 낱말 (긴 것부터, 이미 칠한 자리는 건너뜀)
	for w in kw:
		var word: String = w[0]
		var at := line.find(word)
		while at >= 0:
			var e := at + word.length()
			if w[2]:
				while e < n and _hangul(line.unicode_at(e)): e += 1
			var free := true
			for i in range(at, e):
				if kind[i] != 0: free = false
			if free:
				for i in range(at, e):
					cols[i] = Color(w[1], col.a)
					kind[i] = 1
			at = line.find(word, at + word.length())
	# 수치: 숫자(+소수) 와 붙은 단위·부호
	if _num_re == null:
		_num_re = RegEx.new()
		_num_re.compile("[+\\-]?\\d+(\\.\\d+)?%?")
	for m in _num_re.search_all(line):
		var up: bool = m.get_start() > 0 and line[m.get_start() - 1] == "→"
		for i in range(m.get_start() - (1 if up else 0), m.get_end()):
			if kind[i] == 0:
				cols[i] = Color(UP if up else NUM, col.a)
				kind[i] = 2
	# 같은 색끼리 묶어 그린다
	var x := p.x
	var i := 0
	while i < n:
		var j := i + 1
		while j < n and kind[j] == kind[i] and cols[j] == cols[i]: j += 1
		var seg := line.substr(i, j - i)
		var cc: Color = cols[i]
		c.draw_string(f, Vector2(x, p.y), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, cc)
		var sw := f.get_string_size(seg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		if kind[i] == 1: c.draw_rect(Rect2(x, p.y + 1.0, sw, 1.0), Color(cc, cc.a * 0.75))
		x += sw
		i = j

static func _hangul(u: int) -> bool:
	return u >= 0xAC00 and u <= 0xD7A3

func width(s: String, size := "m") -> float:
	var fs := _f(size)
	return fs[0].get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs[1]).x

## 너비 w 안에 들어가는 가장 큰 글자 크기 (sizes 순서대로 본다. 다 넘치면 마지막 크기)
func fit(s: String, w: float, sizes := ["l", "m", "s"]) -> String:
	for sz in sizes:
		if width(s, sz) <= w: return sz
	return sizes[-1]

## 너비 w 에 맞춰 줄바꿈한 문자열. 띄어쓰기에서 먼저 끊고, 한 단어가 너무 길면 글자에서 끊는다.
func wrap(s: String, w: float, size := "m") -> String:
	var out: Array = []
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t: String = word if line == "" else line + " " + word
			if width(t, size) <= w:
				line = t
				continue
			if line != "": out.append(line)
			line = ""
			for ch in word:
				if width(line + ch, size) > w:
					out.append(line)
					line = ""
				line += ch
		out.append(line)
	return "\n".join(out)

func rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)

func panel(x: float, y: float, w: float, h: float, border := Color("5a4a7a"), fill := Color(0.06, 0.04, 0.1, 0.92)) -> void:
	# 틀 그림이 있으면 그것으로. 금색(고른 것) 테두리는 밝은 틀. 너무 작은 상자는 코드로 그린다
	if w >= 18.0 and h >= 18.0 and nine("panel-sel" if border == Color("ffd24a") else "panel", Rect2(x, y, w, h), Color(1, 1, 1, fill.a)): return
	c.draw_rect(Rect2(x, y, w, h), fill)
	c.draw_rect(Rect2(x + 0.5, y + 0.5, w - 1, h - 1), border, false, 1.0)

## 화면 전체를 어둡게. 아래 장면의 초상화는 게임 화면 안에 그려져 있으므로 함께 어두워진다.
func dim(a: float) -> void:
	c.draw_rect(Rect2(0, 0, 270, 480), Color(0.03, 0.02, 0.06, a))

## 초상화. 틀은 게임 화면에 그린다. 그림은 맨 위 장면이면 화면 해상도로 따로(선명하게) 그리고,
## 아래 깔린 장면이면 게임 화면 안에 그린다: 위에 쌓인 메뉴·정보창 밑으로 들어가야 하기 때문이다.
func portrait(tex: Texture2D, x: float, y: float, size := 128.0, mod := Color.WHITE, border := Color("5a4a7a"), flip := false) -> void:
	# 틀 그림이 있으면 그림 둘레로 3픽셀 크게 그린다 (안쪽은 초상화가 덮는다)
	if not nine("panel", Rect2(x - 3, y - 3, size + 6, size + 6), Color(1, 1, 1, mod.a)):
		c.draw_rect(Rect2(x - 1, y - 1, size + 2, size + 2), Color(0.06, 0.04, 0.1, mod.a))
		c.draw_rect(Rect2(x - 0.5, y - 0.5, size + 1, size + 1), Color(border.r, border.g, border.b, mod.a), false, 1.0)
	if tex == null: return
	if top: hires.append([tex, Rect2(x, y, size, size), mod, flip, clip])
	else: c.draw_texture_rect(fit_tex(tex, Vector2(size, size) * 2.0), Rect2(x, y, size, size), false, mod)   # 게임 화면은 2배 밀도

## 초상화의 얼굴 부분(src, 원본 픽셀)만 작은 칸에 그린다 (캐릭터 고르는 아이콘 줄 등). clip 이 있으면 그 안만
func face(tex: Texture2D, r: Rect2, src: Rect2, mod := Color.WHITE) -> void:
	if tex == null: return
	if top: hires.append([tex, r, mod, false, clip, src])
	else:
		var k: Vector2 = Vector2(tex.get_size()) / src.size
		var t2: Texture2D = fit_tex(tex, r.size * 2.0 * k)
		var f: Vector2 = Vector2(t2.get_size()) / Vector2(tex.get_size())
		var vis: Rect2 = r.intersection(clip) if clip.has_area() else r
		if not vis.has_area(): return
		var s2 := Rect2((src.position + (vis.position - r.position) / r.size * src.size) * f, vis.size / r.size * src.size * f)
		c.draw_texture_rect_region(t2, vis, s2, mod)

var _small := {}   # [그림, 폭, 높이] → 미리 부드럽게 줄인 그림

## 원본보다 작게 찍히는 그림(상점·도감 카드의 초상화 등)은 최근접으로 줄이면 픽셀이 빠져 깨져 보인다.
## 찍힐 실제 픽셀 크기 px_size 로 한 번 부드럽게 줄인 그림을 만들어 두고 돌려준다. 거의 같은 크기 이상이면 원본
func fit_tex(t: Texture2D, px_size: Vector2) -> Texture2D:
	var w := int(round(px_size.x))
	var h := int(round(px_size.y))
	if w <= 0 or h <= 0 or w >= t.get_width() * 0.95: return t
	var key := [t.get_rid(), w, h]
	if not _small.has(key):
		if _small.size() > 64: _small.clear()
		var im: Image = t.get_image()
		if im == null: return t
		if im.is_compressed(): im.decompress()
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		_small[key] = ImageTexture.create_from_image(im)
	return _small[key]

func tex(t: Texture2D, x: float, y: float, mod := Color.WHITE) -> void:
	c.draw_texture(t, Vector2(roundf(x), roundf(y)), mod)

func tex_c(t: Texture2D, x: float, y: float, mod := Color.WHITE) -> void:
	c.draw_texture(t, Vector2(roundf(x - t.get_width() / 2.0), roundf(y - t.get_height() / 2.0)), mod)

## 메뉴 한 줄(버튼). 선택돼 있으면 밝게. 눌렸는지 돌려준다. o: size, color, icon(가운데 그림)
func button(r: Rect2, label: String, sel: bool, o := {}) -> bool:
	var fr: String = ("button-s" if r.size.y < 20.0 or r.size.x < 80.0 else "button") + ("-sel" if sel else "")
	if not nine(fr, r): panel(r.position.x, r.position.y, r.size.x, r.size.y, Color("ffd24a") if sel else Color("5a4a7a"), Color(0.14, 0.09, 0.2, 0.95) if sel else Color(0.06, 0.04, 0.1, 0.9))
	if o.has("icon"):
		# 아이콘만 있는 버튼 (설정 탭 등). 고르지 않은 것은 조금 어둡게
		tex_c(o.icon, r.position.x + r.size.x / 2.0, r.position.y + r.size.y / 2.0, Color.WHITE if sel else Color(0.7, 0.66, 0.78))
	var sz: String = o.get("size", "m")
	var th := 12 if sz == "m" else 10
	text(label, r.position.x + r.size.x / 2.0, r.position.y + (r.size.y - th) / 2.0 - 1, {"align": "center", "size": sz, "color": o.get("color", Color("ffe9a0") if sel else Color.WHITE)})
	return inp.tapped(r)
