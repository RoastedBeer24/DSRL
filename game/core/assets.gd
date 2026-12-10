# 그림 불러오기. 이름 규칙만 맞추면 자동으로 묶인다 (assets/ 폴더 구조는 CLAUDE.md 참고).
extends RefCounted

var fx := {}        # 이름 → { tex, frames: [Rect2], fps, n, pivot }
var bullets := {}   # "모양:색" → { tex, r 판정 반지름, rot 진행 방향으로 돌림, spin 초당 회전 }
var enemies := {}   # 이름 → { tex, white }
var chars := {}     # id → { sheet: { tex, meta }, portraits: { 표정: tex } }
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
		for fr in j.frames:
			frames.append(Rect2(fr.frame.x, fr.frame.y, fr.frame.w, fr.frame.h))
		var px: Dictionary = j.meta.pixelfx
		fx[id] = {"tex": load("res://assets/fx/%s.png" % id), "frames": frames, "fps": float(px.fps), "n": frames.size(), "pivot": Vector2(px.pivot[0], px.pivot[1]), "loop": px.loop}
		# 빛 번짐(블룸) 그림: 프레임마다 사방으로 GLOW_PAD 넓힌 칸이 가로 한 줄로 있다 (scripts/make-glow.py)
		if ResourceLoader.exists("res://assets/fx/glow/%s.png" % id):
			var gf: Array = []
			var gx := 0.0
			for r in frames:
				gf.append(Rect2(gx, 0, r.size.x + 2 * GLOW_PAD, r.size.y + 2 * GLOW_PAD))
				gx += r.size.x + 2 * GLOW_PAD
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
func load_char(id: String, prefix: String) -> void:
	var por := {}
	for f in list("res://assets/characters"):
		if not f.begins_with(prefix + "-portrait") or not f.ends_with(".png"): continue
		var face: String = f.trim_suffix(".png").trim_prefix(prefix + "-portrait").trim_prefix("-")
		por[face if face != "" else "base"] = load("res://assets/characters/" + f)
	chars[id] = {"sheet": {"tex": load("res://assets/characters/%s-sheet.png" % prefix), "meta": json("res://assets/characters/%s-sheet.json" % prefix)}, "portraits": por}

func load_boss(id: String) -> void:
	var por := {}
	for f in list("res://assets/bosses"):
		if f.begins_with(id + "-portrait-") and f.ends_with(".png"):
			por[f.trim_suffix(".png").trim_prefix(id + "-portrait-")] = load("res://assets/bosses/" + f)
	var t: Texture2D = load("res://assets/bosses/%s-sheet.png" % id)
	bosses[id] = {"sheet": {"tex": t, "white": whiten(t), "meta": json("res://assets/bosses/%s-sheet.json" % id)}, "portraits": por}
