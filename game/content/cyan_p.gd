# 시안 — 해커 소녀 (보스였던 캐릭터). 폐허 도시의 두 번째 구역 보스. FA 시리즈의 관제사였던 건방진 천재.
# 키트: 따라가는 커서 탄(양옆에서 커서가 '딸깍' 맺혔다가 적을 쫓는다) /
#       패킷 전송(기체 위 양옆에 홀로그램 창이 열려 가장 가까운 적에게 물결치는 데이터 탄 줄기. 가까울수록 셈) /
#       글리치 순간이동(나타날 자리에 색 분리 표식이 먼저 맺히고, 몸이 지지직 찢어지며 건너뛴다) /
#       버스트 '시스템 다운'(화면에 오류 창이 바둑판으로 번갈아 열려 적 탄을 삼키고 안의 적을 친다. 진행 막대가 0→100% 차는 동안
#       적은 경직(공용 묶음. 보스는 느려짐), 100%에서 '재부팅' 섬광이 화면의 적을 친다. 게임은 멈추지 않는다).
# 보스 때의 기술을 살렸다: 커서 탄 → 기본, 패킷 전송(조준 줄기·쏟아붓기) → 보조와 변형 '쏟아붓기', 글리치·랙 고리 → 대시와 '랙',
#       방화벽 → 보조 변형 '방화벽', 시스템 다운(오류 창 바둑판·진행 막대) → 버스트, 팝업 광고 → '팝업', 선택 영역 → 버스트 변형 '선택 영역'.
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 이펙트는 보스 것(assets/fx/cyan-*)을 다시 쓰고, 탄은 코드로 그린다.
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·묶음·느림·취약은 g.hurt·g.stun·g.slow·g.vuln 이 호스트에서만 준다.
# 탄을 지우는 것(오류 창·방화벽·오류 잔상·패킷 손실)은 g.block_bullet.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")
const UP := -PI / 2.0
const DOWNA := PI / 2.0
const CYAN := Color("4af0e8")
const PINK := Color("ff5fc8")
const PALE := Color("c8fffb")
const NAVY := Color("101830")
const GOLD := Color("ffd860")

var id := "cyan"
var name := "시안"
var title := "해커 소녀"
var asset := "cyan"            # assets/characters/cyan-sheet.png (없으면 임시 실루엣). 초상화는 보스 것(assets/bosses/cyan-portrait-*)
var color := Color("4af0e8")
var unlock := true
var unlock_boss := "cyan"      # 보스 시안을 한 번 쓰러뜨려야 해금할 수 있다 (가격 cfg BOSS_UNLOCK_PRICE)
var boss_of := "cyan"          # 혼자 할 때 보스 시안이 나오지 않는다 (폐허 도시에는 다른 구역 보스가 나온다)
var burst_name := "시스템 다운"
# 대화 표정: 보스 초상화는 base·smug·flustered 셋뿐이라, 대본이 쓰는 다른 표정 이름을 이어 준다
# (웃음·장난·뿌듯함 → smug, 당황·화·놀람·울먹임·뾰로통 → flustered, 진지·차분·슬픔 → base. 로그 이야기에서는 장난이 멎고 얼굴이 가라앉는다)
var face_alias := {"laugh": "smug", "grin": "smug", "smile": "smug", "smirk": "smug", "proud": "smug", "lewd": "smug",
	"angry": "flustered", "pout": "flustered", "surprised": "flustered", "shock": "flustered", "cry": "flustered", "teary": "flustered", "damaged": "flustered",
	"serious": "base", "cold": "base", "stern": "base", "resolute": "base", "soft": "base", "sad": "base", "lonely": "base"}
# 대시: 글리치 순간이동 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "teleport"}

# ── 기본: 커서 탄. gap 초마다 양옆(dx, dy) 번갈아 커서가 hold 초 동안 '딸깍' 맺혔다가(판정 없음, 적 쪽으로 고개를 돌린다)
#    sp0 으로 출발해 acc 로 sp 까지, turn0 → turn 으로 쫓는다. 처음 방향은 위에서 바깥으로 kick(저속이면 focus) (임시값)
const CUR := {"gap": 0.12, "dmg": 6.4, "hold": 0.07, "sp0": 120.0, "sp": 470.0, "acc": 1900.0, "turn0": 2.4, "turn": 7.5,
	"dx": 13.0, "dy": -10.0, "kick": 0.35, "focus": 0.1, "range": 340.0, "life": 2.2}
# ── 보조: 패킷 전송. every 초마다 기체 위 양옆(dx, dy)에 홀로그램 창이 open 초 동안 열리고, gap 초 간격으로 n 개의 데이터 탄을
#    가장 가까운 적(창에서 range 안)에게 쏜다. 탄은 wave(라디안)·wf(빠르기)로 물결친다. 피해는 날아간 시간 flat 초까지 near, slow 초에 far (가까울수록 셈) (임시값)
const PKT := {"every": 1.2, "first": 0.3, "open": 0.22, "n": 6, "gap": 0.045, "linger": 0.25, "sp": 360.0, "wave": 0.22, "wf": 24.0,
	"near": 2.8, "far": 2.6, "flat": 0.12, "slow": 0.6, "range": 360.0, "life": 1.3, "dx": 24.0, "dy": -34.0, "sc": 0.45}
# ── 버스트 시스템 다운 (임시값)
#   crash 초 동안 'SYSTEM DOWN' 경고 판이 뜨고, 그 뒤 fill 초(버스트 지속 배율) 동안 진행 막대가 0 → 100% 찬다.
#   그동안 오류 창이 바둑판(COLS×ROWS) 한 색 칸씩 swap 초마다 번갈아 열린다(창 하나 swap + lap 초). 열린 창은 적 탄을 삼키고 안의 적에게 초당 dps.
#   막대가 차는 동안 화면의 적은 묶인다(보스는 boss_k 느려짐). 100% 에서 재부팅 섬광: 화면의 적 모두 fin, 탄 모두 지움. after 초 뒤 끝
const DOWN := {"crash": 0.5, "fill": 2.6, "swap": 0.45, "lap": 0.25, "sc": 0.9, "dps": 40.0, "fin": 360.0, "boss_k": 0.15, "after": 0.6, "dlg_y": 250.0}
const COLS := [46.0, 135.0, 224.0]
const ROWS := [56.0, 128.0, 200.0, 272.0, 344.0, 416.0]

# ── 고유 강화 수치 (임시값)
const DBL := {"k": 0.56}                                                               # 더블클릭: 한 번에 양옆 둘, 하나 k 배
const SUDO := {"gap": 0.45, "dmg": 27.0, "pen": 2, "r": 6.0, "sp": 400.0, "turn": 5.5, "sc": 1.5}   # 관리자 권한
const LAG := {"every": [4, 3], "k": [0.5, 0.5], "back": 16.0, "hold": 0.14}             # 랙: 맞힌 커서 every 개마다 하나가 되감겨 한 번 더
const HACK := {"need": 10, "keep": 3.0, "t": [3.0, 4.0], "vuln": [0.10, 0.12], "slow": 0.3}   # 해킹 표식
const POP := {"n": 8, "dmg": 1.5, "sp": 200.0, "turn": 3.0, "range": 170.0, "life": 0.9}    # 팝업: 창이 닫힐 때 데이터 고리
const DUMP := {"rows": 5, "gap": 0.06, "cols": 2, "dx": 5.0, "sp": 280.0, "dmg": 1.15, "range": 360.0, "y": 44.0, "sc": 0.5}   # 쏟아붓기
const WALL := {"dx": 34.0, "hp": 6, "regrow": 2.0, "dps": 26.0, "w": 3.0}             # 방화벽: 두 창 사이 레이저 줄
const SEL := {"drag": 0.35, "gap": 0.5, "dmg": 16.0, "cur": 6.0}                        # 선택 영역
const RESTORE := {"max": 30, "dmg": 5.0}                                                # 휴지통 복원
const OC := {"t": 8.0, "k": 0.75, "sub": 0.7}                                          # 오버클럭
const ERR := {"delay": 0.45, "n": 10, "dmg": 4.0, "r": 22.0, "turn": 3.0, "range": 180.0, "sc": 0.5}   # 오류 잔상
const LOSS := {"r": 30.0, "dmg": 18.0, "cd": 0.8}                                       # 패킷 손실
const BACKDOOR := {"every": 2, "r": 48.0}                                              # 진화 백도어: 해킹된 적에게는 랙이 every 개마다, 쓰러지면 반지름 r 로 해킹이 옮는다 (임시값)
# ── 상점 카드 (extras, 임시값)
# 드래그: 대시한 두 점을 모서리로(둘레로 pad 만큼 넓게) 선택 상자. delay 초 뒤 안의 적에게 dmg, 적 탄은 n 발까지 지운다. 비스듬히 갈수록 상자가 커진다
const DRAG := {"pad": 14.0, "delay": 0.3, "dmg": 20.0, "n": 10}
# 화면 분할: 화면 좌우 끝 edge 안에 있을 때 열린 창은 데이터 탄을 more 발(쏟아붓기는 rows 줄) 더 쏜다
const SNAP := {"edge": 46.0, "more": 5, "rows": 2}

var stats := {"speed": 160.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"킥킥, 로그 확인 끝~ 이번 판도 내 승리로 저장해 둘게?\"", "lose": "\"……에이, 랙 걸렸어. 방금 건 무효야, 무효! 다시 접속할 거거든?\""}
var info := {
	"world": "폐허 도시 하늘",
	"intro": "폐허 도시의 하늘에 홀로그램 창을 띄워 놓고 노는 사설 해커. 몸집이 작고 하는 짓은 건방진 꼬마 같지만, 검열된 것을 세상에 풀어 버리는 천재다. 빅 브라더의 정체를 캐는 중이고, 그 힌트를 미끼로 한 거래에 응해 FA-01 폐기 작전의 관제를 맡았던 적이 있다. 그런데 빅 브라더가 균열마저 이용해 다른 세계를 칠 준비를 하자, 이번에는 그것을 막으러 나섰다.",
	"trait": "양옆에서 맺히는 커서가 꾸준히 적을 쫓는다. 홀로그램 창을 열어 가까운 적에게 데이터 탄 줄기를 쏟아붓는다.",
	"skills": [
		["기본 공격", "커서 탄. 양옆에서 커서가 '딸깍' 맺혔다가 적을 쫓아간다."],
		["보조", "패킷 전송. 기체 위 양옆에 홀로그램 창이 열려, 가장 가까운 적에게 물결치는 데이터 탄 줄기를 쏜다. 가까울수록 세다."],
		["버스트", "시스템 다운. 화면에 오류 창이 바둑판으로 번갈아 열려 적 탄을 삼키고, 진행 막대가 차는 동안 적이 굳는다(보스는 느려진다). 100% 가 되면 재부팅 섬광이 화면의 적을 모두 친다."],
		["대시", "글리치 순간이동. 나타날 자리에 색 분리 표식이 먼저 맺히고, 몸이 지지직 찢어지며 건너뛴다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "dblclick", "branch": "기본 · 변형", "name": "더블클릭", "max": 1, "cat": "atk", "excl": ["sudo"],
			"desc": func(_lv): return "커서가 양옆에서 한 번에 둘씩 맺힌다(하나 피해 %d%%)." % roundi(DBL.k * 100.0)},
		{"id": "sudo", "branch": "기본 · 변형", "name": "관리자 권한", "max": 1, "cat": "atk", "excl": ["dblclick"],
			"desc": func(_lv): return "커서 대신 %.2f초마다 큰 금빛 관리자 커서 하나(피해 %d, 적 %d명 꿰뚫음)가 적을 쫓는다." % [SUDO.gap, SUDO.dmg, SUDO.pen + 1]},
		{"id": "lag", "branch": "기본", "name": "랙", "max": 2, "cat": "atk",
			"desc": func(lv): return ("적을 맞힌 커서 %d개 중 하나가 '되감겨' 조금 뒤에서 다시 나타나 한 번 더 쫓는다(피해 %d%%)." % [LAG.every[0], roundi(LAG.k[0] * 100.0)]) if lv == 1 \
				else "%d개 중 하나가 되감기고, 되감긴 커서 피해 %d%%." % [LAG.every[1], roundi(LAG.k[1] * 100.0)]},
		{"id": "hackmark", "branch": "보조", "name": "해킹 표식", "max": 2, "cat": "atk",
			"desc": func(lv): return ("데이터 탄이 %d번 맞힌 적은 %d초 동안 해킹된다: 받는 피해 +%d%%, 움직임과 쏘기가 %d%% 느려진다(보스는 조금)." % [HACK.need, HACK.t[0], roundi(HACK.vuln[0] * 100.0), roundi(HACK.slow * 100.0)]) if lv == 1 \
				else "커서도 해킹을 쌓는다. 해킹 %d초, 받는 피해 +%d%%." % [HACK.t[1], roundi(HACK.vuln[1] * 100.0)]},
		{"id": "popup", "branch": "보조", "name": "팝업", "max": 2, "cat": "atk",
			"desc": func(lv): return ("홀로그램 창이 닫힐 때 데이터 탄 %d개가 고리로 터져 가까운 적을 쫓는다(피해 %.1f)." % [POP.n, POP.dmg]) if lv == 1 \
				else "머리 위에 분홍 팝업 창이 하나 더 열렸다가 닫히며 터진다(줄기는 쏘지 않는다)."},
		{"id": "dump", "branch": "보조 · 변형", "name": "쏟아붓기", "max": 1, "cat": "atk", "excl": ["firewall"],
			"desc": func(_lv): return "창이 가까운 적들의 머리 위에 열려, 데이터 탄 %d줄을 아래로 쏟아붓는다(한 개 피해 %.1f, 거리와 상관없음)." % [DUMP.rows, DUMP.dmg]},
		{"id": "firewall", "branch": "보조 · 변형", "name": "방화벽", "max": 1, "cat": "atk", "excl": ["dump"],
			"desc": func(_lv): return "양옆 창이 열린 채로 머리 위에 남고, 두 창 사이에 레이저 줄을 친다. 닿은 적 탄을 지우고(%d개 지우면 %d초 동안 꺼짐), 닿은 적에게 초당 %d." % [WALL.hp, WALL.regrow, WALL.dps]},
		{"id": "select", "branch": "버스트 · 변형", "name": "선택 영역", "max": 1, "cat": "atk", "excl": ["restore"],
			"desc": func(_lv): return "진행 막대가 차는 동안 가장 강한 적에 선택 상자를 그린다. %.1f초마다 테두리 레이저(피해 %d)와 네 귀퉁이 커서(하나 %d)가 그 적을 친다." % [SEL.gap, SEL.dmg, SEL.cur]},
		{"id": "restore", "branch": "버스트 · 변형", "name": "휴지통 복원", "max": 1, "cat": "atk", "excl": ["select"],
			"desc": func(_lv): return "오류 창이 삼킨 적 탄을 휴지통에 모았다가, 재부팅 때 커서로 복원해 적을 쫓게 한다(최대 %d개, 피해 %d)." % [RESTORE.max, RESTORE.dmg]},
		{"id": "overclock", "branch": "버스트", "name": "오버클럭", "max": 2, "cat": "atk",
			"desc": func(lv): return ("재부팅 뒤 %d초 동안 커서를 %d%% 더 자주 쏜다." % [OC.t, roundi((1.0 / OC.k - 1.0) * 100.0)]) if lv == 1 \
				else "그동안 패킷 전송도 %d%% 더 자주 한다." % roundi((1.0 / OC.sub - 1.0) * 100.0)},
		{"id": "errtrail", "branch": "대시 · 변형", "name": "오류 잔상", "max": 1, "cat": "atk", "excl": ["cyan_drag"],
			"desc": func(_lv): return "순간이동으로 떠난 자리에 오류 창이 남았다가 %.2f초 뒤 데이터 탄 %d개의 고리로 터진다(피해 %d, 둘레 적 탄 지움)." % [ERR.delay, ERR.n, ERR.dmg]},
		{"id": "packetloss", "branch": "대시", "name": "패킷 손실", "max": 2, "cat": "util",
			"desc": func(lv): return ("나타나는 자리의 색 분리 표식이 둘레(반지름 %d)의 적 탄을 지우고(피한 것으로 센다) 적에게 %d." % [LOSS.r, LOSS.dmg]) if lv == 1 \
				else "대시 대기 시간 -%d%%." % roundi((1.0 - LOSS.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= LOSS.cd},
		# 진화: 랙 + 해킹 표식을 모두 최대로 모으면 나온다
		{"id": "evo_cyan", "branch": "진화", "name": "백도어", "max": 1, "cat": "atk", "evo": ["lag", "hackmark"],
			"desc": func(_lv): return "해킹된 적을 맞힌 커서는 %d개 중 하나가 되감긴다. 해킹된 적이 쓰러지면 둘레 적에게 해킹이 옮는다." % BACKDOOR.every},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "cyan_drag", "branch": "대시 · 변형", "name": "드래그", "max": 1, "cat": "atk", "excl": ["errtrail"],
			"desc": func(_lv): return "떠난 자리와 나타난 자리를 모서리로 선택 상자를 그린다. 안의 적에게 피해 %d, 적 탄은 %d발까지 지운다." % [DRAG.dmg, DRAG.n]},
		{"id": "cyan_snap", "branch": "보조", "name": "화면 분할", "max": 1, "cat": "atk",
			"desc": func(_lv): return "화면 왼쪽이나 오른쪽 끝(%d 안)에 붙어 있으면 창마다 데이터 탄을 %d발 더 쏜다." % [SNAP.edge, SNAP.more]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "sub_cd": PKT.first, "wins": [], "lag_n": 0, "hack": {}, "oc_t": 0.0,
		"wall_hp": WALL.hp, "wall_down": 0.0, "wall_fl": 0.0, "fw_t": 0.0, "errs": [], "tp": {}, "down": {}, "drags": []}
	var k: Dictionary = p.kit
	k.draw_cursor = func(c, s): _draw_cursor(c, g, s)
	k.draw_packet = func(c, s):
		var col: Color = s.get("col", CYAN)
		var q := Vector2(s.x, s.y)
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], q, col, 0.6, 1.4)
		# 데이터 탄: 진행 방향으로 누운 작은 비트 조각 (흰 심지 + 본색 테)
		var dir := Vector2.from_angle(s.ang)
		c.draw_line(q - dir * 2.0, q + dir * 1.5, Color(col, 0.95), 2.2)
		c.draw_line(q - dir * 1.0, q + dir * 1.0, Color(1, 1, 1, 0.95), 1.0)
	k.draw_sheet = func(c, s):
		var sh = g.A.fx.get(s.fx)
		if sh == null: return
		var fr: int = int(s.t * sh.fps * s.get("spd", 1.0))
		D.fx_frame(c, sh, fr, s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.cursor_hit = func(s, e): _cursor_hit(g, p, s, e)
	k.packet_hit = func(s, e):
		if k.n % 3 == 0: _vfx(g, p, "efx-pop-cyan", s.x, s.y, 0.45)
		if p.up.hackmark > 0: _hack(g, p, e, 1)
	g.on("kill", func(e, _o):
		# 진화 백도어: 해킹된 채 쓰러지면 둘레로 옮는다
		if p.up.get("evo_cyan", 0) > 0 and k.hack.has(e.id) and k.hack[e.id].t > 0.0: _infect(g, p, e)
		k.hack.erase(e.id))

## 보기용 이펙트 한 번 (판정 없음). spd 재생 빠르기
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE, spd := 1.0) -> void:
	var sh = g.A.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps / spd, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "spd": spd, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

## 섬광을 써도 되는가 (설정의 번쩍임 끄기를 따른다)
func _flash_ok(g, p) -> bool:
	return p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash

# ══ 기본 공격: 커서 탄
func _cursor(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 0.0, "dmg": CUR.dmg, "r": -999.0, "hold": CUR.hold, "turn": CUR.turn0, "range": CUR.range,
		"life": CUR.life, "trail_len": 3, "seed": k.n % 8, "owner": p.idx, "src": "main", "cur": true, "draw": k.draw_cursor, "on_hit": k.cursor_hit}
	s.merge(o, true)
	s.life += s.hold
	g.add_shot(s)
	return s

func _cursor_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	if (k.n % 3 == 0 or s.get("sudo", false)) and g.shots.size() < 320: _vfx(g, p, "efx-pop-cyan", s.x, s.y, 0.8 if s.get("sudo", false) else 0.5)
	if p.up.hackmark >= 2: _hack(g, p, e, 1)
	# 랙: 맞힌 커서가 되감겨 조금 뒤(지나온 길)에서 다시 맺힌다 (되감긴 커서는 다시 되감기지 않는다)
	if p.up.lag > 0 and not s.get("child", false):
		var lv: int = mini(p.up.lag, 2) - 1
		k.lag_n += 1
		# 진화 백도어: 해킹된 적에게는 더 자주 되감긴다
		var every: int = LAG.every[lv]
		if p.up.get("evo_cyan", 0) > 0 and k.hack.has(e.id) and k.hack[e.id].t > 0.0: every = BACKDOOR.every
		if k.lag_n % every == 0:
			var dir := Vector2.from_angle(s.ang)
			var q := Vector2(s.x, s.y) - dir * LAG.back
			_cursor(g, p, q.x, q.y, s.ang, {"dmg": s.dmg * LAG.k[lv], "hold": LAG.hold, "child": true, "lag": true, "sp0": 220.0,
				"sudo": s.get("sudo", false), "r1": s.get("r1", 4.0), "spmax": s.get("spmax", CUR.sp), "turn1": s.get("turn1", CUR.turn)})
			if g.shots.size() < 320: _vfx(g, p, "cyan-glitch", q.x, q.y, 0.5, Color(1, 1, 1, 0.8), 1.6)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.oc_t = max(0.0, k.oc_t - dt)
	var rate: float = p.mods.rate * (OC.k if k.oc_t > 0.0 else 1.0)
	# ── 기본: 커서 탄
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		var kick: float = lerp(CUR.kick, CUR.focus, p.focus)
		if p.up.sudo > 0:
			k.fire_cd += SUDO.gap * rate
			k.side = -k.side
			_cursor(g, p, p.x + k.side * 8.0, p.y - 16.0, UP + k.side * kick * 0.5, {"dmg": SUDO.dmg, "pen": SUDO.pen, "r1": SUDO.r, "hold": 0.1,
				"spmax": SUDO.sp, "turn1": SUDO.turn, "sudo": true, "sc": SUDO.sc, "trail_len": 4})
			_sfx(g, "tick", 0.2, 0.25)
		elif p.up.dblclick > 0:
			k.fire_cd += CUR.gap * rate
			for sd in [-1.0, 1.0]: _cursor(g, p, p.x + sd * CUR.dx, p.y + CUR.dy, UP + sd * kick, {"dmg": CUR.dmg * DBL.k})
		else:
			k.fire_cd += CUR.gap * rate
			k.side = -k.side
			_cursor(g, p, p.x + k.side * CUR.dx, p.y + CUR.dy, UP + k.side * kick)
	# 커서: 맺혀 있는 동안(hold)은 판정 없이 적 쪽으로 돌고, 그 뒤 빨라지며 쫓는다
	for s in g.shots:
		if s.dead or not s.get("cur", false) or s.owner != p.idx: continue
		if s.has("hold"):
			if s.t < s.hold: continue
			s.erase("hold")
			s.r = s.get("r1", 4.0)
			s.sp = s.get("sp0", CUR.sp0)
			s.turn = s.get("turn1", CUR.turn)
		s.sp = min(s.get("spmax", CUR.sp), s.sp + CUR.acc * dt)
	# ── 보조: 패킷 전송
	_update_sub(g, p, dt)
	# 데이터 탄: 물결치며 날고, 날아간 시간에 따라 피해가 준다 (가까울수록 셈)
	for s in g.shots:
		if s.dead or not s.get("pkt", false) or s.owner != p.idx: continue
		if s.has("a0"): s.ang = s.a0 + sin(s.t * PKT.wf + s.ph) * PKT.wave
		if s.get("fall", false): s.dmg = lerp(PKT.near, PKT.far, clamp((s.t - PKT.flat) / (PKT.slow - PKT.flat), 0.0, 1.0))
	_update_wall(g, p, dt)
	_update_hack(g, p, dt)
	_update_errs(g, p, dt)
	_update_drags(g, p, dt)
	_update_down(g, p, dt)
	if not k.tp.is_empty():
		k.tp.t += dt
		if k.tp.get("shown", false): k.tp.arr += dt
		if k.tp.t > 0.6: k.tp = {}

# ══ 보조: 패킷 전송
## 창 자리들: 양옆, 팝업 2단계면 머리 위에 분홍 팝업 창 하나 더 (0. 줄기·쏟아붓기 없이 닫힐 때 터지기만 한다)
func _slots(p) -> Array:
	var r: Array = [-1.0, 1.0]
	if p.up.popup >= 2: r.append(0.0)
	return r

func _win_pos(p, sd: float) -> Vector2:
	if sd == 0.0: return Vector2(p.x, p.y + PKT.dy - 22.0)
	var dx: float = WALL.dx if p.up.firewall > 0 else PKT.dx
	return Vector2(p.x + sd * dx, p.y + PKT.dy)

## 화면 분할: 기체가 화면 좌우 끝에 붙어 있는가 (-1 왼쪽, 1 오른쪽, 0 아님)
func _snap(p) -> int:
	if p.up.cyan_snap <= 0: return 0
	return -1 if p.x < SNAP.edge else (1 if p.x > C.W - SNAP.edge else 0)

func _update_sub(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var dump: bool = p.up.dump > 0
	var every: float = PKT.every * (OC.sub if k.oc_t > 0.0 and p.up.overclock >= 2 else 1.0)
	if p.up.firewall > 0: k.fw_t += dt
	k.sub_cd -= dt
	if not p.firing: k.sub_cd = max(k.sub_cd, 0.15)
	elif k.sub_cd <= 0.0:
		var targets: Array = _targets(g, p, DUMP.range if dump else PKT.range)
		if targets.is_empty(): k.sub_cd = 0.15
		else:
			k.sub_cd += every
			var slots: Array = _slots(p)
			var more: int = 0 if _snap(p) == 0 else (SNAP.rows if dump else SNAP.more)
			for i in slots.size():
				var w := {"sd": slots[i], "t": 0.0, "n": 0, "cd": PKT.open, "dump": dump and slots[i] != 0.0, "ad": slots[i] == 0.0,
					"hide": p.up.firewall > 0 and slots[i] != 0.0, "max": (DUMP.rows if dump else PKT.n) + more}
				if w.ad:
					w.life = PKT.open + PKT.n * PKT.gap + PKT.linger
				elif dump:
					w.e = targets[i % targets.size()]
					w.x = w.e.x + (i - (slots.size() - 1) / 2.0) * 6.0 * float(targets.size() == 1)
					w.y = max(14.0, w.e.y - DUMP.y)
					w.life = PKT.open + w.max * DUMP.gap + PKT.linger
				else:
					w.life = PKT.open + w.max * PKT.gap + PKT.linger
				k.wins.append(w)
			_sfx(g, "tick", 0.1, 0.3)
	for w in k.wins:
		w.t += dt
		if w.dump and not w.e.dead:
			w.x = lerp(w.x, w.e.x, min(1.0, dt * 8.0))
			w.y = lerp(w.y, max(14.0, w.e.y - DUMP.y), min(1.0, dt * 8.0))
		w.cd -= dt
		if w.ad: continue
		if not p.firing:
			w.cd = max(w.cd, 0.0)
			continue
		if w.dump:
			while w.n < w.max and w.cd <= 0.0:
				w.cd += DUMP.gap
				w.n += 1
				for c in DUMP.cols:
					_packet(g, p, w.x + (c - (DUMP.cols - 1) / 2.0) * DUMP.dx, w.y + 9.0, DOWNA, {"sp": DUMP.sp, "dmg": DUMP.dmg, "col": PINK, "life": 1.0})
		else:
			while w.n < w.max and w.cd <= 0.0:
				w.cd += PKT.gap
				var q: Vector2 = _win_pos(p, w.sd)
				var tg = g.nearest(q.x, q.y, PKT.range * 1.2)
				w.n += 1
				if tg == null: continue
				var a: float = atan2(tg.y - q.y, tg.x - q.x)
				_packet(g, p, q.x, q.y + 3.0, a, {"a0": a, "ph": w.n * 0.9 + w.sd, "fall": true})
	# 창이 닫힌다 (팝업: 데이터 고리로 터진다)
	var keep: Array = []
	for w in k.wins:
		if w.t < w.life:
			keep.append(w)
			continue
		if p.up.popup > 0:
			var q: Vector2 = Vector2(w.x, w.y) if w.dump else _win_pos(p, w.sd)
			_popup(g, p, q)
	k.wins = keep

## 창을 열 적: 가까운 차례로 (쏟아붓기는 여럿, 줄기는 가장 가까운 하나로 열지 말지만 본다)
func _targets(g, p, rng: float) -> Array:
	var o := Vector2(p.x, p.y + PKT.dy)
	var list: Array = []
	for e in g.foes:
		if e.dead or e.y < -4.0 or (e.boss and g.foe_away(e)): continue
		var d: float = o.distance_to(Vector2(e.x, e.y))
		if d < rng: list.append([d, e])
	list.sort_custom(func(a, b): return a[0] < b[0])
	return list.slice(0, 3).map(func(it): return it[1])

func _packet(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": PKT.sp, "dmg": PKT.near, "r": 3.0, "life": PKT.life, "trail_len": 2, "seed": k.n % 8,
		"owner": p.idx, "src": "sub", "pkt": true, "col": CYAN, "draw": k.draw_packet, "on_hit": k.packet_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

## 팝업: 닫히는 창에서 데이터 탄 고리
func _popup(g, p, q: Vector2) -> void:
	var k: Dictionary = p.kit
	var off: float = k.n * 0.37
	for i in POP.n:
		var a: float = off + i * TAU / POP.n
		_packet(g, p, q.x + cos(a) * 4.0, q.y + sin(a) * 4.0, a, {"sp": POP.sp, "dmg": POP.dmg, "turn": POP.turn, "range": POP.range, "life": POP.life, "col": PINK})
	if g.shots.size() < 320: _vfx(g, p, "cyan-click", q.x + 10.0, q.y - 8.0, 0.5, Color.WHITE, 2.0)
	_sfx(g, "pop", 0.15, 0.3)

# ══ 보조 변형: 방화벽 (두 창 사이 레이저 줄)
func _wall_pts(p) -> Array:
	return [_win_pos(p, -1.0), _win_pos(p, 1.0)]

func _update_wall(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if p.up.firewall <= 0: return
	k.wall_fl = max(0.0, k.wall_fl - dt)
	if k.wall_down > 0.0:
		k.wall_down -= dt
		if k.wall_down <= 0.0: k.wall_hp = WALL.hp
		return
	if not p.firing: return
	var pts: Array = _wall_pts(p)
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	for bl in g.bul:
		if bl.dead: continue
		var q := Vector2(bl.x, bl.y)
		if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) > WALL.w * 0.5 + bl.b.r: continue
		g.block_bullet(bl)
		k.wall_fl = 0.12
		k.wall_hp -= 1
		if k.wall_hp <= 0:
			k.wall_down = WALL.regrow
			_vfx(g, p, "cyan-glitch", p.x, a.y, 1.2, Color.WHITE, 1.5)
			_sfx(g, "pop", 0.1, 0.5)
			return
	for e in g.foes:
		if e.dead: continue
		var q := Vector2(e.x, e.y)
		if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < WALL.w * 0.5 + e.r: g.hurt(e, WALL.dps * dt, p.idx, "sub")

# ══ 해킹 표식 (양쪽에서 세어 같은 장면이 보인다. 취약·느림은 호스트만)
func _hack(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var lv: int = mini(p.up.hackmark, 2) - 1
	var h: Dictionary = k.hack.get(e.id, {"n": 0, "t": 0.0, "e": e, "keep": 0.0})
	h.keep = HACK.keep
	h.n += n
	k.hack[e.id] = h
	if h.n < HACK.need: return
	h.n = 0
	var fresh: bool = h.t <= 0.0
	h.t = HACK.t[lv]
	g.vuln(e, HACK.t[lv], HACK.vuln[lv])
	g.slow(e, HACK.t[lv], HACK.slow)
	if fresh:
		_vfx(g, p, "efx-scifi-lockon-cyan", e.x, e.y, 0.9 if e.boss else 0.6, Color(1.3, 0.7, 1.2))
		_sfx(g, "select", 0.15, 0.35)

## 진화 백도어: 쓰러진 적 둘레(반지름 r)의 적이 곧바로 해킹된다
func _infect(g, p, e) -> void:
	var k: Dictionary = p.kit
	var q := Vector2(e.x, e.y)
	_vfx(g, p, "cyan-glitch", e.x, e.y, 0.9, Color(1.3, 0.7, 1.2), 1.4)
	for f in g.foes:
		if f.dead or f == e or q.distance_to(Vector2(f.x, f.y)) > BACKDOOR.r + f.r: continue
		var h: Dictionary = k.hack.get(f.id, {"n": 0, "t": 0.0, "e": f, "keep": 0.0})
		h.n = HACK.need - 1
		k.hack[f.id] = h
		_hack(g, p, f, 1)

func _update_hack(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for eid in k.hack.keys():
		var h: Dictionary = k.hack[eid]
		h.keep -= dt
		h.t = max(0.0, h.t - dt)
		if h.e.dead or (h.keep <= 0.0 and h.t <= 0.0): k.hack.erase(eid)

# ══ 대시: 글리치 순간이동
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.tp = {"t": 0.0, "arr": 0.0, "from": p.dash_from, "to": p.dash_to, "shown": false}
	# 떠나는 자리는 지지직 찢어지고, 나타날 자리에는 색 분리 표식이 먼저 맺힌다
	_vfx(g, p, "cyan-glitch", p.dash_from.x, p.dash_from.y, 1.2, Color.WHITE, 1.4)
	_vfx(g, p, "cyan-glitch", p.dash_to.x, p.dash_to.y, 1.0, Color(1.2, 0.8, 1.2), 2.0)
	_vfx(g, p, "cyan-band", p.dash_from.x, p.dash_from.y, 0.35, Color(1, 1, 1, 0.7), 1.5)
	_sfx(g, "tick", 0.05, 0.45)
	if p.up.errtrail > 0: k.errs.append({"x": p.dash_from.x, "y": p.dash_from.y, "t": 0.0, "pop": false, "seed": k.n})
	if p.up.cyan_drag > 0:
		var tl := Vector2(minf(p.dash_from.x, p.dash_to.x), minf(p.dash_from.y, p.dash_to.y))
		k.drags.append({"rc": Rect2(tl, (p.dash_to - p.dash_from).abs()).grow(DRAG.pad), "a": p.dash_from, "b": p.dash_to, "t": 0.0, "done": false})

func dash_tick(g, p, kk: float) -> void:
	if kk >= 0.5 and not p.kit.tp.is_empty() and not p.kit.tp.shown: _appear(g, p)

func on_dash_end(g, p) -> void:
	if not p.kit.tp.is_empty() and not p.kit.tp.shown: _appear(g, p)

func _appear(g, p) -> void:
	var k: Dictionary = p.kit
	k.tp.shown = true
	var at: Vector2 = p.dash_to
	g.shake = max(g.shake, 0.04)
	if p.up.packetloss > 0:
		_vfx(g, p, "efx-pop-cyan", at.x, at.y, 1.3)
		for e in g.foes:
			if not e.dead and Vector2(e.x - at.x, e.y - at.y).length() < LOSS.r + e.r: g.hurt(e, LOSS.dmg, p.idx, "dash")
		for b in g.bul:
			if not b.dead and Vector2(b.x - at.x, b.y - at.y).length() < LOSS.r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)

## 드래그 (대시 변형): 선택 상자가 그려졌다가 안의 것을 지운다
func _update_drags(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.drags.is_empty(): return
	for dg in k.drags:
		dg.t += dt
		if dg.done or dg.t < DRAG.delay: continue
		dg.done = true
		for e in g.foes:
			if e.dead: continue
			var q := Vector2(e.x, e.y)
			if q.distance_to(q.clamp(dg.rc.position, dg.rc.end)) < e.r: g.hurt(e, DRAG.dmg, p.idx, "dash")
		var n := 0
		for b in g.bul:
			if n >= DRAG.n: break
			if b.dead or not dg.rc.grow(b.b.r).has_point(Vector2(b.x, b.y)): continue
			n += 1
			g.block_bullet(b)
		_vfx(g, p, "cyan-click", dg.b.x, dg.b.y, 0.6, Color.WHITE, 2.0)
		_sfx(g, "pop", 0.1, 0.4)
	k.drags = k.drags.filter(func(dg): return dg.t < DRAG.delay + 0.2)

## 오류 잔상: 떠난 자리의 오류 창이 데이터 고리로 터진다
func _update_errs(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.errs.is_empty(): return
	for er in k.errs:
		er.t += dt
		if er.pop or er.t < ERR.delay: continue
		er.pop = true
		for i in ERR.n:
			var a: float = er.seed * 0.53 + i * TAU / ERR.n
			_packet(g, p, er.x + cos(a) * 5.0, er.y + sin(a) * 5.0, a, {"sp": POP.sp, "dmg": ERR.dmg, "turn": ERR.turn, "range": ERR.range, "life": 1.0,
				"col": PINK, "src": "dash"})
		for b in g.bul:
			if not b.dead and Vector2(b.x - er.x, b.y - er.y).length() < ERR.r + b.b.r: g.block_bullet(b)
		_vfx(g, p, "efx-pop-cyan", er.x, er.y, 1.1)
		_sfx(g, "pop", 0.1, 0.45)
	k.errs = k.errs.filter(func(er): return er.t < ERR.delay + 0.2)

# ══ 버스트: 시스템 다운
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var fill: float = DOWN.fill * p.mods.bdur
	k.down = {"t": 0.0, "f0": DOWN.crash, "fill": fill, "rb": DOWN.crash + fill, "end": DOWN.crash + fill + DOWN.after,
		"par": 0, "swap": 0.0, "wins": [], "chk": 0.0, "seen": {}, "boot": false, "eaten": [], "sel": {}, "seed": k.n}
	g.clear_ring(p.x, p.y, 300.0, 0.5)
	g.shake = max(g.shake, 0.2)
	_vfx(g, p, "cyan-crash", C.W / 2.0, 170.0, 1.0, Color.WHITE, 1.3)
	for i in 3: _vfx(g, p, "cyan-band", C.W / 2.0, 90.0 + i * 140.0, 1.0, Color(1, 1, 1, 0.85))
	_sfx(g, "warn", 0.1, 0.7)
	_sfx(g, "shift", 0.1, 0.6)

## 오류 창이 '살아 있는'(탄을 삼키는) 때: 다 열린 뒤부터 닫히기 전까지
func _err_live(w: Dictionary) -> bool:
	return w.t > 0.14 and w.t < w.life - 0.1

func _err_rect(w: Dictionary) -> Rect2:
	var sw: float = 64.0 * DOWN.sc
	var sh: float = 48.0 * DOWN.sc
	return Rect2(w.x - sw / 2.0, w.y - sh / 2.0, sw, sh)

func _update_down(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var dn: Dictionary = k.down
	if dn.is_empty(): return
	dn.t += dt
	var t: float = dn.t
	# 오류 창: 바둑판 한 색 칸씩 번갈아 열린다
	if t >= dn.f0 - 0.2 and t < dn.rb:
		dn.swap -= dt
		if dn.swap <= 0.0:
			dn.swap += DOWN.swap
			dn.par = 1 - dn.par
			for r in ROWS.size():
				for c in COLS.size():
					if (r + c) % 2 == dn.par: dn.wins.append({"x": COLS[c], "y": ROWS[r], "t": 0.0, "life": DOWN.swap + DOWN.lap})
			_sfx(g, "pop", 0.1, 0.3)
	for w in dn.wins: w.t += dt
	dn.wins = dn.wins.filter(func(w): return w.t < w.life)
	for w in dn.wins:
		if not _err_live(w): continue
		var rc: Rect2 = _err_rect(w)
		for b in g.bul:
			if b.dead or not rc.grow(b.b.r).has_point(Vector2(b.x, b.y)): continue
			if p.up.restore > 0 and dn.eaten.size() < RESTORE.max: dn.eaten.append(Vector2(b.x, b.y))
			g.block_bullet(b)
		for e in g.foes:
			if not e.dead and rc.grow(e.r * 0.6).has_point(Vector2(e.x, e.y)): g.hurt(e, DOWN.dps * dt, p.idx, "burst")
	# 경직: 진행 막대가 차는 동안 (새로 나온 적도 곧 굳는다. 보스는 느려진다)
	if t >= dn.f0 * 0.5 and t < dn.rb:
		dn.chk -= dt
		if dn.chk <= 0.0:
			dn.chk = 0.25
			var left: float = dn.rb - t + 0.15
			for e in g.foes:
				if e.dead or dn.seen.has(e.id): continue
				dn.seen[e.id] = true
				if e.boss: g.slow(e, left, DOWN.boss_k)
				else: g.stun(e, left)
	if p.up.select > 0 and t >= dn.f0 and t < dn.rb: _update_select(g, p, dn, dt)
	# 재부팅: 섬광이 화면의 적을 치고 탄을 모두 지운다
	if not dn.boot and t >= dn.rb:
		dn.boot = true
		g.shake = max(g.shake, 0.4)
		if _flash_ok(g, p): g.flash = max(g.flash, 0.08)
		_sfx(g, "boom", 0.1, 0.8)
		_sfx(g, "clear", 0.1, 0.8)
		for e in g.foes:
			if e.dead or e.y < -10.0 or e.y > C.H + 10.0: continue
			g.hurt(e, DOWN.fin, p.idx, "burst")
			_vfx(g, p, "efx-pop-cyan", e.x, e.y, 1.6 if e.boss else 1.0)
		for b in g.bul: g.block_bullet(b)
		# 남은 오류 창은 곧바로 닫힌다
		for w in dn.wins: w.life = min(w.life, w.t + 0.1)
		for i in 2: _vfx(g, p, "cyan-band", C.W / 2.0, 140.0 + i * 180.0, 1.0, Color(1, 1, 1, 0.7))
		if p.up.restore > 0:
			for i in dn.eaten.size():
				var q: Vector2 = dn.eaten[i]
				_cursor(g, p, q.x, q.y, UP + sin(i * 2.3) * 0.9, {"dmg": RESTORE.dmg, "src": "burst", "child": true, "hold": 0.06 + (i % 10) * 0.02,
					"range": 520.0, "life": 2.6, "col": PINK})
		if p.up.overclock > 0: k.oc_t = OC.t * p.mods.bdur
	if t >= dn.end: k.down = {}

## 선택 영역: 가장 강한 적 둘레에 상자 → gap 초마다 테두리 레이저와 네 귀퉁이 커서
func _update_select(g, p, dn: Dictionary, dt: float) -> void:
	var sel: Dictionary = dn.sel
	if sel.is_empty() or sel.e.dead:
		var best = null
		for e in g.foes:
			if e.dead or e.y < -4.0 or (e.boss and (g.foe_away(e) or g.boss_invuln(e))): continue
			if best == null or (e.boss and not best.boss) or (e.boss == best.boss and e.hp > best.hp): best = e
		if best == null:
			dn.sel = {}
			return
		sel = {"e": best, "t": 0.0, "cd": SEL.drag, "fl": 0.0}
		dn.sel = sel
		_sfx(g, "select", 0.1, 0.4)
	sel.t += dt
	sel.fl = max(0.0, sel.fl - dt)
	sel.cd -= dt
	if sel.cd > 0.0: return
	sel.cd += SEL.gap
	sel.fl = 0.2
	var e = sel.e
	g.hurt(e, SEL.dmg, p.idx, "burst")
	var hw: Vector2 = _sel_half(e)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c: Vector2 = Vector2(e.x, e.y) + q * hw
		_cursor(g, p, c.x, c.y, atan2(-q.y, -q.x), {"dmg": SEL.cur, "src": "burst", "child": true, "lock": e.id, "hold": 0.06, "turn1": 12.0,
			"range": 400.0, "life": 1.2, "col": PINK})
	_sfx(g, "tick", 0.1, 0.5)

func _sel_half(e) -> Vector2:
	var w: float = max(e.r + 10.0, 20.0)
	return Vector2(w, w * 0.85)

# ══ 그리기
## 커서 모양 (화살표 마우스 포인터): 끝이 (0,0), 몸이 오른쪽 아래. 축은 몸 가운데 → 끝
const ARROW := [Vector2(0, 0), Vector2(0, 10), Vector2(2.4, 7.8), Vector2(4.2, 11.6), Vector2(5.8, 10.9), Vector2(4.0, 7.2), Vector2(7.2, 7.2)]
const ARROW_C := Vector2(1.6, 3.2)
static var ARROW_AXIS: float = atan2(-7.0, -3.2)

func _arrow(c: CanvasItem, q: Vector2, ang: float, sc: float, fill: Color, edge: Color) -> void:
	var rot: float = ang - ARROW_AXIS
	var pts := PackedVector2Array()
	for v in ARROW: pts.append(q + (v - ARROW_C).rotated(rot) * sc)
	c.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	c.draw_polyline(pts, edge, 1.0, true)

func _draw_cursor(c: CanvasItem, g, s: Dictionary) -> void:
	var q := Vector2(s.x, s.y)
	var sc: float = 0.7 * s.get("sc", 1.0)
	var sudo: bool = s.get("sudo", false)
	var edge: Color = GOLD if sudo else s.get("col", CYAN)
	var a: float = 1.0
	if s.has("hold") and s.t < s.hold:
		# 딸깍: 선택 테두리가 조여 들며 커서가 맺힌다
		var u: float = s.t / s.hold
		a = 0.35 + 0.65 * u
		var rr: float = (6.0 - 3.5 * u) * s.get("sc", 1.0)
		c.draw_rect(Rect2(q.x - rr, q.y - rr, rr * 2.0, rr * 2.0), Color(edge, 0.8 * (1.0 - u)), false, 1.0)
		if s.get("lag", false):
			# 되감긴 커서: 색이 갈라진 잔상
			_arrow(c, q + Vector2(-2.0, 0), s.ang, sc, Color(PINK, 0.45), Color(PINK, 0.0))
			_arrow(c, q + Vector2(2.0, 0), s.ang, sc, Color(CYAN, 0.45), Color(CYAN, 0.0))
	else:
		var tr: Array = s.get("trail", [])
		if tr.size() > 1: D.streak(c, tr[tr.size() - 1], q, edge, 0.55, 1.6 * s.get("sc", 1.0))
	_arrow(c, q, s.ang, sc, Color(1, 1, 1, a), Color(edge, a))

## 오류·홀로그램 창 그리기. cyan-window 시트: 0~13 열림(테두리부터), 14~52 떠 있음(글자가 흐름), 53~60 닫힘
func _win_frame(sh: Dictionary, t: float, life: float, open: float, close: float) -> int:
	var n: int = sh.n
	if n < 61: return clampi(int(t * sh.fps), 0, n - 1)
	if t < open: return int(clamp(t / open, 0.0, 0.999) * 14.0)
	if t > life - close: return mini(n - 1, 53 + int(clamp((t - life + close) / close, 0.0, 0.999) * 8.0))
	return 14 + int((t - open) * sh.fps) % 39

func _win(c: CanvasItem, g, fx_name: String, x: float, y: float, sc: float, t: float, life: float, open: float, close: float, a := 1.0) -> void:
	var sh = g.A.fx.get(fx_name)
	if sh == null:
		c.draw_rect(Rect2(x - 32.0 * sc, y - 24.0 * sc, 64.0 * sc, 48.0 * sc), Color(CYAN, 0.6 * a), false, 1.0)
		return
	D.fx_frame(c, sh, _win_frame(sh, t, life, open, close), x, y, sc, Color(1, 1, 1, a))

## 색 분리 잔상: 캐릭터 그림을 가로 띠 넷으로 잘라 어긋나게, 분홍·청록으로 갈라 그린다
func _ghost(c: CanvasItem, g, p, q: Vector2, spread: float, a: float) -> void:
	if a <= 0.01: return
	var sheet: Dictionary = g.A.chars[p.look].sheet
	var src: Rect2 = g.A.char_src(sheet, g.player_frame(p))
	var dst: Rect2 = g.A.char_dst(sheet, q.x, q.y)
	for j in 4:
		var u0: float = j / 4.0
		var sr := Rect2(src.position.x, src.position.y + src.size.y * u0, src.size.x, src.size.y / 4.0)
		var dr := Rect2(dst.position.x, dst.position.y + dst.size.y * u0, dst.size.x, dst.size.y / 4.0)
		var sh: float = sin(g.time * 47.0 + j * 2.3) * spread * 0.6
		c.draw_texture_rect_region(sheet.tex, Rect2(dr.position + Vector2(sh - spread, 0), dr.size), sr, Color(1.0, 0.3, 0.7, a * 0.7))
		c.draw_texture_rect_region(sheet.tex, Rect2(dr.position + Vector2(sh + spread, 0), dr.size), sr, Color(0.3, 1.0, 0.95, a * 0.7))

## 적 아래: 버스트의 어두운 화면·흐르는 데이터·오류 창 (보스를 가리지 않게)
func draw_back(c: CanvasItem, g, p) -> void:
	var dn: Dictionary = p.kit.down
	if dn.is_empty(): return
	var t: float = dn.t
	var a: float = clamp(t / 0.3, 0.0, 1.0) * clamp((dn.end - t) / 0.4, 0.0, 1.0)
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), Color(NAVY, 0.45 * a))
	# 주사선
	var y := 0.0
	while y < C.H:
		c.draw_rect(Rect2(0, y, C.W, 1), Color(CYAN, 0.05 * a))
		y += 4.0
	# 흘러내리는 데이터 비트
	for i in 26:
		var x: float = fposmod(i * 37.0 + dn.seed * 11.0, C.W - 4.0) + 2.0
		var sp: float = 60.0 + (i % 5) * 28.0
		var y0: float = fposmod(t * sp + i * 53.0, C.H + 40.0) - 20.0
		for j in 6:
			var col: Color = PINK if (i + j) % 4 == 0 else CYAN
			var w: float = 2.0 if (i * 3 + j) % 3 == 0 else 1.0
			c.draw_rect(Rect2(x, y0 - j * 5.0, w, 2), Color(col, a * (0.55 - j * 0.08)))
	# 오류 창 (재부팅 전까지)
	for w in dn.wins: _win(c, g, "cyan-window-err", w.x, w.y, DOWN.sc, w.t, w.life, 0.14, 0.1, 0.9 * a)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var hidden: bool = p.dash_t > 0.0 and g.dash_k(p) < 0.5
	# 해킹 표식: 쌓이는 동안은 적 아래 막대, 해킹되면 분홍 선택 모서리와 솟는 비트
	if p.up.hackmark > 0:
		for eid in k.hack:
			var h: Dictionary = k.hack[eid]
			var e = h.e
			if e.dead: continue
			var cp := Vector2(e.x, e.y)
			if h.t > 0.0:
				var rr: float = e.r + 4.0 + sin(g.time * 10.0) * 1.0
				var bl: float = 0.6 + 0.4 * sin(g.time * 14.0)
				for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					var cn: Vector2 = cp + q * rr
					c.draw_line(cn, cn - Vector2(q.x * 5.0, 0), Color(PINK, bl), 1.0)
					c.draw_line(cn, cn - Vector2(0, q.y * 5.0), Color(PINK, bl), 1.0)
				for j in 3:
					var by: float = fposmod(g.time * 20.0 + j * 7.0, 14.0)
					D.dot(c, Rect2(e.x - 5.0 + j * 5.0, e.y - e.r - 3.0 - by, 1, 2), PINK if j % 2 == 0 else PALE, 0.3)
			elif h.n > 0:
				var bw: float = max(12.0, e.r * 1.4)
				var bx: float = e.x - bw / 2.0
				var by2: float = e.y + e.r + 4.0
				c.draw_rect(Rect2(bx - 1, by2 - 1, bw + 2, 4), Color(NAVY, 0.7))
				c.draw_rect(Rect2(bx, by2, bw * h.n / float(HACK.need), 2), PINK)
	# 패킷 전송 창
	for w in k.wins:
		if w.get("hide", false): continue
		if w.dump:
			_win(c, g, "cyan-window-pink", w.x, w.y, DUMP.sc, w.t, w.life, PKT.open, 0.12)
		else:
			if hidden: continue
			var q: Vector2 = _win_pos(p, w.sd)
			_win(c, g, "cyan-window-pink" if w.sd == 0.0 else "cyan-window", q.x, q.y, PKT.sc, w.t, w.life, PKT.open, 0.12)
	# 방화벽: 늘 떠 있는 두 창과 그 사이 레이저 줄
	if p.up.firewall > 0 and not hidden:
		var pts: Array = _wall_pts(p)
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		for q in pts: _win(c, g, "cyan-window", q.x, q.y, PKT.sc, k.fw_t, 999.0, 0.25, 0.1)
		if k.wall_down > 0.0:
			# 꺼져 있다: 점선이 깜빡이며 다시 이어진다
			var u: float = 1.0 - k.wall_down / WALL.regrow
			var x: float = a.x
			while x < b.x:
				if fposmod(x + g.time * 30.0, 6.0) < 3.0 * u: c.draw_rect(Rect2(x, a.y, 2, 1), Color(CYAN, 0.5))
				x += 3.0
		else:
			var fl: float = k.wall_fl / 0.12
			var hum: float = 0.75 + 0.25 * sin(g.time * 30.0)
			c.draw_line(a, b, Color(CYAN, 0.35 * hum), WALL.w * 2.2)
			c.draw_line(a, b, Color(PALE.lerp(Color.WHITE, fl), hum), max(1.0, WALL.w * 0.6))
			D.streak(c, a, b, CYAN, 0.5 * hum, WALL.w)
			D.streak(c, b, a, CYAN, 0.5 * hum, WALL.w)
	# 드래그: 떠난 자리에서 끌려 펴지는 선택 상자. 지워지는 순간 하얗게 번쩍인다
	for dg in k.drags:
		var du: float = clamp(dg.t / (DRAG.delay * 0.6), 0.0, 1.0)
		var full: Rect2 = dg.rc
		var from := Vector2(full.position.x if dg.a.x <= dg.b.x else full.end.x, full.position.y if dg.a.y <= dg.b.y else full.end.y)
		var to: Vector2 = from.lerp(full.position + full.end - from, du)
		var rc := Rect2(from, to - from).abs()
		var fl2: float = clamp(1.0 - (dg.t - DRAG.delay) / 0.2, 0.0, 1.0) if dg.done else 0.0
		c.draw_rect(rc, Color(CYAN, 0.16 + 0.3 * fl2) if not dg.done else Color(PALE, 0.5 * fl2))
		c.draw_rect(rc, Color(PALE, 0.9 if not dg.done else fl2), false, 1.0)
	# 화면 분할: 붙은 쪽 벽에 빛줄과 창 모서리가 물린다
	var snap: int = _snap(p)
	if snap != 0 and not hidden:
		var sx: float = 1.0 if snap < 0 else C.W - 1.0
		var sy: float = p.y + PKT.dy
		D.streak(c, Vector2(sx, sy - 26.0), Vector2(sx, sy + 26.0), CYAN, 0.7 + 0.2 * sin(g.time * 10.0), 2.0)
		for sg in [-1.0, 1.0]: c.draw_line(Vector2(sx, sy + sg * 26.0), Vector2(sx - snap * 8.0, sy + sg * 26.0), Color(PALE, 0.9), 1.0)
	# 오류 잔상
	for er in k.errs: _win(c, g, "cyan-window-err", er.x, er.y, ERR.sc, er.t, ERR.delay + 0.2, 0.12, 0.2)
	# 글리치 순간이동: 떠난 자리에 갈라진 잔상, 나타날 자리에 색 분리 그림이 먼저 맺히고, 나타난 뒤 잠깐 어긋났다 모인다
	var tp: Dictionary = k.tp
	if not tp.is_empty():
		if tp.t < 0.25: _ghost(c, g, p, tp.from, 2.0 + tp.t * 30.0, 1.0 - tp.t / 0.25)
		if not tp.shown:
			var u2: float = clamp(g.dash_k(p) / 0.5, 0.0, 1.0)
			_ghost(c, g, p, tp.to, 5.0 * (1.0 - u2) + 1.0, 0.25 + 0.5 * u2)
			if p.up.packetloss > 0: D.ring(c, tp.to, LOSS.r * (1.2 - 0.2 * u2), PINK, 0.3 + 0.4 * u2, 0.0, TAU, 1.0)
		elif tp.arr < 0.16:
			_ghost(c, g, p, Vector2(p.x, p.y), 3.0 * (1.0 - tp.arr / 0.16), 0.8 * (1.0 - tp.arr / 0.16))
	# 버스트: 선택 영역·진행 막대·재부팅 물결
	var dn: Dictionary = k.down
	if not dn.is_empty():
		_draw_select(c, g, dn)
		_draw_dialog(c, g, dn)

func _draw_select(c: CanvasItem, g, dn: Dictionary) -> void:
	var sel: Dictionary = dn.sel
	if sel.is_empty() or sel.e.dead or dn.boot: return
	var e = sel.e
	var hw: Vector2 = _sel_half(e)
	var tl := Vector2(e.x, e.y) - hw
	# 끌어 그리기: 왼쪽 위에서 커서가 오른쪽 아래로 끌며 상자를 편다
	var u: float = clamp(sel.t / SEL.drag, 0.0, 1.0)
	var size: Vector2 = hw * 2.0 * u
	var rc := Rect2(tl, size)
	if sel.fl > 0.0:
		var f: float = sel.fl / 0.2
		c.draw_rect(rc, Color(PINK, 0.5 * f), false, 3.0)
		c.draw_rect(rc, Color(1, 1, 1, f), false, 1.0)
	# 개미 행렬 점선
	var pts := [rc.position, rc.position + Vector2(rc.size.x, 0), rc.end, rc.position + Vector2(0, rc.size.y), rc.position]
	for i in 4:
		var a0: Vector2 = pts[i]
		var a1: Vector2 = pts[i + 1]
		var L: float = a0.distance_to(a1)
		if L < 1.0: continue
		var dir: Vector2 = (a1 - a0) / L
		var s: float = fposmod(g.time * 24.0, 6.0)
		while s < L:
			c.draw_line(a0 + dir * s, a0 + dir * min(s + 3.0, L), Color(PINK, 0.9), 1.0)
			s += 6.0
	if u < 1.0: _arrow(c, tl + size, -PI * 0.75, 0.8, Color.WHITE, PINK)

## 진행 막대 대화창 (0 → 100%) 과 재부팅 물결
func _draw_dialog(c: CanvasItem, g, dn: Dictionary) -> void:
	var t: float = dn.t
	var cx: float = C.W / 2.0
	var cy: float = DOWN.dlg_y
	if dn.boot:
		var v: float = t - dn.rb
		if v < 0.45:
			var r: float = v * 900.0
			D.ring(c, Vector2(cx, cy), r, CYAN, 1.0 - v / 0.45, 0.0, TAU, 3.0)
			D.ring(c, Vector2(cx, cy), r * 0.7, PINK, 0.7 * (1.0 - v / 0.45), 0.0, TAU, 2.0)
		if v > 0.25: return
	if t < dn.f0 - 0.1: return
	var a: float = clamp((t - dn.f0 + 0.1) / 0.2, 0.0, 1.0)
	if dn.boot: a *= 1.0 - (t - dn.rb) / 0.25
	var u: float = clamp((t - dn.f0) / dn.fill, 0.0, 1.0)
	var w := 150.0
	var h := 38.0
	var x0: float = cx - w / 2.0
	var y0: float = cy - h / 2.0
	# 창틀: 어두운 바탕, 분홍 제목줄, 청록 테두리. 이따금 옆으로 지지직
	var jit: float = 2.0 if fposmod(g.time * 7.0, 1.0) < 0.08 else 0.0
	x0 += jit
	c.draw_rect(Rect2(x0, y0, w, h), Color(NAVY, 0.88 * a))
	c.draw_rect(Rect2(x0, y0, w, 11), Color(PINK, 0.9 * a))
	c.draw_rect(Rect2(x0, y0, w, h), Color(CYAN, a), false, 1.0)
	c.draw_string(FONT, Vector2(x0 + 4, y0 + 9), "SYSTEM DOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(NAVY, a))
	for i in 3: c.draw_rect(Rect2(x0 + w - 8 - i * 6, y0 + 3, 4, 4), Color(NAVY, 0.8 * a), false, 1.0)
	c.draw_string(FONT, Vector2(x0 + 6, y0 + 23), "REBOOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(PALE, a))
	c.draw_string(FONT, Vector2(x0 + w - 30, y0 + 23), "%3d%%" % int(u * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(PALE, a))
	# 진행 막대: 칸이 줄무늬로 흐르며 찬다
	var bx: float = x0 + 6.0
	var by: float = y0 + 28.0
	var bw: float = w - 12.0
	c.draw_rect(Rect2(bx - 1, by - 1, bw + 2, 7), Color(CYAN, 0.6 * a), false, 1.0)
	var fw: float = bw * u
	c.draw_rect(Rect2(bx, by, fw, 5), Color(CYAN, 0.85 * a))
	var sx: float = fposmod(g.time * 30.0, 6.0)
	while sx < fw:
		c.draw_rect(Rect2(bx + sx, by, 2, 5), Color(1, 1, 1, 0.45 * a))
		sx += 6.0
	if fw > 1.0: D.dot(c, Rect2(bx + fw - 1.0, by, 1, 5), Color.WHITE, 0.5 * a)
