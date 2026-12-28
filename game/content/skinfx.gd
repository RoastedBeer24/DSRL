# 스킨 전용 이펙트: 스킨을 장착하면 그 캐릭터의 탄·보조·버스트·대시 이펙트가 옷에 맞는 색과 생김새로 바뀐다 (IDEAS G4).
# 피해·크기·빠르기·판정은 그대로다. 보기만 바뀌고, 코옵에서는 상대 화면에도 그 모습으로 보인다.
#
# TABLE 의 한 줄:
#   map   색을 옮기는 규칙 [[색상 시작, 끝(도), 어두운 색, 본색, 밝은 색], ...]. 앞에서부터 맞는 것 하나를 쓴다. 회색·흰색은 그대로 둔다
#   only  이펙트 하나만 다른 규칙으로 (빈 목록이면 색을 안 바꾼다)
#   main  공용 이펙트(SHARED: 맞는 불꽃, 터짐, 버스트 파동)를 통째로 옮길 색 세 개
#   fx    생김새까지 바뀌는 것: 원래 이펙트 → 새 이펙트(fx/dsrl/skin-item.js 의 변형, variants-skins.json)
#   burst 버스트를 쓸 때 사방으로 흩날리는 것, show 캐릭터 정보·상점에서 미리 보일 이펙트(원래 이름)
# 색은 불러올 때 그래픽 장치로 한 번에 다시 칠한다(core/recolor.gd). 코드로 그리는 색(고리·광선·빛)은 D.tint 가 같은 규칙으로 옮긴다.
# 규칙을 고친 뒤에는 scripts/skin-sheet.py 로 앞뒤를 나란히 본다.
extends RefCounted

const Recolor = preload("res://game/core/recolor.gd")

const SHARED := ["hit", "burst", "pop", "boom", "talisman-hit"]

# JSON 으로도 읽히게 적는다 (scripts/skin-sheet.py 가 읽는다)
const TABLE := {
	"kohaku-oiran": {"map": [[170, 270, "5a0818", "f0384a", "ffb878"], [270, 20, "8a4a10", "ffc83c", "fff0a8"], [20, 75, "7a4a10", "ffc83c", "fff0a8"]],
		"main": ["6a1408", "ffb83c", "fff0a8"], "fx": {"talisman": "skin-gold-fan", "foxfire": "skin-red-lantern"}, "burst": "skin-gold-petal", "show": ["talisman", "foxfire", "foxbolt"]},
	"kuroha-oiran": {"map": [[300, 45, "3a1466", "a868ff", "e6ccff"], [170, 270, "5a3a10", "ffc83c", "fff0a8"]],
		"only": {"kuroha-moon": [[300, 45, "7a4a10", "ffc83c", "fff0a8"], [230, 300, "2a0f4e", "8a48e0", "d8b0ff"]], "kuroha-moon-break": [[0, 360, "7a4a10", "ffc83c", "fff0a8"]]},
		"main": ["3a1466", "b478ff", "ffe8b0"], "fx": {"kuroha-ink": "skin-wisteria"}, "burst": "skin-wisteria", "show": ["kuroha-talisman", "kuroha-ink", "kuroha-moon"]},
	"nefer-sun": {"map": [[0, 28, "0a5a60", "2ac8b8", "a8fff0"], [28, 75, "7a5010", "ffc830", "fff4b0"], [200, 260, "0a4a5a", "1a9aa8", "8af4e8"]],
		"main": ["0a5a60", "ffd040", "d8fff4"], "fx": {"neferp-orb": "skin-eye-disc"}, "burst": "skin-eye-disc", "show": ["neferp-orb", "neferp-scarab", "neferp-ankh"]},
	"saha-sun": {"map": [[0, 80, "7a5a30", "f0d8a0", "fffae8"]],
		"main": ["8a6a3a", "f0dca0", "fffbe8"], "fx": {"saha-dagger": "skin-fang", "saha-blade": "skin-sun-blade"}, "burst": "skin-fang", "show": ["saha-dagger", "saha-blade", "saha-tornado"]},
	"fa01-elite": {"map": [[0, 80, "1c2c6a", "ff8a2a", "ffd8a0"], [160, 260, "101c4a", "3a6ad8", "b0d0ff"]],
		"main": ["1c2c6a", "ff8a2a", "ffd8a0"], "fx": {"fa01-pulse": "skin-hex-shot", "fa01-charge": "skin-hex-ring"}, "burst": "skin-hex-ring", "show": ["fa01-pulse", "fa01-charge"]},
	"fa00-elite": {"map": [[90, 260, "1a4a5a", "5af0e8", "f0ffff"], [260, 345, "3a4a6a", "b8d4f0", "ffffff"]],
		"main": ["1a4a5a", "7af0ea", "f0ffff"], "fx": {"fa00p-missile": "skin-mini-drone"}, "burst": "skin-mini-drone", "show": ["fa00p-missile", "fa00p-drone"]},
	"shiori-ghost": {"map": [[180, 280, "2a0408", "e02c3c", "ff9a90"], [15, 75, "1a0a10", "d82838", "ffb090"]],
		"main": ["2a0408", "e02c3c", "ffb0a0"], "fx": {}, "burst": "skin-bell-tassel", "show": ["shiorip-wisp", "shiorip-crescent", "shiorip-lantern"]},
	"lingling-ghost": {"map": [[85, 200, "141a5a", "4a80ff", "b8d8ff"], [200, 270, "141a5a", "4a80ff", "b8d8ff"], [0, 85, "6a4a10", "ffc840", "fff0b0"]],
		"main": ["141a5a", "5a8aff", "fff0b0"], "fx": {"ling-orb": "skin-slip-fire"}, "burst": "skin-slip", "show": ["ling-orb", "ling-blast"]},
	"elise-clock": {"map": [[22, 80, "1a2446", "8aa4d8", "e8f2ff"], [330, 22, "0a2a6a", "3a8af0", "b0e0ff"]],
		"main": ["1a2446", "7aa8f0", "e8f2ff"], "fx": {"elisep-gear": "skin-clock-gear"}, "burst": "skin-clock-gear", "show": ["elisep-gear", "elisep-fist", "elisep-hand"]},
	"neji-clock": {"map": [[85, 200, "4a2a0c", "e8a840", "fff0c0"], [0, 85, "3a2010", "c08848", "ffe4b0"], [200, 260, "3a2010", "c08848", "ffe4b0"]],
		"main": ["3a2010", "d89848", "ffe8b8"], "fx": {"neji-shot": "skin-wind-key", "neji-turret": "skin-pocket-watch"}, "burst": "skin-wind-key", "show": ["neji-shot", "neji-turret"]},
	"igna-dragon": {"map": [[330, 34, "1c0408", "c81030", "ff7a5a"], [34, 80, "4a0810", "ff4a48", "ffd0a0"], [180, 270, "1e0a3a", "8a3ae0", "e0b0ff"]],
		"main": ["2a0410", "e0203c", "ffb890"], "fx": {"ignap-scale": "skin-glass-scale"}, "burst": "skin-glass-scale", "show": ["ignap-scale", "ignap-meteor", "ignap-breath"]},
	"luka-dragon": {"map": [[330, 34, "7a3e08", "f0a828", "ffe490"], [34, 80, "3a4060", "b8c8f0", "ffffff"], [170, 260, "3a4a7a", "a8c4ff", "ffffff"]], "only": {"luka-drake": []},
		"main": ["3a4a7a", "ffd860", "ffffff"], "fx": {}, "burst": "skin-ember-star", "show": ["luka-flame", "luka-drake"]},
	"lyra-abyss": {"map": [[285, 20, "0a4a5a", "34d8d0", "c8fff4"], [150, 215, "8a2a48", "ff8aa0", "ffdce0"], [215, 285, "144a7a", "5ab0ff", "d0f0ff"]],
		"main": ["0a4a5a", "4ae0d8", "ffe0e8"], "fx": {"lyrap-heart": "skin-drop-note", "lyrap-bubble": "skin-jelly"}, "burst": "skin-jelly", "show": ["lyrap-heart", "lyrap-bubble", "lyrap-note"]},
	"marin-abyss": {"map": [[160, 260, "0a1438", "3a78d0", "a8ecff"], [0, 60, "6a1a20", "ff7a6a", "ffd0c0"]],
		"main": ["0a1438", "4aa0e8", "c8f4ff"], "fx": {"marin-harpoon": "skin-trident"}, "burst": "skin-ghost-anchor", "show": ["marin-harpoon", "marin-surf"]},
	"noel-moon": {"map": [[30, 80, "1a2a7a", "7ab8ff", "e0f4ff"], [235, 330, "141450", "5a62e0", "c0c8ff"], [330, 30, "2a1060", "8a5aff", "dcc8ff"], [80, 165, "0a3a5a", "3ab0d8", "b8f4ff"]],
		"main": ["141a4a", "6a9aff", "e0f4ff"], "fx": {"noel-star": "skin-moon-shot", "noel-circle": "skin-moonphase"}, "burst": "skin-moon-shot", "show": ["noel-star", "noel-circle", "noel-meteor"]},
	"celes-dawn": {"map": [[0, 90, "6a5aa8", "b8c4ff", "fff4f0"]],
		"main": ["6a5aa8", "c0ccff", "fff0e8"], "fx": {"celes-bolt": "skin-white-feather"}, "burst": "skin-day-star", "show": ["celes-bolt", "celes-blade", "celes-crescent"]},
	"hongran-market": {"map": [[170, 260, "6a0a10", "ff4030", "ffc080"], [20, 75, "7a1408", "ffb83a", "fff0b0"]],
		"main": ["6a0a10", "ff5a30", "ffe0a0"], "fx": {"hongranp-coin": "skin-tassel-coin", "hongranp-fire": "skin-blue-red-lantern"}, "burst": "skin-tassel-coin", "show": ["hongranp-coin", "hongranp-fire", "hongranp-bigcoin"]},
	"ara-market": {"map": [[335, 48, "0a4a44", "2ad8a8", "c8fff0"], [170, 260, "0a4a44", "2ad8a8", "c8fff0"]],
		"main": ["0a4a44", "3ae0b0", "fff0b0"], "fx": {}, "burst": "skin-five-cord", "show": ["ara-orb"]},
	"silva-forest": {"map": [[280, 20, "4a6a24", "a4c860", "f2f6d0"], [20, 70, "8a7a4a", "f0e4b0", "fffff0"]], "only": {"silvap-tree": []},
		"main": ["4a7a20", "b8e05a", "fbffd8"], "fx": {"silvap-seed": "skin-tag-seed", "silvap-turret": "skin-glass-pot"}, "burst": "skin-tag-seed", "show": ["silvap-seed", "silvap-turret", "silvap-flower"]},
	"elly-forest": {"map": [[60, 180, "0c3a1c", "4ab048", "d8ffa0"], [180, 260, "0c3a1c", "3aa060", "c8ffc0"]],
		"main": ["0c3a1c", "6ac850", "e8ffb8"], "fx": {"elly-arrow": "skin-leaf-arrow", "elly-bolt": "skin-leaf-bolt"}, "burst": "skin-leaf", "show": ["elly-arrow", "elly-bolt"]},
	"sigri-horn": {"map": [[180, 262, "4a7ab8", "b0e0ff", "ffffff"], [90, 180, "107a6a", "5affc8", "e0fff0"], [262, 345, "5a3ab0", "b48aff", "f0e4ff"], [15, 80, "5a4ab0", "b0a0ff", "f0ecff"]],
		"main": ["3a5ab0", "a8e0ff", "ffffff"], "fx": {"sigrip-feather": "skin-snowflake", "sigrip-spear": "skin-crystal-spear"}, "burst": "skin-snowflake", "show": ["sigrip-feather", "sigrip-spear"]},
	"tobi-horn": {"map": [[330, 60, "7a3a10", "ffb838", "fff0b8"], [180, 260, "3a5a9a", "a8ccff", "ffffff"]],
		"main": ["7a4a20", "ffc850", "fff8e0"], "fx": {"tobi-snow": "skin-letter", "tobi-snow-big": "skin-letter-big", "tobi-crystal": "skin-lamp-crystal"}, "burst": "skin-letter", "show": ["tobi-snow", "tobi-crystal"]},
	"astrea-marchen": {"map": [[225, 330, "5a1450", "ff78c0", "ffdcf0"], [25, 80, "2e1a6a", "9a7aff", "e8dcff"]],
		"main": ["5a1450", "ff8ac8", "f0e4ff"], "fx": {"astreap-glyph": "skin-moon-ribbon"}, "burst": "skin-moon-ribbon", "show": ["astreap-glyph", "astreap-bookmark", "astreap-tome"]},
	"page-marchen": {"map": [[225, 330, "2a6a3a", "8ae098", "f0ffe8"], [20, 80, "8a6a50", "ffe8c0", "fffaf0"], [330, 20, "2a6a3a", "8ae098", "f0ffe8"]],
		"main": ["2a6a3a", "a0e8a8", "fffaf0"], "fx": {"page-quill": "skin-wing-quill"}, "burst": "skin-wing-quill", "show": ["page-quill", "page-glyph"]},
}

# 다시 칠할 이펙트 (캐릭터 코드가 쓰는 것). scripts/skin-sheet.py check 가 빠진 것을 찾아 준다
const USE := {
	"kohaku": ["foxbolt", "foxfire", "kohaku-sakura", "talisman"],
	"kuroha": ["kuroha-curse", "kuroha-ink", "kuroha-inkfan", "kuroha-inksplat", "kuroha-moon", "kuroha-moon-break", "kuroha-shade", "kuroha-talisman", "kuroha-wisp", "kuroha-wisp-pop"],
	"nefer": ["neferp-ankh", "neferp-barque", "neferp-eye", "neferp-eye-open", "neferp-flare", "neferp-gather", "neferp-orb", "neferp-orb-pop", "neferp-scarab", "neferp-scatter"],
	"saha": ["saha-blade", "saha-dagger", "saha-sand", "saha-tornado"],
	"fa01": ["fa01-charge", "fa01-pulse", "fa01-spark"],
	"fa00": ["efx-scifi-lockon", "efx-scifi-lockon-cyan", "fa00p-blast", "fa00p-drone", "fa00p-glitch", "fa00p-hit", "fa00p-missile", "fa00p-muzzle"],
	"shiori": ["shiorip-crescent", "shiorip-lantern", "shiorip-slash", "shiorip-soulburst", "shiorip-wisp", "shiorip-wisp-pop"],
	"lingling": ["ling-blast", "ling-orb"],
	"elise": ["elisep-dial", "elisep-fist", "elisep-gear", "elisep-gear-hit", "elisep-hand", "elisep-punch", "elisep-shatter", "elisep-steam", "elisep-stop"],
	"neji": ["neji-shot", "neji-turret"],
	"igna": ["ignap-blast", "ignap-breath", "ignap-breath-blue", "ignap-dragon", "ignap-meteor", "ignap-scale", "ignap-scale-pop", "ignap-wings"],
	"luka": ["celes-thrust", "luka-drake", "luka-flame"],
	"lyra": ["lyrap-bubble", "lyrap-finale", "lyrap-heart", "lyrap-heart-pop", "lyrap-mic", "lyrap-note", "lyrap-note-aqua", "lyrap-note-lilac", "lyrap-pearl", "lyrap-splash"],
	"marin": ["marin-harpoon", "marin-surf", "strip-tide"],
	"noel": ["noel-circle", "noel-fireburst", "noel-frost", "noel-hex", "noel-meteor", "noel-meteor-hit", "noel-poison", "noel-star", "noel-star-hit", "noel-twinkle", "noel-zap"],
	"celes": ["celes-blade", "celes-bolt", "celes-burst", "celes-crescent", "celes-shield", "celes-shield-hit", "celes-thrust"],
	"hongran": ["hongranp-bigcoin", "hongranp-bolt", "hongranp-coin", "hongranp-coin-pop", "hongranp-coin-red", "hongranp-fire", "hongranp-jackpot", "hongranp-poof", "hongranp-slam", "hongranp-summon"],
	"ara": ["ara-orb"],
	"silva": ["efx-forest-spore", "silvap-bloom", "silvap-crown", "silvap-flower", "silvap-goldpetal", "silvap-petals", "silvap-puff", "silvap-seed", "silvap-seed-pop", "silvap-sprout", "silvap-thorn", "silvap-tree", "silvap-turret"],
	"elly": ["elly-arrow", "elly-bolt"],
	"sigri": ["sigrip-feather", "sigrip-feather-pop", "sigrip-lance", "sigrip-nova", "sigrip-shatter", "sigrip-spear", "sigrip-wings", "strip-aurora"],
	"tobi": ["tobi-crystal", "tobi-snow", "tobi-snow-big"],
	"astrea": ["astreap-bookmark", "astreap-glyph", "astreap-glyph-pop", "astreap-page", "astreap-seal", "astreap-star", "astreap-tome"],
	"page": ["page-blink", "page-glyph", "page-quill"],
}

## 그 모습의 이펙트 표. 스킨이 아니면 원래 표를 그대로 준다. host 는 다시 칠하는 동안 잠깐 붙일 노드
static func table(app, look: String) -> Dictionary:
	var A = app.assets
	if not TABLE.has(look): return A.fx
	if A.skin_fx.has(look): return A.skin_fx[look]
	var d: Dictionary = TABLE[look]
	var out: Dictionary = A.fx.duplicate()
	var jobs: Array = []
	for n in USE.get(look.get_slice("-", 0), []) + SHARED:
		if not A.fx.has(n): continue
		var to: String = d.fx.get(n, "")
		if A.fx.has(to):
			out[n] = A.fx[to]
			continue
		var m: Array = maps(look, n)
		if m.is_empty(): continue
		var s: Dictionary = A.fx[n].duplicate()
		out[n] = s
		jobs.append([s, "tex", m])
		if s.has("glow"): jobs.append([s, "glow", m])
	# 다시 칠한 그림은 자리를 많이 쓴다: 마지막에 쓴 모습 셋만 남긴다 (코옵 두 사람 + 하나)
	while A.skin_fx.size() >= 3: A.skin_fx.erase(A.skin_fx.keys()[0])
	A.skin_fx[look] = out
	Recolor.start(app, jobs)
	return out

## 이펙트 n 에 쓸 색 규칙. n 을 비우면 코드로 그리는 색의 규칙
static func maps(look: String, n := "") -> Array:
	var d: Dictionary = TABLE.get(look, {})
	if d.is_empty(): return []
	if d.get("only", {}).has(n): return d.only[n]
	if SHARED.has(n): return [[0, 360, d.main[0], d.main[1], d.main[2]]]
	return d.map

static func burst_item(look: String) -> String:
	return TABLE.get(look, {}).get("burst", "")

## 미리 보기(캐릭터 정보·상점)에 띄울 이펙트들. 보일 것만 따로 칠해 둔다
static func show(app, look: String) -> Array:
	var A = app.assets
	if not TABLE.has(look):
		# 기본 모습: 같은 캐릭터의 스킨이 보이는 것과 같은 이펙트의 원래 그림
		for k in TABLE:
			if k.get_slice("-", 0) == look: return TABLE[k].show.map(func(n): return A.fx[n])
		return []
	if A.skin_show.has(look): return A.skin_show[look]
	var out: Array = []
	var jobs: Array = []
	for n in TABLE[look].show:
		var to: String = TABLE[look].fx.get(n, "")
		var s: Dictionary = A.fx[to if A.fx.has(to) else n]
		if not A.fx.has(to):
			s = s.duplicate()
			jobs.append([s, "tex", maps(look, n)])
		out.append(s)
	A.skin_show[look] = out
	Recolor.start(app, jobs)
	return out

## 미리 보기 한 줄: 칸 r 안에 이펙트들을 고르게 놓고 움직인다. 칸보다 크면 줄인다
static func draw_show(app, c: CanvasItem, look: String, r: Rect2, t: float, mod := Color.WHITE) -> void:
	var L: Array = show(app, look)
	for i in L.size():
		var s: Dictionary = L[i]
		var fr: Rect2 = s.frames[int(t * s.fps) % s.n]
		var big := Vector2.ONE
		for q in s.frames: big = big.max(q.size)
		big /= s.d
		var k: float = minf(1.0, minf((r.size.x / L.size() - 4.0) / big.x, (r.size.y - 4.0) / big.y)) / s.d
		var ce := Vector2(r.position.x + r.size.x * (i + 0.5) / L.size(), r.get_center().y)
		c.draw_texture_rect_region(s.tex, Rect2(ce - fr.size * k / 2.0, fr.size * k), fr, mod)
