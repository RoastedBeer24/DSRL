# 콘텐츠 등록. 세계나 캐릭터를 추가하면 아래 목록에 한 줄을 넣는다.
extends RefCounted

const Waves = preload("res://game/content/waves.gd")

const WORLD_SCRIPTS := [
	preload("res://game/content/worlds/youkai.gd"),
	preload("res://game/content/worlds/fantasy.gd"),
	preload("res://game/content/worlds/scifi.gd"),
	preload("res://game/content/worlds/temple.gd"),
	preload("res://game/content/worlds/clockwork.gd"),
	preload("res://game/content/worlds/underworld.gd"),
	preload("res://game/content/worlds/desert.gd"),
	preload("res://game/content/worlds/dokkaebi.gd"),
	preload("res://game/content/worlds/aurora.gd"),
	preload("res://game/content/worlds/dragon.gd"),
	preload("res://game/content/worlds/library.gd"),
	preload("res://game/content/worlds/forest.gd"),
	preload("res://game/content/worlds/rift.gd"),
	preload("res://game/content/worlds/rift_youkai.gd"),
	preload("res://game/content/worlds/rift_scifi.gd"),
	preload("res://game/content/worlds/rift_dragon.gd"),
	preload("res://game/content/worlds/rift_forest.gd"),
	preload("res://game/content/worlds/high_shelf.gd"),
	preload("res://game/content/worlds/wakamo_garden.gd"),
	preload("res://game/content/worlds/desire_sky.gd"),
]
const CHAR_SCRIPTS := [
	preload("res://game/content/kohaku.gd"),
	preload("res://game/content/celes.gd"),
	preload("res://game/content/fa01.gd"),
	preload("res://game/content/marin.gd"),
	preload("res://game/content/neji.gd"),
	preload("res://game/content/lingling.gd"),
	preload("res://game/content/saha.gd"),
	preload("res://game/content/ara.gd"),
	preload("res://game/content/tobi.gd"),
	preload("res://game/content/luka.gd"),
	preload("res://game/content/page.gd"),
	preload("res://game/content/elly.gd"),
	preload("res://game/content/kuroha_p.gd"),
	preload("res://game/content/noel_p.gd"),
	preload("res://game/content/fa00_p.gd"),
	preload("res://game/content/lyra_p.gd"),
	preload("res://game/content/elise_p.gd"),
	preload("res://game/content/shiori_p.gd"),
	preload("res://game/content/nefer_p.gd"),
	preload("res://game/content/hongran_p.gd"),
	preload("res://game/content/sigri_p.gd"),
	preload("res://game/content/igna_p.gd"),
	preload("res://game/content/astrea_p.gd"),
	preload("res://game/content/silva_p.gd"),
	preload("res://game/content/cyan_p.gd"),
	preload("res://game/content/ouroboros_p.gd"),
	preload("res://game/content/mumyeong_p.gd"),
	preload("res://game/content/asmo_p.gd"),
	preload("res://game/content/rivetta_p.gd"),
	preload("res://game/content/skadi_p.gd"),
	preload("res://game/content/sangje_p.gd"),
	preload("res://game/content/bari_p.gd"),
	preload("res://game/content/sieglinde_p.gd"),
	preload("res://game/content/kriemhild_p.gd"),
]
## 두 번째 전투 방식: 캐릭터 id → 스크립트 (첫 번째 스크립트를 이어받고 id 가 같다. 기록·배지·대사·모습은 함께 쓴다)
const FORM_SCRIPTS := {
	"marin": preload("res://game/content/marin_b.gd"),
	"fa01": preload("res://game/content/fa01_b.gd"),
}
const Common = preload("res://game/content/upgrades.gd")
const C = preload("res://game/core/cfg.gd")

## 캐릭터의 고향 구역 (타이틀 화면의 하늘. 근거는 docs/STORY.md 0.3·0.4)
const HOME := {
	"kohaku": "youkai", "kuroha": "youkai", "celes": "fantasy", "noel": "fantasy", "fa01": "scifi", "fa00": "scifi", "cyan": "scifi",
	"marin": "temple", "lyra": "temple", "neji": "clockwork", "elise": "clockwork", "rivetta": "clockwork",
	"lingling": "underworld", "shiori": "underworld", "sangje": "underworld", "saha": "desert", "nefer": "desert",
	"ara": "dokkaebi", "hongran": "dokkaebi", "bari": "dokkaebi", "tobi": "aurora", "sigri": "aurora", "skadi": "aurora", "kriemhild": "aurora",
	"luka": "dragon", "igna": "dragon", "ouroboros": "dragon", "sieglinde": "dragon",
	"page": "library", "astrea": "library", "asmo": "library", "elly": "forest", "silva": "forest", "mumyeong": "forest",
}

static var _worlds: Array = []
static var _chars: Array = []
static var _forms := {}

static func _load() -> void:
	if not _worlds.is_empty(): return
	for s in WORLD_SCRIPTS:
		var w = s.new()
		# 중간보스 표시: 장면이 이것으로 이야기·브금을 건너뛴다
		var ms = w.get("midbosses")
		if ms != null:
			for m in ms: m["mid"] = true
		_worlds.append(w)
	for s in CHAR_SCRIPTS: _chars.append(s.new())
	for id in FORM_SCRIPTS: _forms[id] = FORM_SCRIPTS[id].new()

## 끝나기 전에 비운다(main 의 _exit_tree, 개발 스크립트는 quit 앞에서). 구역·캐릭터 객체에는 람다가 들어 있어,
## static 변수에 담아 둔 채 끝나면 엔진이 스크립트를 먼저 치운 뒤 람다를 지우다 메모리 오류로 죽는다.
static func release() -> void:
	_worlds.clear()
	_chars.clear()
	_forms.clear()

static func all_worlds() -> Array:
	_load()
	return _worlds

## 구역에 무작위로 뽑히는 세계들. 작업 중(wip)인 세계는 빠진다.
static func worlds() -> Array:
	return all_worlds().filter(func(w): return not w.final and not w.get("wip"))

## 마지막 구역 전용 세계 (최종 보스). 히든 세계는 빠진다.
static func final_world():
	for w in all_worlds():
		if w.final and not w.get("hidden"): return w

## 히든 세계: 3구역을 지난 갈림길에서 최종 구역 대신 고를 수 있는 마지막 구역 (히든 보스).
## 세계 파일의 hidden := {"after": 먼저 쓰러뜨려야 하는 보스 id (또는 그 배열), "sway": 이번 판에 지나오지 않아야 하는 세계 id}.
## "after_n": 그 보스를 쓰러뜨린 횟수(없으면 1. 균열의 우로보로스는 니힐 8번)
## 새 히든 보스도 같은 규칙(그 세계를 지나오지 않은 판에, 그 갈래가 흔들린다)으로 세계 파일을 하나 더 넣으면 된다.
static func hidden_worlds() -> Array:
	return all_worlds().filter(func(w): return w.final and w.get("hidden") and not w.get("wip"))

## 이번 판 갈림길에 나오는 히든 세계들. 코옵·보스 러시면 조건 없이 전부 (확정).
## "rush_only": true 인 세계(와카모)는 보스 러시에서만 나온다
static func hidden_open(save_d: Dictionary, run_worlds: Dictionary, coop: bool, rush := false) -> Array:
	return hidden_worlds().filter(func(w):
		var h: Dictionary = w.hidden
		if h.get("rush_only", false): return rush
		if coop or rush: return true
		# after 는 보스 id 하나 또는 여럿(전부 after_n 번 이상. 시페르비아는 아스모·니힐 각 1번)
		var afters: Array = h.after if h.after is Array else [h.after]
		for a in afters:
			if int(save_d.get("codex", {}).get(a, {}).get("down", 0)) < int(h.get("after_n", 1)): return false
		return not run_worlds.has(h.sway))

## 세계의 구역 보스들. 세계 파일의 boss 와 more_bosses(있으면). 구역마다 이 중 하나가 무작위로 나온다
static func zone_bosses(w) -> Array:
	var r: Array = [w.boss]
	var mb = w.get("more_bosses")
	if mb != null: r.append_array(mb)
	return r

## 세계에서 id 로 보스 정의 찾기 (구역 보스·중간보스). 없으면 첫 구역 보스
static func boss_def(w, id: String) -> Dictionary:
	for d in zone_bosses(w):
		if d.id == id: return d
	var ms = w.get("midbosses")
	if ms != null:
		for m in ms:
			if m.id == id: return m
	return w.boss

## 세계의 보스 전부 (구역 보스 + 중간보스). 그림을 미리 불러 둘 때 쓴다
static func boss_ids(w) -> Array:
	var r: Array = zone_bosses(w).map(func(d): return d.id)
	var ms = w.get("midbosses")
	if ms != null:
		for m in ms: r.append(m.id)
	return r

## 도감에 싣는 보스 차례: [{def, world, kind("zone"·"mid"·"final"·"hidden")}, …]. 세계 차례대로 구역 보스 → 중간보스 둘, 그다음 최종보스, 맨 끝에 히든 보스
static func codex_entries() -> Array:
	var out: Array = []
	var fin = null
	var hid: Array = []
	for w in all_worlds():
		if w.get("wip"): continue
		if w.final:
			if w.get("hidden"): hid.append(w)
			else: fin = w
			continue
		for d in zone_bosses(w): out.append({"def": d, "world": w, "kind": "zone"})
		var ms = w.get("midbosses")
		if ms != null:
			for m in ms: out.append({"def": m, "world": w, "kind": "mid"})
	if fin: out.append({"def": fin.boss, "world": fin, "kind": "final"})
	for w in hid: out.append({"def": w.boss, "world": w, "kind": "hidden"})
	return out

static var _codex_text = null

## 도감 글 (game/content/codex.json): 보스 id → {intro, phases[], low?}, "_dims" → 세계 id → 니힐이 그 차원을 열었을 때
static func codex_text() -> Dictionary:
	if _codex_text == null:
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://game/content/codex.json"))
		_codex_text = j if j is Dictionary else {}
	return _codex_text

static func world(id: String):
	for w in all_worlds():
		if w.id == id: return w

## 그 캐릭터의 고향 세계. 표에 없으면 균열의 근원
static func home(cid: String):
	var w = world(HOME.get(cid, "rift"))
	return w if w != null else final_world()

static func characters() -> Array:
	_load()
	return _chars

## id 로 캐릭터를 찾는다. "marin#2" 처럼 쓰면 두 번째 전투 방식 (코옵 시작 신호·측정 스크립트)
static func character(id: String):
	var second: bool = id.ends_with("#2")
	if second: id = id.trim_suffix("#2")
	for c in characters():
		if c.id == id: return _forms.get(id, c) if second else c

## 두 번째 전투 방식의 정의 (없으면 null)
static func second(id: String):
	_load()
	return _forms.get(id)

## 저장에서 고른 방식의 정의. 사지 않았거나 없으면 첫 번째
static func formed(save_d: Dictionary, c):
	if c == null or not _forms.has(c.id): return c
	return _forms[c.id] if int(save_d.get("form", {}).get(c.id, 1)) == 2 and save_d.get("forms", []).has(c.id) else character(c.id)

## 코옵으로 보낼 캐릭터 글자: 두 번째 방식이면 "id#2"
static func form_key(save_d: Dictionary, id: String) -> String:
	var c = formed(save_d, character(id))
	return id + "#2" if c != null and c.get("form") == 2 else id

## 두 번째 방식을 여는 조건: 이 캐릭터로 쓰러뜨린 서로 다른 최종보스(히든 보스 포함) 수
static func form_wins(save_d: Dictionary, id: String) -> int:
	var n := 0
	for w in all_worlds():
		if w.final and save_d.get("codex", {}).get(w.boss.id, {}).get("by", []).has(id): n += 1
	return n

## 보스였던 캐릭터: 그 보스를 한 번이라도 쓰러뜨려야(아무 캐릭터로, 코옵도 인정) 차원석으로 살 수 있다 (캐릭터 스크립트의 unlock_boss)
## unlock_all := [보스 id, …] 이면 그 보스들을 모두 한 번 이상 쓰러뜨려야 한다(여러 판에 걸쳐 쌓인다. 우로보로스: 용의 둥지의 모든 보스)
static func unlock_ready(save_d: Dictionary, c) -> bool:
	return unlock_left(save_d, c).is_empty()

## 해금까지 아직 쓰러뜨리지 않은 보스 id 들 (없으면 빈 배열)
static func unlock_left(save_d: Dictionary, c) -> Array:
	var need: Array = []
	var b = c.get("unlock_boss")
	if b != null and b != "": need.append(b)
	var all = c.get("unlock_all")
	if all != null: need.append_array(all)
	return need.filter(func(id): return int(save_d.get("codex", {}).get(id, {}).get("down", 0)) <= 0)

## 모든 세계에서 id 로 보스 정의 찾기 (없으면 null)
## 보스 러시가 열렸나: 니힐을 한 번 쓰러뜨렸거나 /unlock all·/unlock 러시 를 썼다
static func rush_open(d: Dictionary) -> bool:
	return bool(d.get("codex_all", false)) or bool(d.get("rush_open", false)) or int(d.codex.get("nihil", {}).get("down", 0)) >= 1

static func find_boss(id: String):
	for w in all_worlds():
		for d in zone_bosses(w):
			if d.id == id: return d
		var ms = w.get("midbosses")
		if ms != null:
			for m in ms:
				if m.id == id: return m
	return null

## 해금이 필요한 캐릭터인가 (캐릭터 스크립트에 unlock := true). 기본 캐릭터는 처음부터 쓸 수 있다.
static func locked(save_d: Dictionary, c) -> bool:
	return c.get("unlock") == true and not save_d.unlocked.has(c.id)

## 무작위 고르기: 쓸 수 있는(해금한) 캐릭터 중 지금 캐릭터(cur)가 아닌 하나. 하나뿐이면 null.
## 화면에서 고르는 것이라 판의 시드(g.rng)와 상관없다
static func random_char(save_d: Dictionary, cur: String):
	var all: Array = characters().filter(func(c): return c.id != cur and not locked(save_d, c))
	return null if all.is_empty() else all[randi() % all.size()]

static func price(c) -> int:
	var p = c.get("price")
	if p != null: return int(p)
	return C.BOSS_UNLOCK_PRICE if c.get("unlock_boss") or c.get("unlock_all") else C.UNLOCK_PRICE

## 해금할 수 있는 모든 것의 id (콘솔의 /unlock all).
static func lockables() -> Array:
	var out: Array = []
	for c in characters():
		if c.get("unlock") == true: out.append(c.id)
	return out

static func common_upgrades() -> Array:
	return Common.list()

## 구역 하나에 쓸 웨이브 이름 목록 (배치는 waves.gd). wid 는 그 구역의 세계 id
static func pick_waves(rng: RandomNumberGenerator, wid: String, count: int) -> Array:
	return Waves.pick(rng, count, wid)
