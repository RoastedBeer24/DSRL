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
	]
	for u in l: u.common = true
	return l
