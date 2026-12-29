# 아스트레아 — 별의 사서 (보스였던 캐릭터). 별의 도서관의 원래 보스. 금서를 지키는 조용하고 냉정한 사서.
# 키트: 따라가는 별 글자(머리 위에 한 줄로 글자를 쓰듯 왼쪽→오른쪽으로 하나씩 맺혀 적을 쫓는다) /
#       별자리 선(별이 적 위에 박히는 동안 점선 예고 → 적과 적을 잇는 별빛 선분 광선. 가까울수록 셈) /
#       페이지 넘김 순간이동(책장이 넘어가며 몸을 덮고 별가루로 흩어졌다가, 도착점에서 책장이 거꾸로 펼쳐지며 나타난다. 나타날 때 둘레 적에게 피해) /
#       버스트 '금서 개방'(사슬이 끊어지며 금서가 머리 위에서 열리고, 화면만 한 책장이 위에서 아래로 한 장씩 넘어가며 쓸어내린다.
#       책장 가장자리가 지나간 적을 치고 탄을 지우며, 넘어간 책장의 별자리가 떨어져 나와 적을 쫓는다. 끝에 봉인 마법진이 닫히며 화면의 적을 친다).
# 보스 때의 기술을 살렸다: 낭독(빈칸이 옮겨 가는 글줄) → 기본 변형 '낭독', 책갈피 조준탄 → 기본 변형 '책갈피', 별자리 색인(점선 예고 뒤 선분 광선) → 보조,
#       책장 넘기기 → 대시·버스트, 금서 개봉의 별자리 그물 → 보조 변형 '천구 그물', 바닥(글자 고리가 멈춘 뒤 한꺼번에 노림) → 대시 변형 '행간'.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/astreap-*.js → assets/fx/.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·취약·탄 느림은 g.hurt·g.vuln·g.slow_bullets 가 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const NAVY := Color("1c1840")
const INDIGO := Color("3a3090")
const VIOLET := Color("8a6ae0")
const LAV := Color("c8b8ff")
const PAPER := Color("ece4ff")
const GOLD := Color("ffd060")
const PGOLD := Color("fff0b0")

var id := "astrea"
var name := "아스트레아"
var title := "별의 사서"
var asset := "astrea"          # assets/characters/astrea-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/astrea-portrait-*)
var color := Color("a98bff")
var unlock := true
var unlock_boss := "astrea"    # 보스 아스트레아를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "astrea"        # 혼자 할 때 보스 아스트레아가 나오지 않는다 (도서관에는 다른 구역 보스가 나온다)
var burst_name := "금서 개방"
# 대화 표정: 보스 초상화는 base·smile·shock 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
# (웃음·부드러움·슬픔처럼 마음이 풀린 얼굴 → smile, 진지·자신만만 → base, 놀람·화·충격·아픔 → shock)
var face_alias := {"laugh": "smile", "soft": "smile", "grin": "smile", "smug": "smile", "smirk": "smile", "sad": "smile", "cry": "smile", "teary": "smile",
	"flustered": "shock", "serious": "base", "resolute": "base", "cold": "base", "surprised": "shock", "angry": "shock", "damaged": "shock", "pout": "shock"}
# 대시: 페이지가 넘어가듯 사라졌다 나타나는 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}

# ── 기본 공격: 별 글자. gap 초마다 머리 위 글줄의 다음 칸(slots 칸, 간격 w)에서 하나. 왼쪽 → 오른쪽으로 쓰고 다시 처음으로.
#    sp0 으로 떠올라 hot 초 뒤 acc 로 sp 까지, turn0 → turn 으로 쫓는다. 칸에 따라 ±spread 로 벌어진다(저속이면 focus) (임시값)
const GLY := {"gap": 0.11, "dmg": 7.1, "sp0": 110.0, "sp": 440.0, "acc": 1700.0, "turn0": 2.0, "turn": 7.0, "hot": 0.08,
	"slots": 5, "w": 6.0, "y": 24.0, "spread": 0.32, "focus": 0.08, "range": 340.0, "life": 2.2}
# ── 보조: 별자리 선. every 초마다 머리 위 초승달(O)에서 사거리 range 안의 가장 가까운 적, 그다음은 그 적에게서 가장 가까운 적… n 개를 고른다.
#    warn 초 동안 별이 박히며 점선 예고 → 선분 광선(폭 w). 선에 닿은 적마다 한 번, 기체와의 거리 d0 까지 near, d1 에서 far (가까울수록 셈) (임시값)
const LINK := {"every": 1.0, "warn": 0.22, "n": 3, "range": 200.0, "hop": 150.0, "near": 15.0, "far": 8.0, "d0": 60.0, "d1": 200.0, "w": 4.0, "life": 0.32}
# ── 대시: 도착점에서 책장이 펼쳐지며 둘레 r 안 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const ARRIVE := {"r": 26.0, "dmg": 28.0}
# ── 버스트 금서 개방 (임시값)
#   open 초 동안 머리 위에서 금서가 열린다(사슬이 끊어진다). 그 뒤 gap 초마다 책장 한 장(pages 장, 버스트 지속 배율로 늘어남)이
#   flip 초 동안 화면 위에서 아래로 넘어간다. 가장자리(폭 band)가 지나간 적에게 dmg(장마다 적마다 한 번), 지나간 탄을 지운다.
#   다 넘어간 책장에서 별 stars 개(하나 star_dmg)가 떨어져 나와 적을 쫓는다. 마지막 장이 지나면 봉인 마법진(seal 초)이 닫히며 화면의 적 모두 fin, 탄 모두 지움
const BOOK := {"open": 0.8, "pages": 3, "gap": 0.6, "flip": 0.75, "band": 14.0, "dmg": 70.0, "stars": 8, "star_dmg": 5.0, "seal": 0.9, "seal_hit": 0.6, "fin": 100.0}

# ── 고유 강화 수치 (임시값)
const RECITE := {"gap": 0.5, "n": 5, "dmg": 7.1, "w": 12.0}                         # 낭독: 한 줄을 한꺼번에
const MARK := {"gap": 0.45, "dmg": 28.5, "pen": 2, "turn": 5.0, "t": 2.0, "vuln": 0.08}   # 책갈피
const ENGRAVE := {"need": [12, 10], "dmg": [10.0, 12.0], "keep": 3.0, "ray": 40.0, "ray_dmg": 6.0}   # 별 새김
const WIDE := {"n": 2, "range": 1.55, "every": 0.8}                                  # 넓은 하늘
const NET := {"t": 1.0, "dps": 8.0}                                                # 천구 그물: 선이 남는다
const PENTA := {"r": 24.0, "k": 0.26}                                                # 봉인 오망성: 한 선 k 배
const BRAND := {"t": 2.5, "vuln": 0.08, "clear_r": 18.0}                             # 성좌 낙인
const OBLIV := {"max": 24, "dmg": 4.0}                                              # 망각의 장
const UNSEAL := {"n": 20, "dmg": 7.0}                                               # 봉인 해제
const HUSH := {"t": 3.0, "k": 0.4, "after": 8.0, "rate": 0.8}                       # 정숙
const LINES := {"n": 5, "hold": 0.3, "dmg": 8.0}                                    # 행간
const NEXT := {"r_k": 1.4, "cd": 0.8}                                               # 다음 장
const ATLAS := {"stack": 5, "n": 2, "hop": 120.0, "dmg": 9.0}                         # 진화 별자리 지도: 선이 별을 새기고, 박힌 별에서 선이 이어진다 (임시값)
# ── 상점 카드 (extras, 임시값)
# 별 긋기: 대시로 떠난 자리에 별이 t 초 남는다. 앞 별이 남아 있으면 두 별을 지나는 선(폭 w)이 화면 끝까지 그어져 닿은 적에게 dmg (min 보다 가까운 두 별은 잇지 않는다)
const RULE := {"t": 6.0, "dmg": 30.0, "w": 5.0, "min": 12.0}
# 이어 쓰기: 대시하지 않고 쓰는 동안 t 초에 걸쳐 별 글자(책갈피) 피해 +k 까지. 대시하면 처음부터
const FLOW := {"t": 6.0, "k": 0.2}

var stats := {"speed": 152.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"…기록 끝. 이 장은 여기서 덮겠습니다.\"", "lose": "\"…여백이 모자랐군요. 이 결말은 고쳐 쓰겠습니다.\""}
var info := {
	"world": "별의 도서관 하늘",
	"intro": "별의 도서관 관리자이자 악마들의 간수인 별의 마녀. 차기 마녀 여왕 후보로 꼽히는 수석 마녀로, 혼자서 원초의 악마 넷을 토벌했다. 예의 바르고 겸손하며 시끄러운 것을 싫어한다. 균열의 틈으로 풀려난 악마들을 직접 데려오고, 하늘도 닫으러 나섰다.",
	"trait": "머리 위에 한 줄씩 쓰는 별 글자가 꾸준히 적을 쫓는다. 가까이 다가가면 별자리 선이 적과 적을 이어 꿰뚫는다.",
	"skills": [
		["기본 공격", "별 글자. 머리 위에 글을 쓰듯 왼쪽부터 하나씩 맺힌 별이 떠올라 적을 쫓는다."],
		["보조", "별자리 선. 가까운 적들 위에 별이 박히고 점선이 이어진 뒤, 적과 적을 잇는 별빛 광선이 그어진다. 가까울수록 세다."],
		["버스트", "금서 개방. 사슬이 끊어지며 금서가 열리고, 화면만 한 책장이 위에서 아래로 한 장씩 넘어가며 적을 치고 탄을 지운다. 넘어간 책장의 별자리가 떨어져 적을 쫓고, 끝에 봉인 마법진이 닫히며 화면의 적을 모두 친다."],
		["대시", "페이지 넘김. 책장이 넘어가듯 사라졌다가 도착점에서 책장이 펼쳐지며 나타난다. 펼쳐지는 책장이 둘레 적에게 피해를 준다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "recite", "branch": "기본 · 변형", "name": "낭독", "max": 1, "cat": "atk", "excl": ["bookmark"],
			"desc": func(_lv): return "%.1f초마다 별 글자 %d개를 한 줄로 한꺼번에 쓴다(한 개 피해 %.1f)." % [RECITE.gap, RECITE.n, RECITE.dmg]},
		{"id": "bookmark", "branch": "기본 · 변형", "name": "책갈피", "max": 1, "cat": "atk", "excl": ["recite"],
			"desc": func(_lv): return "%.2f초마다 책갈피 하나(피해 %d, 적 %d명 꿰뚫음). 책갈피가 꽂힌 적은 %d초 동안 받는 피해 +%d%%." % [MARK.gap, MARK.dmg, MARK.pen + 1, MARK.t, roundi(MARK.vuln * 100.0)]},
		{"id": "engrave", "branch": "기본", "name": "별 새김", "max": 2, "cat": "atk",
			"desc": func(lv): return ("별 글자가 맞힌 적에 별이 새겨진다. %d개가 모이면 별이 박히며 피해 %d." % [ENGRAVE.need[0], ENGRAVE.dmg[0]]) if lv == 1 \
				else "%d개면 박히고 피해 %d. 박힌 별에서 네 갈래 빛살(길이 %d)이 뻗어 다른 적에게 %d." % [ENGRAVE.need[1], ENGRAVE.dmg[1], ENGRAVE.ray, ENGRAVE.ray_dmg]},
		{"id": "widesky", "branch": "보조", "name": "넓은 하늘", "max": 2, "cat": "atk",
			"desc": func(lv): return "별자리가 적 %d명을 더 잇고, 사거리가 %d%% 늘어난다." % [WIDE.n, roundi((WIDE.range - 1.0) * 100.0)] if lv == 1 \
				else "별자리를 %d%% 더 자주 긋는다." % roundi((1.0 / WIDE.every - 1.0) * 100.0)},
		{"id": "skynet", "branch": "보조 · 변형", "name": "천구 그물", "max": 1, "cat": "atk", "excl": ["pentagram"],
			"desc": func(_lv): return "그어진 별자리 선이 %.1f초 동안 그물로 남는다. 닿은 적 탄을 지우고, 선 위의 적에게 초당 %d." % [NET.t, NET.dps]},
		{"id": "pentagram", "branch": "보조 · 변형", "name": "봉인 오망성", "max": 1, "cat": "atk", "excl": ["skynet"],
			"desc": func(_lv): return "별자리 대신 가장 강한 적을 둘러싼 오망성을 긋는다. 다섯 선이 모두 그 적을 지난다(한 선 피해 %d%%)." % roundi(PENTA.k * 100.0)},
		{"id": "brand", "branch": "보조", "name": "성좌 낙인", "max": 2, "cat": "atk",
			"desc": func(lv): return "별자리 선에 맞은 적은 %.1f초 동안 받는 피해 +%d%%." % [BRAND.t, roundi(BRAND.vuln * 100.0)] if lv == 1 \
				else "별이 박힐 때 둘레(반지름 %d)의 적 탄을 지운다." % BRAND.clear_r},
		{"id": "oblivion", "branch": "버스트 · 변형", "name": "망각의 장", "max": 1, "cat": "atk", "excl": ["unseal"],
			"desc": func(_lv): return "넘어가는 책장이 지운 탄이 별 글자가 되어 적을 쫓는다(최대 %d개, 피해 %d)." % [OBLIV.max, OBLIV.dmg]},
		{"id": "unseal", "branch": "버스트 · 변형", "name": "봉인 해제", "max": 1, "cat": "atk", "excl": ["oblivion"],
			"desc": func(_lv): return "봉인 마법진이 닫힐 때 갇혀 있던 별 %d개가 풀려나 적을 쫓는다(피해 %d)." % [UNSEAL.n, UNSEAL.dmg]},
		{"id": "hush", "branch": "버스트", "name": "정숙", "max": 2, "cat": "atk",
			"desc": func(lv): return "금서를 열면 %d초 동안 화면의 적 탄이 %d%% 느려진다." % [HUSH.t, roundi(HUSH.k * 100.0)] if lv == 1 \
				else "버스트 뒤 %d초 동안 별 글자를 %d%% 더 자주 쓴다." % [HUSH.after, roundi((1.0 / HUSH.rate - 1.0) * 100.0)]},
		{"id": "between", "branch": "대시 · 변형", "name": "행간", "max": 1, "cat": "atk", "excl": ["astrea_rule"],
			"desc": func(_lv): return "지나온 자리에 별 글자 %d개가 한 줄로 남았다가 %.1f초 뒤 한꺼번에 적을 쫓는다(피해 %d)." % [LINES.n, LINES.hold, LINES.dmg]},
		{"id": "nextpage", "branch": "대시", "name": "다음 장", "max": 2, "cat": "util",
			"desc": func(lv): return "펼쳐지는 책장이 %.1f배 커지고 닿은 탄을 지운다(피한 것으로 센다)." % NEXT.r_k if lv == 1 \
				else "대시 대기 시간 -%d%%." % roundi((1.0 - NEXT.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= NEXT.cd},
		# 진화: 별 새김 + 넓은 하늘을 모두 최대로 모으면 나온다
		{"id": "evo_astrea", "branch": "진화", "name": "별자리 지도", "max": 1, "cat": "atk", "evo": ["engrave", "widesky"],
			"desc": func(_lv): return "별자리 선이 별을 %d개씩 새긴다. 별이 박히면 가까운 적 %d명에게 선이 이어진다(피해 %d)." % [ATLAS.stack, ATLAS.n, ATLAS.dmg]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "astrea_rule", "branch": "대시 · 변형", "name": "별 긋기", "max": 1, "cat": "atk", "excl": ["between"],
			"desc": func(_lv): return "대시로 떠난 자리에 별이 남는다. 앞서 남긴 별과 새 별을 지나는 선이 화면 끝까지 그어진다(피해 %d)." % RULE.dmg},
		{"id": "astrea_flow", "branch": "기본", "name": "이어 쓰기", "max": 1, "cat": "atk",
			"desc": func(_lv): return "대시하지 않고 쓰는 동안 별 글자 피해가 %d초에 걸쳐 +%d%%까지 오른다. 대시하면 처음부터." % [FLOW.t, roundi(FLOW.k * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "slot": 0, "n": 0, "ln_cd": 0.4, "cast": {}, "beams": [], "nets": [], "marks": {}, "book": {}, "hush_t": 0.0,
		"shown": true, "lines": [], "obl": 0, "star": {}, "flow": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_glyph = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		var a: float = s.get("alpha", 1.0)
		if tr.size() > 1 and s.sp > 0.0: 
			D.streak(c, tr[-1], Vector2(s.x, s.y), VIOLET, 0.8 * a, 2.6 * sc)
			D.streak(c, tr[1], Vector2(s.x, s.y), PGOLD, 0.7 * a, 1.2 * sc)
		var sh = fxs.get("astreap-glyph")
		if sh: D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y, 0.72 * sc, Color(1, 1, 1, a))
		else: c.draw_circle(Vector2(s.x, s.y), 2.0 * sc, D.tc(PGOLD))
	k.draw_mark = func(c, s):
		var sh = fxs.get("astreap-bookmark")
		if sh: D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, 0.7)
		else: c.draw_circle(Vector2(s.x, s.y), 3.0, D.tc(VIOLET))
	k.draw_sheet = func(c, s):
		var sh = fxs.get(s.fx)
		if sh == null: return
		var fr: int = int(s.t * sh.fps)
		if s.get("rev", false): fr = sh.n - 1 - fr
		D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.glyph_hit = func(s, e): _glyph_hit(g, p, s, e)
	k.mark_hit = func(s, e):
		g.vuln(e, MARK.t, MARK.vuln)
		_vfx(g, p, "astreap-star", s.x, s.y, 0.6)
		if p.up.engrave > 0: _engrave(g, p, e, 3)
	g.on("kill", func(e, _owner): k.marks.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, rev := false, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "sc": sc, "rev": rev, "mod": mod, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

# ══ 기본 공격: 별 글자
func _glyph(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": GLY.sp0, "dmg": GLY.dmg, "r": 4.0, "turn": GLY.turn0, "range": GLY.range, "life": GLY.life,
		"trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "main", "gly": true, "draw": k.draw_glyph, "on_hit": k.glyph_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

func _glyph_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("child", false)) and g.shots.size() < 320: _vfx(g, p, "astreap-glyph-pop", s.x, s.y, 0.8)
	if p.up.engrave > 0 and not s.get("child", false): _engrave(g, p, e, 1)

## 별 새김: 맞힌 수를 세다가 다 차면 별이 박힌다 (양쪽에서 세어 같은 장면이 보인다. 피해는 호스트만)
func _engrave(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var lv: int = mini(p.up.engrave, 2) - 1
	var m: Dictionary = k.marks.get(e.id, {"n": 0, "t": 0.0, "e": e})
	m.n += n
	m.t = ENGRAVE.keep
	k.marks[e.id] = m
	if m.n < ENGRAVE.need[lv]: return
	m.n = 0
	g.hurt(e, ENGRAVE.dmg[lv], p.idx, "main")
	_vfx(g, p, "astreap-star", e.x, e.y, 0.9 if e.boss else 0.7)
	_sfx(g, "tick", 0.08, 0.5)
	if p.up.get("evo_astrea", 0) > 0: _atlas(g, p, e)
	if lv >= 1:
		# 네 갈래 빛살: 박힌 별에서 위아래·좌우로 뻗어 다른 적을 친다
		var q := Vector2(e.x, e.y)
		for f in g.foes:
			if f == e or f.dead: continue
			var d := Vector2(f.x, f.y) - q
			if (absf(d.x) < f.r + 2.0 and absf(d.y) < ENGRAVE.ray + f.r) or (absf(d.y) < f.r + 2.0 and absf(d.x) < ENGRAVE.ray + f.r):
				g.hurt(f, ENGRAVE.ray_dmg, p.idx, "main")

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.hush_t = max(0.0, k.hush_t - dt)
	if p.up.astrea_flow > 0 and p.firing: k.flow = minf(1.0, k.flow + dt / FLOW.t)
	var fk: float = 1.0 + FLOW.k * k.flow   # 이어 쓰기 (카드가 없으면 1)
	if not k.star.is_empty():
		k.star.t -= dt
		if k.star.t <= 0.0: k.star = {}
	var rate: float = p.mods.rate * (HUSH.rate if k.hush_t > 0.0 else 1.0)
	# ── 기본: 별 글자
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		var spread: float = lerp(GLY.spread, GLY.focus, p.focus)
		if p.up.bookmark > 0:
			k.fire_cd += MARK.gap * rate
			k.n += 1
			var s := {"x": p.x, "y": p.y - 20.0, "ang": UP, "sp": 300.0, "dmg": MARK.dmg * fk, "r": 6.0, "turn": MARK.turn, "range": 360.0, "life": 2.4,
				"pen": MARK.pen, "seed": k.n % 8, "owner": p.idx, "src": "main", "draw": k.draw_mark, "on_hit": k.mark_hit}
			g.add_shot(s)
			_sfx(g, "tick", 0.2, 0.25)
		elif p.up.recite > 0:
			k.fire_cd += RECITE.gap * rate
			for i in RECITE.n:
				var u: float = (i - (RECITE.n - 1) / 2.0) / ((RECITE.n - 1) / 2.0)
				_glyph(g, p, p.x + u * RECITE.w, p.y - GLY.y - (1.0 - u * u) * 3.0, UP + u * spread * 1.4, {"dmg": RECITE.dmg * fk})
		else:
			k.fire_cd += GLY.gap * rate
			# 글줄의 다음 칸 (왼쪽 → 오른쪽)
			var i: int = k.slot
			k.slot = (k.slot + 1) % GLY.slots
			var u: float = (i - (GLY.slots - 1) / 2.0) / ((GLY.slots - 1) / 2.0)
			_glyph(g, p, p.x + u * GLY.w * 2.0, p.y - GLY.y - (1.0 - u * u) * 2.0, UP + u * spread, {"dmg": GLY.dmg * fk})
	# 별 글자: 떠오르다가 빨라지며 쫓는다. 맺혀 있는 글자(hold)는 그 자리에서 기다린다
	for s in g.shots:
		if s.dead or not s.get("gly", false) or s.owner != p.idx: continue
		if s.has("hold"):
			if s.t < s.hold: continue
			s.erase("hold")
			s.r = 4.0
			s.alpha = 1.0
			s.sp = GLY.sp0 * 1.5
			s.life = s.t + GLY.life
		if s.t >= s.get("hold0", 0.0) + GLY.hot:
			s.sp = min(GLY.sp, s.sp + GLY.acc * dt)
			s.turn = GLY.turn
	# ── 보조: 별자리 선
	_update_link(g, p, dt)
	# 별 새김: 오래 안 맞으면 사라진다
	for eid in k.marks.keys():
		var m: Dictionary = k.marks[eid]
		m.t -= dt
		if m.e.dead or m.t <= 0.0: k.marks.erase(eid)
	_update_book(g, p, dt)

# ══ 보조: 별자리 선
## 머리 위 초승달 (선이 시작하는 자리)
func _origin(p) -> Vector2:
	return Vector2(p.x, p.y - 26.0)

func _update_link(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var every: float = LINK.every * (WIDE.every if p.up.widesky >= 2 else 1.0)
	k.ln_cd -= dt
	if not p.firing: k.ln_cd = max(k.ln_cd, 0.15)
	elif k.ln_cd <= 0.0 and k.cast.is_empty():
		var nodes: Array = _pick_nodes(g, p)
		if nodes.is_empty(): k.ln_cd = 0.15
		else:
			k.ln_cd += every
			k.cast = {"t": 0.0, "nodes": nodes, "penta": p.up.pentagram > 0}
			for e in nodes: _vfx(g, p, "astreap-star", e.x, e.y, 0.55)
			if p.up.brand >= 2: _brand_clear(g, nodes)
	if not k.cast.is_empty():
		k.cast.t += dt
		if k.cast.t >= LINK.warn:
			_link_fire(g, p, k.cast)
			k.cast = {}
	for bm in k.beams: bm.t += dt
	k.beams = k.beams.filter(func(bm): return bm.t < LINK.life)
	# 천구 그물: 남은 선이 탄을 지우고 선 위의 적을 친다 (적마다 한 번)
	for nt in k.nets: nt.t -= dt
	k.nets = k.nets.filter(func(nt): return nt.t > 0.0)
	if not k.nets.is_empty():
		for b in g.bul:
			if b.dead: continue
			var bq := Vector2(b.x, b.y)
			for nt in k.nets:
				if Geometry2D.get_closest_point_to_segment(bq, nt.a, nt.b).distance_to(bq) < LINK.w * 0.5 + b.b.r:
					g.block_bullet(b)
					break
		for e in g.foes:
			if e.dead: continue
			var q := Vector2(e.x, e.y)
			for nt in k.nets:
				if Geometry2D.get_closest_point_to_segment(q, nt.a, nt.b).distance_to(q) < LINK.w * 0.5 + e.r:
					g.hurt(e, NET.dps * dt, p.idx, "sub")
					break

## 별자리를 이을 적: 초승달에서 가장 가까운 적, 그다음은 앞 적에게서 가장 가까운 적… (오망성이면 가장 강한 적 하나)
func _pick_nodes(g, p) -> Array:
	var rng: float = LINK.range * (WIDE.range if p.up.widesky > 0 else 1.0)
	var o: Vector2 = _origin(p)
	if p.up.pentagram > 0:
		var best = null
		for e in g.foes:
			if e.dead or e.y < -4.0 or (e.boss and (g.foe_away(e) or g.boss_invuln(e))): continue
			if Vector2(e.x, e.y).distance_to(o) > rng: continue
			if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
		return [] if best == null else [best]
	var n: int = LINK.n + (WIDE.n if p.up.widesky > 0 else 0)
	var nodes: Array = []
	var at: Vector2 = o
	for i in n:
		var best = null
		var bd: float = rng if i == 0 else LINK.hop
		for e in g.foes:
			if e.dead or e.nohome or e.y < -4.0 or nodes.has(e) or (e.boss and g.foe_away(e)): continue
			var d: float = Vector2(e.x, e.y).distance_to(at)
			if d < bd:
				bd = d
				best = e
		if best == null: break
		nodes.append(best)
		at = Vector2(best.x, best.y)
	return nodes

## 별자리 선분들: 초승달 → 첫 적 → 다음 적… (오망성이면 적 둘레 다섯 별을 하나 걸러 잇는다)
func _segments(p, cast: Dictionary) -> Array:
	var segs: Array = []
	var nodes: Array = cast.nodes
	if cast.penta:
		var e = nodes[0]
		var pts: Array = _penta_pts(e, cast.t)
		for i in 5: segs.append([pts[i], pts[(i + 2) % 5]])
		return segs
	var prev: Vector2 = _origin(p)
	for e in nodes:
		var q := Vector2(e.x, e.y)
		segs.append([prev, q])
		prev = q
	return segs

func _penta_pts(e, t: float) -> Array:
	var r: float = max(PENTA.r, e.r + 8.0)
	var pts: Array = []
	for i in 5: pts.append(Vector2(e.x, e.y) + Vector2.from_angle(UP + i * TAU / 5.0 + t * 1.5) * r)
	return pts

func _link_fire(g, p, cast: Dictionary) -> void:
	var k: Dictionary = p.kit
	var segs: Array = _segments(p, cast)
	var me := Vector2(p.x, p.y)
	var hit := {}
	for i in segs.size():
		var a: Vector2 = segs[i][0]
		var b: Vector2 = segs[i][1]
		k.beams.append({"a": a, "b": b, "t": 0.0})
		if p.up.skynet > 0: k.nets.append({"a": a, "b": b, "t": NET.t})
		for e in g.foes:
			if e.dead: continue
			var key: String = str(e.id) + (":" + str(i) if cast.penta else "")   # 오망성은 선마다 따로 친다
			if hit.has(key): continue
			var q := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) > LINK.w * 0.5 + e.r: continue
			hit[key] = true
			var d: float = q.distance_to(me)
			var dmg: float = lerp(LINK.near, LINK.far, clamp((d - LINK.d0) / (LINK.d1 - LINK.d0), 0.0, 1.0)) * (PENTA.k if cast.penta else 1.0)
			g.hurt(e, dmg, p.idx, "sub")
			if p.up.brand > 0: g.vuln(e, BRAND.t, BRAND.vuln)
			# 진화 별자리 지도: 선이 별을 새긴다 (오망성이어도 한 번 그을 때 적마다 한 번)
			if p.up.get("evo_astrea", 0) > 0 and p.up.engrave > 0 and not hit.has("atlas:" + str(e.id)):
				hit["atlas:" + str(e.id)] = true
				_engrave(g, p, e, ATLAS.stack)
	for e in cast.nodes:
		if not e.dead: _vfx(g, p, "astreap-glyph-pop", e.x, e.y, 1.3)
	g.shake = max(g.shake, 0.03)
	_sfx(g, "tick", 0.2, 0.45)

## 진화 별자리 지도: 박힌 별에서 가까운 적 n 명에게 별자리 선이 곧바로 이어진다 (앞 적에게서 다음 적으로)
func _atlas(g, p, e) -> void:
	var k: Dictionary = p.kit
	var at := Vector2(e.x, e.y)
	var done: Array = [e]
	for i in ATLAS.n:
		var best = null
		var bd: float = ATLAS.hop
		for f in g.foes:
			if f.dead or f.nohome or f.y < -4.0 or done.has(f) or (f.boss and g.foe_away(f)): continue
			var d: float = Vector2(f.x, f.y).distance_to(at)
			if d < bd:
				bd = d
				best = f
		if best == null: break
		var q := Vector2(best.x, best.y)
		k.beams.append({"a": at, "b": q, "t": 0.0})
		g.hurt(best, ATLAS.dmg, p.idx, "sub")
		done.append(best)
		at = q

## 성좌 낙인 2: 별이 박힐 때 둘레 탄을 지운다
func _brand_clear(g, nodes: Array) -> void:
	for e in nodes:
		var q := Vector2(e.x, e.y)
		for b in g.bul:
			if not b.dead and q.distance_to(Vector2(b.x, b.y)) < BRAND.clear_r + e.r * 0.5 + b.b.r: g.block_bullet(b)

# ══ 대시: 페이지 넘김
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = false
	k.flow = 0.0
	if p.up.astrea_rule > 0: _rule(g, p, p.dash_from)
	_vfx(g, p, "astreap-page", p.dash_from.x, p.dash_from.y, 0.8)
	_sfx(g, "tick", 0.05, 0.4)
	if p.up.between > 0:
		# 행간: 지나온 길에 글자가 한 줄로 맺혔다가 한꺼번에 날아간다 (맺힌 동안은 판정 없음)
		var a: Vector2 = p.dash_from
		var b: Vector2 = p.dash_to
		for i in LINES.n:
			var q: Vector2 = a.lerp(b, (i + 0.5) / LINES.n)
			_glyph(g, p, q.x, q.y, UP, {"dmg": LINES.dmg, "src": "dash", "sp": 0.0, "r": -999.0, "hold": LINES.hold + i * 0.02, "hold0": LINES.hold + i * 0.02,
				"alpha": 0.55, "child": true, "life": LINES.hold + 3.0})

## 별 긋기: 떠난 자리에 별을 박고, 앞 별이 남아 있으면 두 별을 지나는 선을 화면 끝까지 긋는다 (적마다 한 번)
func _rule(g, p, at: Vector2) -> void:
	var k: Dictionary = p.kit
	_vfx(g, p, "astreap-star", at.x, at.y, 0.7)
	if not k.star.is_empty() and k.star.at.distance_to(at) >= RULE.min:
		var dir: Vector2 = (at - k.star.at).normalized()
		var a: Vector2 = at - dir * 560.0
		var b: Vector2 = at + dir * 560.0
		k.beams.append({"a": a, "b": b, "t": 0.0})
		for e in g.foes:
			if e.dead or e.y < -10.0: continue
			var q := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) > RULE.w * 0.5 + e.r: continue
			g.hurt(e, RULE.dmg, p.idx, "dash")
			_vfx(g, p, "astreap-glyph-pop", e.x, e.y, 1.3)
		g.shake = max(g.shake, 0.05)
		_sfx(g, "tick", 0.05, 0.6)
	k.star = {"at": at, "t": RULE.t}

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and not p.kit.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.shown: _appear(g, p)

func _appear(g, p) -> void:
	var k: Dictionary = p.kit
	k.shown = true
	var at: Vector2 = p.dash_to
	var big: float = NEXT.r_k if p.up.nextpage > 0 else 1.0
	var r: float = ARRIVE.r * big
	_vfx(g, p, "astreap-page", at.x, at.y, 0.8, true)
	_vfx(g, p, "astreap-star", at.x, at.y - 4.0, 0.8 * big)
	g.shake = max(g.shake, 0.05)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < r + e.r: g.hurt(e, ARRIVE.dmg, p.idx, "dash")
	if p.up.nextpage > 0:
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)

# ══ 버스트: 금서 개방
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var n: int = maxi(BOOK.pages, int(round(BOOK.pages * p.mods.bdur)))
	var last: float = BOOK.open + (n - 1) * BOOK.gap + BOOK.flip
	k.book = {"t": 0.0, "n": n, "pages": [], "seal_at": last, "sealed": false, "end": last + BOOK.seal, "tx": clamp(p.x, 50.0, C.W - 50.0), "seed": k.n}
	for i in n: k.book.pages.append({"t0": BOOK.open + i * BOOK.gap, "y": -12.0, "hit": {}, "done": false, "dir": 1.0 if i % 2 == 0 else -1.0})
	k.obl = 0
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = max(g.shake, 0.15)
	_sfx(g, "powerup", 0.1, 0.9)
	if p.up.hush > 0: g.slow_bullets(HUSH.t, HUSH.k)
	if p.up.hush >= 2: k.hush_t = HUSH.after * p.mods.bdur + last

func _page_y(bk: Dictionary, pg: Dictionary) -> float:
	var u: float = clamp((bk.t - pg.t0) / BOOK.flip, 0.0, 1.0)
	return lerp(-12.0, C.H + 16.0, (1.0 - cos(u * PI)) * 0.5)

func _update_book(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var bk: Dictionary = k.book
	if bk.is_empty(): return
	var t0: float = bk.t
	bk.t += dt
	if t0 < BOOK.open * 0.35 and bk.t >= BOOK.open * 0.35:
		# 사슬이 끊어진다
		_sfx(g, "clear", 0.1, 0.6)
		g.shake = max(g.shake, 0.2)
	for pg in bk.pages:
		if bk.t < pg.t0 or pg.done: continue
		if not pg.has("started"):
			pg.started = true
			_sfx(g, "dash", 0.1, 0.7)
		var y0: float = pg.y
		var y1: float = _page_y(bk, pg)
		pg.y = y1
		# 가장자리가 지나간 띠의 적과 탄
		for e in g.foes:
			if e.dead or pg.hit.has(e.id) or e.y < -10.0: continue
			if e.y + e.r < y0 - BOOK.band * 0.5 or e.y - e.r > y1 + BOOK.band * 0.5: continue
			if e.boss and g.boss_invuln(e): continue
			pg.hit[e.id] = true
			g.hurt(e, BOOK.dmg, p.idx, "burst")
			_vfx(g, p, "astreap-star", e.x, e.y, 1.1 if e.boss else 0.8)
			if e.boss:
				g.shake = max(g.shake, 0.25)
				_sfx(g, "boom", 0.1, 0.6)
		for b in g.bul:
			if b.dead or b.y < y0 - BOOK.band or b.y > y1 + BOOK.band * 0.5: continue
			if p.up.oblivion > 0 and k.obl < OBLIV.max:
				k.obl += 1
				_glyph(g, p, b.x, b.y, UP + sin(k.obl * 1.7) * 0.8, {"dmg": OBLIV.dmg, "src": "burst", "child": true, "range": 520.0, "life": 2.6, "sc": 0.85})
			g.block_bullet(b)
		g.shake = max(g.shake, 0.04)
		if y1 >= C.H + 15.0:
			pg.done = true
			# 넘어간 책장의 별자리가 떨어져 나와 적을 쫓는다
			for i in BOOK.stars:
				var x: float = fposmod(i * 61.0 + bk.seed * 23.0 + pg.t0 * 97.0, C.W - 40.0) + 20.0
				_glyph(g, p, x, C.H - 30.0 - (i % 3) * 40.0, UP + sin(i * 2.3) * 0.6, {"dmg": BOOK.star_dmg, "src": "burst", "child": true, "range": 520.0,
					"life": 2.6, "sc": 1.2, "sp0": 160.0})
	# 봉인: 마지막 장이 지나면 마법진이 맺혔다가 닫힌다
	if not bk.sealed and bk.t >= bk.seal_at:
		bk.sealed = true
		_vfx(g, p, "astreap-seal", C.W / 2.0, 150.0, 1.4)
		_sfx(g, "ready", 0.1, 0.7)
	if bk.sealed and not bk.has("shut") and bk.t >= bk.seal_at + BOOK.seal_hit:
		bk.shut = true
		g.shake = max(g.shake, 0.4)
		if p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash: g.flash = max(g.flash, 0.08)
		_sfx(g, "boom", 0.1, 0.8)
		_sfx(g, "clear", 0.1, 0.8)
		for e in g.foes:
			if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
			g.hurt(e, BOOK.fin, p.idx, "burst")
			_vfx(g, p, "astreap-glyph-pop", e.x, e.y, 1.6)
		for b in g.bul: g.block_bullet(b)
		if p.up.unseal > 0:
			for i in UNSEAL.n:
				var a: float = i * TAU / UNSEAL.n
				_glyph(g, p, C.W / 2.0 + cos(a) * 50.0, 150.0 + sin(a) * 50.0, a, {"dmg": UNSEAL.dmg, "src": "burst", "child": true, "range": 520.0,
					"life": 2.6, "sp0": 180.0, "sc": 1.1})
	if bk.t >= bk.end: k.book = {}

# ══ 그리기
## 적 아래: 버스트의 밤하늘과 넘어가는 책장 (보스를 가리지 않게)
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var bk: Dictionary = k.book
	if bk.is_empty(): return
	var t: float = bk.t
	var a: float = clamp(t / 0.4, 0.0, 1.0) * clamp((bk.end - t) / 0.5, 0.0, 1.0)
	# 서고의 밤: 남보라로 어두워지고 별이 반짝인다
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), D.tc(Color(NAVY, 0.42 * a)))
	for i in 40:
		var x: float = fposmod(i * 67.0 + bk.seed * 13.0, C.W)
		var y: float = fposmod(i * 113.0 + bk.seed * 7.0, C.H)
		var tw: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(g.time * (2.0 + i % 5) + i))
		c.draw_rect(Rect2(x, y, 1, 1), D.tc(Color(PGOLD if i % 4 == 0 else LAV, 0.7 * a * tw)))
	# 금서에서 하늘 끝으로 솟는 별빛 기둥 (책장이 넘어가는 동안)
	if t > BOOK.open * 0.4 and t < bk.seal_at:
		var la: float = clamp((t - BOOK.open * 0.4) / 0.3, 0.0, 1.0) * clamp((bk.seal_at - t) / 0.3, 0.0, 1.0)
		var bx: float = p.x
		var top := Vector2(bx, -10.0)
		var bot := Vector2(bx, p.y - 58.0)
		D.beam(c, g, bot, -PI / 2.0, bot.y - top.y, 15.0, VIOLET, 0.8 * la, true, 0.5)
	# 책장: 화면 위쪽 모서리에 묶여 아래로 넘어온다. 넘어온 면은 옅은 종이 + 글줄 + 별자리, 가장자리는 말려 빛난다
	for i in bk.pages.size():
		var pg: Dictionary = bk.pages[i]
		if t < pg.t0: continue
		var y: float = pg.y
		var fade: float = 1.0 if not pg.done else 0.0
		if pg.done: continue
		var curl: float = 10.0 + 6.0 * sin(clamp((t - pg.t0) / BOOK.flip, 0.0, 1.0) * PI)
		# 종이 면 (넘어온 곳)
		c.draw_rect(Rect2(0, 0, C.W, max(0.0, y - curl)), D.tc(Color(PAPER, 0.13 * fade)))
		# 글줄: 짧은 획들이 줄지어 있고 군데군데 빈칸
		var ly := 14.0
		while ly < y - curl - 4.0:
			var x := 10.0
			var row: int = int(ly / 12.0)
			while x < C.W - 10.0:
				var w: float = 3.0 + fposmod(x * 0.37 + row * 5.3, 6.0)
				if fposmod(x * 0.11 + row * 1.7 + i, 5.0) > 0.7: c.draw_rect(Rect2(x, ly, w, 1), D.tc(Color(VIOLET, 0.35 * fade)))
				x += w + 3.0
			ly += 12.0
		# 별자리 자수: 책장마다 다른 다섯 별과 선
		var pts: Array = []
		for j in 5:
			var sx: float = fposmod(j * 53.0 + i * 91.0 + bk.seed * 11.0, C.W - 60.0) + 30.0
			var sy: float = 30.0 + fposmod(j * 71.0 + i * 37.0, 200.0)
			if sy < y - curl - 6.0: pts.append(Vector2(sx, sy))
		for j in range(1, pts.size()): c.draw_line(pts[j - 1], pts[j], D.tc(Color(GOLD, 0.35 * fade)), 1.0)
		for q in pts:
			c.draw_rect(Rect2(q.x - 1, q.y, 3, 1), D.tc(Color(PGOLD, 0.8 * fade)))
			c.draw_rect(Rect2(q.x, q.y - 1, 1, 3), D.tc(Color(PGOLD, 0.8 * fade)))
		# 말린 가장자리: 밝은 띠 + 흰 심지 + 아래 그림자. 한쪽으로 조금 기울어 넘어가는 느낌
		var tilt: float = pg.dir * 10.0 * (1.0 - clamp((t - pg.t0) / BOOK.flip, 0.0, 1.0))
		var l0 := Vector2(-4, y - curl + tilt)
		var r0 := Vector2(C.W + 4, y - curl - tilt)
		var l1 := Vector2(-4, y + tilt)
		var r1 := Vector2(C.W + 4, y - tilt)
		# 말린 종이 띠: 위(종이 안쪽, 연보라)에서 아래(밝은 종이)로
		c.draw_polygon(PackedVector2Array([l0, r0, r1, l1]), PackedColorArray([D.tc(Color(LAV, 0.25)), D.tc(Color(LAV, 0.25)), D.tc(Color(PAPER, 0.7)), D.tc(Color(PAPER, 0.7))]))
		# 가장자리를 따라 흐르는 글자 반짝임
		for j in 9:
			var gx: float = fposmod(j * 31.0 + g.time * 90.0 * pg.dir, C.W)
			var gy: float = lerp(l1.y, r1.y, gx / C.W) - 2.0
			c.draw_rect(Rect2(gx, gy, 2, 1), D.tc(Color(PGOLD if j % 3 == 0 else VIOLET, 0.9)))
		c.draw_line(l1, r1, Color(1, 1, 1, 0.95), 1.5)
		c.draw_line(l0, r0, D.tc(Color(LAV, 0.8)), 1.0)
		c.draw_polygon(PackedVector2Array([l1, r1, r1 + Vector2(0, 10), l1 + Vector2(0, 10)]),
			PackedColorArray([Color(NAVY, 0.45), Color(NAVY, 0.45), Color(NAVY, 0.0), Color(NAVY, 0.0)]))
		D.streak(c, l1, r1, LAV, 0.9, 2.5)
		D.streak(c, r1, l1, LAV, 0.9, 2.5)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	var hidden: bool = p.dash_t > 0.0 and g.dash_k(p) < 0.5
	# 머리 위 초승달과 글줄 자리: 쏘는 동안 옅게
	if p.firing and not hidden:
		var o: Vector2 = _origin(p)
		c.draw_arc(o + Vector2(0, -1), 3.0, PI * 0.35, PI * 1.65, 10, D.tc(Color(GOLD, 0.8)), 1.0, true)
	# 이어 쓰기: 글줄 밑에 자라는 금빛 밑줄. 다 차면 반짝인다
	if p.up.astrea_flow > 0 and k.flow > 0.02 and not hidden:
		var fw: float = 14.0 * k.flow
		var fy: float = p.y - GLY.y + 5.0
		D.streak(c, Vector2(p.x - fw, fy), Vector2(p.x + fw, fy), PGOLD, 0.35 + 0.35 * k.flow + (0.2 * sin(g.time * 8.0) if k.flow >= 1.0 else 0.0), 1.0)
	# 별 긋기: 떠난 자리에 남은 별과, 지금 대시하면 그어질 선(흐린 점선)
	if not k.star.is_empty():
		var sa: float = clamp(k.star.t / 0.5, 0.0, 1.0)
		var st: Vector2 = k.star.at
		D.ring(c, st, 5.0 + sin(g.time * 6.0), GOLD, 0.6 * sa, 0.0, TAU, 1.0)
		c.draw_line(st - Vector2(0, 6), st + Vector2(0, 6), D.tc(Color(PGOLD, sa)), 1.0)
		c.draw_line(st - Vector2(4, 0), st + Vector2(4, 0), D.tc(Color(PGOLD, sa)), 1.0)
		var me := Vector2(p.x, p.y)
		if p.local and p.firing and st.distance_to(me) >= RULE.min:
			var sd: Vector2 = (me - st).normalized()
			_dotted(c, me - sd * 560.0, me + sd * 560.0, g.time, 0.22 * sa)
	# 별 새김: 적 둘레에 새겨진 별 (모인 수만큼)
	if p.up.engrave > 0:
		var need: int = ENGRAVE.need[mini(p.up.engrave, 2) - 1]
		for eid in k.marks:
			var m: Dictionary = k.marks[eid]
			var e = m.e
			if e.dead or m.n <= 0: continue
			var rr: float = e.r + 5.0
			for i in m.n:
				var an: float = -g.time * 1.2 + i * TAU / need
				var q := Vector2(e.x, e.y) + Vector2(cos(an), sin(an) * 0.6) * rr
				c.draw_rect(Rect2(q.x, q.y, 1, 1), D.tc(PGOLD) if i % 2 == 0 else D.tc(LAV))
			if m.n >= need - 2: D.ring(c, Vector2(e.x, e.y), rr + 2.0, GOLD, 0.35 + 0.3 * sin(g.time * 18.0), 0.0, TAU, 1.0)
	# 별자리 예고: 별이 박히는 동안 점선이 흘러가며 이어진다
	if not k.cast.is_empty():
		var u: float = clamp(k.cast.t / LINK.warn, 0.0, 1.0)
		for sg in _segments(p, k.cast): _dotted(c, sg[0], sg[1], g.time, 0.5 + 0.5 * u)
		for e in k.cast.nodes:
			if e.dead: continue
			var r: float = 9.0 * (1.0 - u) + 3.0
			D.ring(c, Vector2(e.x, e.y), r + e.r * 0.3, GOLD, 0.3 + 0.6 * u, 0.0, TAU, 1.0)
	# 별자리 광선: 바깥 보라 → 연보라 → 흰 심지, 빠르게 가늘어진다. 꼭짓점에 별
	for bm in k.beams:
		var v: float = bm.t / LINK.life
		var kk: float = 1.0 - v * v
		var w: float = LINK.w * (1.0 - 0.6 * v)
		D.beam(c, g, bm.a, (bm.b - bm.a).angle(), bm.a.distance_to(bm.b), w * 3.0, LAV, kk)
		D.streak(c, bm.a, bm.b, LAV, 0.7 * kk, w * 0.6)
		for q in [bm.a, bm.b]:
			var L: float = 5.0 * kk + 1.0
			c.draw_line(q - Vector2(0, L), q + Vector2(0, L), D.tc(Color(PGOLD, kk)), 1.0)
			c.draw_line(q - Vector2(L * 0.6, 0), q + Vector2(L * 0.6, 0), D.tc(Color(PGOLD, kk)), 1.0)
	# 천구 그물: 남은 선이 숨쉬듯 빛난다
	for nt in k.nets:
		var na: float = clamp(nt.t / 0.3, 0.0, 1.0) * (0.55 + 0.25 * sin(g.time * 12.0))
		c.draw_line(nt.a, nt.b, D.tc(Color(VIOLET, 0.4 * na)), 3.0, true)
		c.draw_line(nt.a, nt.b, D.tc(Color(LAV, 0.9 * na)), 1.0, true)
	# 순간이동: 흩어진 별가루가 도착점으로 흘러가고, 도착 자리에 책장 범위가 맺힌다
	if p.dash_t > 0.0 and p.dash_kind == "teleport" and not k.shown:
		var dk: float = clamp(g.dash_k(p) / 0.5, 0.0, 1.0)
		var fr: Vector2 = p.dash_from
		var to: Vector2 = p.dash_to
		for i in 7:
			var q3: float = clamp(dk * 1.3 - i * 0.05, 0.0, 1.0)
			var mp: Vector2 = fr.lerp(to, q3) + Vector2(sin(i * 2.3 + q3 * 6.0) * 5.0, cos(i * 1.7 + q3 * 5.0) * 4.0) * (1.0 - q3)
			c.draw_rect(Rect2(roundf(mp.x), roundf(mp.y), 1, 1), D.tc(PGOLD) if i % 3 == 0 else D.tc(LAV))
		var lr: float = ARRIVE.r * (NEXT.r_k if p.up.nextpage > 0 else 1.0)
		D.ring(c, to, lr * (1.0 - 0.5 * dk), VIOLET, 0.3 + 0.4 * dk, 0.0, TAU, 1.0)
	# 금서: 머리 위에서 열리고, 책장이 넘어가는 동안 펼친 채로 떠 있다
	var bk: Dictionary = k.book
	if not bk.is_empty() and t_ok(bk):
		var sh = fxs.get("astreap-tome")
		if sh:
			var fr2: int = mini(int(bk.t * sh.fps), sh.n - 1)
			var al: float = clamp((bk.seal_at + 0.3 - bk.t) / 0.3, 0.0, 1.0)
			D.fx_frame(c, sh, fr2, p.x, p.y - 38.0 + sin(g.time * 3.0) * 1.0, 0.8, Color(1, 1, 1, al))

func t_ok(bk: Dictionary) -> bool:
	return bk.t < bk.seal_at + 0.3

## 흘러가는 점선 (별자리 예고)
func _dotted(c: CanvasItem, a: Vector2, b: Vector2, tm: float, k: float) -> void:
	var L: float = a.distance_to(b)
	if L < 1.0: return
	var dir: Vector2 = (b - a) / L
	var s: float = fposmod(tm * 40.0, 6.0)
	while s < L:
		var q: Vector2 = a + dir * s
		c.draw_line(q, a + dir * min(s + 2.5, L), D.tc(Color(LAV, 0.8 * k)), 1.0)
		s += 6.0
