# 글자 넘침 점검: 보스·세계·캐릭터·강화의 이름과 설명이 그 글자가 들어갈 칸보다 넓은지 실제 글꼴로 잰다.
# 콘텐츠(보스·세계·캐릭터·강화)를 추가하거나 화면 배치를 바꾼 뒤 돌린다. 칸 폭은 각 화면 코드의 배치를 옮겨 적었다.
#   godot --headless --path . -s scripts/check-text-fit.gd
# 넘치는 것이 없으면 "넘침 0" 만 찍는다
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const UI = preload("res://game/core/ui.gd")
const Content = preload("res://game/content/index.gd")
const Shop = preload("res://game/content/shop.gd")

var ui
var bad: Array = []

func chk(where: String, s: String, size: String, room: float) -> void:
	var w: float = ui.width(s, size)
	if w > room: bad.append("%s: [%s] %.0f > %.0f" % [where, s, w, room])

func _init() -> void:
	ui = UI.new()
	ui.load_fonts()
	var tx: Dictionary = Content.codex_text()
	for en in Content.codex_entries():
		var d: Dictionary = en.def
		# 도감 상세 (codex_entry.gd): 이름은 큰 글씨, 넘치면 보통 글씨
		chk("도감 상세 이름", d.name, ui.fit(d.name, 132.0, ["l", "m"]), 132.0)
		chk("도감 상세 칭호", d.title, "s", 132.0)
		chk("도감 상세 세계", en.world.name, "s", 132.0)
		# 도감 카드 (codex.gd): 넘치면 두 줄
		for ln in ui.wrap(d.name, 72.0, "s").split("\n"): chk("도감 카드 이름", ln, "s", 72.0)
		if ui.wrap(d.name, 72.0, "s").count("\n") > 1: bad.append("도감 카드 이름 세 줄 이상: " + d.name)
		var names: Array = d.get("phase_names", [])
		var pn := 0.0
		for i in names.size():
			chk("도감 본문 페이즈", "%d  %s" % [i + 1, names[i]], "s", 232.0)
			chk("미리보기 위 페이즈", "%d/%d  %s" % [i + 1, names.size(), names[i]], "s", 150.0)
			pn = max(pn, ui.width(names[i], "s"))
		var lo: String = tx.get(d.id, {}).get("low", "")
		if lo != "": chk("미리보기 위 바닥", "바닥 · " + lo.split(":")[0], "s", 150.0)
		chk("미리보기 위 이름", d.name, "s", 150.0)
		# 플레이 HUD: 왼쪽 '칭호  이름', 오른쪽 페이즈 이름
		var top: String = "%s  %s" % [d.title, d.name]
		if ui.width(top, "s") + pn + 8.0 > C.W - 20.0: bad.append("HUD 보스 줄: [%s] + 페이즈 이름 %.0f" % [top, pn])
		if en.kind == "mid":
			chk("중간보스 이름표 이름", d.name, "m", 168.0)
			chk("중간보스 이름표 칭호", d.title, "s", 168.0)
	for w in Content.all_worlds():
		# 구역 시작 배너 (hud.gd): 큰 글씨, 넘치면 보통 글씨
		chk("구역 배너", w.name, ui.fit(w.name, C.W - 20.0, ["l", "m"]), C.W - 20.0)
		var nh = w.get("nihil")
		if nh:
			chk("니힐 차원 이름", nh.name, "l", C.W - 20.0)
			chk("미리보기 차원 버튼", "차원 · " + nh.name, "s", 112.0)
	for c in Content.characters():
		chk("미리보기 캐릭터·시간", "%s · %.0f초" % [c.name, 999.0], "s", 110.0)
	# 강화 카드 (upgrade.gd): 폭 254, 높이 84, 설명은 42 에서 시작해 줄마다 13
	var ups: Array = Content.common_upgrades().duplicate()
	for c in Content.characters(): ups += c.upgrades()
	for u in ups:
		chk("강화 이름", u.name, "m", 238.0)
		for lv in range(1, int(u.max) + 1):
			var tag: String = "%d단계 → %d단계" % [lv - 1, lv] if lv > 1 else "바로 적용"
			if ui.width(u.branch, "s") + ui.width(tag, "s") + 8.0 > 238.0: bad.append("강화 갈래+단계: %s %s" % [u.id, u.branch])
			var n: int = ui.wrap(u.desc.call(lv), 238.0, "s").count("\n") + 1
			if 42 + (n - 1) * 13 + 10 > 84 - 3: bad.append("강화 설명 %s %d단계: %d줄" % [u.id, lv, n])
	# 상점 (scenes/shop.gd): 카드 폭 254. 스킨 카드 글자 칸 130(이름은 보통, 넘치면 작은 글씨·소개는 세 줄까지),
	# 세트 배너 이름 150, 소개 168(단추 왼쪽), 잠김 까닭 172, 아래 안내 줄 258
	for it in Shop.all():
		if it.kind == "bundle":
			chk("상점 세트 이름", it.name, ui.fit(it.name, 150.0, ["m", "s"]), 150.0)
			chk("상점 세트 소개", it.get("desc", ""), "s", 168.0)
		else:
			chk("상점 상품 이름", it.name, ui.fit(it.name, 130.0, ["m", "s"]), 130.0)
			if ui.wrap(str(it.get("desc", "")), 130.0, "s").count("\n") > 2: bad.append("상점 상품 소개 네 줄 이상: " + it.id)
			var ch = Content.character(str(it.get("char", "")))
			if ch:
				var why: String = "%s%s 먼저 해금하세요" % [ch.name, Shop.josa(ch.name, "을", "를")]
				chk("상점 잠김 까닭", why, "s", 172.0)
				chk("상점 안내 줄", "누르면 %s에게 입힙니다" % ch.name, "s", 258.0)
		chk("상점 알림", "%s 구매! 장착했습니다" % it.name, "s", 258.0)
		chk("상점 알림", "%s 장착!" % it.name, "s", 258.0)
	# 버스트 컷인 (scenes/cutin.gd): 버스트 이름은 128 안(큰 글씨, 넘치면 보통)
	for c in Content.characters():
		var bn: String = Shop.burst_name(c)
		chk("컷인 버스트 이름", bn, ui.fit(bn, 128.0, ["l", "m"]), 128.0)
	for b in bad: print(b)
	print("넘침 %d" % bad.size())
	quit()
