# 보스 전리품: 구역 보스를 쓰러뜨린 뒤의 강화에 그 보스의 카드가 한 장 끼어 나온다 (구역 보스만. 중간보스·최종·히든은 없다).
# 효과는 relics.gd 의 종류를 수치만 달리해 쓴다 (수치는 모두 임시값). 한 판에 같은 보스는 한 번만 나오므로 단계는 1.
extends RefCounted

const R = preload("res://game/content/relics.gd")

# 보스 id → [이름, 설명, 효과]
const T := {
	"kuroha": ["검은 여우불", "검은 여우불 두 개가 곁을 돈다. 닿은 적에게 초당 피해 26.",
		{"kind": "orbit", "n": 2, "r": 26.0, "dps": 26.0, "sz": 3.5, "col": "ff6a7a", "spin": 3.2}],
	"tsuzura": ["거미줄 실타래", "기본 공격이 맞히면 20% 확률로 적을 1.5초 동안 30% 느리게.",
		{"kind": "onhit", "chance": 0.2, "st": "slow", "dur": 1.5, "k": 0.3}],
	"noel": ["장난 고양이 별", "2.6초마다 가까운 적에게 유도 별 세 발 (한 발 피해 7).",
		{"kind": "volley", "every": 2.6, "n": 3, "dmg": 7.0, "sp": 280.0, "col": "8a9aff"}],
	"mirabel": ["거울 조각", "탄을 다섯 번 스칠 때마다 거울 조각 두 발이 날아간다 (한 발 피해 14).",
		{"kind": "graze", "every": 5, "n": 2, "dmg": 14.0, "col": "c8a8ff"}],
	"fa00": ["조준 모듈", "5초마다 보스에게 표식: 2초 동안 받는 피해 +20%.",
		{"kind": "mark", "every": 5.0, "dur": 2.0, "k": 0.2, "col": "5ff0ff"}],
	"cyan": ["백도어 코드", "기본 공격이 여덟 번 맞힐 때마다 번개가 둘레 적 셋에게 옮아간다 (피해 12).",
		{"kind": "chain", "every": 8, "dmg": 12.0, "jumps": 3, "col": "4af0e8"}],
	"lyra": ["세이렌의 물결", "대시가 끝나면 물결이 퍼져 둘레 적에게 피해 30, 1.5초 동안 40% 느리게.",
		{"kind": "dashnova", "r": 46.0, "dmg": 30.0, "slow": 0.4, "col": "7fe8ff"}],
	"scarlet": ["유령 포탄", "4초마다 위로 꿰뚫는 포탄 한 발 (피해 40, 적 셋까지 꿰뚫는다).",
		{"kind": "volley", "every": 4.0, "n": 1, "dmg": 40.0, "sp": 220.0, "sz": 5.0, "pen": 3, "up": true, "col": "ff4a64"}],
	"elise": ["멈춘 회중시계", "맞거나 결계가 막으면 화면의 적 탄이 2.5초 동안 절반 속도가 된다.",
		{"kind": "hitguard", "dur": 2.5, "k": 0.5}],
	"rivetta": ["윙맨 드론", "곁을 따라다니는 드론이 0.45초마다 위로 쏜다 (피해 5).",
		{"kind": "drone", "every": 0.45, "dmg": 5.0, "col": "ff4a3a"}],
	"shiori": ["거둔 혼", "적을 쓰러뜨리면 혼 조각이 다음 적에게 날아간다 (피해 12).",
		{"kind": "killshard", "dmg": 12.0, "col": "e06a8a"}],
	"enju": ["판결 도장", "기본 공격이 맞히면 15% 확률로 적이 2초 동안 받는 피해 +15%.",
		{"kind": "onhit", "chance": 0.15, "st": "vuln", "dur": 2.0, "k": 0.15}],
	"nefer": ["태양 원반", "큰 태양 원반 하나가 곁을 천천히 돈다. 닿은 적에게 초당 피해 40.",
		{"kind": "orbit", "n": 1, "r": 34.0, "dps": 40.0, "sz": 6.0, "col": "ffd24a", "spin": 1.8}],
	"maite": ["판결의 저울", "일반 적의 체력이 15% 아래로 떨어지면 바로 쓰러진다.",
		{"kind": "execute", "th": 0.15}],
	"hongran": ["도깨비 방망이", "적을 쓰러뜨리면 그 자리가 터져 둘레 적에게 피해 18.",
		{"kind": "killburst", "r": 30.0, "dmg": 18.0, "col": "e0483e"}],
	"meari": ["흉내 내는 그림자", "대시를 시작한 자리에 그림자가 남아 유도탄 세 발 (한 발 피해 10).",
		{"kind": "dashshot", "n": 3, "dmg": 10.0, "col": "f0eef8"}],
	"sigri": ["서리 방패", "둘레의 적이 30% 느려지고 초당 피해 10.",
		{"kind": "aura", "r": 40.0, "slow": 0.3, "dps": 10.0, "col": "7fd0f0"}],
	"skadi": ["사냥꾼의 화살", "2.2초마다 가까운 적에게 빠른 화살 (피해 22, 적 둘까지 꿰뚫는다).",
		{"kind": "volley", "every": 2.2, "n": 1, "dmg": 22.0, "sp": 460.0, "pen": 2, "col": "b8e6ff"}],
	"valerie": ["근위대 포격 신호", "3초마다 위로 포탄 세 발 (한 발 피해 18, 꿰뚫지 않는다).",
		{"kind": "volley", "every": 3.0, "n": 3, "dmg": 18.0, "sp": 300.0, "sz": 4.0, "up": true, "col": "ffc86a"}],
	"loki": ["끊어진 족쇄", "대시가 끝나면 서리가 터져 둘레 적에게 피해 40, 1초 동안 60% 느리게.",
		{"kind": "dashnova", "r": 40.0, "dmg": 40.0, "slow": 0.6, "col": "5ad8ff"}],
	"igna": ["용의 불씨", "대시하는 길에 1.5초 동안 타는 불을 남긴다 (초당 피해 60, 곳마다 나눠진다).",
		{"kind": "dashtrail", "dps": 60.0, "life": 1.5, "col": "ff7a2e"}],
	"aurelia": ["황금 비늘", "탄을 스칠 때 차는 버스트 게이지 +50%.",
		{"kind": "gazegain", "v": 0.5}],
	"astrea": ["별자리 지도", "2초마다 자리에 별을 놓는다 (최대 넷). 적이 다가오면 터져 피해 34.",
		{"kind": "mine", "every": 2.0, "r": 34.0, "dmg": 34.0, "max": 4, "col": "a98bff"}],
	"asmo": ["금서 한 장", "버스트를 쓰면 게이지를 25 돌려받는다.",
		{"kind": "refund", "v": 25.0}],
	"silva": ["세계수 잎", "일반 적을 40마리 쓰러뜨릴 때마다 하트가 떨어진다.",
		{"kind": "heartkill", "every": 40}],
	"melissa": ["꿀벌 호위대", "꿀벌 셋이 곁을 빠르게 돈다. 닿은 적에게 초당 피해 12.",
		{"kind": "orbit", "n": 3, "r": 20.0, "dps": 12.0, "sz": 2.5, "col": "ffc23a", "spin": 4.5}],
}

static func card_id(boss_id: String) -> String:
	return "loot_" + boss_id

static func list() -> Array:
	var l: Array = []
	for bid in T:
		var e: Array = T[bid]
		var fx: Dictionary = e[2]
		var txt: String = e[1]
		l.append({"id": card_id(bid), "branch": "전리품", "cat": "atk" if fx.kind != "hitguard" and fx.kind != "heartkill" and fx.kind != "gazegain" else "util",
			"name": e[0], "max": 1, "loot": bid, "col": fx.get("col", "ffd24a"),
			"desc": func(_lv): return txt,
			"apply": func(_g, p, _lv):
				if fx.kind == "gazegain": p.mods.graze_gain += fx.v
				else: R.add(p, fx)})
	return l
