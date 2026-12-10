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
var touch_seen := false
var buttons := {}         # 화면 버튼: id → { pos(화면), r(화면) }. overlay 가 채운다
var btn_hit := {}         # 이번 갱신에 눌린 화면 버튼
var capture: Callable     # 키 설정 화면이 다음 키 입력을 가로챌 때
var text_input := ""      # 이번 갱신에 들어온 글자 (이름·IP 입력용)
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
	elif ev is InputEventScreenTouch:
		touch_seen = true
		if ev.pressed: _ptr_down(ev.index, ev.position, false)
		else: _ptr_up(ev.index, ev.position)
	elif ev is InputEventScreenDrag:
		_ptr_move(ev.index, ev.position)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed: _ptr_down(-1, ev.position, true)
		else: _ptr_up(-1, ev.position)
	elif ev is InputEventMouseMotion and pointers.has(-1):
		_ptr_move(-1, ev.position)

func _ptr_down(id: int, sp: Vector2, mouse: bool) -> void:
	var role := "drag"
	for b in buttons:
		if sp.distance_to(buttons[b].pos) <= buttons[b].r * 1.15:
			role = b
			btn_hit[b] = true
	# fresh: 다른 손가락으로 화면을 누르고 있지 않을 때 새로 댄 손가락. 이런 손가락만 쓸기 대시를 할 수 있다
	var fresh := true
	for q in pointers.values():
		if q.role == "drag": fresh = false
	pointers[id] = {"pos": to_game(sp), "spos": sp, "start": to_game(sp), "t0": now, "role": role, "moved": 0.0, "mouse": mouse, "samples": [], "flicked": false, "fresh": fresh, "applied": Vector2.ZERO}

func _ptr_move(id: int, sp: Vector2) -> void:
	if not pointers.has(id): return
	var p: Dictionary = pointers[id]
	var g := to_game(sp)
	var dv: Vector2 = g - p.pos
	p.pos = g; p.spos = sp
	p.moved += dv.length()
	if p.role != "drag": return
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
		if p.role == "drag" and not p.mouse:
			if now - _last_tap_t < C.DOUBLE_TAP.time and g.distance_to(_last_tap_pos) < C.DOUBLE_TAP.dist:
				double_tap = true
				_last_tap_t = -9.0
			else:
				_last_tap_t = now
				_last_tap_pos = g

func end_step() -> void:
	hit_keys.clear(); taps.clear(); btn_hit.clear()
	drag = Vector2.ZERO; flick = Vector2.ZERO; double_tap = false; text_input = ""

# ── 동작 조회 (키 설정 반영)
func held(action: String) -> bool:
	for k in save.d["keys"][action]:
		if k and down.has(int(k)): return true
	return false

func hit(action: String) -> bool:
	for k in save.d["keys"][action]:
		if k and hit_keys.has(int(k)): return true
	return false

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
	return v

func confirm() -> bool:
	return key_hit(KEY_ENTER) or key_hit(KEY_KP_ENTER) or key_hit(KEY_SPACE) or key_hit(KEY_Z)

func back() -> bool:
	return key_hit(KEY_ESCAPE) or key_hit(KEY_BACKSPACE)

func tapped(r: Rect2) -> bool:
	for t in taps:
		if r.has_point(t): return true
	return false

func any_tap() -> bool:
	return not taps.is_empty()

## 플레이 조작 상태. 장면이 이것만 보고 움직인다.
func controls() -> Dictionary:
	var ax := (1 if held("right") else 0) - (1 if held("left") else 0)
	var ay := (1 if held("down") else 0) - (1 if held("up") else 0)
	var dash := hit("dash")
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
	return OS.get_keycode_string(k)
