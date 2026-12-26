# 지크린데 — 용살자. 용에게 마을을 잃고 크림힐트와 둘이 살아남아, 용을 베며 이름을 얻은 영웅. 냉미녀의 얼굴을 한 호색한.
# 키트: 보리수 잎 검기(잎 모양 검기가 적을 쫓는다) /
#       발뭉 3연속 베기(가까운 적 쪽으로 세 번 벤다. 칼끝에서 나간 검풍은 멀수록 약하다. 세 번째는 앞의 탄을 지운다) /
#       용혈(가까이서 벨수록 용의 비늘이 돋는다. 다 차면 탄 하나를 대신 맞는다) /
#       대시 은신 망토(모습을 감추고 스쳐 지나가며 벤다. 베인 자리는 잠시 뒤 벌어져 터진다) /
#       버스트 '용 가르기'(적장을 가로지르는 칼금을 잇달아 긋고, 하늘에서 내리그어 가른다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 그림은 assets/characters/sieglinde-*.png, 이펙트는 fx/dsrl/sieglinde-*.js.
# 양쪽 화면에서 똑같이 돈다: 모습은 각자 그리고 피해·상태는 g.hurt·g.vuln 이 호스트에서만 준다. 용혈로 막은 것만 kit_tell 로 알린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const PALE := Color("8affd2")      # 검기의 옅은 녹색
const LEAF := Color("2cc48c")
const BLOOD := Color("ff4a50")     # 용혈
const GOLD := Color("ffd070")      # 금반지

var id := "sieglinde"
var name := "지크린데"
var title := "용살자"
var asset := "sieglinde"     # assets/characters/sieglinde-sheet.png, 초상화 sieglinde-portrait(-smile·-resolute·-shy)
var color := Color("6ee0b4")
var unlock := true
var burst_name := "용 가르기"
# 대사는 base·smile·resolute·shy 로 쓴다. 공용 자리에서 쓰는 다른 이름만 이어 준다
var face_alias := {"laugh": "smile", "grin": "smile", "smirk": "smile", "serious": "base", "sad": "base", "angry": "resolute", "damaged": "resolute", "shock": "resolute",
	"flustered": "shy", "surprised": "shy"}
var dash := {"kind": "charge", "time": 0.18}

# ── 기본 공격: 보리수 잎 검기. gap 초마다 양옆에서 번갈아 하나 (임시값)
const LF := {"gap": 0.2, "dmg": 11.9, "sp": 380.0, "turn": 6.5, "range": 380.0, "life": 1.8, "kick": 0.55}
# ── 보조: 3연속 베기. gap 초마다 세 번(칼과 칼 사이 step). r 안의 적(부채꼴 반각 half)은 dmg 그대로,
#    칼끝에서 나간 검풍(폭 ww)은 d0 까지 near, d1 에서 far 배. 세 번째는 앞쪽 clr 안의 탄을 지운다 (임시값)
const SL := {"gap": 2.0, "step": 0.2, "dmg": [12.0, 12.0, 19.0], "r": 84.0, "half": 1.2, "clr": 60.0, "seek": 150.0, "t": 0.3}
const WV := {"sp": 420.0, "life": 0.86, "r": 15.0, "d0": 110.0, "d1": 260.0, "near": 0.8, "far": 0.3}
# ── 고유 용혈: 칼에 맞힌 베기 하나에 1, 가까운 검풍은 wave. need 면 비늘이 다 돋는다. 막은 뒤 inv 초 무적, r 안의 탄을 지운다 (임시값)
const BL := {"need": 15.0, "wave": 0.5, "inv": 0.7, "r": 34.0}
# ── 대시 은신 망토: 스친 적(폭 w)의 베인 자리가 wait 초 뒤 터진다 (임시값)
const CL := {"w": 15.0, "wait": 0.45, "dmg": 34.0}
# ── 버스트 용 가르기 (임시값). wind 초 뒤 gap 초마다 칼금 n 줄(폭 w), 마지막에 내리그어 가른다(가운데 폭 fw 는 final, 나머지 화면은 rest)
const DR := {"wind": 0.42, "n": 5, "gap": 0.15, "w": 20.0, "dmg": 34.0, "pause": 0.32, "final": 235.0, "fw": 30.0, "rest": 90.0, "tail": 0.8}
const ANG := [0.5, -0.62, 0.12, -0.28, 0.8, -0.9, 0.3, -0.1]    # 칼금의 기울기 차례

# ── 고유 강화 수치 (임시값)
const STORM := {"n": 3, "k": 0.38, "spread": 0.32}             # 잎보라
const BIG := {"gap": 0.62, "dmg": 42.0, "pen": 3}             # 보리수 큰 잎
const WEAK := {"need": 9, "k": 0.5, "t": 3.0, "vuln": 0.08}   # 등의 잎자리
const FOUR := {"n": 5, "k": 0.82}                             # 오연참
const WIDE := {"r": 1.22, "k": 2.35, "clr": 76.0}             # 대검세
const WIND := {"k": 1.5, "n": 3}                              # 검풍
const BATH := {"need": 0.75, "dmg": 55.0, "r": 62.0}          # 용혈 목욕
const RING := {"k": 0.14, "gauge": 12.0}                      # 니벨룽의 금반지
const FAF := {"n": 3, "k": 0.75}                              # 파프니르 사냥법
const HEART := {"t": 3.0, "dps": 42.0, "w": 22.0}             # 심장까지
const TARN := {"inv": 0.35, "cd": 0.82}                       # 타른카페
const ROSE := {"wait": 0.5, "dmg": 34.0, "r": 40.0}           # 무쇠 장미
const BALMUNG := {"L": 320.0, "w": 13.0, "dmg": 38.0}         # 진화 발뭉

var stats := {"speed": 158.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"용은 다 벴어. 이제 저녁 약속을 잡을 차례네.\"", "lose": "\"……괜찮아. 등만 안 보였으면 진 것도 아니야.\""}
var info := {
	"world": "용의 둥지 · 린덴하임",
	"intro": "용살자라 불리는 모험가. 어릴 때 난폭한 떠돌이 용들에게 고향 마을을 잃고, 함께 살아남은 소꿉친구 크림힐트와 단련하며 용을 베어 왔다. 평소에는 말수 적고 진지하지만, 마음에 드는 여자 앞에서는 꼭 한마디를 건다. 모은 재보는 산더미인데 정해 둔 거처는 없다. 돌아갈 곳은 크림힐트 하나다.",
	"trait": "가까이서 벨수록 용의 비늘이 돋는다. 비늘이 다 돋으면 탄 하나를 대신 맞아 주니, 한 번 더 파고들 수 있다.",
	"skills": [
		["기본 공격", "보리수 잎 검기. 은빛 잎 모양 검기가 양옆에서 번갈아 날아가 적을 쫓는다."],
		["보조", "발뭉 3연속 베기. 2초마다 가까운 적 쪽으로 세 번 벤다. 칼끝에서 검풍이 날아가며, 가까울수록 세다. 세 번째 베기는 앞의 탄을 지운다."],
		["고유", "용혈. 가까이서 벨수록 붉은 비늘이 돋는다. 비늘이 다 돋으면 탄 하나를 대신 맞고 둘레의 탄을 지운다."],
		["버스트", "용 가르기. 가장 강한 적을 가로지르는 칼금을 잇달아 긋고, 하늘에서 내리그어 화면을 가른다. 화면의 탄이 모두 지워진다."],
		["대시", "은신 망토. 모습을 감추고 스쳐 지나가며 벤다. 베인 자리는 잠시 뒤 벌어져 터진다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "leafstorm", "branch": "기본 · 변형", "name": "보리수 잎보라", "max": 1, "cat": "atk", "excl": ["bigleaf"],
			"desc": func(_lv): return "잎 검기가 %d장씩 부채꼴로 나간다(한 장 피해 %d%%)." % [STORM.n, roundi(STORM.k * 100.0)]},
		{"id": "bigleaf", "branch": "기본 · 변형", "name": "보리수 큰 잎", "max": 1, "cat": "atk", "excl": ["leafstorm"],
			"desc": func(_lv): return "%.2f초마다 큰 잎 검기 하나(피해 %d, 적 %d명 꿰뚫음)." % [BIG.gap, BIG.dmg, BIG.pen + 1]},
		{"id": "leafmark", "branch": "기본", "name": "등의 잎자리", "max": 2, "cat": "atk",
			"desc": func(lv): return "잎 검기가 %d번 맞으면 적의 약점이 드러난다. 다음 베기가 약점을 갈라 피해 +%d%%." % [WEAK.need, roundi(WEAK.k * 100.0)] if lv == 1 \
				else "약점을 가르면 %d초 동안 그 적이 받는 피해 +%d%%." % [WEAK.t, roundi(WEAK.vuln * 100.0)]},
		{"id": "fiveslash", "branch": "베기 · 변형", "name": "오연참", "max": 1, "cat": "atk", "excl": ["greatslash"],
			"desc": func(_lv): return "다섯 번 잇달아 벤다(한 번 피해 %d%%). 탄은 마지막 베기가 지운다." % roundi(FOUR.k * 100.0)},
		{"id": "greatslash", "branch": "베기 · 변형", "name": "대검세", "max": 1, "cat": "atk", "excl": ["fiveslash"],
			"desc": func(_lv): return "세 번 대신 한 번 크게 벤다(피해 %d%%, 닿는 거리 +%d%%). 벨 때마다 앞의 탄을 지운다." % [roundi(WIDE.k * 100.0), roundi((WIDE.r - 1.0) * 100.0)]},
		{"id": "bladewind", "branch": "베기", "name": "칼바람", "max": 2, "cat": "atk",
			"desc": func(lv): return "검풍의 피해 +%d%%." % roundi((WIND.k - 1.0) * 100.0) if lv == 1 else "검풍이 끝까지 약해지지 않고, 닿은 탄을 하나에 %d발까지 지운다." % WIND.n},
		{"id": "bloodbath", "branch": "고유", "name": "용혈 목욕", "max": 2, "cat": "atk",
			"desc": func(lv): return "비늘이 %d%% 빨리 돋는다." % roundi((1.0 / BATH.need - 1.0) * 100.0) if lv == 1 else "비늘이 탄을 막을 때 핏빛 파문이 터진다(반지름 %d, 피해 %d). 그 안의 탄도 지운다." % [BATH.r, BATH.dmg]},
		{"id": "goldring", "branch": "고유", "name": "니벨룽의 금반지", "max": 2, "cat": "atk",
			"desc": func(lv): return "비늘이 다 돋아 있는 동안 잎 검기 피해 +%d%%." % roundi(RING.k * 100.0) if lv == 1 else "비늘이 탄을 막으면 버스트 게이지가 %d 찬다." % RING.gauge},
		{"id": "dragonhunt", "branch": "버스트 · 변형", "name": "파프니르 사냥법", "max": 1, "cat": "atk", "excl": ["dragonheart"],
			"desc": func(_lv): return "칼금을 %d줄 더 긋는다(더한 줄의 피해 %d%%)." % [FAF.n, roundi(FAF.k * 100.0)]},
		{"id": "dragonheart", "branch": "버스트 · 변형", "name": "용의 심장", "max": 1, "cat": "atk", "excl": ["dragonhunt"],
			"desc": func(_lv): return "가른 자리가 %d초 동안 벌어져 있다. 닿은 적에게 초당 %d, 닿은 탄은 지운다." % [HEART.t, HEART.dps]},
		{"id": "tarnkappe", "branch": "대시", "name": "타른카페", "max": 2, "cat": "atk",
			"desc": func(lv): return "대시가 끝난 뒤에도 %.2f초 더 모습을 감춘다(무적)." % TARN.inv if lv == 1 else "대시 대기 시간 -%d%%." % roundi((1.0 - TARN.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= TARN.cd},
		{"id": "ironrose", "branch": "대시 · 변형", "name": "무쇠 장미", "max": 1, "cat": "atk",
			"desc": func(_lv): return "대시를 시작한 자리에 무쇠 장미가 남아 %.1f초 뒤 핀다(반지름 %d, 피해 %d). 둘레의 탄도 지운다." % [ROSE.wait, ROSE.r, ROSE.dmg]},
		# 진화: 등의 잎자리 + 칼바람을 모두 최대로 모으면 나온다
		{"id": "evo_sieglinde", "branch": "진화", "name": "명검 발뭉", "max": 1, "cat": "atk", "evo": ["leafmark", "bladewind"],
			"desc": func(_lv): return "마지막 베기 때 발뭉이 빛을 뿜어 앞으로 %d까지 한 줄로 가른다(피해 %d). 그 줄의 탄도 지운다." % [BALMUNG.L, BALMUNG.dmg]},
	]

func init(g, p) -> void:
	p.kit = {"cd": 0.2, "n": 0, "sl_cd": 0.6, "combo": 0, "combo_t": 0.0, "arcs": [], "side": 1.0, "blood": 0.0, "full_t": 0.0, "mark": {}, "weak": {}, "marks": [], "dash_hit": {},
		"hide": 0.0, "roses": [], "dr": {}, "lines": [], "gash": [], "aim": UP}
	var k: Dictionary = p.kit
	var A: Dictionary = g.A.fx
	k.draw_leaf = func(c, s):
		var sc: float = s.get("sc", 1.0)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), LEAF, 0.5, 2.0 * sc)
		D.fx_rot(c, A["sieglinde-leaf"], D.loop_frame(g, A["sieglinde-leaf"], s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), 0.8 * sc)
	k.draw_wave = func(c, s):
		var a: float = clampf((s.life - s.t) / 0.25, 0.0, 1.0)
		D.fx_rot(c, A["sieglinde-wave"], D.loop_frame(g, A["sieglinde-wave"], s.seed), s.ang, s.x, s.y, Color(1, 1, 1, a), s.sc * (0.9 + s.t * 0.4))
	k.leaf_hit = func(s, e): _leaf_hit(g, p, s, e)
	k.wave_hit = func(s, e): _wave_hit(g, p, s, e)

# ══ 도구
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

func _live(g, e) -> bool:
	return not e.dead and e.y > -4.0 and e.y < C.H and not (e.boss and (g.boss_invuln(e) or g.foe_away(e)))

func _strong(g):
	var best = null
	for e in g.foes:
		if not _live(g, e): continue
		if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
	return best

## 양쪽 화면이 각자 띄우는 이펙트 (캐릭터 코드는 양쪽에서 돌므로 알릴 필요가 없다)
func _fx(g, n: String, x: float, y: float, sc := 1.0, o := {}) -> void:
	var oo := {"sc": sc, "a": 1.0}
	oo.merge(o, true)
	g._efx_local(n, x, y, oo)

func _full(p) -> bool:
	return p.kit.blood >= 1.0

# ══ 기본 공격: 보리수 잎 검기
func _leaf(g, p, ang: float, o := {}) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	k.side = -k.side
	var ring: bool = p.up.goldring > 0 and _full(p)
	var s := {"x": p.x + k.side * 9.0, "y": p.y - 14.0, "ang": ang, "sp": LF.sp, "dmg": LF.dmg, "r": 5.0, "turn": LF.turn, "range": LF.range, "life": LF.life,
		"trail_len": 3, "seed": k.n % 4, "owner": p.idx, "src": "main", "draw": k.draw_leaf, "on_hit": k.leaf_hit}
	s.merge(o, true)
	if ring:
		s.dmg *= 1.0 + RING.k
		s.mod = Color(1.25, 1.1, 0.75)
	g.add_shot(s)

func _fire(g, p) -> void:
	var kick: float = LF.kick * (1.0 - 0.7 * p.focus)
	var sd: float = -p.kit.side
	if p.up.bigleaf > 0:
		_leaf(g, p, UP + sd * kick * 0.6, {"dmg": BIG.dmg, "r": 8.0, "sc": 1.7, "pen": BIG.pen, "sp": LF.sp * 0.92, "n": 3})
	elif p.up.leafstorm > 0:
		for i in STORM.n:
			_leaf(g, p, UP + (i - (STORM.n - 1) / 2.0) * STORM.spread * (1.0 - 0.5 * p.focus), {"dmg": LF.dmg * STORM.k, "sc": 0.8, "n": 0.5, "x": p.x + (i - 1) * 7.0})
	else: _leaf(g, p, UP + sd * kick)
	_sfx(g, "tick", 0.14, 0.3)

func _leaf_hit(g, p, s: Dictionary, e) -> void:
	g.add_fx("hit", s.x, s.y)
	if p.up.leafmark <= 0 or (e.boss and g.boss_invuln(e)): return
	var k: Dictionary = p.kit
	if k.weak.has(e.id): return
	k.mark[e.id] = k.mark.get(e.id, 0.0) + s.get("n", 1)
	if k.mark[e.id] >= WEAK.need:
		k.mark.erase(e.id)
		k.weak[e.id] = 0.0

# ══ 보조: 발뭉 베기
func _count(p) -> int:
	return FOUR.n if p.up.fiveslash > 0 else (1 if p.up.greatslash > 0 else 3)

func _reach(p) -> float:
	return SL.r * (WIDE.r if p.up.greatslash > 0 else 1.0)

## 약점(등의 잎자리)이 드러난 적이면 갈라서 배수를 돌려준다
func _crack(g, p, e) -> float:
	var k: Dictionary = p.kit
	if not k.weak.has(e.id): return 1.0
	k.weak.erase(e.id)
	_fx(g, "sieglinde-scar", e.x, e.y, 0.8, {"sp": 2.2})
	if p.up.leafmark >= 2: g.vuln(e, WEAK.t, WEAK.vuln)
	return 1.0 + WEAK.k

func _charge(p, v: float) -> void:
	var k: Dictionary = p.kit
	if k.blood >= 1.0: return
	k.blood = minf(1.0, k.blood + v / (BL.need * (BATH.need if p.up.bloodbath > 0 else 1.0)))
	if k.blood >= 1.0: k.full_t = 0.0

func _slash(g, p, i: int) -> void:
	var k: Dictionary = p.kit
	var n: int = _count(p)
	var last: bool = i == n - 1
	var wide: bool = p.up.greatslash > 0
	var tgt = g.nearest(p.x, p.y, SL.seek + 30.0)
	k.aim = atan2(tgt.y - p.y, tgt.x - p.x) if tgt else UP
	var o := Vector2(p.x, p.y - 4.0)
	var R: float = _reach(p)
	var dmg: float = SL.dmg[2] * WIDE.k if wide else (SL.dmg[2 if last else 0] * (FOUR.k if n == FOUR.n else 1.0))
	k.arcs.append({"t": 0.0, "ang": k.aim, "flip": -1.0 if i % 2 else 1.0, "sc": R / 80.0 * (1.08 if last else 0.96)})
	_sfx(g, "dash", 0.08, 0.35 if not last else 0.5)
	var hit := {}
	for e in g.foes:
		if not _live(g, e): continue
		var v := Vector2(e.x, e.y) - o
		var d: float = v.length()
		if d > R + e.r or (d > e.r + 14.0 and absf(angle_difference(k.aim, v.angle())) > SL.half): continue
		hit[e.id] = true
		g.hurt(e, dmg * _crack(g, p, e), p.idx, "sub")
		g.add_fx("hit", e.x, e.y)
	if not hit.is_empty():
		_charge(p, 3.0 if wide else 1.0)
		g.shake = maxf(g.shake, 0.05 if not last else 0.1)
	# 칼끝에서 나가는 검풍: 칼에 맞은 적은 다시 베지 않는다
	var u := Vector2.from_angle(k.aim)
	g.add_shot({"x": p.x + u.x * 26.0, "y": p.y + u.y * 26.0, "x0": p.x, "y0": p.y, "ang": k.aim, "sp": WV.sp, "dmg": dmg, "base": dmg, "r": WV.r * (1.25 if wide else 1.0), "pen": 99, "skip": hit,
		"life": WV.life, "sc": 0.75 * (1.35 if wide else 1.0), "seed": i, "wave": true, "eat": WIND.n if p.up.bladewind >= 2 else 0, "owner": p.idx, "src": "sub", "draw": k.draw_wave, "on_hit": k.wave_hit})
	if last:
		var cr: float = WIDE.clr if wide else SL.clr
		for b in g.bul:
			if b.dead: continue
			var v := Vector2(b.x, b.y) - o
			if v.length() < cr + b.b.r and (v.length() < 16.0 or absf(angle_difference(k.aim, v.angle())) < SL.half): g.block_bullet(b)
		if p.up.get("evo_sieglinde", 0) > 0: _balmung(g, p, o, k.aim)

func _wave_hit(g, p, s: Dictionary, e) -> void:
	var d: float = Vector2(s.x - s.x0, s.y - s.y0).length()
	var f: float = lerpf(WV.near, WV.near if p.up.bladewind >= 2 else WV.far, clampf((d - WV.d0) / (WV.d1 - WV.d0), 0.0, 1.0))
	if p.up.bladewind > 0: f *= WIND.k
	s.dmg = s.base * f * _crack(g, p, e)
	if d < WV.d0 + 20.0 and not s.has("ch"):
		s.ch = true
		_charge(p, BL.wave * (3.0 if p.up.greatslash > 0 else 1.0))
	g.add_fx("hit", s.x, s.y)

## 한 줄로 가르기: o 에서 a 쪽으로 L 까지. 줄 위의 적을 치고 탄을 지운다
func _line(g, p, o: Vector2, a: float, L: float, w: float, dmg: float, src: String, back := 0.0) -> void:
	var u := Vector2.from_angle(a)
	var s0: Vector2 = o - u * back
	var s1: Vector2 = o + u * L
	for e in g.foes:
		if not _live(g, e): continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, s0, s1).distance_to(q) < w + e.r: g.hurt(e, dmg, p.idx, src)
	for b in g.bul:
		if b.dead: continue
		var q := Vector2(b.x, b.y)
		if Geometry2D.get_closest_point_to_segment(q, s0, s1).distance_to(q) < w + b.b.r: g.block_bullet(b)

func _balmung(g, p, o: Vector2, a: float) -> void:
	_line(g, p, o, a, BALMUNG.L, BALMUNG.w, BALMUNG.dmg, "sub")
	p.kit.lines.append({"x": o.x + cos(a) * BALMUNG.L * 0.5, "y": o.y + sin(a) * BALMUNG.L * 0.5, "a": a, "t": 0.0, "sx": BALMUNG.L / 296.0, "sy": 1.1, "from": o, "sword": true})
	_sfx(g, "cutin", 0.1, 0.35)
	g.shake = maxf(g.shake, 0.14)

func _update_slash(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for a in k.arcs: a.t += dt
	k.arcs = k.arcs.filter(func(a): return a.t < SL.t)
	for l in k.lines: l.t += dt
	k.lines = k.lines.filter(func(l): return l.t < 0.4)
	for eid in k.weak.keys():
		if not g._foe_by_id.has(eid) or g._foe_by_id[eid].dead: k.weak.erase(eid)
		else: k.weak[eid] += dt
	for s in g.shots:   # 칼바람 2단계: 검풍이 탄을 지운다
		if s.dead or not s.get("wave", false) or s.owner != p.idx or s.eat <= 0: continue
		for b in g.bul:
			if b.dead or Vector2(b.x - s.x, b.y - s.y).length() > s.r + b.b.r: continue
			g.block_bullet(b)
			s.eat -= 1
			if s.eat <= 0: break
	if k.combo > 0:
		k.combo_t -= dt
		if k.combo_t <= 0.0 and p.dash_t <= 0.0:
			_slash(g, p, _count(p) - k.combo)
			k.combo -= 1
			k.combo_t += SL.step * (0.7 if p.up.fiveslash > 0 else 1.0)
	if not p.firing: return
	k.sl_cd -= dt / maxf(p.mods.rate, 0.2)
	if k.sl_cd <= 0.0 and p.dash_t <= 0.0 and k.dr.is_empty():
		k.sl_cd = SL.gap
		k.combo = _count(p)
		k.combo_t = 0.0

# ══ 고유: 용혈
## 엔진의 피격 훅 (자기 기체에서만 불린다). 비늘이 다 돋았으면 탄 하나를 대신 맞는다. 몸·광선은 막지 못한다
func on_hit(g, p, src) -> bool:
	if src is String or src == null or not _full(p): return false
	_guard(g, p)
	g.kit_tell(p, ["scale"])
	return true

func on_kit(g, p, data) -> void:
	if data is Array and data.size() > 0 and data[0] == "scale": _guard(g, p)

func _guard(g, p) -> void:
	p.kit.blood = 0.0
	p.inv = maxf(p.inv, BL.inv)
	_fx(g, "sieglinde-guard", p.x, p.y, 1.0 if p.up.bloodbath < 2 else 1.45, {"over": true})
	_sfx(g, "clear", 0.05, 0.6)
	g.shake = maxf(g.shake, 0.15)
	var r: float = BATH.r if p.up.bloodbath >= 2 else BL.r
	for b in g.bul:
		if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < r + b.b.r: g.block_bullet(b)
	if p.up.bloodbath >= 2:
		for e in g.foes:
			if not e.dead and Vector2(e.x - p.x, e.y - p.y).length() < r + e.r: g.hurt(e, BATH.dmg, p.idx, "kit")
	if p.up.goldring >= 2 and g.auth: g.gain(p, RING.gauge)

# ══ 대시: 은신 망토
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_hit = {}
	_fx(g, "sieglinde-cloak", p.dash_from.x, p.dash_from.y, 1.0)
	_sfx(g, "dash", 0.05, 0.4)
	if p.up.ironrose > 0: k.roses.append({"x": p.dash_from.x, "y": p.dash_from.y, "t": 0.0, "done": false})

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	_fx(g, "sieglinde-cloak", p.x, p.y, 0.9)
	if p.up.tarnkappe > 0:
		k.hide = TARN.inv
		p.inv = maxf(p.inv, TARN.inv)

func _update_dash(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.hide = maxf(0.0, k.hide - dt)
	if p.dash_t > 0.0:
		p.trail.clear()     # 망토가 모습을 감춘다: 푸른 잔상을 남기지 않는다
		var b := Vector2(p.x, p.y)
		for e in g.foes:
			if k.dash_hit.has(e.id) or not _live(g, e): continue
			var q := Vector2(e.x, e.y)
			if Geometry2D.get_closest_point_to_segment(q, p.dash_from, b).distance_to(q) > CL.w + e.r: continue
			k.dash_hit[e.id] = true
			k.marks.append({"id": e.id, "t": 0.0, "done": false})
			g._efx_local("sieglinde-scar", 0.0, 0.0, {"follow": e.id, "sc": 1.0 if e.boss else 0.8, "a": 1.0})
	for m in k.marks:
		m.t += dt
		if m.t >= CL.wait and not m.done:
			m.done = true
			var e = g._foe_by_id.get(m.id)
			if e and not e.dead:
				g.hurt(e, CL.dmg * _crack(g, p, e), p.idx, "dash")
				_sfx(g, "pop", 0.06, 0.45)
	k.marks = k.marks.filter(func(m): return not m.done)
	for r in k.roses:
		r.t += dt
		if r.t >= ROSE.wait and not r.done:
			r.done = true
			_fx(g, "sieglinde-rose", r.x, r.y, 0.62)
			_sfx(g, "pop", 0.06, 0.6)
			for e in g.foes:
				if not e.dead and Vector2(e.x - r.x, e.y - r.y).length() < ROSE.r + e.r: g.hurt(e, ROSE.dmg, p.idx, "dash")
			for b in g.bul:
				if not b.dead and Vector2(b.x - r.x, b.y - r.y).length() < ROSE.r + b.b.r: g.block_bullet(b)
	k.roses = k.roses.filter(func(r): return not r.done)

# ══ 버스트: 용 가르기
func burst(g, p) -> void:
	var base: int = maxi(2, roundi(DR.n * p.mods.bdur))
	p.kit.dr = {"t": 0.0, "i": 0, "base": base, "n": base + (FAF.n if p.up.dragonhunt > 0 else 0), "x": p.x, "y": 130.0, "done": false}
	_fx(g, "sieglinde-cloak", p.x, p.y, 1.2)

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for h in k.gash:
		h.t += dt
		h.tick += dt
		for b in g.bul:
			if not b.dead and absf(b.x - h.x) < HEART.w * 0.6 + b.b.r: g.block_bullet(b)
		if h.tick >= 0.2:
			h.tick -= 0.2
			for e in g.foes:
				if _live(g, e) and absf(e.x - h.x) < HEART.w + e.r: g.hurt(e, HEART.dps * 0.2, p.idx, "burst")
	k.gash = k.gash.filter(func(h): return h.t < HEART.t)
	var d: Dictionary = k.dr
	if d.is_empty(): return
	d.t += dt
	var e = _strong(g)
	if e and not d.done:
		d.x = lerpf(d.x, e.x, 1.0 - pow(0.0001, dt)) if d.i > 0 else e.x
		d.y = clampf(e.y, 40.0, C.H - 80.0)
	while d.i < d.n and d.t >= DR.wind + d.i * DR.gap:
		var a: float = ANG[d.i % ANG.size()]
		_line(g, p, Vector2(d.x, d.y), a, 300.0, DR.w, DR.dmg * (1.0 if d.i < d.base else FAF.k), "burst", 300.0)
		k.lines.append({"x": d.x, "y": d.y, "a": a + (PI if d.i % 2 else 0.0), "t": 0.0, "sx": 1.2, "sy": 1.15})
		_sfx(g, "dash", 0.04, 0.7)
		g.shake = maxf(g.shake, 0.14)
		d.i += 1
	if not d.done and d.t >= _final_t(d):
		d.done = true
		for f in g.foes:
			if not _live(g, f): continue
			var in_: bool = absf(f.x - d.x) < DR.fw + f.r
			g.hurt(f, DR.final if in_ else DR.rest, p.idx, "burst")
		g.clear_all()
		_fx(g, "sieglinde-cleave", d.x, d.y + 14.0, 1.35, {"over": true})
		g.shake = maxf(g.shake, 0.45)
		g.flash = maxf(g.flash, 0.12)
		_sfx(g, "boom", 0.05, 0.9)
		if p.up.dragonheart > 0: k.gash.append({"x": d.x, "t": 0.0, "tick": 0.0})
	if d.done and d.t >= _final_t(d) + DR.tail: k.dr = {}

func _final_t(d: Dictionary) -> float:
	return DR.wind + d.n * DR.gap + DR.pause

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.full_t += dt
	k.cd -= dt
	if not p.firing: k.cd = maxf(k.cd, 0.0)
	elif k.cd <= 0.0:
		k.cd += (BIG.gap if p.up.bigleaf > 0 else LF.gap) * p.mods.rate
		_fire(g, p)
	_update_slash(g, p, dt)
	_update_dash(g, p, dt)
	_update_burst(g, p, dt)

# ══ 그리기
static var _tx := {}
static func _tex(n: String) -> Texture2D:
	if not _tx.has(n): _tx[n] = load("res://assets/characters/sieglinde-%s.png" % n)
	return _tx[n]

## 위(-y)를 향한 검 그림. q 는 칼자루 끝
static func _sword(c: CanvasItem, q: Vector2, rot: float, sc: float, mod: Color) -> void:
	var t := _tex("sword")
	var sz: Vector2 = t.get_size() * sc
	c.draw_set_transform(q + D.off, rot, Vector2.ONE)
	c.draw_texture_rect(t, Rect2(Vector2(-sz.x * 0.5, -sz.y), sz), false, mod)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 적 아래: 벌어진 자리, 무쇠 장미의 봉오리
func draw_back(c: CanvasItem, g, p) -> void:
	for h in p.kit.gash:
		var a: float = clampf(h.t / 0.15, 0.0, 1.0) * clampf((HEART.t - h.t) / 0.5, 0.0, 1.0)
		var w: float = HEART.w * (0.75 + 0.1 * sin(g.time * 13.0)) * a
		var pts := []
		for i in 13: pts.append(Vector2(h.x + sin(i * 2.3 + g.time * 3.0) * 2.5, -10.0 + (C.H + 20.0) * i / 12.0))
		D.trail(c, g, pts, w * 0.7, w * 0.7, 0.85 * a, 0.85 * a, [LEAF, PALE, Color("eafff6")], 0.45)
	for r in p.kit.roses:
		var s: Dictionary = g.A.fx["sieglinde-rose"]
		var u: float = r.t / ROSE.wait
		D.fx_rot(c, s, 1, r.t * 3.0, r.x, r.y, Color(1, 1, 1, 0.9), 0.1 + 0.14 * u)
		D.ring(c, Vector2(r.x, r.y), ROSE.r * u, Color("bcd4dc"), 0.5 * u)

## 기체 아래: 용혈의 비늘. 찬 만큼 돋고, 다 차면 고리가 붉게 빛난다
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if p.gone or k.blood <= 0.0: return
	var s: Dictionary = g.A.fx["sieglinde-scale"]
	var o := Vector2(p.x, p.y + 2.0)
	if k.blood >= 1.0:
		var pop: float = maxf(0.0, 1.0 - k.full_t / 0.35)
		D.fx_rot(c, s, D.loop_frame(g, s), g.time * 0.6, o.x, o.y, Color(1, 1, 1, 0.9), 0.82 + 0.35 * pop)
		D.light(g, o, 30.0 + 20.0 * pop, BLOOD, 0.45 + 0.5 * pop)
		if p.up.goldring > 0: D.ring(c, o, 27.0, GOLD, 0.7 + 0.2 * sin(g.time * 5.0), 0.0, TAU, 1.5)
	else:   # 돋는 중: 찬 만큼의 호만
		D.ring(c, o, 21.0, Color("5a1420"), 0.35, 0.0, TAU, 1.0)
		D.ring(c, o, 21.0, BLOOD, 0.75, UP, UP + TAU * k.blood, 2.0)

## 기체 위: 베기, 칼금, 약점, 버스트
func draw_over(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var A: Dictionary = g.A.fx
	var sl: Dictionary = A["sieglinde-slash"]
	for a in k.arcs:
		var fr: int = int(a.t / SL.t * sl.n)
		D.fx_mat(c, sl, fr, Transform2D(a.ang + PI / 2.0, Vector2(a.flip, 1.0) * a.sc, 0.0, Vector2(p.x, p.y - 4.0)))
	var ln: Dictionary = A["sieglinde-line"]
	for l in k.lines:
		D.fx_mat(c, ln, int(l.t * ln.fps), Transform2D(l.a, Vector2(l.sx, l.sy), 0.0, Vector2(l.x, l.y)))
		if l.get("sword", false):
			var a: float = clampf(1.0 - l.t / 0.3, 0.0, 1.0)
			_sword(c, l.from + Vector2.from_angle(l.a) * 8.0, l.a + PI / 2.0, 0.62, Color(1.3, 1.4, 1.35, a))
	var lf := _tex("leaf")
	for eid in k.weak:
		var e = g._foe_by_id.get(eid)
		if e == null or e.dead: continue
		var pu: float = maxf(0.0, 1.0 - k.weak[eid] / 0.25)
		var sz: Vector2 = lf.get_size() * (0.3 + 0.35 * pu) * (1.0 + 0.06 * sin(g.time * 8.0))
		c.draw_texture_rect(lf, Rect2(Vector2(e.x, e.y) - sz / 2.0, sz), false, Color(1.2, 1.25, 1.2, 0.95))
		D.light(g, Vector2(e.x, e.y), 16.0 + 16.0 * pu, PALE, 0.6)
	if not p.gone and (p.dash_t > 0.0 or k.hide > 0.0):   # 망토로 가린 몸. 대시 중에는 자락 뒤로 바람이 남는다
		var cl: Dictionary = A["sieglinde-cloak"]
		if p.dash_t > 0.0: D.streak(c, p.dash_from, Vector2(p.x, p.y), LEAF, 0.55, 7.0)
		D.fx_frame(c, cl, 2, p.x, p.y, 1.0, Color(1, 1, 1, 0.95 if p.dash_t > 0.0 else 0.55))
	var d: Dictionary = k.dr
	if not d.is_empty(): _draw_burst(c, g, p, d)

func _draw_burst(c: CanvasItem, g, p, d: Dictionary) -> void:
	var ft: float = _final_t(d)
	# 치켜든 발뭉: 빛이 모인다
	if d.t < DR.wind:
		var u: float = d.t / DR.wind
		_sword(c, Vector2(p.x, p.y - 16.0), 0.0, 0.8 + 0.25 * u, Color(1.0 + u, 1.0 + u, 1.0 + u, minf(1.0, u * 3.0)))
		D.light(g, Vector2(p.x, p.y - 44.0), 30.0 + 40.0 * u, PALE, 0.8 * u)
		D.ring(c, Vector2(p.x, p.y - 20.0), 60.0 * (1.0 - u) + 6.0, PALE, u)
	# 하늘에 선 칼: 마지막 일격을 겨누다가 내리긋는다
	var t0: float = ft - DR.pause
	if d.t >= t0 - 0.1 and d.t < ft + 0.35:
		var u: float = clampf((d.t - t0 + 0.1) / (DR.pause * 0.75), 0.0, 1.0)
		var fall: float = clampf((d.t - ft + 0.08) / 0.1, 0.0, 1.0)
		var a: float = u * clampf((ft + 0.35 - d.t) / 0.3, 0.0, 1.0)
		var y: float = lerpf(-6.0, C.H + 30.0, fall * fall)      # 칼끝
		var t := _tex("sword")
		var sc: float = 2.4
		_sword(c, Vector2(d.x, y - t.get_height() * sc), PI, sc, Color(1.5, 1.7, 1.6, a))
		D.halo(g, Vector2(d.x, -10.0), PI / 2.0, C.H + 20.0, 30.0 * (0.4 + fall), PALE, 0.5 * a)
		if fall > 0.0: D.beam(c, g, Vector2(d.x, -10.0), PI / 2.0, y + 10.0, 13.0 * a, PALE, a, false)
		else: D.streak(c, Vector2(d.x, C.H), Vector2(d.x, 0.0), PALE, 0.35 * u, 1.0)
