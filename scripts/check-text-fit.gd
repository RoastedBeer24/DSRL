# 글자 넘침 점검: 보스·세계·캐릭터·강화의 이름과 설명이 그 글자가 들어갈 칸보다 넓은지 실제 글꼴로 잰다.
# 콘텐츠(보스·세계·캐릭터·강화)를 추가하거나 화면 배치를 바꾼 뒤 돌린다. 칸 폭은 각 화면 코드의 배치를 옮겨 적었다.
#   godot --headless --path . -s scripts/check-text-fit.gd
# 넘치는 것이 없으면 "넘침 0" 만 찍는다
extends SceneTree

const C = preload("res://game/core/cfg.gd")
const UI = preload("res://game/core/ui.gd")
const Content = preload("res://game/content/index.gd")
const Deck = preload("res://game/content/deck.gd")
const Loot = preload("res://game/content/loot.gd")
const Shop = preload("res://game/content/shop.gd")
const Story = preload("res://game/core/story.gd")
const Inp = preload("res://game/core/inp.gd")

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
	for c in _defs():
		chk("미리보기 캐릭터·시간", "%s · %.0f초" % [c.name, 999.0], "s", 110.0)
	# 강화 카드 (upgrade.gd): 폭 254, 높이 80(넉 장일 때), 설명은 33 에서 시작해 줄마다 12(진화 재료의 석 줄은 11). 진화 재료면 아래 16 을 안내 줄이 쓴다
	var ups: Array = Content.common_upgrades() + Deck.common_extras()
	for c in _defs():
		var own: Array = c.upgrades() + Deck.own_extras(c)
		_evo_lines(Content.common_upgrades() + Deck.common_extras() + own)
		ups += own
	ups += Loot.list()
	var mats := {}
	for u in ups:
		for id in u.get("evo", []): mats[id] = true
	for u in ups:
		chk("강화 이름", u.name, "m", 238.0)
		for lv in range(1, int(u.max) + 1):
			var tag: String = "%d단계 → %d단계" % [lv - 1, lv] if lv > 1 else "바로 적용"
			if ui.width(u.branch, "s") + ui.width(tag, "s") + 8.0 > 238.0: bad.append("강화 갈래+단계: %s %s" % [u.id, u.branch])
			var n: int = ui.wrap(u.desc.call(lv), 238.0, "s").count("\n") + 1
			if 33 + n * (11 if mats.has(u.id) and n > 2 else 12) > (80 - 14 if mats.has(u.id) else 80 - 3): bad.append("강화 설명 %s %d단계: %d줄" % [u.id, lv, n])
	# 상점 (scenes/shop.gd): 카드 폭 254. 스킨 카드 글자 칸 130(이름은 보통, 넘치면 작은 글씨),
	# 세트 배너 이름 150, 잠김 까닭 172, 아래 안내 줄 258
	for it in Shop.all():
		if it.kind == "bundle":
			chk("상점 세트 이름", it.name, ui.fit(it.name, 150.0, ["m", "s"]), 150.0)
		else:
			chk("상점 상품 이름", it.name, ui.fit(it.name, 130.0, ["m", "s"]), 130.0)
			var ch = Content.character(str(it.get("char", "")))
			if ch:
				var why: String = "%s%s 먼저 해금하세요" % [ch.name, Shop.josa(ch.name, "을", "를")]
				chk("상점 잠김 까닭", why, "s", 172.0)
				chk("상점 안내 줄", "누르면 %s에게 입힙니다" % ch.name, "s", 258.0)
		chk("상점 알림", "%s 구매! 장착했습니다" % it.name, "s", 258.0)
		chk("상점 알림", "%s 장착!" % it.name, "s", 258.0)
	# 버스트 컷인 (scenes/cutin.gd): 버스트 이름은 128 안(큰 글씨, 넘치면 보통)
	for c in _defs():
		var bn: String = Shop.burst_name(c)
		chk("컷인 버스트 이름", bn, ui.fit(bn, 128.0, ["l", "m"]), 128.0)
	_lab()
	_screens()
	for b in bad: print(b)
	print("넘침 %d" % bad.size())
	Content.release()
	quit()

## 캐릭터 정의 전부 (두 번째 전투 방식 포함)
func _defs() -> Array:
	var out: Array = Content.characters().duplicate()
	for id in Content.FORM_SCRIPTS: out.append(Content.second(id))
	return out

## 시험장 (scenes/lab.gd): 카드 이름은 단계 칸 앞까지, 머리 줄 한 줄, 효과는 재료 줄까지 네 줄
func _lab() -> void:
	for ch in _defs():
		var all: Array = Deck.every(ch) + Loot.list()
		for u in all:
			if u.get("instant", false): continue
			chk("시험장 카드 이름", u.name, "s", 200.0)
			chk("시험장 카드 머리", "%s  ·  %s" % [u.get("branch", ""), u.name], "s", C.W - 32.0)
			for lv in range(1, int(u.max) + 1):
				var ds: String = str(u.desc.call(lv))
				if u.has("evo"): ds += "\n재료: " + " + ".join(u.evo.map(func(m): return all.filter(func(v): return v.id == m)[0].name)) + " (함께 채워짐)"
				if ui.wrap(ds, C.W - 32, "s").count("\n") > 3: bad.append("시험장 카드 설명 다섯 줄 이상: %s %s %d" % [ch.name, u.name, lv])

## 진화 안내 줄 "★ 처형: 날 선 기운 2/3 + 마무리 0/1  >" 이 카드 폭 안인지
func _evo_lines(l: Array) -> void:
	for v in l:
		if not v.has("evo"): continue
		var ms: Array = []
		for id in v.evo:
			for u in l:
				if u.id == id: ms.append("%s %d/%d" % [u.name, u.max, u.max])
		if ms.size() != 2: bad.append("진화 재료를 못 찾음: " + v.id)
		var el: String = "★ %s: %s" % [v.name, " + ".join(ms)]
		if ui.width(el, "s") > 228.0: chk("진화 안내 줄", el.replace(" + ", "+").replace(": ", ":"), "s", 240.0)

## 화면별 점검: 결과·제목·정보창·강화·대화·HUD·설정·로비. 칸 폭은 각 화면 코드의 배치를 옮겨 적었다
func _screens() -> void:
	var chars: Array = _defs()
	var ups: Array = Content.common_upgrades() + Deck.common_extras()
	for c in chars: ups += c.upgrades() + Deck.own_extras(c)
	var longest_up := ""
	for u in ups:
		if ui.width(u.name, "s") > ui.width(longest_up, "s"): longest_up = u.name
	for c in chars:
		# 결과 (result.gd): 대사는 폭 C.W-24 작은 글씨로 감싸고 3줄까지
		for q in [c.quotes.win, c.quotes.lose]:
			var n: int = ui.wrap(q, C.W - 24.0, "s").count("\n") + 1
			if n > 3: bad.append("결과 대사 %d줄: %s" % [n, q])
		# 제목 (title.gd): '칭호  이름' 보통 글씨 한 줄, 잠김 메뉴 단추(폭 160), 해금 안내
		chk("제목 칭호·이름", "%s  %s" % [c.title, c.name], "m", C.W - 8.0)
		var need: String = str(c.get("unlock_boss")) if c.get("unlock_boss") else ""
		if need != "":
			var bd = Content.find_boss(need)
			var bn: String = bd.name if bd != null else need
			chk("제목 해금 단추", "%s 격파 후 해금" % bn, "m", 152.0)
			chk("제목 해금 안내", "%s%s 한 번 쓰러뜨리면 해금할 수 있습니다" % [bn, Shop.josa(bn, "을", "를")], "s", C.W - 8.0)
		chk("제목 해금 단추", "해금하기 (차원석 %d)" % Content.price(c), "m", 152.0)
		chk("제목 해금 안내", "한 번 더 누르면 차원석 %d 개로 해금합니다" % Content.price(c), "s", C.W - 8.0)
		# 캐릭터 정보창 (charinfo.gd): 칭호·이름은 x 122 부터 상자 안(오른쪽 끝 252)
		chk("정보창 칭호", c.title, "s", 130.0)
		chk("정보창 이름", c.name, ui.fit(c.name, 130.0, ["l", "m"]), 130.0)
		for sk in c.info.skills: chk("정보창 기술 이름", sk[0], "s", C.W - 46.0)
		# 상점: 스킨 해제 알림
		chk("상점 알림", "%s%s 기본 모습으로 되돌렸습니다" % [c.name, Shop.josa(c.name, "을", "를")], "s", C.W - 12.0)
		# 강화 화면 머리 상자 이름
		chk("강화 화면 이름", c.name, "s", C.W - 132.0)
		# 대화 (dialogue.gd): 보통 글씨 폭 C.W-32 로 4줄, 넘치면 작은 글씨 5줄까지
		for bid in _story_bosses(c.id):
			for k in Story.REACTS:   # 싸움 중의 반응 (hud.gd 한마디 상자): 두 줄까지
				for l in Story.react(c.id, bid, k):
					if ui.wrap(l.text, C.W - 88.0, "s").count("\n") > 1: bad.append("반응 %s: 세 줄 이상" % l.id)
			for sc in _story_scenes(c.id, bid):
				var all: Array = Story.lines(c.id, bid, sc)
				for k in Story.met_any(c.id, bid): all += Story.lines(c.id, bid, sc, [k])   # 어떤 보스를 먼저 쓰러뜨린 판의 대사까지
				for l in all:
					var n: int = ui.wrap(l.text, C.W - 32.0, "m").count("\n") + 1
					if n > 4:
						var ns: int = ui.wrap(l.text, C.W - 32.0, "s").count("\n") + 1
						if ns > 5: bad.append("대화 %s: 작은 글씨로도 %d줄" % [l.id, ns])
		# 구역 시작 한마디 (hud.gd): 상자가 줄 수에 맞춰 자라므로 줄 수만 본다 (상자 130 + 22 + 줄마다 15 가 화면 아래 버스트 게이지 위)
		var zs: Dictionary = Story._doc(c.id).get("_zones", {})
		for wid in zs:
			if zs[wid] is Dictionary:
				var n: int = ui.wrap(str(zs[wid].get("text", "")), C.W - 160.0, "m").count("\n") + 1
				if n > 6: bad.append("구역 한마디 %s %s: %d줄" % [c.id, wid, n])
				continue
			# 구역 입장 대화는 대화 상자와 같은 기준
			for l in Story.zone_lines(c.id, wid): _fit_talk(l)
		for last in Story.ending_bosses(c.id):
			for s in Story.ending_all(c.id, last):
				chk("후일담 작은 글 %s" % s.id, s.cap, "s", C.W - 20.0)
				for l in s.lines: _fit_talk(l)
	# 결과: 고른 강화 (4구역 × 2번을 가장 긴 이름으로) 가 단추 위까지
	var picks: Array = []
	for i in 8: picks.append(longest_up)
	var pn: int = ui.wrap(" · ".join(picks), C.W - 40.0, "s").count("\n") + 1
	if pn > 5: bad.append("결과 고른 강화 %d줄 (5줄까지, 넘치면 …로 줄인다)" % pn)
	# 강화 카드: 실제 꼬리표
	for u in ups:
		for tag in ["공용", "새 강화", "바로 적용", "%d단계 → %d단계" % [int(u.max) - 1, int(u.max)]]:
			if ui.width(u.branch, "s") + ui.width(tag, "s") + 8.0 > 238.0: bad.append("강화 갈래+꼬리표: %s %s %s" % [u.id, u.branch, tag])
	# HUD: 보스 페이즈 한마디 상자 이름, 중간보스 이름표 (codex 항목에서 이미 봄)
	# 설정 (settings.gd): 이름표(x 16) 와 오른쪽 값(C.W-16 에 오른쪽 맞춤) 사이 8 이상
	var setting_rows := [
		["터치 이동", ["◀ 조이스틱 ▶", "◀ 끌어서 이동 ▶"]], ["화면 맞춤", ["◀ 자동 ▶", "◀ 정수 배율 ▶", "◀ 꽉 채우기 ▶"]],
		["빛 번짐", ["◀ 약하게 ▶", "◀ 보통 ▶", "◀ 강하게 ▶"]], ["글자 속도", ["◀ 느리게 ▶", "◀ 빠르게 ▶"]],
		["이름 (같이 하기)", ["가나다라마바사아자차"]], ["두 번 눌러 버스트", ["켬"]], ["본 대화 건너뛰기", ["켬"]], ["초당 프레임 표시", ["켬"]],
	]
	for r in setting_rows:
		for v in r[1]:
			if ui.width(r[0], "m") + ui.width(v, "m") + 8.0 > C.W - 32.0: bad.append("설정 줄: %s / %s" % [r[0], v])
	for l in ["전체 음량", "조이스틱 감도", "조이스틱 크기", "터치 이동 감도", "쓸기 감도"]: chk("설정 막대 이름", l, "m", 108.0)
	for l in ["저속(집중)", "일시정지"]: chk("설정 키 이름", l, "m", 130.0)
	for l in ["▶ 진행 초기화 (차원석·해금·스킨·기록)", "▶ 설정까지 전부 초기화", "▶ 키 설정 기본값으로"]: chk("설정 실행 줄", l, "m", C.W - 32.0)
	# 키 이름 칸 52 (작은 글씨)
	var kc: Array = [KEY_BACKSPACE, KEY_INSERT, KEY_DELETE, KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK,
		KEY_PRINT, KEY_PAUSE, KEY_MENU, KEY_KP_MULTIPLY, KEY_KP_SUBTRACT, KEY_KP_ADD, KEY_KP_DIVIDE, KEY_KP_PERIOD, KEY_KP_ENTER, KEY_META, KEY_BRACKETLEFT, KEY_SEMICOLON, KEY_APOSTROPHE]
	for k in range(KEY_F1, KEY_F12 + 1): kc.append(k)
	for k in range(KEY_KP_0, KEY_KP_9 + 1): kc.append(k)
	for k in kc: chk("설정 키 칸", Inp.key_name(k), "s", 48.0)
	# 로비 (lobby.gd): 이름은 10자까지. 방 줄 단추 폭 C.W-40, 요청 상자, 거절 단추 폭 180
	var nm := "가나다라마바사아자차"
	var room_s: String = "%s 님의 방  (60초 뒤)" % nm
	chk("로비 방 줄", room_s, ui.fit(room_s, C.W - 48.0, ["m", "s"]), C.W - 48.0)
	chk("로비 요청", "%s 님이" % nm, "m", C.W - 48.0)
	chk("로비 연결", "%s 님과 연결됐습니다" % nm, "m", C.W - 8.0)
	chk("로비 거절 단추", "거절 (1분간 다시 요청 못 함)", "s", 172.0)
	for c in chars: chk("로비 내 캐릭터", "내 캐릭터  %s" % c.name, "s", C.W - 8.0)
	# 같이 하기 머리 위 이름 (hud.gd): 기체 위에 가운데 맞춤. 화면 끝에서 잘리지 않게 밀어 넣는다 (폭만 본다)
	chk("HUD 코옵 이름", nm, "s", C.W - 8.0)
	# 일시정지·알림
	chk("일시정지 안내", "같이 하는 중에는 멈추지 않습니다", "s", C.W - 8.0)
	chk("HUD 알림", "상대가 나갔습니다. 혼자 이어 갑니다.", "s", C.W - 8.0)

## 대화 상자 한 줄: 보통 글씨 4줄, 넘치면 작은 글씨 5줄까지
func _fit_talk(l: Dictionary) -> void:
	var n: int = ui.wrap(l.text, C.W - 32.0, "m").count("\n") + 1
	if n > 4 and ui.wrap(l.text, C.W - 32.0, "s").count("\n") + 1 > 5: bad.append("대화 %s: 작은 글씨로도 넘침" % l.id)

func _story_bosses(cid: String) -> Array:
	return Story._doc(cid).keys().filter(func(k): return not str(k).begins_with("_"))

func _story_scenes(cid: String, bid: String) -> Array:
	var b = Story._doc(cid).get(bid, {})
	if not b is Dictionary: return []
	var out: Array = ["meet", "defeat"]
	for i in b.get("shift", []).size(): out.append("shift%d" % (i + 1))
	return out
