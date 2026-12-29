# 시그리 — 빙설의 발키리 (보스였던 캐릭터). 오로라 빙하 성채의 원래 보스. 명예를 목숨처럼 여기는 전사.
# 키트: 따라가는 얼음 깃털(날개 은관 양쪽에서 번갈아 흩어졌다가 적을 쫓는다) / 창 던지기(가장 가까운 적에게 꿰뚫는 얼음 투창, 가까울수록 셈) /
#       창 돌진(창을 앞세워 돌진, 닿은 적과 창끝을 찌른다) / 버스트 '발할라 돌격'(빛 날개가 펼쳐지고 하늘에 오로라 장막이 내린 뒤,
#       오로라 창이 적장을 향해 화면 끝까지 돌격한다. 하늘 끝에서 발할라의 문이 터져 화면의 적을 치고 탄을 지우며, 장막에서 깃털이 쏟아진다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/sigrip-*.js → assets/fx/.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·느림·취약은 g.hurt·g.slow·g.vuln 이 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const AS = preload("res://game/core/assets.gd")
const UP := -PI / 2.0
const ICE := Color("5aa0e0")         # 얼음 본색
const PALE := Color("a8e0ff")        # 얼음 밝은 색
const DEEP := Color("2a5a90")
const AUR := [Color("5affc0"), Color("40e0d0"), Color("b080ff")]   # 오로라 초록·청록·보라
const GOLD := Color("ffe08a")        # 결투 표식

var id := "sigri"
var name := "시그리"
var title := "빙설의 발키리"
var asset := "sigri"           # assets/characters/sigri-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/sigri-portrait-*)
var color := Color("7fd0f0")
var unlock := true
var unlock_boss := "sigri"     # 보스 시그리를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "sigri"         # 혼자 할 때 보스 시그리가 나오지 않는다 (빙하에는 다른 구역 보스가 나온다)
var burst_name := "발할라 돌격"
# 대화 표정: 보스 초상화는 base·angry·soft 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
# (웃음·슬픔처럼 마음이 풀린 얼굴 → soft, 자신만만·진지·놀람 → base, 분노·결의·충격·아픔 → angry)
var face_alias := {"smile": "soft", "laugh": "soft", "sad": "soft", "cry": "soft", "teary": "soft", "flustered": "soft",
	"grin": "base", "smug": "base", "smirk": "base", "serious": "base", "surprised": "base",
	"shock": "angry", "resolute": "angry", "damaged": "angry", "pout": "angry"}
# 대시: 창을 앞세운 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "charge"}

# ── 기본 공격: 얼음 깃털. gap 초마다 날개 은관 양쪽에서 번갈아 하나씩. sp0 으로 바깥으로 흩어지다 hot 초 뒤 acc 로 sp 까지, turn0 → turn 으로 쫓는다
#    kick 바깥으로 벌어지는 각(저속 focus) (임시값)
const FEA := {"gap": 0.09, "dmg": 5.2, "sp0": 230.0, "sp": 470.0, "acc": 1700.0, "turn0": 1.5, "turn": 6.5, "hot": 0.09,
	"kick": 0.55, "focus": 0.14, "range": 340.0, "life": 2.0}
# ── 보조: 창 던지기. gap 초마다 가장 가까운 적(range 안, 없으면 위)으로 곧게 던지는 얼음 투창. 적 pen 명을 꿰뚫는다.
#    피해는 날아간 거리 d0 까지 near, d1 에서 far (가까울수록 셈) (임시값)
const SPEAR := {"gap": 0.8, "sp": 540.0, "near": 17.0, "far": 6.0, "d0": 70.0, "d1": 260.0, "pen": 3, "r": 6.0, "range": 360.0, "life": 1.2}
# ── 대시: 창 돌진. 몸과 창끝(진행 방향 ahead 앞)에 닿은 적에게 dmg (돌진 한 번에 적마다 한 번)
#    (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const RUSH := {"dmg": 34.0, "r": 13.0, "ahead": 18.0}
# ── 버스트 발할라 돌격 (임시값)
#   wind 초 동안 빛 날개가 펼쳐지고 창이 맺힌다(장막이 내린다). 그 뒤 창이 sp 로 위로 날며 적장(보스, 없으면 체력이 가장 많은 적) 쪽으로
#   옆으로 side 까지 꺾는다. 창 둘레 w 안의 적에게 dmg (적마다 한 번), clear_w 안의 탄을 지운다.
#   창이 하늘 끝에 닿으면 발할라의 문: 화면의 모든 적에게 gate, 화면의 탄 지움. 그 뒤 rain_t 초 동안 장막에서 깃털 rain 개(하나 rain_dmg)가 쏟아진다.
#   장막은 curtain 초 (버스트 지속 배율을 받는다)
const VH := {"wind": 0.6, "sp": 820.0, "side": 560.0, "w": 20.0, "dmg": 230.0, "clear_w": 26.0, "gate": 90.0,
	"rain": 16, "rain_dmg": 9.0, "rain_t": 0.9, "curtain": 3.2, "dy": 34.0, "trail_t": 1.1}

# ── 고유 강화 수치 (임시값)
const GALE := {"n": 3, "k": 0.37, "spread": 0.5}                                  # 깃털 폭풍: 한 번에 n 개(한 개 k 배)
const SWAN := {"gap": 0.42, "dmg": 26.0, "pen": 2, "slow_t": 1.0, "slow_k": 0.25}  # 백조의 큰 깃
const RIME := {"need": [14, 14], "dmg": [11.0, 13.0], "keep": 3.0, "shards": 2, "shard_dmg": 4.0}   # 서리 표식
const CRAFT := {"dmg": 1.15, "pen": 2, "gap": 0.85, "sc": 1.3}                    # 창술 단련
const TWIN := {"k": 0.7, "spread": 0.08, "dx": 8.0}                               # 쌍창: 두 손(±dx)에서 같은 적을 겨눈다 (한 자루 k 배)
const GUNG := {"dmg": 9.0, "gap_k": 1.25, "turn": 7.0, "out": 0.75, "ret_sp": 620.0}   # 궁니르: 날아가 꽂힌 뒤(또는 out 초 뒤) 손으로 돌아온다
const BLOOM := {"delay": 0.5, "r": 24.0, "dmg": 6.0, "slow_t": 1.5, "slow_k": 0.3}       # 얼음 꽃
const EINH := {"k": 0.45, "dx": 40.0}                                             # 에인헤랴르: 양옆 영혼 전사의 창
const BIFROST := {"t": 3.0, "dps": 40.0}                                          # 비프로스트: 돌격한 길이 무지개 다리로 남는다
const WARCRY := {"t": 8.0, "k": 0.75}                                             # 전쟁의 함성
const GLACIER := {"len": 56.0, "w": 8.0, "dmg": 26.0}                             # 빙하 돌진: 돌진 끝에 앞으로 뻗는 얼음 창날
const HONOR := {"t": 3.0, "k": 0.12, "max": 6, "r": 14.0, "dmg": 8.0}             # 명예로운 결투
const FROSTBLOOM := {"stack": 4}                                                  # 진화 서리꽃: 창이 박히면 서리 stack 겹 (임시값)
# ── 상점 카드 (extras, 임시값)
# 사슬 창: 창이 첫 적에 박혀(피해 hit 배) t 초 남는다(모두 n 자루까지, 넘치면 먼저 박힌 것이 빠진다). 대시하면 모두 뽑혀 그 창 피해의 pull 배
const CHAIN := {"hit": 0.6, "pull": 0.9, "n": 5, "t": 6.0}
# 깃 세우기: 적과 가로 차이가 w 안이면 깃털 피해 +k
const PLUMB := {"w": 14.0, "k": 0.16}

var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"훌륭한 결투였다. 오늘 겨룬 이름은 모두 창자루에 새기마.\"", "lose": "\"……여기까지인가. 하지만 등을 보이고 쓰러지지는 않는다.\""}
var info := {
	"world": "오로라 빙하 성채의 하늘",
	"intro": "오로라 빙하 성채의 발키리 부대장. 발키리 가운데 가장 강한 전사로, 냉담해 보이지만 연회와 술을 좋아하고 외로움을 싫어한다. 균열이 겨울을 막아 준다는 목소리를 믿었지만, 이제 그 영향을 떨쳐 내고 창을 들고 직접 균열을 막으러 나섰다.",
	"trait": "얼음 깃털이 흩어졌다가 적을 쫓는다. 가까이서 던지는 창일수록 깊이 박힌다.",
	"skills": [
		["기본 공격", "얼음 깃털. 날개 은관 양쪽에서 번갈아 흩어졌다가 적을 쫓아간다."],
		["보조", "창 던지기. 가장 가까운 적에게 얼음 투창을 곧게 던진다. 여러 적을 꿰뚫고, 가까울수록 세다."],
		["버스트", "발할라 돌격. 빛 날개를 펼치고 하늘에 오로라 장막을 내린 뒤, 오로라 창으로 적장을 향해 화면 끝까지 돌격한다. 하늘 끝에서 발할라의 문이 열리며 화면의 적을 치고 탄을 지우고, 장막에서 얼음 깃털이 쏟아진다."],
		["대시", "창 돌진. 창을 앞세워 돌진한다. 지나가는 길과 창끝에 닿은 적을 찌른다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "galefeather", "branch": "기본 · 변형", "name": "깃털 폭풍", "max": 1, "cat": "atk", "excl": ["swanfeather"],
			"desc": func(_lv): return "깃털이 한 번에 %d장씩 넓게 흩어진다(한 장 피해 %d%%)." % [GALE.n, roundi(GALE.k * 100.0)]},
		{"id": "swanfeather", "branch": "기본 · 변형", "name": "백조의 큰 깃", "max": 1, "cat": "atk", "excl": ["galefeather"],
			"desc": func(_lv): return "%.2f초마다 큰 서리 깃털 하나(피해 %d, 적 %d명 꿰뚫음). 맞은 적은 %d초 동안 %d%% 느려진다." % [SWAN.gap, SWAN.dmg, SWAN.pen + 1, SWAN.slow_t, roundi(SWAN.slow_k * 100.0)]},
		{"id": "rime", "branch": "기본", "name": "서리 표식", "max": 2, "cat": "atk",
			"desc": func(lv): return ("깃털이 맞힌 적에 서리가 쌓인다. %d겹이 되면 얼어붙었다 깨지며 피해 %d." % [RIME.need[0], RIME.dmg[0]]) if lv == 1 \
				else "깨질 때 피해 %d, 얼음 조각 %d개가 튀어 다른 적을 쫓는다." % [RIME.dmg[1], RIME.shards]},
		{"id": "spearcraft", "branch": "보조", "name": "창술 단련", "max": 2, "cat": "atk",
			"desc": func(lv): return "창 피해 +%d%%, 꿰뚫는 적 +%d." % [roundi((CRAFT.dmg - 1.0) * 100.0), CRAFT.pen] if lv == 1 \
				else "창을 %d%% 더 자주 던지고, 창이 %.1f배 커진다." % [roundi((1.0 / CRAFT.gap - 1.0) * 100.0), CRAFT.sc]},
		{"id": "twinspear", "branch": "보조 · 변형", "name": "쌍창", "max": 1, "cat": "atk", "excl": ["gungnir", "sigri_chain"],
			"desc": func(_lv): return "창을 두 자루씩 조금 벌려 던진다(한 자루 피해 %d%%)." % roundi(TWIN.k * 100.0)},
		{"id": "gungnir", "branch": "보조 · 변형", "name": "궁니르", "max": 1, "cat": "atk", "excl": ["twinspear", "sigri_chain"],
			"desc": func(_lv): return "창이 가장 강한 적을 쫓아가 꽂힌 뒤 손으로 돌아온다. 돌아오는 길에도 찌른다(피해 %d, 멀어도 약해지지 않음). 던지는 간격은 조금 길어진다." % GUNG.dmg},
		{"id": "icebloom", "branch": "보조", "name": "얼음 꽃", "max": 2, "cat": "atk",
			"desc": func(lv): return "창이 박힌 자리에 얼음 꽃이 맺혔다가 %.1f초 뒤 터진다(반지름 %d, 피해 %d)." % [BLOOM.delay, BLOOM.r, BLOOM.dmg] if lv == 1 \
				else "얼음 꽃이 터질 때 둘레의 적 탄을 지우고, 적을 %.1f초 동안 %d%% 느리게 한다." % [BLOOM.slow_t, roundi(BLOOM.slow_k * 100.0)]},
		{"id": "einherjar", "branch": "버스트 · 변형", "name": "에인헤랴르", "max": 1, "cat": "atk", "excl": ["bifrost"],
			"desc": func(_lv): return "영혼 전사의 창 둘이 양옆에서 함께 돌격한다(한 자루 피해 %d%%)." % roundi(EINH.k * 100.0)},
		{"id": "bifrost", "branch": "버스트 · 변형", "name": "비프로스트", "max": 1, "cat": "atk", "excl": ["einherjar"],
			"desc": func(_lv): return "돌격한 길이 %d초 동안 무지개 다리로 남는다. 다리에 닿은 탄을 지우고, 다리 위의 적에게 초당 %d." % [BIFROST.t, BIFROST.dps]},
		{"id": "warcry", "branch": "버스트", "name": "전쟁의 함성", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 깃털을 %d%% 더 자주 쏜다." % [WARCRY.t, roundi((1.0 / WARCRY.k - 1.0) * 100.0)] if lv == 1 \
				else "그동안 창도 %d%% 더 자주 던진다." % roundi((1.0 / WARCRY.k - 1.0) * 100.0)},
		{"id": "glacier", "branch": "대시 · 변형", "name": "빙하 돌진", "max": 1, "cat": "atk",
			"desc": func(_lv): return "돌진 끝에 창끝에서 얼음 창날이 앞으로 %d 뻗어 찌르고(피해 %d), 그 길의 탄을 지운다." % [GLACIER.len, GLACIER.dmg]},
		{"id": "honor", "branch": "대시", "name": "명예로운 결투", "max": 2, "cat": "atk",
			"desc": func(lv): return "돌진에 찔린 적에게 결투 표식: %d초 동안 받는 피해 +%d%%." % [HONOR.t, roundi(HONOR.k * 100.0)] if lv == 1 \
				else "돌진하는 창이 닿은 탄을 쳐낸다(지우고 피한 것으로 센다). 쳐낸 탄마다 깃털 하나(최대 %d)." % HONOR.max},
		# 진화: 서리 표식 + 얼음 꽃을 모두 최대로 모으면 나온다
		{"id": "evo_sigri", "branch": "진화", "name": "서리꽃", "max": 1, "cat": "atk", "evo": ["rime", "icebloom"],
			"desc": func(_lv): return "창이 박히면 서리가 %d겹 쌓인다. 서리가 깨지는 자리에도 얼음 꽃이 핀다." % FROSTBLOOM.stack},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "sigri_chain", "branch": "보조 · 변형", "name": "사슬 창", "max": 1, "cat": "atk", "excl": ["twinspear", "gungnir"],
			"desc": func(_lv): return "창이 적에 박혀 남는다(피해 %d%%, %d자루까지). 대시하면 모두 뽑혀 나오며 한 번 더 찌른다(%d%%)." % [roundi(CHAIN.hit * 100.0), CHAIN.n, roundi(CHAIN.pull * 100.0)]},
		{"id": "sigri_plumb", "branch": "기본", "name": "깃 세우기", "max": 1, "cat": "atk",
			"desc": func(_lv): return "적과 세로로 나란히 서 있는 동안(좌우 %d) 그 적에게 꽂히는 깃털 피해 +%d%%." % [PLUMB.w, roundi(PLUMB.k * 100.0)]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "sp_cd": 0.3, "rime": {}, "duel": {}, "blooms": [], "rush_hit": {}, "rush_n": 0,
		"dtrail": [], "frost": [], "ghosts": [], "gk": 0.0, "vh": {}, "bridges": [], "cry_t": 0.0, "thrust": [], "throw_t": 0.0, "throw_a": UP,
		"stuck": [], "pulls": [], "plumb_t": 0.0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_feather = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[1], Vector2(s.x, s.y), PALE, 0.45, 1.0 * sc)
		var sh: Dictionary = fxs["sigrip-feather"]
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), 0.72 * sc)
	k.draw_spear = func(c, s):
		var sh: Dictionary = fxs["sigrip-spear"]
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), AUR[s.seed % 3], 0.5, 1.5 * sc)
		D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), 0.72 * sc)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		if s.get("rot", 0.0) != 0.0: D.fx_rot(c, sh, fr, s.rot, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
		else: D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.feather_hit = func(s, e): _feather_hit(g, p, s, e)
	k.spear_hit = func(s, e): _spear_hit(g, p, s, e)
	g.on("kill", func(e, _owner):
		k.rime.erase(e.id)
		k.duel.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, rot := 0.0, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "rot": rot, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

# ══ 기본 공격: 얼음 깃털
func _feather(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": FEA.sp0, "dmg": FEA.dmg, "r": 4.0, "turn": FEA.turn0, "range": FEA.range, "life": FEA.life,
		"trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "main", "fea": true, "draw": k.draw_feather, "on_hit": k.feather_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

func _feather_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("big", false)) and g.shots.size() < 320: _vfx(g, p, "sigrip-feather-pop", s.x, s.y, 0.0, 1.3 if s.get("big", false) else 0.9)
	if s.get("big", false): g.slow(e, SWAN.slow_t, SWAN.slow_k)
	if p.up.sigri_plumb > 0 and s.src == "main" and absf(e.x - p.x) <= PLUMB.w and not s.has("plumb"):
		s.plumb = true
		s.dmg *= 1.0 + PLUMB.k
		k.plumb_t = 0.15
	if p.up.rime > 0 and not s.get("child", false): _rime(g, p, e, 3 if s.get("big", false) else 1)

## 서리 표식 쌓기 (양쪽에서 세어 같은 장면이 보인다. 깨질 때 피해는 호스트만)
func _rime(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var lv: int = mini(p.up.rime, 2) - 1
	var m: Dictionary = k.rime.get(e.id, {"n": 0, "t": 0.0, "e": e})
	m.n += n
	m.t = RIME.keep
	k.rime[e.id] = m
	if m.n < RIME.need[lv]: return
	m.n = 0
	g.hurt(e, RIME.dmg[lv], p.idx, "main")
	_vfx(g, p, "sigrip-shatter", e.x, e.y, 0.0, 0.9 if e.boss else 0.7)
	# 진화 서리꽃: 깨진 자리에 얼음 꽃이 맺힌다
	if p.up.get("evo_sigri", 0) > 0 and k.blooms.size() < 12: k.blooms.append({"x": e.x, "y": e.y, "t": 0.0, "eid": e.id, "e": e})
	_sfx(g, "pop", 0.08, 0.5)
	if lv >= 1:
		for i in RIME.shards:
			_feather(g, p, e.x, e.y, UP + (i - 1) * 2.1 + PI * 0.5, {"dmg": RIME.shard_dmg, "sc": 0.75, "sp0": 260.0, "skip": {e.id: true}, "child": true})

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var cry: bool = k.cry_t > 0.0
	k.cry_t -= dt
	# ── 기본: 얼음 깃털 (날개 은관 양쪽에서 번갈아)
	var swan: bool = p.up.swanfeather > 0
	var gap: float = (SWAN.gap if swan else FEA.gap) * p.mods.rate * (WARCRY.k if cry else 1.0)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += gap
		k.side = -k.side
		var sd: float = k.side
		var kick: float = lerp(FEA.kick, FEA.focus, p.focus)
		if swan:
			_feather(g, p, p.x, p.y - 16.0, UP, {"big": true, "dmg": SWAN.dmg, "r": 6.0, "sc": 1.6, "sp0": 150.0, "pen": SWAN.pen, "trail_len": 4})
		elif p.up.galefeather > 0:
			for j in GALE.n:
				var u: float = float(j) / (GALE.n - 1) - 0.5
				_feather(g, p, p.x + sd * 7.0, p.y - 12.0, UP + sd * kick * 0.6 + u * GALE.spread * 2.0, {"dmg": FEA.dmg * GALE.k, "sc": 0.85})
		else:
			_feather(g, p, p.x + sd * 7.0, p.y - 12.0, UP + sd * kick * [0.8, 1.0, 1.2][k.n % 3])
	_update_feathers(g, p, dt)
	# ── 보조: 창 던지기
	var sgap: float = SPEAR.gap * (CRAFT.gap if p.up.spearcraft >= 2 else 1.0) * (GUNG.gap_k if p.up.gungnir > 0 else 1.0) * (WARCRY.k if cry and p.up.warcry >= 2 else 1.0)
	k.sp_cd -= dt
	if not p.firing: k.sp_cd = max(k.sp_cd, 0.1)
	elif k.sp_cd <= 0.0:
		k.sp_cd += sgap
		_throw(g, p)
	k.throw_t = max(0.0, k.throw_t - dt)
	k.plumb_t = max(0.0, k.plumb_t - dt)
	_update_spears(g, p, dt)
	_update_stuck(k, dt)
	# 서리 표식·결투 표식: 오래 안 맞으면 사라진다
	for eid in k.rime.keys():
		var m: Dictionary = k.rime[eid]
		m.t -= dt
		if m.e.dead or m.t <= 0.0: k.rime.erase(eid)
	for eid in k.duel.keys():
		var dl: Dictionary = k.duel[eid]
		dl.t -= dt
		if dl.e.dead or dl.t <= 0.0: k.duel.erase(eid)
	_update_blooms(g, p, dt)
	_update_dash_fx(g, p, dt)
	_update_valhalla(g, p, dt)
	_update_bridges(g, p, dt)

## 깃털: 바깥으로 흩어졌다가 빨라지며 세게 꺾여 쫓는다
func _update_feathers(g, p, dt: float) -> void:
	for s in g.shots:
		if s.dead or not s.get("fea", false) or s.owner != p.idx: continue
		if s.t >= FEA.hot:
			s.sp = min(s.get("max", FEA.sp), s.sp + FEA.acc * dt)
			s.turn = FEA.turn

# ══ 보조: 창 던지기
func _throw(g, p) -> void:
	var k: Dictionary = p.kit
	var hx: float = p.x + 6.0
	var hy: float = p.y - 14.0
	var e = g.nearest(hx, hy, SPEAR.range)
	var a: float = UP
	if e: a = atan2(e.y - hy, e.x - hx)
	k.throw_t = 0.18
	k.throw_a = a
	var sc: float = CRAFT.sc if p.up.spearcraft >= 2 else 1.0
	var mul: float = CRAFT.dmg if p.up.spearcraft > 0 else 1.0
	var pen: int = SPEAR.pen + (CRAFT.pen if p.up.spearcraft > 0 else 0)
	_sfx(g, "dash", 0.15, 0.3)
	if p.up.gungnir > 0:
		# 궁니르: 가장 강한 적을 쫓아가 꽂힌 뒤 돌아온다
		var tgt = _strongest(g)
		var s := _spear(g, p, hx, hy, a, {"dmg": GUNG.dmg * mul, "turn": GUNG.turn, "pen": 99, "gung": true, "out": 0.0, "life": 3.0, "sc": sc * 1.15, "mod": Color(1.1, 1.15, 1.25)})
		if tgt: s.lock = tgt.id
		return
	if p.up.twinspear > 0:
		# 두 손 자리에서 같은 적을 겨눈다 (적이 없으면 조금 벌려 위로)
		for j in 2:
			var ox: float = (j * 2 - 1) * TWIN.dx
			var aj: float = atan2(e.y - hy, e.x - (hx + ox)) if e else UP + (j * 2 - 1) * TWIN.spread
			_spear(g, p, hx + ox, hy + absf(ox) * 0.3, aj, {"mul": mul * TWIN.k, "pen": pen, "sc": sc * 0.9})
	elif p.up.sigri_chain > 0:
		_spear(g, p, hx, hy, a, {"mul": mul, "pen": 0, "sc": sc, "chain": true})
	else:
		_spear(g, p, hx, hy, a, {"mul": mul, "pen": pen, "sc": sc})

func _spear(g, p, x: float, y: float, a: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "x0": x, "y0": y, "ang": a, "sp": SPEAR.sp, "dmg": SPEAR.near, "mul": 1.0, "r": SPEAR.r * o.get("sc", 1.0), "pen": SPEAR.pen,
		"life": SPEAR.life, "trail_len": 4, "seed": k.n % 8, "owner": p.idx, "src": "sub", "spear": true, "draw": k.draw_spear, "on_hit": k.spear_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

## 창이 박혔다: 날아간 거리로 피해를 정하고(가까울수록 셈), 얼음이 깨지고, 얼음 꽃이 맺힌다 (on_hit 은 피해보다 먼저 불린다)
func _spear_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if s.get("gung", false):
		s.dmg = GUNG.dmg * (CRAFT.dmg if p.up.spearcraft > 0 else 1.0)
		if not s.get("ret", false) and s.has("lock") and e.id == s.lock: s.out = 99.0   # 노린 적에 꽂혔다: 이제 돌아온다
	else:
		var d: float = Vector2(s.x - s.x0, s.y - s.y0).length()
		s.dmg = lerp(SPEAR.near, SPEAR.far, clamp((d - SPEAR.d0) / (SPEAR.d1 - SPEAR.d0), 0.0, 1.0)) * s.mul
		# 사슬 창: 박혀 남는다. 뽑힐 때 줄 피해는 지금 정해진 창 피해로 센다
		if s.get("chain", false):
			if k.stuck.size() >= CHAIN.n: k.stuck.pop_front()
			k.stuck.append({"e": e, "dmg": s.dmg * CHAIN.pull, "ang": s.ang, "ox": s.x - e.x, "oy": s.y - e.y, "t": CHAIN.t, "sc": s.get("sc", 1.0)})
			s.dmg *= CHAIN.hit
	if g.shots.size() < 340: _vfx(g, p, "sigrip-shatter", s.x, s.y, 0.0, 0.55 * s.get("sc", 1.0))
	g.shake = max(g.shake, 0.04)
	if p.up.get("evo_sigri", 0) > 0 and p.up.rime > 0: _rime(g, p, e, FROSTBLOOM.stack)
	if p.up.icebloom > 0 and k.blooms.size() < 12 and (not k.blooms.any(func(b): return b.eid == e.id and b.t < 0.25)):
		k.blooms.append({"x": e.x, "y": e.y, "t": 0.0, "eid": e.id, "e": e})

## 사슬 창: 박힌 창의 시간. 적이 쓰러지면 함께 사라진다
func _update_stuck(k: Dictionary, dt: float) -> void:
	for st in k.stuck: st.t -= dt
	k.stuck = k.stuck.filter(func(st): return st.t > 0.0 and not st.e.dead)
	for q in k.pulls: q.t += dt
	k.pulls = k.pulls.filter(func(q): return q.t < 0.25)

## 대시하며 박힌 창을 모두 뽑는다 (적마다 합쳐서 한 번)
func _pull_spears(g, p) -> void:
	var k: Dictionary = p.kit
	if k.stuck.is_empty(): return
	var sum := {}
	for st in k.stuck:
		if st.e.dead: continue
		var at := Vector2(st.e.x + st.ox, st.e.y + st.oy)
		sum[st.e] = sum.get(st.e, 0.0) + st.dmg
		k.pulls.append({"a": at, "ang": st.ang, "t": 0.0})
		_vfx(g, p, "sigrip-shatter", at.x, at.y, 0.0, 0.7)
	k.stuck = []
	for e in sum: g.hurt(e, sum[e], p.idx, "sub")
	g.shake = max(g.shake, 0.08)
	_sfx(g, "pop", 0.06, 0.6)

func _strongest(g):
	var best = null
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > C.H: continue
		if e.boss and g.boss_invuln(e): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

## 궁니르: 나간 시간이 차면(또는 꽂히면) 손으로 돌아온다. 돌아오는 길에는 한 번 꿰뚫은 적도 다시 찌른다
func _update_spears(g, p, dt: float) -> void:
	for s in g.shots:
		if s.dead or not s.get("gung", false) or s.owner != p.idx: continue
		s.out += dt
		if not s.get("ret", false) and s.out >= GUNG.out:
			s.ret = true
			s.skip = {}
			s.erase("lock")
			s.erase("turn")
			s.sp = GUNG.ret_sp
			_vfx(g, p, "sigrip-feather-pop", s.x, s.y, 0.0, 1.2)
		if s.get("ret", false):
			var to := Vector2(p.x, p.y - 8.0) - Vector2(s.x, s.y)
			s.ang = rotate_toward(s.ang, to.angle(), 14.0 * dt)
			s.life = s.t + 1.0
			if to.length() < 12.0:
				s.dead = true
				p.kit.throw_t = 0.12

## 얼음 꽃 (보조 강화): 창이 박힌 자리에 맺혔다가 터진다
func _update_blooms(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for b in k.blooms:
		var was: float = b.t
		b.t += dt
		if was < BLOOM.delay and b.t >= BLOOM.delay:
			var q := Vector2(b.x, b.y)
			for e in g.foes:
				if e.dead or q.distance_to(Vector2(e.x, e.y)) > BLOOM.r + e.r: continue
				g.hurt(e, BLOOM.dmg, p.idx, "sub")
				if p.up.icebloom >= 2: g.slow(e, BLOOM.slow_t, BLOOM.slow_k)
			if p.up.icebloom >= 2:
				for bl in g.bul:
					if not bl.dead and q.distance_to(Vector2(bl.x, bl.y)) < BLOOM.r + bl.b.r: g.block_bullet(bl)
			_vfx(g, p, "sigrip-shatter", b.x, b.y, 0.0, 1.0)
			_sfx(g, "pop", 0.06, 0.45)
	k.blooms = k.blooms.filter(func(b): return b.t < BLOOM.delay + 0.05)

# ══ 대시: 창 돌진
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.rush_hit = {}
	k.rush_n = 0
	k.gk = 0.0
	k.dtrail = [p.dash_from]
	_pull_spears(g, p)
	_vfx(g, p, "sigrip-feather-pop", p.dash_from.x, p.dash_from.y, 0.0, 1.5)

func _dash_dir(p) -> Vector2:
	var dir: Vector2 = (p.dash_to - p.dash_from).normalized()
	return Vector2.UP if dir == Vector2.ZERO else dir

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	var pos: Vector2 = g.dash_at(p, kk)
	var dir: Vector2 = _dash_dir(p)
	var tip: Vector2 = pos + dir * RUSH.ahead
	k.dtrail.append(pos)
	# 잔상: 진행도마다 얼음빛 그림자
	if kk - k.gk >= 0.25 or kk >= 1.0:
		k.gk = kk
		k.ghosts.append({"x": pos.x, "y": pos.y, "t": 0.0, "fr": g.player_frame(p)})
	for e in g.foes:
		if e.dead or k.rush_hit.has(e.id): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, pos, tip).distance_to(q) < RUSH.r + e.r:
			k.rush_hit[e.id] = true
			g.hurt(e, RUSH.dmg, p.idx, "dash")
			_vfx(g, p, "sigrip-shatter", e.x, e.y, 0.0, 0.8)
			g.shake = max(g.shake, 0.08)
			if p.up.honor > 0:
				g.vuln(e, HONOR.t, HONOR.k)
				k.duel[e.id] = {"t": HONOR.t, "e": e}
	if p.up.honor >= 2:
		for b in g.bul:
			if b.dead: continue
			var bq := Vector2(b.x, b.y)
			if Geometry2D.get_closest_point_to_segment(bq, pos, tip).distance_to(bq) > HONOR.r + b.b.r: continue
			g.dash_dodge(p, b)
			g.block_bullet(b)
			if k.rush_n < HONOR.max:
				k.rush_n += 1
				_feather(g, p, b.x, b.y, UP + (k.rush_n % 3 - 1) * 0.7, {"dmg": HONOR.dmg, "src": "dash", "sp0": 240.0, "child": true})

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	var dir: Vector2 = _dash_dir(p)
	k.frost.append({"pts": k.dtrail.duplicate(), "t": 0.0})
	k.dtrail = []
	var tip: Vector2 = p.dash_to + dir * RUSH.ahead
	_vfx(g, p, "sigrip-shatter", tip.x, tip.y, 0.0, 0.7)
	if p.up.glacier > 0:
		# 빙하 돌진: 창끝에서 얼음 창날이 앞으로 뻗는다
		var a: Vector2 = tip
		var b: Vector2 = tip + dir * GLACIER.len
		k.thrust.append({"a": a, "b": b, "t": 0.0})
		for e in g.foes:
			if e.dead: continue
			var q := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < GLACIER.w + e.r:
				g.hurt(e, GLACIER.dmg, p.idx, "dash")
				_vfx(g, p, "sigrip-shatter", e.x, e.y, 0.0, 0.8)
		for bl in g.bul:
			var bq := Vector2(bl.x, bl.y)
			if not bl.dead and Geometry2D.get_closest_point_to_segment(bq, a, b).distance_to(bq) < GLACIER.w + bl.b.r: g.block_bullet(bl)
		_vfx(g, p, "sigrip-shatter", b.x, b.y, 0.0, 0.8)
		_sfx(g, "pop", 0.06, 0.6)

func _update_dash_fx(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for f in k.frost: f.t += dt
	k.frost = k.frost.filter(func(f): return f.t < 0.6)
	for gh in k.ghosts: gh.t += dt
	k.ghosts = k.ghosts.filter(func(gh): return gh.t < 0.4)
	for th in k.thrust: th.t += dt
	k.thrust = k.thrust.filter(func(th): return th.t < 0.35)

# ══ 버스트: 발할라 돌격
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var tgt = _strongest(g)
	k.vh = {"t": 0.0, "fly": false, "gate": false, "pos": Vector2(p.x, p.y - VH.dy), "tid": tgt.id if tgt else -1, "hit": {}, "hit2": {}, "hit3": {},
		"trail": [], "vx": 0.0, "rain_left": 0, "rain_n": 0, "rain_cd": 0.0, "end": VH.curtain * p.mods.bdur + VH.wind, "gate_t": -1.0, "seed": k.n}
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = max(g.shake, 0.15)
	_sfx(g, "powerup", 0.1, 0.9)
	if p.up.warcry > 0: k.cry_t = WARCRY.t * p.mods.bdur + VH.wind

func _foe_by(g, eid: int):
	if eid < 0: return null
	for e in g.foes:
		if e.id == eid and not e.dead: return e
	return null

func _update_valhalla(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var vh: Dictionary = k.vh
	if vh.is_empty(): return
	vh.t += dt
	# 돌격 길의 빛: 오래된 자리부터 사라진다
	for q in vh.trail: q.t += dt
	vh.trail = vh.trail.filter(func(q): return q.t < VH.trail_t)
	if not vh.fly and not vh.gate:
		# 창이 맺힌다: 시그리 머리 위를 따라다닌다
		vh.pos = Vector2(p.x, p.y - VH.dy)
		if vh.t >= VH.wind:
			vh.fly = true
			var tgt = _foe_by(g, vh.tid)
			if tgt == null:
				tgt = _strongest(g)
				vh.tid = tgt.id if tgt else -1
			_sfx(g, "dash", 0.05, 1.0)
			_sfx(g, "shift", 0.1, 0.8)
			g.shake = max(g.shake, 0.25)
			_vfx(g, p, "sigrip-nova", vh.pos.x, vh.pos.y + 10.0, 0.0, 0.6)
	if vh.fly:
		# 위로 날며 적장 쪽으로 꺾는다. 지나간 길의 적을 찌르고 탄을 지운다
		var tgt = _foe_by(g, vh.tid)
		var from: Vector2 = vh.pos
		var tx: float = tgt.x if tgt and tgt.y < vh.pos.y else vh.pos.x
		# 옆으로는 목표 쪽으로 가속해 부드럽게 휜다 (최대 side)
		var want: float = clamp((tx - vh.pos.x) * 9.0, -VH.side, VH.side)
		vh.vx = move_toward(vh.vx, want, VH.side * 7.0 * dt)
		vh.pos.x += vh.vx * dt
		vh.pos.y -= VH.sp * dt
		vh.trail.append({"p": vh.pos, "t": 0.0})
		_lance_sweep(g, p, from, vh.pos, VH.w, VH.dmg, vh.hit, true)
		if p.up.einherjar > 0:
			for sd in [-1.0, 1.0]:
				var o := Vector2(sd * EINH.dx, 18.0)
				_lance_sweep(g, p, from + o, vh.pos + o, VH.w * 0.8, VH.dmg * EINH.k, vh.hit2 if sd < 0.0 else vh.hit3, false)
		if p.up.bifrost > 0: _bridge_add(k, from, vh.pos)
		if vh.pos.y < -24.0:
			vh.fly = false
			vh.gate = true
			vh.gate_t = vh.t
			_gate(g, p)
	if vh.gate:
		# 장막에서 깃털이 쏟아진다
		vh.rain_cd -= dt
		while vh.rain_left > 0 and vh.rain_cd <= 0.0:
			vh.rain_cd += VH.rain_t / float(vh.rain_n)
			vh.rain_left -= 1
			var i: int = vh.rain_n - vh.rain_left
			var x: float = fposmod(i * 97.0 + vh.seed * 31.0, C.W - 40.0) + 20.0
			_feather(g, p, x, 24.0 + (i % 3) * 10.0, PI / 2.0 + sin(i * 2.4) * 0.5, {"dmg": VH.rain_dmg, "src": "burst", "sc": 1.15, "sp0": 160.0,
				"range": 520.0, "life": 2.6, "child": true, "mod": Color(1.1, 1.15, 1.2)})
	if vh.t >= vh.end and vh.rain_left <= 0: k.vh = {}

## 창 한 자루가 from → to 를 지나며 둘레 w 안의 적을 한 번씩 찌르고 탄을 지운다
func _lance_sweep(g, p, from: Vector2, to: Vector2, w: float, dmg: float, hit: Dictionary, main: bool) -> void:
	for e in g.foes:
		if e.dead or hit.has(e.id): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, from, to).distance_to(q) > w + e.r: continue
		if e.boss and g.boss_invuln(e): continue
		hit[e.id] = true
		g.hurt(e, dmg, p.idx, "burst")
		_vfx(g, p, "sigrip-nova" if main and e.boss else "sigrip-shatter", e.x, e.y, 0.0, 0.8 if main else 0.7)
		if main:
			g.shake = max(g.shake, 0.35 if e.boss else 0.15)
			_sfx(g, "boom", 0.1, 0.8 if e.boss else 0.4)
	for b in g.bul:
		if b.dead: continue
		var bq := Vector2(b.x, b.y)
		if Geometry2D.get_closest_point_to_segment(bq, from, to).distance_to(bq) < (VH.clear_w if main else VH.clear_w * 0.7) + b.b.r: g.block_bullet(b)

## 발할라의 문: 창이 하늘 끝에 닿아 문이 열린다. 화면의 적을 치고 탄을 모두 지운다
func _gate(g, p) -> void:
	var k: Dictionary = p.kit
	var vh: Dictionary = k.vh
	g.shake = max(g.shake, 0.4)
	g.flash = max(g.flash, 0.07)
	_sfx(g, "boom", 0.1, 0.7)
	_sfx(g, "clear", 0.1, 0.8)
	_vfx(g, p, "sigrip-nova", clamp(vh.pos.x, 30.0, C.W - 30.0), 40.0, 0.0, 1.6)
	for e in g.foes:
		if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
		g.hurt(e, VH.gate, p.idx, "burst")
		_vfx(g, p, "sigrip-shatter", e.x, e.y, 0.0, 1.1 if e.boss else 0.8)
	for b in g.bul: g.block_bullet(b)
	vh.rain_n = int(round(VH.rain * p.mods.bdur))
	vh.rain_left = vh.rain_n
	vh.rain_cd = 0.05

# ── 비프로스트 (버스트 변형): 돌격한 길이 무지개 다리로 남는다
func _bridge_add(k: Dictionary, a: Vector2, b: Vector2) -> void:
	k.bridges.append({"a": a, "b": b, "t": BIFROST.t})

func _update_bridges(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.bridges.is_empty(): return
	for z in k.bridges: z.t -= dt
	k.bridges = k.bridges.filter(func(z): return z.t > 0.0)
	for z in k.bridges:
		for b in g.bul:
			if b.dead: continue
			var bq := Vector2(b.x, b.y)
			if Geometry2D.get_closest_point_to_segment(bq, z.a, z.b).distance_to(bq) < VH.w * 0.8 + b.b.r: g.block_bullet(b)
	# 다리 위의 적: 조각마다 따로 세지 않고 적마다 한 번
	for e in g.foes:
		if e.dead: continue
		var q := Vector2(e.x, e.y)
		for z in k.bridges:
			if Geometry2D.get_closest_point_to_segment(q, z.a, z.b).distance_to(q) < VH.w + e.r:
				g.hurt(e, BIFROST.dps * dt, p.idx, "burst")
				break

# ══ 그리기
## 적 아래: 오로라 장막, 돌격 길의 빛, 무지개 다리
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	_draw_bridges(c, g, p)
	var vh: Dictionary = k.vh
	if vh.is_empty(): return
	var t: float = vh.t
	var a: float = clamp(t / 0.4, 0.0, 1.0) * clamp((vh.end - t) / 0.6, 0.0, 1.0)
	_draw_curtain(c, g, p, a, 1.0 + (1.0 - clamp((t - vh.gate_t) / 0.5, 0.0, 1.0)) * 1.2 if vh.gate_t >= 0.0 else 1.0)
	# 돌격 길: 흰 심지와 오로라빛 띠가 남았다가 사라진다
	var tr: Array = vh.trail
	if tr.size() > 1:
		# 아래(초록)에서 위(보라)로 물드는 오로라 띠 + 흰 심지. 오래된 끝부터 사라진다
		var tp: Array = []
		for q in tr: tp.append(q.p)
		var u0: float = 1.0 - tr[0].t / VH.trail_t
		var u1: float = 1.0 - tr[tr.size() - 1].t / VH.trail_t
		D.trail(c, g, tp, VH.w * 1.5 * (0.3 + 0.7 * u0), VH.w * 1.5 * (0.3 + 0.7 * u1), u0 * 0.55, u1 * 0.95, AUR, 0.9)

## 오로라 장막: 화면 위쪽에 굽이치는 빛의 띠 셋과 아래로 늘어지는 빛줄기
func _draw_curtain(c: CanvasItem, g, p, a: float, boost: float) -> void:
	if a <= 0.01: return
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), D.tc(Color(0.0, 0.03, 0.06, 0.3 * a)))
	var tm: float = g.time
	var s: Dictionary = p.fx["strip-aurora"]
	var sw: float = s.tex.get_width() / float(s.d)
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for i in 3:
		var col: Color = AUR[i]
		var hgt: float = (74.0 - i * 8.0) * (0.75 + 0.25 * boost)
		var ka: float = minf(a * (0.5 + 0.25 * boost), 1.0)
		var quads: Array = []
		var x := -12.0
		while x < C.W + 12.0:
			var p0 := Vector2(x, _aur_y(x, tm, i))
			var p1 := Vector2(x + 12.0, _aur_y(x + 12.0, tm, i))
			var dn := Vector2(0, hgt)
			var u0: float = (x + tm * (7.0 - i * 5.0)) / sw
			var u1: float = u0 + 12.0 / sw
			quads.append([PackedVector2Array([p0, p1, p1 + dn, p0 + dn]), PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)])])
			x += 12.0
		var body := Color(col.lerp(Color.WHITE, 0.15), ka * 0.85)
		for q in quads: c.draw_primitive(q[0], PackedColorArray([body, body, body, body]), q[1], s.tex)
		var gc := Color(col.r * 0.45 * ka, col.g * 0.45 * ka, col.b * 0.45 * ka)
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(D.off, 0.0, Vector2.ONE)
			c2.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			for q in quads: c2.draw_primitive(q[0], PackedColorArray([gc, gc, gc, gc]), q[1], s.tex))

func _aur_y(x: float, tm: float, i: int) -> float:
	return 22.0 + i * 20.0 + sin(x * 0.028 + tm * (0.9 + i * 0.3) + i * 2.0) * 12.0 + sin(x * 0.07 - tm * 1.7) * 4.0

func _draw_bridges(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for z in k.bridges:
		var u: float = clamp(z.t / 0.6, 0.0, 1.0)
		D.beam(c, g, z.a, (z.b - z.a).angle(), (z.b - z.a).length(), VH.w * 1.3, AUR[1].lerp(AUR[0], 0.5 + 0.5 * sin(g.time * 3.0)), 0.75 * u, false, 0.8)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	_draw_ghosts(c, g, p)
	# 사슬 창: 적에 박힌 창과 손까지 이어진 얼음 사슬. 뽑힐 때 창이 뒤로 튀어나온다
	var ssh: Dictionary = fxs["sigrip-spear"]
	for st in k.stuck:
		if st.e.dead: continue
		var sq := Vector2(st.e.x + st.ox, st.e.y + st.oy)
		D.streak(c, Vector2(p.x + 6.0, p.y - 14.0), sq, ICE, 0.16, 0.8)
		D.fx_rot(c, ssh, D.loop_frame(g, ssh, int(st.dmg)), st.ang, sq.x - cos(st.ang) * 8.0, sq.y - sin(st.ang) * 8.0, Color(1, 1, 1, clamp(st.t / 0.4, 0.0, 1.0)), 0.6 * st.sc)
	for pq in k.pulls:
		var pu: float = pq.t / 0.25
		var pv: Vector2 = pq.a - Vector2.from_angle(pq.ang) * (8.0 + 50.0 * pu)
		D.streak(c, pq.a, pv, PALE, 0.8 * (1.0 - pu), 1.5)
		D.fx_rot(c, ssh, 0, pq.ang, pv.x, pv.y, Color(1, 1, 1, 1.0 - pu), 0.6)
	# 깃 세우기: 나란한 깃이 꽂히는 동안 머리 위로 곧은 빛깃
	if k.plumb_t > 0.0: D.streak(c, Vector2(p.x, p.y - 26.0), Vector2(p.x, p.y - 44.0), PALE, 0.8 * k.plumb_t / 0.15, 1.4)
	# 서리 표식: 적 둘레의 얼음 결정 (쌓인 수만큼)
	if p.up.rime > 0:
		var need: int = RIME.need[mini(p.up.rime, 2) - 1]
		for eid in k.rime:
			var m: Dictionary = k.rime[eid]
			var e = m.e
			if e.dead or m.n <= 0: continue
			var rr: float = e.r + 5.0
			for i in m.n:
				var an: float = g.time * 1.6 + i * TAU / need
				var q := Vector2(e.x, e.y) + Vector2(cos(an), sin(an) * 0.6) * rr
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -2), q + Vector2(1, 0), q + Vector2(0, 2), q + Vector2(-1, 0)]), D.tc(PALE))
				D.dot(c, Rect2(q.x - 0.5, q.y - 0.5, 1, 1), Color.WHITE, 0.5)
			if m.n >= need - 1: D.ring(c, Vector2(e.x, e.y), rr + 2.0, ICE, 0.4 + 0.3 * sin(g.time * 18.0), 0.0, TAU, 1.0)
	# 결투 표식: 찔린 적 머리 위 금빛 꺾쇠
	for eid in k.duel:
		var dl: Dictionary = k.duel[eid]
		var e2 = dl.e
		if e2.dead: continue
		var fa: float = clamp(dl.t / 0.4, 0.0, 1.0)
		var top := Vector2(e2.x, e2.y - e2.r - 6.0)
		c.draw_polyline(PackedVector2Array([top + Vector2(-4, -2), top, top + Vector2(4, -2)]), D.tc(Color(GOLD, 0.9 * fa)), 1.0, true)
		D.ring(c, Vector2(e2.x, e2.y), e2.r + 3.0, GOLD, 0.35 * fa, 0.0, TAU, 1.0)
	# 얼음 꽃: 박힌 자리에 결정이 자라났다가 터진다 (예고)
	for b in k.blooms:
		var u: float = clamp(b.t / BLOOM.delay, 0.0, 1.0)
		var r: float = BLOOM.r * (0.35 + 0.65 * u)
		for i in 6:
			var an: float = i * TAU / 6.0 + 0.3
			var tip := Vector2(b.x, b.y) + Vector2(cos(an), sin(an)) * r * 0.55
			D.streak(c, Vector2(b.x, b.y), tip, ICE, 0.4 + 0.5 * u, 1.0)
		D.ring(c, Vector2(b.x, b.y), r, PALE, 0.25 + 0.5 * u, 0.0, TAU, 1.0)
	# 창을 던지는 손: 짧은 빛
	if k.throw_t > 0.0:
		var hp := Vector2(p.x + 6.0, p.y - 14.0)
		D.streak(c, hp - Vector2.from_angle(k.throw_a) * 8.0, hp + Vector2.from_angle(k.throw_a) * 4.0, PALE, k.throw_t / 0.18, 1.5)
	# 서리 자국: 돌진한 길에 서리가 내려앉았다가 사라진다
	for f in k.frost:
		var pts: Array = f.pts
		var u2: float = f.t / 0.6
		D.trail(c, g, pts, 2.0, 5.0 * (1.0 - u2) + 1.5, 0.3 * (1.0 - u2), 0.7 * (1.0 - u2), [ICE, PALE], 0.5)
		for i in range(0, pts.size(), 2):
			var q2: Vector2 = pts[i] + Vector2(sin(i * 2.1) * 4.0, cos(i * 1.7) * 3.0 + u2 * 4.0)
			c.draw_rect(Rect2(q2.x, q2.y, 1, 1), Color(1, 1, 1, 0.8 * (1.0 - u2)))
	# 빙하 돌진: 앞으로 뻗는 얼음 창날
	for th in k.thrust:
		var v: float = th.t / 0.35
		var grow: float = clamp(th.t / 0.06, 0.0, 1.0)
		var b2: Vector2 = th.a.lerp(th.b, grow)
		var nrm: Vector2 = (th.b - th.a).orthogonal().normalized() * GLACIER.w * (1.0 - v * 0.6)
		c.draw_colored_polygon(PackedVector2Array([th.a + nrm, b2, th.a - nrm]), D.tc(Color(PALE, 0.75 * (1.0 - v))))
		D.streak(c, th.a, b2, Color.WHITE, 1.0 - v, 1.5)
	_draw_valhalla(c, g, p)

## 버스트 그림: 빛 날개, 맺히는 창, 돌격하는 오로라 창
func _draw_valhalla(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var vh: Dictionary = k.vh
	if vh.is_empty(): return
	var fxs: Dictionary = p.fx
	var t: float = vh.t
	var wsh: Dictionary = fxs["sigrip-wings"]
	if t * wsh.fps < wsh.n: D.fx_frame(c, wsh, int(t * wsh.fps), p.x, p.y - 2.0, 1.0)
	var lsh: Dictionary = fxs["sigrip-lance"]
	if not vh.fly and not vh.gate:
		# 맺히는 창: 빛이 모여 창이 자라고, 나가기 직전 떨린다
		var u: float = clamp(t / VH.wind, 0.0, 1.0)
		var jit: float = sin(t * 80.0) * 1.0 if u > 0.75 else 0.0
		var q: Vector2 = vh.pos + Vector2(jit, 0)
		for i in 8:
			var s: float = fposmod(u * 2.2 + i * 0.125, 1.0)
			var an: float = i * TAU / 8.0 + t * 3.0
			var d: float = (1.0 - s) * 34.0 + 4.0
			var fp: Vector2 = q + Vector2(cos(an), sin(an)) * d
			D.streak(c, fp + Vector2(cos(an), sin(an)) * 4.0, fp, AUR[i % 3], s * u, 1.0)
		D.ring(c, q, 26.0 * (1.0 - u) + 6.0, PALE, u, 0.0, TAU, 1.0)
		D.fx_rot(c, lsh, D.loop_frame(g, lsh), UP, q.x, q.y + 12.0, Color(1, 1, 1, 0.4 + 0.6 * u), 0.35 + 0.45 * u)
	elif vh.fly:
		D.fx_rot(c, lsh, D.loop_frame(g, lsh), UP + vh.vx / VH.sp * 0.8, vh.pos.x, vh.pos.y + 24.0, Color.WHITE, 1.2)
		if p.up.einherjar > 0:
			for sd in [-1.0, 1.0]:
				D.fx_rot(c, lsh, D.loop_frame(g, lsh, 3), UP, vh.pos.x + sd * EINH.dx, vh.pos.y + 38.0, Color(0.85, 0.8, 1.3, 0.75), 0.7)

## 돌진 잔상: 시그리의 흰 실루엣을 얼음빛으로 (갓 생긴 것일수록 밝다), 돌진 중 앞세운 창
static var _white := {}
func _draw_ghosts(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var sheet: Dictionary = g.A.chars[p.look].sheet
	if not k.ghosts.is_empty() and sheet.tex != null:
		if not _white.has(sheet.tex): _white[sheet.tex] = AS.whiten(sheet.tex)
		var wt: Texture2D = _white[sheet.tex]
		for gh in k.ghosts:
			var u: float = gh.t / 0.4
			var a: float = pow(1.0 - u, 1.6)
			var col: Color = AUR[int(gh.x + gh.y) % 3].lerp(PALE, 0.5)
			var src: Rect2 = g.A.char_src(sheet, gh.fr)
			var dst: Rect2 = g.A.char_dst(sheet, gh.x, gh.y)
			c.draw_texture_rect_region(wt, dst, src, D.tc(Color(col, a * 0.45)))
			D.glow.append([wt, src, dst, Transform2D(0.0, D.off), D.tc(Color(col.r * a * 0.5, col.g * a * 0.5, col.b * a * 0.5))])
	if p.dash_t > 0.0:
		var dir: Vector2 = _dash_dir(p)
		var pts: Array = k.dtrail
		# 오로라 꼬리
		D.trail(c, g, pts, 2.0, 11.0, 0.0, 0.9, AUR, 0.8)
		D.fx_rot(c, p.fx["sigrip-spear"], D.loop_frame(g, p.fx["sigrip-spear"]), dir.angle(), p.x + dir.x * (RUSH.ahead - 4.0), p.y + dir.y * (RUSH.ahead - 4.0), Color(1.2, 1.2, 1.3), 0.8)
