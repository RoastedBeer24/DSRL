# 보스 카드(전리품): 구역 보스를 쓰러뜨린 뒤의 강화에 그 보스의 카드 셋 가운데 하나가 한 장 더 나온다 (구역 보스만. 중간보스는 없다. 최종보스·히든 보스는 아래 FT).
# 효과는 relics.gd 의 종류를 쓰거나, 문자열이면 bossfx.gd 의 고유 기술(이름과 수치 N). 수치는 모두 임시값.
# 설명의 {이름} 은 bossfx.gd N 의 수치로 바뀐다. 한 판에 같은 보스는 한 번만 나오므로 단계는 1.
extends RefCounted

const R = preload("res://game/content/relics.gd")
const BX = preload("res://game/content/bossfx.gd")

# 보스 id → [[이름, 설명, 효과] × 3]
const T := {
	"kuroha": [
		["검은 여우불", "검은 여우불 두 개가 곁을 돈다. 닿은 적에게 초당 피해 26.",
			{"kind": "orbit", "n": 2, "r": 26.0, "dps": 26.0, "sz": 3.5, "col": "ff6a7a", "spin": 3.2}],
		["아홉 그림자 꼬리", "등 뒤로 그림자 꼬리가 하나씩 펼쳐지고, 아홉이 되면 끝마다 불줄기를 쏜다 (피해 {dmg}).", "kuroha2"],
		["먹물 부적", "{every}초마다 적에게 부적이 붙어, 3초 동안 준 피해의 30%로 터진다.", "kuroha3"]],
	"tsuzura": [
		["은실 거미집", "{every}초마다 적 둘레에 거미집을 친다. 걸린 적은 느려지고, 하나가 맞으면 나머지도 35%를 나눠 받는다. 혼자면 20% 더 받는다.", "tsuzura1"],
		["이슬 거문고", "앞에 가로지른 은실에 내 탄이 거듭 닿으면 줄이 튕겨 이슬 {n}방울이 쏟아진다 (피해 {dmg}).", "tsuzura2"],
		["새끼 거미", "{every}초마다 새끼 거미가 실을 타고 적 위로 내려와 {life}초 동안 실탄을 쏜다 (피해 {dmg}).", "tsuzura3"]],
	"noel": [
		["튕기는 별사탕", "{every}초마다 벽에 튕기는 별사탕을 던진다. 튕길 때마다 커지고 피해가 1.5배가 된다 (피해 {dmg}부터).", "noel1"],
		["그림자 고양이", "{every}초마다 그림자 고양이가 화면을 가로지르며 적을 밟는다 (피해 {dmg}).", "noel2"],
		["말썽쟁이의 물약병", "{every}초마다 물약을 던진다. 폭발(피해 {fire}), 빙결(피해 {ice}, 느려짐), 별(피해 {star}과 별 {n}개) 중 하나.", "noel3"]],
	"mirabel": [
		["꺾인 거울빛", "{every}초마다 빛줄기가 옆 거울에 반사되어 적의 옆을 꿰뚫는다 (피해 {dmg}).", "mirabel1"],
		["거울상 분신", "좌우 반대편에 거울 분신이 함께 움직이며 거울 조각을 쏜다 (피해 {dmg}).", "mirabel2"],
		["만화경 거울", "앞에 거울이 {on}초 동안 떠오른다. 지나간 내 탄이 둘로 갈라진다. 다시 뜨기까지 {off}초.", "mirabel3"]],
	"fa00": [
		["조준 모듈", "5초마다 보스에게 표식: 2초 동안 받는 피해 +20%.",
			{"kind": "mark", "every": 5.0, "dur": 2.0, "k": 0.2, "col": "5ff0ff"}],
		["격자 광선포", "{every}초마다 적이 있는 세로줄 셋에 광선이 내리꽂힌다 (피해 {dmg}).", "fa002"],
		["포대 드론", "양옆 드론이 {on}초 동안 집중 사격하고 {off}초 동안 재장전한다 (피해 {dmg}).", "fa003"]],
	"cyan": [
		["침투 코드", "기본 공격이 여덟 번 맞힐 때마다 번개가 둘레 적 셋에게 옮아간다 (피해 12). 다른 적이 없으면 보스가 한 번 더 맞는다 (피해 6).",
			{"kind": "chain", "every": 8, "dmg": 12.0, "solo": 6.0, "jumps": 3, "col": "4af0e8"}],
		["홀로그램 창", "{every}초마다 화면 옆에 창이 열려 적의 옆으로 데이터 탄 {n}발을 쏜다 (피해 {dmg}).", "cyan2"],
		["글리치 패킷", "빗나간 내 탄이 가끔 적 곁에 다시 나타나고, 기본 공격 피해의 12%가 한 번 더 들어간다.", "cyan3"]],
	"lyra": [
		["거품 무대", "{every}초마다 적을 거품에 {hold}초 가둔다. 터지면서 둘레에 피해 {dmg}.", "lyra1"],
		["소라 합창단", "쓰러뜨린 적이 음표가 되어 뒤를 따른다. 여덟이 모이면 한꺼번에 날아간다 (피해 {dmg}).", "lyra2"],
		["세이렌의 앙코르", "버스트가 끝나고 {wait}초 뒤, 그 버스트로 준 피해의 35%가 모든 적에게 한 번 더 울린다.", "lyra3"]],
	"scarlet": [
		["유령 갤리온", "{every}초마다 화면 옆에 유령선이 붙어 포문 다섯이 차례로 불을 뿜는다 (피해 {dmg}).", "scarlet1"],
		["사슬 닻", "{every}초마다 닻이 떨어진다 (피해 {dmg}). 닻이 박힌 자리에 소용돌이가 생겨 일반 적을 끌어당긴다.", "scarlet2"],
		["미믹 보물상자", "{every}초마다 보물상자가 떠오른다. 내 탄으로 열면 금화 {n}닢이 적에게 쏟아진다 (피해 {dmg}).", "scarlet3"]],
	"elise": [
		["멈춘 회중시계", "{every}초마다 내 탄이 {hold}초 동안 멈춰 쌓였다가, 1.8배 피해로 한꺼번에 날아간다.", "elise1"],
		["태엽 팔", "등 뒤 태엽 팔 넷이 {every}초마다 톱니를 던진다. 적에게 튕겨 {hits}번까지 문다 (피해 {dmg}).", "elise2"],
		["자정의 종", "{every}초마다 종이 울려 시곗바늘 {n}개가 적들에게 꽂힌다 (피해 {dmg}).", "elise3"]],
	"rivetta": [
		["윙맨 복엽기", "{every}초마다 복엽기가 아래에서 날아올라 적에게 기총을 퍼붓는다.", "rivetta1"],
		["에이스의 폭탄창", "{every}초마다 폭탄 {n}발이 한 줄로 떨어진다 (한 발 피해 {dmg}).", "rivetta2"],
		["낙하산 강하병", "{every}초마다 강하병이 곁에 내려와 {life}초 동안 세 갈래로 쏜다 (피해 {dmg}).", "rivetta3"]],
	"shiori": [
		["거둔 혼", "적을 쓰러뜨리면 혼 조각이 다음 적에게 날아간다 (피해 12).",
			{"kind": "killshard", "dmg": 12.0, "col": "e06a8a"}],
		["초승달 낫", "{every}초마다 초승달이 좌우 번갈아 휘어 날며 벤다 (피해 {dmg}). 적의 체력이 낮을수록 최대 2배.", "shiori2"],
		["사신의 명부", "적 하나의 이름이 명부에 오른다. 그 적을 쓰러뜨리면 큰 혼이 {life}초 동안 함께 싸운다 (피해 {dmg}).", "shiori3"]],
	"enju": [
		["염라의 도장", "기본 공격 피해가 {need} 쌓일 때마다 적 위로 도장이 찍힌다 (피해 {dmg}). 2초 동안 받는 피해 +10%.", "enju1"],
		["판관필", "{every}초마다 붓이 글자를 쓴다. 死는 적에게 떨어지고(피해 {dmg}), 生은 앞을 지키며 닿은 탄을 지운다.", "enju2"],
		["업보 저울", "{every}초마다 적의 체력이 더 많은 쪽으로 기울어, 그쪽 적 셋에게 추가 떨어진다 (피해 {dmg}).", "enju3"]],
	"nefer": [
		["태양신의 눈", "머리 위 원반이 {every}초 동안 달아올라 세 갈래 광선을 쏜다 (피해 {dmg}).", "nefer1"],
		["사막의 스카라베", "{every}초마다 풍뎅이를 날린다 (피해 {dmg}). 맞으면 작은 풍뎅이 셋으로 갈라진다 (피해 {sdmg}).", "nefer2"],
		["모래 폭풍", "{every}초마다 {life}초 동안 모래바람이 불어 모든 적에게 초당 피해 {dps}. 일반 적은 옆으로 밀린다.", "nefer3"]],
	"maite": [
		["스핑크스의 성역", "한자리에 {still}초 멈추면 {life}초 동안 둘레에 탄을 막는 원이 생긴다. 다시 쓰기까지 {cd}초.", "maite1"],
		["심판의 석주", "계속 움직이면 {need}초마다 적 위로 돌기둥이 떨어진다 (피해 {dmg}).", "maite2"],
		["수수께끼 석판", "{every}초마다 석판이 세 칸 중 하나를 가리킨다. 빛날 때 그 칸에 있으면 모든 적에게 피해 {dmg}.", "maite3"]],
	"hongran": [
		["도깨비 방망이", "셋째로 쓰러뜨린 적마다 엽전 주머니가 되어 터진다. 금 엽전 {n}닢 또는 은 엽전 {m}닢.", "hongran1"],
		["달밤 윷판", "{every}초마다 윷을 던져 도·개·걸·윷·모에 따라 엽전이 4~24닢 날아간다 (피해 {dmg}).", "hongran2"],
		["장터 내기", "보스전에서 {need}초 동안 맞지 않으면 그 전투가 끝날 때까지 모든 피해 +25%.", "hongran3"]],
	"meari": [
		["장산범의 발자국", "3초 전의 내 그림자가 같은 길을 걸으며, 준 피해의 14%만큼 함께 쏜다.", "meari1"],
		["종이 탈", "{every}초마다 다른 보스 카드의 기술 하나를 흉내 낸다.", "meari2"],
		["장산범의 웃음", "{every}초마다 적 둘레에 탈 넷이 뜨고 박자대로 터진다. 마지막 탈이 가장 크다 (피해 {last}).", "meari3"]],
	"bulgasari": [
		["흑철 고리", "적을 {need}마리 쓰러뜨릴 때마다 고리가 한 마디 자라 모든 피해 +{pct}%. 다섯 마디, +{top}%까지.", "bulgasari1"],
		["베어 문 자리", "{every}초마다 적을 베어 물고 (피해 {dmg}) 그 자리의 적 탄까지 삼킨다.", "bulgasari2"],
		["달군 대검", "{every}초마다 달군 대검으로 앞을 휩쓸고 (피해 {dmg}) 적에게 꽂아 쇳물을 튀긴다 (피해 {forge}).", "bulgasari3"]],
	"sigri": [
		["발키리의 빙창", "{every}초마다 얼음 창이 적의 세로줄을 꿰뚫고 (피해 {dmg}), 지나간 자리에서 얼음 조각이 양옆으로 튄다.", "sigri1"],
		["서리 결계", "{every}초마다 앞에 서리 결계가 놓여 적 탄을 머금고, 그 수만큼 얼음 조각으로 깨진다 (피해 {dmg}).", "sigri2"],
		["오로라 장막", "{every}초마다 오로라가 화면을 훑어 올라간다. 피해 {dmg}, 2초 동안 35% 느려진다.", "sigri3"]],
	"skadi": [
		["사냥꾼의 조준경", "체력이 가장 많은 적에게 조준경이 조여 들어 저격한다 (피해 {dmg}, {every}초마다).", "skadi1"],
		["흰 늑대 무리", "{every}초마다 늑대 셋이 달려들어 물고, 되돌아 한 번 더 문다 (한 번 피해 {dmg}).", "skadi2"],
		["얼음 덫", "{every}초마다 적 밑에 덫을 놓는다. 닫히면 피해 {dmg}, 일반 적은 잠시 묶이고 얼음 조각이 튄다.", "skadi3"]],
	"valerie": [
		["근위 비행선", "{every}초마다 비행선이 적 위에 나타나 포탄 여섯 발을 퍼붓는다 (한 발 피해 {dmg}).", "valerie1"],
		["증기 해머", "{every}초마다 해머를 내리쳐 적까지 금이 간다 (피해 {dmg}). 잠시 뒤 양옆으로 둘 더 (피해 {side}).", "valerie2"],
		["황실 칙령", "{every}초마다 세로 세 열 중 하나를 봉인한다. {life}초 동안 그 열의 적 탄이 느려지고 적은 피해 +15%.", "valerie3"]],
	"loki": [
		["끊어진 사슬", "{every}초마다 사슬이 한쪽에서 화면을 훑고, 반대쪽에서 되훑는다 (한 번 피해 {dmg}).", "loki1"],
		["거인의 손", "{every}초마다 거인의 손이 적을 내리찍는다 (피해 {dmg}). 가짜 손 둘은 다른 적을 움찔하게 한다.", "loki2"],
		["거짓 그림자", "{every}초마다 가짜 내가 반대편에 {life}초 동안 나타나 조준탄을 끌어간다.", "loki3"]],
	"igna": [
		["맴도는 용염", "불꽃 하나가 크게 돌며, 앞쪽을 지날 때 불씨를 쏜다 (피해 {dmg}).", "igna1"],
		["화룡의 숨결", "{every}초마다 불길이 좌우로 쓸어 간다 (초당 피해 {dps}).", "igna2"],
		["용암 운석", "{every}초마다 운석이 떨어져 피해 {dmg}, 떨어진 자리에 용암이 남는다 (초당 피해 {dps}).", "igna3"]],
	"aurelia": [
		["황금 조각상", "셋째로 쓰러뜨린 적마다 금 조각상으로 굳어 {life}초 동안 탄을 막다가 부서진다 (피해 {dmg}).", "aurelia1"],
		["금화 더미", "적을 맞힐수록 머리 위에 금화가 쌓이다가 와르르 무너진다 (피해 {dmg}).", "aurelia2"],
		["무대 조명", "{every}초마다 바닥에 조명이 {life}초 켜진다. 안에 서 있는 동안 모든 피해 +30%.", "aurelia3"]],
	"kriemhild": [
		["앙갚음", "맞거나 버스트를 쓰면 둘레에 가시가 터지고 (피해 {dmg}), {dur}초 동안 모든 피해 +{pct}%.", "kriemhild1"],
		["놓지 않는 사슬", "{every}초마다 체력이 가장 많은 적에게 {life}초 동안 사슬을 건다 (초당 피해 {dps}). 가까울수록 최대 {top}배.", "kriemhild2"],
		["가시 장미 울타리", "{every}초마다 양옆에 울타리가 {life}초 선다. 닿은 적 탄을 지우고 꽃잎을 날린다 (피해 {dmg}).", "kriemhild3"]],
	"astrea": [
		["별자리 그물", "맞힌 자리에 별이 남는다. 다섯이 모이면 별자리로 이어지며 피해 {dmg}.", "astrea1"],
		["별빛 글줄", "{every}초마다 빛나는 글 한 줄이 쉼표마다 멈추며 올라가 닿은 적을 거듭 때린다.", "astrea2"],
		["금서 봉인", "{every}초마다 일반 적 하나를 책에 가두고, 남은 체력만큼 다른 적에게 피해. 보스에게는 책갈피 (피해 {boss}).", "astrea3"]],
	"asmo": [
		["번식하는 잉크", "{every}초마다 적 밑에 잉크 웅덩이가 생기고, 작은 웅덩이 둘을 낳는다 (초당 피해 {dps}).", "asmo1"],
		["검열 띠", "{every}초마다 적 탄이 가장 많은 줄을 검은 띠로 덮어 지운다. 띠에 걸린 적은 초당 피해 {dps}.", "asmo2"],
		["매혹의 문장", "{every}초마다 적 둘레에 하트가 그려지고 한꺼번에 조여 든다 (피해 {dmg}).", "asmo3"]],
	"silva": [
		["세계수 잎", "일반 적을 40마리 쓰러뜨릴 때마다 하트가 떨어진다.",
			{"kind": "heartkill", "every": 40, "col": "a8e06a"}],
		["사계의 정원", "{season}초마다 계절이 바뀌며 꽃잎, 잎, 단풍, 서리가 차례로 날아간다 (피해 {dmg}). 서리는 적을 느리게.", "silva2"],
		["숲의 포자", "{every}초마다 적에게 포자가 붙어 터지고 (피해 {dmg}), 옆의 적 둘에게 옮는다 (피해 {hop}).", "silva3"]],
	"melissa": [
		["일벌 근위대", "벌 셋이 뒤를 따르며 {beat}초 박자로 하나씩 돌격했다 돌아온다 (피해 {dmg}).", "melissa1"],
		["여왕의 벌집", "{every}초마다 적 둘레에 벌집이 생겨 칸이 차례로 차올라 세 번 터진다 (한 번 피해 {dmg}).", "melissa2"],
		["여왕의 독침", "{every}초마다 길게 찌른다 (피해 {dmg}). 같은 적을 찌를수록 아파진다 (최대 +{max}).", "melissa3"]],
}
const COL := {"kuroha": "ff6a7a", "tsuzura": "e8e0ff", "noel": "8a9aff", "mirabel": "c8a8ff", "fa00": "5ff0ff", "cyan": "4af0e8", "lyra": "7fe8ff", "scarlet": "ff4a64",
	"elise": "e8c070", "rivetta": "ff6a5a", "shiori": "e06a8a", "enju": "ff8a5a", "nefer": "ffd24a", "maite": "ffd98a", "hongran": "ff7a5e", "meari": "f0eef8", "bulgasari": "ff8a6a", "sigri": "7fd0f0",
	"skadi": "b8e6ff", "valerie": "ffc86a", "loki": "5ad8ff", "igna": "ff7a2e", "aurelia": "ffd24a", "kriemhild": "ff6a80", "astrea": "a98bff", "asmo": "ff5ac8", "silva": "a8e06a", "melissa": "ffc23a",
	"nihil": "c8a0ff", "kohaku_rift": "e8e4f0", "cyan_rift": "ff6ac8", "ouroboros_rift": "9ae8d8", "vedrfolnir_rift": "ffe08a", "siferbia": "ffb04a", "pasun": "ff8ac0", "wakamo": "8ab4ff"}

# 최종보스 카드: 니힐·히든 보스를 쓰러뜨리고 더 이어 갈 때(더 깊은 균열, 보스 러시 이어 가기) 고르지 않고 그냥 받는다. 보스마다 한 장. 수치는 모두 임시값
const FT := {
	"nihil": ["무(無)의 물결", "{every}초마다 화면의 적 탄이 {dur}초 동안 실체를 잃는다. 그동안은 몸을 지나간다.", "nihil1"],
	"kohaku_rift": ["뒤집히는 음양", "{turn}초마다 음양이 뒤집힌다. 양일 때는 흰 구슬이 적을 쫓고 (피해 {dmg}), 음일 때는 다가온 적 탄을 하나씩 지운다.", "kohaku_rift1"],
	"cyan_rift": ["탄막 탈취", "{every}초마다 가까운 적 탄 {n}발을 빼앗아 적에게 되돌린다 (피해 {dmg}).", "cyan_rift1"],
	"ouroboros_rift": ["세계를 두른 뱀", "뱀이 화면 가장자리를 돌며 스친 적 탄을 삼킨다. {lap}초에 한 바퀴를 돌면 적을 덮쳐 문다 (피해 {dmg}).", "ouroboros_rift1"],
	"vedrfolnir_rift": ["천리안", "맞기 직전의 탄을 알아채 둘레의 탄을 걷어 내고 깃 {n}장으로 되갚는다 (피해 {dmg}). 다시 눈뜨기까지 {cd}초.", "vedrfolnir_rift1"],
	"siferbia": ["높은 자리", "화면 위쪽에 설수록 모든 피해가 오른다. 가운데보다 높이 서면 +{pct}%.", "siferbia1"],
	"pasun": ["천마의 감로", "적을 {need}마리 쓰러뜨릴 때마다 감로 한 방울이 떨어진다. 받으면 버스트 게이지 +{v}.", "pasun1"],
	"wakamo": ["아홉 꼬리 강신", "버스트를 쓰면 {life}초 동안 아홉 꼬리가 펼쳐져 여우불을 쉼 없이 쏟아 낸다 (피해 {dmg}).", "wakamo1"],
}

## 카드 id: 첫째 loot_<보스>, 둘째·셋째 loot_<보스>_2·_3 (저장의 카드 도감이 이 id 를 쓴다)
static func card_id(boss_id: String, i := 0) -> String:
	return "loot_" + boss_id + ("" if i == 0 else "_%d" % (i + 1))

static func _text(s: String, fx) -> String:
	if not (fx is String): return s
	var o := {}
	for k in BX.N[fx]:
		if not (BX.N[fx][k] is Array): o[k] = _num(BX.N[fx][k])
	return s.format(o)

static func _num(v) -> String:
	return str(int(v)) if float(v) == floorf(float(v)) else String.num(float(v), 1)

static func list() -> Array:
	var l: Array = []
	for bid in T:
		for i in 3:
			var e: Array = T[bid][i]
			var fx = BX.make(e[2]) if e[2] is String else e[2]
			var txt: String = _text(e[1], e[2])
			l.append({"id": card_id(bid, i), "branch": "보스 카드", "cat": "atk", "name": e[0], "max": 1, "loot": bid, "col": COL[bid],
				"desc": func(_lv): return txt,
				"apply": func(_g, p, _lv): R.add(p, fx)})
	return l + finals()

## 최종보스 카드 목록 (heir: 강화 화면에는 나오지 않고 run.gd _heir 가 준다)
static func finals() -> Array:
	var l: Array = []
	for bid in FT:
		var e: Array = FT[bid]
		var fx := BX.make(e[2])
		var txt := _text(e[1], e[2])
		l.append({"id": card_id(bid), "branch": "최종보스 카드", "cat": "atk", "name": e[0], "max": 1, "loot": bid, "heir": true, "col": COL[bid],
			"desc": func(_lv): return txt,
			"apply": func(_g, p, _lv): R.add(p, fx)})
	return l
