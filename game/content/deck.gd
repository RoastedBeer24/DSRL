# 카드 구성: 판에 나올 카드를 출격 전에 바꿔 둔다. 화면은 scenes/deck.gd, 파는 곳은 scenes/shop_cards.gd.
# 등장하는 카드 수는 늘지 않는다. 기본 카드 한 장의 자리에 '상점 카드'를 한 장 끼우는 방식이라 수와 갈래 비율이 언제나 그대로다 (확정: 사용자 결정).
#   바꿈표 {기본 카드 id: 끼운 카드 id}. 같은 갈래끼리만 바꾼다 ('보조 · 변형'은 '보조'로 친다). 진화와 보스 카드는 자리를 쓰지 않는다
#   저장: save.d.decks[캐릭터 id, 두 번째 방식은 id#2] = 바꿈표, save.d.cards_own = 산 카드 id 들
# 상점 카드의 정의: 전용은 캐릭터 스크립트의 extras(), 공용은 upgrades.gd 의 extras(). 상점 카드끼리의 진화도 거기에 둔다
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Common = preload("res://game/content/upgrades.gd")

static func key(def) -> String:
	return def.id + ("#2" if def.get("form") == 2 else "")

static func branch(u: Dictionary) -> String:
	return String(u.get("branch", "")).get_slice(" · ", 0)

static func price(u: Dictionary) -> int:
	return int(C.CARD_SHOP.common if u.get("common", false) else C.CARD_SHOP.own)

## 그 캐릭터의 상점 카드 (진화 포함)
static func own_extras(def) -> Array:
	var l: Array = def.extras() if def.has_method("extras") else []
	for u in l: u.shop = true
	return l

static func common_extras() -> Array:
	return Common.extras()

## 이 캐릭터와 상관있는 모든 카드 (보스 카드 빼고)
static func every(def) -> Array:
	return def.upgrades() + own_extras(def) + Common.list() + Common.extras()

## 바꿀 수 있는 자리(기본 카드)
static func slots(def, common: bool) -> Array:
	return (Common.list() if common else def.upgrades()).filter(func(u): return not u.has("evo") and not u.get("instant", false))

## 그 자리에 끼울 수 있는 상점 카드 (산 것과 안 산 것 모두)
static func options(def, slot: Dictionary) -> Array:
	return (Common.extras() if slot.get("common", false) else own_extras(def)).filter(func(u): return not u.has("evo") and branch(u) == branch(slot))

## 바꿈표에서 이상한 줄을 뺀다 (없어진 카드·다른 갈래·한 카드를 두 자리에). owned 를 주면 안 산 카드도 뺀다
static func clean(def, sw, owned = null) -> Dictionary:
	var out := {}
	if not sw is Dictionary: return out
	for s in slots(def, false) + slots(def, true):
		if not sw.has(s.id): continue
		var to := str(sw[s.id])
		if out.values().has(to) or (owned != null and not owned.has(to)): continue
		if options(def, s).any(func(u): return u.id == to): out[s.id] = to
	return out

## 저장에 적힌 이 캐릭터의 바꿈표
static func of(save_d: Dictionary, def) -> Dictionary:
	return clean(def, save_d.get("decks", {}).get(key(def), {}), save_d.get("cards_own", []))

## 판에 나올 카드: 기본 카드에서 바꿈표대로 바꾸고, 재료가 다 있는 진화만 남긴다
static func pool(def, sw: Dictionary) -> Array:
	var by := {}
	var evos: Array = []
	for u in every(def):
		if u.has("evo"): evos.append(u)
		else: by[u.id] = u
	var out: Array = []
	for u in def.upgrades() + Common.list():
		if not u.has("evo"): out.append(by.get(sw.get(u.id, u.id), u))
	var has := {}
	for u in out: has[u.id] = true
	return out + evos.filter(func(v): return v.evo.all(func(m): return has.has(m)))

## 바꿈표를 적는다. 빈 표면 지운다
static func put(save_d: Dictionary, def, sw: Dictionary) -> void:
	if sw.is_empty(): save_d.decks.erase(key(def))
	else: save_d.decks[key(def)] = sw
