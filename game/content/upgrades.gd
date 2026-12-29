# 어느 캐릭터든 뽑을 수 있는 공용 강화 12종 (수치는 임시). 수치 증감 위주로 단순하게 (사용자 지침).
# 강화 정의: { id, branch, name, max, cat, desc(lv) → 그 단계의 효과 설명, available?(g, p), apply?(g, p, lv), instant?, excl?, common? }
#   max        최대 단계. 단계는 p.up[id] 에 쌓인다.
#   cat        "atk" 공격 · "def" 수비 · "util" 그 밖 (보여 주는 규칙: 공격 1장 이상, 수비는 C.PICK.def_max 장까지)
#   desc       lv 단계가 됐을 때의 효과를 숫자와 함께 적는다. 강화 화면이 '지금 → 다음'으로 보여 준다.
#   apply      고른 순간 한 번 실행. instant: true 면 단계가 쌓이지 않는 일회성 효과다.
#   excl       함께 고를 수 없는 강화 id (이미 고른 것이 있으면 나오지 않는다)
#   common     공용 표시 (이 파일의 강화에는 list() 가 붙인다)
# 배율은 p.mods 에 두고 run.gd 의 hurt() 가 곱한다. rate(기본 공격 간격)·bdur(버스트 지속)는 캐릭터가 읽어 쓴다.
extends RefCounted

const R = preload("res://game/content/relics.gd")

static func list() -> Array:
	var l := [
		{"id": "power", "branch": "공격", "cat": "atk", "name": "날 선 기운", "max": 3,
			"desc": func(lv): return "모든 피해 +%d%%." % (15 * lv),
			"apply": func(_g, p, lv): p.mods.dmg = 1.0 + 0.15 * lv},
		{"id": "rapid", "branch": "공격", "cat": "atk", "name": "재빠른 손", "max": 3,
			"desc": func(lv): return "기본 공격 발사 간격 -%d%%." % roundi((1.0 - pow(0.9, lv)) * 100.0),
			"apply": func(_g, p, lv): p.mods.rate = pow(0.9, lv)},
		{"id": "subpow", "branch": "공격", "cat": "atk", "name": "두 번째 칼날", "max": 2,
			"desc": func(lv): return "보조 공격 피해 +%d%%." % (30 * lv),
			"apply": func(_g, p, lv): p.mods.sub = 1.0 + 0.3 * lv},
		{"id": "finish", "branch": "공격", "cat": "atk", "name": "마무리", "max": 1,
			"desc": func(_lv): return "체력이 30% 아래인 적에게 피해 +40%.",
			"apply": func(_g, p, _lv): p.mods.finish = 0.4},
		{"id": "hunter", "branch": "공격", "cat": "atk", "name": "차원 사냥꾼", "max": 2,
			"desc": func(lv): return "보스·중간보스에게 피해 +%d%%." % (20 * lv),
			"apply": func(_g, p, lv): p.mods.boss = 0.2 * lv},
		{"id": "momentum", "branch": "공격", "cat": "atk", "name": "기세", "max": 1,
			"desc": func(_lv): return "대시가 끝난 뒤 1.5초 동안 피해 +35%.",
			"apply": func(_g, p, _lv): p.mods.mom = 0.35},
		{"id": "charge", "branch": "버스트", "cat": "util", "name": "차오르는 힘", "max": 2,
			"desc": func(lv): return "버스트 게이지 충전 +%d%%." % (20 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.2 * lv},
		{"id": "burstpow", "branch": "버스트", "cat": "atk", "name": "한계 돌파", "max": 2,
			"desc": func(lv): return "버스트 피해 +%d%%, 지속 +%d%%." % [30 * lv, 20 * lv],
			"apply": func(_g, p, lv):
				p.mods.burst = 1.0 + 0.3 * lv
				p.mods.bdur = 1.0 + 0.2 * lv},
		{"id": "life", "branch": "수비", "cat": "def", "name": "여벌 가호", "max": 1,
			"desc": func(_lv): return "최대 체력이 한 칸 늘고, 그만큼 회복한다.",
			"apply": func(g, _p, _lv):
				g.max_lives += 1
				g.lives += 1},
		{"id": "ward", "branch": "수비", "cat": "def", "name": "수호 결계", "max": 2,
			"desc": func(lv): return "구역마다 처음 %d번 맞는 것을 결계가 막는다. 체력이 줄지 않고 주변 탄이 지워진다." % lv,
			# 고른 그 구역에서도 바로 한 번 생긴다. 다음 구역부터는 구역 시작 때 단계만큼 채워진다 (run.gd 의 _enter_zone)
			"apply": func(_g, p, _lv): p.ward += 1},
		{"id": "tough", "branch": "수비", "cat": "def", "name": "단단한 마음", "max": 2,
			"desc": func(lv): return "맞은 뒤 무적 시간 +%.1f초, 탄이 지워지는 범위 +%d." % [0.7 * lv, 30 * lv],
			"apply": func(_g, p, lv):
				p.mods.inv = 0.7 * lv
				p.mods.clear = 30.0 * lv},
		{"id": "dashcd", "branch": "대시", "cat": "def", "name": "가벼운 발", "max": 2,
			"desc": func(lv): return "대시를 다시 쓰기까지의 시간 -%d%%." % (20 * lv),
			"apply": func(_g, p, lv): p.mods.dash_cd = 1.0 - 0.2 * lv},
		# ── 공용 진화: 재료 두 장을 모두 최대 단계로 모으면 다음 강화에 반드시 한 장 섞여 나온다 (evo). 재료의 효과는 그대로 남는다
		{"id": "evo_exec", "branch": "진화", "cat": "atk", "name": "처형", "max": 1, "evo": ["power", "finish"],
			"desc": func(_lv): return "마무리가 체력 40% 아래부터 걸리고 피해 +60%. 일반 적은 체력 12% 아래면 바로 쓰러진다.",
			"apply": func(_g, p, _lv):
				p.mods.finish = 0.6
				p.mods.fin_th = 0.4
				R.add(p, {"kind": "execute", "th": 0.12})},
		{"id": "evo_chain", "branch": "진화", "cat": "atk", "name": "연환", "max": 1, "evo": ["rapid", "subpow"],
			"desc": func(_lv): return "보조 공격이 맞힌 적은 2초 동안 받는 피해 +18%. 기본 공격 발사 간격 -8%.",
			"apply": func(_g, p, _lv):
				p.mods.rate *= 0.92
				R.add(p, {"kind": "vulnsub", "dur": 2.0, "k": 0.18})},
		{"id": "evo_hunt", "branch": "진화", "cat": "atk", "name": "추격자", "max": 1, "evo": ["hunter", "momentum"],
			"desc": func(_lv): return "기세가 3초 가고 피해 +50%. 대시가 끝나면 보스가 3초 동안 받는 피해 +15%.",
			"apply": func(_g, p, _lv):
				p.mods.mom = 0.5
				p.mods.mom_t = 3.0
				R.add(p, {"kind": "hunt", "dur": 3.0, "k": 0.15, "col": "ff8a5a"})},
		{"id": "evo_rampage", "branch": "진화", "cat": "atk", "name": "폭주", "max": 1, "evo": ["charge", "burstpow"],
			"desc": func(_lv): return "버스트를 쓰면 게이지를 30 돌려받는다. 버스트 피해 +20%.",
			"apply": func(_g, p, _lv):
				p.mods.burst += 0.2
				R.add(p, {"kind": "refund", "v": 30.0})},
		{"id": "evo_counter", "branch": "진화", "cat": "def", "name": "반격 결계", "max": 1, "evo": ["ward", "tough"],
			"desc": func(_lv): return "맞거나 결계가 막으면 적 탄이 2초 동안 느려지고, 둘레 적 다섯에게 피해 60.",
			"apply": func(_g, p, _lv): R.add(p, {"kind": "counter", "dur": 2.0, "k": 0.5, "n": 5, "r": 110.0, "dmg": 60.0, "col": "9affc8"})},
		{"id": "evo_gust", "branch": "진화", "cat": "atk", "name": "질풍", "max": 1, "evo": ["dashcd", "life"],
			"desc": func(_lv): return "대시가 끝난 뒤 2초 동안 기본 공격 발사 간격 -35%.",
			"apply": func(_g, p, _lv): R.add(p, {"kind": "gust", "time": 2.0, "k": 0.65})},
	]
	for u in l: u.common = true
	return l

## 상점에서 사서 카드 구성에 끼우는 공용 카드 (deck.gd). 기본 카드보다 센 것이 아니라 조건이 붙은 다른 것. 수치는 모두 임시.
## 배율은 p.mods 에 두고 run.gd 의 _cond() 가 곱한다
static func extras() -> Array:
	var l := [
		{"id": "opener", "branch": "공격", "cat": "atk", "name": "선제", "max": 1,
			"desc": func(_lv): return "체력이 70% 위인 적에게 피해 +30%.",
			"apply": func(_g, p, _lv): p.mods.open = 0.3},
		{"id": "aimed", "branch": "공격", "cat": "atk", "name": "정조준", "max": 2,
			"desc": func(lv): return "저속 이동 중에 주는 피해 +%d%%." % (15 * lv),
			"apply": func(_g, p, lv): p.mods.aim = 0.15 * lv},
		{"id": "brawl", "branch": "공격", "cat": "atk", "name": "근접전", "max": 2,
			"desc": func(lv): return "적에게 다가갈수록 피해가 는다. 바로 앞에서 +%d%%." % [20, 35][lv - 1],
			"apply": func(_g, p, lv): p.mods.near = [0.2, 0.35][lv - 1]},
		{"id": "laststand", "branch": "공격", "cat": "atk", "name": "배수진", "max": 1,
			"desc": func(_lv): return "목숨이 하나 남은 동안 피해 +50%.",
			"apply": func(_g, p, _lv): p.mods.last = 0.5},
		{"id": "afterheat", "branch": "버스트", "cat": "atk", "name": "남은 열기", "max": 2,
			"desc": func(lv): return "버스트를 쓴 뒤 8초 동안 다른 공격의 피해 +%d%%." % [20, 35][lv - 1],
			"apply": func(_g, p, lv): p.mods.heat = [0.2, 0.35][lv - 1]},
		{"id": "reader", "branch": "버스트", "cat": "util", "name": "탄 읽기", "max": 2,
			"desc": func(lv): return "탄을 스치거나 대시로 피해서 차는 버스트 게이지 +%d%%." % (50 * lv),
			"apply": func(_g, p, lv): p.mods.graze_gain = 1.0 + 0.5 * lv},
		{"id": "flawless", "branch": "수비", "cat": "def", "name": "무결", "max": 1,
			"desc": func(_lv): return "맞지 않고 웨이브 셋이나 보스 하나를 넘기면 체력 1 회복. 가득하면 결계 하나. 구역마다 한 번.",
			"apply": func(_g, p, _lv): p.flaw_n = 0},
		{"id": "twostep", "branch": "대시", "cat": "def", "name": "두 걸음", "max": 1,
			"desc": func(_lv): return "대시를 두 번까지 모아 둔다. 다시 쓰기까지의 시간은 30% 길어진다.",
			"apply": func(_g, p, _lv): p.mods.dash_two = 1.3},
		{"id": "evo_pierce", "branch": "진화", "cat": "atk", "name": "첫 수", "max": 1, "evo": ["opener", "aimed"],
			"desc": func(_lv): return "선제가 체력 45% 위부터 걸리고 피해 +45%.",
			"apply": func(_g, p, _lv):
				p.mods.open = 0.45
				p.mods.open_th = 0.45},
		{"id": "evo_cinder", "branch": "진화", "cat": "atk", "name": "꺼지지 않는 불씨", "max": 1, "evo": ["afterheat", "reader"],
			"desc": func(_lv): return "남은 열기가 도는 동안 탄을 스치면 0.3초씩 늘어난다 (8초까지). 피해 +10%.",
			"apply": func(_g, p, _lv):
				p.mods.heat += 0.1
				p.mods.heat_up = 0.3},
	]
	for u in l:
		u.common = true
		u.shop = true
	return l
