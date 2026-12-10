# 플레이테스트 보조. 실행 인자(-- 뒤)로 단계를 주면 입력을 넣고 화면을 저장한다.
#   --test="wait:1;tap:135,300;key:RIGHT:0.5;shot:/tmp/a.png;call:god;state;quit"
# 단계: wait:초 / tap:x,y(게임 좌표) / key:이름:초 / type:글자 / touch (터치 기기처럼) / shot:경로 / call:이름 / state / quit
#   swipe:x1,y1,x2,y2,누름,걸림[,손가락] — 손가락을 대고 '누름'초 가만히 있다가 '걸림'초 동안 옮긴 뒤 뗀다 (게임 좌표, 실제 터치 입력 경로)
#   press:x,y,손가락 / release:손가락 — 손가락을 대고 있기, 떼기
extends RefCounted

var app
var steps: Array = []
var wait := 0.0
var held := {}     # 키코드 → 남은 시간
var gestures: Array = []   # 진행 중인 swipe

func _init(a) -> void:
	app = a
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test="): steps = Array(arg.trim_prefix("--test=").split(";"))

func process(dt: float) -> void:
	for k in held.keys():
		held[k] -= dt
		if held[k] <= 0.0:
			held.erase(k)
			app.inp.down.erase(k)
	_gestures(dt)
	if steps.is_empty(): return
	wait -= dt
	while wait <= 0.0 and not steps.is_empty():
		var s: PackedStringArray = String(steps.pop_front()).split(":")
		match s[0]:
			"wait": wait = float(s[1])
			"tap":
				var xy := s[1].split(",")
				app.inp.taps.append(Vector2(float(xy[0]), float(xy[1])))
				wait = 0.05
			"key":
				var k := OS.find_keycode_from_string(s[1])
				app.inp.down[k] = true
				app.inp.hit_keys[k] = true
				held[k] = float(s[2]) if s.size() > 2 else 0.05
				wait = 0.05
			"type":
				# 글자 입력 (콘솔·이름). 콜론은 쓸 수 없다
				var tx: String = ":".join(s.slice(1))
				if app.field.visible: app.field.insert_text_at_caret(tx)   # 입력칸이 열려 있으면 거기로
				else: app.inp.text_input += tx
				wait = 0.05
			"swipe":
				var a := s[1].split(",")
				var gst := {"a": Vector2(float(a[0]), float(a[1])), "b": Vector2(float(a[2]), float(a[3])), "hold": float(a[4]), "dur": max(0.001, float(a[5])), "id": int(a[6]) if a.size() > 6 else 0, "t": 0.0}
				app.inp._ptr_down(gst.id, _scr(gst.a), false)
				gestures.append(gst)
				wait = 0.0
			"press":
				var a2 := s[1].split(",")
				app.inp._ptr_down(int(a2[2]), _scr(Vector2(float(a2[0]), float(a2[1]))), false)
			"move":   # move:x,y,id — 누르고 있는 손가락을 그 자리로 (게임 좌표)
				var a3 := s[1].split(",")
				app.inp._ptr_move(int(a3[2]), _scr(Vector2(float(a3[0]), float(a3[1]))))
			"release":
				var pid := int(s[1])
				if app.inp.pointers.has(pid): app.inp._ptr_up(pid, app.inp.pointers[pid].spos)
			"touch":
				app.inp.touch_seen = true
				app.layout()
			"flick":
				var d := s[1].split(",")
				app.inp.flick = Vector2(float(d[0]), float(d[1])).normalized()
				wait = 0.05
			"shot":
				var path := ":".join(s.slice(1))
				app.get_viewport().get_texture().get_image().save_png(path)
			"call":
				var top = app.scenes[-1]
				if top.has_method("test"): top.test(s[1])
			"state":
				var top2 = app.scenes[-1]
				print("STATE ", JSON.stringify(top2.state() if top2.has_method("state") else {}))
			"quit": app.get_tree().quit()

func _scr(gp: Vector2) -> Vector2:
	return gp * app.inp.view_scale + app.inp.view_pos

func _gestures(dt: float) -> void:
	for gst in gestures.duplicate():
		gst.t += dt
		if gst.t < gst.hold: continue
		var k: float = clamp((gst.t - gst.hold) / gst.dur, 0.0, 1.0)
		var sp := _scr(gst.a.lerp(gst.b, k))
		app.inp._ptr_move(gst.id, sp)
		if k >= 1.0:
			app.inp._ptr_up(gst.id, sp)
			gestures.erase(gst)
