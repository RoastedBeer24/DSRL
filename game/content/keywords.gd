# 설명 글 강조: 강화 카드 설명 등에서 주요 낱말에 색과 밑줄을 넣는다 (설정 > 화면 '설명 강조', 기본 켬).
# main.gd 가 ui.kw 로 넘기고, ui.text 의 rich 옵션이 쓴다. 수치는 ui 가 따로 칠한다.
# 항목: [낱말(앞부분), 갈래, 뒤 글자까지 이어 칠할지(동사: "꿰뚫" → "꿰뚫어")]
extends RefCounted

const COL := {
	"st": Color("ff8ad0"),    # 상태 이상: 적에게 거는 것
	"atk": Color("ffa860"),   # 공격 성질
	"def": Color("6fe0d0"),   # 수비·회복
	"act": Color("ffd24a"),   # 행동·자원
}

const WORDS := [
	["취약", "st", false], ["받는 피해", "st", false], ["느려", "st", true], ["느리게", "st", false], ["묶", "st", true],
	["태운", "st", true], ["태워", "st", true], ["불붙", "st", true], ["화상", "st", false], ["불씨", "st", false],
	["매료", "st", false], ["해킹", "st", false], ["표식", "st", false], ["낙인", "st", false], ["저주", "st", false],
	["얼려", "st", true], ["얼어", "st", true], ["서리", "st", false], ["독", "st", false],
	["꿰뚫", "atk", true], ["관통", "atk", false], ["둘레", "atk", false], ["터진", "atk", true], ["터지", "atk", true],
	["터뜨", "atk", true], ["폭발", "atk", false], ["쫓", "atk", true], ["유도", "atk", false], ["튕", "atk", true],
	["처형", "atk", false], ["마무리", "atk", false], ["갈라", "atk", true], ["연쇄", "atk", false],
	["탄을 지", "def", true], ["탄 지", "def", true], ["지운", "def", true], ["지우", "def", true], ["결계", "def", false],
	["무적", "def", false], ["회복", "def", false], ["목숨", "def", false], ["체력", "def", false], ["막", "def", true],
	["버스트", "act", false], ["대시", "act", false], ["저속", "act", false], ["스침", "act", false], ["스치", "act", true],
	["스친", "act", true], ["게이지", "act", false], ["기세", "act", false],
]

## ui 가 쓰는 꼴: [[낱말, 색, 이어 칠하기], ...] 긴 낱말부터 (겹치면 긴 쪽이 먼저 잡힌다)
static func table() -> Array:
	var out: Array = []
	for w in WORDS: out.append([w[0], COL[w[1]], w[2]])
	out.sort_custom(func(a, b): return a[0].length() > b[0].length())
	return out
