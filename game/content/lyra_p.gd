# 리라 — 심해의 가희 (보스였던 캐릭터, GDD 3.8 · 3.5). 가라앉은 신전의 세이렌 아이돌, 마린의 소꿉친구.
# 키트: 쫓아가는 하트 음표 / 박자마다 퍼지는 음파 고리(가까울수록 셈) / 거품을 타고 도약(내려앉으면 거품이 터짐) /
#       버스트 '앙코르 콘서트'(화면이 콘서트장이 된다: 조명·응원봉·레이저, 박자마다 음파와 음표 폭풍, 끝에 하트 피날레).
# 보스 때의 기술을 살렸다: 물결 음표 고리 → 음파 고리, 거품 감옥·서라운드 앰프·진주 목걸이·커튼콜 → 강화.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 fx/dsrl/lyrap-*.js → assets/fx/, 색 변형 variants-lyrap.json.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고(판정 없는 탄 · draw_back · draw_under), 피해는 g.hurt 가 호스트에서만 준다.
# 효과음은 g.sfx(이름, 간격, 음량) (run.gd → play.gd 의 "sfx" 사건, 양쪽에서 각자 울린다).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const PINK := Color("ff6ab0")
const AQUA := Color("6af0ff")
const LILAC := Color("b89aff")
const GOLD := Color("ffd25a")
const COLS := ["", "-aqua", "-lilac", "-gold"]     # 하트 음표 시트 색 (lyrap-heart<색>)

var id := "lyra"
var name := "리라"
var title := "심해의 가희"
var asset := "lyra"            # assets/characters/lyra-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/lyra-portrait-*)
var color := Color("7fe8ff")
var unlock := true
var unlock_boss := "lyra"      # 보스 리라를 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "lyra"          # 혼자 할 때 보스 리라가 나오지 않는다
# 대화 표정: 보스 초상화는 base·smile·sad 셋뿐이라 대본의 다른 표정을 이어 준다
var face_alias := {"laugh": "smile", "grin": "smile", "smug": "smile", "smirk": "smile", "soft": "smile", "teary": "sad", "cry": "sad",
	"damaged": "sad", "pout": "sad", "shock": "sad", "flustered": "sad", "angry": "base", "serious": "base", "resolute": "base", "surprised": "base"}
# 대시: 거품을 타고 뛰어올랐다 내려앉는 도약 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "leap"}

# ── 기본: 하트 음표. gap 초(8분음표)마다 n 개를 좌우로 벌려 내보낸다. wait 초 뒤부터 turn 으로 적을 쫓고, 날아가며 살랑인다 (임시값)
const NOTE := {"gap": 0.25, "n": 2, "dmg": 8.1, "sp": 250.0, "turn": 5.0, "wait": 0.1, "range": 300.0, "spread": 0.5, "focus": 0.12, "wob": 4.0, "life": 2.6}
# ── 보조: 음파 고리. every 초(두 박)마다 몸에서 퍼진다. grow 초에 반지름 R 까지. 닿는 순간의 거리에 따라 피해 near → far (임시값)
const RING := {"every": 1.0, "R": 118.0, "grow": 0.5, "near": 19.0, "far": 11.0}
# ── 대시: 내려앉으며 거품이 터진다. 반지름 r 안 적에게 dmg (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const LAND := {"r": 30.0, "dmg": 30.0}
# ── 버스트 앙코르 콘서트: 조명이 켜지는 open 초 뒤 beat 초마다 박자. fin 초에 피날레, end 초에 막이 내린다.
#    박자마다 음표 notes 개(피해 note) + 화면을 덮는 음파 고리(반지름 R, 피해 ring, 닿은 탄을 지움). 피날레: 화면의 적 모두에게 fin_dmg, 음표 shower 개 (임시값)
const CON := {"open": 0.5, "beat": 0.4, "fin": 4.0, "end": 4.9, "notes": 6, "note": 5.0, "R": 300.0, "grow": 0.6, "ring": 5.0, "fin_dmg": 100.0, "shower": 24, "shower_dmg": 4.0}
# ── 고유 강화 수치 (임시값)
const CHORD := {"n": 3, "k": 0.72, "spread": 0.75}
const BIG := {"gap": 0.5, "dmg": 34.0, "r": 26.0, "beat": 10.0}
const CHARM := {"need": 5, "keep": 3.0, "t": 3.0, "vuln": 0.15, "slow": 0.3, "burst": 4}
const ECHO := {"delay": 0.5, "k": 0.45, "n": 2, "dmg": 5.0}
const PRISON := {"t": 0.8, "dmg": 7.0, "stun": 1.2}
const AMP := {"n": 2, "dmg": 4.5, "x": 14.0}
const FORTE := {"k": 1.15, "vuln_t": 1.5, "vuln": 0.08}
const CURTAIN := {"rows": 14, "dmg": 5.0, "sp": 210.0}
const ENCORE2 := {"more": 2.0}
const CHORUS := {"t": 10.0, "gap": 0.5, "dmg": 6.0}
const PEARL := {"n": 6, "hold": 0.35, "step": 0.06, "dmg": 9.0, "sp": 300.0}
const STAGE := {"r_k": 1.5, "t": 1.5, "rate": 0.7}
# 진화 '열광' (매료 + 포르테): 음파 고리가 매료된 적에 닿으면 그 적이 울려 작은 고리가 퍼진다(반지름 R, 피해 dmg. 그 적도 맞는다) (임시값)
const EVO := {"R": 46.0, "grow": 0.25, "dmg": 9.0}

# 상점 카드 (deck.gd). '마이크 스탠드': 내려앉은 자리에 t 초 동안 마이크가 서고, 음파 고리가 거기서 퍼진다(피해 k 배).
# '정박 착지': 고리가 울릴 때(±win 초)에 맞춰 내려앉으면 그 자리에서 고리가 하나 더(본 고리의 k 배) (임시값)
const STAND := {"t": 6.0, "k": 1.25}
const BEAT := {"win": 0.12, "k": [0.9, 1.5], "cue": 0.3}

# 판정점은 스프라이트 틀(32×48)의 (16, 24)
var stats := {"speed": 158.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"앙코르, 고마워~! 다음 무대에서 또 만나요♪\"", "lose": "\"아직… 마지막 곡이 남았는데…\""}
var info := {
	"world": "가라앉은 신전의 하늘",
	"intro": "가라앉은 신전의 가희인 세이렌. 관객이 없으면 못 견디는 외로운 스타였지만, 제정신을 찾은 뒤로는 소꿉친구 마린을 따라 균열을 막으러 나섰다. 가는 곳마다 노래도 한 곡씩 부를 생각이다.",
	"trait": "하트 음표가 적을 쫓아가 멀리서도 꾸준히 맞힌다. 박자마다 퍼지는 음파 고리는 가까이 붙을수록 세다.",
	"skills": [
		["기본 공격", "하트 음표. 좌우로 살랑이며 날아가 적을 따라간다."],
		["보조", "음파 고리. 두 박마다 몸에서 음파가 퍼진다. 가까운 적일수록 세게 맞는다."],
		["버스트", "앙코르 콘서트. 화면이 콘서트장이 되어 박자마다 음파와 음표 폭풍이 쏟아지고 탄을 지운다. 끝에 하트 피날레."],
		["대시", "거품을 타고 뛰어오른다. 내려앉으면 거품이 터져 둘레 적에게 피해를 준다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "chord", "branch": "기본 · 변형", "name": "화음", "max": 1, "cat": "atk", "excl": ["bignote"],
			"desc": func(_lv): return "하트 음표가 %d개씩 더 넓게 퍼진다(한 개 피해 %d%%)." % [CHORD.n, CHORD.k * 100]},
		{"id": "bignote", "branch": "기본 · 변형", "name": "온음표", "max": 1, "cat": "atk", "excl": ["chord"],
			"desc": func(_lv): return "한 박(%.1f초)마다 큰 하트 음표 하나(피해 %d). 맞으면 두근 울려 둘레 적에게 %d." % [BIG.gap, BIG.dmg, BIG.beat]},
		{"id": "charm", "branch": "기본", "name": "매료", "max": 2, "cat": "atk",
			"desc": func(lv): return "하트 음표 %d개를 맞은 적이 %d초 동안 매료된다: 받는 피해 +%d%%, 느려짐." % [CHARM.need, CHARM.t, CHARM.vuln * 100] if lv == 1 \
				else "매료된 적이 쓰러지면 하트 음표 %d개가 튀어나와 다른 적을 쫓는다." % CHARM.burst},
		{"id": "resonance", "branch": "보조", "name": "공명", "max": 2, "cat": "atk",
			"desc": func(lv): return "음파 고리가 한 박 늦게 한 번 더 울린다(%d%%)." % (ECHO.k * 100) if lv == 1 \
				else "음파 고리가 다 퍼지면 끝에서 하트 음표 %d개가 흩어져 적을 쫓는다(피해 %d)." % [ECHO.n, ECHO.dmg]},
		{"id": "prison", "branch": "보조 · 변형", "name": "거품 감옥", "max": 1, "cat": "atk", "excl": ["amp", "lyra_stand"],
			"desc": func(_lv): return "음파 고리에 맞은 적을 거품에 가둔다(%.1f초 묶음, 보스 제외). 거품이 터지며 %d." % [PRISON.stun, PRISON.dmg]},
		{"id": "amp", "branch": "보조 · 변형", "name": "서라운드 앰프", "max": 1, "cat": "atk", "excl": ["prison", "lyra_stand"],
			"desc": func(_lv): return "양옆 벽에 거품 앰프가 따라온다. 음파 고리가 울릴 때마다 앰프도 하트 음표 %d개씩(피해 %d)." % [AMP.n, AMP.dmg]},
		{"id": "forte", "branch": "보조", "name": "포르테", "max": 2, "cat": "atk",
			"desc": func(lv): return "음파 고리 피해 +%d%%." % ((FORTE.k - 1.0) * 100) if lv == 1 \
				else "음파 고리에 맞은 적은 %.1f초 동안 받는 피해 +%d%%." % [FORTE.vuln_t, FORTE.vuln * 100]},
		{"id": "curtain", "branch": "버스트 · 변형", "name": "커튼콜", "max": 1, "cat": "atk", "excl": ["encore2"],
			"desc": func(_lv): return "피날레 때 양옆에서 음표 줄기 %d줄이 쏟아져 들어와 적을 휩쓴다." % (CURTAIN.rows * 2)},
		{"id": "encore2", "branch": "버스트 · 변형", "name": "앙코르 앙코르!", "max": 1, "cat": "util", "excl": ["curtain"],
			"desc": func(_lv): return "콘서트가 %d초 길어진다. 그동안 박자마다 계속 탄을 지운다." % ENCORE2.more},
		{"id": "chorus", "branch": "버스트", "name": "백코러스", "max": 2, "cat": "atk",
			"desc": func(lv): return "버스트 뒤 %d초 동안 소라 마이크가 곁에 떠서 하트 음표를 쏜다." % CHORUS.t if lv == 1 else "소라 마이크 둘."},
		{"id": "pearl", "branch": "대시 · 변형", "name": "진주 목걸이", "max": 1, "cat": "atk",
			"desc": func(_lv): return "뛰어오른 길에 진주 %d알이 늘어서 반짝이다 차례로 적에게 날아간다(피해 %d)." % [PEARL.n, PEARL.dmg]},
		{"id": "stage", "branch": "대시", "name": "물방울 무대", "max": 2, "cat": "util",
			"desc": func(lv): return "내려앉는 거품이 %.1f배 커지고 닿은 탄을 지운다." % STAGE.r_k if lv == 1 \
				else "내려앉은 뒤 %.1f초 동안 하트 음표를 %d%% 더 빨리 쏜다." % [STAGE.t, (1.0 / STAGE.rate - 1.0) * 100]},
		{"id": "evo_lyra", "branch": "진화", "name": "열광", "max": 1, "cat": "atk", "evo": ["charm", "forte"],
			"desc": func(_lv): return "음파 고리가 매료된 적에 닿으면 그 적이 울려 둘레로 작은 음파가 퍼진다(피해 %d, 그 적도 맞는다)." % EVO.dmg},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "lyra_stand", "branch": "보조 · 변형", "name": "마이크 스탠드", "max": 1, "cat": "atk", "excl": ["prison", "amp"],
			"desc": func(_lv): return "내려앉은 자리에 마이크가 %d초 동안 선다. 그동안 음파 고리는 마이크에서 퍼진다(피해 +%d%%)." % [STAND.t, roundi((STAND.k - 1.0) * 100.0)]},
		{"id": "lyra_beat", "branch": "대시", "name": "정박 착지", "max": 2, "cat": "atk",
			"desc": func(lv): return "음파 고리가 울리는 순간에 맞춰 내려앉으면 그 자리에서 고리가 하나 더 퍼진다(피해 %d%%)." % roundi(BEAT.k[lv - 1] * 100.0)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "big_cd": 0.2, "ring_cd": 0.5, "n": 0, "rings": [], "echo": [], "charm": {}, "bubs": [], "amps": [], "amp_y": p.y,
		"pearls": [], "con": {}, "chorus_t": 0.0, "chorus_cd": 0.0, "stage_t": 0.0, "confetti": [], "ring_fl": 0.0, "stand": {}, "on_beat": false}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 하트 음표: 똑바로 세워 그리고, 꼬리는 지나온 방향으로 빛줄기
	k.draw_note = func(c, s):
		var sh: Dictionary = fxs["lyrap-heart" + COLS[s.col]]
		var dir := Vector2.from_angle(s.ang)
		var sc: float = s.get("sc", 1.0)
		var tc: Color = [PINK, AQUA, LILAC, GOLD][s.col]
		D.streak(c, Vector2(s.x, s.y) - dir * 11.0 * sc, Vector2(s.x, s.y) - dir * 2.0, tc, 0.55, 1.5 * sc)
		D.fx_frame(c, sh, D.loop_frame(g, sh), s.x, s.y, sc)
	k.draw_pearl = func(c, s):
		var sh: Dictionary = fxs["lyrap-pearl"]
		var u: float = clamp(s.t / s.hold, 0.0, 1.0) if s.sp <= 0.0 else 1.0
		D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y, 0.6 + 0.4 * u)
		if s.sp <= 0.0 and int(g.time * 14.0 + s.seed) % 3 == 0: D.ring(c, Vector2(s.x, s.y), 5.0, Color("ffd8f0"), 0.4, 0.0, TAU, 1.0)
	k.draw_sheet = func(c, s):
		var sh: Dictionary = fxs[s.fx]
		var fr: int = int(s.t * sh.fps)
		D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.note_hit = func(s, e): _note_hit(g, p, s, e)
	k.big_hit = func(s, e):
		_vfx(g, p, "lyrap-heart-pop", s.x, s.y, 1.5)
		k.rings.append({"x": s.x, "y": s.y, "t": 0.0, "R": BIG.r, "grow": 0.22, "near": BIG.beat, "far": BIG.beat, "hit": {e.id: true}, "src": "main", "col": PINK, "small": true})
		_charm(g, p, e, 2)
	k.pearl_hit = func(s, _e): _vfx(g, p, "lyrap-heart-pop", s.x, s.y, 0.6, Color(0.9, 0.95, 1.0))
	k.plain_hit = func(s, _e):
		if g.shots.size() < 300: _vfx(g, p, "lyrap-heart-pop", s.x, s.y, 0.7)
	g.on("kill", func(e, _o):
		var ch = k.charm.get(e.id)
		k.charm.erase(e.id)
		# 매료 2단계: 매료된 적이 쓰러지면 하트 음표가 튀어나온다 (양쪽에서 같은 자리·같은 수)
		if ch != null and ch.on > 0.0 and p.up.charm >= 2 and not g.dead:
			for i in CHARM.burst:
				g.add_shot(_note(g, p, e.x, e.y, UP + (i - (CHARM.burst - 1) / 2.0) * 0.9, {"child": true, "turn": NOTE.turn, "sc": 0.85})))

func _sfx(g, n: String, v := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, 0.05, v)

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE) -> void:
	var sh = p.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "draw": p.kit.draw_sheet})

func _note(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "col": k.n % 2, "sp": NOTE.sp, "dmg": NOTE.dmg, "r": 4.5, "range": NOTE.range, "life": NOTE.life,
		"wph": float(k.n % 7) * 0.9, "owner": p.idx, "src": "main", "note": true, "draw": k.draw_note, "on_hit": k.note_hit}
	s.merge(o, true)
	return s

## 하트 음표 명중: 하트가 톡, 매료 표식
func _note_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 2 == 0 or s.get("child", false)) and g.shots.size() < 300:
		_vfx(g, p, "lyrap-heart-pop", s.x, s.y, 0.75, Color.WHITE if s.col == 0 else Color(0.75, 1.0, 1.0))
	_charm(g, p, e, 1)

## 매료: 하트 음표가 쌓이면 걸린다 (양쪽에서 세어 같은 모습이 보이고, 취약·느림은 호스트만 건다)
func _charm(g, p, e, n: int) -> void:
	if p.up.charm <= 0 or e.dead: return
	var k: Dictionary = p.kit
	var m: Dictionary = k.charm.get(e.id, {"n": 0, "t": 0.0, "e": e, "on": 0.0})
	m.t = CHARM.keep
	k.charm[e.id] = m
	if m.on > 0.0: return
	m.n += n
	if m.n < CHARM.need: return
	m.n = 0
	m.on = CHARM.t
	_vfx(g, p, "lyrap-heart-pop", e.x, e.y - e.r, 1.3)
	g.vuln(e, CHARM.t, CHARM.vuln)
	g.slow(e, CHARM.t, CHARM.slow)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var rate: float = p.mods.rate * (STAGE.rate if k.stage_t > 0.0 else 1.0)
	k.stage_t = max(0.0, k.stage_t - dt)
	k.ring_fl = max(0.0, k.ring_fl - dt)
	# ── 기본: 하트 음표 (온음표면 한 박마다 큰 음표)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		if p.up.bignote > 0:
			k.fire_cd += BIG.gap * rate
			g.add_shot(_note(g, p, p.x, p.y - 16.0, UP, {"dmg": BIG.dmg, "r": 7.5, "sc": 1.7, "sp": 220.0, "on_hit": k.big_hit, "col": 0}))
		else:
			k.fire_cd += NOTE.gap * rate
			var n: int = CHORD.n if p.up.chord > 0 else NOTE.n
			var spread: float = lerp(CHORD.spread if p.up.chord > 0 else NOTE.spread, NOTE.focus, p.focus)
			for i in n:
				var u: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
				var o := {"wdir": 1.0 if u >= 0.0 else -1.0}
				if p.up.chord > 0: o.dmg = NOTE.dmg * CHORD.k
				g.add_shot(_note(g, p, p.x + u * 7.0, p.y - 12.0, UP + u * spread, o))
	# 하트 음표: 잠깐 곧게 날다가 쫓기 시작하고, 날아가며 살랑인다
	for s in g.shots:
		if s.dead or not s.get("note", false) or s.owner != p.idx: continue
		if s.t >= NOTE.wait and not s.has("turn"): s.turn = NOTE.turn
		s.ang += cos(s.t * 12.0 + s.wph) * NOTE.wob * dt * s.get("wdir", 1.0)
	# 백코러스: 곁의 소라 마이크가 하트 음표
	if k.chorus_t > 0.0:
		k.chorus_t -= dt
		k.chorus_cd -= dt
		if k.chorus_cd <= 0.0 and p.firing:
			k.chorus_cd += CHORUS.gap
			for i in p.up.chorus:
				var mp: Vector2 = _mic_pos(g, p, i)
				g.add_shot(_note(g, p, mp.x, mp.y - 6.0, UP, {"dmg": CHORUS.dmg, "child": true, "sc": 0.85, "col": 2}))
	# ── 보조: 음파 고리 (두 박마다)
	if not k.stand.is_empty():
		k.stand.t -= dt
		if k.stand.t <= 0.0: k.stand = {}
	k.ring_cd -= dt
	if not p.firing: k.ring_cd = max(k.ring_cd, 0.1)
	elif k.ring_cd <= 0.0:
		k.ring_cd += RING.every
		_sing(g, p, 1.0)
	for i in range(k.echo.size() - 1, -1, -1):
		k.echo[i].t -= dt
		if k.echo[i].t <= 0.0:
			_ring(g, p, k.echo[i].x, k.echo[i].y, ECHO.k, LILAC)
			k.echo.remove_at(i)
	_update_rings(g, p, dt)
	_update_charm(g, p, dt)
	_update_amps(g, p, dt)
	_update_pearls(g, p, dt)
	_update_concert(g, p, dt)

## 노래 한 소절: 음파 고리 + (공명) 메아리 + (서라운드 앰프) 앰프 음표
func _sing(g, p, k_dmg: float) -> void:
	var k: Dictionary = p.kit
	k.ring_fl = 0.18
	# 마이크 스탠드: 고리가 세워 둔 마이크에서 퍼진다
	var at := Vector2(p.x, p.y - 6.0)
	if not k.stand.is_empty():
		at = Vector2(k.stand.x, k.stand.y)
		k_dmg *= STAND.k
	_ring(g, p, at.x, at.y, k_dmg, AQUA)
	k.rings[-1].main_ring = true
	if p.up.resonance > 0: k.echo.append({"x": at.x, "y": at.y, "t": ECHO.delay})
	if p.up.amp > 0:
		for a in _amp_pos(g, p):
			a.pulse = 0.3
			for j in AMP.n:
				var ang: float = (0.0 if a.x < C.W / 2.0 else PI) + (j - (AMP.n - 1) / 2.0) * 0.5 + (-0.4 if a.x < C.W / 2.0 else 0.4)
				g.add_shot(_note(g, p, a.x, a.y, ang, {"dmg": AMP.dmg, "src": "sub", "child": true, "sc": 0.85, "col": 1, "turn": NOTE.turn * 0.8}))

func _ring(g, p, x: float, y: float, k_dmg: float, col: Color) -> void:
	var R: float = RING.R
	var f: float = k_dmg * (FORTE.k if p.up.forte > 0 else 1.0)
	p.kit.rings.append({"x": x, "y": y, "t": 0.0, "R": R, "grow": RING.grow, "near": RING.near * f, "far": RING.far * f, "hit": {}, "src": "sub", "col": col, "sub": true})

## 고리: 퍼지는 앞머리가 지나간 적에게 한 번씩. 콘서트 고리(clear)는 닿은 탄도 지운다
func _update_rings(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for i in range(k.rings.size() - 1, -1, -1):
		var rg: Dictionary = k.rings[i]
		rg.t += dt
		var u: float = clamp(rg.t / rg.grow, 0.0, 1.0)
		var r: float = rg.R * (1.0 - pow(1.0 - u, 2.0))
		rg.r = r
		for e in g.foes:
			if e.dead or rg.hit.has(e.id): continue
			var d: float = Vector2(e.x - rg.x, e.y - rg.y).length()
			if d - e.r > r: continue
			rg.hit[e.id] = true
			var dm: float = lerp(rg.near, rg.far, clamp(d / rg.R, 0.0, 1.0))
			g.hurt(e, dm, p.idx, rg.src)
			if rg.get("sub", false):
				if g.shots.size() < 320: _vfx(g, p, "lyrap-heart-pop", e.x + (rg.x - e.x) * e.r / max(d, 1.0), e.y + (rg.y - e.y) * e.r / max(d, 1.0), 0.6, Color(0.7, 1.0, 1.0))
				if p.up.forte >= 2: g.vuln(e, FORTE.vuln_t, FORTE.vuln)
				if p.up.prison > 0 and not _bubbed(k, e): k.bubs.append({"e": e, "t": PRISON.t})
				if p.up.prison > 0 and not e.boss: g.stun(e, PRISON.stun)
				# 진화 열광: 매료된 적이 울려 작은 고리 (이 고리는 sub 표시가 없어 다시 울리지 않는다)
				var ch = k.charm.get(e.id)
				if p.up.get("evo_lyra", 0) > 0 and ch != null and ch.on > 0.0:
					k.rings.append({"x": e.x, "y": e.y, "t": 0.0, "R": EVO.R, "grow": EVO.grow, "near": EVO.dmg, "far": EVO.dmg, "hit": {}, "src": "sub", "col": PINK, "small": true})
		if rg.get("clear", false):
			for b in g.bul:
				if not b.dead and Vector2(b.x - rg.x, b.y - rg.y).length() < r + b.b.r: g.block_bullet(b)
		# 공명 2단계: 다 퍼진 본 고리 끝에서 하트 음표가 흩어진다
		if rg.get("sub", false) and rg.get("main_ring", false) and not rg.has("spilt") and rg.t >= rg.grow and p.up.resonance >= 2:
			rg.spilt = true
			for j in ECHO.n:
				var a: float = UP + (j - (ECHO.n - 1) / 2.0) * 1.2 + rg.t
				g.add_shot(_note(g, p, rg.x + cos(a) * rg.R, rg.y + sin(a) * rg.R, a, {"dmg": ECHO.dmg, "src": "sub", "child": true, "sc": 0.85, "col": 1, "turn": NOTE.turn}))
		if rg.t >= rg.grow + 0.25: k.rings.remove_at(i)

func _bubbed(k: Dictionary, e) -> bool:
	for b in k.bubs:
		if b.e == e: return true
	return false

## 매료 표식의 시간, 거품 감옥
func _update_charm(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for eid in k.charm.keys():
		var m: Dictionary = k.charm[eid]
		m.t -= dt
		m.on = max(0.0, m.on - dt)
		if m.e.dead or (m.t <= 0.0 and m.on <= 0.0): k.charm.erase(eid)
	for i in range(k.bubs.size() - 1, -1, -1):
		var b: Dictionary = k.bubs[i]
		b.t -= dt
		if b.t > 0.0 and not b.e.dead: continue
		k.bubs.remove_at(i)
		if b.e.dead: continue
		_vfx(g, p, "lyrap-splash", b.e.x, b.e.y, clamp((b.e.r + 8.0) / 26.0, 0.5, 1.2))
		g.hurt(b.e, PRISON.dmg, p.idx, "sub")

## 서라운드 앰프: 양옆 벽에서 기체 높이를 천천히 따라온다
func _update_amps(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if p.up.amp <= 0: return
	k.amp_y = lerp(k.amp_y, clamp(p.y - 30.0, 120.0, C.H - 60.0), min(1.0, dt * 3.0))
	for a in _amp_pos(g, p): a.pulse = max(0.0, a.get("pulse", 0.0) - dt)

func _amp_pos(g, p) -> Array:
	var k: Dictionary = p.kit
	if k.amps.is_empty(): k.amps = [{"x": AMP.x, "y": 0.0, "pulse": 0.0}, {"x": C.W - AMP.x, "y": 0.0, "pulse": 0.0}]
	for i in 2: k.amps[i].y = k.amp_y + sin(g.time * 2.0 + i * PI) * 3.0
	return k.amps

func _mic_pos(g, p, i: int) -> Vector2:
	var side: float = -1.0 if i == 0 else 1.0
	return Vector2(p.x + side * 18.0, p.y - 18.0 + sin(g.time * 4.0 + i * PI) * 2.0)

## 진주 목걸이: 한쪽 끝부터 차례로 출발
func _update_pearls(g, p, _dt: float) -> void:
	var k: Dictionary = p.kit
	for i in range(k.pearls.size() - 1, -1, -1):
		var s: Dictionary = k.pearls[i]
		if s.dead:
			k.pearls.remove_at(i)
			continue
		if s.sp <= 0.0 and s.t >= s.hold:
			s.sp = PEARL.sp
			s.turn = 7.0
			s.life = s.t + 2.0
			k.pearls.remove_at(i)

# ══ 버스트 '앙코르 콘서트'
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var more: float = ENCORE2.more if p.up.encore2 > 0 else 0.0
	k.con = {"t": 0.0, "beat": 0, "next": CON.open, "fin": CON.fin + more, "end": CON.end + more, "done": false}
	k.confetti = []
	g.clear_ring(p.x, p.y, 320.0, 0.6)
	g.shake = 0.15
	_vfx(g, p, "lyrap-splash", p.x, p.y, 1.4)
	_sfx(g, "powerup", 0.9)
	if p.up.chorus > 0:
		k.chorus_t = CHORUS.t * p.mods.bdur
		k.chorus_cd = 0.4

func _update_concert(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var cn: Dictionary = k.con
	# 꽃가루는 막이 내린 뒤에도 마저 떨어진다
	for i in range(k.confetti.size() - 1, -1, -1):
		var q: Dictionary = k.confetti[i]
		q.t += dt
		q.vy = min(q.vy + 140.0 * dt, 70.0)
		q.vx *= 1.0 - 1.5 * dt
		q.x += (q.vx + sin(q.t * 5.0 + q.ph) * 18.0) * dt
		q.y += q.vy * dt
		if q.y > C.H + 6.0 or q.t > 3.5: k.confetti.remove_at(i)
	if cn.is_empty(): return
	cn.t += dt
	# 박자: 화면을 덮는 음파 고리(탄 지움) + 음표 폭풍. 마디 첫 박에 더 크게
	while not cn.done and cn.t >= cn.next and cn.next < cn.fin - 0.05:
		cn.next += CON.beat
		var b: int = cn.beat
		cn.beat += 1
		var down: bool = b % 4 == 0
		k.rings.append({"x": p.x, "y": p.y - 6.0, "t": 0.0, "R": CON.R, "grow": CON.grow, "near": CON.ring, "far": CON.ring, "hit": {}, "src": "burst",
			"col": [PINK, AQUA, LILAC, GOLD][b % 4], "clear": true, "con": true})
		for i in CON.notes:
			var a: float = UP + i * TAU / CON.notes + b * 0.37
			g.add_shot(_note(g, p, p.x + cos(a) * 10.0, p.y - 6.0 + sin(a) * 10.0, a, {"dmg": CON.note, "src": "burst", "child": true, "col": (b + i) % 4,
				"sc": 1.15, "turn": NOTE.turn * 0.9, "range": 520.0, "life": 2.8}))
		_confetti(g, p, 10 if down else 5)
		g.shake = max(g.shake, 0.1 if down else 0.05)
		if down: _sfx(g, "ready", 0.8)
		else: _sfx(g, "tick", 0.55)
	# 피날레: 화면 가운데에 하트가 터지고, 화면의 적 모두에게
	if not cn.done and cn.t >= cn.fin:
		cn.done = true
		var cx: float = C.W / 2.0
		var cy := 190.0
		# 같은 피날레를 두 크기로 겹친다: 작은 하트가 큰 하트 안에서 한 번 더 터져 보인다
		g.add_fx("lyrap-finale", cx, cy, p.fx)
		_vfx(g, p, "lyrap-finale", cx, cy, 2.0)
		g.shake = max(g.shake, 0.4)
		if p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash: g.flash = max(g.flash, 0.12)
		_sfx(g, "boom", 0.9)
		_sfx(g, "clear", 0.6)
		g.clear_ring(cx, cy, 420.0, 0.5)
		for e in g.foes:
			if not e.dead and e.y > -4.0: g.hurt(e, CON.fin_dmg, p.idx, "burst")
		for i in CON.shower:
			var a: float = i * TAU / CON.shower
			g.add_shot(_note(g, p, cx + cos(a) * 20.0, cy + sin(a) * 20.0, a, {"dmg": CON.shower_dmg, "src": "burst", "child": true, "col": i % 4,
				"turn": NOTE.turn, "range": 520.0, "life": 2.6}))
		_confetti(g, p, 28)
		if p.up.curtain > 0: _curtain(g, p)
	if cn.t >= cn.end: k.con = {}

## 커튼콜: 양옆에서 음표 줄기가 들어온다 (줄마다 조금씩 늦게, 보스 바닥 패턴처럼 굽이친다)
func _curtain(g, p) -> void:
	for i in CURTAIN.rows:
		var y: float = 70.0 + i * (C.H - 140.0) / (CURTAIN.rows - 1)
		for side in [0, 1]:
			var x: float = -6.0 if side == 0 else C.W + 6.0
			g.add_shot(_note(g, p, x, y, 0.0 if side == 0 else PI, {"dmg": CURTAIN.dmg, "src": "burst", "child": true, "col": 0 if side == 0 else 2,
				"sp": CURTAIN.sp, "turn": 1.6, "range": 200.0, "pen": 1, "life": 2.4, "wph": i * 0.7}))

func _confetti(g, p, n: int) -> void:
	var k: Dictionary = p.kit
	if k.confetti.size() > 140: return
	var cols := [PINK, AQUA, LILAC, GOLD, Color.WHITE]
	for i in n:
		var x: float = g.vrng.randf_range(10.0, C.W - 10.0)
		k.confetti.append({"x": x, "y": g.vrng.randf_range(-20.0, 20.0), "vx": g.vrng.randf_range(-30.0, 30.0), "vy": g.vrng.randf_range(10.0, 50.0),
			"t": 0.0, "ph": g.vrng.randf() * TAU, "col": cols[g.vrng.randi() % cols.size()], "heart": g.vrng.randf() < 0.3})

# ══ 대시: 거품을 타고 도약
func on_dash(g, p) -> void:
	# 정박 착지: 내려앉는 때가 고리가 울릴 때인가. 자기 기체에서 정하고 상대에게 알린다
	p.kit.on_beat = p.up.lyra_beat > 0 and p.local and absf(p.kit.ring_cd - p.dash_time) < BEAT.win
	if p.kit.on_beat: g.kit_tell(p, ["beat"])
	_vfx(g, p, "lyrap-splash", p.dash_from.x, p.dash_from.y + 6.0, 0.5)
	if p.up.pearl > 0:
		var k: Dictionary = p.kit
		for i in PEARL.n:
			var q: Vector2 = p.dash_from.lerp(p.dash_to, (i + 0.5) / PEARL.n)
			var s: Dictionary = g.add_shot({"x": q.x, "y": q.y, "ang": UP, "sp": 0.0, "dmg": PEARL.dmg, "r": 4.0, "range": 360.0, "hold": PEARL.hold + i * PEARL.step,
				"seed": i, "owner": p.idx, "src": "dash", "draw": k.draw_pearl, "on_hit": k.pearl_hit})
			k.pearls.append(s)

func on_kit(_g, p, d: Array) -> void:
	if d[0] == "beat": p.kit.on_beat = true

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.lyra_stand > 0: k.stand = {"x": p.dash_to.x, "y": p.dash_to.y - 6.0, "t": STAND.t}
	if k.on_beat:
		k.on_beat = false
		_ring(g, p, p.dash_to.x, p.dash_to.y - 6.0, BEAT.k[p.up.lyra_beat - 1], GOLD)
		_vfx(g, p, "lyrap-heart-pop", p.dash_to.x, p.dash_to.y - 10.0, 1.6)
		_sfx(g, "ready", 0.6)
	var big: float = STAGE.r_k if p.up.stage > 0 else 1.0
	var r: float = LAND.r * big
	var at: Vector2 = p.dash_to
	_vfx(g, p, "lyrap-splash", at.x, at.y + 4.0, 0.85 * big)
	g.shake = max(g.shake, 0.08)
	for e in g.foes:
		if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < r + e.r: g.hurt(e, LAND.dmg, p.idx, "dash")
	if p.up.stage > 0:
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)
	if p.up.stage >= 2: k.stage_t = STAGE.t

# ══ 그리기
## 물결치는 빛 고리 (D.ring 과 같은 심지 + 번짐, 둘레가 lobes 번 출렁인다)
func _wring(c: CanvasItem, pos: Vector2, r: float, amp: float, lobes: int, ph: float, col: Color, k: float, w := 1.5) -> void:
	if k <= 0.01 or r < 1.0: return
	var n: int = clampi(int(r * 0.8), 24, 96)
	var pts := PackedVector2Array()
	for i in n + 1:
		var a: float = i * TAU / n
		pts.append(pos + Vector2.from_angle(a) * (r + amp * sin(a * lobes + ph)))
	c.draw_polyline(pts, D.tc(Color(col, 0.8 * k)), w + 1.0, true)
	c.draw_polyline(pts, D.tc(Color(col.lerp(Color.WHITE, 0.7), k)), max(0.8, w - 0.5), true)
	var gp := PackedVector2Array()
	for q in pts: gp.append(q + D.off)
	var g1 := Color(col.r * 0.3 * k, col.g * 0.3 * k, col.b * 0.3 * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(gp, g1, w + 6.0, true))

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	# 음파 고리: 청록·분홍 두 겹이 엇갈려 출렁이고, 둘레에 작은 음표가 타고 돈다
	for rg in k.rings:
		if rg.get("con", false) or not rg.has("r"): continue
		var u: float = clamp(rg.t / rg.grow, 0.0, 1.0)
		var fade: float = (1.0 - u * 0.75) * clamp((rg.grow + 0.25 - rg.t) / 0.25, 0.0, 1.0)
		var cp := Vector2(rg.x, rg.y)
		if rg.get("small", false):
			_wring(c, cp, rg.r, 1.0, 6, g.time * 8.0, PINK, fade, 1.2)
			continue
		_wring(c, cp, rg.r, 2.0, 7, rg.t * 9.0, rg.col, 0.9 * fade, 1.6)
		_wring(c, cp, rg.r * 0.86, 1.6, 5, -rg.t * 11.0, PINK, 0.6 * fade, 1.1)
		if u < 0.95:
			var nf: Array = ["lyrap-note", "lyrap-note-aqua", "lyrap-note-lilac"]
			for i in 5:
				var a: float = i * TAU / 5.0 + rg.t * 2.0 + rg.x * 0.1
				var sh: Dictionary = fxs[nf[i % 3]]
				D.fx_frame(c, sh, D.loop_frame(g, sh, i * 3), rg.x + cos(a) * rg.r, rg.y + sin(a) * rg.r, 0.8, Color(1, 1, 1, fade))
	# 노래하는 입가의 작은 음파 (고리가 나가는 순간)
	if k.ring_fl > 0.0:
		var q: float = 1.0 - k.ring_fl / 0.18
		D.ring(c, Vector2(p.x, p.y - 14.0 - p.hop), 4.0 + 8.0 * q, AQUA, 0.8 * (1.0 - q), -2.6, -0.5, 1.2)
	# 매료: 쌓이는 동안 머리 위 작은 하트 점, 걸리면 두근거리는 하트
	var hs: Dictionary = fxs["lyrap-heart"]
	for eid in k.charm:
		var m: Dictionary = k.charm[eid]
		var e = m.e
		if e.dead: continue
		if m.on > 0.0:
			var bob: float = sin(g.time * 6.0) * 1.5
			D.fx_frame(c, hs, D.loop_frame(g, hs), e.x, e.y - e.r - 10.0 + bob, 0.7, Color(1, 1, 1, clamp(m.on / 0.3, 0.0, 1.0)))
		else:
			for i in m.n:
				var x: float = e.x + (i - (CHARM.need - 1) / 2.0) * 4.0
				D.dot(c, Rect2(roundf(x) - 1, roundf(e.y - e.r - 6.0) - 1, 2, 2), PINK, 0.5)
	# 거품 감옥: 적을 감싼 거품이 점점 부풀다 터진다
	var bs: Dictionary = fxs["lyrap-bubble"]
	for b in k.bubs:
		var e2 = b.e
		if e2.dead: continue
		var gu: float = 1.0 - b.t / PRISON.t
		D.fx_frame(c, bs, D.loop_frame(g, bs, e2.id), e2.x, e2.y, (e2.r + 7.0) / 17.0 * (0.85 + 0.2 * gu), Color(1, 1, 1, 0.9))
	# 서라운드 앰프: 벽의 거품 스피커, 울릴 때 고리가 퍼진다
	if p.up.amp > 0:
		for a in _amp_pos(g, p):
			var ap := Vector2(a.x, a.y)
			D.fx_frame(c, bs, D.loop_frame(g, bs, int(a.x)), a.x, a.y, 0.62)
			D.ring(c, ap, 4.0, AQUA, 0.7, 0.0, TAU, 1.0)
			D.ring(c, ap, 7.0, PINK, 0.45, 0.0, TAU, 1.0)
			if a.pulse > 0.0:
				var q2: float = 1.0 - a.pulse / 0.3
				D.ring(c, ap, 10.0 + 18.0 * q2, AQUA, 0.8 * (1.0 - q2), (-1.2 if a.x < C.W / 2.0 else PI - 1.2), (1.2 if a.x < C.W / 2.0 else PI + 1.2), 1.4)
	# 마이크 스탠드: 세워 둔 마이크와 발밑 고리. 사라질 때가 되면 옅어진다
	if not k.stand.is_empty():
		var ss: Dictionary = fxs["lyrap-mic"]
		var sf: float = clampf(k.stand.t / 0.8, 0.0, 1.0)
		c.draw_line(Vector2(k.stand.x, k.stand.y + 4.0), Vector2(k.stand.x, k.stand.y + 16.0), D.tc(Color(LILAC, 0.8 * sf)), 1.0)
		D.ring(c, Vector2(k.stand.x, k.stand.y + 17.0), 6.0, AQUA, 0.6 * sf, 0.0, TAU, 1.0)
		D.fx_frame(c, ss, D.loop_frame(g, ss), k.stand.x, k.stand.y, 1.2, Color(1, 1, 1, sf))
	# 정박 착지: 뛰어오를 때가 되면 몸 둘레로 고리가 조여든다. 몸에 닿는 순간 뛰면 정박에 내려앉는다
	if p.up.lyra_beat > 0 and p.local and p.dash_t <= 0.0:
		var bt: float = k.ring_cd - C.DASH_KIND.leap
		if bt > -BEAT.win and bt < BEAT.cue: D.ring(c, Vector2(p.x, p.y), 16.0 + 40.0 * maxf(bt, 0.0), GOLD if absf(bt) < BEAT.win else LILAC, 0.7, 0.0, TAU, 1.2)
	# 백코러스 마이크
	if k.chorus_t > 0.0:
		var ms: Dictionary = fxs["lyrap-mic"]
		for i in p.up.chorus:
			var mp: Vector2 = _mic_pos(g, p, i)
			D.fx_frame(c, ms, D.loop_frame(g, ms, i * 5), mp.x, mp.y, 1.0, Color(1, 1, 1, clamp(k.chorus_t / 0.5, 0.0, 1.0)))
	# 물방울 무대 2단계: 발밑에 반짝이는 무대
	if k.stage_t > 0.0:
		var sa: float = clamp(k.stage_t / 0.3, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y + 10.0), 12.0 + sin(g.time * 12.0), AQUA, 0.5 * sa, 0.0, TAU, 1.0)
	# 도약: 도착 자리 표시와 몸을 감싼 거품, 뒤로 흩어지는 작은 거품
	if p.dash_t > 0.0 and p.dash_kind == "leap":
		var dk: float = g.dash_k(p)
		var lr: float = LAND.r * (STAGE.r_k if p.up.stage > 0 else 1.0)
		_wring(c, Vector2(p.dash_to.x, p.dash_to.y + 4.0), lr * (1.0 - 0.4 * dk), 1.0, 6, g.time * 10.0, AQUA, 0.3 + 0.5 * dk, 1.0)
		D.fx_frame(c, bs, D.loop_frame(g, bs), p.x, p.y - p.hop - 2.0, 1.15, Color(1, 1, 1, 0.95))
		for i in 4:
			var tq: float = dk - i * 0.12
			if tq <= 0.0: continue
			var bp: Vector2 = g.dash_at(p, tq)
			D.ring(c, bp + Vector2(sin(i * 2.3) * 6.0, -sin(tq * PI) * C.LEAP_H * 0.6), 1.5 + i * 0.4, [AQUA, PINK, LILAC, AQUA][i], 0.7 * (1.0 - i * 0.2), 0.0, TAU, 0.8)
	# 콘서트: 꽃가루 (적 위에 그린다)
	for q3 in k.confetti:
		var fa: float = clamp((3.5 - q3.t) / 0.6, 0.0, 1.0)
		if q3.heart:
			D.dot(c, Rect2(roundf(q3.x) - 1, roundf(q3.y), 1, 1), q3.col, 0.3 * fa)
			D.dot(c, Rect2(roundf(q3.x) + 1, roundf(q3.y), 1, 1), q3.col, 0.3 * fa)
			c.draw_rect(Rect2(roundf(q3.x) - 1, roundf(q3.y) + 1, 3, 1), D.tc(Color(q3.col, fa)))
			c.draw_rect(Rect2(roundf(q3.x), roundf(q3.y) + 2, 1, 1), D.tc(Color(q3.col, fa)))
		else:
			var w: float = absf(sin(q3.t * 9.0 + q3.ph)) * 2.0 + 0.5
			c.draw_rect(Rect2(q3.x - w / 2.0, q3.y - 1.0, w, 2.0), D.tc(Color(q3.col, fa)))

## 적 아래에 그린다: 콘서트장 (어둠, 스포트라이트, 레이저, 응원봉, 박자 고리)
func draw_back(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var cn: Dictionary = k.con
	if cn.is_empty(): return
	var t: float = cn.t
	var a: float = clamp(t / 0.35, 0.0, 1.0) * clamp((cn.end - t) / 0.6, 0.0, 1.0)
	var W: float = C.W
	var H: float = C.H
	var beat_ph: float = fmod(max(0.0, t - CON.open), CON.beat) / CON.beat if t >= CON.open and t < cn.fin else 1.0
	var thump: float = (1.0 - beat_ph) if t >= CON.open and t < cn.fin else 0.0
	# 무대 어둠
	c.draw_rect(Rect2(0, 0, W, H), D.tc(Color(0.03, 0.0, 0.08, 0.5 * a)))
	# 스포트라이트: 위에서 네 줄기가 처음엔 리라에게 모였다가, 박자에 맞춰 흔들린다
	var cols := [PINK, AQUA, LILAC, GOLD]
	for i in 4:
		var top := Vector2(30.0 + i * 70.0, -12.0)
		var aim: Vector2 = Vector2(p.x, p.y)
		if t > CON.open: aim = Vector2(W * (0.2 + 0.6 * (0.5 + 0.5 * sin(t * 1.7 + i * 1.6))), H * (0.55 + 0.3 * sin(t * 1.1 + i)))
		var conv: float = clamp((t - CON.open) / 0.5, 0.0, 1.0)
		var tgt: Vector2 = Vector2(p.x, p.y).lerp(aim, conv) if t > CON.open else Vector2(p.x, p.y)
		var dir: Vector2 = (tgt - top).normalized()
		var L: float = (tgt - top).length() + 40.0
		var wid: float = 26.0 + 6.0 * thump
		var col: Color = cols[i]
		D.cone(g, top, top + dir * (L + 90.0), 9.0, wid * 2.6, col, (1.15 + 0.3 * thump) * a)
		D.light(g, tgt, 34.0 + 6.0 * thump, col, 0.28 * a)
	# 레이저: 마디 첫 박마다 아래 모서리에서 엇갈려 번쩍
	if t >= CON.open and t < cn.fin and cn.beat % 4 == 1 and thump > 0.3:
		var lk: float = (thump - 0.3) / 0.7 * a
		D.streak(c, Vector2(0, H), Vector2(W * 0.75, 0), PINK, lk, 1.2)
		D.streak(c, Vector2(W, H), Vector2(W * 0.25, 0), AQUA, lk, 1.2)
		D.streak(c, Vector2(0, H * 0.7), Vector2(W, H * 0.15), LILAC, lk * 0.7, 1.0)
	# 리라 발밑 무대 빛
	D.light(g, Vector2(p.x, p.y + 6.0), 40.0 + 6.0 * thump, Color(1.0, 0.8, 0.95), 0.45 * a)
	D.ring(c, Vector2(p.x, p.y + 12.0), 18.0 + 4.0 * thump, PINK, 0.35 * a, 0.0, TAU, 1.0)
	# 콘서트 박자 고리 (화면을 덮는 음파): 굵고 크게
	for rg in k.rings:
		if not rg.get("con", false) or not rg.has("r"): continue
		var u: float = clamp(rg.t / rg.grow, 0.0, 1.0)
		var f: float = (1.0 - u) * a
		_wring(c, Vector2(rg.x, rg.y), rg.r, 3.0, 9, rg.t * 8.0, rg.col, 0.85 * f, 2.2)
		_wring(c, Vector2(rg.x, rg.y), rg.r * 0.9, 2.0, 6, -rg.t * 10.0, Color.WHITE, 0.35 * f, 1.0)
	# 응원봉: 맨 아래 관객석에서 박자에 맞춰 흔들린다
	for row in 2:
		var by: float = H - 4.0 - row * 9.0
		for i in 15:
			var x: float = 8.0 + i * 18.0 + row * 9.0
			var sw: float = sin(t * TAU / (CON.beat * 2.0) + i * 0.4 + row) * 0.5
			var col2: Color = cols[(i + row * 2) % 4]
			var tip2: Vector2 = Vector2(x + sin(sw) * 9.0, by - cos(sw) * 9.0)
			c.draw_circle(Vector2(x, by + 3.0), 3.0, D.tc(Color(0.02, 0.0, 0.05, 0.8 * a)))
			D.streak(c, Vector2(x, by), tip2, col2, (0.55 + 0.45 * thump) * a, 1.6)
			if row == 0: D.light(g, tip2, 9.0 + 3.0 * thump, col2, 0.4 * a)
