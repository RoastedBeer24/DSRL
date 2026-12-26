# 소리: 효과음, 브금, 대사 음성. 버스는 Music / SFX / Voice.
# 브금은 music-<이름>.ogg. 반복 지점은 파일에 구워 두었다(scripts/bake-music-loop.py): 끝나면 가져오기 설정의 loop_offset 으로 돌아간다.
extends Node

const C = preload("res://game/core/cfg.gd")

var save
var _sfx := {}             # 이름 → AudioStream
var _pool: Array = []
var _last := {}            # 이름 → 마지막 재생 시각 (같은 소리가 겹쳐 터지지 않게)
var _mus: Array = []       # 플레이어 2개를 번갈아 쓴다
var _cur := 0
var _track := ""
var _tw := {}              # 브금 플레이어 → 걸려 있는 음량 트윈 (새 곡을 틀 때 끄기 예약을 지운다)
var _voice: AudioStreamPlayer
var _duck := 1.0
var _duck_to := 1.0

func setup(s) -> void:
	save = s
	for b in ["Music", "SFX", "Voice"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p); _pool.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"; m.volume_db = -80.0
		add_child(m); _mus.append(m)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voice"
	add_child(_voice)
	apply_volume()

func apply_volume() -> void:
	var v: Dictionary = save.d.vol
	AudioServer.set_bus_mute(0, save.d.mute)
	AudioServer.set_bus_volume_db(0, linear_to_db(max(0.0001, float(v.master))))
	for b in [["Music", "music"], ["SFX", "sfx"], ["Voice", "voice"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b[0]), linear_to_db(max(0.0001, float(v[b[1]]))))

func toggle_mute() -> void:
	save.d.mute = not save.d.mute
	save.flush(); apply_volume()

func _stream(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null

func play(sfx_name: String, gap := 0.05, vol := 1.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sfx_name, -9.0)) < gap: return
	_last[sfx_name] = now
	if not _sfx.has(sfx_name): _sfx[sfx_name] = _stream("res://assets/audio/%s.mp3" % sfx_name)
	var s: AudioStream = _sfx[sfx_name]
	if s == null: return
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.volume_db = linear_to_db(float(C.SFX_VOL.get(sfx_name, 0.5)) * vol)
			p.play()
			return

## 브금 바꾸기. "" 이면 끈다. 파일은 assets/audio/music-<이름>.ogg
func music(track: String) -> void:
	if track == _track: return
	_track = track
	_fade(_mus[_cur], -80.0, 0.6, true)
	if track == "": return
	var s := _stream("res://assets/audio/music-%s.ogg" % track)
	if s == null: return
	save.d.heard[track] = true   # 회상록에서 다시 들을 수 있다
	_cur = 1 - _cur
	_start(_mus[_cur], s, 0.5)

func _start(p: AudioStreamPlayer, s: AudioStream, t: float) -> void:
	# 0.6초 안에 곡이 다시 바뀌면 이 플레이어에 앞 곡의 끄기 예약이 남아 있다. 지우고, 시간 정지가 남긴 멈춤·빠르기도 되돌린다
	if _tw.has(p) and _tw[p].is_valid(): _tw[p].kill()
	p.stream_paused = false
	p.pitch_scale = 1.0
	p.stream = s
	p.volume_db = -40.0
	p.play()
	_fade(p, 0.0, t, false)

func _fade(p: AudioStreamPlayer, db: float, t: float, stop: bool) -> void:
	if _tw.has(p) and _tw[p].is_valid(): _tw[p].kill()
	var tw := create_tween()
	_tw[p] = tw
	tw.tween_property(p, "volume_db", db, t)
	if stop: tw.tween_callback(p.stop)

## 브금 빠르기(시간 정지): 1 이 보통. 0 에 가까우면 멈춘다(일시 정지)
func tempo(k: float) -> void:
	var p: AudioStreamPlayer = _mus[_cur]
	p.stream_paused = k < 0.05
	p.pitch_scale = maxf(0.05, k)

func voice(path: String) -> bool:
	_voice.stop()
	var s := _stream(path)
	if s == null: return false
	_voice.stream = s
	_voice.play()
	return true

func voice_stop() -> void:
	_voice.stop()

func voice_playing() -> bool:
	return _voice.playing

func duck(on: bool) -> void:
	_duck_to = 0.35 if on else 1.0

func _process(dt: float) -> void:
	if _duck != _duck_to:
		_duck = move_toward(_duck, _duck_to, dt * 3.0)
		var mi := AudioServer.get_bus_index("Music")
		AudioServer.set_bus_volume_db(mi, linear_to_db(max(0.0001, float(save.d.vol.music) * _duck)))
