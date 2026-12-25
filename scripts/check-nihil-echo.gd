# 니힐 메아리·바닥 검사: 구역 보스가 모두 메아리 목록(rift.gd 의 SRC)에 있고, 목록의 보스가 모두 실제로 뽑히며, 쓰는 기술이 있는지 본다.
# 배포 빌드는 마지막 줄이 "문제 0건" 이 아니면 멈춘다 (엔진이 끝나면서 죽는 일이 있어 종료 코드로는 보지 않는다).
#   godot --headless --path . -s scripts/check-nihil-echo.gd
extends SceneTree

func _init() -> void:
	var RIFT = load("res://game/content/worlds/rift.gd")
	var Content = load("res://game/content/index.gd")
	var bad: Array = []
	var cast: String = RIFT.source_code if RIFT.has_source_code() else FileAccess.get_file_as_string("res://game/content/worlds/rift.gd")
	var total := 0
	for w in Content.worlds():
		var ids: Array = RIFT.SRC.get(w.id, [])
		if ids.is_empty(): bad.append("%s: 메아리 목록이 없다" % w.id); continue
		if RIFT.EN % ids.size() != 0: bad.append("%s: 보스 수 %d 로는 고르게 뽑히지 않는다 (EN 을 키운다)" % [w.id, ids.size()])
		for b in Content.zone_bosses(w):
			if not ids.has(b.id): bad.append("%s: 구역 보스 %s 가 메아리 목록에 없다" % [w.id, b.id])
		# 실제로 뽑아 본다: 열린 차원 페이즈와 종막
		var got := {}
		var last := ""
		var rng := RandomNumberGenerator.new()
		for s in 60:
			rng.seed = s
			var e := {"dims": [w.id, w.id, w.id], "phase": 1 + s % 2, "eord": RIFT.echo_order(rng)}
			last = ""
			for k in 96:
				var id: String = RIFT.echo_src(e, k)[1]
				if id == last: bad.append("%s: %s 가 바로 이어 나온다" % [w.id, id])
				last = id
				var pr: Array = RIFT.echo_pair(e, k)   # 3페이즈: 둘째 보스는 다른 보스이고, 혼자 쓰는 기술이 끼지 않는다
				if not pr.is_empty() and (pr[1] == id or RIFT.SOLO.has(pr[1]) or RIFT.SOLO.has(id)): bad.append("%s: %s 와 %s 를 함께 쓴다" % [w.id, id, pr[1]])
				got[id] = got.get(id, 0) + 1
		for id in ids:
			total += 1
			var p: float = got.get(id, 0) / float(60 * 96) * ids.size()
			if p < 0.85 or p > 1.15: bad.append("%s: %s 가 고르지 않게 뽑힌다 (기대의 %d%%)" % [w.id, id, roundi(p * 100)])
			if not cast.contains("\t\t\"%s\": " % id): bad.append("%s: %s 의 메아리 기술(_cast)이 없다" % [w.id, id])
	# 바닥: 히든 보스가 모두 nihil_floor.gd 의 목록에 있고, 기술이 있고, 한 바퀴마다 한 번씩 나오나
	var FL = load("res://game/content/worlds/nihil_floor.gd")
	var fcast: String = FileAccess.get_file_as_string("res://game/content/worlds/nihil_floor.gd")
	var fids: Array = FL.SRC.map(func(s): return s[1])
	for w in Content.all_worlds():
		if w.get("hidden") and w.final and not fids.has(w.boss.id): bad.append("%s: 히든 보스 %s 가 니힐의 바닥 목록에 없다" % [w.id, w.boss.id])
	for s in FL.SRC:
		if Content.world(s[0]) == null: bad.append("바닥: 세계 %s 가 없다" % s[0])
		if not fcast.contains("\t\t\"%s\":" % s[1]): bad.append("바닥: %s 의 기술(_cast)이 없다" % s[1])
	var fg := {"rng": RandomNumberGenerator.new()}
	var fe := {"v": {}}
	var prev := -1
	for r in 50:
		var seen := {}
		for k in fids.size():
			var x: int = FL._next(fg, fe)
			if x == prev: bad.append("바닥: %s 가 바로 이어 나온다" % fids[x])
			prev = x
			seen[x] = true
		if seen.size() != fids.size(): bad.append("바닥: 한 바퀴에 빠진 히든 보스가 있다")
	total += fids.size()
	for b in bad: print(b)
	print("니힐 메아리 %d명, 문제 %d건" % [total, bad.size()])
	Content.release()
	quit()
