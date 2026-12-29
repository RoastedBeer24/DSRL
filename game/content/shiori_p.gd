# 시오리 — 혼을 거두는 사신 (보스였던 캐릭터, GDD 3.8). 저승 등불 거리의 원래 보스. 무표정하고 규칙에 엄격하다.
# 키트: 따라가는 푸른 혼불(흔들리며 떠올랐다가 불이 붙어 쫓아간다) / 낫 베기(앞을 크게 휘두르는 호 + 짧게 날아가는 낫바람, 가까울수록 셈) /
#       낫 돌진(지나간 자리가 잠시 뒤 베이며 갈라진다) / 버스트 '혼 거두기'(등불을 들어 화면의 탄과 적에게서 혼을 뽑아 거둬들이고,
#       화면을 가르는 낫 일섬으로 터뜨린 뒤 거둔 혼을 혼불로 되돌려 보낸다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/shiorip-*.js → assets/fx/.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해는 g.hurt 가 호스트에서만 준다.
# 보기용 이펙트는 판정 없는 탄(dmg 0, r -999)이나 p.kit 의 목록으로 그린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const AS = preload("res://game/core/assets.gd")
const UP := -PI / 2.0
const SOUL := Color("5a8aff")        # 혼불 본색
const PALE := Color("b0d0ff")        # 혼불 밝은 색
const DEEP := Color("2040a0")
const CRIMSON := Color("ff4a6a")     # 붉은 끈 방울
const WARM := Color("ff9a4a")        # 등롱 종이 불빛

var id := "shiori"
var name := "시오리"
var title := "혼을 거두는 사신"
var asset := "shiori"          # assets/characters/shiori-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/shiori-portrait-*)
var color := Color("8ab0ff")
var unlock := true
var unlock_boss := "shiori"    # 보스 시오리를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "shiori"        # 혼자 할 때 보스 시오리가 나오지 않는다
# 대화 표정: 보스 초상화는 base·angry·soft 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다 (무표정한 아이라 대부분 base)
var face_alias := {"smile": "soft", "laugh": "soft", "grin": "soft", "smug": "base", "smirk": "base", "sad": "soft", "cry": "soft",
	"teary": "soft", "serious": "base", "surprised": "base", "flustered": "soft", "shock": "angry", "resolute": "angry", "damaged": "angry", "pout": "angry"}
# 대시: 낫을 앞세운 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "charge"}

# ── 기본 공격: 혼불. gap 초마다 어깨 양쪽에서 번갈아 하나씩. sp0 으로 흔들리며 떠오르다 hot 초 뒤 불이 붙어 acc 로 sp 까지, turn0 → turn 으로 쫓는다
#    kick 바깥으로 벌어지는 각(저속 focus), wob 흔들림 세기 (임시값)
const WISP := {"gap": 0.085, "dmg": 5.5, "sp0": 140.0, "sp": 420.0, "acc": 1500.0, "turn0": 1.2, "turn": 5.5, "hot": 0.11,
	"kick": 0.6, "focus": 0.16, "wob": 6.0, "range": 340.0, "life": 2.2}
# ── 보조: 낫 베기. gap 초마다 앞을 크게 휘두른다(좌우 번갈아). 반지름 r, 호 span 안의 적에게 dmg.
#    휘두른 날에서 낫바람이 wave_sp 로 wave_life 초 날아가며 적 pen 명을 꿰뚫는다. 피해는 flat 초까지 near, 그 뒤 far 로 준다 (임시값)
const SCY := {"gap": 0.78, "r": 46.0, "span": 2.5, "dmg": 6.0, "wave_sp": 290.0, "wave_life": 0.44, "near": 12.0, "far": 4.0, "flat": 0.14,
	"wave_r": 11.0, "pen": 3, "fx_t": 0.34}
# ── 대시: 낫 돌진. 닿은 적에게 dmg(돌진 한 번에 한 번). 지나간 자리가 delay 초 뒤 베여 갈라진다(폭 w, 피해 dmg, 양끝 ext 만큼 더)
#    (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const RUSH := {"dmg": 36.0, "r": 15.0}
const CUT := {"delay": 0.32, "w": 10.0, "dmg": 34.0, "ext": 14.0, "fade": 0.35}
# ── 버스트 혼 거두기 (임시값)
#   rise 등불이 떠오르는 시간. from 초부터 spread 초에 걸쳐 거두는 반경이 화면 전체로 넓어지며 탄을 혼으로 거둔다.
#   그동안 적(최대 tether_n)에게 혼 사슬이 걸려 초당 tether_dps. cut 초부터 난도질 fl_n 번(fl_gap 간격, 한 번에 slash × fl_k), 이어 낫 일섬(나머지 몫).
#   그 뒤 release 초 동안 혼불 base 개 + 거둔 탄 per 개마다 하나(최대 extra) 를 되돌려 보낸다(하나 wisp_dmg). end 초에 끝
const HARV := {"rise": 0.35, "from": 0.25, "spread": 1.0, "cut": 1.75, "tether_dps": 40.0, "tether_n": 10, "slash": 150.0,
	"base": 12, "per": 2, "extra": 18, "wisp_dmg": 11.0, "release": 0.6, "end": 3.0, "lan_dy": 46.0,
	"fl_n": 7, "fl_gap": 0.1, "fl_k": 0.06, "fl_len": 210.0}   # 난도질: 일섬 앞 빠른 베기 fl_n 번, 한 번에 slash × fl_k (나머지는 마지막 일섬)

# ── 고유 강화 수치 (임시값)
const BIG := {"gap": 0.4, "dmg": 30.0, "bits": 2, "bit_dmg": 5.0}           # 큰 혼불
const TRAIN := {"k": 0.62, "wob": 11.0}                                    # 혼불 행렬: 둘씩, 한 발 k 배, 서로 꼬인다
const MARK := {"max": [8, 12], "dmg": [1.1, 1.2], "keep": 4.0, "every": 10}  # 넋 표식: 최대, 하나당 피해, 유지 초, 2단계 표식 every 개마다 혼불 하나
const WIDE := {"k": 1.3, "dmg": 1.1, "clear": 9.0}                         # 큰 낫
const RETURN := {"t": 0.2, "k": 0.35}                                      # 되베기
const MOONB := {"sp": 250.0, "life": 1.9, "pen": 5, "dmg": 9.0, "sc": 1.55, "gap_k": 1.15}   # 초승달 날
const BRAND := {"t": 3.0, "k": 0.08, "n": 3, "dmg": 8.0}                    # 저승 낙인
const ALL := {"max": 60, "k": 1.2}                                         # 만혼 해방
const LROW := {"t": 10.0, "gap": 0.35, "dmg": 6.0}                          # 등롱 행렬
const LEDGER := {"per": 8, "k": 0.05, "cap": 0.5, "per2": 20, "k2": 0.03, "cap2": 0.18}   # 저승 장부 (성장형)
const STEP := {"max": 6, "r": 14.0, "dmg": 9.0}                             # 사신의 발
const DEEPC := {"k": 1.6, "w": 1.5, "stay": 1.5, "dps": 30.0}               # 깊게 벤 자리
const EVO := {"wait": 0.4, "self": 0.6, "r": 30.0, "k": 0.5}              # 진화 '넋 터뜨리기': 표식이 가득 찬 채 wait 초면 저절로 터진다(표식 피해 self 배, 낙인), 둘레 r 에 k 배

# 상점 카드 (deck.gd). '십자 베기': 벤 자리가 stay 초 남고, 새로 벤 금이 남은 금과 엇갈리면 엇갈린 자리가 반지름 r 로 터진다(dmg). 엇갈린 금은 사라진다.
# '빈 낫질': 베기가 아무도 베지 못할 때마다 날이 벼려지고(최대 max), 다음에 벤 적에게 벼린 만큼 dmg 씩 더 (임시값)
const CROSS := {"stay": 5.0, "max": 3, "r": 34.0, "dmg": 110.0}
const WHET := {"max": 4, "dmg": [6.0, 10.0]}

var stats := {"speed": 154.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"…거둘 혼은 다 거뒀다. 장부에 적어 두지.\"", "lose": "\"…내 차례가 아니었던 모양이다. 다음엔 놓치지 않는다.\""}
var info := {
	"world": "저승 등불 거리의 하늘",
	"intro": "저승의 사신들을 거느리는 사신 대장. 정확하고 침착하지만, 혼의 이름을 하나하나 불러 준다. 상제와 엔쥬의 명을 받아 균열을 막으러 파견되었다. 염라 엔쥬를 모시고, 일상에서는 그를 돌본다.",
	"trait": "혼불이 흔들리며 떠올랐다가 적을 쫓는다. 가까이 붙으면 큰 낫과 낫바람이 큰 피해를 준다.",
	"skills": [
		["기본 공격", "혼불. 어깨 양쪽에서 번갈아 떠올라 흔들리다가, 불이 붙으면 적을 쫓아간다."],
		["보조", "낫 베기. 앞을 크게 휘둘러 벤다. 휘두른 날에서 낫바람이 짧게 날아간다. 가까울수록 세다."],
		["버스트", "혼 거두기. 등불을 들어 화면의 탄과 적에게서 혼을 뽑아 거둬들이고, 빠르게 여러 번 베어 공간을 가르고, 마지막 일섬으로 금을 한꺼번에 깨뜨린 뒤 거둔 혼을 혼불로 돌려보낸다."],
		["대시", "낫을 앞세워 돌진한다. 닿은 적을 베고, 지나간 자리가 잠시 뒤 갈라지며 베인다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "bigwisp", "branch": "기본 · 변형", "name": "큰 혼불", "max": 1, "cat": "atk", "excl": ["wisptrain"],
			"desc": func(_lv): return "%.2f초마다 큰 혼불 하나(피해 %d). 맞으면 작은 혼불 %d개로 갈라져 다른 적을 쫓는다." % [BIG.gap, BIG.dmg, BIG.bits]},
		{"id": "wisptrain", "branch": "기본 · 변형", "name": "혼불 행렬", "max": 1, "cat": "atk", "excl": ["bigwisp"],
			"desc": func(_lv): return "혼불이 둘씩 서로 꼬이며 나간다(한 발 피해 %d%%)." % roundi(TRAIN.k * 100.0)},
		{"id": "soulmark", "branch": "기본", "name": "넋 표식", "max": 2, "cat": "atk",
			"desc": func(lv): return ("혼불이 맞힌 적에 넋 표식이 쌓인다(최대 %d). 낫이 닿으면 표식을 모두 거둬 하나당 피해 %.1f." % [MARK.max[0], MARK.dmg[0]]) if lv == 1 \
				else "표식 최대 %d, 하나당 %.1f. 거둔 표식 %d개마다 혼불 하나가 다시 날아간다." % [MARK.max[1], MARK.dmg[1], MARK.every]},
		{"id": "widescythe", "branch": "보조", "name": "큰 낫", "max": 2, "cat": "atk",
			"desc": func(lv): return "베는 범위와 낫바람이 %.1f배 커지고, 낫바람 피해 +%d%%." % [WIDE.k, roundi((WIDE.dmg - 1.0) * 100.0)] if lv == 1 \
				else "낫바람이 닿은 적 탄을 거둔다(지운다)."},
		{"id": "returnslash", "branch": "보조 · 변형", "name": "되베기", "max": 1, "cat": "atk", "excl": ["moonblade"],
			"desc": func(_lv): return "휘두른 뒤 %.1f초에 반대쪽으로 한 번 더 벤다(피해 %d%%)." % [RETURN.t, roundi(RETURN.k * 100.0)]},
		{"id": "moonblade", "branch": "보조 · 변형", "name": "초승달 날", "max": 1, "cat": "atk", "excl": ["returnslash"],
			"desc": func(_lv): return "낫바람이 커다란 초승달이 되어 멀리까지 날아가며 적 %d명을 꿰뚫는다(피해 %d, 멀어도 약해지지 않음). 휘두르는 간격은 조금 길어진다." % [MOONB.pen, MOONB.dmg]},
		{"id": "brand", "branch": "보조", "name": "저승 낙인", "max": 2, "cat": "atk",
			"desc": func(lv): return "낫에 베인 적은 %d초 동안 받는 피해 +%d%%." % [BRAND.t, roundi(BRAND.k * 100.0)] if lv == 1 \
				else "낫으로 쓰러뜨린 적에서 혼불 %d개가 터져 나와 가까운 적을 쫓는다(각 %d)." % [BRAND.n, BRAND.dmg]},
		{"id": "allsouls", "branch": "버스트 · 변형", "name": "만혼 해방", "max": 1, "cat": "atk", "excl": ["lanternrow"],
			"desc": func(_lv): return "거둔 탄 하나하나가 혼불이 되어 돌아온다(최대 %d). 돌려보내는 혼불 피해 +%d%%." % [ALL.max, roundi((ALL.k - 1.0) * 100.0)]},
		{"id": "lanternrow", "branch": "버스트 · 변형", "name": "등롱 행렬", "max": 1, "cat": "atk", "excl": ["allsouls"],
			"desc": func(_lv): return "버스트 뒤 %d초 동안 종이 등롱 둘이 곁에 떠서 혼불을 쏜다." % LROW.t},
		{"id": "ledger", "branch": "버스트", "name": "저승 장부", "max": 2, "cat": "atk",
			"desc": func(lv): return "이번 판에 거둔 혼(쓰러뜨린 적)을 장부에 적는다. 혼 %d개마다 버스트 피해 +%d%% (최대 +%d%%)." % [LEDGER.per, roundi(LEDGER.k * 100.0), roundi(LEDGER.cap * 100.0)] if lv == 1 \
				else "혼 %d개마다 혼불 피해 +%d%% (최대 +%d%%)." % [LEDGER.per2, roundi(LEDGER.k2 * 100.0), roundi(LEDGER.cap2 * 100.0)]},
		{"id": "reaperstep", "branch": "대시 · 변형", "name": "사신의 발", "max": 1, "cat": "atk", "excl": ["shiori_cross"],
			"desc": func(_lv): return "돌진하는 낫이 닿은 탄을 거둔다(지우고 피한 것으로 센다). 거둔 탄마다 혼불 하나(최대 %d)." % STEP.max},
		{"id": "deepcut", "branch": "대시", "name": "깊게 벤 자리", "max": 2, "cat": "atk",
			"desc": func(lv): return "베인 자리의 피해 %.1f배, 폭 %.1f배." % [DEEPC.k, DEEPC.w] if lv == 1 \
				else "베인 자리가 %.1f초 동안 남아 닿은 탄을 지우고 적에게 초당 %d." % [DEEPC.stay, DEEPC.dps]},
		{"id": "evo_shiori", "branch": "진화", "name": "넋 터뜨리기", "max": 1, "cat": "atk", "evo": ["soulmark", "brand"],
			"desc": func(_lv): return "넋 표식이 가득 찬 채 %.1f초면 저절로 터진다(표식 피해 %d%%, 낙인). 둘레 적에게도 %d%%." % [EVO.wait, roundi(EVO.self * 100.0), roundi(EVO.k * 100.0)]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "shiori_cross", "branch": "대시 · 변형", "name": "십자 베기", "max": 1, "cat": "atk", "excl": ["reaperstep"],
			"desc": func(_lv): return "베인 자리에 금이 %d초 남는다. 다른 돌진으로 금을 엇갈려 베면 엇갈린 자리가 크게 터진다(피해 %d)." % [CROSS.stay, CROSS.dmg]},
		{"id": "shiori_whet", "branch": "보조", "name": "벼린 낫", "max": 2, "cat": "atk",
			"desc": func(lv): return "낫이 아무도 베지 못할 때마다 날이 벼려진다(%d번까지). 다음에 벤 적에게 한 번마다 피해 +%d." % [WHET.max, WHET.dmg[lv - 1]]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "scy_cd": 0.25, "swing_dir": 1.0, "swings": [], "pend": [], "wisps": [], "marks": {},
		"rush_hit": {}, "cuts": [], "stay": [], "motes": [], "hv": {}, "lan": Vector2(p.x, p.y - HARV.lan_dy), "lr_t": 0.0, "lr_cd": 0.0,
		"souls": 0, "reaped": 0, "step_n": 0, "ghosts": [], "gk": 0.0, "dash_on": false,
		"lines": [], "xs": [], "whet": 0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_wisp = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		# 꼬리 빛줄은 짧게 (한 칸 전 자리까지): 혼불이 실처럼 이어 보이지 않게
		if tr.size() > 1: D.streak(c, tr[mini(tr.size() - 1, 2 if s.get("big", false) else 1)], Vector2(s.x, s.y), SOUL, 0.5, 1.2 * sc)
		var sh: Dictionary = fxs["shiorip-wisp"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), sc)
	k.draw_wave = func(c, s):
		var u: float = s.t / s.life
		var a: float = clamp((1.0 - u) / 0.35, 0.0, 1.0)
		var sh: Dictionary = fxs["shiorip-crescent"]
		_fx_flip(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, s.get("flip", 1.0), s.get("sc", 1.0) * (1.0 + 0.15 * u), Color(1, 1, 1, a))
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.wisp_hit = func(s, e): _wisp_hit(g, p, s, e)
	k.wave_hit = func(s, e): _scythe_touch(g, p, e, s.x, s.y)
	k.big_hit = func(s, e):
		_vfx(g, p, "shiorip-soulburst", s.x, s.y, 0.0, 0.8)
		_wisp_hit(g, p, s, e)
		for i in BIG.bits:
			_wisp(g, p, s.x, s.y, UP + (i - 0.5) * 2.4 + PI, {"dmg": BIG.bit_dmg, "sc": 0.7, "sp0": 200.0, "skip": {e.id: true}, "child": true})
	# 거둔 혼: 시오리가 쓰러뜨린 적에서 혼 조각이 빠져나와 시오리에게 날아든다 (장부에 적는다)
	g.on("kill", func(e, owner):
		k.marks.erase(e.id)
		if owner != p.idx: return
		k.souls += 1
		_mote(g, p, e.x, e.y, "p")
		if p.up.brand >= 2 and e.last_src == "sub":
			for i in BRAND.n: _wisp(g, p, e.x, e.y, UP + (i - 1) * 1.6, {"dmg": BRAND.dmg, "sc": 0.8, "sp0": 220.0, "src": "sub", "child": true}))

## 오른쪽을 보는 시트를 ang 으로 돌려 그린다. flip -1 이면 위아래(돌린 뒤 좌우)를 뒤집는다 (낫을 반대로 휘두를 때)
func _fx_flip(c: CanvasItem, sh: Dictionary, frame: int, ang: float, x: float, y: float, flip: float, sc: float, mod := Color.WHITE) -> void:
	var i := clampi(frame, 0, sh.n - 1)
	var r: Rect2 = sh.frames[i]
	var s2: Vector2 = Vector2(sc, sc * flip) / float(sh.d)
	c.draw_set_transform(Vector2(x, y) + D.off, ang, s2)
	c.draw_texture_rect_region(sh.tex, Rect2(-sh.pv[i], r.size), r, mod)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D._glow(sh, i, Rect2(-sh.pv[i], r.size), Transform2D(ang, s2, 0.0, Vector2(x, y) + D.off), mod)

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

# ══ 기본 공격: 혼불
func _wisp(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": WISP.sp0, "dmg": WISP.dmg, "r": 4.0, "turn": WISP.turn0, "range": WISP.range, "life": WISP.life,
		"trail_len": 4, "seed": k.n % 8, "ph": float(k.n % 7) * 0.9, "wob": WISP.wob, "owner": p.idx, "src": "main", "wisp": true,
		"draw": k.draw_wisp, "on_hit": k.wisp_hit}
	s.merge(o, true)
	g.add_shot(s)
	k.wisps.append(s)
	return s

func _wisp_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("big", false)) and g.shots.size() < 320: _vfx(g, p, "shiorip-wisp-pop", s.x, s.y, 0.0, 1.3 if s.get("big", false) else 1.0)
	# 저승 장부 2단계: 거둔 혼만큼 혼불이 세진다 (on_hit 은 피해보다 먼저 불린다)
	if p.up.ledger >= 2 and s.get("src", "main") == "main": s.dmg *= 1.0 + _ledger2(p)
	if p.up.soulmark > 0 and not s.get("child", false): _mark(p, e, 3 if s.get("big", false) else 1)

## 진화 넋 터뜨리기: 가득 찬 넋 표식이 낫 없이 터진다 (양쪽에서 같은 시점). 낫으로 거둘 때보다 약하고(EVO.self) 혼불은 돌아오지 않는다. 낙인은 찍힌다
func _evo_pop(g, p, e, m: Dictionary) -> void:
	var dmg: float = MARK.dmg[mini(p.up.soulmark, 2) - 1] * m.n
	m.n = 0
	m.full = 0.0
	if p.up.brand > 0: g.vuln(e, BRAND.t, BRAND.k)
	g.hurt(e, dmg * EVO.self, p.idx, "sub")
	for f in g.foes:
		if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < EVO.r + f.r: g.hurt(f, dmg * EVO.k, p.idx, "sub")
	_vfx(g, p, "shiorip-soulburst", e.x, e.y, 0.0, 1.1)
	for i in 3: _mote(g, p, e.x, e.y, "p", i)

func _ledger1(p) -> float:
	return minf(LEDGER.cap, LEDGER.k * floorf(p.kit.souls / float(LEDGER.per)))

func _ledger2(p) -> float:
	return minf(LEDGER.cap2, LEDGER.k2 * floorf(p.kit.souls / float(LEDGER.per2)))

## 넋 표식 쌓기 (양쪽에서 세어 같은 장면이 보인다)
func _mark(p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var mx: int = MARK.max[mini(p.up.soulmark, 2) - 1]
	var m: Dictionary = k.marks.get(e.id, {"n": 0, "t": 0.0, "e": e})
	m.n = mini(mx, m.n + n)
	m.t = MARK.keep
	k.marks[e.id] = m

## 낫이 적에 닿았다 (베기·낫바람·돌진·베인 자리): 넋 표식을 거두고, 낙인을 찍는다
func _scythe_touch(g, p, e, x: float, y: float) -> void:
	var k: Dictionary = p.kit
	if p.up.brand > 0: g.vuln(e, BRAND.t, BRAND.k)
	if g.shots.size() < 320 and k.n % 2 == 0: _vfx(g, p, "shiorip-wisp-pop", x, y, 0.0, 0.8, Color(1.2, 1.0, 1.1))
	k.n += 1
	if p.up.soulmark <= 0 or not k.marks.has(e.id): return
	var m: Dictionary = k.marks[e.id]
	if m.n <= 0: return
	var lv: int = mini(p.up.soulmark, 2) - 1
	g.hurt(e, MARK.dmg[lv] * m.n, p.idx, "sub")
	_vfx(g, p, "shiorip-soulburst", e.x, e.y, 0.0, 0.7 + 0.04 * m.n)
	for i in mini(m.n, 4): _mote(g, p, e.x, e.y, "p", i)
	if p.up.soulmark >= 2:
		k.reaped += m.n
		while k.reaped >= MARK.every:
			k.reaped -= MARK.every
			_wisp(g, p, e.x, e.y, UP + (k.n % 3 - 1) * 1.4, {"sp0": 240.0, "child": true, "sc": 0.85})
	m.n = 0

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# ── 기본: 혼불
	var big: bool = p.up.bigwisp > 0
	var gap: float = (BIG.gap if big else WISP.gap) * p.mods.rate
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		k.side = -k.side
		var sd: float = k.side
		var kick: float = lerp(WISP.kick, WISP.focus, p.focus)
		if big:
			_wisp(g, p, p.x, p.y - 16.0, UP, {"big": true, "dmg": BIG.dmg, "r": 6.5, "sc": 1.6, "sp0": 110.0, "max": 360.0, "turn_hot": 4.0, "wob": 2.0, "trail_len": 5, "on_hit": k.big_hit})
		elif p.up.wisptrain > 0:
			# 둘이 같은 자리에서 반대로 흔들려 서로 꼬인다
			for j in 2:
				_wisp(g, p, p.x + sd * 7.0, p.y - 8.0, UP + sd * kick * 0.8, {"dmg": WISP.dmg * TRAIN.k, "wob": TRAIN.wob, "ph": PI * j, "sc": 0.9})
		else:
			_wisp(g, p, p.x + sd * 8.0, p.y - 8.0, UP + sd * kick * [0.8, 1.0, 1.15][k.n % 3])
	_update_wisps(g, p, dt)
	# ── 보조: 낫 베기
	k.scy_cd -= dt
	if not p.firing: k.scy_cd = max(k.scy_cd, 0.08)
	elif k.scy_cd <= 0.0:
		k.scy_cd += SCY.gap * (MOONB.gap_k if p.up.moonblade > 0 else 1.0)
		_swing(g, p, k.swing_dir, 1.0)
		if p.up.returnslash > 0: k.pend.append({"t": RETURN.t, "dir": -k.swing_dir})
		k.swing_dir = -k.swing_dir
	for i in range(k.pend.size() - 1, -1, -1):
		var pd: Dictionary = k.pend[i]
		pd.t -= dt
		if pd.t > 0.0: continue
		k.pend.remove_at(i)
		if p.firing: _swing(g, p, pd.dir, RETURN.k)
	for sw in k.swings: sw.t += dt
	k.swings = k.swings.filter(func(sw): return sw.t < SCY.fx_t)
	# 낫바람 피해: 날아간 시간에 따라 near → far
	for s in g.shots:
		if s.get("wave", false) and s.owner == p.idx and not s.dead and not s.get("moon", false):
			var u: float = clamp((s.t - SCY.flat) / (SCY.wave_life - SCY.flat), 0.0, 1.0)
			s.dmg = lerp(SCY.near, SCY.far, u) * s.get("mul", 1.0)
	# 넋 표식: 오래 안 맞으면 사라진다
	for eid in k.marks.keys():
		if not k.marks.has(eid): continue   # 앞에서 쓰러뜨린 적 때문에 목록이 바뀔 수 있다
		var m: Dictionary = k.marks[eid]
		m.t -= dt
		if m.e.dead or m.t <= 0.0:
			k.marks.erase(eid)
			continue
		# 진화 넋 터뜨리기: 가득 찬 채 낫이 닿지 않으면 저절로 터진다
		if p.up.get("evo_shiori", 0) > 0:
			if m.n >= MARK.max[mini(p.up.soulmark, 2) - 1]:
				m.full = m.get("full", 0.0) + dt
				if m.full >= EVO.wait: _evo_pop(g, p, m.e, m)
			else: m.full = 0.0
	_update_cuts(g, p, dt)
	if p.up.shiori_cross > 0: _update_cross(g, p, dt)
	_update_motes(g, p, dt)
	_update_harvest(g, p, dt)
	_update_lanterns(g, p, dt)
	for gh in k.ghosts: gh.t += dt
	k.ghosts = k.ghosts.filter(func(gh): return gh.t < 0.4)

## 혼불: 흔들리며 떠오르다 불이 붙으면 빨라지고 세게 꺾인다
func _update_wisps(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for s in k.wisps:
		if s.dead: continue
		var hot: float = s.get("hot", WISP.hot)
		if s.t >= hot:
			s.sp = min(s.get("max", WISP.sp), s.sp + WISP.acc * dt)
			s.turn = s.get("turn_hot", WISP.turn)
		# 흔들림: 처음에 크고 쫓기 시작하면 잦아든다
		var w: float = s.wob * (1.0 - clamp((s.t - hot) / 0.35, 0.0, 1.0) * 0.8)
		s.ang += cos(s.t * 14.0 + s.ph) * w * dt
	k.wisps = k.wisps.filter(func(s): return not s.dead)

# ══ 보조: 낫 베기
## 휘두르기 한 번: 앞쪽 호 안의 적을 베고, 날에서 낫바람을 날린다. dir 1 이면 오른쪽에서 왼쪽으로, -1 이면 반대로
func _swing(g, p, dir: float, mul: float) -> void:
	var k: Dictionary = p.kit
	var wide: float = WIDE.k if p.up.widescythe > 0 else 1.0
	k.swings.append({"t": 0.0, "dir": dir, "sc": wide * (0.85 if mul < 1.0 else 1.0)})
	_sfx(g, "dash", 0.2, 0.35 if mul >= 1.0 else 0.22)
	var cx: float = p.x
	var cy: float = p.y - 6.0
	var r: float = SCY.r * wide
	var cut := false
	for e in g.foes:
		if e.dead or e.y < -4.0: continue
		var d := Vector2(e.x - cx, e.y - cy)
		if d.length() > r + e.r: continue
		if absf(angle_difference(UP, d.angle())) > SCY.span / 2.0 + asin(clampf(e.r / max(d.length(), 1.0), 0.0, 1.0)): continue
		cut = true
		g.hurt(e, SCY.dmg * mul + (WHET.dmg[p.up.shiori_whet - 1] * k.whet if p.up.shiori_whet > 0 else 0.0), p.idx, "sub")
		if k.whet > 0: _vfx(g, p, "shiorip-soulburst", e.x, e.y, 0.0, 0.5 + 0.12 * k.whet)
		_scythe_touch(g, p, e, e.x, e.y)
	# 벼린 낫: 헛벤 만큼 벼려지고, 베면 다 쓴다 (되베기는 세지 않는다)
	if p.up.shiori_whet > 0:
		if cut: k.whet = 0
		elif mul >= 1.0: k.whet = mini(WHET.max, k.whet + 1)
	k.n += 1
	var o := {"x": cx + dir * 4.0, "y": cy - 22.0 * wide, "ang": UP + dir * 0.06, "sp": SCY.wave_sp, "dmg": SCY.near * mul, "r": SCY.wave_r * wide, "pen": SCY.pen,
		"life": SCY.wave_life, "seed": k.n % 4, "flip": dir, "sc": 1.25 * wide * (0.85 if mul < 1.0 else 1.0), "mul": mul * (WIDE.dmg if p.up.widescythe > 0 else 1.0),
		"owner": p.idx, "src": "sub", "wave": true, "draw": k.draw_wave, "on_hit": k.wave_hit}
	if p.up.moonblade > 0:
		o.merge({"sp": MOONB.sp, "life": MOONB.life, "pen": MOONB.pen, "dmg": MOONB.dmg * mul, "sc": MOONB.sc, "r": SCY.wave_r * 1.5, "moon": true}, true)
	if p.up.widescythe >= 2: o.clear = WIDE.clear
	g.add_shot(o)

# ══ 대시: 낫 돌진
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.rush_hit = {}
	k.step_n = 0
	k.dash_on = true
	k.gk = 0.0
	_vfx(g, p, "shiorip-wisp-pop", p.dash_from.x, p.dash_from.y, 0.0, 1.4)

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	var pos: Vector2 = g.dash_at(p, kk)
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	var blade: Vector2 = pos + dir * 10.0
	# 잔상: 진행도마다 푸른 그림자
	if kk - k.gk >= 0.2 or kk >= 1.0:
		k.gk = kk
		k.ghosts.append({"x": pos.x, "y": pos.y, "t": 0.0, "fr": g.player_frame(p)})
	for e in g.foes:
		if e.dead or k.rush_hit.has(e.id): continue
		if pos.distance_to(Vector2(e.x, e.y)) < RUSH.r + e.r or blade.distance_to(Vector2(e.x, e.y)) < RUSH.r + e.r:
			k.rush_hit[e.id] = true
			g.hurt(e, RUSH.dmg, p.idx, "dash")
			_scythe_touch(g, p, e, e.x, e.y)
			g.shake = max(g.shake, 0.08)
	if p.up.reaperstep > 0:
		for b in g.bul:
			if b.dead or blade.distance_to(Vector2(b.x, b.y)) > STEP.r + b.b.r: continue
			g.dash_dodge(p, b)
			g.block_bullet(b)
			_mote(g, p, b.x, b.y, "p")
			if k.step_n < STEP.max:
				k.step_n += 1
				_wisp(g, p, b.x, b.y, UP + (k.step_n % 3 - 1) * 0.8, {"dmg": STEP.dmg, "src": "dash", "sp0": 220.0, "child": true})

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_on = false
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	if dir == Vector2.ZERO: dir = Vector2.UP
	# 지나간 자리: 잠시 뒤 갈라지며 베인다
	k.cuts.append({"a": p.dash_from - dir * CUT.ext, "b": p.dash_to + dir * CUT.ext, "t": 0.0, "done": false})
	if p.up.shiori_cross > 0: _cross(g, p, k.cuts[-1].a, k.cuts[-1].b)

## 십자 베기: 새 금이 남은 금과 엇갈리면 그 자리가 터지고 두 금이 사라진다. 엇갈리지 않으면 새 금이 남는다
func _cross(g, p, a: Vector2, b: Vector2) -> void:
	var k: Dictionary = p.kit
	for i in range(k.lines.size() - 1, -1, -1):
		var x = Geometry2D.segment_intersects_segment(a, b, k.lines[i].a, k.lines[i].b)
		if x == null: continue
		k.lines.remove_at(i)
		k.xs.append({"x": x.x, "y": x.y, "t": 0.0, "done": false})
		return
	k.lines.append({"a": a, "b": b, "t": CROSS.stay})
	if k.lines.size() > CROSS.max: k.lines.pop_front()

func _update_cross(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for ln in k.lines: ln.t -= dt
	k.lines = k.lines.filter(func(ln): return ln.t > 0.0)
	for x in k.xs:
		x.t += dt
		if x.done or x.t < CUT.delay: continue
		x.done = true
		_vfx(g, p, "shiorip-soulburst", x.x, x.y, 0.0, 1.5)
		g.shake = max(g.shake, 0.12)
		_sfx(g, "boom", 0.08, 0.6)
		for e in g.foes:
			if e.dead or Vector2(e.x - x.x, e.y - x.y).length() > CROSS.r + e.r: continue
			g.hurt(e, CROSS.dmg, p.idx, "dash")
			_scythe_touch(g, p, e, e.x, e.y)
	k.xs = k.xs.filter(func(x): return x.t < CUT.delay + CUT.fade)

func _cut_w(p) -> float:
	return CUT.w * (DEEPC.w if p.up.deepcut > 0 else 1.0)

func _update_cuts(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for ct in k.cuts:
		ct.t += dt
		if ct.done or ct.t < CUT.delay: continue
		ct.done = true
		var w: float = _cut_w(p)
		var dmg: float = CUT.dmg * (DEEPC.k if p.up.deepcut > 0 else 1.0)
		for e in g.foes:
			if e.dead: continue
			var q := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q, ct.a, ct.b).distance_to(q) < w + e.r:
				g.hurt(e, dmg, p.idx, "dash")
				_scythe_touch(g, p, e, e.x, e.y)
		for i in 3:
			var q2: Vector2 = ct.a.lerp(ct.b, 0.2 + 0.3 * i)
			_vfx(g, p, "shiorip-soulburst", q2.x, q2.y, 0.0, 0.55 * (DEEPC.w if p.up.deepcut > 0 else 1.0))
		g.shake = max(g.shake, 0.06)
		_sfx(g, "pop", 0.08, 0.8)
		if p.up.deepcut >= 2: k.stay.append({"a": ct.a, "b": ct.b, "t": DEEPC.stay})
	k.cuts = k.cuts.filter(func(ct): return ct.t < CUT.delay + CUT.fade)
	# 깊게 벤 자리 2단계: 남은 자국
	for z in k.stay:
		z.t -= dt
		var w2: float = _cut_w(p)
		for b in g.bul:
			if not b.dead and Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.y), z.a, z.b).distance_to(Vector2(b.x, b.y)) < w2 * 0.7 + b.b.r: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.y), z.a, z.b).distance_to(Vector2(e.x, e.y)) < w2 + e.r: g.hurt(e, DEEPC.dps * dt, p.idx, "dash")
	k.stay = k.stay.filter(func(z): return z.t > 0.0)

# ══ 혼 조각 (보기용): (x, y)에서 휘어져 시오리("p") 또는 등불("lan")로 날아든다
func _mote(g, p, x: float, y: float, to: String, i := 0) -> void:
	var k: Dictionary = p.kit
	if k.motes.size() > 90: return
	k.n += 1
	var side: float = 1.0 if (k.n + i) % 2 == 0 else -1.0
	var life: float = 0.45 + float((k.n * 7) % 5) * 0.06
	k.motes.append({"a": Vector2(x, y), "t": 0.0, "life": life, "to": to, "bend": side * (20.0 + float((k.n * 13) % 30)), "seed": k.n})

func _mote_target(p, m: Dictionary) -> Vector2:
	return p.kit.lan if m.to == "lan" else Vector2(p.x, p.y - 4.0)

func _mote_pos(p, m: Dictionary, u: float) -> Vector2:
	var b: Vector2 = _mote_target(p, m)
	var a: Vector2 = m.a
	var mid: Vector2 = a.lerp(b, 0.5) + (b - a).orthogonal().normalized() * m.bend
	var e: float = u * u * (3.0 - 2.0 * u)
	return a.lerp(mid, e).lerp(mid.lerp(b, e), e)

func _update_motes(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for m in k.motes: m.t += dt
	k.motes = k.motes.filter(func(m): return m.t < m.life)

# ══ 버스트: 혼 거두기
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var lk: float = 1.0 + (_ledger1(p) if p.up.ledger > 0 else 0.0)
	k.lan = Vector2(p.x, p.y - 10.0)
	k.hv = {"t": 0.0, "n": 0, "cut": false, "left": 0, "total": 0, "rel_cd": 0.0, "teth": [], "lk": lk, "dir": 1.0 if k.n % 2 == 0 else -1.0,
		"spread": HARV.spread * p.mods.bdur, "cut_t": HARV.cut + (p.mods.bdur - 1.0) * 0.8, "cutfx": -1.0, "tick": 0.0}
	g.clear_ring(p.x, p.y, 260.0, 0.25)
	g.shake = max(g.shake, 0.15)
	_vfx(g, p, "shiorip-soulburst", p.x, p.y - 6.0, 0.0, 1.4)
	_sfx(g, "timeresume", 0.1, 0.7)

func _update_harvest(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var hv: Dictionary = k.hv
	# 등불: 시오리 머리 위로 떠올라 따라다닌다
	var want := Vector2(clamp(p.x, 24.0, C.W - 24.0), max(40.0, p.y - HARV.lan_dy))
	k.lan = k.lan.lerp(want, min(1.0, dt * (6.0 if not hv.is_empty() else 12.0)))
	if hv.is_empty(): return
	hv.t += dt
	var t: float = hv.t
	if not hv.cut:
		# 거두는 반경이 등불에서 화면 전체로 넓어진다. 닿은 탄은 혼이 되어 등불로 빨려 든다
		var rr: float = 620.0 * clamp((t - HARV.from) / hv.spread, 0.0, 1.0)
		var motes := 0
		for b in g.bul:
			if b.dead or Vector2(b.x - k.lan.x, b.y - k.lan.y).length() > rr: continue
			hv.n += 1
			if motes < 5:
				motes += 1
				_mote(g, p, b.x, b.y, "lan")
			g.block_bullet(b)
		# 혼 사슬: 화면의 적(가까운 순 최대 tether_n)에게 걸려 혼을 뽑는다
		if t >= HARV.from:
			hv.teth = _tether_foes(g, p, rr)
			for e in hv.teth: g.hurt(e, HARV.tether_dps * hv.lk * dt, p.idx, "burst")
			hv.tick -= dt
			if hv.tick <= 0.0:
				hv.tick = 0.09
				for e in hv.teth: _mote(g, p, e.x, e.y, "lan")
				_sfx(g, "tick", 0.1, 0.35)
		if t >= hv.cut_t:
			# 거두기가 끝나면 난도질로: 빠르게 여러 번 베어 공간에 금을 남기고, 마지막 일섬에서 한꺼번에 깨진다
			hv.cut = true
			hv.fl = []
			hv.fl_next = t
			hv.teth = []
		return
	if hv.fl.size() < HARV.fl_n or not hv.has("fin"):
		for b in g.bul: g.block_bullet(b)
		while hv.fl.size() < HARV.fl_n and t >= hv.fl_next:
			_flurry_slash(g, p)
			hv.fl_next += HARV.fl_gap
		if hv.fl.size() >= HARV.fl_n and t >= hv.fl_next + 0.08:
			hv.fin = true
			hv.cut_t = t
			_harvest_cut(g, p)
		return
	# 일섬 뒤: 거둔 혼을 혼불로 되돌려 보낸다
	hv.rel_cd -= dt
	while hv.left > 0 and hv.rel_cd <= 0.0:
		hv.rel_cd += HARV.release / float(hv.total)
		hv.left -= 1
		var i: int = hv.total - hv.left
		var a: float = UP + sin(i * 2.39996) * 2.0
		_wisp(g, p, k.lan.x + cos(a) * 8.0, k.lan.y + sin(a) * 8.0, a, {"dmg": HARV.wisp_dmg * hv.lk * (ALL.k if p.up.allsouls > 0 else 1.0), "src": "burst", "sc": 1.15,
			"sp0": 200.0, "range": 520.0, "life": 2.6, "child": true, "mod": Color(1.15, 1.1, 1.2)})
	if t >= hv.cut_t + HARV.end - HARV.cut:
		k.hv = {}
		if p.up.lanternrow > 0:
			k.lr_t = LROW.t * p.mods.bdur
			k.lr_cd = 0.3

func _tether_foes(g, p, rr: float) -> Array:
	var k: Dictionary = p.kit
	var fs: Array = []
	for e in g.foes:
		if e.dead or e.y < -6.0 or e.y > C.H + 6.0: continue
		if Vector2(e.x - k.lan.x, e.y - k.lan.y).length() > rr + e.r: continue
		if e.boss and g.boss_invuln(e): continue
		fs.append(e)
	fs.sort_custom(func(a, b): return Vector2(a.x - k.lan.x, a.y - k.lan.y).length() < Vector2(b.x - k.lan.x, b.y - k.lan.y).length())
	return fs.slice(0, HARV.tether_n)

## 난도질 한 번: 화면 어딘가(적이 있으면 적 쪽)를 지나는 금을 긋고, 화면의 모든 적을 조금씩 벤다
func _flurry_slash(g, p) -> void:
	var k: Dictionary = p.kit
	var hv: Dictionary = k.hv
	var i: int = hv.fl.size()
	var ctr: Vector2 = Vector2(g.rng.randf_range(40.0, C.W - 40.0), g.rng.randf_range(60.0, C.H * 0.6))
	var fs: Array = g.foes.filter(func(e): return not e.dead and e.y > -6.0 and e.y < C.H + 6.0)
	if not fs.is_empty() and i % 2 == 0:
		var e = fs[g.rng.randi() % fs.size()]
		ctr = Vector2(e.x, e.y) + Vector2(g.rng.randf_range(-14.0, 14.0), g.rng.randf_range(-14.0, 14.0))
	var ang: float = (1.0 if i % 2 == 0 else -1.0) * g.rng.randf_range(0.25, 1.1) + (PI * 0.5 if i % 3 == 2 else 0.0)
	var d: Vector2 = Vector2(cos(ang), sin(ang)) * HARV.fl_len * g.rng.randf_range(0.8, 1.15)
	hv.fl.append({"a": ctr - d, "b": ctr + d, "t0": hv.t, "bend": g.rng.randf_range(-14.0, 14.0)})
	g.shake = max(g.shake, 0.12)
	g.flash = max(g.flash, 0.03)
	_sfx(g, "shift", 0.03, 0.5)
	var hit := 0
	for e in g.foes:
		if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
		g.hurt(e, HARV.slash * HARV.fl_k * hv.lk, p.idx, "burst")
		if hit < 4:
			hit += 1
			_vfx(g, p, "shiorip-soulburst", e.x, e.y, 0.0, 0.55)

## 낫 일섬: 화면을 비스듬히 가르는 거대한 초승달 자국. 화면의 모든 적이 베이고 몸에서 혼꽃이 터진다
func _harvest_cut(g, p) -> void:
	var k: Dictionary = p.kit
	var hv: Dictionary = k.hv
	hv.cutfx = 0.0
	g.shake = max(g.shake, 0.4)
	g.flash = max(g.flash, 0.08)
	_sfx(g, "shift", 0.1, 0.9)
	_sfx(g, "boom", 0.1, 0.6)
	for e in g.foes:
		if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
		g.hurt(e, HARV.slash * (1.0 - HARV.fl_n * HARV.fl_k) * hv.lk, p.idx, "burst")   # 난도질에 나눠 준 몫을 뺀 나머지
		_vfx(g, p, "shiorip-soulburst", e.x, e.y, 0.0, 1.5 if e.boss else 1.0)
	for b in g.bul: g.block_bullet(b)
	var cap: int = ALL.max if p.up.allsouls > 0 else HARV.extra
	var per: int = 1 if p.up.allsouls > 0 else HARV.per
	hv.left = HARV.base + mini(cap, hv.n / per)
	hv.total = hv.left
	hv.rel_cd = 0.12
	_vfx(g, p, "shiorip-soulburst", k.lan.x, k.lan.y, 0.0, 1.6)
	# 남아 있던 금이 한꺼번에 깨진다
	for s in hv.get("fl", []):
		var m: Vector2 = (s.a + s.b) * 0.5
		_vfx(g, p, "shiorip-soulburst", clamp(m.x, 10.0, C.W - 10.0), clamp(m.y, 10.0, C.H - 10.0), 0.0, 0.8)

## 일섬 자국의 두 끝 (방향은 버스트마다 번갈아)
func _cut_line(k: Dictionary) -> Array:
	var dir: float = k.hv.get("dir", 1.0)
	var a := Vector2(-30.0, 70.0)
	var b := Vector2(C.W + 30.0, 250.0)
	if dir < 0.0:
		a = Vector2(C.W + 30.0, 70.0)
		b = Vector2(-30.0, 250.0)
	return [a, b]

# ══ 등롱 행렬 (버스트 변형): 곁에 뜬 등롱 둘이 혼불을 쏜다
func _lr_pos(g, p, i: int) -> Vector2:
	var sd: float = -1.0 if i == 0 else 1.0
	return Vector2(p.x + sd * 22.0 + sin(g.time * 1.7 + i) * 2.0, p.y - 10.0 + sin(g.time * 2.3 + i * 1.3) * 3.0)

func _update_lanterns(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.lr_t <= 0.0: return
	k.lr_t -= dt
	k.lr_cd -= dt
	if k.lr_cd <= 0.0 and p.firing:
		k.lr_cd += LROW.gap
		for i in 2:
			var q: Vector2 = _lr_pos(g, p, i)
			_wisp(g, p, q.x, q.y - 6.0, UP + (i * 2 - 1) * 0.4, {"dmg": LROW.dmg, "src": "burst", "sc": 0.85, "child": true})

# ══ 그리기
## 적 아래: 버스트 동안 화면이 어두워지고 등불 둘레만 밝다. 거두는 고리가 퍼진다
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var hv: Dictionary = k.hv
	if hv.is_empty(): return
	var t: float = hv.t
	var end_t: float = hv.cut_t + HARV.end - HARV.cut
	var a: float = clamp(t / 0.3, 0.0, 1.0) * clamp((end_t - t) / 0.5, 0.0, 1.0)
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), D.tc(Color(0.01, 0.02, 0.07, 0.38 * a)))
	var lp: Vector2 = k.lan
	var lit: float = a * (1.0 + (0.6 if not hv.cut and t > hv.cut_t - 0.3 else 0.0))
	D.light(g, lp, 120.0, Color(0.25, 0.42, 1.0), 0.42 * lit)
	D.light(g, lp, 52.0, Color(1.0, 0.85, 0.75), 0.4 * lit)
	if not hv.cut:
		var sk: float = clamp((t - HARV.from) / hv.spread, 0.0, 1.0)
		if sk > 0.0 and sk < 1.0:
			var rr: float = 620.0 * sk
			D.ring(c, k.lan, rr, SOUL, 0.55 * (1.0 - sk), 0.0, TAU, 2.0)
			D.ring(c, k.lan, rr * 0.82, PALE, 0.25 * (1.0 - sk), 0.0, TAU, 1.0)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	_draw_ghosts(c, g, p)
	# 넋 표식: 적 둘레를 도는 작은 혼불 (쌓인 수만큼)
	if p.up.soulmark > 0:
		var mx: int = MARK.max[mini(p.up.soulmark, 2) - 1]
		for eid in k.marks:
			var m: Dictionary = k.marks[eid]
			var e = m.e
			if e.dead or m.n <= 0: continue
			var rr: float = e.r + 6.0
			for i in m.n:
				var an: float = -g.time * 2.2 + i * TAU / mx
				var q := Vector2(e.x, e.y) + Vector2(cos(an), sin(an) * 0.55) * rr
				D.dot(c, Rect2(q.x - 1.0, q.y - 1.0, 2, 2), PALE if i % 2 == 0 else SOUL, 0.6)
			if m.n >= mx: D.ring(c, Vector2(e.x, e.y), rr + 2.0, SOUL, 0.45 + 0.3 * sin(g.time * 16.0), 0.0, TAU, 1.0)
	# 낫 휘두르기: 시오리 앞의 큰 호
	var sh: Dictionary = fxs["shiorip-slash"]
	for sw in k.swings:
		_fx_flip(c, sh, int(sw.t * sh.fps), UP, p.x, p.y - 6.0, sw.dir, sw.sc, Color(1.35, 1.4, 1.6))
	# 베인 자리: 가는 흰 선이 그어졌다가(예고), 갈라지는 순간 푸르게 벌어지며 사라진다
	for ct in k.cuts:
		var w: float = _cut_w(p)
		if ct.t < CUT.delay:
			var u: float = ct.t / CUT.delay
			D.streak(c, ct.a, ct.a.lerp(ct.b, min(1.0, u * 3.0)), PALE, 0.5 + 0.5 * u, 1.0)
			if int(g.time * 30.0) % 2 == 0: D.streak(c, ct.b, ct.a, CRIMSON, 0.25 * u, 0.8)
		else:
			var v: float = (ct.t - CUT.delay) / CUT.fade
			_draw_gash(c, ct.a, ct.b, w * (1.0 + 0.6 * v), 1.0 - v, 0.0)
	# 십자 베기: 남은 금과, 엇갈려 터지는 자리
	for ln in k.lines:
		D.streak(c, ln.a, ln.b, SOUL, 0.55 * clampf(ln.t / 0.8, 0.0, 1.0), 1.0)
	for x in k.xs:
		var xu: float = clampf(x.t / CUT.delay, 0.0, 1.0)
		if not x.done: D.ring(c, Vector2(x.x, x.y), CROSS.r * (1.0 - 0.8 * xu), PALE, 0.4 + 0.5 * xu, 0.0, TAU, 1.2)
		else: D.ring(c, Vector2(x.x, x.y), CROSS.r, CRIMSON, 1.0 - (x.t - CUT.delay) / CUT.fade, 0.0, TAU, 1.6)
	# 벼린 낫: 벼린 만큼 머리 위에 초승달 빛 점
	for i in k.whet:
		D.dot(c, Rect2(roundf(p.x + (i - (k.whet - 1) / 2.0) * 5.0), roundf(p.y - 30.0), 2, 2), PALE, 0.8)
	for z in k.stay:
		var za: float = clamp(z.t / 0.4, 0.0, 1.0)
		_draw_gash(c, z.a, z.b, _cut_w(p) * 0.8, 0.45 * za, 0.0)
	# 혼 조각: 휘어지며 날아드는 작은 혼
	for m in k.motes:
		var u2: float = m.t / m.life
		var q1: Vector2 = _mote_pos(p, m, u2)
		var q0: Vector2 = _mote_pos(p, m, max(0.0, u2 - 0.08))
		var fade: float = min(1.0, (1.0 - u2) / 0.25)
		D.streak(c, q0, q1, SOUL if m.seed % 3 else PALE, 0.8 * fade, 1.5)
		D.dot(c, Rect2(q1.x - 1.0, q1.y - 1.0, 2, 2), Color(PALE, fade), 0.5)
	_draw_harvest(c, g, p)
	# 등롱 행렬
	if k.lr_t > 0.0:
		var lf: Dictionary = fxs["shiorip-lantern"]
		var fa: float = clamp(k.lr_t / 0.5, 0.0, 1.0)
		for i in 2:
			var q3: Vector2 = _lr_pos(g, p, i)
			D.fx_frame(c, lf, D.loop_frame(g, lf, i * 3), q3.x, q3.y, 0.6, Color(1, 1, 1, fa))
	# 저승 장부: 발밑에 다음 칸까지 모인 혼 (작은 점)
	if p.up.ledger > 0 and p.local:
		var got: int = k.souls % LEDGER.per
		for i in LEDGER.per:
			var px: float = roundf(p.x) - LEDGER.per * 2 + i * 4 + 1
			if i < got: D.dot(c, Rect2(px, roundf(p.y) + 22, 2, 2), PALE, 0.4)
			else: c.draw_rect(Rect2(px, roundf(p.y) + 22, 2, 2), D.tc(Color(0.25, 0.3, 0.45, 0.6)))

## 갈라진 자국: 가운데가 두껍고 양끝이 뾰족한 초승달 띠. 바깥 푸른 몸 → 밝은 속 → 흰 심지 (+ 붉은 실 한 줄)
func _draw_gash(c: CanvasItem, a: Vector2, b: Vector2, w: float, al: float, bend: float, n := 12) -> void:
	if al <= 0.01: return
	var dir: Vector2 = (b - a).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var core := PackedVector2Array()
	var top: Array = []
	var bot: Array = []
	var ctop: Array = []
	var cbot: Array = []
	for i in n + 1:
		var u: float = float(i) / n
		var th: float = pow(sin(PI * u), 0.7)
		var q: Vector2 = a.lerp(b, u) + nrm * bend * sin(PI * u)
		top.append(q + nrm * w * th)
		bot.append(q - nrm * w * th * 0.35)
		ctop.append(q + nrm * w * th * 0.45)
		cbot.append(q - nrm * w * th * 0.1)
	for v in top: outer.append(v)
	for i in range(bot.size() - 1, -1, -1): outer.append(bot[i])
	for v in ctop: core.append(v)
	for i in range(cbot.size() - 1, -1, -1): core.append(cbot[i])
	for i in n + 1: inner.append((top[i] + ctop[i]) * 0.5)
	for i in range(n, -1, -1): inner.append(cbot[i])
	c.draw_colored_polygon(outer, D.tc(Color(SOUL, 0.75 * al)))
	c.draw_colored_polygon(inner, D.tc(Color(PALE, 0.9 * al)))
	c.draw_colored_polygon(core, Color(1, 1, 1, al))
	var thread := PackedVector2Array()
	for i in range(1, n):
		var u: float = float(i) / n
		thread.append(a.lerp(b, u) + nrm * (bend * sin(PI * u) + w * pow(sin(PI * u), 0.7) * 0.2))
	c.draw_polyline(thread, D.tc(Color(CRIMSON, 0.7 * al)), 1.0, true)
	var oo: Vector2 = D.off
	var gc := Color(SOUL.r * 0.5 * al, SOUL.g * 0.5 * al, SOUL.b * 0.5 * al)
	var pts := PackedVector2Array()
	for v in outer: pts.append(v + oo)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(pts, gc, w * 1.6 + 4.0, true))

## 버스트 그림: 혼 사슬, 등불, 화면을 가르는 일섬
func _draw_harvest(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var hv: Dictionary = k.hv
	if hv.is_empty(): return
	var fxs: Dictionary = p.fx
	var t: float = hv.t
	var lan: Vector2 = k.lan
	# 혼 사슬: 적에서 등불까지 일렁이는 푸른 실, 혼이 실을 타고 흘러든다
	if not hv.cut:
		var ta: float = clamp((t - HARV.from) / 0.25, 0.0, 1.0)
		for j in hv.teth.size():
			var e = hv.teth[j]
			if e.dead: continue
			var a := Vector2(e.x, e.y)
			var d: Vector2 = lan - a
			var nrm: Vector2 = d.orthogonal().normalized()
			var pts := PackedVector2Array()
			var n := 14
			for i in n + 1:
				var u: float = float(i) / n
				var sw: float = sin(u * 9.0 - g.time * 10.0 + j) * 3.0 * sin(PI * u)
				pts.append(a + d * u + nrm * sw)
			c.draw_polyline(pts, D.tc(Color(SOUL, 0.45 * ta)), 2.0, true)
			c.draw_polyline(pts, D.tc(Color(PALE, 0.7 * ta)), 1.0, true)
			for f in 3:
				var u2: float = fposmod(g.time * 1.6 + f / 3.0 + j * 0.17, 1.0)
				var q: Vector2 = pts[mini(n, int(u2 * n))]
				D.dot(c, Rect2(q.x - 1.0, q.y - 1.0, 2, 2), Color.WHITE, 0.6 * ta)
			D.ring(c, a, e.r + 4.0 + sin(g.time * 12.0 + j) * 1.5, SOUL, 0.5 * ta, 0.0, TAU, 1.0)
	# 등불: 떠오르며 켜지고, 일섬 직전 크게 달아오른다. 일섬 뒤에는 혼불을 내보내며 사그라든다
	var lf: Dictionary = fxs["shiorip-lantern"]
	var rise: float = clamp(t / HARV.rise, 0.0, 1.0)
	var end_t: float = hv.cut_t + HARV.end - HARV.cut
	var fade: float = clamp((end_t - t) / 0.4, 0.0, 1.0)
	var heat: float = clamp((t - (hv.cut_t - 0.35)) / 0.35, 0.0, 1.0) if not hv.cut else max(0.0, 1.0 - (t - hv.cut_t) / 0.3)
	var sc: float = lerp(0.6, 1.3, 1.0 - pow(1.0 - rise, 3.0)) * (1.0 + 0.15 * heat)
	var jit := Vector2(sin(g.time * 70.0), cos(g.time * 63.0)) * heat * 1.2
	D.fx_frame(c, lf, D.loop_frame(g, lf), lan.x + jit.x, lan.y + jit.y, sc, Color(1.0 + heat, 1.0 + heat * 0.8, 1.0 + heat, rise * fade))
	if heat > 0.0: D.ring(c, lan, 10.0 + 10.0 * heat, PALE, heat, 0.0, TAU, 1.5)
	# 난도질 금: 0.04초 만에 그어져 번쩍이고, 가는 금으로 남았다가 마지막 일섬 때 크게 벌어지며 깨진다
	for s in hv.get("fl", []):
		var age: float = t - s.t0
		var du: float = clamp(age / 0.04, 0.0, 1.0)
		var b2: Vector2 = s.a.lerp(s.b, du)
		if not hv.has("fin"):
			var fl: float = clamp(1.0 - age / 0.25, 0.0, 1.0)
			_draw_gash(c, s.a, b2, 2.0 + 7.0 * fl, 0.55 + 0.45 * fl, s.bend * du, 14)
			if age < 0.06: D.ring(c, b2, 5.0, Color.WHITE, 1.0, 0.0, TAU, 2.0)
		else:
			var v2: float = clamp((t - hv.cut_t) / 0.4, 0.0, 1.0)
			if v2 < 1.0: _draw_gash(c, s.a, s.b, 2.0 + 14.0 * sin(PI * min(1.0, v2 * 1.6)), 1.0 - v2 * v2, s.bend, 14)
	# 일섬 자국: 0.07초 만에 화면을 가로질러 그어지고, 벌어졌다가 사라진다
	if hv.has("fin"):
		var ct: float = t - hv.cut_t
		if ct < 0.7:
			var ln: Array = _cut_line(k)
			var draw_u: float = clamp(ct / 0.07, 0.0, 1.0)
			var b: Vector2 = ln[0].lerp(ln[1], draw_u)
			var v: float = clamp((ct - 0.07) / 0.6, 0.0, 1.0)
			var w: float = 4.0 + 22.0 * (1.0 - pow(1.0 - v, 2.0)) * (1.0 - v * 0.7)
			_draw_gash(c, ln[0], b, w, 1.0 - v * v, -36.0 * draw_u, 20)
			if ct < 0.12:
				# 그어지는 날 끝의 섬광
				D.ring(c, b, 6.0, Color.WHITE, 1.0, 0.0, TAU, 2.0)

## 돌진 잔상: 시오리의 흰 실루엣을 푸르게 (갓 생긴 것일수록 밝다)
static var _white := {}
func _draw_ghosts(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if k.ghosts.is_empty(): return
	var sheet: Dictionary = g.A.chars[p.look].sheet
	if sheet.tex == null: return
	if not _white.has(sheet.tex): _white[sheet.tex] = AS.whiten(sheet.tex)
	var wt: Texture2D = _white[sheet.tex]
	for gh in k.ghosts:
		var u: float = gh.t / 0.4
		var a: float = pow(1.0 - u, 1.6)
		var src: Rect2 = g.A.char_src(sheet, gh.fr)
		var dst: Rect2 = g.A.char_dst(sheet, gh.x, gh.y - 2.0 * u)
		c.draw_texture_rect_region(wt, dst, src, D.tc(Color(SOUL, a * 0.45)))
		D.glow.append([wt, src, dst, Transform2D(0.0, D.off), D.tc(Color(SOUL.r * a * 0.5, SOUL.g * a * 0.5, SOUL.b * a * 0.5))])
	# 돌진 중: 낫이 앞을 쓸어 가는 호
	if p.dash_t > 0.0:
		var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
		var sh: Dictionary = p.fx["shiorip-slash"]
		var kk: float = g.dash_k(p)
		_fx_flip(c, sh, int(kk * 0.5 * sh.n), dir.angle(), p.x, p.y, -1.0, 0.8)
