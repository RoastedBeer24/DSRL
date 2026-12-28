# 그림 불러오기. 이름 규칙만 맞추면 자동으로 묶인다 (assets/ 폴더 구조는 CLAUDE.md 참고).
extends RefCounted
const C = preload("res://game/core/cfg.gd")

var skin_fx := {}   # 스킨 id → 다시 칠한 이펙트 표 (content/skinfx.gd)
var skin_show := {} # 스킨 id → 미리 보기용 이펙트들
var fx := {}        # 이름 → { tex, frames: [Rect2], fps, n, pivot }
var bullets := {}   # "모양:색" → { tex, r 판정 반지름, rot 진행 방향으로 돌림, spin 초당 회전 }
var enemies := {}   # 이름 → { tex, white }
var chars := {}     # 모습 id → { sheet: { tex, meta }, portraits: { 표정: tex }, cutin: {…} 또는 {} }. 모습 id 는 캐릭터 id 또는 스킨 id (스킨은 base: 캐릭터 id 도 둔다)
var bosses := {}    # id → { sheet: { tex, white, meta }, portraits }
var icons := {}
const GLOW_PAD := 8   # 블룸 그림이 본 그림보다 사방으로 넓은 픽셀 수 (scripts/make-glow.py 의 PAD)

# 탄 모양별 성질. 모양을 추가하려면 scripts/make-sprites.py 에 그림을, 여기에 한 줄을 넣는다.
const BULLET_SHAPES := {
	"orb": {"r": 2.4}, "big": {"r": 5.2}, "rice": {"r": 1.8, "rot": true},
	"ofuda": {"r": 2.4, "rot": true}, "flame": {"r": 2.6, "rot": true},
	"star": {"r": 3.0, "spin": 5.0}, "paw": {"r": 3.2}, "potion": {"r": 3.6, "spin": 7.0},
	"missile": {"r": 2.6, "rot": true}, "bolt": {"r": 1.6, "rot": true},
	"void": {"r": 4.0}, "voidbig": {"r": 8.0}, "shard": {"r": 2.0, "rot": true},
	"bubble": {"r": 4.0}, "bubblebig": {"r": 7.5}, "note": {"r": 3.0}, "gear": {"r": 4.2, "spin": 6.0},
	"soul": {"r": 2.6, "rot": true}, "scarab": {"r": 3.4, "rot": true}, "grain": {"r": 1.8},
	"coin": {"r": 3.4, "spin": 6.0}, "crystal": {"r": 3.2, "spin": 2.0}, "glyph": {"r": 3.0},
	"petal": {"r": 2.2, "rot": true}, "leaf": {"r": 2.2, "rot": true}, "spore": {"r": 3.0, "spin": 1.5},
	"mirror": {"r": 2.0, "rot": true}, "dew": {"r": 2.2}, "spider": {"r": 2.8, "rot": true}, "pin": {"r": 1.6, "rot": true}, "cocoon": {"r": 4.4},
	"packet": {"r": 2.8}, "cursor": {"r": 2.4, "rot": true},
	"tracer": {"r": 1.8, "rot": true}, "puff": {"r": 3.0}, "bomb": {"r": 3.0, "rot": true},
	"ink": {"r": 2.6, "rot": true}, "weight": {"r": 5.0}, "seal": {"r": 3.2, "spin": 2.0}, "link": {"r": 2.2, "rot": true},
	"cannon": {"r": 3.6}, "chain": {"r": 2.2, "rot": true}, "anchor": {"r": 5.5, "rot": true}, "skull": {"r": 3.2},
	"feather": {"r": 2.2, "rot": true}, "quill": {"r": 2.4, "rot": true}, "eye": {"r": 3.4}, "slab": {"r": 3.0, "spin": 3.0},
	"arrow": {"r": 1.8, "rot": true},
	"print": {"r": 3.0, "rot": true}, "knot": {"r": 2.6, "spin": 2.5}, "tal": {"r": 3.8},
	"drop": {"r": 2.2, "rot": true}, "heart": {"r": 3.0}, "cbar": {"r": 3.2},
	"yin": {"r": 2.6}, "yang": {"r": 2.6}, "taiji": {"r": 5.4, "spin": 3.0},
	"abca": {"r": 2.6}, "abcb": {"r": 2.6}, "abcc": {"r": 2.6}, "abcd": {"r": 2.6}, "abce": {"r": 2.6}, "abcf": {"r": 2.6}, "abcg": {"r": 2.6}, "abch": {"r": 2.6}, "abci": {"r": 2.6}, "abcj": {"r": 2.6}, "abck": {"r": 2.6}, "abcl": {"r": 2.6}, "abcm": {"r": 2.6}, "abcn": {"r": 2.6}, "abco": {"r": 2.6}, "abcp": {"r": 2.6}, "abcq": {"r": 2.6}, "abcr": {"r": 2.6}, "abcs": {"r": 2.6}, "abct": {"r": 2.6}, "abcu": {"r": 2.6}, "abcv": {"r": 2.6}, "abcw": {"r": 2.6}, "abcx": {"r": 2.6}, "abcy": {"r": 2.6}, "abcz": {"r": 2.6},
	"cell": {"r": 6.0}, "honey": {"r": 2.4, "rot": true}, "sting": {"r": 1.6, "rot": true}, "pool": {"r": 9.0},
	"gem": {"r": 3.0, "spin": 2.0}, "flake": {"r": 1.8, "rot": true},
	"wkpin": {"r": 1.6, "rot": true}, "ume": {"r": 3.2, "spin": 1.6}, "umep": {"r": 2.0, "rot": true}, "tsubaki": {"r": 5.2, "spin": 0.8},
	"branch": {"r": 1.8, "rot": true}, "kitsune": {"r": 2.6, "rot": true}, "wkfuda": {"r": 2.4, "rot": true}, "suzu": {"r": 3.2},
	"iron": {"r": 2.4, "rot": true}, "bcoin": {"r": 3.4, "spin": 5.0},
	"kspike": {"r": 2.2, "rot": true}, "kpetal": {"r": 2.4, "rot": true}, "krose": {"r": 4.6, "spin": 1.6},
	"medal": {"r": 3.4}, "rivet": {"r": 2.6}, "iceblade": {"r": 2.6, "rot": true}, "serp": {"r": 3.6, "rot": true}, "serphead": {"r": 4.5, "rot": true},
	"nawa": {"r": 3.0, "spin": 2.0}, "fur": {"r": 1.9, "rot": true},
	"pspetal": {"r": 2.1, "rot": true}, "psblade": {"r": 1.8, "rot": true}, "psthorn": {"r": 2.0, "rot": true}, "psgold": {"r": 3.0, "spin": 2.0}, "psdew": {"r": 2.2, "rot": true},
}

## 폴더의 파일 이름들. 내보낸 빌드에서는 원본 대신 .import / .remap 만 남으므로 그것까지 풀어서 돌려준다.
static func list(dir: String) -> Array:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null: return []
	for f in d.get_files():
		out[f.trim_suffix(".import").trim_suffix(".remap")] = true
	var a := out.keys()
	a.sort()
	return a

static func json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func whiten(t: Texture2D) -> Texture2D:
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var a := im.get_pixel(x, y).a
			if a > 0.0: im.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(im)

func load_all() -> void:
	for f in list("res://assets/fx"):
		if not f.ends_with(".json"): continue
		var id: String = f.trim_suffix(".json")
		var j: Dictionary = json("res://assets/fx/" + f)
		var frames: Array = []
		var px: Dictionary = j.meta.pixelfx
		var pvs: Array = []   # 프레임마다의 중심. 여백을 잘라 담은 시트(scripts/trim-fx.py)라 프레임마다 다르다
		for fr in j.frames:
			frames.append(Rect2(fr.frame.x, fr.frame.y, fr.frame.w, fr.frame.h))
			pvs.append(Vector2(px.pivot[0] - fr.spriteSourceSize.x, px.pivot[1] - fr.spriteSourceSize.y))
		fx[id] = {"tex": load("res://assets/fx/%s.png" % id), "frames": frames, "fps": float(px.fps), "n": frames.size(), "pivot": Vector2(px.pivot[0], px.pivot[1]), "pv": pvs, "loop": px.loop,
			"d": float(px.get("density", 1))}   # d: 밀도. 2 면 화면 크기의 두 배로 구운 그림이라 절반으로 줄여 그린다 (draw.gd)
		var dn: float = fx[id].d
		# 빛 번짐(블룸) 그림: 프레임마다 사방으로 GLOW_PAD 넓힌 칸이 가로 한 줄로 있다 (scripts/make-glow.py)
		if ResourceLoader.exists("res://assets/fx/glow/%s.png" % id):
			# 가로가 C.TEX_MAX 를 넘으면 다음 줄로 접는다 (줄 높이는 가장 큰 칸)
			var gf: Array = []
			var gx := 0.0
			var gy := 0.0
			var rh := 0.0
			for r in frames: rh = maxf(rh, r.size.y / dn + 2 * GLOW_PAD)
			for r in frames:
				var w: float = r.size.x / dn + 2 * GLOW_PAD
				if gx + w > C.TEX_MAX:
					gx = 0.0
					gy += rh
				gf.append(Rect2(gx, gy, w, r.size.y / dn + 2 * GLOW_PAD))
				gx += w
			fx[id].glow = load("res://assets/fx/glow/%s.png" % id)
			fx[id].gframes = gf
	for f in list("res://assets/bullets"):
		if not f.ends_with(".png"): continue
		var parts: PackedStringArray = f.trim_suffix(".png").split("-")
		var sh: Dictionary = BULLET_SHAPES.get(parts[0], {})
		bullets["%s:%s" % [parts[0], parts[1]]] = {"tex": load("res://assets/bullets/" + f), "r": float(sh.get("r", 2.4)), "rot": sh.get("rot", false), "spin": float(sh.get("spin", 0.0)),
			"glow": load("res://assets/bullets/glow/" + f) if ResourceLoader.exists("res://assets/bullets/glow/" + f) else null}
	for f in list("res://assets/enemies"):
		if not f.ends_with(".png"): continue
		var t: Texture2D = load("res://assets/enemies/" + f)
		enemies[f.trim_suffix(".png")] = {"tex": t, "white": whiten(t)}
	for f in list("res://assets/ui"):
		if f.ends_with(".png"): icons[f.trim_suffix(".png")] = load("res://assets/ui/" + f)

## 캐릭터 그림. prefix 는 assets/characters/ 안의 파일 이름 앞부분.
## alias: 없는 표정을 있는 표정으로 대신하기 ({"smile": "smirk"} 등, 캐릭터 스크립트의 face_alias)
func load_char(id: String, prefix: String, alias: Dictionary = {}) -> void:
	var por := {}
	for f in list("res://assets/characters"):
		if not f.begins_with(prefix + "-portrait") or not f.ends_with(".png"): continue
		var face: String = f.trim_suffix(".png").trim_prefix(prefix + "-portrait").trim_prefix("-")
		por[face if face != "" else "base"] = load("res://assets/characters/" + f)
	# 보스였던 캐릭터: 초상화는 보스 것을 그대로 쓴다 (assets/bosses/<prefix>-portrait-<표정>.png)
	if por.is_empty():
		for f in list("res://assets/bosses"):
			if f.begins_with(prefix + "-portrait-") and f.ends_with(".png"):
				por[f.trim_suffix(".png").trim_prefix(prefix + "-portrait-")] = load("res://assets/bosses/" + f)
	for k in alias:
		if not por.has(k) and por.has(alias[k]): por[k] = por[alias[k]]
	if not ResourceLoader.exists("res://assets/characters/%s-sheet.png" % prefix):
		# 그림이 아직 없는 캐릭터: 임시 실루엣 (개발 중에만 보인다)
		var t := _blank(32, 48, Color(0.8, 0.8, 0.9))
		chars[id] = {"sheet": {"tex": t, "meta": {"animations": {"idle": {"frames": [0], "fps": 1, "loop": true}, "leftIn": {"frames": [0], "fps": 1, "loop": true}, "left": {"frames": [0], "fps": 1, "loop": true}, "rightIn": {"frames": [0], "fps": 1, "loop": true}, "right": {"frames": [0], "fps": 1, "loop": true}}}}, "portraits": por,
			"cutin": load_cutin("res://assets/characters/" + prefix)}
		if not por.has("base"): por["base"] = _blank(256, 256, Color(0.5, 0.45, 0.6))
		return
	if not por.has("base"): por["base"] = _blank(256, 256, Color(0.5, 0.45, 0.6))
	chars[id] = {"sheet": {"tex": load("res://assets/characters/%s-sheet.png" % prefix), "meta": json("res://assets/characters/%s-sheet.json" % prefix)}, "portraits": por,
		"cutin": load_cutin("res://assets/characters/" + prefix)}

## 스킨 그림 (캐릭터 id base 를 load_char 로 먼저 불러 둔 뒤 부른다). dir 폴더의 <prefix>-sheet.png/.json, -portrait-<표정>.png, -cutin.png 를 쓴다.
## 그림이 없는 것은 기본 모습을 그대로 쓴다: 시트가 없으면 기본 시트, 초상화가 하나도 없으면 기본 초상화, 컷인이 없으면 기본 컷인(있으면).
## 일부 표정만 있으면 alias(캐릭터의 face_alias)로 잇고, 그래도 없는 표정은 그 스킨의 base 로 (옷이 바뀌어 보이지 않게)
func load_skin(id: String, base: String, dir: String, prefix: String, alias: Dictionary = {}) -> void:
	var b: Dictionary = chars[base]
	var por := {}
	for f in list(dir):
		if not f.begins_with(prefix + "-portrait") or not f.ends_with(".png"): continue
		var face: String = f.trim_suffix(".png").trim_prefix(prefix + "-portrait").trim_prefix("-")
		por[face if face != "" else "base"] = load(dir + "/" + f)
	if por.is_empty(): por = b.portraits
	else:
		for k in alias:
			if not por.has(k) and por.has(alias[k]): por[k] = por[alias[k]]
		if not por.has("base"): por["base"] = por.values()[0]
		for k in b.portraits:
			if not por.has(k): por[k] = por.base
	var sheet: Dictionary = b.sheet
	if ResourceLoader.exists("%s/%s-sheet.png" % [dir, prefix]) and FileAccess.file_exists("%s/%s-sheet.json" % [dir, prefix]):
		var meta = json("%s/%s-sheet.json" % [dir, prefix])
		if meta is Dictionary and meta.has("animations"): sheet = {"tex": load("%s/%s-sheet.png" % [dir, prefix]), "meta": meta}
	var cut: Dictionary = load_cutin(dir + "/" + prefix)
	if cut.is_empty(): cut = b.get("cutin", {})
	chars[id] = {"sheet": sheet, "portraits": por, "cutin": cut, "base": base}

## 버스트 컷인 그림: <path>-cutin.png (+ 선택 -cutin.json {density, frameWidth, frameHeight, fps, frames, eye, cols}).
## 이야기가 있는 그림(시작과 끝 자세가 다르다)은 seq [[칸, 초], …] 로 한 번만 재생하고, 끝나면 마지막 hold 칸(기본 1)을 되풀이한다.
## 그 밖의 연출 값(close·hit·u·name·fade)은 scenes/cutin.gd 위쪽 설명을 본다.
## frames 가 있으면 가로로 이어 붙인 칸들(반복 재생, cols 가 있으면 그 칸마다 줄을 바꾼다), 없으면 한 장.
## eye: 그림 안 눈 사이 위치(그림 픽셀). 없으면 가운데·위에서 1/3. 그림이 없으면 {}
func load_cutin(path: String) -> Dictionary:
	if not ResourceLoader.exists(path + "-cutin.png"): return {}
	var tex: Texture2D = load(path + "-cutin.png")
	var m := {}
	if FileAccess.file_exists(path + "-cutin.json"):
		var j = json(path + "-cutin.json")
		if j is Dictionary: m = j
	var n: int = maxi(1, int(m.get("frames", 1)))
	var cols: int = int(m.get("cols", 0))
	var fw: float = float(m.get("frameWidth", tex.get_width() / (cols if cols > 0 else n)))
	var fh: float = float(m.get("frameHeight", tex.get_height()))
	var eye: Array = m.get("eye", [fw / 2.0, fh / 3.0])
	var nm: Array = m.get("name", [-62.0, 0.22])
	return {"seq": m.get("seq", []), "hold": maxi(1, int(m.get("hold", 1))), "close": str(m.get("close", "")), "hit": float(m.get("hit", 0.0)),
		"u": float(m.get("u", 52.0)), "name": Vector2(float(nm[0]), float(nm[1])), "fade": float(m.get("fade", 0.0)), "tex": tex, "n": n, "cols": cols, "fw": fw, "fh": fh, "fps": float(m.get("fps", 12)), "density": float(m.get("density", 2)),
		"eye": Vector2(float(eye[0]), float(eye[1]))}

## 컷인 시작부터 t 초일 때의 칸 번호
static func cutin_frame(cut: Dictionary, t: float) -> int:
	if int(cut.n) <= 1: return 0
	var seq: Array = cut.seq
	if seq.is_empty(): return int(t * float(cut.fps))
	for s in seq:
		if t < float(s[1]): return int(s[0])
		t -= float(s[1])
	var h: int = mini(int(cut.hold), seq.size())
	return int(seq[seq.size() - h + int(t * float(cut.fps)) % h][0])

## 컷인 i 번째 칸 (그림 픽셀)
static func cutin_src(cut: Dictionary, i: int) -> Rect2:
	i = posmod(i, int(cut.n))
	var cols: int = int(cut.cols)
	if cols <= 0: return Rect2(i * cut.fw, 0, cut.fw, cut.fh)
	return Rect2((i % cols) * cut.fw, (i / cols) * cut.fh, cut.fw, cut.fh)

func load_boss(id: String) -> void:
	var por := {}
	for f in list("res://assets/bosses"):
		if f.begins_with(id + "-portrait-") and f.ends_with(".png"):
			por[f.trim_suffix(".png").trim_prefix(id + "-portrait-")] = load("res://assets/bosses/" + f)
	if not por.has("base"): por["base"] = _blank(256, 256, Color(0.45, 0.4, 0.55))
	if not ResourceLoader.exists("res://assets/bosses/%s-sheet.png" % id):
		# 그림이 아직 없는 보스: 임시 원 (개발 중에만 보인다)
		var tb := _blank(56, 56, Color(0.9, 0.7, 0.9), true)
		bosses[id] = {"sheet": {"tex": tb, "white": whiten(tb), "meta": {"frame": [56, 56], "animations": {"idle": {"frames": [0], "fps": 1}, "attack": {"frames": [0], "fps": 1}}}}, "portraits": por}
		return
	var t: Texture2D = load("res://assets/bosses/%s-sheet.png" % id)
	bosses[id] = {"sheet": {"tex": t, "white": whiten(t), "meta": json("res://assets/bosses/%s-sheet.json" % id)}, "portraits": por}

## 시트의 밀도. 2 면 그림이 화면 자리의 두 배 해상도로 그려져 있다 (게임 화면이 2배 밀도로 그려지므로 세부까지 보인다)
static func density(sheet: Dictionary) -> float:
	return float(sheet.meta.get("density", 1))

## 캐릭터 시트 한 칸의 크기 (그림 픽셀). 기울임·버스트 모션이 32×48 밖으로 나갈 여유를 두려고 칸이 더 클 수 있다
static func char_frame(sheet: Dictionary) -> Vector2:
	var d := density(sheet)
	return Vector2(sheet.meta.get("frameWidth", C.SPRITE_W * d), sheet.meta.get("frameHeight", C.SPRITE_H * d))

## 캐릭터 시트의 fr 번째 칸
static func char_src(sheet: Dictionary, fr: int) -> Rect2:
	var f := char_frame(sheet)
	return Rect2(fr * f.x, 0, f.x, f.y)

## (x, y)를 가운데로 캐릭터 그림을 그릴 자리 (게임 좌표). 몸은 늘 32×48 이고 칸이 크면 둘레가 넓어진다
static func char_dst(sheet: Dictionary, x: float, y: float) -> Rect2:
	var s := char_frame(sheet) / density(sheet)
	return Rect2(roundf(x - s.x / 2.0), roundf(y - s.y / 2.0), s.x, s.y)

## 보스 시트 한 칸이 화면에서 차지하는 크기 (게임 좌표)
static func boss_size(sheet: Dictionary) -> Vector2:
	return Vector2(sheet.meta.frame[0], sheet.meta.frame[1]) / density(sheet)

## 보스 시트의 fr 번째 칸 (시트 픽셀). 칸이 많아 가로가 C.TEX_MAX 를 넘는 시트는 meta.cols 칸마다 줄을 바꿔 둔다
static func boss_src(sheet: Dictionary, fr: int) -> Rect2:
	var fw: float = sheet.meta.frame[0]
	var fh: float = sheet.meta.frame[1]
	var cols: int = int(sheet.meta.get("cols", 0))
	if cols <= 0: return Rect2(fr * fw, 0, fw, fh)
	return Rect2((fr % cols) * fw, (fr / cols) * fh, fw, fh)

## 대기 첫 프레임에서 그림이 실제로 있는 범위 (시트 픽셀, 프레임 왼쪽 위 기준). 프레임은 공격 이펙트를 담느라 여백이 크므로
## 도감처럼 보스를 칸에 맞춰 키울 때는 이것을 쓴다. 처음 부를 때 한 번 재고 시트에 둔다
static func boss_body(sheet: Dictionary) -> Rect2:
	if sheet.has("body"): return sheet.body
	var s := boss_src(sheet, sheet.meta.animations.idle.frames[0])
	var r := Rect2(Vector2.ZERO, s.size)
	var im: Image = sheet.tex.get_image()
	if im:
		if im.is_compressed(): im.decompress()
		var u := im.get_region(Rect2i(s)).get_used_rect()
		if u.size.x > 0: r = Rect2(u)
	sheet.body = r
	return r

## 임시 그림 (에셋이 아직 없을 때)
static func _blank(w: int, h: int, col: Color, round_ := false) -> Texture2D:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w * 2.0 - 1.0
			var v := (y + 0.5) / h * 2.0 - 1.0
			if (u * u + v * v < 0.8) if round_ else (abs(u) < 0.6 and v > -0.8): im.set_pixel(x, y, col)
	return ImageTexture.create_from_image(im)
