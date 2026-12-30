# 상점 상품 목록과 규칙. 타이틀 화면의 '상점'(scenes/shop.gd)과 콘솔(/unlock)이 이 목록을 그대로 쓴다.
# 상품을 늘리려면 ITEMS 에 한 줄을 넣는다 (스킨은 그림을 assets/characters/skins/<asset>-* 로 넣기만 하면 된다).
#
# 종류(kind):
#   skin   — 캐릭터 한 명의 다른 모습. char 캐릭터 id, asset 그림 이름 앞부분(assets/characters/skins/<asset>-sheet·-portrait-<표정>·-cutin).
#            그 캐릭터를 쓸 수 있어야(해금) 살 수 있다. 산 뒤 상점에서 바로 장착한다. 순수 수집용(능력 차이 없음, 확정)
#   bundle — 여러 상품을 묶어 싸게 판다. items 묶은 상품 id, off 할인율, art 배너 그림(assets/ui/shop/<art>.png + .json {density}).
#            가격은 묶은 상품 정가 합 × (1 - off). 일부를 이미 가졌으면 '세트 가격 - 가진 것의 정가'만 낸다
#            (다 모았을 때 낸 돈의 합이 세트 가격과 같다). 묶은 것 중 하나라도 살 수 없으면(캐릭터 잠김) 세트도 못 산다
# 다른 종류(수집품 등)를 넣을 때는 owned·reason·buy 에 그 종류의 규칙을, 상점 화면(scenes/shop.gd)의 미리보기에 그림을 더한다.
# 필드: id(영문 소문자·-), kind, name(상점·콘솔에 쓰는 풀네임), price(없으면 종류 기본값), color(상점 강조색),
#       cutin(컷인 띠 색 [어두운, 중간, 밝은]. 스킨만), order(상점 목록 순서, 작을수록 위. 세트는 늘 맨 위 배너)
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")

const SKIN_DIR := "res://assets/characters/skins"
const ART_DIR := "res://assets/ui/shop"

const ITEMS := [
	{"id": "oiran-set", "kind": "bundle", "name": "키츠네 오이란 세트", "items": ["kohaku-oiran", "kuroha-oiran"], "off": C.BUNDLE_OFF,
		"art": "oiran-set", "color": "ffd27a"},
	{"id": "kohaku-oiran", "kind": "skin", "char": "kohaku", "name": "키츠네 오이란 코하쿠", "asset": "kohaku-oiran",
		"color": "ffcf6a", "cutin": ["5a1020", "c8303e", "ffd77a"]},
	{"id": "kuroha-oiran", "kind": "skin", "char": "kuroha", "name": "키츠네 오이란 쿠로하", "asset": "kuroha-oiran",
		"color": "d8a0ff", "cutin": ["2a0f3e", "7a3cb0", "ffd27a"]},
	{"id": "sun-set", "kind": "bundle", "name": "태양신 세트", "items": ["nefer-sun", "saha-sun"], "off": C.BUNDLE_OFF,
		"art": "sun-set", "color": "ffd24a"},
	{"id": "nefer-sun", "kind": "skin", "char": "nefer", "name": "태양신의 무녀 네페르", "asset": "nefer-sun",
		"color": "ffd24a", "cutin": ["3a2408", "c89020", "ffe8a0"]},
	{"id": "saha-sun", "kind": "skin", "char": "saha", "name": "태양신의 이빨 사하", "asset": "saha-sun",
		"color": "e0b060", "cutin": ["1a1424", "5a3a8a", "ffd27a"]},
	{"id": "elite-set", "kind": "bundle", "name": "엘리트 안드로이드 세트", "items": ["fa01-elite", "fa00-elite"], "off": C.BUNDLE_OFF,
		"art": "elite-set", "color": "6fe0f0"},
	{"id": "fa01-elite", "kind": "skin", "char": "fa01", "name": "엘리트 안드로이드 FA-01", "asset": "fa01-elite",
		"color": "ff9a3c", "cutin": ["101826", "2a4a7a", "ffb050"]},
	{"id": "fa00-elite", "kind": "skin", "char": "fa00", "name": "엘리트 안드로이드 FA-00", "asset": "fa00-elite",
		"color": "6fe0f0", "cutin": ["14182a", "2a5ab0", "7af0ff"]},
	{"id": "ghost-set", "kind": "bundle", "name": "귀곡 세트", "items": ["shiori-ghost", "lingling-ghost"], "off": C.BUNDLE_OFF,
		"art": "ghost-set", "color": "8ab4ff"},
	{"id": "shiori-ghost", "kind": "skin", "char": "shiori", "name": "귀곡의 사자 시오리", "asset": "shiori-ghost",
		"color": "e05a5a", "cutin": ["120c14", "5a1a24", "ff8a8a"]},
	{"id": "lingling-ghost", "kind": "skin", "char": "lingling", "name": "귀곡의 강시 링링", "asset": "lingling-ghost",
		"color": "8ab4ff", "cutin": ["10122a", "34306a", "ffc860"]},	{"id": "clock-set", "kind": "bundle", "name": "시계탑 세트", "items": ["elise-clock", "neji-clock"], "off": C.BUNDLE_OFF,
		"art": "clock-set", "color": "d8a860"},
	{"id": "elise-clock", "kind": "skin", "char": "elise", "name": "시계탑의 공학자 엘리제", "asset": "elise-clock",
		"color": "ff9a4a", "cutin": ["141a2e", "2a3a6a", "ffb070"]},
	{"id": "neji-clock", "kind": "skin", "char": "neji", "name": "시계탑의 메이드 네지", "asset": "neji-clock",
		"color": "c8a070", "cutin": ["1e1610", "5a4026", "ffd890"]},
	{"id": "dragon-set", "kind": "bundle", "name": "고귀한 용혈 세트", "items": ["igna-dragon", "luka-dragon"], "off": C.BUNDLE_OFF,
		"art": "dragon-set", "color": "e04050"},
	{"id": "igna-dragon", "kind": "skin", "char": "igna", "name": "고귀한 드래곤 이그나", "asset": "igna-dragon",
		"color": "e03a4a", "cutin": ["1a0a10", "6a1424", "ff8a6a"]},
	{"id": "luka-dragon", "kind": "skin", "char": "luka", "name": "고귀한 용기사 루카", "asset": "luka-dragon",
		"color": "ffd060", "cutin": ["14141c", "3a3a5a", "ffe090"]},
	{"id": "abyss-set", "kind": "bundle", "name": "심해의 쌍성 세트", "items": ["lyra-abyss", "marin-abyss"], "off": C.BUNDLE_OFF,
		"art": "abyss-set", "color": "6ae0e0"},
	{"id": "lyra-abyss", "kind": "skin", "char": "lyra", "name": "심해의 가희 리라", "asset": "lyra-abyss",
		"color": "7af0e8", "cutin": ["0a1a2a", "1a5a7a", "b0fff4"]},
	{"id": "marin-abyss", "kind": "skin", "char": "marin", "name": "심해의 기사 마린", "asset": "marin-abyss",
		"color": "ff8a80", "cutin": ["10121c", "24304a", "7ae8f0"]},
	{"id": "dawn-set", "kind": "bundle", "name": "잔월효성 세트", "items": ["noel-moon", "celes-dawn"], "off": C.BUNDLE_OFF,
		"art": "dawn-set", "color": "a8b8ff"},
	{"id": "noel-moon", "kind": "skin", "char": "noel", "name": "잔월의 마녀 노엘", "asset": "noel-moon",
		"color": "8a90ff", "cutin": ["0c0c1c", "2a2a5a", "9ad0ff"]},
	{"id": "celes-dawn", "kind": "skin", "char": "celes", "name": "효성의 기사 셀레스", "asset": "celes-dawn",
		"color": "e8eeff", "cutin": ["141826", "3a4a7a", "d8f0ff"]},
	{"id": "market-set", "kind": "bundle", "name": "운심월성 세트", "items": ["hongran-market", "ara-market"], "off": C.BUNDLE_OFF,
		"art": "market-set", "color": "ff8a50"},
	{"id": "hongran-market", "kind": "skin", "char": "hongran", "name": "장터의 무희 홍란", "asset": "hongran-market",
		"color": "ff5a4a", "cutin": ["180c14", "5a1a2a", "ffb060"]},
	{"id": "ara-market", "kind": "skin", "char": "ara", "name": "장터의 호위 아라", "asset": "ara-market",
		"color": "70e8c8", "cutin": ["14120c", "4a3a1a", "ffd080"]},
	{"id": "forest-set", "kind": "bundle", "name": "영원의 숲 세트", "items": ["silva-forest", "elly-forest"], "off": C.BUNDLE_OFF,
		"art": "forest-set", "color": "8ad080"},
	{"id": "silva-forest", "kind": "skin", "char": "silva", "name": "포레스트 디렉터 실바", "asset": "silva-forest",
		"color": "9ad070", "cutin": ["141a10", "3a4a24", "e8f0a0"]},
	{"id": "elly-forest", "kind": "skin", "char": "elly", "name": "포레스트 서번트 엘리", "asset": "elly-forest",
		"color": "b8e890", "cutin": ["0c1610", "1e3a28", "c8f0a0"]},
	{"id": "horn-set", "kind": "bundle", "name": "승리의 뿔피리 세트", "items": ["sigri-horn", "tobi-horn"], "off": C.BUNDLE_OFF,
		"art": "horn-set", "color": "b8d8ff"},
	{"id": "sigri-horn", "kind": "skin", "char": "sigri", "name": "승리로 인도하는 자 시그리", "asset": "sigri-horn",
		"color": "c0e0ff", "cutin": ["101828", "3a5a8a", "e8f6ff"]},
	{"id": "tobi-horn", "kind": "skin", "char": "tobi", "name": "외치는 뿔피리 토비", "asset": "tobi-horn",
		"color": "fff0c8", "cutin": ["121830", "34508a", "ffe8a0"]},
	{"id": "marchen-set", "kind": "bundle", "name": "메르헨 세트", "items": ["astrea-marchen", "page-marchen"], "off": C.BUNDLE_OFF,
		"art": "marchen-set", "color": "ff9ac8"},
	{"id": "astrea-marchen", "kind": "skin", "char": "astrea", "name": "메르헨 사서 아스트레아", "asset": "astrea-marchen",
		"color": "b48aff", "cutin": ["140c24", "4a2a6a", "ffb0d8"]},
	{"id": "page-marchen", "kind": "skin", "char": "page", "name": "메르헨 메이드 페이지", "asset": "page-marchen",
		"color": "a8f0b0", "cutin": ["16120e", "4a2a24", "d0ffc8"]},
]

static func all() -> Array:
	return ITEMS

static func item(id: String) -> Dictionary:
	for it in ITEMS:
		if it.id == id: return it
	return {}

static func skins() -> Array:
	return ITEMS.filter(func(it): return it.kind == "skin")

## 그 캐릭터의 스킨들
static func skins_of(char_id: String) -> Array:
	return ITEMS.filter(func(it): return it.kind == "skin" and it.char == char_id)

## 정가 (세트는 묶은 상품 정가 합에서 할인한 값)
static func price(it: Dictionary) -> int:
	if it.has("price"): return int(it.price)
	match it.kind:
		"skin": return C.SKIN_PRICE
		"bundle": return int(round(full_price(it) * (1.0 - float(it.get("off", 0.0)))))
	return 0

## 세트의 할인 전 가격 (묶은 상품 정가 합). 세트가 아니면 정가
static func full_price(it: Dictionary) -> int:
	if it.kind != "bundle": return price(it)
	var s := 0
	for id in it.items: s += price(item(id))
	return s

static func owned(d: Dictionary, it: Dictionary) -> bool:
	if it.is_empty(): return false
	if it.kind == "bundle":
		for id in it.items:
			if not owned(d, item(id)): return false
		return true
	return d.get("owned", []).has(it.id)

## 지금 내야 하는 값. 세트는 가진 것의 정가를 뺀다 (0 아래로는 안 내려간다)
static func cost(d: Dictionary, it: Dictionary) -> int:
	if it.kind != "bundle": return price(it)
	var p := price(it)
	for id in it.items:
		if owned(d, item(id)): p -= price(item(id))
	return maxi(0, p)

## 세트에서 아직 없는 상품들
static func missing(d: Dictionary, it: Dictionary) -> Array:
	if it.kind != "bundle": return [] if owned(d, it) else [it.id]
	return it.items.filter(func(id): return not owned(d, item(id)))

## 살 수 없는 까닭 (살 수 있으면 ""). 차원석 부족은 따로 본다
static func reason(d: Dictionary, it: Dictionary) -> String:
	match it.kind:
		"skin":
			var ch = Content.character(it.char)
			if ch == null: return "알 수 없는 캐릭터"
			if Content.locked(d, ch): return "%s%s 먼저 해금하세요" % [ch.name, josa(ch.name, "을", "를")]
		"bundle":
			for id in missing(d, it):
				var r := reason(d, item(id))
				if r != "": return r
	return ""

## 산다 (차원석·조건은 부른 쪽이 먼저 본다). 세트는 묶은 상품을 하나씩 가진 것으로 적는다
static func buy(d: Dictionary, it: Dictionary) -> void:
	d.stones = int(d.stones) - cost(d, it)
	grant(d, it)

## 값을 받지 않고 준다 (콘솔 /unlock)
static func grant(d: Dictionary, it: Dictionary) -> void:
	if it.kind == "bundle":
		for id in it.items: grant(d, item(id))
		return
	if not d.owned.has(it.id): d.owned.append(it.id)

## 장착한 스킨 id (없으면 "")
static func equipped(d: Dictionary, char_id: String) -> String:
	var s: String = str(d.get("skin", {}).get(char_id, ""))
	var it := item(s)
	if it.is_empty() or it.kind != "skin" or it.char != char_id or not owned(d, it): return ""
	return s

static func equip(d: Dictionary, it: Dictionary, on: bool) -> void:
	if on: d.skin[it.char] = it.id
	else: d.skin.erase(it.char)

## 그 캐릭터를 그릴 모습 id (assets.chars 의 키): 장착한 스킨이 있으면 스킨 id, 아니면 캐릭터 id
static func look(d: Dictionary, char_id: String) -> String:
	var s := equipped(d, char_id)
	return s if s != "" else char_id

## 다른 기기에서 받은 모습 id 가 그 캐릭터의 것인지 (아니면 캐릭터 id 로 되돌린다). 그림을 못 읽은 스킨은 기본 그림으로 불려 있다
static func valid_look(char_id: String, look_id: String) -> String:
	var it := item(look_id)
	return look_id if not it.is_empty() and it.kind == "skin" and it.char == char_id else char_id

## 모든 스킨 그림을 불러 둔다 (main.gd). 캐릭터 그림을 먼저 불러야 한다
static func load_art(assets) -> void:
	for it in skins():
		var ch = Content.character(it.char)
		if ch == null or not assets.chars.has(it.char): continue
		assets.load_skin(it.id, it.char, SKIN_DIR, it.asset, ch.get("face_alias") if ch.get("face_alias") != null else {})

## 컷인 띠 색 [어두운, 중간, 밝은]. 스킨 데이터에 없으면 캐릭터 색에서 만든다
static func cutin_colors(look_id: String, ch) -> Array:
	var it := item(look_id)
	if it.has("cutin"): return it.cutin.map(func(h): return Color(h))
	var c: Color = ch.color
	return [c.darkened(0.75), c.darkened(0.2), c.lightened(0.45)]

## 버스트 이름: 캐릭터 스크립트의 burst_name, 없으면 정보창 '버스트' 설명의 첫 마디 ("구미. 아홉 갈래…" → "구미")
static func burst_name(ch) -> String:
	var b = ch.get("burst_name")
	if b != null: return str(b)
	for sk in ch.info.get("skills", []):
		if sk[0] == "버스트": return str(sk[1]).split(".")[0]
	return "버스트"

## 받침에 맞는 조사 ("쿠로하" + 을/를 → "를"). 한글이 아니면 b
static func josa(s: String, a: String, b: String) -> String:
	if s.is_empty(): return b
	var u: int = s.unicode_at(s.length() - 1)
	if u < 0xAC00 or u > 0xD7A3: return b
	return a if (u - 0xAC00) % 28 != 0 else b
