# 아스모 — 금서의 악마 (보스였던 캐릭터). 별의 도서관의 두 번째 구역 보스. 금서에 봉인돼 있던 원초의 악마, 색욕.
# 키트: 하트 잉크 글자(자홍·보라 하트가 맺혀 적을 쫓는다) /
#       번식하는 잉크(마도서에서 잉크 덩이를 포물선으로 던져 적 발밑에 웅덩이. 웅덩이(최대 4)는 가장 큰 웅덩이 쪽으로 끌려가 붙으면 하나로 합쳐져 커진다. 웅덩이 위 적에게 지속 피해) /
#       책장 순간이동(책장 속으로 스며들어 사라졌다가 도착점에서 책장이 흩날리며 나타난다. 흩날린 책장이 둘레 적에게 피해) /
#       버스트 '전면 검열'(검열 띠가 가로·세로를 번갈아 화면을 가른다. 띠에 걸린 적 탄을 지우고 적을 치며, 띠가 걷히면 가려졌던 글자가 새어 나와 적을 쫓는다.
#       끝에 하트 도장이 찍히며 화면의 적을 모두 친다).
# 보스 때의 기술을 살렸다: 번식하는 잉크 웅덩이 → 보조, 하트 낙인 → 기본 카드 '하트 낙인', 검열 띠 → 버스트·기본 변형 '검열 낙서',
#       사상 전파 책장 → 대시, 유혹의 눈짓(입맞춤) → 기본 변형 '연애편지'.
# 그림말은 보스 아스모(worlds/asmo.gd)의 정적 그리기 함수(_blob 웅덩이 윤곽, _band 검열 띠, _mini_heart 하트)를 빌려 쓰고 색은 플레이어 쪽(옅은 분홍 테, 반투명 먹빛)으로 바꾼다.
# 구운 이펙트는 보스의 asmo-ink(웅덩이 물보라)·asmo-brand(하트 낙인)·asmo-kiss(입맞춤)·asmo-tome(사슬 마도서)를 다시 쓴다.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다).
# 캐릭터 update 는 양쪽 화면에서 돈다: 웅덩이·띠는 양쪽이 같은 규칙(적 위치와 셈)으로 굴리고, 피해·느림·취약은 g.hurt·g.slow·g.vuln 이 호스트에서만 준다.
# 무작위는 쓰지 않는다 (웅덩이 모임·합침은 목록 순서와 크기로만 정한다).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const AB = preload("res://game/content/worlds/asmo.gd")   # 보스 아스모: 그리기 함수만 빌린다 (읽기 전용)
const UP := -PI / 2.0
const MAG := Color("ff5fd0")      # 자홍 (캐릭터 색)
const PINK := Color("ff9ae4")     # 플레이어 쪽 테 (보스 웅덩이보다 옅고 밝게)
const INK := Color("a070ff")      # 보라 잉크
const DEEP := Color("1a0a26")     # 먹빛
const PLUM := Color("3a1656")
const BLUSH := Color("ffd8f4")

var id := "asmo"
var name := "아스모"
var title := "금서의 악마"
var asset := "asmo"            # assets/characters/asmo-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/asmo-portrait-*)
var color := Color("ff5fd0")
var unlock := true
var unlock_boss := "asmo"      # 보스 아스모를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "asmo"          # 혼자 할 때 보스 아스모가 나오지 않는다 (도서관에는 다른 구역 보스가 나온다)
var burst_name := "전면 검열"
# 대화 표정: 보스 초상화는 base·cold·lewd·pout·flustered 다섯뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
# (웃음·자신만만·장난 → lewd, 부드러움·졸림 → base, 슬픔·지침 → pout, 화·진지 → cold, 놀람·당황·아픔 → flustered)
var face_alias := {"smile": "lewd", "laugh": "lewd", "grin": "lewd", "smug": "lewd", "smirk": "lewd", "wry": "lewd", "proud": "lewd",
	"soft": "base", "yawn": "base", "sad": "pout", "cry": "pout", "teary": "pout", "sorrow": "pout", "weary": "pout",
	"angry": "cold", "serious": "cold", "stern": "cold", "resolute": "cold",
	"surprised": "flustered", "shock": "flustered", "shy": "flustered", "damaged": "flustered"}
# 대시: 책장 속으로 스며들었다가 도착점에서 책장이 흩날리며 나타나는 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}

# ── 기본 공격: 하트 잉크 글자. gap 초마다 마도서 둘레(좌우 번갈아 ±side)에서 하나. sp0 으로 떠올라 hot 초 뒤 acc 로 sp 까지,
#    turn0 → turn 으로 쫓는다. 좌우로 ±spread 벌어진다(저속이면 focus) (임시값)
const GLY := {"gap": 0.11, "dmg": 7.0, "sp0": 120.0, "sp": 430.0, "acc": 1700.0, "turn0": 2.0, "turn": 7.0, "hot": 0.08,
	"side": 7.0, "y": 18.0, "spread": 0.3, "focus": 0.08, "range": 340.0, "life": 2.2}
# ── 보조: 번식하는 잉크. every 초마다 사거리 range 안의 가장 가까운 적 발밑으로 잉크 덩이를 던진다(fly 초 동안 높이 arc 의 포물선).
#    떨어지면 반지름 r 의 웅덩이가 life 초 남는다(마지막 dry 초는 말라 가며 판정 없음). tick 초마다 웅덩이 위 적에게 dps × tick (한 적은 웅덩이 stack 개까지 겹친다).
#    웅덩이(날아가는 덩이·새끼 포함)가 cap 개면 던지지도 틔우지도 않는다 (임시값)
const THROW := {"every": 1.5, "range": 210.0, "fly": 0.42, "arc": 30.0, "r": 17.0, "life": 3.2, "dry": 0.35, "dps": 5.6, "tick": 0.25, "stack": 4, "cap": 4}
# 번짐: 가장 큰 웅덩이는 둘레(반지름 × r) 안의 가장 가까운 적 쪽으로 초당 sp 만큼 스며 간다 (임시값)
const CREEP := {"sp": 16.0, "r": 2.5}
# 모임: 나머지 웅덩이는 가장 큰 웅덩이 쪽으로 끌려간다(초당 sp × (큰 반지름 / 제 반지름), 최대 max). 가장자리끼리 touch 배 겹치면 하나로 합쳐진다:
#    넓이를 더한 크기(반지름 r_max 까지), 남은 시간은 긴 쪽 + add 초, 진하기(피해 겹)는 더한 만큼(stack 까지) (임시값)
const MERGE := {"sp": 22.0, "max": 60.0, "touch": 0.55, "add": 0.6, "r_max": 46.0, "wob": 0.35}
# ── 대시: 도착점에서 책장이 흩날리며 둘레 r 안 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const ARRIVE := {"r": 24.0, "dmg": 26.0, "pages": 10}
# ── 버스트 전면 검열 (임시값)
#   open 초 동안 머리 위에서 사슬 마도서가 열린다. 그 뒤 gap 초마다 검열 띠 한 줄(n 줄, 버스트 지속 배율로 늘어남)이 가로·세로를 번갈아 화면을 가른다.
#   띠는 warn 초 동안 칠해지고(예고, 판정 없음) life 초 켜진다: 켜질 때 띠(폭 w)에 걸린 적에게 dmg(띠마다 적마다 한 번), 켜진 동안 띠 위의 적 탄을 지운다.
#   띠 자리: 첫 두 줄은 가장 강한 적을 가로·세로로 지나고, 그다음은 off 만큼씩 벗어나 화면을 덮는다.
#   띠가 걷히면 글자 leak 개가 띠 양쪽으로 새어 나와 적을 쫓는다(하나 leak_dmg). 마지막 띠가 걷히고 stamp 초 뒤 하트 도장이 찍혀 화면의 적 모두 fin, 탄 모두 지움
const CENSOR := {"open": 0.45, "n": 6, "gap": 0.26, "warn": 0.3, "life": 0.45, "w": 20.0, "dmg": 60.0, "off": [0.0, 0.0, -62.0, 62.0, 62.0, -62.0, -124.0, 124.0, 124.0, -124.0],
	"leak": 5, "leak_dmg": 5.0, "stamp": 0.25, "fin": 90.0}

# ── 고유 강화 수치 (임시값)
const LETTER := {"gap": 0.5, "dmg": 21.5, "n": 3, "small": 4.5, "turn": 5.0}          # 연애편지: 맞으면 작은 하트 n 개로 터진다
const SCRIB := {"gap": 0.3, "dmg": 21.0, "pen": 2, "clear": 5.0, "turn": 3.0}         # 검열 낙서: 꿰뚫는 띠 조각, 닿은 탄을 지운다
const BRAND := {"need": [14, 12], "dmg": [9.0, 10.0], "keep": 3.0, "t": 2.5, "vuln": 0.05}   # 하트 낙인
const BREEDUP := {"cap": 2, "add_k": 2.0, "big": 1.25}                              # 번식: 최대 수 +cap, 합쳐질 때 늘어나는 시간 add_k 배 / 2단계 크기 big 배
const SPREADUP := {"every": 0.65}                                                    # 전파: 던지는 간격 배율 / 2단계 두 번째 덩이
const BUBBLE := {"every": 1.2, "dmg": 4.0, "range": 200.0}                           # 거품
const STICKY := {"k": 0.3, "t": 0.4}                                                 # 끈적한 잉크: 느림, 탄 지움
const MOREBAND := {"n": 2, "leak": 3}                                                # 삭제 지시
const REDACT := {"t": 1.5, "dps": 30.0}                                              # 먹칠: 띠가 더 남는다
const RUMOR := {"t": 3.0, "vuln": 0.1, "dmg_k": 1.5}                                 # 소문
const INKSTEP := {"k": 0.9}                                                          # 잉크 발자국: 대시 양끝 웅덩이 크기
const PAGEWIND := {"r_k": 1.4, "cd": 0.8}                                            # 책장 바람
const TATE := {"dmg": 47.0}                                                          # 세로쓰기(상점): 띠가 모두 세로로, 칠하기 시작할 때 기체가 있는 줄에. 띠 피해 (임시값)
const BLEED := {"k": [0.13, 0.24]}                                                   # 번진 글씨(상점): 잉크 웅덩이 위의 적에게 기본 공격 피해 (임시값)
const EVO := {"k": 0.8, "life": 1.6, "every": 0.5}                                   # 진화 금서의 번식: 낙인이 터진 자리 웅덩이 크기·남는 초, 웅덩이 위 낙인 간격

var stats := {"speed": 152.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"후후♡ 끝까지 다 읽었네? 이제 너도 나랑 같은 걸 알게 된 거야.\"", "lose": "\"아앙, 벌써 덮는 거야? …다음 장은 내 사서한테 읽어 달라고 할래♡\""}
var info := {
	"world": "별의 도서관 하늘",
	"intro": "별의 도서관 금서에 봉인돼 있던 원초의 악마, 색욕의 악마. 하늘이 갈라지던 밤 봉인이 풀려 나왔다. 문란하고 감정이 넘치며, 취미도 좋아하는 것도 \"아스트레아♡\". 자기를 이루는 앎을 남에게 옮겨 닮게 만들고 싶어 한다. 사랑하는 사서가 혼자 악마들을 찾아다니는 것을 보다 못해, 돕겠다며 먼저 나섰다.",
	"trait": "하트 잉크 글자가 꾸준히 적을 쫓는다. 가까이 다가가면 던진 잉크가 적 발밑에서 웅덩이가 되고, 웅덩이들이 하나로 모여 커지며 적을 녹인다.",
	"skills": [
		["기본 공격", "하트 잉크 글자. 마도서 둘레에 맺힌 자홍·보라 하트가 떠올라 적을 쫓는다."],
		["보조", "번식하는 잉크. 가까운 적 발밑으로 잉크 덩이를 던져 웅덩이를 만든다. 웅덩이(최대 4개)는 가장 큰 웅덩이 쪽으로 끌려가 붙으면 하나로 합쳐져 커지고(합쳐질 때마다 조금 더 남는다), 위에 선 적에게 계속 피해를 준다."],
		["버스트", "전면 검열. 검열 띠가 가로·세로를 번갈아 화면을 가르며 띠에 걸린 적을 치고 탄을 지운다. 띠가 걷히면 가려졌던 글자가 새어 나와 적을 쫓고, 끝에 하트 도장이 찍히며 화면의 적을 모두 친다."],
		["대시", "책장 순간이동. 책장 속으로 스며들어 사라졌다가 도착점에서 책장이 흩날리며 나타난다. 흩날린 책장이 둘레 적에게 피해를 준다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "loveletter", "branch": "기본 · 변형", "name": "연애편지", "max": 1, "cat": "atk", "excl": ["scribble"],
			"desc": func(_lv): return "%.1f초마다 하트 봉인 편지 하나(피해 %d). 맞으면 작은 하트 %d개로 터져 적을 쫓는다(하나 %.1f)." % [LETTER.gap, LETTER.dmg, LETTER.n, LETTER.small]},
		{"id": "scribble", "branch": "기본 · 변형", "name": "검열 낙서", "max": 1, "cat": "atk", "excl": ["loveletter"],
			"desc": func(_lv): return "%.1f초마다 검열 띠 조각 하나(피해 %.1f, 적 %d명 꿰뚫음). 지나가며 닿은 적 탄을 지운다." % [SCRIB.gap, SCRIB.dmg, SCRIB.pen + 1]},
		{"id": "heartbrand", "branch": "기본", "name": "하트 낙인", "max": 2, "cat": "atk",
			"desc": func(lv): return ("기본 공격이 맞힌 적에 하트 낙인이 쌓인다. %d개가 모이면 터지며 피해 %d." % [BRAND.need[0], BRAND.dmg[0]]) if lv == 1 \
				else "%d개면 터지고 피해 %d. 터진 적은 %.1f초 동안 받는 피해 +%d%%." % [BRAND.need[1], BRAND.dmg[1], BRAND.t, roundi(BRAND.vuln * 100.0)]},
		{"id": "breed", "branch": "보조", "name": "번식", "max": 2, "cat": "atk",
			"desc": func(lv): return "웅덩이 최대 수 +%d. 합쳐질 때 늘어나는 시간 %d배." % [BREEDUP.cap, roundi(BREEDUP.add_k)] if lv == 1 \
				else "웅덩이가 %d%% 커진다." % roundi((BREEDUP.big - 1.0) * 100.0)},
		{"id": "spread", "branch": "보조", "name": "전파", "max": 2, "cat": "atk",
			"desc": func(lv): return "잉크를 %d%% 더 자주 던진다." % roundi((1.0 / SPREADUP.every - 1.0) * 100.0) if lv == 1 \
				else "던질 때 다음으로 가까운 적에게도 덩이를 하나 더 던진다."},
		{"id": "bubble", "branch": "보조 · 변형", "name": "거품", "max": 1, "cat": "atk", "excl": ["sticky"],
			"desc": func(_lv): return "웅덩이가 %.1f초마다 거품을 터뜨려 잉크 방울이 적을 쫓는다(피해 %d)." % [BUBBLE.every, BUBBLE.dmg]},
		{"id": "sticky", "branch": "보조 · 변형", "name": "끈적한 잉크", "max": 1, "cat": "atk", "excl": ["bubble"],
			"desc": func(_lv): return "웅덩이 위 적은 %d%% 느려지고, 웅덩이에 들어온 적 탄은 잉크에 빠져 지워진다." % roundi(STICKY.k * 100.0)},
		{"id": "moreband", "branch": "버스트", "name": "삭제 지시", "max": 2, "cat": "atk",
			"desc": func(lv): return "검열 띠 +%d줄." % MOREBAND.n if lv == 1 \
				else "띠가 걷힐 때 새어 나오는 글자 +%d개." % MOREBAND.leak},
		{"id": "redact", "branch": "버스트 · 변형", "name": "먹칠", "max": 1, "cat": "atk", "excl": ["rumor", "asmo_tategaki"],
			"desc": func(_lv): return "띠가 %.1f초 더 남아 닿는 탄을 지우고, 띠 위의 적에게 초당 %d." % [REDACT.t, REDACT.dps]},
		{"id": "rumor", "branch": "버스트 · 변형", "name": "소문", "max": 1, "cat": "atk", "excl": ["redact", "asmo_tategaki"],
			"desc": func(_lv): return "새어 나온 글자 피해 +%d%%. 맞은 적은 %d초 동안 받는 피해 +%d%%." % [roundi((RUMOR.dmg_k - 1.0) * 100.0), RUMOR.t, roundi(RUMOR.vuln * 100.0)]},
		{"id": "inkstep", "branch": "대시 · 변형", "name": "잉크 발자국", "max": 1, "cat": "atk",
			"desc": func(_lv): return "사라진 자리와 나타난 자리에 잉크 웅덩이가 생긴다(최대 수와 따로)."},
		{"id": "pagewind", "branch": "대시", "name": "책장 바람", "max": 2, "cat": "util",
			"desc": func(lv): return "흩날리는 책장이 %.1f배 넓어지고 닿은 탄을 지운다(피한 것으로 센다)." % PAGEWIND.r_k if lv == 1 \
				else "대시 대기 시간 -%d%%." % roundi((1.0 - PAGEWIND.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= PAGEWIND.cd},
		# 진화: 하트 낙인 + 번식을 모두 최대로 모으면 나온다
		{"id": "evo_asmo", "branch": "진화", "name": "금서의 번식", "max": 1, "cat": "atk", "evo": ["heartbrand", "breed"],
			"desc": func(_lv): return "낙인이 터진 자리에 잉크 웅덩이가 생긴다. 웅덩이 위의 적에게 %.1f초마다 낙인이 하나씩 쌓인다." % EVO.every},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "asmo_tategaki", "branch": "버스트 · 변형", "name": "세로쓰기", "max": 1, "cat": "atk", "excl": ["redact", "rumor"],
			"desc": func(_lv): return "검열 띠가 모두 세로로, 그때 기체가 있는 줄에 그어진다. 대신 띠 피해 %d → %d." % [CENSOR.dmg, TATE.dmg]},
		{"id": "asmo_bleed", "branch": "기본", "name": "번진 글씨", "max": 2, "cat": "atk",
			"desc": func(lv): return ("잉크 웅덩이 위에 있는 적에게 기본 공격 피해 +%d%%." % roundi(BLEED.k[0] * 100.0)) if lv == 1 \
				else "웅덩이 위의 적에게 기본 공격 피해 +%d%% → +%d%%." % [roundi(BLEED.k[0] * 100.0), roundi(BLEED.k[1] * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 0, "n": 0, "th_cd": 0.6, "tick": 0.0, "blobs": [], "pools": [], "brands": {}, "cen": {},
		"shown": true, "pages": [], "pid": 0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_heart = func(c, s): _draw_heart(c, g, s)
	k.draw_letter = func(c, s): _draw_letter(c, g, s)
	k.draw_scrib = func(c, s): _draw_scrib(c, g, s)
	k.draw_drop = func(c, s): _draw_drop(c, s)
	k.draw_leak = func(c, s): _draw_leak(c, s)
	k.draw_sheet = func(c, s):
		var sh = fxs.get(s.fx)
		if sh == null: return
		D.fx_frame(c, sh, mini(int(s.t * sh.fps), sh.n - 1), s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.heart_hit = func(s, e): _heart_hit(g, p, s, e)
	k.letter_hit = func(s, e):
		_heart_hit(g, p, s, e)
		_vfx(g, p, "asmo-kiss", s.x, s.y, 0.6)
		for i in LETTER.n:
			_heart(g, p, s.x, s.y, UP + (i - (LETTER.n - 1) / 2.0) * 0.9, {"dmg": LETTER.small, "sc": 0.7, "child": true, "sp0": 90.0})
	k.leak_hit = func(_s, e): if p.up.rumor > 0: g.vuln(e, RUMOR.t, RUMOR.vuln)
	g.on("kill", func(e, _owner): k.brands.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = g.A.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

## 마도서 자리 (잉크 덩이가 떠나는 곳: 뒷모습 그림의 오른쪽 옆구리에 뜬 사슬 마도서)
func _tome(p) -> Vector2:
	return Vector2(p.x + 13.0, p.y - 8.0)

# ══ 기본 공격: 하트 잉크 글자
func _heart(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": GLY.sp0, "dmg": GLY.dmg, "r": 4.0, "turn": GLY.turn0, "range": GLY.range, "life": GLY.life,
		"trail_len": 3, "seed": k.n, "owner": p.idx, "src": "main", "hrt": true, "draw": k.draw_heart, "on_hit": k.heart_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

## 웅덩이 위에 있는 적인가 (판정은 _update_ink 와 같다)
func _inked(p, e) -> bool:
	for pl in p.kit.pools:
		if pl.t < pl.life - THROW.dry and Vector2(e.x - pl.x, e.y - pl.y).length() < pl.r * 0.9 + e.r * 0.5: return true
	return false

func _heart_hit(g, p, s: Dictionary, e) -> void:
	# 번진 글씨: 꿰뚫는 조각은 적마다 다시 본다 (d0 은 원래 피해)
	if p.up.asmo_bleed > 0:
		if not s.has("d0"): s.d0 = s.dmg
		s.dmg = s.d0 * (1.0 + (BLEED.k[mini(p.up.asmo_bleed, 2) - 1] if _inked(p, e) else 0.0))
	if p.up.heartbrand > 0 and not s.get("child", false): _brand(g, p, e, 1)

## 하트 낙인: 맞힌 수를 세다가 다 차면 터진다 (양쪽에서 세어 같은 장면이 보인다. 피해는 호스트만)
func _brand(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var lv: int = mini(p.up.heartbrand, 2) - 1
	var m: Dictionary = k.brands.get(e.id, {"n": 0, "t": 0.0, "e": e})
	m.n += n
	m.t = BRAND.keep
	k.brands[e.id] = m
	if m.n < BRAND.need[lv]: return
	m.n = 0
	g.hurt(e, BRAND.dmg[lv], p.idx, "main")
	if lv >= 1: g.vuln(e, BRAND.t, BRAND.vuln)
	_vfx(g, p, "asmo-brand", e.x, e.y, 0.55 if e.boss else 0.4)
	_sfx(g, "tick", 0.08, 0.5)
	# 진화 금서의 번식: 터진 자리에 웅덩이
	if p.up.get("evo_asmo", 0) > 0: _pool(g, p, Vector2(e.x, e.y), THROW.r * EVO.k * _big(p), EVO.life, 9, true)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var rate: float = p.mods.rate
	# ── 기본: 하트 글자 (변형: 연애편지·검열 낙서)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		var spread: float = lerp(GLY.spread, GLY.focus, p.focus)
		if p.up.loveletter > 0:
			k.fire_cd += LETTER.gap * rate
			k.n += 1
			g.add_shot({"x": p.x, "y": p.y - 20.0, "ang": UP, "sp": 260.0, "dmg": LETTER.dmg, "r": 6.0, "turn": LETTER.turn, "range": 360.0, "life": 2.4,
				"seed": k.n, "owner": p.idx, "src": "main", "draw": k.draw_letter, "on_hit": k.letter_hit})
			_sfx(g, "tick", 0.2, 0.25)
		elif p.up.scribble > 0:
			k.fire_cd += SCRIB.gap * rate
			k.n += 1
			var sd: float = 1.0 if k.n % 2 == 0 else -1.0
			g.add_shot({"x": p.x + sd * 5.0, "y": p.y - 18.0, "ang": UP + sd * spread * 0.3, "sp": 330.0, "dmg": SCRIB.dmg, "r": 5.0, "turn": SCRIB.turn,
				"range": 360.0, "life": 2.0, "pen": SCRIB.pen, "clear": SCRIB.clear, "seed": k.n, "owner": p.idx, "src": "main",
				"draw": k.draw_scrib, "on_hit": k.heart_hit})
		else:
			k.fire_cd += GLY.gap * rate
			# 마도서 둘레 좌우 번갈아
			k.side = 1 - k.side
			var u: float = -1.0 if k.side == 0 else 1.0
			var wob: float = 0.5 + 0.5 * sin(k.n * 1.7)
			_heart(g, p, p.x + u * GLY.side * (0.6 + 0.4 * wob), p.y - GLY.y - wob * 3.0, UP + u * spread * (0.5 + 0.5 * wob))
	# 하트: 떠오르다가 빨라지며 쫓는다
	for s in g.shots:
		if s.dead or not s.get("hrt", false) or s.owner != p.idx: continue
		if s.t >= GLY.hot:
			s.sp = min(GLY.sp, s.sp + GLY.acc * dt)
			s.turn = GLY.turn
	# 낙인: 오래 안 맞으면 사라진다
	for eid in k.brands.keys():
		var m: Dictionary = k.brands[eid]
		m.t -= dt
		if m.e.dead or m.t <= 0.0: k.brands.erase(eid)
	_update_ink(g, p, dt)
	_update_pages(p, dt)
	_update_censor(g, p, dt)

# ══ 보조: 번식하는 잉크
func _big(p) -> float:
	return BREEDUP.big if p.up.breed >= 2 else 1.0

func _cap(p) -> int:
	return THROW.cap + (BREEDUP.cap if p.up.breed > 0 else 0)

## 웅덩이 수 (날아가는 덩이·자라는 새끼 포함. 대시 웅덩이는 세지 않는다)
func _count(p) -> int:
	var k: Dictionary = p.kit
	var n: int = k.blobs.size()
	for pl in k.pools:
		if not pl.free: n += 1
	return n

## 던질 적: 기체에서 사거리 안의 가장 가까운 적 (skip 은 빼고)
func _target(g, p, skip = null):
	var best = null
	var bd: float = THROW.range
	for e in g.foes:
		if e.dead or e.nohome or e.y < -4.0 or e == skip or (e.boss and (g.foe_away(e) or g.boss_invuln(e))): continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		if d < bd:
			bd = d
			best = e
	return best

func _throw(g, p, e) -> void:
	var k: Dictionary = p.kit
	var o: Vector2 = _tome(p)
	k.blobs.append({"a": o, "b": Vector2(e.x, e.y), "t": 0.0})
	_sfx(g, "tick", 0.1, 0.35)

## 웅덩이 하나 (gen 은 쓰지 않는다). free 는 최대 수에 세지 않는다(대시 웅덩이)
func _pool(g, p, c: Vector2, r: float, life: float, gen: int, free := false) -> void:
	var k: Dictionary = p.kit
	k.pid += 1
	k.pools.append({"x": c.x, "y": c.y, "r": r, "t": 0.0, "life": life, "w": 1, "wob": 0.0, "bub": BUBBLE.every * 0.5, "free": free, "sd": k.pid})
	if g.shots.size() < 360: _vfx(g, p, "asmo-ink", c.x, c.y, r / 15.0, Color(1, 1, 1, 0.75))

func _update_ink(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 던지기
	var every: float = THROW.every * (SPREADUP.every if p.up.spread > 0 else 1.0)
	k.th_cd -= dt
	if not p.firing: k.th_cd = max(k.th_cd, 0.2)
	elif k.th_cd <= 0.0:
		var e = _target(g, p)
		if e == null or _count(p) >= _cap(p): k.th_cd = 0.15
		else:
			k.th_cd += every
			_throw(g, p, e)
			if p.up.spread >= 2 and _count(p) < _cap(p):
				var e2 = _target(g, p, e)
				if e2 != null: _throw(g, p, e2)
				else:
					var side: float = 1.0 if k.n % 2 == 0 else -1.0
					k.blobs.append({"a": _tome(p), "b": Vector2(e.x + side * THROW.r * 1.3, e.y + 6.0), "t": 0.0})
	# 날아가는 덩이 → 떨어지면 웅덩이
	for bl in k.blobs: bl.t += dt
	for bl in k.blobs:
		if bl.t >= THROW.fly: _pool(g, p, bl.b, THROW.r * _big(p), THROW.life, 0)
	k.blobs = k.blobs.filter(func(bl): return bl.t < THROW.fly)
	# 웅덩이: 나이, 모임(가장 큰 쪽으로 끌려가 합쳐짐), 번짐, 거품
	for pl in k.pools:
		pl.t += dt
		pl.wob = max(0.0, pl.wob - dt)
	_gather(g, p, dt)
	for pl in k.pools:
		if p.up.bubble > 0 and pl.t < pl.life - THROW.dry:
			pl.bub -= dt
			if pl.bub <= 0.0:
				pl.bub += BUBBLE.every
				_bubble(g, p, pl)
	k.pools = k.pools.filter(func(pl): return pl.t < pl.life)
	# 판정: tick 초마다 웅덩이 위 적에게 피해 (한 적은 stack 개까지)
	k.tick += dt
	var hit_now: bool = k.tick >= THROW.tick
	if hit_now: k.tick -= THROW.tick
	if k.pools.is_empty(): return
	# 진화: EVO.every 초마다 웅덩이 위 적에게 낙인 하나
	var evo_now := false
	if hit_now and p.up.get("evo_asmo", 0) > 0 and p.up.heartbrand > 0:
		k.evo_t = k.get("evo_t", 0.0) + THROW.tick
		if k.evo_t >= EVO.every - 0.001:
			k.evo_t = 0.0
			evo_now = true
	if hit_now:
		for e in g.foes:
			if e.dead or e.y < -10.0: continue
			var n := 0
			for pl in k.pools:
				if pl.t >= pl.life - THROW.dry: continue
				if Vector2(e.x - pl.x, e.y - pl.y).length() < pl.r * 0.9 + e.r * 0.5: n += pl.w
			if n == 0: continue
			g.hurt(e, THROW.dps * THROW.tick * mini(n, THROW.stack), p.idx, "sub")
			if p.up.sticky > 0: g.slow(e, STICKY.t, STICKY.k)
			if evo_now: _brand(g, p, e, 1)
	# 끈적한 잉크: 웅덩이에 들어온 적 탄을 지운다
	if p.up.sticky > 0:
		for b in g.bul:
			if b.dead: continue
			for pl in k.pools:
				if pl.t < pl.life - THROW.dry and Vector2(b.x - pl.x, b.y - pl.y).length() < pl.r * 0.8:
					g.block_bullet(b)
					break

## 번짐: 웅덩이가 가까운 적 쪽으로 스며 간다 (말라 가는 동안은 멈춘다)
func _creep(g, pl: Dictionary, dt: float) -> void:
	if pl.t >= pl.life - THROW.dry: return
	var best = null
	var bd: float = pl.r * CREEP.r
	for e in g.foes:
		if e.dead or e.y < -4.0: continue
		var d: float = Vector2(e.x - pl.x, e.y - pl.y).length()
		if d < bd:
			bd = d
			best = e
	if best == null or bd < 2.0: return
	var step: float = min(CREEP.sp * dt, bd)
	pl.x += (best.x - pl.x) / bd * step
	pl.y += (best.y - pl.y) / bd * step

## 모임: 가장 큰 웅덩이는 적 쪽으로 스며 가고, 나머지는 그 쪽으로 끌려간다. 붙으면 하나로 합쳐진다 (양쪽 화면이 같은 규칙으로 굴린다)
func _gather(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var live: Array = k.pools.filter(func(pl): return pl.t < pl.life - THROW.dry)
	if live.is_empty(): return
	var big: Dictionary = live[0]
	for pl in live:
		if pl.r > big.r + 0.01 or (absf(pl.r - big.r) <= 0.01 and pl.sd < big.sd): big = pl
	_creep(g, big, dt)
	for pl in live:
		if pl == big: continue
		var d := Vector2(big.x - pl.x, big.y - pl.y)
		var l: float = d.length()
		if l > 0.5:
			var step: float = min(MERGE.max, MERGE.sp * big.r / max(pl.r, 1.0)) * dt
			pl.x += d.x / l * min(step, l)
			pl.y += d.y / l * min(step, l)
	# 붙은 것끼리 합친다: 큰 쪽이 작은 쪽을 먹는다
	var add: float = MERGE.add * (BREEDUP.add_k if p.up.breed > 0 else 1.0)
	for a in live:
		if a.t >= a.life: continue
		for b in live:
			if a == b or b.t >= b.life: continue
			if b.r > a.r or (b.r == a.r and b.sd < a.sd): continue
			if Vector2(a.x - b.x, a.y - b.y).length() > (a.r + b.r) * MERGE.touch: continue
			var ra: float = a.r * a.r
			var rb: float = b.r * b.r
			a.x = (a.x * ra + b.x * rb) / (ra + rb)
			a.y = (a.y * ra + b.y * rb) / (ra + rb)
			a.r = min(MERGE.r_max, sqrt(ra + rb))
			var left: float = max(a.life - a.t, b.life - b.t) + add
			a.life = a.t + left
			a.w = mini(THROW.stack, a.w + b.w)
			a.free = a.free and b.free
			a.wob = MERGE.wob
			b.life = b.t   # 먹힌 웅덩이는 사라진다
			if g.shots.size() < 360: _vfx(g, p, "asmo-ink", a.x, a.y, a.r / 15.0, Color(1, 1, 1, 0.6))
			_sfx(g, "tick", 0.08, 0.3)

## 거품: 웅덩이 속에서 거품이 터져 잉크 방울이 적을 쫓는다
func _bubble(g, p, pl: Dictionary) -> void:
	var tg = g.nearest(pl.x, pl.y, BUBBLE.range)
	if tg == null: return
	var q: Vector2 = Vector2(pl.x, pl.y) + Vector2.from_angle(pl.sd + pl.t * 3.0) * pl.r * 0.35
	g.add_shot({"x": q.x, "y": q.y, "ang": atan2(tg.y - q.y, tg.x - q.x), "sp": 200.0, "dmg": BUBBLE.dmg, "r": 3.0, "turn": 6.0, "range": BUBBLE.range + 60.0,
		"life": 1.6, "owner": p.idx, "src": "sub", "draw": p.kit.draw_drop})

# ══ 대시: 책장 순간이동
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = false
	_pages(p, p.dash_from, true)
	_sfx(g, "tick", 0.05, 0.4)
	if p.up.inkstep > 0: _pool(g, p, p.dash_from, THROW.r * INKSTEP.k * _big(p), THROW.life, 9, true)

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and not p.kit.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.shown: _appear(g, p)

func _appear(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = true
	var at: Vector2 = p.dash_to
	var r: float = ARRIVE.r * (PAGEWIND.r_k if p.up.pagewind > 0 else 1.0)
	_pages(p, at, false, r / ARRIVE.r)
	_vfx(g, p, "asmo-kiss", at.x, at.y - 6.0, 0.7)
	g.shake = max(g.shake, 0.05)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < r + e.r: g.hurt(e, ARRIVE.dmg, p.idx, "dash")
	if p.up.pagewind > 0:
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
	if p.up.inkstep > 0: _pool(g, p, at, THROW.r * INKSTEP.k * _big(p), THROW.life, 9, true)

## 흩날리는 책장 조각 (보기용). sink 면 둘레에서 가운데로 빨려 들고, 아니면 가운데서 둘레로 흩날린다
func _pages(p, at: Vector2, sink: bool, sc := 1.0) -> void:
	var k: Dictionary = p.kit
	for i in ARRIVE.pages:
		var a: float = i * TAU / ARRIVE.pages + k.n * 0.7
		var d: float = ARRIVE.r * sc * (0.7 + 0.3 * fposmod(i * 0.618, 1.0))
		k.pages.append({"c": at, "a": a, "d": d, "t": 0.0, "life": 0.35 if sink else 0.5, "sink": sink, "rot": i * 1.3, "w": 3.0 + (i % 3)})

func _update_pages(p, dt: float) -> void:
	var k: Dictionary = p.kit
	for pg in k.pages: pg.t += dt
	k.pages = k.pages.filter(func(pg): return pg.t < pg.life)

# ══ 버스트: 전면 검열
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var n: int = maxi(CENSOR.n, int(round(CENSOR.n * p.mods.bdur))) + (MOREBAND.n if p.up.moreband > 0 else 0)
	var bands: Array = []
	for i in n: bands.append({"t0": CENSOR.open + i * CENSOR.gap, "vert": i % 2 == 1 or p.up.asmo_tategaki > 0, "pos": -1.0, "hit": {}, "on": false, "leaked": false, "tk": 0.0, "i": i})
	var extra: float = REDACT.t if p.up.redact > 0 else 0.0
	var last: float = CENSOR.open + (n - 1) * CENSOR.gap + CENSOR.warn + CENSOR.life + extra
	k.cen = {"t": 0.0, "bands": bands, "stamp_at": last + CENSOR.stamp, "stamped": false, "end": last + CENSOR.stamp + 0.6, "seed": k.n, "extra": extra}
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = max(g.shake, 0.15)
	_sfx(g, "powerup", 0.1, 0.9)

## 띠를 놓을 기준: 가장 강한 적 (보스 먼저, 다음은 체력), 없으면 화면 가운데 위
func _focus(g, p) -> Vector2:
	var best = null
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > C.H or (e.boss and g.foe_away(e)): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return Vector2(best.x, best.y) if best != null else Vector2(p.x, 150.0)

func _in_band(bd: Dictionary, x: float, y: float, r: float) -> bool:
	return absf((x if bd.vert else y) - bd.pos) < CENSOR.w * 0.5 + r

func _update_censor(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var cn: Dictionary = k.cen
	if cn.is_empty(): return
	cn.t += dt
	var on_t: float = CENSOR.warn
	var off_t: float = CENSOR.warn + CENSOR.life + cn.extra
	for bd in cn.bands:
		var u: float = cn.t - bd.t0
		if u < 0.0: continue
		if bd.pos < 0.0:
			# 칠하기 시작: 자리를 정한다 (기준에서 off 만큼, 화면 밖이면 반대쪽으로 접는다)
			var f: Vector2 = _focus(g, p)
			var off: float = CENSOR.off[bd.i % CENSOR.off.size()]
			if p.up.asmo_tategaki > 0:   # 세로쓰기: 지금 기체가 있는 줄
				f.x = p.x
				off = 0.0
			var lim: float = C.W if bd.vert else C.H * 0.8
			var v: float = (f.x if bd.vert else f.y) + off
			if v < 12.0 or v > lim - 12.0: v = (f.x if bd.vert else f.y) - off
			bd.pos = clamp(v, 12.0, lim - 12.0)
			_sfx(g, "tick", 0.05, 0.4)
		if u >= on_t and not bd.on:
			# 켜진다: 띠에 걸린 적을 친다
			bd.on = true
			g.shake = max(g.shake, 0.12)
			_sfx(g, "clear", 0.06, 0.6)
			for e in g.foes:
				if e.dead or e.y < -10.0 or bd.hit.has(e.id) or not _in_band(bd, e.x, e.y, e.r): continue
				if e.boss and g.boss_invuln(e): continue
				bd.hit[e.id] = true
				g.hurt(e, TATE.dmg if p.up.asmo_tategaki > 0 else CENSOR.dmg, p.idx, "burst")
				if e.boss: _sfx(g, "boom", 0.1, 0.6)
		if bd.on and u < off_t:
			for b in g.bul:
				if not b.dead and _in_band(bd, b.x, b.y, b.b.r): g.block_bullet(b)
			# 먹칠: 남은 동안 띠 위의 적에게 지속 피해
			if u >= on_t + CENSOR.life:
				bd.tk += dt
				if bd.tk >= THROW.tick:
					bd.tk -= THROW.tick
					for e in g.foes:
						if not e.dead and e.y > -10.0 and _in_band(bd, e.x, e.y, e.r): g.hurt(e, REDACT.dps * THROW.tick, p.idx, "burst")
		if u >= off_t and not bd.leaked:
			bd.leaked = true
			_leak(g, p, bd, cn.seed)
	# 하트 도장: 화면의 적 모두, 탄 모두 지움
	if not cn.stamped and cn.t >= cn.stamp_at:
		cn.stamped = true
		g.shake = max(g.shake, 0.35)
		if p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash: g.flash = max(g.flash, 0.08)
		_sfx(g, "boom", 0.1, 0.8)
		_vfx(g, p, "asmo-brand", C.W / 2.0, 170.0, 2.2)
		for e in g.foes:
			if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
			g.hurt(e, CENSOR.fin, p.idx, "burst")
			_vfx(g, p, "asmo-kiss", e.x, e.y, 0.9)
		for b in g.bul: g.block_bullet(b)
	if cn.t >= cn.end: k.cen = {}

## 띠가 걷히며 가려졌던 글자가 띠 양쪽으로 새어 나와 적을 쫓는다
func _leak(g, p, bd: Dictionary, seed: int) -> void:
	var n: int = CENSOR.leak + (MOREBAND.leak if p.up.moreband >= 2 else 0)
	var dmg: float = CENSOR.leak_dmg * (RUMOR.dmg_k if p.up.rumor > 0 else 1.0)
	var L: float = C.H if bd.vert else C.W
	for i in n:
		var along: float = L * (i + 0.5) / n
		var sd: float = 1.0 if i % 2 == 0 else -1.0
		var x: float = bd.pos + sd * 6.0 if bd.vert else along
		var y: float = along if bd.vert else bd.pos + sd * 6.0
		var ang: float = (0.0 if sd > 0.0 else PI) if bd.vert else (PI / 2.0 if sd > 0.0 else UP)
		g.add_shot({"x": x, "y": y, "ang": ang, "sp": 70.0, "dmg": dmg, "r": 4.0, "turn": 5.0, "range": 520.0, "life": 2.6, "owner": p.idx, "src": "burst",
			"ch": (seed * 7 + bd.i * 5 + i * 3) % 26, "draw": p.kit.draw_leak, "on_hit": p.kit.leak_hit, "leak": true})

# ══ 그리기
## 둘레 번짐만 (본체는 그리지 않는다. D.dot 은 본체 사각형을 같이 칠해 작은 그림을 덮는다)
func _glow(q: Vector2, r: float, col: Color, k: float) -> void:
	var gr := Rect2(q + D.off - Vector2(r, r), Vector2(r, r) * 2.0)
	var gc := Color(col.r * k, col.g * k, col.b * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_rect(gr, gc))

## 하트 (작은 자홍 하트, 보라 꼬리)
func _draw_heart(c: CanvasItem, g, s: Dictionary) -> void:
	var sc: float = s.get("sc", 1.0)
	var tr: Array = s.get("trail", [])
	var q := Vector2(s.x, s.y)
	if tr.size() > 1 and s.sp > 0.0: D.streak(c, tr[1], q, INK, 0.55, 1.4 * sc)
	var col: Color = MAG if s.seed % 3 != 0 else INK
	AB._mini_heart(c, q + Vector2(0, 0.5), 0.3 * sc, Color(DEEP, 0.9))
	AB._mini_heart(c, q, 0.24 * sc, col)
	c.draw_rect(Rect2(q.x - 1.5, q.y - 1.5, 1, 1), Color(1, 0.92, 1, 0.9))
	_glow(q, 3.0, col, 0.45)

## 연애편지: 하트 봉인이 찍힌 작은 봉투
func _draw_letter(c: CanvasItem, g, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	var wob: float = sin(g.time * 10.0 + s.seed) * 0.15
	var xf := Transform2D(s.ang + PI / 2.0 + wob, q + D.off)
	c.draw_set_transform_matrix(xf)
	c.draw_rect(Rect2(-5, -3.5, 10, 7), Color(BLUSH))
	c.draw_rect(Rect2(-5, -3.5, 10, 7), Color(MAG), false, 1.0)
	c.draw_line(Vector2(-5, -3.5), Vector2(0, 0.5), Color(MAG, 0.8), 1.0)
	c.draw_line(Vector2(5, -3.5), Vector2(0, 0.5), Color(MAG, 0.8), 1.0)
	AB._mini_heart(c, Vector2(0, 0.8), 0.13, Color(MAG))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	_glow(q, 4.0, MAG, 0.35)

## 검열 낙서: 자홍 테의 짧은 검은 띠 조각
func _draw_scrib(c: CanvasItem, _g, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	var xf := Transform2D(s.ang, q + D.off)
	c.draw_set_transform_matrix(xf)
	c.draw_rect(Rect2(-7, -2.5, 14, 5), Color(Color("0c0610"), 0.95))
	c.draw_line(Vector2(-7, -2.5), Vector2(7, -2.5), Color(MAG), 1.0)
	c.draw_line(Vector2(-7, 2.5), Vector2(7, 2.5), Color(MAG), 1.0)
	c.draw_line(Vector2(-3, 0), Vector2(3, 0), Color(BLUSH, 0.7), 1.0)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D.streak(c, q - Vector2.from_angle(s.ang) * 10.0, q, MAG, 0.5, 1.5)

## 잉크 방울 (거품)
func _draw_drop(c: CanvasItem, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	c.draw_circle(q, 2.6, Color(PINK, 0.9))
	c.draw_circle(q, 1.8, DEEP)
	c.draw_rect(Rect2(q.x - 1, q.y - 1, 1, 1), Color(1, 0.9, 1, 0.9))
	_glow(q, 2.5, PINK, 0.4)

## 새어 나온 글자: 띠에 가려졌던 영어 대문자 (먹빛 테두리의 분홍 글자)
func _draw_leak(c: CanvasItem, s: Dictionary) -> void:
	var ch: String = char(65 + int(s.ch))
	var q := Vector2(s.x, s.y)
	var al: float = clamp(s.t / 0.15, 0.0, 1.0)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		c.draw_string(AB.FONT, q + o + Vector2(-3, 3.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(DEEP, al))
	c.draw_string(AB.FONT, q + Vector2(-3, 3.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BLUSH if int(s.ch) % 3 else MAG, al))

## 적 아래: 잉크 웅덩이, 버스트의 어스름 (보스를 가리지 않게)
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var cn: Dictionary = k.cen
	if not cn.is_empty():
		var a: float = clamp(cn.t / 0.3, 0.0, 1.0) * clamp((cn.end - cn.t) / 0.4, 0.0, 1.0)
		c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), Color(DEEP, 0.38 * a))
	for pl in k.pools: _draw_pool(c, g, pl)

## 플레이어 웅덩이: 반투명 먹빛에 옅은 분홍 테, 속에서 도는 결과 작은 하트 윤기. 떨어질 때 퍼지고 마지막엔 말라 옅어진다
func _draw_pool(c: CanvasItem, g, pl: Dictionary) -> void:
	var cc := Vector2(pl.x, pl.y)
	var t: float = pl.t
	var s: float = float(pl.sd) * 1.37
	var grow: float = 1.0 - pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0)
	var al: float = clampf((pl.life - t) / THROW.dry, 0.0, 1.0)
	# 합쳐질 때 출렁인다
	var wb: float = pl.get("wob", 0.0) / MERGE.wob if pl.get("wob", 0.0) > 0.0 else 0.0
	var rr: float = pl.r * (0.5 + 0.5 * grow) * (1.0 + 0.12 * wb * sin(wb * 14.0))
	var pts: PackedVector2Array = AB._blob(cc, rr, s, g.time)
	c.draw_colored_polygon(pts, Color(PLUM, 0.5 * al))
	c.draw_colored_polygon(AB._blob(cc + Vector2(-0.6, -0.8), rr, s, g.time, 0.7), Color(DEEP, 0.55 * al))
	var cl := pts.duplicate()
	cl.append(pts[0])
	c.draw_polyline(cl, Color(PINK, 0.85 * al), 1.0, true)
	var gp := PackedVector2Array()
	for q in cl: gp.append(q + D.off)
	var gc := Color(PINK.r * 0.25 * al, PINK.g * 0.25 * al, PINK.b * 0.25 * al)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(gp, gc, 3.0, true))
	# 속에서 도는 잉크 결
	var a0: float = g.time * 1.1 + s
	c.draw_arc(cc, rr * 0.45, a0, a0 + 2.0, 10, Color(INK, 0.45 * al), 1.0, true)
	# 하트 윤기 (깜빡인다)
	var tw: float = 0.5 + 0.5 * sin(g.time * 4.0 + s)
	AB._mini_heart(c, cc + Vector2(rr * 0.3, -rr * 0.25), 0.12, Color(BLUSH, 0.55 * al * tw))
	c.draw_circle(cc + Vector2.from_angle(-2.6) * rr * 0.55, 0.8, Color(1, 1, 1, 0.7 * al))

## 기체 둘레: 마도서 빛, 날아가는 잉크 덩이, 흩날리는 책장, 낙인, 검열 띠 (적 위, 탄 아래)
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var hidden: bool = p.dash_t > 0.0 and g.dash_k(p) < 0.5
	# 마도서 위로 피어오르는 작은 하트 (쏘는 동안)
	if p.firing and not hidden:
		var o: Vector2 = _tome(p)
		var ph: float = fposmod(g.time * 1.6, 1.0)
		AB._mini_heart(c, o + Vector2(sin(g.time * 5.0) * 1.5, -4.0 - ph * 8.0), 0.09, Color(MAG, 0.8 * (1.0 - ph)))
	# 날아가는 잉크 덩이: 떨어질 자리에 점선 고리가 조이고, 덩이는 포물선으로
	for bl in k.blobs:
		var u: float = clampf(bl.t / THROW.fly, 0.0, 1.0)
		var r: float = THROW.r * _big(p)
		for i in 10:
			var a0: float = g.time * 1.5 + i * TAU / 10.0
			c.draw_arc(bl.b, r, a0, a0 + TAU / 20.0, 4, Color(PINK, 0.25 + 0.4 * u), 1.0, true)
		for j in range(2, -1, -1):
			var kk: float = maxf(0.0, u - j * 0.06)
			var q: Vector2 = bl.a.lerp(bl.b, kk) + Vector2(0.0, -sin(kk * PI) * THROW.arc)
			var rd: float = 3.0 - j * 0.7
			c.draw_circle(q, rd + 0.8, Color(PINK, 0.85 - j * 0.25))
			c.draw_circle(q, rd, DEEP)
			if j == 0: c.draw_rect(Rect2(q.x - 1, q.y - 1.5, 1, 1), Color(1, 0.9, 1, 0.9))
	# 하트 낙인: 적 둘레에 쌓인 작은 하트
	if p.up.heartbrand > 0:
		var need: int = BRAND.need[mini(p.up.heartbrand, 2) - 1]
		for eid in k.brands:
			var m: Dictionary = k.brands[eid]
			var e = m.e
			if e.dead or m.n <= 0: continue
			var rr: float = e.r + 5.0
			for i in m.n:
				var an: float = g.time * 1.4 + i * TAU / need
				var q := Vector2(e.x, e.y) + Vector2(cos(an), sin(an) * 0.6) * rr
				c.draw_rect(Rect2(q.x, q.y, 1, 1), MAG if i % 2 == 0 else PINK)
			if m.n >= need - 2: AB._mini_heart(c, Vector2(e.x, e.y - e.r - 6.0), 0.16, Color(MAG, 0.5 + 0.4 * sin(g.time * 16.0)))
	# 흩날리는 책장: 먹빛 종이에 자홍 테
	for pg in k.pages:
		var u2: float = clampf(pg.t / pg.life, 0.0, 1.0)
		var dd: float = pg.d * ((1.0 - u2) if pg.sink else (0.3 + 0.7 * (1.0 - pow(1.0 - u2, 2.0))))
		var q2: Vector2 = pg.c + Vector2.from_angle(pg.a + (u2 * 2.0 if pg.sink else u2 * 0.6)) * dd + Vector2(0.0, (0.0 if pg.sink else u2 * 8.0))
		var al2: float = 1.0 - u2 if not pg.sink else 0.4 + 0.6 * (1.0 - u2)
		c.draw_set_transform(q2 + D.off, pg.rot + u2 * 5.0, Vector2.ONE)
		c.draw_rect(Rect2(-pg.w / 2.0, -2.0, pg.w, 4.0), Color(Color("1e0c2e"), al2))
		c.draw_rect(Rect2(-pg.w / 2.0, -2.0, pg.w, 4.0), Color(MAG, al2), false, 1.0)
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	# 순간이동: 도착점에 책장 범위
	if p.dash_t > 0.0 and p.dash_kind == "teleport" and not k.shown:
		var dk: float = clamp(g.dash_k(p) / 0.5, 0.0, 1.0)
		var lr: float = ARRIVE.r * (PAGEWIND.r_k if p.up.pagewind > 0 else 1.0)
		D.ring(c, p.dash_to, lr * (1.0 - 0.5 * dk), MAG, 0.3 + 0.4 * dk, 0.0, TAU, 1.0)
	# 버스트: 머리 위의 사슬 마도서와 검열 띠
	var cn: Dictionary = k.cen
	if cn.is_empty(): return
	var sh = g.A.fx.get("asmo-tome")
	if sh and cn.t < cn.stamp_at:
		var fr: int = mini(int(cn.t * sh.fps), sh.n - 1)
		var al3: float = clamp((cn.stamp_at - cn.t) / 0.3, 0.0, 1.0)
		D.fx_frame(c, sh, fr, p.x, p.y - 40.0 + sin(g.time * 3.0), 0.7, Color(1, 1, 1, al3))
	for bd in cn.bands: _draw_band(c, cn, bd)

## 검열 띠 한 줄: 예고 동안 한쪽 끝에서 띠를 칠해 가고(붓끝, 점선 테), 켜지면 보스의 검열 띠 그림(_band)으로 두툼하게 내려앉는다
func _draw_band(c: CanvasItem, cn: Dictionary, bd: Dictionary) -> void:
	var u: float = cn.t - bd.t0
	if u < 0.0 or bd.pos < 0.0: return
	var off_t: float = CENSOR.warn + CENSOR.life + cn.extra
	if u >= off_t + 0.12: return
	var L: float = C.H if bd.vert else C.W
	var rev: bool = bd.i % 4 >= 2       # 칠하는 방향을 번갈아
	var ang: float = (PI / 2.0 if not rev else -PI / 2.0) if bd.vert else (0.0 if not rev else PI)
	var start := Vector2(bd.pos, 0.0 if not rev else C.H) if bd.vert else Vector2(0.0 if not rev else C.W, bd.pos)
	var xf := Transform2D(ang, start + D.off)
	var flip: bool = cos(ang) < -0.5 or sin(ang) < -0.5
	var h: float = CENSOR.w / 2.0
	var seed: int = cn.seed * 131 + bd.i * 977
	c.draw_set_transform_matrix(xf)
	if u < CENSOR.warn:
		var kk: float = clampf(u / CENSOR.warn, 0.0, 1.0)
		c.draw_rect(Rect2(0, -h, L, h * 2.0), Color(DEEP, 0.1 + 0.12 * kk))
		c.draw_rect(Rect2(0, -h * 0.8, L * kk, h * 1.6), Color(Color("0c0610"), 0.55 + 0.25 * kk))
		var o: float = fmod(u * 30.0, 8.0)
		var x := -o
		while x < L:
			var x0: float = maxf(x, 0.0)
			var x1: float = minf(x + 4.0, L)
			if x1 > x0:
				for sy in [-h, h]: c.draw_line(Vector2(x0, sy), Vector2(x1, sy), Color(MAG, 0.4 + 0.5 * kk), 1.0)
			x += 8.0
		var hx: float = L * kk
		c.draw_line(Vector2(hx, -h - 2.0), Vector2(hx, h + 2.0), Color(1, 0.85, 0.97, 0.9), 1.5)
	else:
		var v: float = u - CENSOR.warn
		var fade: float = clampf((off_t + 0.12 - u) / 0.12, 0.0, 1.0)
		var sw: float = 1.0 + 0.35 * (1.0 - clampf(v / 0.08, 0.0, 1.0))
		AB._band(c, xf, L, h * sw, fade, v, flip, 1.0 - clampf(v / 0.1, 0.0, 1.0), seed)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
