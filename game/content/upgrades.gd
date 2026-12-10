# 어느 캐릭터든 뽑을 수 있는 공용 강화 (수치는 임시).
# 강화 정의: { id, branch, name, max, desc(lv) → 그 단계의 효과 설명, available?(g, p), apply?(g, p, lv), instant? }
#   max        최대 단계. 단계는 p.up[id] 에 쌓인다.
#   desc       lv 단계가 됐을 때의 효과를 숫자와 함께 적는다. 강화 화면이 '지금 → 다음'으로 보여 준다.
#   apply      고른 순간 한 번 실행. instant: true 면 단계가 쌓이지 않는 일회성 효과다.
extends RefCounted

static func list() -> Array:
	return [
		{"id": "heal", "branch": "회복", "name": "한숨 돌리기", "max": 99, "instant": true,
			"desc": func(_lv): return "체력을 한 칸 회복한다.",
			"available": func(g, _p): return g.lives < g.max_lives,
			"apply": func(g, _p, _lv): g.lives = min(g.max_lives, g.lives + 1)},
		{"id": "life", "branch": "회복", "name": "여벌 가호", "max": 1,
			"desc": func(_lv): return "최대 체력이 한 칸 늘고, 그만큼 회복한다.",
			"apply": func(g, _p, _lv):
				g.max_lives += 1
				g.lives += 1},
		{"id": "tough", "branch": "수비", "name": "단단한 마음", "max": 2,
			"desc": func(lv): return "맞은 뒤 무적 시간 +%.1f초, 탄이 지워지는 범위 +%d." % [0.7 * lv, 30 * lv],
			"apply": func(_g, p, lv):
				p.mods.inv = 0.7 * lv
				p.mods.clear = 30.0 * lv},
		{"id": "graze", "branch": "수비", "name": "아슬아슬", "max": 2,
			"desc": func(lv): return "스침 범위 +%d, 스침으로 차는 게이지 +%d%%." % [4 * lv, 50 * lv],
			"apply": func(_g, p, lv):
				p.mods.graze_r = 4.0 * lv
				p.mods.graze_gain = 1.0 + 0.5 * lv},
		{"id": "dashcd", "branch": "대시", "name": "가벼운 발", "max": 2,
			"desc": func(lv): return "대시를 다시 쓰기까지의 시간 -%d%%." % (25 * lv),
			"apply": func(_g, p, lv): p.mods.dash_cd = 1.0 - 0.25 * lv},
		{"id": "dashgraze", "branch": "대시", "name": "스치는 걸음", "max": 1,
			"desc": func(_lv): return "대시로 피한 탄을 더 넓게 잡고, 탄마다 버스트 게이지가 더 많이 찬다."},
	]
