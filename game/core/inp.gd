# 입력: 키보드(키 설정 반영), 터치·마우스 포인터. 게임 내용을 모른다.
# 화면 좌표를 게임 좌표(270×480)로 바꾸는 값(view_pos, view_scale)은 main 이 넣어 준다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var save
var view_pos := Vector2.ZERO
var view_scale := 2.0
var down := {}            # 눌려 있는 물리 키코드
var hit_keys := {}        # 이번 갱신에 눌린 키코드
var pointers := {}        # id → { pos(게임), spos(화면), start, t0, role, moved, samples, flicked }
var taps: Array = []      # 이번 갱신의 탭 위치(게임 좌표)
var drag := Vector2.ZERO  # 이번 갱신에 드래그로 움직인 양(게임 픽셀)
var flick := Vector2.ZERO # 이번 갱신에 감지된 쓸기 방향 (없으면 ZERO)
var double_tap := false
var wheel := 0.0          # 이번 갱신의 마우스 휠 (아래로 굴리면 +)
var mouse := Vector2(-9999, -9999)   # 마우스 포인터 자리(게임 좌표, 누르지 않아도). 마우스가 없으면 화면 밖
var touch_seen := false
var buttons := {}         # 화면 버튼: id → { pos(화면), r(화면) }. overlay 가 채운다
var stick_on := false     # 조이스틱 이동을 쓰는 중 (플레이 화면 + 터치 + 설정이 조이스틱). main 이 정한다
var win_w := 540.0        # 창 너비(화면 좌표). 조이스틱 영역(왼쪽 절반)을 가른다
var stick_right := false  # 조이스틱을 오른쪽 절반에서 쓴다 (단추 좌우 뒤집기)
var stick := Vector2.ZERO # 조이스틱 기울기 (-1~1)
var btn_hit := {}         # 이번 갱신에 눌린 화면 버튼
var capture: Callable     # 키 설정 화면이 다음 키 입력을 가로챌 때
var text_input := ""      # 이번 갱신에 들어온 글자 (이름·IP 입력용)
# 게임패드: 버튼 → 동작 (고정 배치. 십자키는 이동·메뉴, A 대시·확인, B 버스트·뒤로, X 버스트, LB 저속, RB 대시, Start 일시정지, Y 는 캐릭터를 고르는 화면에서 무작위)
const PAD := {
	JOY_BUTTON_DPAD_UP: ["up"], JOY_BUTTON_DPAD_DOWN: ["down"], JOY_BUTTON_DPAD_LEFT: ["left"], JOY_BUTTON_DPAD_RIGHT: ["right"],
	JOY_BUTTON_A: ["dash", "confirm"], JOY_BUTTON_B: ["burst", "back"], JOY_BUTTON_X: ["burst"],
	JOY_BUTTON_LEFT_SHOULDER: ["focus"], JOY_BUTTON_RIGHT_SHOULDER: ["dash"], JOY_BUTTON_START: ["pause"], JOY_BUTTON_Y: ["random"],
}
const PAD_DEAD := 0.25
var pad := {}             # 눌려 있는 패드 동작
var pad_hit := {}         # 이번 갱신에 눌린 패드 동작
var pad_axis := Vector2.ZERO   # 왼쪽 스틱
var _pad_dir := Vector2i.ZERO  # 스틱을 메뉴 이동으로 쓸 때의 이전 방향
var _lt := false
var _rt := false
var _last_tap_t := -9.0
var _last_tap_pos := Vector2.ZERO
var now := 0.0

func _init(s) -> void:
	save = s

func to_game(sp: Vector2) -> Vector2:
	return (sp - view_pos) / view_scale

func handle(ev: InputEvent) -> void:
	if ev is InputEventKey:
		var k: int = ev.physical_keycode
		if ev.pressed and not ev.echo:
			if capture.is_valid():
				var cb := capture
				capture = Callable()
				cb.call(k)
				return
			down[k] = true
			hit_keys[k] = true
		elif not ev.pressed:
			down.erase(k)
		if ev.pressed and ev.unicode >= 32: text_input += char(ev.unicode)
	elif ev is InputEventJoypadButton:
		for a in PAD.get(ev.button_index, []):
			if ev.pressed:
				pad[a] = true
				pad_hit[a] = true
			else: pad.erase(a)
	elif ev is InputEventJoypadMotion:
		_pad_motion(ev.axis, ev.axis_value)
	elif ev is InputEventScreenTouch:
		touch_seen = true
		if ev.pressed: _ptr_down(ev.index, ev.position, false)
		else: _ptr_up(ev.index, ev.position)
	elif ev is InputEventScreenDrag:
		_ptr_move(ev.index, ev.position)
	elif ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		mouse = to_game(ev.position)
		wheel += 1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed: _ptr_down(-1, ev.position, true)
		else: _ptr_up(-1, ev.position)
	elif ev is InputEventMouseMotion:
		mouse = to_game(ev.position)
		if pointers.has(-1): _ptr_move(-1, ev.position)

func _pad_motion(axis: int, v: float) -> void:
	match axis:
		JOY_AXIS_LEFT_X: pad_axis.x = v
		JOY_AXIS_LEFT_Y: pad_axis.y = v
		JOY_AXIS_TRIGGER_LEFT:   # 왼쪽 트리거: 저속
			var on := v > 0.5
			if on != _lt:
				_lt = on
				if on: pad.focus_t = true
				else: pad.erase("focus_t")
		JOY_AXIS_TRIGGER_RIGHT:  # 오른쪽 트리거: 대시
			var on2 := v > 0.5
			if on2 and not _rt: pad_hit.dash = true
			_rt = on2
	# 스틱을 크게 기울이면 메뉴에서 한 칸 이동
	var d := Vector2i(0 if absf(pad_axis.x) < 0.6 else int(signf(pad_axis.x)), 0 if absf(pad_axis.y) < 0.6 else int(signf(pad_axis.y)))
	if d != _pad_dir:
		if d.x != 0 and d.x != _pad_dir.x: pad_hit["nav_r" if d.x > 0 else "nav_l"] = true
		if d.y != 0 and d.y != _pad_dir.y: pad_hit["nav_d" if d.y > 0 else "nav_u"] = true
		_pad_dir = d

func _ptr_down(id: int, sp: Vector2, mouse: bool) -> void:
	# 손가락의 역할: 화면 버튼 / stick(왼쪽 절반, 떠오르는 조이스틱) / swipe(오른쪽 빈 곳, 쓸어서 대시) / drag(상대 드래그 방식)
	var role := "drag"
	for b in buttons:
		if sp.distance_to(buttons[b].pos) <= buttons[b].r * 1.15:
			role = b
			btn_hit[b] = true
	if role == "drag" and stick_on and not mouse:
		role = "swipe"
		if (sp.x < win_w * 0.5) != stick_right:
			var busy := false
			for q in pointers.values():
				if q.role == "stick": busy = true
			if not busy: role = "stick"
	# fresh: 쓸기 대시를 할 수 있는 손가락. 드래그 방식에서는 다른 손가락으로 화면을 끌고 있지 않을 때 새로 댄 손가락만.
	# 조이스틱 방식에서는 조이스틱을 쥔 채로 오른쪽을 쓸어도 된다
	var fresh := true
	for q in pointers.values():
		if q.role == role and role != "stick": fresh = false
	pointers[id] = {"pos": to_game(sp), "spos": sp, "start": to_game(sp), "base": to_game(sp), "t0": now, "role": role, "moved": 0.0, "mouse": mouse, "samples": [], "flicked": false, "fresh": fresh, "applied": Vector2.ZERO}

func _ptr_move(id: int, sp: Vector2) -> void:
	if not pointers.has(id): return
	var p: Dictionary = pointers[id]
	var g := to_game(sp)
	var dv: Vector2 = g - p.pos
	p.pos = g; p.spos = sp
	p.moved += dv.length()
	if p.role == "stick":
		# 손가락이 반지름 밖으로 나가면 받침이 따라온다 (방향을 바로 바꿀 수 있게)
		var off: Vector2 = g - p.base
		if off.length() > stick_r(): p.base = g - off.normalized() * stick_r()
		return
	if p.role != "drag" and p.role != "swipe": return
	# 최근 window 초 동안의 이동 (쓸기 감지용)
	var s: Array = p.samples
	s.append([now, g])
	while s.size() > 1 and now - s[0][0] > C.FLICK.window: s.pop_front()
	var span: float = now - s[0][0]
	var v: Vector2 = g - s[0][1]
	var k: float = 1.0 / max(0.4, float(save.d.touch.flick))
	var fast: bool = span > 0.012 and v.length() >= C.FLICK.dist * k and v.length() / span >= C.FLICK.speed * k
	# 쓸어서 대시한 손가락은 쓸기가 끝날 때(느려질 때)까지 기체를 끌지 않는다. 그 뒤로는 다시 홀드 이동
	if p.flicked and not p.get("resumed", false):
		if span > 0.03 and v.length() / span < C.FLICK.speed * k * 0.3: p.resumed = true
		else: return
	if p.role == "drag":
		var dd: Vector2 = dv * float(save.d.touch.drag)
		drag += dd
		p.applied += dd
	# 쓸기 대시는 화면을 누르고 있지 않던 상태에서 손가락을 대자마자 빠르게 쓸 때만. 홀드 이동 중에는 나가지 않는다
	if p.mouse or not save.d.touch.flick_dash or not p.fresh or p.flicked: return
	if now - p.t0 > C.FLICK.start:
		p.fresh = false
		return
	if fast:
		# 한 번 댄 손가락으로는 한 번만. 쓸면서 끌려간 만큼은 되돌려, 대시가 손을 댄 자리에서 시작하게 한다
		p.flicked = true
		flick = v.normalized()
		drag -= p.applied
		p.applied = Vector2.ZERO

func _ptr_up(id: int, sp: Vector2) -> void:
	if not pointers.has(id): return
	var p: Dictionary = pointers[id]
	pointers.erase(id)
	if now - p.t0 < 0.35 and p.moved < 10.0:
		var g := to_game(sp)
		taps.append(g)
		if (p.role == "drag" or p.role == "swipe") and not p.mouse:
			if now - _last_tap_t < C.DOUBLE_TAP.time and g.distance_to(_last_tap_pos) < C.DOUBLE_TAP.dist:
				double_tap = true
				_last_tap_t = -9.0
			else:
				_last_tap_t = now
				_last_tap_pos = g

## 조이스틱 기울기: 쥔 손가락이 없으면 ZERO. 가운데 조금은 무시한다
func stick_r() -> float:   # 조이스틱 반지름 (게임 좌표). 설정의 크기를 곱한다
	return C.STICK.r * float(save.d.touch.get("stick_size", 1.0))

func _stick() -> Vector2:
	for p in pointers.values():
		if p.role != "stick": continue
		var v: Vector2 = (p.pos - p.base) / stick_r()
		if v.length() < C.STICK.dead: return Vector2.ZERO
		return v.limit_length(1.0) * float(save.d.touch.get("stick", 1.0))
	return Vector2.ZERO

## 지금 쥔 조이스틱의 받침과 손잡이 (화면 그리기용, 게임 좌표). 없으면 빈 배열
func stick_draw() -> Array:
	for p in pointers.values():
		if p.role == "stick": return [p.base, p.pos]
	return []

func end_step() -> void:
	hit_keys.clear(); taps.clear(); btn_hit.clear(); pad_hit.clear()
	drag = Vector2.ZERO; flick = Vector2.ZERO; double_tap = false; text_input = ""; wheel = 0.0

# ── 동작 조회 (키 설정 반영)
func held(action: String) -> bool:
	if pad.has(action) or (action == "focus" and pad.has("focus_t")): return true
	for k in save.d["keys"][action]:
		if k and down.has(int(k)): return true
	return false

func hit(action: String) -> bool:
	if pad_hit.has(action): return true
	for k in save.d["keys"][action]:
		if k and hit_keys.has(int(k)): return true
	return false

## 캐릭터 무작위 고르기 (타이틀 화면·코옵 방): R 키 또는 패드 Y
func random_hit() -> bool:
	return hit_keys.has(KEY_R) or pad_hit.has("random")

func key_hit(k: int) -> bool:
	return hit_keys.has(k)

func btn_held(id: String) -> bool:
	for p in pointers.values():
		if p.role == id: return true
	return false

# ── 메뉴용 (고정 키)
func nav() -> Vector2i:
	var v := Vector2i.ZERO
	if key_hit(KEY_UP) or key_hit(KEY_W): v.y -= 1
	if key_hit(KEY_DOWN) or key_hit(KEY_S): v.y += 1
	if key_hit(KEY_LEFT) or key_hit(KEY_A): v.x -= 1
	if key_hit(KEY_RIGHT) or key_hit(KEY_D): v.x += 1
	if pad_hit.has("up") or pad_hit.has("nav_u"): v.y -= 1
	if pad_hit.has("down") or pad_hit.has("nav_d"): v.y += 1
	if pad_hit.has("left") or pad_hit.has("nav_l"): v.x -= 1
	if pad_hit.has("right") or pad_hit.has("nav_r"): v.x += 1
	return Vector2i(clampi(v.x, -1, 1), clampi(v.y, -1, 1))

func confirm() -> bool:
	return key_hit(KEY_ENTER) or key_hit(KEY_KP_ENTER) or key_hit(KEY_SPACE) or key_hit(KEY_Z) or pad_hit.has("confirm")

func back() -> bool:
	return key_hit(KEY_ESCAPE) or key_hit(KEY_BACKSPACE) or pad_hit.has("back")

func tapped(r: Rect2) -> bool:
	for t in taps:
		if r.has_point(t): return true
	return false

func any_tap() -> bool:
	return not taps.is_empty()

## 플레이 조작 상태. 장면이 이것만 보고 움직인다.
func controls() -> Dictionary:
	var ax: float = (1 if held("right") else 0) - (1 if held("left") else 0)
	var ay: float = (1 if held("down") else 0) - (1 if held("up") else 0)
	stick = _stick() if stick_on else Vector2.ZERO
	if stick != Vector2.ZERO:
		ax = clamp(ax + stick.x, -1.0, 1.0)
		ay = clamp(ay + stick.y, -1.0, 1.0)
	if pad_axis.length() > PAD_DEAD:   # 패드 왼쪽 스틱 (데드존 밖을 0~1 로 다시 편다)
		var pv: Vector2 = pad_axis.normalized() * clampf((pad_axis.length() - PAD_DEAD) / (1.0 - PAD_DEAD), 0.0, 1.0)
		ax = clamp(ax + pv.x, -1.0, 1.0)
		ay = clamp(ay + pv.y, -1.0, 1.0)
	# 대시 버튼은 조이스틱(없으면 키) 방향으로
	var dash := hit("dash") or btn_hit.has("dash")
	var dir := Vector2(ax, ay)
	if flick != Vector2.ZERO:
		dash = true
		dir = flick
	return {
		"ax": ax, "ay": ay, "drag": drag,
		"focus": held("focus") or btn_held("focus"),
		"dash": dash, "dash_dir": dir,
		"burst": hit("burst") or btn_hit.has("burst") or (double_tap and save.d.touch.double_tap),
		"pause": hit("pause") or btn_hit.has("pause"),
	}

static func key_name(k: int) -> String:
	if k == 0: return "—"
	var names := {KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_SPACE: "Space", KEY_CTRL: "Ctrl", KEY_SHIFT: "Shift", KEY_ALT: "Alt", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_TAB: "Tab", KEY_QUOTELEFT: "`"}
	if names.has(k): return names[k]
	# 설정의 키 칸(폭 52)에 들어가게 짧게: 기호 키는 글자 그대로, 숫자판은 Num, 긴 이름은 줄임
	if k >= 33 and k <= 126: return String.chr(k).to_upper()
	var short := {KEY_BACKSPACE: "BkSp", KEY_SCROLLLOCK: "ScrLk", KEY_CAPSLOCK: "Caps", KEY_NUMLOCK: "NumLk", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn",
		KEY_INSERT: "Ins", KEY_DELETE: "Del", KEY_PRINT: "PrtSc", KEY_KP_MULTIPLY: "Num*", KEY_KP_SUBTRACT: "Num-", KEY_KP_ADD: "Num+",
		KEY_KP_DIVIDE: "Num/", KEY_KP_PERIOD: "Num.", KEY_KP_ENTER: "NumEnt"}
	if short.has(k): return short[k]
	if k >= KEY_KP_0 and k <= KEY_KP_9: return "Num%d" % (k - KEY_KP_0)
	return OS.get_keycode_string(k)
