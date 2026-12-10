# 플레이테스트 보조. 실행 인자(-- 뒤)로 단계를 주면 입력을 넣고 화면을 저장한다.
#   --test="wait:1;tap:135,300;key:RIGHT:0.5;shot:/tmp/a.png;call:god;state;quit"
# 단계: wait:초 / tap:x,y(게임 좌표) / key:이름:초 / type:글자 / touch (터치 기기처럼) / shot:경로 / call:이름 / state / quit
extends RefCounted

var app
var steps: Array = []
var wait := 0.0
var held := {}     # 키코드 → 남은 시간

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
				app.inp.text_input += ":".join(s.slice(1))
				wait = 0.05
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
