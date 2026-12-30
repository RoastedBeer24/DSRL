# 런 한 판의 상태와 규칙. 콘텐츠(캐릭터·세계·강화)는 이 객체를 g 로 받아 여기 있는 기능만 쓴다.
#
# 코옵(LAN): 호스트가 적·탄·피해·진행을 계산한다(auth = true). 게스트는 호스트가 보낸 사건(ev)과 상태(snapshot)로
# 같은 장면을 그리고, 자기 기체의 이동·피격 판정만 스스로 한다. 플레이어 탄은 양쪽에서 똑같이 만들지만 피해는 호스트만 준다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Pat = preload("res://game/run/patterns.gd")
const Shop = preload("res://game/content/shop.gd")
const SkinFx = preload("res://game/content/skinfx.gd")
const Loot = preload("res://game/content/loot.gd")
const Deck = preload("res://game/content/deck.gd")
const Relics = preload("res://game/content/relics.gd")
const Waves = preload("res://game/content/waves.gd")
const WaveMove = preload("res://game/run/wavemove.gd")
const Envs = preload("res://game/content/envs.gd")
const Lab = preload("res://game/content/lab.gd")
const Duel = preload("res://game/content/duel.gd")

class Bullet:
	var id := 0
	var x := 0.0
	var y := 0.0
	var ang := 0.0
	var sp := 0.0
	var b: Dictionary          # 그림과 판정 (assets.bullets)
	var av := 0.0              # 휘는 정도
	var acc := 0.0             # 가속
	var mx := 0.0              # 최고 속도
	var t := 0.0
	var home := 0.0            # 유도: 초당 회전
	var home_t := 0.0          # 유도 시간
	var target := 0
	var bounce := 0            # 벽에서 튕기는 횟수
	var fuse := 0.0            # 이 시간이 지나면 터진다 (on_fuse)
	var pol := 0               # 음양: 1 흰(:white), -1 검은(:dark), 0 그 밖. 기체의 음양(Run.polar)과 같으면 맞지 않고 지나간다
	var nopop := false         # 터질 때 기본 터짐 그림(pop)을 붙이지 않는다 (글리치로 사라지는 탄 등, 콘텐츠가 고유 이펙트를 붙일 때)
	var wa := 0.0              # 물결: 진행 방향이 ±wa 라디안으로 흔들린다
	var wf := 0.0              # 물결 빠르기 (rad/s)
	var ang0 := 0.0
	var halt := 0.0            # 멈춤: 이 시간에 멈췄다가
	var hold := 0.0            #       이만큼 뒤에 다시 간다 (aim 이면 그때 플레이어를 노린다)
	var halt_aim := false
	var wx := 0.0              # 바람: 초당 가로로 밀리는 거리
	var src := 0               # 쏜 적 id (호스트. 0 이면 모른다)
	var tag := ""             # 무리 이름: morph() 로 한꺼번에 둔갑시킬 때 쓴다
	var blink := 0.0           # 둔갑 예고로 깜빡이는 남은 시간 (그리기만)
	var ghost := 0.0           # 예고: 생긴 뒤 이 시간 동안은 흐리게 보이고 판정(맞음·스침)이 없다
	var cap_t := 0.0           # 붙들림: 이 시간 동안 빠르기가 cap 을 넘지 못한다 (hold_bullets. 상제의 뜰·구름)
	var cap := 0.0
	var vivid := false         # 멈춘 시간에 시전자가 둔 탄: 잿빛 화면 위에 색 그대로 그린다
	var on_fuse: Callable
	var on_clear: Callable     # 플레이어 쪽 효과(버스트·탄 지우기 등)로 지워질 때 (호스트만. 멜리사 벌집 칸)
	var grazed := false
	var dead := false

class Beam:
	var x := 0.0
	var y := 0.0
	var ang := 0.0
	var warn := 0.8            # 예고 시간
	var life := 0.5            # 발사 시간
	var width := 8.0
	var col := Color.CYAN
	var len := 700.0           # 길이 (점과 점을 잇는 레이저는 짧다)
	var vx := 0.0              # 시작점이 초당 가로로 움직이는 거리 (좁혀 오는 벽)
	var style := ""            # 그림: "" 광선, "vine" 덩굴, "fire" 불벽, "silk" 은실(판정 없음. 예고선으로만 쓴다, 츠즈라)
	var wave := 0              # 은실이 튕길 때의 정상파 반파 수 (마디마다 금 매듭). 0 이면 양끝만 고정
	var deny := ""             # 조작 금지 구역(판정 없음): "dash" 안에서 대시를 시작할 수 없다, "focus" 안에서 저속이 안 된다 (균열의 시안)
	var speed := 1.0           # 금지 구역 안에서의 이동 속도 배율
	var nodash := false        # 이 구역 안에서는 대시도 못 한다 (deny 가 무엇이든)
	var to := Vector2.ZERO     # 끌어당기는 구역(deny "pull")의 중심: 안에 있는 기체를 이쪽으로 초당 push 만큼 끈다
	var near := 0.0            # 끌어당기는 구역: 중심에서 이만큼 안쪽이면 끌지 않는다 (크림힐트의 말뚝 사슬)
	var push := 0.0            # 바람 구역(deny "wind", 판정 없음): 안에 있는 기체를 pa 쪽으로 초당 push 만큼 민다 (균열의 베드르폴니르)
	var pa := 0.0              # 바람이 미는 방향
	var noflash := false       # 켜지는 순간의 출발점 섬광(efx-flash)을 붙이지 않는다 (균열의 시안 삭제 칸처럼 보스가 직접 그리는 판정 칸)
	var t := 0.0
	var dead := false

class Foe:
	var id := 0
	var def: Dictionary
	var key := ""
	var wid := ""               # 일반 적: 어느 세계의 적인지
	var boss := false
	var x := 0.0
	var y := 0.0
	var hp := 1.0
	var mx := 1.0
	var r := 6.0
	var t := 0.0
	var pt := 0.0              # 지금 페이즈에서 흐른 시간
	var cd := {}
	var v := {}                # 패턴·움직임이 쓰는 자유 변수
	var move := ""
	var flash := 0.0
	var phase := 0
	var dims: Array = []           # 최종보스: 페이즈 2부터 차례로 여는 세계 id (맨 끝은 마지막 페이즈에 처음 열릴 히든 보스의 하늘)
	var eord: Array = []           # 최종보스: 차원 메아리로 불러낼 보스를 고르는 무작위 수열 (rift.gd 의 echo_src)
	var state := "fight"       # 보스: enter → fight ⇄ shift → down → leave
	var st := 0.0
	var anim := "idle"
	var anim_t := 0.0
	var anim_mo := ""          # 보스: 패턴이 고른 공격 모션 (boss_attack 의 mo)
	var bank := 0.0            # 보스: 몸 기울기(라디안, 그림만). 정의에 "bank" 가 있으면 옆으로 움직이는 빠르기에 따라 기운다 (리베타의 비행기)
	var bank_x := 0.0
	var atk_cd := 0.0
	var tx := 0.0              # 게스트: 호스트가 알려 준 위치
	var ty := 0.0
	var nohome := false         # 유도 공격(nearest)이 노리지 않는다: 부르자마자 돌진하는 졸개·덫 (맞으면 피해는 그대로)
	var stun_t := 0.0           # 묶임: 움직이지도 쏘지도 않는다 (보스는 안 묶임)
	var slow_t := 0.0           # 느려짐: slow_k 만큼 느리게 움직이고 쏜다
	var slow_k := 0.0
	var vuln_t := 0.0           # 취약: 받는 피해 +vuln_k
	var vuln_k := 0.0
	var shot_t := -99.0         # 마지막으로 탄을 쏜 시각 (호스트)
	var last_src := ""          # 마지막으로 받은 피해의 출처 (shot 의 src. 처치 사건에서 쓴다)
	var dead := false

class Player:
	var idx := 0
	var def                    # 캐릭터 스크립트
	var look := ""             # 그릴 모습: assets.chars 의 키 (캐릭터 id 또는 장착한 스킨 id). 그림은 A.chars[p.look]
	var fx := {}               # 쓸 이펙트 표: 스킨이면 색·생김새를 바꾼 것 (content/skinfx.gd). 캐릭터 코드는 g.A.fx 대신 이것을 쓴다
	var tint: Array = []       # 코드로 그리는 색을 옮기는 규칙 (draw.gd 의 tc)
	var tint_cache := {}
	var skin_item := ""        # 버스트 때 흩날리는 소품
	var skin_t := -99.0        # 마지막으로 버스트를 쓴 시각과 자리
	var skin_at := Vector2.ZERO
	var local := true
	var gone := false
	var x := 0.0
	var y := 0.0
	var tx := 0.0
	var ty := 0.0
	var inv := 0.0
	var gauge := 100.0
	var focus := 0.0
	var focus_in := false
	var firing := true         # 대시 중에는 false: 직접 쏘는 공격이 멈춘다
	var dash_t := 0.0
	var dash_cd := 0.0
	var dash_two := 0           # 두 걸음: 모아 둔 대시 (0~1)와 다시 차기까지 남은 초
	var dash_two_t := 0.0
	var heat_t := 0.0           # 남은 열기가 도는 초
	var flaw_n := 0             # 무결: 맞지 않고 넘긴 웨이브 수. 이번 구역에 이미 받았으면 -1
	var flaw_hit := false       # 지금 웨이브(보스)에서 맞았다
	var ward := 0               # 남은 수호 결계 (공용 강화 '수호 결계'). 구역마다 다시 채운다
	var deny_dash := false       # 지금 대시 금지 구역 안에 있다 (자기 기체만 따진다. HUD 와 그림이 본다)
	var deny_focus := false      # 지금 저속 금지 구역 안에 있다
	var zone_sp := 1.0           # 금지 구역의 이동 속도 배율
	var kit_sp := 1.0            # 캐릭터가 스스로 거는 이동 속도 배율 (리베타 에이스 타임. 캐릭터의 update 가 매 갱신 정한다)
	var zone_push := Vector2.ZERO  # 바람 구역이 미는 속도 (대시 중에는 밀리지 않는다)
	var frost := 0.0             # 쌓인 서리 0~1 (보스의 frost 페이즈. 자기 기체만)
	var frost_q := Vector2.ZERO  # 바로 전 걸음의 자리 (움직였는지 보려고)
	var deny_t := 0.0            # 금지된 대시를 누른 뒤 남은 표시 시간
	var dash_from := Vector2.ZERO
	var dash_to := Vector2.ZERO
	var dash_kind := "charge"   # 캐릭터의 dash.kind: teleport·charge·leap
	var dash_time := 0.2        # 이번 대시에 걸리는 시간
	var hop := 0.0              # 도약 중 그림이 떠오른 높이 (그림만)
	var trail: Array = []
	var anim := "idle"
	var anim_t := 0.0
	var dir := 0
	var dir_hold := 0.0
	var kit := {}
	var up := {}               # 강화 단계
	var mods := {}             # 강화가 바꾸는 배율
	var picked: Array = []
	var upgrades: Array = []
	var relics: Array = []     # 유물 효과 (전리품·공용 진화. relics.gd)
	var graze_n := 0
	# 결과 화면 기록 (호스트가 센다): 보스·일반 적에게 준 피해, 맞은 수, 결계로 막은 수, 지운 탄, 대시·버스트 수
	var tl: Array = []         # 딜량 그래프: 일정 간격마다 그때까지 준 피해 합
	var st := {"dmg_b": 0.0, "dmg_f": 0.0, "hit": 0, "ward": 0, "clr": 0, "dash": 0, "burst": 0}
	var dodge_n := 0               # 이번 대시로 피한 탄 수 (게이지가 되는 수에 상한이 있다)
	var vel := Vector2.ZERO        # 얼음 바닥에서 미끄러질 때의 속도
	var contact_t := 0.0           # 대시가 끝난 뒤 적 몸에 닿아도 맞지 않는 남은 시간
	var mom_t := 0.0               # '기세': 대시가 끝난 뒤 피해가 느는 남은 시간
	var name := ""
	var env_fast := 0.0            # 마법 고리를 지난 뒤 공격이 빨라진 남은 시간 (envs.gd)
	var env_dash := 0.0            # 충전 발판을 밟은 뒤 대시가 빨리 차는 남은 시간 (envs.gd)
	var env_hot := false           # 용의 숨길 안에 있다: 주는 피해가 커진다 (envs.gd)
	var env_ice := 0.0             # 얼음길 위에 있다: 미끄러지는 정도 (envs.gd)
	var bub := false               # 물거품에 싸였다: 탄 하나를 대신 맞는다 (envs.gd. 웨이브가 끝나면 터진다)
	var cm := {"dash_cd": 1.0, "slow": 1.0, "charge": 1.0, "inv": 0.0}   # 저주가 거는 배율 (강화 배율 mods 와 따로 둔다: 섞으면 카드가 저주를 덮어쓴다)
	var curses: Array = []         # 받은 저주 id (갈림길의 위험한 거래. 그 판 끝까지)
	var rerolls := 0               # 남은 다시 뽑기·제외 (자기 화면에서만 쓴다)
	var banish := 0
	var banned := {}               # 제외한 강화 id: 이 판에서 다시 나오지 않는다

var _tl_t := 0.0
var _final_stats: Array = []   # 게스트: 호스트가 끝에 보낸 기록
var _clr_who := -1      # 지금 움직이는 캐릭터 번호: 그 캐릭터 스크립트가 지운 탄을 그 사람 몫으로 센다
var W := float(C.W)
var H := float(C.H)
var app
var A                          # assets
var mode := "solo"             # solo / host / guest
var auth := true
var rng := RandomNumberGenerator.new()
var vrng := RandomNumberGenerator.new()   # 눈에 보이는 것만을 위한 난수 (게스트도 쓴다)
var dt := 0.0
var time := 0.0
var tick := 0
var players: Array = []
var me: Player
var lives := 3
var max_lives := 3
var shots: Array = []
var foes: Array = []
var bul: Array = []
var beams: Array = []
var fx: Array = []
var rings: Array = []
var hearts: Array = []          # 떨어진 하트: { id, x, y, vy, t, dead }. 줍기는 호스트가 정한다
var _hid := 0
var zone := 0
var zones := C.ZONES
var is_final := false
var deep_on := false           # 더 깊은 균열로 내려가기로 했다 (scenes/deeper.gd. 호스트)
var deep_n := 0                # 더 깊은 균열의 층 (0 이면 보통 판). 층에서는 zone 이 마지막 일반 구역 값, 최종보스 층에서는 최종 구역 값이다
var last_final := ""           # 방금 싸운 최종 구역의 세계 id (바로 다음 최종보스로 다시 나오지 않게)
var final_used := {}           # 이번 판에 나온 최종 구역들 (보스 러시를 이어 갈 때 안 나온 히든 보스를 먼저)
var met_bosses := {}           # 이번 판에 나온 구역 보스 id (깊은 층에서 안 만난 쪽부터)
var diff := 1.0
var score := 0
var shake := 0.0
var flash := 0.0
var dark := 0.0                # 어둠(시야가 좁아짐) 세기 0~1. 보스의 dark 페이즈에서 차오른다
var sand := 0.0                # 모래 폭풍 세기 0~1. 보스의 sand 페이즈
var frost := 0.0               # 서리 누적 0~1. 보스의 frost 페이즈: 멈춰 있으면 느려진다 (로키)
var ice := 0.0                 # 얼음 바닥 0~1. 보스의 ice 페이즈: 플레이어가 미끄러진다
var lava := 0.0                # 차오르는 용암 0~1. 보스의 lava 페이즈: 아래쪽이 막힌다
var ann := {}                  # 화면 가운데 큰 글자 알림 {text, color, t, dur}
var boss_hold := false         # 시험용: 보스가 피해를 입지 않는다 (play.gd 의 bosshold)
var portal := 0.0              # 최종보스가 차원을 여는 연출의 진행 0~1 (페이즈가 바뀌는 무적 시간 동안)
var portal_id := ""            # 여는 중인 세계 id
var dim_id := ""               # 지금 열려 있는 세계 id (배경에 스며든다)
var tstop := {}                # 시간 정지 (time_stop). 비어 있으면 없음: t 지난 초, hold 멈춰 있는 초, x·y 물결 중심, caster 멈춘 시간 속에서도 움직이는 적 id
var frozen := false            # 지금 세계가 멈춰 있다: 시전자 말고는 적·탄·내 탄·이펙트·광선이 그대로 선다. 기체만 움직인다
var boss: Foe
var polar := 0                  # 기체의 음양 (균열의 코하쿠): 1 양(흰 탄이 지나감), -1 음(검은 탄이 지나감), 0 없음. 둘이 함께 쓴다
var world
var zone_boss: Dictionary = {}  # 이번 구역에 나올 구역 보스 정의 (세계에 보스가 여럿이면 무작위, pick_zone_boss)
var layer_force := -1           # 시험용: 보스 패턴 겹 수를 이 값으로 (play.gd 의 layers0~2, 도감 미리보기)
var seen_worlds := {}        # 이번 런에 이미 나온 세계 id (다 나오면 비우고 다시 고른다)
var route := ""             # 갈림길에서 고른 히든 세계 id (빈 문자열이면 균열의 근원·니힐)
var run_worlds := {}         # 이번 런에 나온 세계 id 전부 (비우지 않는다. 니힐은 이 세계의 차원을 열지 않는다)
var phase := "intro"
var pt := 0.0
var queue: Array = []
var spawner = null             # 나오는 중인 무리: { u 적 목록(waves.gd units), i 다음 차례, t 흐른 시간, ids 목록 번호 → 적 id }
var env := {}                  # 구역 환경 기믹 (envs.gd). 웨이브와 보스전에 켜진다
var no_env := false            # 환경 기믹 없이 (도감 미리보기)
var env_wind := 0.0            # 옆바람: 기체와 적 탄을 옆으로 미는 빠르기(px/s). 양쪽에서 각자 구한다
var env_pull: Array = []       # 기체를 끌어당기는 자리 [가운데, 반지름, 빠르기]. 양쪽에서 각자 구한다
var env_slow: Array = []       # 적 탄이 느려지는 자리 [Rect2, 배율]. 양쪽에서 각자 구한다
var wave_t := 0.5
var ended := ""                # start 출발 카드 고르는 중 / midPick / zoneClear / won / lost / test
var zone_to := ""              # 다음 구역으로 고른 세계 id (빈 문자열이면 무작위)
var god := false
var dead := false              # 모두 쓰러짐
var story_hold := false        # 격파 대화가 끝날 때까지 보스가 화면에 남는다
var out: Array = []            # 호스트 → 게스트 사건
var req: Array = []            # 게스트 → 호스트 요청
var _cleared: Array = []
var _bid := 0
var _fid := 0
var _sum_t := -1e9             # 보스가 부른 졸개(move "hold", nohome 아님)가 마지막으로 살아 있던 때 (summon_ok)
var _foe_by_id := {}
var _bul_by_id := {}
var _handlers := {}
var bslow_t := 0.0             # 적 탄 느리게: 남은 시간과 느려지는 정도 (강화가 건다. 양쪽에서 똑같이 굴린다)
var bslow_k := 0.0
var _shooter: Foe = null      # 지금 패턴을 돌리는 적 (shoot 가 쏜 적을 탄에 적는다)
var decoys: Array = []         # 미끼 { x, y, t }: 적의 조준이 이쪽으로 간다 (호스트만 쓴다)
var pick_n := 0                # 지금까지 고른 강화 차례 (코옵에서 모두 골랐는지 셀 때)
var mid_done := false          # 이번 구역의 중간 강화를 이미 골랐나
var flaw_w := false            # 무결: 방금 나온 웨이브를 아직 다 치우지 않았다
var lab := {}                  # 시험장에서 재고 있는 피해 (content/lab.gd). 시험장이 아니면 비어 있다
var duel := {}                 # 보스 맡기의 상태 (content/duel.gd). 비어 있으면 보통 판
var test_tb := false           # 콘솔 /tb 테스트 전투: 보스 하나와만 싸우고 끝난다 (차원석·도감·격파 기록 없음)
var test_mid := -1             # 테스트 전투의 상대가 중간보스면 그 번호
var rush_used := {}            # 보스 러시: 이번 판에 나온 보스 id
var rush_mid := -1             # 보스 러시: 이번 단계 중간보스 (world.midbosses 번호)
var rush_zw = null             # 보스 러시: 이번 단계 구역 보스의 세계
var rush := false              # 보스 러시: 웨이브 없이 보스만 잇는다. 도감·격파·해금 기록은 적고(배지·최고 점수·심도는 빼고), 내 캐릭터였던 보스도 나온다
var deep_force := -1            # 시험용: 심도 패턴 강화를 이 값으로 (play.gd 의 deep0~2, scripts/deep-sim.gd)
var depth := 0                 # 심도 (0 이면 없음). 양쪽이 같은 값으로 시작한다
var dep := {}                  # 심도가 붙이는 조건을 모은 것 (depth_rules)
var practice := {}             # 보스 연습: { boss 보스 id, phase 시작 페이즈, zone 구역 1~, ups 강화(0 없음, 1 무작위, 2 고른 카드 cards {카드 id: 단계}), depth 심도 }. 비어 있으면 아님
var practice_phase := 0

## looks: 플레이어마다 모습 id (코옵에서 상대가 장착한 스킨). 비어 있으면 이 기기의 저장에서 장착한 스킨을 쓴다
## opt: { depth 심도, practice 보스 연습(위 practice 참고), duel 보스 맡기(duel.gd setup) }
func _init(app_, chars: Array, seed_: int, mode_ := "solo", me_idx := 0, names := [], looks := [], rush_ := false, opt := {}) -> void:
	app = app_
	rush = rush_
	practice = opt.get("practice", {})
	depth = clampi(int((opt if practice.is_empty() else practice).get("depth", 0)), 0, C.DEPTH.max)
	dep = depth_rules(depth)
	A = app.assets
	mode = mode_
	auth = mode != "guest"
	rng.seed = seed_
	vrng.seed = seed_ + 77
	for i in chars.size():
		var p := Player.new()
		p.idx = i
		p.def = chars[i]
		var sv = app.get("save")   # 밸런스 측정(scripts/balance-sim.gd)의 가짜 앱에는 저장이 없다
		if i < looks.size(): p.look = Shop.valid_look(p.def.id, str(looks[i]))
		else: p.look = Shop.look(sv.d, p.def.id) if sv != null else p.def.id
		if not A.chars.has(p.look): p.look = p.def.id
		p.fx = SkinFx.table(app, p.look)
		p.tint = SkinFx.maps(p.look)
		p.skin_item = SkinFx.burst_item(p.look)
		p.local = i == me_idx
		p.x = W / 2 + (0 if chars.size() == 1 else (i * 2 - 1) * 36)
		p.y = H - 80
		p.tx = p.x; p.ty = p.y
		p.gauge = C.GAUGE.start
		p.name = names[i] if i < names.size() else ""
		# 공용 강화가 바꾸는 배율. dmg 모든 피해, rate 기본 공격 발사 간격, sub 보조 피해, burst 버스트 피해, bdur 버스트 지속,
		# finish 약한 적 추가 피해, boss 보스 추가 피해, mom 대시 뒤 추가 피해
		p.mods = {"spd": 1.0, "charge": 1.0, "inv": 0.0, "clear": 0.0, "graze_r": 0.0, "graze_gain": 1.0, "dash_cd": 1.0,
			"dmg": 1.0, "rate": 1.0, "sub": 1.0, "burst": 1.0, "bdur": 1.0, "finish": 0.0, "boss": 0.0, "mom": 0.0, "fin_th": 0.3, "mom_t": 1.5,
			# 상점 공용 카드의 조건 (_cond): open 선제, aim 정조준, near 근접전, last 배수진, heat 남은 열기, dash_two 두 걸음의 대기 배율(0 이면 없음)
			"open": 0.0, "open_th": 0.7, "aim": 0.0, "near": 0.0, "last": 0.0, "heat": 0.0, "heat_up": 0.0, "dash_two": 0.0}
		# 나올 카드: 카드 구성대로 (deck.gd). 코옵은 시작 신호에 실린 두 사람의 구성, 시험장은 모든 카드, 보스 맡기는 기본 구성.
		# 단계표(p.up)에는 나오지 않는 카드도 0 으로 둔다 (캐릭터 코드가 읽는다)
		var every: Array = Deck.every(p.def)
		for u in every + Loot.list(): p.up[u.id] = 0
		if practice.get("lab", false) or practice.has("cards") or opt.get("all", false): p.upgrades = every   # all: 측정 스크립트
		elif opt.has("decks"): p.upgrades = Deck.pool(p.def, Deck.clean(p.def, opt.decks[i] if i < opt.decks.size() else {}))
		elif sv != null and not opt.has("duel") and mode == "solo": p.upgrades = Deck.pool(p.def, Deck.of(sv.d, p.def))
		else: p.upgrades = Deck.pool(p.def, {})
		p.upgrades += Loot.list()
		if not dep.noreroll:
			p.rerolls = C.REROLL.reroll
			p.banish = C.REROLL.banish
		players.append(p)
	me = players[me_idx]
	# 코옵은 공용 목숨 C.COOP.lives 로 시작한다 (강화로 얻는 체력은 공용에 더해진다)
	max_lives = maxi(1, (C.COOP.lives if players.size() > 1 else me.def.stats.max_hp) + int(dep.lives))
	lives = max_lives
	for p in players: p.def.init(self, p)
	Relics.init(self)
	if auth: begin_zone()
	if not practice.is_empty(): _setup_practice()
	if opt.has("duel"): Duel.setup(self, opt.duel)

## 심도 d 의 조건을 모은다 (cfg DEPTH.rules: 단계 lv 이하의 것을 모두)
static func depth_rules(d: int) -> Dictionary:
	var r := {"bspd": 0.0, "mid_hp": 1.0, "heart": 1.0, "foe_rate": 1.0, "boss_hp": 1.0, "charge": 1.0, "noreroll": false, "lives": 0, "cards": 3}
	for ru in C.DEPTH.rules:
		if ru.lv > d: continue
		match ru.k:
			"bspd": r.bspd += ru.v
			"lives": r.lives += ru.v
			"noreroll": r.noreroll = true
			"cards": r.cards = mini(r.cards, int(ru.v))
			_: r[ru.k] *= ru.v
	return r

## 보스 id 로 싸울 상대를 찾는다: { def, world, mid(중간보스 번호, 아니면 -1) }. 없으면 빈 사전
static func find_fight(id: String) -> Dictionary:
	for w in Content.all_worlds():
		for d in Content.zone_bosses(w):
			if d.id == id: return {"def": d, "world": w, "mid": -1}
		var ms = w.get("midbosses")
		if ms == null: continue
		for i in ms.size():
			if ms[i].id == id: return {"def": ms[i], "world": w, "mid": i}
	return {}

## 보스 연습: 그 보스와 바로 싸운다. 호스트가 판을 세우고, 게스트는 끝난 뒤 보상이 없도록 표시만 한다
func _setup_practice() -> void:
	test_tb = true
	if practice.get("lab", false):
		Lab.setup(self)
		return
	practice_phase = int(practice.get("phase", 0))
	if not auth: return
	var f := find_fight(str(practice.get("boss", "")))
	if f.is_empty(): return
	var zn: int = C.ZONES + 1 if f.world.final else clampi(int(practice.get("zone", 1)), 1, C.ZONES)
	if players.size() == 1: Lab.give(self, me, practice.get("cards", {}))
	setup_test_battle(f.def, f.world, f.mid, zn, int(practice.get("ups", 0)) == 1 and players.size() == 1)

# ── 사건 (콘텐츠가 구독한다): kill, midWarn, bossSpawn, bossShift, bossDown, bossGone, zoneStart, zoneClear, bossWarn,
#    playerHit, playerDown, burst, dash, gaugeFull, upgrade, bulletCleared, graze, ward
func on(ev_name: String, fn: Callable) -> void:
	if not _handlers.has(ev_name): _handlers[ev_name] = []
	_handlers[ev_name].append(fn)

## 기체의 음양을 정한다 (호스트가 정하고 게스트에 알린다)
func set_polar(v: int) -> void:
	if polar == v: return
	polar = v
	if auth: out.append(["pl", v])
	emit("polar", v)

func emit(ev_name: String, a = null, b = null) -> void:
	if auth and (ev_name == "dash" or ev_name == "burst") and a is Player: a.st[ev_name] += 1
	for fn in _handlers.get(ev_name, []): fn.call(a, b)

## 캐릭터 고유 사건: 호스트가 정한 것(무작위 결과 등)을 게스트에 알린다. 게스트는 캐릭터 스크립트의 on_kit(g, p, data) 로 받는다
func kit_event(p, data) -> void:
	if auth: out.append(["kv", p.idx, data])

## 캐릭터 고유 사건을 어느 쪽에서든 상대에게 알린다: 자기 기체에서만 정해지는 일(무명객의 예지 회피)을 상대 화면에도 보일 때.
## 호스트는 kit_event 와 같고, 게스트는 요청 "kv" 로 호스트에 보낸다. 받는 쪽은 똑같이 on_kit(g, p, data)
func kit_tell(p, data) -> void:
	if auth: out.append(["kv", p.idx, data])
	else: req.append(["kv", data])

## 콘텐츠가 효과음을 낸다 (assets/audio/<이름>.mp3). 화면(play.gd)이 "sfx" 사건으로 받아 튼다.
## 캐릭터 코드는 양쪽에서 돌므로 각자 튼다(net 거짓). 보스·적 패턴처럼 호스트에서만 도는 코드는 net 참으로 게스트에도 보낸다
func sfx(sfx_name: String, gap := 0.05, vol := 1.0, net := false) -> void:
	emit("sfx", sfx_name, [gap, vol])
	if net and auth and mode == "host": out.append(["S", sfx_name, gap, vol])

# ══ 갱신 (순서가 곧 규칙이다)
func update(dt_: float, ctrl: Dictionary) -> void:
	dt = dt_
	time += dt
	tick += 1
	shake = max(0.0, shake - dt)
	flash = max(0.0, flash - dt)
	# 보스 페이즈에 딸린 환경 (호스트·게스트 모두 보스 페이즈로 계산한다)
	var bf: bool = boss != null and boss.state == "fight" and (duel.is_empty() or duel.act >= 0)
	dark = move_toward(dark, 1.0 if bf and boss.def.get("dark", []).has(boss.phase) else 0.0, dt * 1.2)
	sand = move_toward(sand, 1.0 if bf and boss.def.get("sand", []).has(boss.phase) else 0.0, dt * 1.2)
	ice = move_toward(ice, 1.0 if bf and boss.def.get("ice", []).has(boss.phase) else 0.0, dt * 1.5)
	frost = move_toward(frost, 1.0 if bf and boss.def.get("frost", []).has(boss.phase) else 0.0, dt * 1.5)
	lava = move_toward(lava, 1.0 if bf and boss.def.get("lava", []).has(boss.phase) else 0.0, dt * (0.3 if bf else 0.8))
	if not ann.is_empty():
		ann.t += dt
		if ann.t > ann.dur: ann = {}
	# 차원 열기: 페이즈가 바뀌는 무적 시간 동안 균열이 열리고, 다 열리면 그 세계가 배경에 스며든다
	portal = 0.0
	var did: String = dim_open(boss) if boss else ""
	if did != "":
		if boss.state == "shift":
			portal = clamp(boss.st / C.BOSS.shift, 0.0, 1.0)
			portal_id = did
			if portal > 0.55: dim_id = did
		elif boss.state == "fight":
			dim_id = did
			# 마지막 페이즈에서 차원이 계속 바뀌는 보스(니힐)는 지금 열린 하늘을 직접 알려 준다
			if boss.def.has("dim_now"):
				var nd: String = boss.def.dim_now.call(self, boss)
				if nd != "": dim_id = nd
	_update_tstop()
	if not duel.is_empty(): Duel.tick(self)
	if auth: _update_director()
	else: pt += dt
	Envs.update(self)
	if not lab.is_empty(): Lab.update(self)
	if ended != "": return
	if bslow_t > 0.0: bslow_t -= dt
	for d in decoys:
		d.t -= dt
	decoys = decoys.filter(func(d): return d.t > 0.0)
	for p in players:
		if p.mom_t > 0.0: p.mom_t -= dt
	# 결과 화면의 딜량 그래프: C.STATS.step 초마다 그때까지 준 피해를 적어 둔다 (호스트)
	if auth:
		_tl_t += dt
		if _tl_t >= C.STATS.step:
			_tl_t -= C.STATS.step
			for p in players: p.tl.append(int(p.st.dmg_b + p.st.dmg_f))
	for p in players:
		_clr_who = p.idx
		_update_player(p, ctrl)
	_clr_who = -1
	for r in rings:
		r.t += dt
		r.r += r.speed * dt
		if auth:
			for b in bul:
				if not b.dead and Vector2(b.x - r.x, b.y - r.y).length() < r.r: clear_bullet(b, r.get("who", -1))
		if r.t > r.life: r.dead = true
	_update_foes()
	if not frozen: _update_shots()
	_update_bullets()
	if not frozen:
		_update_beams()
		_update_hearts()
	for f in fx:
		if frozen and not f.get("live", false): continue
		f.t += dt * f.get("sp", 1.0)
		if f.has("follow"):
			var ff: Foe = _foe_by_id.get(f.follow)
			if ff and not ff.dead:
				f.x = ff.x + f.ox; f.y = ff.y + f.oy
			elif f.has("dur"): f.dead = true   # 반복 이펙트는 따라가던 적이 사라지면 함께 끝난다
		if f.has("dur"):
			if f.t >= f.dur: f.dead = true
		elif f.t * f.s.fps >= f.s.n: f.dead = true
	if not _cleared.is_empty():
		out.append(["x", _cleared.duplicate()])
		_cleared.clear()
	_compact(foes); _compact(shots); _compact(bul); _compact(rings); _compact(fx); _compact(beams); _compact(hearts)

static func _compact(a: Array) -> void:
	var j := 0
	for i in a.size():
		var o = a[i]
		if not o.dead:
			a[j] = o
			j += 1
	a.resize(j)

# ══ 구역 진행 (호스트)
func begin_zone() -> void:
	is_final = zone >= C.ZONES
	diff = 1.0 + zone * C.DIFF_SCALE
	# 첫 구역은 무작위, 다음부터는 아직 안 나온 세계 중 무작위로 뽑힌 둘에서 고른 곳(zone_to, scenes/zonepick.gd) (확정 사양)
	if is_final:
		world = _rush_final() if rush and deep_n > 0 else _deep_final() if deep_n > 0 else Content.world(route) if route != "" else Content.final_world()
		last_final = world.id
		final_used[world.id] = true
	elif rush:
		_rush_pick()
	else:
		var pick: Array = roll_zones(1) if zone_to == "" else [Content.world(zone_to)]
		zone_to = ""
		world = pick[0]
		seen_worlds[world.id] = true
		run_worlds[world.id] = true
	if not (rush and not is_final): pick_zone_boss()
	queue = [] if is_final or rush else Content.pick_waves(rng, world.id, C.DEEPER.waves if deep_n > 0 else C.WAVES_PER_ZONE)
	mid_done = is_final or deep_n > 0   # 깊은 층에는 중간보스가 없다
	_enter_zone()
	out.append(["z", zone, world.id, zone_boss.id, deep_n])

## 더 깊은 균열의 n 층이 된다 (양쪽에서). 탄 속도는 심도의 것에 얹는다
func _deep_layer(n: int) -> void:
	deep_n = n
	var k: Dictionary = C.DEEPER
	dep = depth_rules(depth)
	dep.bspd = maxf(dep.bspd, minf(dep.bspd + minf(n * k.bspd, k.bspd_max), k.bspd_cap))

## 이 층이 최종보스 층인가 (보스 러시를 이어 갈 때는 히든 보스 단계)
func deep_is_final(n: int) -> bool:
	return n > 0 and n % int(C.RUSH.final if rush else C.DEEPER.final) == 0

## 화면에 적는 이름: "깊이 3층", 보스 러시를 이어 가는 중이면 "이어서 3단계"
func deep_name(n: int) -> String:
	return ("이어서 %d단계" if rush else "깊이 %d층") % n

## 보스 러시를 이어 갈 때 네 번째마다 나오는 히든 보스: 이번 판에 아직 안 나온 쪽에서 무작위로, 다 나왔으면 방금 싸운 쪽만 빼고 다시
func _rush_final():
	var left: Array = Content.hidden_worlds().filter(func(w): return not final_used.has(w.id))
	if left.is_empty():
		final_used = {last_final: true}
		left = Content.hidden_worlds().filter(func(w): return w.id != last_final)
	return left[rng.randi() % left.size()]

## 깊은 층의 최종보스: 니힐과 지금까지 쓰러뜨린 히든 보스 가운데 무작위. 방금 싸운 쪽은 뺀다
func _deep_final():
	var sv = app.get("save")
	var ws: Array = [Content.final_world()]
	for w in Content.hidden_worlds():
		if not w.hidden.get("rush_only", false) and (sv == null or int(sv.d.codex.get(w.boss.id, {}).get("down", 0)) > 0): ws.append(w)
	var left: Array = ws.filter(func(w): return w.id != last_final)
	if left.is_empty(): left = ws
	return left[rng.randi() % left.size()]

## 깊은 층에서 적·보스 체력에 곱하는 값
func deep_hp() -> float:
	return 1.0 + (C.RUSH.hp if rush else C.DEEPER.hp) * deep_n

## 아직 안 나온 세계 중에서 무작위로 n 곳 (다 나왔으면 처음부터 다시)
func roll_zones(n: int) -> Array:
	var ws: Array = Content.worlds().filter(func(w): return not seen_worlds.has(w.id))
	if ws.is_empty():
		seen_worlds.clear()
		ws = Content.worlds()
	var o: Array = []
	while o.size() < n and not ws.is_empty(): o.append(ws.pop_at(rng.randi() % ws.size()))
	return o

## 보스 러시: 맵은 니힐 맵으로 고정하고, 세계와 상관없이 중간보스 하나·구역 보스 하나를 무작위로 (한 판에 같은 보스는 한 번).
## 중간보스와 싸우는 동안 world 는 그 중간보스의 세계, 구역 보스 차례가 되면 구역 보스의 세계로 바꾼다 (패턴이 쓰는 세계 정보)
func _rush_pick() -> void:
	var mids: Array = []
	var zbs: Array = []
	for w in Content.worlds():
		var ms = w.get("midbosses")
		if ms != null:
			for i in ms.size():
				if not rush_used.has(ms[i].id): mids.append([w, i])
		for d in Content.zone_bosses(w):
			if not rush_used.has(d.id): zbs.append([w, d])
	if mids.is_empty() or zbs.is_empty():
		rush_used.clear()
		_rush_pick()
		return
	var m: Array = mids[rng.randi() % mids.size()]
	var z: Array = zbs[rng.randi() % zbs.size()]
	world = m[0]; rush_mid = m[1]
	rush_zw = z[0]; zone_boss = z[1]
	rush_used[m[0].midbosses[m[1]].id] = true
	rush_used[zone_boss.id] = true
	run_worlds[m[0].id] = true
	run_worlds[rush_zw.id] = true

## 이번 구역의 보스를 고른다. 세계에 구역 보스가 여럿이면 무작위 (확정). 혼자 할 때는 내 캐릭터였던 보스(캐릭터의 boss_of)는 빠진다. 코옵에서는 빠지지 않는다
func pick_zone_boss() -> void:
	var cands: Array = Content.zone_bosses(world)
	if players.size() == 1 and not rush:
		var mine = players[0].def.get("boss_of")
		if mine != null and mine != "":
			var left: Array = cands.filter(func(d): return d.id != mine)
			if not left.is_empty(): cands = left
	if deep_n > 0:
		var fresh: Array = cands.filter(func(d): return not met_bosses.has(d.id))
		if not fresh.is_empty(): cands = fresh
	zone_boss = cands[0] if cands.size() == 1 else cands[rng.randi() % cands.size()]
	met_bosses[zone_boss.id] = true

## 이 보스에 지금 더할 패턴 겹 수 (구역이 깊을수록 늘어난다. cfg LAYERS)
func layer_n(e: Foe) -> int:
	var ls = e.def.get("layers")
	if ls == null or ls.is_empty() or e.def.has("dims") or not duel.is_empty(): return 0
	var n: int
	if layer_force >= 0: n = layer_force
	else:
		var tbl: Array = C.LAYERS.mid if e.def.get("mid", false) else C.LAYERS.zone
		n = tbl[clampi(zone, 0, tbl.size() - 1)]
	return mini(n, ls.size())

## 이 보스의 패턴을 심도가 몇 번 비트는가: 0 없음, 1 강화 1, 2 강화 1과 2 (cfg DEEP). 구역 보스만. 중간보스·히든 보스·니힐은 0.
## 게스트의 보기용 코드(draw)도 같은 값을 얻는다 (심도는 양쪽이 같다)
func deep(e) -> int:
	if e == null or is_final or e.def.get("mid", false) or e.def.has("dims"): return 0
	if deep_force >= 0: return deep_force
	var n := 0
	for d in C.DEEP:
		if depth >= d: n += 1
	if deep_n > 0: n = maxi(n, C.DEEPER.twist.filter(func(v): return deep_n >= v).size())
	return n

func _enter_zone() -> void:
	spawner = null
	wave_t = 0.5
	phase = "intro"
	pt = 0.0
	for p in players:
		p.ward = int(p.up.get("ward", 0))
		p.flaw_n = 0
		p.flaw_hit = false
	Envs.enter(self)
	emit("zoneStart", world)

func _update_director() -> void:
	pt += dt
	if dead and phase != "dying":
		phase = "dying"; pt = 0.0
	match phase:
		"intro":
			if pt > C.INTRO_TIME:
				if queue.size() > 0: phase = "waves"
				elif rush and not is_final and test_mid < 0:
					# 보스 러시: 웨이브 없이 중간보스, 강화, 구역 보스 차례
					mid_done = true
					var rm = world.get("midbosses")
					if rm != null and not rm.is_empty():
						phase = "midwarn"
						emit("midWarn")
						out.append(["mw"])
					else:
						phase = "warn"
						emit("bossWarn")
						out.append(["w"])
				elif test_mid >= 0:
					spawn_boss(test_mid)
					phase = "mid"
				else:
					spawn_boss()
					phase = "boss"
				pt = 0.0
		"waves":
			if spawner != null:
				var s: Dictionary = spawner
				s.t += dt
				while s.i < s.u.size() and s.u[s.i].t <= s.t:
					_spawn_unit(s, s.u[s.i])
					s.i += 1
				if s.i >= s.u.size():
					spawner = null
					wave_t = 4.2
					flaw_w = true
			else:
				wave_t -= dt
				if flaw_w and foes_clear():
					flaw_w = false
					_flaw(1)
				# 화면이 비면 다음 웨이브를 당겨 온다
				# 구역 중간 강화: 정해진 수의 웨이브가 끝나고 화면이 비면 한 번 고른다
				if not mid_done and queue.size() <= C.WAVES_PER_ZONE - C.PICK.mid_after and foes_clear() and wave_t < 3.4:
					mid_done = true
					clear_all()
					# 중간보스가 있는 세계면 먼저 중간보스, 쓰러뜨린 뒤에 강화를 고른다
					var mids = world.get("midbosses")
					if mids != null and not mids.is_empty():
						phase = "midwarn"; pt = 0.0
						emit("midWarn")
						out.append(["mw"])
					else:
						_end("midPick")
					return
				if wave_t <= 0.0 or (foes_clear() and wave_t < 3.4):
					if queue.size() > 0:
						spawner = {"u": Waves.units(queue.pop_front(), rng, zone), "i": 0, "t": 0.0, "ids": {}}
					elif foes_clear() or wave_t < -5.0:
						phase = "warn"; pt = 0.0
						emit("bossWarn")
						out.append(["w"])
		"midwarn":
			if pt > C.MIDBOSS.warn:
				var mids: Array = world.midbosses
				spawn_boss(rush_mid if rush and rush_mid >= 0 and not is_final else rng.randi() % mids.size())
				phase = "mid"; pt = 0.0
		"mid":
			if boss == null and test_tb:
				phase = "clear"; pt = 0.0
				emit("zoneClear")
			elif boss == null:
				phase = "waves"; pt = 0.0
				clear_all()
				if rush:   # 보스를 쓰러뜨릴 때마다 체력을 최대까지
					lives = max_lives
					out.append(["hl", lives])
				_end("midPick")
		"warn":
			if pt > 1.8:
				if rush and not is_final and rush_zw != null: world = rush_zw
				spawn_boss()
				phase = "boss"; pt = 0.0
		"boss":
			if boss == null:
				phase = "clear"; pt = 0.0
				# 보스를 쓰러뜨리면 체력을 최대까지 회복 (확정). 더 깊은 균열에서는 하나만, 최종보스 층 뒤와 보스 러시에서는 최대까지
				lives = max_lives if deep_n == 0 or is_final or rush else mini(max_lives, lives + 1)
				emit("zoneClear")
				out.append(["c", lives])
		"clear":
			if pt > 2.2: _end("test" if test_tb else "won" if is_final and deep_n == 0 else "zoneClear")
		"dying":
			if pt > 1.5: _end("lost")

## 콘솔 /tb: 웨이브 없이 그 보스와 바로 싸운다. zone_n 은 1부터 (C.ZONES + 1 이면 최종 구역).
## 그 구역의 보스 앞까지 골랐을 강화 수만큼 무작위로 골라 준다 (구역마다 두 번: 중간·끝. 구역 보스는 그 구역 중간 것까지)
func setup_test_battle(def: Dictionary, w, mid_i: int, zone_n: int, ups := true) -> void:
	test_tb = true
	test_mid = mid_i
	for e in foes: e.dead = true
	foes.clear()
	boss = null
	polar = 0
	clear_all()
	zone = clampi(zone_n, 1, C.ZONES + 1) - 1
	is_final = zone >= C.ZONES
	diff = 1.0 + zone * C.DIFF_SCALE
	world = w
	seen_worlds = {w.id: true}
	run_worlds = {w.id: true}
	if mid_i < 0: zone_boss = def
	var picks: int = (zone * 2 + (1 if mid_i < 0 and not is_final else 0)) if ups else 0
	for k in picks:
		for p in players:
			var offer: Array = roll_upgrades(p, 3)
			if not offer.is_empty(): apply_upgrade(p, offer[rng.randi() % offer.size()].id)
		pick_n += 1
	queue = []
	spawner = null
	mid_done = true
	_enter_zone()
	out.append(["z", zone, world.id, zone_boss.id if not zone_boss.is_empty() else ""])

## 결과 화면 기록: 사람마다 st 에 스침 수를 더한 사전
func stats() -> Array:
	if not _final_stats.is_empty(): return _final_stats
	var r := []
	for p in players:
		var d: Dictionary = p.st.duplicate()
		d.graze = p.graze_n
		d.tl = p.tl + [int(p.st.dmg_b + p.st.dmg_f)]
		r.append(d)
	return r

func set_stats(a: Array) -> void:
	_final_stats = a
	for i in min(a.size(), players.size()):
		players[i].st = a[i].duplicate()
		players[i].st.erase("graze")
		players[i].st.erase("tl")
		players[i].tl = a[i].get("tl", [])
		players[i].graze_n = int(a[i].get("graze", players[i].graze_n))

func _end(result: String) -> void:
	ended = result
	if not duel.is_empty():
		duel.res = {"dmg": 1.0 - clampf(boss.hp / boss.mx, 0.0, 1.0) if boss else 1.0, "t": minf(duel.t, C.DUEL.time), "down": result == "test"}
		out.append(["e", result, score, stats(), duel.res])
		return
	out.append(["e", result, score, stats()])

## 강화를 고른 뒤 다음 구역으로 (호스트). to: 갈림길에서 고른 히든 세계 id (최종 구역으로 갈 때만). way: 다음 일반 구역으로 고른 세계 id
func next_zone(to := "", way := "") -> void:
	_heir()
	if to != "": route = to
	zone_to = way
	pick_n += 1
	if deep_on:
		_deep_layer(deep_n + 1)
		zone = C.ZONES if deep_is_final(deep_n) else C.ZONES - 1
	else: zone += 1
	bul.clear(); shots.clear(); beams.clear(); _bul_by_id.clear()
	ended = ""
	begin_zone()

## 최종보스를 쓰러뜨리고 더 이어 간다: 모두가 그 보스의 카드를 받는다 (content/loot.gd FT). 구역이 넘어가기 직전에 양쪽에서 각자 부른다
func _heir() -> void:
	if not is_final or zone_boss.is_empty(): return
	for p in players:
		var u = heir_of(p)
		if u == null: continue
		p.up[u.id] = 1
		p.picked.append(u.name)
		u.apply.call(self, p, 1)
		emit("heir", u, p)

## 지금 최종보스를 쓰러뜨리면 받을 카드. 이미 가졌거나 없으면 null
func heir_of(p: Player):
	if not is_final or zone_boss.is_empty(): return null
	for u in p.upgrades:
		if u.get("heir", false) and u.loot == zone_boss.id and can_pick(p, u): return u
	return null

## 출발 카드를 모두 골랐다: 첫 구역을 시작한다 (호스트)
func resume_start() -> void:
	pick_n += 1
	ended = ""
	out.append(["sc"])

## 구역 중간 강화를 고른 뒤 이어 간다 (호스트).
func resume_mid() -> void:
	pick_n += 1
	ended = ""
	wave_t = 1.0
	out.append(["m"])

# ══ 플레이어
func _update_player(p: Player, ctrl: Dictionary) -> void:
	if p.gone: return
	var st: Dictionary = p.def.stats
	var mvx := 0.0
	p.inv = max(0.0, p.inv - dt)
	p.contact_t = max(0.0, p.contact_t - dt)
	var dr: float = dt * (C.ENV.pad.rate if p.env_dash > 0.0 else 1.0)
	# 두 걸음: 첫 대시가 다 찬 뒤에 하나를 더 모은다
	if p.mods.dash_two > 0.0 and p.dash_cd <= 0.0 and p.dash_two == 0:
		p.dash_two_t -= dr
		if p.dash_two_t <= 0.0: p.dash_two = 1
	p.dash_cd = max(0.0, p.dash_cd - dr)
	p.heat_t = maxf(0.0, p.heat_t - dt)
	if p.local and not dead:
		var px := p.x
		_ctrl_zone(p)
		if p.dash_t > 0.0:
			p.dash_t -= dt
			var pos := _dash_pos(p)
			p.x = pos.x; p.y = pos.y
			_dash_tick(p)
			if p.dash_t <= 0.0:
				p.inv = max(p.inv, C.DASH.inv_after)
				p.contact_t = C.DASH.contact_after
		else:
			# 키보드 대각선과 조이스틱: 길이가 1을 넘지 않게
			var mv := Vector2(ctrl.ax, ctrl.ay).limit_length(1.0)
			var ax: float = mv.x
			var ay: float = mv.y
			var foc: bool = ctrl.focus and not p.deny_focus
			var sp: float = (st.focus_speed if foc else st.speed) * p.zone_sp * p.kit_sp * p.mods.spd * p.cm.slow
			var icy: float = maxf(ice, p.env_ice)
			if icy > 0.0:
				# 얼음 바닥: 원하는 속도로 천천히 따라가 미끄러진다. 저속(집중) 중에는 잘 멈춘다
				var want: Vector2 = Vector2(ax, ay) * sp + ctrl.drag * p.zone_sp / dt
				var grip: float = lerp(30.0, C.ICE.grip_focus if foc else C.ICE.grip, icy)
				p.vel = p.vel.lerp(want, min(1.0, dt * grip))
				p.x = clamp(p.x + p.vel.x * dt, 8.0, W - 8.0)
				p.y = clamp(p.y + p.vel.y * dt, 20.0, floor_y() - C.SPRITE_H * 0.45)
			else:
				# 키보드는 속도로, 드래그는 손가락이 움직인 만큼 그대로 옮긴다
				p.vel = Vector2(ax, ay) * sp
				p.x = clamp(p.x + ax * sp * dt + ctrl.drag.x * p.zone_sp, 8.0, W - 8.0)
				p.y = clamp(p.y + ay * sp * dt + ctrl.drag.y * p.zone_sp, 20.0, floor_y() - C.SPRITE_H * 0.45)
			if p.zone_push != Vector2.ZERO:
				p.x = clamp(p.x + p.zone_push.x * dt, 8.0, W - 8.0)
				p.y = clamp(p.y + p.zone_push.y * dt, 20.0, floor_y() - C.SPRITE_H * 0.45)
			if ctrl.dash and p.dash_cd <= 0.0:
				if p.deny_dash:
					if p.deny_t <= 0.0: emit("deny", p)
					p.deny_t = 0.4
				else: _start_dash(p, ctrl.dash_dir)
		mvx = (p.x - px) / dt
		p.focus_in = ctrl.focus and not p.deny_focus and p.dash_t <= 0.0
		if ctrl.burst and (p.gauge >= 100.0 or god) and phase != "clear":
			if auth: do_burst(p)
			else: req.append(["burst"])
	elif not p.local:
		# 다른 플레이어: 받은 위치로 부드럽게 따라간다
		var px2 := p.x
		p.x = lerp(p.x, p.tx, min(1.0, dt * 25.0))
		p.y = lerp(p.y, p.ty, min(1.0, dt * 25.0))
		mvx = (p.x - px2) / dt
		if p.dash_t > 0.0:
			p.dash_t -= dt
			_dash_tick(p)
	p.firing = p.dash_t <= 0.0
	p.focus = lerp(p.focus, 1.0 if p.focus_in else 0.0, min(1.0, dt * 10.0))
	if p.dash_t > 0.0 and p.dash_kind != "teleport":
		p.trail.push_front(Vector2(p.x, p.y))
		if p.trail.size() > 6: p.trail.pop_back()
	elif p.trail.size() > 0: p.trail.pop_back()
	if not dead:
		p.def.update(self, p, dt)
		Relics.update(self, p, dt)
	_animate(p, mvx)

## 진행도 0~1 (대시가 시작되면 0, 끝나면 1)
## 조작 금지 구역(Beam.deny): 판정점이 켜진 구역 안에 있으면 대시·저속을 막고 이동 속도를 바꾼다.
## 구역은 광선으로 양쪽에 똑같이 있으므로 각자 자기 기체만 따진다
func _ctrl_zone(p: Player) -> void:
	p.deny_dash = false
	p.deny_focus = false
	p.zone_sp = 1.0
	p.zone_push = Vector2.ZERO
	p.deny_t = max(0.0, p.deny_t - dt)
	for b in beams:
		if b.dead or b.deny == "" or b.t < b.warn: continue
		var dx: float = p.x - b.x
		var dy: float = p.y - b.y
		var along: float = dx * cos(b.ang) + dy * sin(b.ang)
		var side: float = abs(-dx * sin(b.ang) + dy * cos(b.ang))
		if along < 0.0 or along > b.len or side > b.width / 2.0: continue
		if b.deny == "dash": p.deny_dash = true
		elif b.deny == "focus": p.deny_focus = true
		elif b.deny == "wind": if p.y > b.near: p.zone_push += Vector2.from_angle(b.pa) * b.push
		elif b.deny == "pull":
			var dv := Vector2(b.to.x - p.x, b.to.y - p.y)
			if dv.length() > maxf(4.0, b.near): p.zone_push += dv.normalized() * b.push * (clampf((dv.length() - b.near) / 12.0, 0.0, 1.0) if b.near > 0.0 else 1.0)
		if b.nodash: p.deny_dash = true
		# 1 보다 작으면 느려지는 구역(발레리의 서행 칙령)
		p.zone_sp = minf(p.zone_sp, b.speed) if b.speed < 1.0 else maxf(p.zone_sp, b.speed)
	p.zone_push.x += env_wind
	for z in env_pull:
		var pv: Vector2 = z[0] - Vector2(p.x, p.y)
		if pv.length() < z[1] and pv.length() > 5.0: p.zone_push += pv.normalized() * z[2]
	Envs.ctrl(self, p)
	_frost_step(p)

## 서리 누적 (보스의 frost 페이즈, 로키): 가만히 있으면 몸에 서리가 쌓여 느려지고, 움직이면 녹는다. 대시하면 한 번에 많이 털린다.
## 각자 자기 기체만 따진다 (이동은 각자 계산하므로 통신이 필요 없다)
func _frost_step(p: Player) -> void:
	var q := Vector2(p.x, p.y)
	var mv: float = (q - p.frost_q).length() / maxf(dt, 0.001) - p.zone_push.length()
	p.frost_q = q
	if frost <= 0.0:
		p.frost = 0.0
		return
	if p.dash_t > 0.0: p.frost -= dt * C.FROST.dash
	elif mv < C.FROST.still: p.frost += dt / C.FROST.fill * frost
	else: p.frost -= dt / C.FROST.melt
	p.frost = clampf(p.frost, 0.0, 1.0)
	p.zone_sp *= 1.0 - C.FROST.slow * p.frost

func dash_k(p: Player) -> float:
	return clamp(1.0 - max(0.0, p.dash_t) / p.dash_time, 0.0, 1.0)

## 대시 방식에 따른 지금 위치. teleport 는 처음 절반은 출발점에서 사라져 있다가 도착점에 나타난다
func _dash_pos(p: Player) -> Vector2:
	return dash_at(p, dash_k(p))

## 진행도 k 일 때의 대시 위치 (콘텐츠가 대시 경로를 따라 판정할 때 쓴다)
func dash_at(p: Player, k: float) -> Vector2:
	match p.dash_kind:
		"teleport": return p.dash_from if k < 0.5 else p.dash_to
		"leap": return p.dash_from.lerp(p.dash_to, k)
	return p.dash_from.lerp(p.dash_to, 1.0 - (1.0 - k) * (1.0 - k))

## 대시하는 동안 매 프레임: 도약 높이, 캐릭터의 dash_tick, 끝나는 순간의 on_dash_end
func _dash_tick(p: Player) -> void:
	var k := dash_k(p)
	p.hop = sin(k * PI) * C.LEAP_H if p.dash_kind == "leap" else 0.0
	if p.def.has_method("dash_tick"): p.def.dash_tick(self, p, k)
	if p.dash_t <= 0.0:
		p.hop = 0.0
		if p.mods.mom > 0.0: p.mom_t = p.mods.mom_t
		Relics.dash_end(self, p)
		if p.def.has_method("on_dash_end"): p.def.on_dash_end(self, p)

func _dash_setup(p: Player) -> void:
	var dd: Dictionary = p.def.get("dash") if p.def.get("dash") is Dictionary else {}
	p.dash_kind = dd.get("kind", "charge")
	p.dash_time = dd.get("time", C.DASH_KIND.get(p.dash_kind, C.DASH.time))
	p.dash_t = p.dash_time

## 캐릭터가 거는 추가 대시 (자기 기체에서만 부른다): 대기 시간을 쓰지 않고 dir 로 대시한다. 상대에게는 보통 대시처럼 전해진다
func extra_dash(p: Player, dir: Vector2) -> void:
	if p.local and not dead and not p.gone: _start_dash(p, dir, true)

## 대시를 다시 쓰기까지의 초
func dash_wait(p: Player) -> float:
	return C.DASH.cd * p.mods.dash_cd * p.cm.dash_cd * (p.mods.dash_two if p.mods.dash_two > 0.0 else 1.0)

## free 면 대기 시간을 건드리지 않는다 (extra_dash)
func _start_dash(p: Player, dir: Vector2, free := false) -> void:
	if dir == Vector2.ZERO: dir = Vector2.UP     # 방향 입력이 없으면 위로
	dir = dir.normalized()
	_dash_setup(p)
	p.dodge_n = 0
	if not free:
		if p.dash_two > 0:   # 두 걸음: 모아 둔 것을 쓰고, 첫 대시는 남긴다
			p.dash_two = 0
			p.dash_two_t = dash_wait(p)
		else: p.dash_cd = dash_wait(p)
	p.dash_from = Vector2(p.x, p.y)
	p.dash_to = Vector2(clamp(p.x + dir.x * C.DASH.dist, 8.0, W - 8.0), clamp(p.y + dir.y * C.DASH.dist, 20.0, floor_y() - C.SPRITE_H * 0.45))
	# 캐릭터가 도착점을 바꿀 수 있다 (강화). 바뀐 도착점은 상대에게도 그대로 간다
	if p.def.has_method("dash_target"):
		var t2: Vector2 = p.def.dash_target(self, p, p.dash_to)
		p.dash_to = Vector2(clamp(t2.x, 8.0, W - 8.0), clamp(t2.y, 20.0, floor_y() - C.SPRITE_H * 0.45))
	if auth: out.append(["d", p.idx, p.dash_from.x, p.dash_from.y, p.dash_to.x, p.dash_to.y])
	else: req.append(["dash", p.dash_from.x, p.dash_from.y, p.dash_to.x, p.dash_to.y])
	p.def.on_dash(self, p)
	emit("dash", p)

## 다른 쪽에서 일어난 대시를 이쪽에도 반영한다.
func remote_dash(idx: int, fx_: float, fy: float, tx: float, ty: float) -> void:
	var p: Player = players[idx]
	_dash_setup(p)
	p.dash_from = Vector2(fx_, fy)
	p.dash_to = Vector2(tx, ty)
	p.def.on_dash(self, p)
	emit("dash", p)
	if auth: out.append(["d", idx, fx_, fy, tx, ty])

func do_burst(p: Player) -> void:
	if p.gauge < 100.0 and not god: return
	p.gauge = 0.0
	p.inv = max(p.inv, 3.0)
	burst_anim(p)
	var prev_who := _clr_who
	_clr_who = p.idx
	_skin_mark(p)
	p.def.burst(self, p)
	_clr_who = prev_who
	if p.mods.heat > 0.0: p.heat_t = C.COND.heat
	emit("burst", p)
	out.append(["u", p.idx])

func _animate(p: Player, mvx: float) -> void:
	var an: Dictionary = A.chars[p.look].sheet.meta.animations
	if p.anim == "burst":
		# 버스트 모션은 끝까지 보여 준 뒤 대기로 (그동안 기울임은 쉰다)
		p.anim_t += dt
		if p.anim_t * an.burst.fps >= an.burst.frames.size():
			p.anim = "idle"; p.anim_t = 0.0; p.dir = 0
		return
	var want := -1 if mvx < -18.0 else (1 if mvx > 18.0 else 0)
	if want != 0:
		p.dir = want
		p.dir_hold = 0.1
	else:
		p.dir_hold -= dt
		if p.dir_hold <= 0.0: p.dir = 0
	var side := "left" if p.dir < 0 else "right"
	if p.dir != 0 and p.anim != side and p.anim != side + "In":
		p.anim = side + "In"; p.anim_t = 0.0
	if p.dir == 0 and p.anim in ["left", "leftIn", "right", "rightIn"]:
		p.anim = p.anim.replace("In", "") + "Out"; p.anim_t = 0.0
	p.anim_t += dt
	if p.anim.ends_with("In") or p.anim.ends_with("Out"):
		var a: Dictionary = an[p.anim.replace("Out", "In")]
		if p.anim_t * a.fps >= a.frames.size():
			p.anim = p.anim.replace("In", "") if p.anim.ends_with("In") else "idle"
			p.anim_t = 0.0

## 버스트 모션 (시트에 burst 가 있는 캐릭터만)
func burst_anim(p: Player) -> void:
	if A.chars[p.look].sheet.meta.animations.has("burst"):
		p.anim = "burst"; p.anim_t = 0.0

## 보스가 지금 보여 줄 모션 이름. 시트에 있으면 상태·페이즈에 맞는 모션을, 없으면 idle/attack 을 쓴다.
##   shift: 페이즈 전환(무적) 동안 반복 / down: 쓰러질 때 한 번, 마지막 칸에서 멈춤 /
##   attack2, attack3…: 그 페이즈(2, 3…)의 공격 모션. 1페이즈와 그 밖은 attack
func boss_anim(e: Foe) -> String:
	var an: Dictionary = A.bosses[e.def.id].sheet.meta.animations
	if e.state == "shift" and an.has("shift"): return "shift"
	if (e.state == "down" or e.state == "leave") and an.has("down"): return "down"
	if e.anim == "attack":
		if e.anim_mo != "" and an.has(e.anim_mo): return e.anim_mo
		var k := "attack%d" % (e.phase + 1)
		return k if e.phase > 0 and an.has(k) else "attack"
	return "idle"

## 보스 시트에서 지금 그릴 칸
func boss_frame(e: Foe) -> int:
	var name := boss_anim(e)
	var a: Dictionary = A.bosses[e.def.id].sheet.meta.animations[name]
	var n: int = a.frames.size()
	if name == "down" or name == "shift":
		var i := int(e.st * a.fps)
		if e.state == "leave": i = n - 1   # 물러날 때는 쓰러진 자세 그대로
		return int(a.frames[mini(i, n - 1) if name == "down" else i % n])
	return int(a.frames[int(e.anim_t * a.fps) % n])

func player_frame(p: Player) -> int:
	var an: Dictionary = A.chars[p.look].sheet.meta.animations
	var rev: bool = p.anim.ends_with("Out")
	var a: Dictionary = an[p.anim.replace("Out", "In") if rev else p.anim]
	var n: int = a.frames.size()
	var i := int(p.anim_t * a.fps)
	i = i % n if a.loop else min(i, n - 1)
	return int(a.frames[n - 1 - i if rev else i])

## (x, y)에서 가장 가까운 플레이어.
func target_for(x: float, y: float) -> Player:
	var best: Player = players[0]
	var bd := 1e9
	# 미끼가 있으면 적은 가장 가까운 미끼를 노린다 (미끼는 위치만 가진 가짜 기체)
	for dc in decoys:
		var dd := Vector2(dc.x - x, dc.y - y).length_squared()
		if dd < bd:
			bd = dd
			var fp := Player.new()
			fp.x = dc.x; fp.y = dc.y; fp.idx = -1
			best = fp
	if bd < 1e9: return best
	for p in players:
		if p.gone: continue
		var d := Vector2(p.x - x, p.y - y).length_squared()
		if d < bd:
			bd = d
			best = p
	return best

# ══ 적
## 무리(spawner)의 적 하나 u 를 낸다 (content/waves.gd 의 units)
func _spawn_unit(s: Dictionary, u: Dictionary) -> void:
	if u.has("lane"):
		beam(u.x, u.y, -PI / 2.0, {"warn": u.lane, "life": 0.0, "width": 16.0, "color": "ff9a5a", "noflash": true})
		return
	var v: Dictionary = u.v.duplicate()
	v.m = u.m
	var x: float = u.x
	var y: float = u.y
	if u.has("from"):   # 이 적의 자리에서 나온다. 이미 쓰러졌으면 나오지 않는다
		var src = foe_by(s.ids.get(u.from, 0))
		if src == null: return
		x = src.x; y = src.y
		efx("efx-gather-" + efx_col(Color(world.bg[3])), x, y, {"sc": 0.7})
	if u.has("lead"): v.l = s.ids.get(u.lead, 0)
	if u.m in ["post", "line", "zig", "swoop"]:
		if not v.has("x0") or u.has("from"): v.x0 = x
		if not v.has("y0") or u.has("from"): v.y0 = y
	var e := spawn_enemy(u.e, x, y, "wv", "", false)
	e.v = {"wv": v}
	if u.has("hpk"):
		e.hp *= u.hpk; e.mx = e.hp
	if u.get("prize", false): e.v.prize = true
	s.ids[u.i] = e.id
	announce_enemy(e)

## 살아 있는 적 (없으면 null)
func foe_by(id: int) -> Foe:
	var e: Foe = _foe_by_id.get(id)
	return null if e == null or e.dead else e

## 화면에 남은 적이 없나 (구역 환경 기믹의 물건은 세지 않는다)
func foes_clear() -> bool:
	for e in foes:
		if not e.dead and not e.def.get("env", false): return false
	return true

## 새 적을 게스트에게 알린다. 위치를 다 정한 뒤에 부른다.
func announce_enemy(e: Foe) -> void:
	out.append(["f", e.id, e.wid, e.key, e.x, e.y])

## 아직 남아 있는 플레이어 수. 상대가 나간 뒤에는 적 체력을 혼자 할 때 기준으로 만든다.
func _present() -> int:
	var n := 0
	for p in players:
		if not p.gone: n += 1
	return n

## 일반 적 하나. key 는 지금 세계의 enemies 칸 이름.
func spawn_enemy(key: String, x: float, y: float, move: String, wid := "", tell := true) -> Foe:
	var w = world if wid == "" else Content.world(wid)
	var e := Foe.new()
	_fid += 1
	e.id = _fid
	e.key = key
	e.def = Envs.FOES[key] if Envs.FOES.has(key) else w.enemies[key]
	e.x = x; e.y = y; e.tx = x; e.ty = y
	e.hp = e.def.hp * (1.0 + zone * C.ZONE_HP_SCALE) * deep_hp() * (C.COOP.foe_hp if _present() > 1 else 1.0)
	e.mx = e.hp
	e.r = e.def.r
	e.nohome = e.def.get("nohome", false) or (e.def.get("env", false) and boss != null)   # 정의에 nohome: 돌진형 졸개·덫 (유도 공격이 노리지 않고, 소환 제한도 받지 않는다)
	e.move = move
	foes.append(e)
	_foe_by_id[e.id] = e
	e.wid = w.id
	if tell: announce_enemy(e)
	return e

## 구역 보스를 부른다. mid 가 0 이상이면 그 세계의 중간보스(world.midbosses[mid])
## 보스를 부른다. mid >= 0 이면 그 번호의 중간보스, 아니면 이번 구역 보스(zdef 를 주면 그 정의)
func spawn_boss(mid := -1, zdef: Dictionary = {}) -> void:
	if mid < 0 and zdef.is_empty():
		if zone_boss.is_empty() or not Content.zone_bosses(world).has(zone_boss): pick_zone_boss()
		zdef = zone_boss
	var def: Dictionary = world.midbosses[mid] if mid >= 0 else zdef
	var e := Foe.new()
	_fid += 1
	e.id = _fid
	e.def = def
	e.boss = true
	e.x = W / 2; e.y = -40.0
	var base: float = def.hp if def.has("hp") else Array(def.phase_t).reduce(func(a, b): return a + b, 0.0) * C.BOSS_REF_DPS
	e.hp = base * (1.0 + zone * C.BOSS_HP_SCALE) * deep_hp() * (C.COOP.boss_hp if _present() > 1 else 1.0) * (C.MIDBOSS.hp_k if mid >= 0 else 1.0)
	e.hp *= dep.mid_hp if mid >= 0 else dep.boss_hp
	if not duel.is_empty(): e.hp = C.DUEL.hp
	e.mx = e.hp
	# 보스 연습: 고른 페이즈의 체력에서 시작한다 (싸움이 시작되면 그 페이즈로 넘어간다)
	if test_tb and practice_phase > 0:
		var pm := phase_marks(def)
		e.hp = e.mx * (1.0 - pm[clampi(practice_phase, 0, pm.size() - 1)]) - 0.01
	e.r = def.r
	e.state = "enter"
	# 최종보스: 페이즈 2부터 열 차원을 미리 무작위로 고른다 (같은 세계는 한 번만).
	# 이번 판에 이미 지나온(격파한) 세계는 고르지 않는다. 코옵은 호스트가 골라 'B' 사건으로 보낸다
	if def.has("dims"):
		var ws: Array = Content.worlds().map(func(w): return w.id).filter(func(id): return not run_worlds.has(id))
		if ws.size() < def.dims: ws = Content.worlds().map(func(w): return w.id)   # 세계가 모자라면 (시험 등) 전부에서
		for i in range(ws.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t = ws[i]; ws[i] = ws[j]; ws[j] = t
		e.dims = ws.slice(0, def.dims)
		if def.has("dim_tail"): e.dims.append(def.dim_tail.call(rng))   # 마지막 페이즈에 처음 열릴 하늘
		# 메아리로 불러낼 보스는 순서 없이 무작위 (같은 보스가 바로 이어 나오지는 않게). 게스트도 같은 그림을 그리도록 'B' 로 보낸다
		e.eord = def.echo_order.call(rng) if def.has("echo_order") else []
	dim_id = ""
	foes.append(e)
	_foe_by_id[e.id] = e
	boss = e
	out.append(["B", e.id, world.id, e.mx, e.dims, mid, def.id, e.eord])
	for p in players: p.flaw_hit = false   # 무결: 보스전은 따로 센다
	emit("bossSpawn", e)

func _move_enemy(e: Foe) -> bool:
	match e.move:
		"wv": return WaveMove.step(self, e)   # 웨이브 배치의 움직임
		"drift":      # 흔들리며 아래로 지나간다
			e.y += e.v.sp * dt
			e.x = e.v.bx + sin(e.t * 1.5 + e.v.ph) * 10.0
			return e.y > H + 24.0
		"dive":       # 내려와 자리를 잡고 버티다 위로 빠진다
			if e.t < 1.0: e.y = lerp(-16.0, float(e.v.ty), 1.0 - pow(1.0 - e.t, 3.0))
			elif e.t < 1.0 + e.v.stay: e.y = e.v.ty + sin((e.t - 1.0) * 2.0) * 3.0
			else: e.y -= (e.t - 1.0 - e.v.stay) * 90.0 * dt
			return e.t > 2.0 and e.y < -24.0
		"sweep":      # 옆에서 들어와 가로질러 간다
			e.x += e.v.dir * 62.0 * dt
			e.y = e.v.by + sin(e.t * 2.0) * 12.0
			return e.t > 1.0 and (e.x < -20.0 or e.x > W + 20.0)
		"hold":       # 제자리에 떠 있다 (보스가 부른 졸개)
			e.y = e.v.get("by", e.y) + sin(e.t * 2.0) * 2.0
			return boss == null or e.t > e.v.get("life", 30.0)
	return false

func _update_boss(e: Foe) -> void:
	e.st += dt
	var n: int = e.def.phases.size()
	# 기본 위치: 좌우로 천천히 흔들린다. 패턴이 e.v.pos(Vector2)를 두면 그 자리로 간다.
	var bx: float = W / 2 + sin((e.t - 1.5) * 0.55) * 64.0 * clamp((e.t - 1.5) / 2.0, 0.0, 1.0)
	var by: float = 84.0 + sin(e.t * 0.9) * 6.0
	match e.state:
		"enter":
			var k: float = min(1.0, e.st / C.BOSS.enter)
			e.x = W / 2
			e.y = lerp(-40.0, 84.0, 1.0 - pow(1.0 - k, 3.0))
			if e.st >= C.BOSS.enter: _boss_state(e, "fight")
		"fight" when not duel.is_empty(): Duel.step(self, e)
		"fight":
			var tgt := Vector2(bx, by)
			if e.v.has("pos"): tgt = e.v.pos
			var spd: float = e.v.get("move_k", 3.0)
			e.x = lerp(e.x, tgt.x, min(1.0, dt * spd))
			e.y = lerp(e.y, tgt.y, min(1.0, dt * spd))
			# 체력 구간이 바뀌면 무적이 되어 다음 패턴을 준비한다
			var idx := phase_at(e.def, 1.0 - e.hp / e.mx)
			if idx != e.phase:
				e.phase = idx
				_boss_state(e, "shift")
				clear_all()
				for b in beams: b.dead = true
				emit("bossShift", e, idx)
				out.append(["bp", idx])
			elif not dead:
				e.pt += dt
				e.def.phases[e.phase].call(self, e)
				# 구역이 깊으면 더하는 패턴 겹 (보스 정의 "layers"). 겹은 자기 타이머 이름(e.cd)을 따로 쓰고 e.v.pos 는 건드리지 않는다
				var ln := layer_n(e)
				for li in ln: e.def.layers[li].call(self, e)
		"shift":
			e.x = lerp(e.x, W / 2, min(1.0, dt * 3.0))
			e.y = lerp(e.y, 84.0, min(1.0, dt * 3.0))
			# 전환(무적) 동안에도 움직여야 하는 졸개가 있으면 (보스 정의 "shift_step". 예: 스카디 늑대가 빠져나감)
			if e.def.has("shift_step"): e.def.shift_step.call(self, e)
			if e.st >= C.BOSS.shift:
				e.pt = 0.0; e.cd = {}; e.v = {}
				_boss_state(e, "fight")
		"down":
			e.y += sin(e.t * 30.0) * 0.3
			# 화면 밖·가장자리에서 쓰러졌으면(시험 명령 등) 쓰러지는 모습이 보이게 화면 안으로 끌어온다
			e.x = lerp(e.x, clampf(e.x, 40.0, W - 40.0), min(1.0, dt * 4.0))
			e.y = lerp(e.y, clampf(e.y, 50.0, H * 0.5), min(1.0, dt * 4.0))
			if not story_hold and e.st >= C.BOSS.down: boss_leave()
		"leave":
			if e.st >= C.BOSS.leave:
				e.dead = true
				_foe_by_id.erase(e.id)
				boss = null
				polar = 0
				emit("bossGone", e)
				out.append(["bg"])

## 페이즈가 시작되는 지점 (깎인 체력 비율 0~1, 페이즈마다 하나). phase_t 가 있으면 그 비율로, 없으면 똑같이 나눈다
static func phase_marks(def: Dictionary) -> Array:
	var n: int = def.phases.size()
	var t: Array = def.get("phase_t", [])
	if t.size() != n:
		t = []
		for i in n: t.append(1.0)
	var sum: float = t.reduce(func(a, b): return a + b, 0.0)
	var m: Array = []
	var acc := 0.0
	for i in n:
		m.append(acc / sum)
		acc += t[i]
	return m

## 깎인 체력 비율 k 일 때의 페이즈
static func phase_at(def: Dictionary, k: float) -> int:
	var m := phase_marks(def)
	var idx := 0
	for i in range(1, m.size()):
		if k >= m[i]: idx = i
	return idx

func _boss_state(e: Foe, s: String) -> void:
	e.state = s
	e.st = 0.0
	out.append(["bs", s])

## 보스가 물러난다. 격파 대화가 있으면 장면이 대화를 마친 뒤 부른다.
func boss_leave() -> void:
	if boss and boss.state == "down": _boss_state(boss, "leave")

## 보스 공격 모션. 패턴이 큰 공격을 쏠 때 부른다.
## mo 를 주면 페이즈와 상관없이 그 모션("attack2" 등, 시트에 있을 때)을 쓴다 (패턴마다 모션이 다른 보스: 아스트레아)
func boss_attack(e: Foe, mo := "") -> void:
	if e.atk_cd > 0.0 or e.anim == "attack": return
	e.atk_cd = C.BOSS.attack_anim_gap
	e.anim = "attack"; e.anim_t = 0.0
	e.anim_mo = mo
	out.append(["ba", mo] if mo != "" else ["ba"])

## 최종보스가 지금 페이즈에 연 세계 (없으면 null)
func dim_world(e: Foe):
	var id := dim_open(e)
	return null if id == "" else Content.world(id)

## 지금 열려 있는(전환 중이면 여는 중인) 차원의 세계 id. 정의의 "dim_of": func(e, 페이즈가 시작된 뒤 지난 초) 가 정한다 (호스트·게스트가 같은 답)
func dim_open(e: Foe) -> String:
	if e.dims.is_empty() or not e.def.has("dim_of"): return ""
	return e.def.dim_of.call(e, 0.0 if e.state != "fight" else (e.pt if auth else e.st))

## 보스 페이즈 이름. 최종보스는 연 차원의 이름을 붙인다
func phase_name(e: Foe) -> String:
	if not duel.is_empty(): return Duel.skill_name(self)
	var names: Array = e.def.get("phase_names", [])
	var nm: String = names[e.phase] if e.phase < names.size() else ""
	if e.def.has("low_name") and e.state == "fight" and e.phase == names.size() - 1 and e.hp / e.mx < 0.12: return e.def.low_name   # 바닥에 이름이 따로 있는 보스(니힐)
	var w = dim_world(e)
	if w and w.get("nihil"): nm = (nm + " · " if nm != "열린 차원" else "열린 차원 · ") + w.nihil.name
	return nm

func boss_invuln(e: Foe) -> bool:
	return e.state != "fight" or foe_away(e) or e.v.get("dodge", 0.0) > e.t

## 보스가 화면 밖으로 날아가 있는가 (몸 가운데가 화면 밖. 리베타처럼 날아갔다 다시 들어오는 보스). 그동안은 무적이고
## 몸에 닿지 않으며 유도탄이 쫓지 않는다(nearest·lock). 위치로만 판단하므로 게스트도 같은 답을 낸다. 화면 가장자리에 표시가 뜬다(draw.gd _away_mark)
func foe_away(e: Foe) -> bool:
	return e.x < -2.0 or e.x > W + 2.0 or e.y < -4.0 or e.y > H + 2.0

func _update_foes() -> void:
	for e in foes:
		if e.dead: continue
		if e.move == "hold" and not e.boss and not e.nohome: _sum_t = time
		if frozen and e.id != tstop.caster: continue   # 멈춘 시간: 시전자만 움직인다
		e.t += dt
		e.flash = max(0.0, e.flash - dt)
		if e.boss:
			e.anim_t += dt
			e.atk_cd = max(0.0, e.atk_cd - dt)
			if e.anim == "attack":
				var aa: Dictionary = A.bosses[e.def.id].sheet.meta.animations[boss_anim(e)]
				if e.anim_t * aa.fps >= aa.frames.size():
					e.anim = "idle"; e.anim_t = 0.0
		if e.stun_t > 0.0: e.stun_t -= dt
		if e.slow_t > 0.0: e.slow_t -= dt
		if e.vuln_t > 0.0: e.vuln_t -= dt
		if auth:
			# 묶이거나 느려진 적은 이 적의 시간만 느리게 흐른다 (움직임과 패턴 모두)
			var keep_dt := dt
			_shooter = e
			if e.stun_t > 0.0: dt = 0.0
			elif e.slow_t > 0.0: dt *= 1.0 - e.slow_k
			if e.boss:
				_update_boss(e)
				dt = keep_dt
			else:
				var gone_: bool = _move_enemy(e)
				# 화면 아래쪽까지 내려온 적은 쏘지 않는다 (피할 틈이 없어서)
				if not gone_ and dt > 0.0 and e.def.has("fire") and e.y > 8.0 and e.y < H * 0.68 and not dead:
					dt *= dep.foe_rate   # 심도: 일반 적이 더 자주 쏜다 (쏘는 타이머만 빨리 흐른다)
					e.def.fire.call(self, e)
				dt = keep_dt
				if gone_:
					e.dead = true
					_foe_by_id.erase(e.id)
					out.append(["g", e.id])
					continue
		else:
			# 화면 밖에서 다른 쪽으로 옮겨 간 보스(리베타)는 화면을 가로질러 미끄러지지 않게 바로 그 자리로
			if e.boss and absf(e.tx - e.x) + absf(e.ty - e.y) > 150.0 and (foe_away(e) or e.tx < -2.0 or e.tx > W + 2.0 or e.ty < -4.0 or e.ty > H + 2.0):
				e.x = e.tx; e.y = e.ty
			e.x = lerp(e.x, e.tx, min(1.0, dt * 22.0))
			e.y = lerp(e.y, e.ty, min(1.0, dt * 22.0))
			e.st += dt
		# 몸 기울기 (보스 정의 "bank": 가로 빠르기 1px/s 당 라디안). 그림만이라 양쪽에서 각자 구한다
		if e.boss and e.def.has("bank") and dt > 0.0:
			e.bank = lerp(e.bank, clampf((e.x - e.bank_x) / dt * e.def.bank, -0.55, 0.55), min(1.0, dt * 7.0))
			e.bank_x = e.x
		# 몸에 닿으면 피격 (자기 기체만 판정한다)
		# 몸이 없는 졸개(정의 "nocontact": 스카디의 덫처럼 바닥에 놓인 것)는 닿아도 맞지 않는다
		if not me.gone and not dead and me.contact_t <= 0.0 and (not e.boss or e.state == "fight") and not e.def.get("nocontact", false):
			if Vector2(e.x - me.x, e.y - me.y).length() < e.r + 3.0: _local_hit(0, "body")
	_shooter = null

## 적에게 피해. owner 는 플레이어 번호, src 는 출처("main" 기본·"sub" 보조·"burst" 버스트·"dash" 대시, 캐릭터가 정한 다른 이름도 된다).
## 강화 배율(모든 피해·보조·버스트·약한 적·보스·기세)과 적의 취약을 여기서 곱한다.
func hurt(e: Foe, dmg: float, owner := -1, src := "") -> void:
	if e.dead or (boss_hold and e.boss): return
	if e.boss and boss_invuln(e):
		return
	e.flash = 0.05
	if not auth: return
	var k := 1.0
	if owner >= 0 and owner < players.size():
		var m: Dictionary = players[owner].mods
		k = m.dmg
		if src == "sub": k *= m.sub
		elif src == "burst": k *= m.burst
		if players[owner].env_hot: k *= C.ENV.updraft.dmg   # 용의 숨길
		if e.hp < e.mx * m.fin_th: k *= 1.0 + m.finish
		if e.boss: k *= 1.0 + m.boss
		if players[owner].mom_t > 0.0: k *= 1.0 + m.mom
		k *= _cond(players[owner], e, src)
	if e.vuln_t > 0.0: k *= 1.0 + e.vuln_k
	var base := dmg
	dmg *= k
	if owner >= 0 and owner < players.size():
		players[owner].st["dmg_b" if e.boss else "dmg_f"] += min(dmg, max(e.hp, 0.0))
	e.hp -= dmg
	if e.def.get("dummy", false):   # 시험장 허수아비: 피해를 재기만 하고 쓰러지지 않는다
		Lab.hit(self, dmg, src)
		e.hp = maxf(e.hp, 1.0)
	e.last_src = src
	if owner >= 0 and owner < players.size() and not players[owner].relics.is_empty(): Relics.after_hurt(self, e, players[owner], src, dmg, base)
	# 버스트 피해로는 게이지가 차지 않는다 (버스트 탄도 owner 를 달아 강화 배율을 받게 한다)
	if owner >= 0 and src != "burst": gain(players[owner], dmg * C.GAUGE.per_damage)
	# 맞은 뒤의 유물 효과가 이미 쓰러뜨렸으면 다시 쓰러뜨리지 않는다
	if e.hp <= 0.0 and not e.dead and not (e.boss and e.state == "down"): kill(e, owner)

## 상점 공용 카드의 조건 배율 (upgrades.gd extras)
func _cond(p: Player, e: Foe, src: String) -> float:
	var m: Dictionary = p.mods
	var k := 1.0
	if m.open > 0.0 and e.hp > e.mx * m.open_th: k *= 1.0 + m.open
	if m.aim > 0.0 and p.focus_in: k *= 1.0 + m.aim
	if m.near > 0.0: k *= 1.0 + m.near * clampf(inverse_lerp(C.COND.near[1], C.COND.near[0], Vector2(e.x - p.x, e.y - p.y).length() - e.r), 0.0, 1.0)
	if m.last > 0.0 and lives == 1: k *= 1.0 + m.last
	if m.heat > 0.0 and p.heat_t > 0.0 and src != "burst": k *= 1.0 + m.heat
	return k

## 무결 (호스트): 맞지 않고 웨이브나 보스를 넘겼다. n 은 웨이브로 친 수
func _flaw(n: int) -> void:
	if not auth or dead: return
	for p in players:
		if p.up.get("flawless", 0) == 0 or p.flaw_n < 0 or p.gone: continue
		p.flaw_n = 0 if p.flaw_hit else p.flaw_n + n
		p.flaw_hit = false
		if p.flaw_n < C.COND.flaw: continue
		p.flaw_n = -1
		if lives < max_lives: lives += 1
		else: p.ward += 1
		out.append(["fl", p.idx, lives, p.ward])
		_flaw_fx(p)

func _flaw_fx(p: Player) -> void:
	add_fx("celes-shield-hit", p.x, p.y)
	emit("heal", p)

# ══ 적 상태 (호스트가 건다. 게스트에는 그림용으로 알린다)
## t 초 묶는다. 보스는 묶이지 않는다
func stun(e: Foe, t: float) -> void:
	if not auth or e.dead or e.boss: return
	e.stun_t = max(e.stun_t, t)
	out.append(["fs", e.id, e.stun_t, e.slow_t, e.slow_k, e.vuln_t])

## t 초 동안 k(0~1) 만큼 느리게. 보스는 C.FOE_ST.boss_slow 까지만
func slow(e: Foe, t: float, k: float) -> void:
	if not auth or e.dead: return
	if e.boss: k = min(k, C.FOE_ST.boss_slow)
	e.slow_t = max(e.slow_t, t)
	e.slow_k = max(e.slow_k if e.slow_t > 0.0 else 0.0, k)
	out.append(["fs", e.id, e.stun_t, e.slow_t, e.slow_k, e.vuln_t])

## t 초 동안 받는 피해 +k
func vuln(e: Foe, t: float, k: float) -> void:
	if not auth or e.dead: return
	e.vuln_t = max(e.vuln_t, t)
	e.vuln_k = max(e.vuln_k, k)
	out.append(["fs", e.id, e.stun_t, e.slow_t, e.slow_k, e.vuln_t])

## 적 탄을 t 초 동안 k(0~1) 만큼 느리게 (양쪽 모두 같은 값으로 굴린다)
func slow_bullets(t: float, k: float) -> void:
	if not auth: return
	bslow_t = max(bslow_t, t)
	bslow_k = k
	out.append(["bsl", bslow_t, bslow_k])

## 정한 탄들을 지운다 (점수·터짐 없이). 게스트 화면에서도 사라진다
func drop_bullets(list: Array) -> void:
	if not auth: return
	for b in list:
		if b.dead: continue
		_drop_bullet(b)
		if mode == "host": _cleared.append(b.id)

## 정한 탄들만 t 초 동안 cap(초당 거리)보다 빨리 가지 못하게 붙든다. 0 이면 그 자리에 멈춘다 (상제). 광선·장판에는 듣지 않는다.
## 탄은 양쪽이 각자 굴리므로 호스트가 정한 탄과 그 자리를 게스트에 알려 어긋나지 않게 한다. 오래 붙들려면 조금씩 되풀이해 부른다
func hold_bullets(list: Array, t: float, cap: float) -> void:
	if not auth or list.is_empty(): return
	var a := PackedFloat32Array()
	for b in list:
		b.cap_t = t
		b.cap = cap
		if mode == "host": a.append_array([b.id, b.x, b.y])
	if mode == "host": out.append(["bh", a, t, cap])

func _apply_hold(a: PackedFloat32Array, t: float, cap: float) -> void:
	for i in range(0, a.size(), 3):
		var b: Bullet = _bul_by_id.get(int(a[i]))
		if b == null or b.dead: continue
		b.x = a[i + 1]
		b.y = a[i + 2]
		b.cap_t = t
		b.cap = cap

## 미끼: (x, y)에 t 초. 그동안 적의 조준이 이쪽으로 간다
func add_decoy(x: float, y: float, t: float) -> Dictionary:
	var d := {"x": x, "y": y, "t": t}
	decoys.append(d)
	return d

func kill(e: Foe, owner := -1) -> void:
	# 보스가 부른 졸개(move "hold")는 점수·하트·버스트 게이지를 주지 않는다 (보스를 오래 두고 불러내 쌓지 못하게)
	var summon: bool = e.move == "hold"
	if e.def.get("env", false):   # 구역 환경의 물건 (복주머니·포자 주머니): 처치로 치지 않고 제 효과만 낸다
		e.dead = true
		_foe_by_id.erase(e.id)
		out.append(["g", e.id])
		Envs.broke(self, e, owner)
		return
	if not summon: score += e.def.score
	if e.boss:
		# 보스는 바로 사라지지 않는다: 쓰러진 채 남았다가 대화 뒤에 물러난다
		e.hp = 0.0
		_boss_state(e, "down")
		shake = 0.6
		flash = 0.25
		clear_all()
		for b in beams: b.dead = true
		for f in foes:
			if not f.dead and not f.boss:
				f.dead = true
				_foe_by_id.erase(f.id)
				add_fx("pop", f.x, f.y)
				out.append(["k", f.id])
		add_fx("boom", e.x, e.y)
		_flaw(C.COND.flaw)
		emit("bossDown", e)
		out.append(["bd"])
		return
	e.dead = true
	_foe_by_id.erase(e.id)
	if owner >= 0 and not summon: gain(players[owner], C.GAUGE.per_kill)
	add_fx("pop", e.x, e.y)
	if e.def.has("death") and e.y < H * 0.68: e.def.death.call(self, e)
	emit("kill", e, owner)
	out.append(["k", e.id])
	Envs.on_kill(self, e)
	if e.v.get("prize", false): Envs.prize(self, e.x, e.y)   # 도망치는 돈주머니
	elif not summon and duel.is_empty() and rng.randf() < C.HEART.chance * dep.heart: _drop_heart(e.x, e.y)

# ══ 하트: 일반 적이 가끔 떨어뜨린다. 주우면 체력 1 회복, 가득이면 점수
func _drop_heart(x: float, y: float) -> void:
	_hid += 1
	hearts.append({"id": _hid, "x": clamp(x, 10.0, W - 10.0), "y": y, "vy": -C.HEART.pop, "t": 0.0, "dead": false})
	if auth: out.append(["hs", _hid, x, y])

func _update_hearts() -> void:
	for h in hearts:
		h.t += dt
		h.vy = min(C.HEART.fall, h.vy + 220.0 * dt)
		h.y += h.vy * dt
		# 가까운 플레이어 쪽으로 끌려간다
		var best: Player = null
		var bd := C.HEART.magnet
		for p in players:
			if p.gone or dead: continue
			var d := Vector2(p.x - h.x, p.y - h.y).length()
			if d < bd: bd = d; best = p
		if best:
			var dir := Vector2(best.x - h.x, best.y - h.y).normalized()
			h.x += dir.x * 160.0 * dt
			h.y += dir.y * 160.0 * dt
			if auth and bd < C.HEART.pick: _pick_heart(h, best)
		if h.y > H + 12.0: h.dead = true

func _pick_heart(h: Dictionary, p: Player) -> void:
	h.dead = true
	if lives < max_lives and not p.curses.has("noheal"): lives += 1
	else: score += C.HEART.score
	out.append(["hp", h.id, lives, p.idx])
	emit("heal", p)

## 보스가 졸개를 새로 불러도 되는가 (호스트): 부른 졸개가 하나도 없고, 마지막 졸개가 쓰러진 지 C.SUMMON.gap 초가 지났다.
## 졸개를 부르는 패턴은 이것이 거짓이면 부르지 않는다 (같은 패턴의 다른 탄은 그대로 쏜다)
func summon_ok() -> bool:
	for e in foes:
		if not e.dead and not e.boss and e.move == "hold" and not e.nohome: return false
	return time - _sum_t >= C.SUMMON.gap

## 가장 가까운 적 (없으면 null). 돌진형 졸개(nohome)는 고르지 않는다
func nearest(x: float, y: float, max_d := 1e9) -> Foe:
	var best: Foe = null
	var bd := max_d
	for e in foes:
		if e.dead or e.nohome or e.y < -4.0 or (e.boss and foe_away(e)): continue
		var d := Vector2(e.x - x, e.y - y).length()
		if d < bd:
			bd = d
			best = e
	return best

# ══ 적 탄
## 적 탄 발사 (호스트). kind 는 "모양:색". o: av 휘기, acc 가속, max 최고 속도, home·home_t 유도, bounce 튕김,
## fuse 터지는 시간과 on_fuse(g, b), target 노릴 플레이어 번호.
func shoot(x: float, y: float, ang: float, sp: float, kind: String, o := {}) -> void:
	if not auth or bul.size() >= C.MAX_BULLETS: return
	# 기체 바로 곁에 생기는 탄은 잠깐 흐리게 맺힌다 (예고 없이 붙어 생겨 맞는 일이 없게). 예고를 더 길게 정한 탄은 그대로 둔다
	if float(o.get("ghost", 0.0)) < C.SPAWN_GHOST:
		for p in players:
			if not p.gone and Vector2(p.x - x, p.y - y).length_squared() < C.SPAWN_SAFE * C.SPAWN_SAFE:
				o = o.duplicate()
				o["ghost"] = C.SPAWN_GHOST
				break
	if dep.bspd > 0.0:   # 심도: 적 탄이 빨라진다
		sp *= 1.0 + dep.bspd
		if o.has("max"):
			o = o.duplicate()
			o["max"] = float(o.max) * (1.0 + dep.bspd)
	_bid += 1
	var b := _mk_bullet(_bid, x, y, ang, sp, kind, o)
	if _shooter and not _shooter.dead:
		b.src = _shooter.id
		_shooter.shot_t = time
	if o.has("on_fuse"): b.on_fuse = o.on_fuse
	if o.has("on_clear"): b.on_clear = o.on_clear
	if mode == "host":
		var oo := o.duplicate()
		oo.erase("on_fuse")
		oo.erase("on_clear")
		out.append(["b", _bid, x, y, ang, sp, kind, oo])

func _mk_bullet(id: int, x: float, y: float, ang: float, sp: float, kind: String, o: Dictionary) -> Bullet:
	var b := Bullet.new()
	b.id = id
	b.x = x; b.y = y; b.ang = ang; b.sp = sp
	b.b = A.bullets[kind]
	b.pol = 1 if kind.ends_with(":white") else (-1 if kind.ends_with(":dark") else 0)
	b.av = o.get("av", 0.0)
	b.acc = o.get("acc", 0.0)
	b.mx = o.get("max", 0.0)
	b.home = o.get("home", 0.0)
	b.home_t = o.get("home_t", 0.0)
	b.target = o.get("target", 0)
	b.bounce = o.get("bounce", 0)
	b.fuse = o.get("fuse", 0.0)
	b.wa = o.get("wa", 0.0)
	b.wf = o.get("wf", 0.0)
	b.ang0 = ang
	b.halt = o.get("halt", 0.0)
	b.hold = o.get("hold", 0.0)
	b.halt_aim = o.get("halt_aim", false)
	b.wx = o.get("wx", 0.0)
	b.ghost = o.get("ghost", 0.0)
	b.nopop = o.get("nopop", false)
	b.tag = o.get("tag", "")
	bul.append(b)
	if mode != "solo": _bul_by_id[id] = b
	if frozen: b.vivid = true
	return b

## 예고 뒤에 나가는 광선 (호스트). o: warn, life, width, color
func beam(x: float, y: float, ang: float, o := {}) -> void:
	if not auth: return
	_mk_beam(x, y, ang, o)
	out.append(["l", x, y, ang, o])

## 광선 끄기: 시작점이 (x, y) 에서 r 안인 광선을 없앤다 (깨진 거울에서 꺾여 나가던 광선 등). 게스트에게도 알린다
func kill_beams_at(x: float, y: float, r: float) -> void:
	if not auth: return
	_kill_beams_at(x, y, r)
	out.append(["lk", x, y, r])

func _kill_beams_at(x: float, y: float, r: float) -> void:
	for b in beams:
		if not b.dead and Vector2(b.x - x, b.y - y).length() < r: b.dead = true

## 보스 그림이 보는 값 하나를 양쪽에 맞춘다 (e.v[key]). 패턴(호스트)이 바꾸고, 게스트의 그리기도 같은 값을 본다
func foe_var(e: Foe, key: String, val) -> void:
	if not auth: return
	e.v[key] = val
	out.append(["fv", e.id, key, val])

## 대시가 (x, y) 를 r 안으로 지나가는 중인 기체 (없으면 null). 대시 출발점에서 지금 자리까지의 선분으로 본다
func dash_through(x: float, y: float, r: float):
	var q := Vector2(x, y)
	for p in players:
		if p.gone or p.dash_t <= 0.0: continue
		var a: Vector2 = p.dash_from
		var b := Vector2(p.x, p.y)
		if p.dash_kind == "teleport" and dash_k(p) >= 0.5: b = p.dash_to
		var ab: Vector2 = b - a
		var u: float = 0.0 if ab.length_squared() < 0.01 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if (a + ab * u).distance_to(q) < r: return p
	return null

func _mk_beam(x: float, y: float, ang: float, o: Dictionary) -> void:
	var b := Beam.new()
	b.x = x; b.y = y; b.ang = ang
	b.warn = o.get("warn", 0.8)
	b.life = o.get("life", 0.5)
	b.width = o.get("width", 8.0)
	b.col = Color(o.get("color", "5ff0ff"))
	b.len = o.get("len", 700.0)
	b.vx = o.get("vx", 0.0)
	b.style = o.get("style", "")
	b.wave = o.get("wave", 0)
	b.noflash = o.get("noflash", false)
	b.deny = o.get("deny", "")
	b.speed = o.get("speed", 1.0)
	b.push = o.get("push", 0.0)
	b.nodash = o.get("nodash", false)
	b.to = o.get("to", Vector2.ZERO)
	b.near = o.get("near", 0.0)
	b.pa = o.get("pa", 0.0)
	beams.append(b)

func _update_bullets() -> void:
	var p := me
	var gr: float = C.GRAZE_RADIUS + p.mods.graze_r
	var can_hit: bool = not p.gone and not dead
	var bd: float = 0.0 if frozen else dt   # 멈춘 시간에는 탄이 서 있다 (닿으면 맞는다)
	for b in bul:
		if b.dead: continue
		b.t += bd
		if b.blink > 0.0: b.blink -= bd
		if b.av != 0.0:
			b.ang += b.av * bd
			b.av *= 1.0 - 0.5 * bd
		if b.acc != 0.0: b.sp = min(b.mx, b.sp * (1.0 + b.acc * bd)) if b.acc > 0 else max(b.mx, b.sp * (1.0 + b.acc * bd))
		if b.home_t > 0.0:
			b.home_t -= bd
			var tp: Player = players[b.target] if b.target < players.size() else players[0]
			b.ang += clamp(angle_difference(b.ang, atan2(tp.y - b.y, tp.x - b.x)), -b.home * bd, b.home * bd)
		if b.wa != 0.0: b.ang = b.ang0 + b.wa * sin(b.t * b.wf)
		var mv: float = b.sp
		if b.halt > 0.0 and b.t >= b.halt:
			if b.t < b.halt + b.hold: mv = 0.0
			else:
				# 다시 출발: 그 자리에서 플레이어를 노린다
				if b.halt_aim:
					var tp2: Player = players[b.target] if b.target < players.size() else players[0]
					b.ang = atan2(tp2.y - b.y, tp2.x - b.x)
					b.ang0 = b.ang
				b.halt = 0.0
		if bslow_t > 0.0: mv *= 1.0 - bslow_k
		var wx: float = b.wx
		if not env_slow.is_empty():
			for z in env_slow:
				if z[0].has_point(Vector2(b.x, b.y)): mv *= z[1]
		if env_wind != 0.0: wx += env_wind * C.ENV.wind_bullet
		if b.cap_t > 0.0:   # 붙들린 탄: 정한 빠르기까지만 간다 (제 빠르기는 그대로라 풀리면 다시 달린다)
			b.cap_t -= bd
			mv = minf(mv, b.cap)
			wx = clampf(wx, -b.cap, b.cap)
		b.x += cos(b.ang) * mv * bd + wx * bd
		b.y += sin(b.ang) * mv * bd
		if b.bounce > 0:
			if (b.x < 4.0 and cos(b.ang) < 0) or (b.x > W - 4.0 and cos(b.ang) > 0):
				b.ang = PI - b.ang
				b.bounce -= 1
			elif b.y < 4.0 and sin(b.ang) < 0:
				b.ang = -b.ang
				b.bounce -= 1
		if b.fuse > 0.0 and b.t >= b.fuse:
			_drop_bullet(b)
			if not b.nopop: add_fx("pop", b.x, b.y)
			if auth and b.on_fuse.is_valid(): b.on_fuse.call(self, b)
			continue
		if b.x < -18.0 or b.x > W + 18.0 or b.y < -18.0 or b.y > H + 18.0:
			_drop_bullet(b)
			continue
		if not can_hit or b.t < b.ghost: continue
		var d := Vector2(b.x - p.x, b.y - p.y).length()
		if p.dash_t > 0.0:
			# 대시 중에는 맞지 않는다. 대시로 피한(기체를 스친) 탄은 버스트 게이지가 된다.
			# '스치는 걸음' 강화가 있으면 더 넓게, 더 많이 찬다
			var dg: int = p.up.get("dashgraze", 0)
			if d < b.b.r + C.DODGE.r + (C.DODGE.r_up if dg > 0 else 0.0) and not b.grazed and p.dodge_n < C.DODGE.cap:
				b.grazed = true
				p.dodge_n += 1
				_graze(p, C.DODGE.n_up if dg > 0 else C.DODGE.n, b)
		elif d < b.b.r + p.def.stats.hit_r:
			if polar != 0 and b.pol == polar: continue   # 같은 빛깔(음양)의 탄은 스쳐 지나간다 (균열의 코하쿠)
			if p.inv <= 0.0 and not god:
				if _evade(p, b): continue   # 캐릭터가 이 탄을 피했다 (on_hit 훅). 탄은 그대로 날아간다
				_drop_bullet(b)
				if mode == "host": _cleared.append(b.id)   # 게스트 화면에서도 지운다
				_local_hit(b.id)
		elif d < gr and not b.grazed:
			b.grazed = true
			_graze(p, 1, b)

func _drop_bullet(b: Bullet) -> void:
	b.dead = true
	if mode != "solo": _bul_by_id.erase(b.id)

## 대시 중 탄을 지우는 캐릭터(셀레스 방패 등)가 지운 탄을 대시로 피한 탄으로 셀 때 쓴다
func dash_dodge(p: Player, b) -> void:
	if not p.local or b.grazed or p.dodge_n >= C.DODGE.cap: return
	b.grazed = true
	p.dodge_n += 1
	_graze(p, C.DODGE.n, b)

## 스침 (b: 스친 탄. 게스트가 호스트에게서 받은 남의 스침에는 없다)
func _graze(p: Player, n: int, b = null) -> void:
	p.graze_n += n
	if auth: apply_graze(p, n)
	emit("graze", p, b)

func apply_graze(p: Player, n: int) -> void:
	score += C.SCORE.graze * n
	gain(p, C.GAUGE.per_graze * n * p.mods.graze_gain)
	if p.mods.heat_up > 0.0 and p.heat_t > 0.0: p.heat_t = minf(C.COND.heat, p.heat_t + p.mods.heat_up * n)

func _update_beams() -> void:
	var p := me
	for b in beams:
		b.t += dt
		b.x += b.vx * dt
		if b.t > b.warn + b.life:
			b.dead = true
			continue
		# 광선이 나가는 순간: 출발점이 번쩍인다 (보기용이라 양쪽에서 각자)
		if b.life > 0.0 and b.style != "silk" and not b.noflash and b.t >= b.warn and b.t - dt < b.warn and fx.size() < C.EFX.max:
			var fs = A.fx.get("efx-flash-" + efx_col(b.col))
			if fs:
				var ox: float = clampf(b.x, 0.0, W); var oy: float = clampf(b.y, 0.0, H)
				fx.append({"s": fs, "x": ox, "y": oy, "t": 0.0, "dead": false, "b": true, "sc": clampf(b.width / 12.0, 0.8, 2.5), "rot": b.ang, "under": false, "mod": Color(1, 1, 1, C.EFX.a), "sp": 1.0})
		if b.t < b.warn or b.deny != "" or b.style == "silk" or p.gone or dead or p.inv > 0.0 or p.dash_t > 0.0 or god: continue
		# 광선과 판정점 사이 거리
		var dx: float = p.x - b.x
		var dy: float = p.y - b.y
		var along: float = dx * cos(b.ang) + dy * sin(b.ang)
		var side: float = abs(-dx * sin(b.ang) + dy * cos(b.ang))
		if along > 0.0 and along < b.len and side < beam_w(b) / 2.0 - 1.0 + p.def.stats.hit_r: _local_hit(0, "beam")

## 광선·벽의 지금 폭 (판정과 그림이 같이 쓴다). 광선은 끝으로 갈수록 가늘어지고, 불벽·덩굴벽은 켜질 때 벌어지고 꺼질 때 좁아진다.
## 물의 문은 처음부터 끝까지 제 폭
func beam_w(b) -> float:
	if b.t < b.warn or b.life <= 0.0: return b.width
	if b.style == "":
		var k: float = (b.t - b.warn) / b.life
		return b.width * (1.0 - k * k * 0.7)
	if b.style == "fire" or b.style == "vine":
		return b.width * clampf((b.t - b.warn) / 0.25, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.3, 0.0, 1.0)
	return b.width

## 용암이 차오른 높이: 플레이어가 내려갈 수 있는 가장 아래 (용암이 없으면 화면 바닥)
func floor_y() -> float:
	var lh: float = boss.def.get("lava_h", 110.0) if boss else 110.0
	return H - 4.0 - lava * lh

## 이름(tag)이 붙은 탄을 한꺼번에 둔갑시킨다 (호스트가 부르면 게스트에도 알린다).
## o: blink 깜빡임(예고만), kind 모양, sp 속도, aim 플레이어를 다시 노림, ang 방향 정하기, dang 방향 돌리기, av 휘기, wa 흔들림,
##    acc·max 가속, stop 멈춤, ntag 새 이름, split·spread 갈라지기(호스트만 새 탄을 쏜다)
func morph(tag: String, o: Dictionary) -> void:
	if not auth: return
	out.append(["mo", tag, o])
	_apply_morph(tag, o)

func _apply_morph(tag: String, o: Dictionary) -> void:
	for b in bul:
		if b.dead or b.tag != tag: continue
		if o.has("blink"):
			b.blink = o.blink
			continue
		if o.has("wx"):   # 바람만 바꾼다 (리베타 난기류). 멈춰 있는 탄(halt)·방향은 그대로
			b.wx = o.wx
			continue
		if o.has("split") and auth:
			var n: int = o.split
			var spread: float = o.get("spread", 0.8)
			var k2: String = o.get("kind", "")
			for i in n:
				var a: float = b.ang + ((float(i) / (n - 1) - 0.5) * spread if n > 1 else 0.0)
				shoot(b.x, b.y, a, o.get("sp", b.sp), k2 if k2 != "" else _kind_of(b), {"tag": o.get("ntag", "")})
			_drop_bullet(b)
			if mode == "host": _cleared.append(b.id)
			continue
		if o.has("kind"): b.b = A.bullets[o.kind]
		if o.get("aim", false):
			var tp: Player = target_for(b.x, b.y)
			b.ang = atan2(tp.y - b.y, tp.x - b.x)
		if o.has("ang"): b.ang = o.ang
		if o.has("dang"): b.ang += o.dang
		b.ang0 = b.ang
		b.wa = o.get("wa", 0.0) if o.has("wa") else b.wa
		if o.has("sp"): b.sp = o.sp
		if o.get("stop", false): b.sp = 0.0
		if o.has("av"): b.av = o.av
		if o.has("acc"):
			b.acc = o.acc
			b.mx = o.get("max", 200.0)
		b.halt = 0.0
		b.blink = 0.15
		if o.has("ntag"): b.tag = o.ntag

func _kind_of(b: Bullet) -> String:
	for k in A.bullets:
		if A.bullets[k] == b.b: return k
	return "orb:gold"

## 화면 가운데 큰 글자 알림 (윷 결과, 계절 이름 등). 게스트에도 알린다.
func announce(text: String, color := "ffffff", dur := 1.2) -> void:
	if auth: out.append(["an", text, color, dur])
	ann = {"text": text, "color": Color(color), "t": 0.0, "dur": dur}

## who: 지운 사람 (결과 화면 기록). -1 이면 지금 움직이는 캐릭터(_clr_who), -2 면 세지 않는다 (피격으로 지워진 탄)
func clear_bullet(b: Bullet, who := -1) -> void:
	if b.dead or not auth: return
	if who == -1: who = _clr_who if _clr_who >= 0 else (0 if players.size() == 1 else -1)
	if who >= 0 and who < players.size(): players[who].st.clr += 1
	_drop_bullet(b)
	score += C.SCORE.clear
	if fx.size() < 60: add_fx("hit", b.x, b.y)
	emit("bulletCleared", b)
	if mode == "host": _cleared.append(b.id)
	if b.on_clear.is_valid(): b.on_clear.call(self, b)

## 캐릭터의 방패·빔이 탄을 막았다. 호스트는 지우고 알리며, 게스트는 자기 화면에서 먼저 치운다.
func block_bullet(b: Bullet) -> void:
	if b.dead: return
	if auth: clear_bullet(b)
	else:
		_drop_bullet(b)
		if fx.size() < 60: add_fx("hit", b.x, b.y)

func clear_all() -> void:
	for b in bul:
		b.on_clear = Callable()   # 장면이 다 지우는 것(페이즈 전환·피격 등)은 '깼다'로 치지 않는다
		clear_bullet(b)

## (x, y)에서 퍼져 나가며 탄을 지우는 고리.
func clear_ring(x: float, y: float, speed: float, life: float) -> void:
	rings.append({"x": x, "y": y, "r": 0.0, "t": 0.0, "speed": speed, "life": life, "dead": false, "who": _clr_who})

# ══ 피격
## 자기 기체가 맞았다. 호스트면 바로 처리하고, 게스트면 호스트에 알린다.
## what: 탄이 아닌 것에 맞았을 때의 종류 ("body" 적의 몸, "beam" 광선). 탄은 _update_bullets 가 먼저 on_hit 훅을 묻고 온다
func _local_hit(bullet_id: int, what := "") -> void:
	var p := me
	if god or p.inv > 0.0 or p.dash_t > 0.0 or dead: return
	if what != "" and _evade(p, what): return
	if auth: hit_player(p)
	else:
		p.inv = inv_time(p)
		req.append(["hit", bullet_id])

## 캐릭터의 피격 훅: 캐릭터 스크립트에 on_hit(g, p, src) -> bool 이 있고 참을 돌려주면 이번 피격은 없던 일이 된다.
## src 는 맞은 탄(Bullet)이거나 "body"·"beam". 피격은 각자 자기 기체만 판정하므로 이 훅도 자기 기체에서만 불린다
func _evade(p: Player, src) -> bool:
	return p.def.has_method("on_hit") and p.def.on_hit(self, p, src)

func hit_player(p: Player) -> void:
	if dead: return
	if app != null and app.dbg.god: return   # 콘솔 /god
	if p.bub:   # 물거품(구역 환경)이 대신 맞는다
		p.st.ward += 1
		out.append(["ve", 0, "bubpop", p.idx])
		Envs.apply(self, 0, "bubpop", p.idx)
		for b in bul:
			if Vector2(b.x - p.x, b.y - p.y).length() < C.HIT_CLEAR_RADIUS * 0.6: clear_bullet(b, -2)
		return
	# 수호 결계는 코옵에서 공용이다: 자기 것이 없으면 동료의 결계가 대신 맞는다
	var wp: Player = p
	if wp.ward <= 0:
		for q in players:
			if q.ward > 0: wp = q; break
	if wp.ward > 0:
		# 수호 결계가 대신 맞는다: 체력은 그대로, 무적과 탄 지우기는 똑같이
		wp.ward -= 1
		p.st.ward += 1
		p.inv = inv_time(p)
		_ward_fx(p)
		var wr: float = C.HIT_CLEAR_RADIUS + p.mods.clear
		for b in bul:
			if Vector2(b.x - p.x, b.y - p.y).length() < wr: clear_bullet(b, -2)
		out.append(["pw", p.idx, wp.ward, wp.idx])
		return
	lives -= 1
	p.st.hit += 1
	p.inv = inv_time(p)
	_hit_fx(p)
	var cr: float = C.HIT_CLEAR_RADIUS + p.mods.clear
	for b in bul:
		if Vector2(b.x - p.x, b.y - p.y).length() < cr: clear_bullet(b, -2)
	p.flaw_hit = true
	gain(p, C.GAUGE.on_hit)
	emit("playerHit", p)
	out.append(["ph", p.idx, lives])
	if lives <= 0: _all_down()

func _ward_fx(p: Player) -> void:
	shake = 0.15
	add_fx("celes-shield-hit", p.x, p.y)
	emit("ward", p)

func _hit_fx(p: Player) -> void:
	shake = 0.35
	add_fx("pop", p.x, p.y)

func _all_down() -> void:
	dead = true
	shake = 0.6
	for p in players:
		if not p.gone: add_fx("boom", p.x, p.y)
	emit("playerDown")

## 버스트 게이지 충전. 캐릭터 스크립트에 gauge_kit_only 가 참이면 평소 충전(피해·처치·스침·대시 회피·피격)은 모두 막히고,
## 캐릭터가 직접 부른 충전(kit 참)만 들어간다 (무명객: 예지가 발동할 때만)
func gain(p: Player, v: float, kit := false) -> void:
	if not kit and p.def.get("gauge_kit_only") == true: return
	var was := p.gauge
	p.gauge = min(100.0, p.gauge + v * p.mods.charge * p.cm.charge * dep.charge)
	if was < 100.0 and p.gauge >= 100.0 and p.local: emit("gaugeFull")

# ══ 플레이어 탄
## 플레이어 탄 추가. { x, y, ang, sp, dmg, r, owner, draw(c, s) } 에 더해
## turn·range 유도, life 수명, pierce 관통(dmg 가 초당 피해), clear 주변 탄 제거 반지름, trail_len 잔상 수, on_hit(s, e), pen 관통 횟수.
func add_shot(s: Dictionary) -> Dictionary:
	s.t = 0.0
	s.dead = false
	if s.has("trail_len"): s.trail = []
	shots.append(s)
	return s

func _update_shots() -> void:
	for s in shots:
		if s.dead: continue
		s.t += dt
		if s.has("turn"):
			# lock: 정한 적(id)만 쫓는다. 그 적이 사라지면 가장 가까운 적으로
			var tgt: Foe = _foe_by_id.get(s.lock) if s.has("lock") and _foe_by_id.has(s.lock) else null
			if tgt == null or tgt.dead or (tgt.boss and foe_away(tgt)): tgt = nearest(s.x, s.y, s.get("range", 260.0))
			if tgt: s.ang += clamp(angle_difference(s.ang, atan2(tgt.y - s.y, tgt.x - s.x)), -s.turn * dt, s.turn * dt)
		if s.has("life") and s.t > s.life:
			s.dead = true
			continue
		s.x += cos(s.ang) * s.sp * dt
		s.y += sin(s.ang) * s.sp * dt
		if s.x < -24.0 or s.x > W + 24.0 or s.y < -24.0 or s.y > H + 24.0:
			s.dead = true
			continue
		if s.has("trail"):
			s.trail_t = s.get("trail_t", 0.0) - dt
			if s.trail_t <= 0.0:
				s.trail_t = 0.04
				s.trail.push_front(Vector2(s.x, s.y))
				if s.trail.size() > s.trail_len: s.trail.pop_back()
		if s.has("clear") and auth:
			for b in bul:
				if not b.dead and Vector2(b.x - s.x, b.y - s.y).length() < s.clear: clear_bullet(b, s.owner)
		for e in foes:
			if e.dead or Vector2(e.x - s.x, e.y - s.y).length() > e.r + s.r: continue
			if s.get("pierce", false):
				hurt(e, s.dmg * dt, s.owner, s.get("src", ""))
				continue
			if s.has("skip") and s.skip.has(e.id): continue   # 이미 꿰뚫은 적
			if s.has("on_hit"): s.on_hit.call(s, e)
			hurt(e, s.dmg, s.owner, s.get("src", ""))
			if s.get("pen", 0) > 0:
				s.pen -= 1
				if not s.has("skip"): s.skip = {}
				s.skip[e.id] = true
				continue
			s.dead = true
			break

# ══ 시간 정지
## 시간을 멈춘다: 시전자(caster)에게서 물결이 퍼져 화면이 잿빛이 되고, hold 초 동안 시전자 말고는 모든 것이 멈춘다.
## 기체는 움직일 수 있고(쏜 탄은 그 자리에 멈춰 쌓인다), 시전자가 멈춘 시간에 쏜 탄도 멈춰 있다가 시간이 다시 흐를 때 한꺼번에 움직인다.
## 소리·브금·화면은 play.gd 가 tstop 을 보고 맞춘다. 코옵: 호스트가 "Z" 사건으로 알린다
func time_stop(caster: Foe, hold: float) -> void:
	_tstop_local(caster.id, caster.x, caster.y, hold)
	if mode == "host": out.append(["Z", caster.id, caster.x, caster.y, hold])

## 플레이어가 시간을 멈춘다 (엘리제 버스트): 적 시전자 없이 모든 적·탄이 멈추고 기체들만 움직인다 (tstop.pc 에 플레이어 번호).
## 버스트는 양쪽에서 불리므로 사건을 따로 보내지 않는다. 보스가 없어도(웨이브 중) 이어진다
func time_stop_player(p: Player, hold: float) -> void:
	_tstop_local(-1, p.x, p.y, hold, p.idx)

func _tstop_local(cid: int, x: float, y: float, hold: float, pc := -1) -> void:
	tstop = {"t": 0.0, "hold": hold, "x": x, "y": y, "caster": cid, "resumed": false, "pc": pc}
	emit("timeStop")

## 시간 정지의 진행: in 동안 물결이 덮고(덮자마자 멈춘다), hold 동안 멈춰 있고, out 동안 색이 돌아온다
func _update_tstop() -> void:
	frozen = false
	if tstop.is_empty(): return
	tstop.t += dt
	var t: float = tstop.t
	var ti: float = C.TSTOP.in
	frozen = t >= ti * 0.5 and t < ti + tstop.hold
	if t >= ti + tstop.hold and not tstop.resumed:
		tstop.resumed = true
		emit("timeResume")
	if t >= ti + tstop.hold + C.TSTOP.out or (tstop.pc < 0 and (boss == null or boss.state != "fight")): tstop = {}; frozen = false

## 잿빛 정도 0~1 과 물결 반지름(px): 그리기용 (play.gd)
func tstop_view() -> Dictionary:
	if tstop.is_empty(): return {}
	var t: float = tstop.t
	var ti: float = C.TSTOP.in
	var to: float = C.TSTOP.out
	var far := 560.0
	var r: float
	if t < ti: r = far * ease(t / ti, 0.5)
	elif t < ti + tstop.hold: r = far
	else: r = far * (1.0 - ease(clampf((t - ti - tstop.hold) / to, 0.0, 1.0), 2.0))
	return {"x": tstop.x, "y": tstop.y, "r": r, "hold": clampf((t - ti) / tstop.hold, 0.0, 1.0) if t >= ti else 0.0, "frozen": frozen, "t": t}

# ══ 이펙트
## 이펙트 재생. name 은 assets/fx/ 의 시트 이름.
## 스킨 버스트 소품이 흩날릴 때와 자리를 적는다 (보기용)
func _skin_mark(p) -> void:
	p.skin_t = time
	p.skin_at = Vector2(p.x, p.y)

## 이펙트 한 번. set 은 쓸 이펙트 표(스킨을 장착한 플레이어의 p.fx). 비우면 기본 표
func add_fx(fx_name: String, x: float, y: float, set := {}) -> void:
	var fs: Dictionary = set if not set.is_empty() else A.fx
	if fs.has(fx_name): fx.append({"s": fs[fx_name], "x": x, "y": y, "t": 0.0, "dead": false, "my": fx_name != "boom"})

## 보스 패턴 이펙트 (보기용, 판정 없음). 호스트가 부르면 게스트에게도 알린다(코옵에서 같은 장면).
## o: sc 크기, rot 방향(라디안, 시트는 오른쪽을 보고 그린다), a 불투명도(기본 C.EFX.a), col 색 곱하기("ffffff"),
##    under true 면 적 아래에, over true 면 광선 위에(탄 아래), flip true 면 좌우 뒤집기, sp 재생 속도 배율, dur 반복 시트를 이 초만큼(없으면 한 바퀴), my true 면 플레이어 공격(설정 '내 공격 흐리게'가 흐린다), follow 따라갈 적 id(x, y 는 그 적에서 떨어진 거리)
## 이름이 "-%c" 로 끝나면 %c 를 탄 색 이름으로 바꾼다 (efx_col 참고)
func efx(fx_name: String, x: float, y: float, o := {}) -> void:
	if not auth: return
	if _efx_local(fx_name, x, y, o) and mode == "host": out.append(["F", fx_name, x, y, o])

func _efx_local(fx_name: String, x: float, y: float, o: Dictionary) -> bool:
	var s = A.fx.get(fx_name)
	if s == null or fx.size() >= C.EFX.max: return false
	var fol: int = o.get("follow", 0)
	for f in fx:
		if f.s == s and f.t < C.EFX.same_t and absf(f.get("ox", f.x) - x) < C.EFX.same_r and absf(f.get("oy", f.y) - y) < C.EFX.same_r and f.get("follow", 0) == fol: return false
	var e := {"s": s, "x": x, "y": y, "t": 0.0, "dead": false, "b": true,
		"sc": float(o.get("sc", 1.0)), "rot": float(o.get("rot", 0.0)), "under": bool(o.get("under", false)), "over": bool(o.get("over", false)), "flip": bool(o.get("flip", false)),
		"mod": Color(String(o.get("col", "ffffff")), float(o.get("a", C.EFX.a))), "sp": float(o.get("sp", 1.0))}
	if o.has("dur"): e.dur = float(o.dur)
	if o.get("my", false): e.my = true
	if o.get("live", false): e.live = true   # 멈춘 시간에도 돈다 (시전자의 이펙트)
	if fol != 0:
		var ff: Foe = _foe_by_id.get(fol)
		e.follow = fol; e.ox = x; e.oy = y
		if ff: e.x = ff.x + x; e.y = ff.y + y
	fx.append(e)
	return true

const EFX_COLS := ["red", "orange", "gold", "green", "cyan", "blue", "violet", "pink", "white", "dark"]
const EFX_HEX := ["ff4a5a", "ff9a3a", "ffd24a", "6aef7a", "5ff0ff", "5a8aff", "b46aff", "ff7ad8", "f0f0ff", "6a3a9a"]

## 탄 이름("모양:색")이나 색("ff8800", Color)에서 공용 이펙트 색 이름(EFX_COLS)을 고른다
static func efx_col(c) -> String:
	if c is String and c.contains(":"):
		var cn: String = c.split(":")[1]
		match cn:
			"silver", "glow": return "white"
			"violet", "dark", "red", "orange", "gold", "green", "cyan", "blue", "pink", "white": return cn
			"purple": return "violet"
			"yellow": return "gold"
		return "white"
	var col: Color = c if c is Color else Color(String(c))
	if col.s < 0.2: return "white" if col.v > 0.5 else "dark"
	var best := "white"
	var bd := 9.0
	for i in EFX_COLS.size():
		if EFX_COLS[i] == "white" or EFX_COLS[i] == "dark": continue
		var h: Color = Color(EFX_HEX[i])
		var dh: float = absf(h.h - col.h)
		dh = minf(dh, 1.0 - dh)
		if dh < bd:
			bd = dh
			best = EFX_COLS[i]
	return best

# ══ 강화
## 지금 고를 수 있는 강화인가: 최대 단계 전이고, 조건(available)이 맞고, 이미 고른 카드와 부딪치지 않는다(excl).
func can_pick(p: Player, u: Dictionary) -> bool:
	if p.up[u.id] >= u.max or p.banned.has(u.id): return false
	# 진화: 재료 카드를 모두 최대 단계로 모았을 때만
	if u.has("evo"):
		for x in u.evo:
			var xd = _up_def(p, x)
			if xd == null or p.up.get(x, 0) < xd.max: return false
	if u.has("available") and not u.available.call(self, p): return false
	for x in u.get("excl", []):
		if p.up.get(x, 0) > 0: return false
	return true

func _up_def(p: Player, id: String):
	for u in p.upgrades:
		if u.id == id: return u
	return null

## 이번에 보여 줄 강화 (확정: 구역마다 두 번). 고유 C.PICK.uniq 장 + 공용 C.PICK.common 장.
## 공격 카드(cat "atk")는 1장 이상, 수비(cat "def")는 C.PICK.def_max 장까지. 모자라면 다른 쪽에서 채운다.
## salt: 같은 차례에 다시 뽑을 때(다시 뽑기·위험한 거래) 다른 장이 나오게 바꾸는 값
## 고를 수 있는 진화가 있으면 그 n 장 가운데 한 자리에 반드시 넣는다.
## loot: 방금 쓰러뜨린 구역 보스 id. 그 보스의 카드 셋 가운데 하나가 n 장 뒤에 한 장 더 붙는다 (salt 가 바뀌면 다음 카드로 넘어간다)
func roll_upgrades(p: Player, n: int, salt := 0, loot := "") -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([rng.seed, zone, p.idx, pick_n, salt])
	var mine: Array = []
	var com: Array = []
	var must: Array = []
	var lt: Array = []
	for u in p.upgrades:
		if not can_pick(p, u): continue
		if u.has("loot"):
			if u.loot == loot and not u.get("heir", false): lt.append(u)
			continue
		if u.has("evo"):
			must.append(u)
			continue
		(com if u.get("common", false) else mine).append(u)
	for arr in [mine, com]:
		for i in range(arr.size() - 1, 0, -1):
			var j := r.randi() % (i + 1)
			var t = arr[i]; arr[i] = arr[j]; arr[j] = t
	var out_: Array = []
	var cnt := {"def": 0}          # 람다 안에서 바꾸므로 사전에 둔다
	var take := func(arr: Array, k: int) -> void:
		var got := 0
		for u in arr.duplicate():
			if got >= k or out_.size() >= n: break
			if u.get("cat", "atk") == "def":
				if cnt.def >= C.PICK.def_max: continue
				cnt.def += 1
			out_.append(u); arr.erase(u); got += 1
	take.call(mine, C.PICK.uniq)
	take.call(com, n - out_.size())
	take.call(mine, n - out_.size())
	# 공격 카드가 하나도 없으면 마지막 장을 공격 카드로 바꾼다
	if not out_.any(func(u): return u.get("cat", "atk") == "atk"):
		for arr in [com, mine]:
			var atk: Array = arr.filter(func(u): return u.get("cat", "atk") == "atk")
			if not atk.is_empty() and not out_.is_empty():
				out_[out_.size() - 1] = atk[0]
				break
	# 진화는 마지막 자리를 바꿔 넣는다 (여럿이면 판마다 다른 하나)
	if not must.is_empty():
		if not out_.is_empty(): out_.pop_back()
		out_.append(must[r.randi() % must.size()])
	if not lt.is_empty(): out_.append(lt[posmod(hash([rng.seed, zone, p.idx, "loot"]) + salt, lt.size())])
	return out_

## 출발 카드: 그 캐릭터의 고유 카드 n 장 (공용·진화·보스 카드 없이). 판의 시드와 사람으로 정해져 양쪽이 같다
func roll_start(p: Player, n: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([rng.seed, p.idx, "start"])
	var mine: Array = p.upgrades.filter(func(u): return can_pick(p, u) and not (u.get("common", false) or u.has("loot") or u.has("evo") or u.get("instant", false)))
	var o: Array = []
	while o.size() < n and not mine.is_empty(): o.append(mine.pop_at(r.randi() % mine.size()))
	return o

## 강화 고르기 화면의 고른 것을 적용한다 (양쪽에서 같은 id 로 부른다).
## 갈림길: "ev:rest" 쉼터(목숨 +1, 호스트가 정한다), "ev:deal:<저주 id>" 위험한 거래(저주를 받고 강화를 하나 더 고른다. 아직 고르는 중),
## "ev:cleanse:<저주 id>" 정화, "ev:supply" 보급, "ev:trade" 교환소의 값, "ev:done" 마침. 대장간은 그 카드의 id 를 그대로 보낸다
func apply_upgrade(p: Player, id: String) -> void:
	if id == "ev:rest":
		if auth and lives < max_lives:
			lives += 1
			out.append(["hl", lives])
			emit("heal", p)
		p.set_meta("chose", pick_n)
		return
	if id == "ev:full":     # 더 고를 카드가 없을 때: 버스트 가득
		p.gauge = 100.0
		p.set_meta("chose", pick_n)
		return
	if id == "ev:done":     # 갈림길을 마쳤다 (고른 것은 이미 적용했다)
		p.set_meta("chose", pick_n)
		return
	if id == "ev:trade":    # 교환소의 값: 목숨 하나 (혼자서만. 고른 보스 카드가 바로 뒤에 온다)
		lives = maxi(1, lives - 1)
		return
	if id == "ev:supply":
		p.rerolls += 1
		p.banish += 1
		p.gauge = 100.0
		p.set_meta("chose", pick_n)
		return
	if id.begins_with("ev:cleanse:"):
		lift_curse(p, id.substr(11))
		p.set_meta("chose", pick_n)
		return
	if id.begins_with("ev:deal:"):
		add_curse(p, id.substr(8))
		return
	# "pre:<id>": 강화는 적용하되 아직 고르는 중 (뒤에 갈림길이 남았다)
	if id.begins_with("pre:"):
		apply_upgrade(p, id.substr(4))
		p.remove_meta("chose")
		return
	for u in p.upgrades:
		if u.id != id: continue
		if not u.get("instant", false):
			p.up[id] += 1
			p.picked.append(u.name)
		if u.has("apply"): u.apply.call(self, p, p.up[id])
		p.set_meta("chose", pick_n)
		emit("upgrade", u, p)

## 저주를 건다 (cfg CURSES). 양쪽에서 같은 순서로 불린다
func add_curse(p: Player, cid: String) -> void:
	if p.curses.has(cid): return
	var cu: Dictionary = {}
	for c in C.CURSES:
		if c.id == cid: cu = c
	if cu.is_empty(): return
	p.curses.append(cid)
	p.picked.append("저주: " + cu.name)
	_curse_mods(p)
	emit("curse", cu, p)

## 저주 하나를 푼다 (갈림길의 정화)
func lift_curse(p: Player, cid: String) -> void:
	if not p.curses.has(cid): return
	p.curses.erase(cid)
	for c in C.CURSES:
		if c.id == cid: p.picked.append("정화: " + c.name)
	_curse_mods(p)
	emit("heal", p)

## 가진 저주로 배율(cm)을 다시 셈한다
func _curse_mods(p: Player) -> void:
	p.cm = {"dash_cd": 1.0, "slow": 1.0, "charge": 1.0, "inv": 0.0}
	for c in C.CURSES:
		if not p.curses.has(c.id) or not p.cm.has(c.id): continue
		if c.id == "inv": p.cm.inv = C.INV_TIME * c.v
		else: p.cm[c.id] = c.v

## 맞은 뒤 무적 시간
func inv_time(p: Player) -> float:
	return C.INV_TIME + p.mods.inv - p.cm.inv

## 위험한 거래에서 받을 저주: 아직 없는 것 중 하나 (판의 시드·구역·사람으로 정해져 양쪽이 같다). 다 받았으면 빈 문자열
func deal_curse(p: Player) -> String:
	var left: Array = C.CURSES.filter(func(c): return not p.curses.has(c.id))
	if left.is_empty(): return ""
	return left[absi(hash([rng.seed, zone, p.idx, "curse"])) % left.size()].id

# ══ 코옵 동기화
## 호스트 → 게스트: 자주 바뀌는 상태.
func snapshot() -> Array:
	var ps: Array = []
	for p in players: ps.append([p.x, p.y, p.focus_in, p.gauge, p.gone, p.graze_n])
	var fs := PackedFloat32Array()
	for e in foes:
		if not e.dead: fs.append_array([e.id, e.x, e.y, e.hp])
	return [tick, score, lives, phase, pt, ps, fs]

func apply_snapshot(s: Array) -> void:
	score = s[1]; lives = s[2]
	if phase != s[3]: phase = s[3]
	pt = s[4]
	for i in s[5].size():
		var p: Player = players[i]
		var d: Array = s[5][i]
		var was := p.gauge
		p.gauge = d[3]
		p.gone = d[4]
		if p.local:
			if was < 100.0 and p.gauge >= 100.0: emit("gaugeFull")
			continue
		p.tx = d[0]; p.ty = d[1]; p.focus_in = d[2]
		var gn: int = int(d[5]) - p.graze_n
		if gn > 0:
			p.graze_n = d[5]
			for _i in min(gn, 30): emit("graze", p)
	var fs: PackedFloat32Array = s[6]
	var seen := {}
	for i in range(0, fs.size(), 4):
		var e: Foe = _foe_by_id.get(int(fs[i]))
		if e == null: continue
		seen[e.id] = true
		e.tx = fs[i + 1]; e.ty = fs[i + 2]
		if fs[i + 3] < e.hp: e.flash = 0.05
		e.hp = fs[i + 3]
	# 호스트 쪽에 더는 없는 적은 정리한다 (사건을 놓쳤을 때의 안전장치)
	for e2 in foes:
		if seen.has(e2.id) or e2.boss: e2.v.erase("miss")
		else:
			e2.v["miss"] = int(e2.v.get("miss", 0)) + 1
			if e2.v["miss"] > 12:
				e2.dead = true
				_foe_by_id.erase(e2.id)

## 게스트 → 호스트: 자기 기체 상태.
func guest_state() -> Array:
	return [me.x, me.y, me.focus_in, me.graze_n] + ([duel.tx, duel.fire] if duel.get("side", "") == "boss" else [])

func apply_guest_state(idx: int, s: Array) -> void:
	var p: Player = players[idx]
	if s.size() > 5 and duel.get("side", "") == "ch":   # 보스를 맡은 게스트: 가고 싶은 자리와 쏘기
		if not duel.own: duel.tx = float(s[4])
		duel.fire = bool(s[5])
		return
	p.tx = s[0]; p.ty = s[1]; p.focus_in = s[2]
	var n: int = int(s[3]) - p.graze_n
	if n > 0:
		p.graze_n = s[3]
		apply_graze(p, min(n, 30))
		for _i in min(n, 30): emit("graze", p)

## 호스트가 받은 게스트 요청.
func apply_request(idx: int, r: Array) -> void:
	var p: Player = players[idx]
	match r[0]:
		"hit":
			var b: Bullet = _bul_by_id.get(r[1])
			if b and not b.dead:
				_drop_bullet(b)
				_cleared.append(b.id)
			hit_player(p)
		"dc": if duel.get("side", "") == "ch": Duel.command(self, str(r[1]), float(r[2]), float(r[3]))
		"burst": do_burst(p)
		"dash": remote_dash(idx, r[1], r[2], r[3], r[4])
		"kv":   # 게스트가 알린 캐릭터 고유 사건 (kit_tell)
			if p.def.has_method("on_kit"): p.def.on_kit(self, p, r[1])

## 게스트가 받은 사건.
func apply_event(e: Array) -> void:
	match e[0]:
		"b": _mk_bullet(e[1], e[2], e[3], e[4], e[5], e[6], e[7])
		"l": _mk_beam(e[1], e[2], e[3], e[4])
		"mo": _apply_morph(e[1], e[2])
		"bh": _apply_hold(e[1], e[2], e[3])
		"rl": if e[1] < players.size(): Relics.on_net(self, players[e[1]], e[2], e[3])   # 보스 카드의 장면
		"F": _efx_local(e[1], e[2], e[3], e[4])
		"vs": Envs.put(self, e[1])                 # 구역 환경: 물건이 생김
		"ve": Envs.apply(self, e[1], e[2], e[3])   # 구역 환경: 물건에 일어난 일
		"S": emit("sfx", e[1], [e[2], e[3]])   # 호스트 패턴의 효과음 (sfx net)
		"Z": _tstop_local(e[1], e[2], e[3], e[4])
		"an": announce(e[1], e[2], e[3])
		"x":
			for id in e[1]:
				var b: Bullet = _bul_by_id.get(id)
				if b == null or b.dead: continue
				_drop_bullet(b)
				if fx.size() < 60: add_fx("hit", b.x, b.y)
				emit("bulletCleared", b)
		"f":
			var w = Content.world(e[2])
			var f := Foe.new()
			f.id = e[1]; f.key = e[3]; f.def = Envs.FOES[e[3]] if Envs.FOES.has(e[3]) else w.enemies[e[3]]
			f.x = e[4]; f.y = e[5]; f.tx = f.x; f.ty = f.y
			f.r = f.def.r
			f.nohome = f.def.get("nohome", false) or (f.def.get("env", false) and boss != null)
			f.hp = 1e9; f.mx = 1.0
			foes.append(f)
			_foe_by_id[f.id] = f
		"B":
			var w2 = Content.world(e[2])
			world = w2   # 보스 러시는 보스마다 세계가 바뀐다
			var f2 := Foe.new()
			var mi: int = e[5] if e.size() > 5 else -1
			f2.id = e[1]; f2.boss = true
			if mi >= 0: f2.def = w2.midbosses[mi]
			else: f2.def = Content.boss_def(w2, e[6]) if e.size() > 6 else w2.boss
			f2.x = W / 2; f2.y = -40.0; f2.tx = f2.x; f2.ty = f2.y
			f2.r = f2.def.r
			f2.mx = e[3] if e.size() > 3 else -1.0
			f2.hp = f2.mx if f2.mx > 0.0 else 1e9
			f2.state = "enter"
			if e.size() > 4: f2.dims = e[4]
			if e.size() > 7: f2.eord = e[7]
			dim_id = ""
			foes.append(f2)
			_foe_by_id[f2.id] = f2
			boss = f2
			emit("bossSpawn", f2)
		"k", "g":
			var f3: Foe = _foe_by_id.get(e[1])
			if f3:
				f3.dead = true
				_foe_by_id.erase(f3.id)
				if e[0] == "k":
					add_fx("pop", f3.x, f3.y)
					emit("kill", f3)
		"hs": _drop_heart(e[2], e[3]); hearts[-1].id = e[1]
		"hp":
			for h in hearts:
				if h.id == e[1]: h.dead = true
			lives = e[2]
			emit("heal", players[e[3]])
		"bs":
			if boss:
				boss.state = e[1]; boss.st = 0.0
		"bp":
			if boss:
				boss.phase = e[1]
				emit("bossShift", boss, e[1])
		"ba":
			if boss:
				boss.anim = "attack"; boss.anim_t = 0.0
				boss.anim_mo = e[1] if e.size() > 1 else ""
		"bd":
			if boss:
				shake = 0.6; flash = 0.25
				add_fx("boom", boss.x, boss.y)
				emit("bossDown", boss)
		"bg":
			if boss:
				boss.dead = true
				_foe_by_id.erase(boss.id)
				emit("bossGone", boss)
				boss = null
				polar = 0
		"z":
			_heir()
			zone = e[1]
			is_final = zone >= C.ZONES
			if e.size() > 4 and int(e[4]) > 0: _deep_layer(int(e[4]))
			world = Content.world(e[2])
			zone_boss = Content.boss_def(world, e[3]) if e.size() > 3 else world.boss
			if rush and e.size() > 3 and zone_boss.id != e[3]: zone_boss = find_fight(e[3]).get("def", zone_boss)
			bul.clear(); shots.clear(); beams.clear(); _bul_by_id.clear()
			if ended != "start": ended = ""   # 출발 카드를 고르는 중이면 그대로 (첫 구역)
			if zone > 0: pick_n += 1
			_enter_zone()
		"w": emit("bossWarn")
		"mw": emit("midWarn")
		"dq": ended = "quit"   # 방장이 더 내려가지 않고 마쳤다
		"c":
			if e.size() > 1: lives = e[1]
			emit("zoneClear")
		"hl": lives = e[1]
		"fl":
			lives = e[2]
			players[e[1]].ward = e[3]
			_flaw_fx(players[e[1]])
		"pl":
			polar = int(e[1])
			emit("polar", polar)
		"e":
			ended = e[1]
			score = e[2]
			if e.size() > 3: set_stats(e[3])
			if e.size() > 4: duel.res = e[4]
		"du": Duel.apply(self, e)
		"dw": players[e[1]].ward = e[2]
		"ph":
			var p: Player = players[e[1]]
			lives = e[2]
			p.inv = inv_time(p)
			_hit_fx(p)
			emit("playerHit", p)
			if lives <= 0: _all_down()
		"u":
			var p2: Player = players[e[1]]
			p2.gauge = 0.0
			p2.inv = max(p2.inv, 3.0)
			burst_anim(p2)
			_skin_mark(p2)
			p2.def.burst(self, p2)
			emit("burst", p2)
		"d":
			if not players[e[1]].local: remote_dash(e[1], e[2], e[3], e[4], e[5])
		"up": apply_upgrade(players[e[1]], e[2])
		"kv":   # 캐릭터 고유 사건 (kit_event)
			var kp: Player = players[e[1]]
			if kp.def.has_method("on_kit"): kp.def.on_kit(self, kp, e[2])
		"pw":
			var wp: Player = players[e[1]]
			players[e[3] if e.size() > 3 else e[1]].ward = e[2]
			wp.inv = inv_time(wp)
			_ward_fx(wp)
		"sc":   # 출발 카드를 모두 골랐다
			ended = ""
			pick_n += 1
		"m":
			ended = ""
			pick_n += 1
		"lk": _kill_beams_at(e[1], e[2], e[3])
		"fv":
			var f5: Foe = _foe_by_id.get(e[1])
			if f5: f5.v[e[2]] = e[3]
		"fs":
			var f4: Foe = _foe_by_id.get(e[1])
			if f4:
				f4.stun_t = e[2]; f4.slow_t = e[3]; f4.slow_k = e[4]; f4.vuln_t = e[5]
		"bsl":
			bslow_t = e[1]; bslow_k = e[2]

## 플레이테스트용 상태 요약.
func state() -> Dictionary:
	var p := me
	return {
		"zone": zone + 1, "world": world.id if world else "", "phase": phase, "lives": lives,
		"player": {"x": roundi(p.x), "y": roundi(p.y), "gauge": roundi(p.gauge), "dash_cd": p.dash_cd},
		"foes": foes.size(), "bullets": bul.size(), "shots": shots.size(), "beams": beams.size(),
		"boss": {"name": boss.def.name, "hp": roundi(boss.hp), "phase": boss.phase, "state": boss.state} if boss else null,
		"score": score, "shop": players.map(func(q): return q.upgrades.filter(func(u): return u.get("shop", false)).map(func(u): return u.id)), "upgrades": p.picked,
	}
