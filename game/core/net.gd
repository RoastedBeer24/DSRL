# LAN 코옵 통신: 방 알림(UDP 방송), 참여 요청과 승인, 게임 중 메시지.
#   호스트  host_start() → 같은 네트워크에 방을 알린다 → 참여 요청(join_request)이 오면 answer(true/false)
#   게스트  browse_start() → hosts 목록 → join(ip) → 호스트가 수락하면 joined, 거절하면 rejected(60초 잠금)
# 게임 중: 호스트는 send("ev", …)(사건, 순서 보장)·send_fast("snap", …), 게스트는 send("req", …)·send_fast("gs", …).
extends Node

const C = preload("res://game/core/cfg.gd")

signal join_request(info: Dictionary)   # 호스트: 누가 들어오려 한다
signal joined(info: Dictionary)         # 게스트: 수락됨. 호스트: 상대가 들어옴
signal refused(reason: String, wait: float)   # 게스트: version / locked / rejected / full / failed
signal lost                             # 상대와 연결이 끊김
signal message(kind: String, data)      # 로비·강화 화면용

var app
var role := ""              # "" / host / guest
var peer: ENetMultiplayerPeer
var partner := 0            # 연결된 상대의 peer id (없으면 0)
var partner_name := ""
var partner_char := ""        # 호스트: 게스트가 고른 캐릭터 id
var partner_look := ""        # 호스트: 게스트가 장착한 스킨 id (없으면 캐릭터 id). 시작 신호에 실어 양쪽이 같은 모습으로 그린다
var partner_deck := {}        # 호스트: 게스트의 카드 구성 (content/deck.gd 바꿈표)
var my_look := ""             # 게스트: 참여 요청에 실을 내 모습 id (로비가 정한다)
var pending := {}           # 호스트: 승인 대기 중인 요청 { peer, name, device }
var hosts := {}             # 게스트: 찾은 방. id → { name, ip, port, build, t }
var locks := {}             # 게스트: 거절당한 방 id → 다시 요청할 수 있는 시각(초)
var _rejects := {}          # 호스트: 거절한 기기 id → 풀리는 시각
var _udp: PacketPeerUDP
var _beacon_t := 0.0
var _now := 0.0
var _join_host := ""
var _close_t := 0.0          # close_later 로 예약한 닫기까지 남은 시간
# 게임 중 받은 것 (장면이 꺼내 간다)
var in_events: Array = []
var in_reqs: Array = []
var snap = null
var gstate = null

func setup(a) -> void:
	app = a
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("failed"))
	multiplayer.server_disconnected.connect(_on_server_lost)

## 조금 뒤에 닫는다. 마지막으로 보낸 것(런 종료 알림)이 상대에게 닿을 시간을 준다.
## 그사이 방을 새로 열거나 찾기 시작하면 취소된다.
func close_later(sec := 1.5) -> void:
	_close_t = sec

func close() -> void:
	_close_t = 0.0
	if _udp:
		_udp.close()
		_udp = null
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	role = ""
	partner = 0
	pending = {}
	hosts = {}
	in_events.clear(); in_reqs.clear()
	snap = null; gstate = null

func coop() -> bool:
	return partner != 0

# ── 호스트
func host_start() -> bool:
	close()
	peer = ENetMultiplayerPeer.new()
	if peer.create_server(C.COOP.port, 4) != OK:
		peer = null
		return false
	multiplayer.multiplayer_peer = peer
	role = "host"
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)
	_udp.set_dest_address("255.255.255.255", C.COOP.beacon_port)
	return true

## 참여 요청에 답한다. 거절하면 그 기기는 1분 동안 다시 요청할 수 없다.
func answer(ok: bool) -> void:
	if pending.is_empty(): return
	var p := pending
	pending = {}
	if ok:
		partner = p.peer
		partner_name = p.name
		partner_char = p.char
		partner_look = p.get("look", p.char)
		partner_deck = {}   # 방에 들어온 뒤 "char" 로 알려 온다
		_reply.rpc_id(p.peer, "ok", 0.0, app.save.d["name"])
		joined.emit(p)
	else:
		_rejects[p.device] = _now + C.COOP.reject_lock
		_reply.rpc_id(p.peer, "rejected", C.COOP.reject_lock, "")
		_kick_later(p.peer)

func _kick_later(id: int) -> void:
	await get_tree().create_timer(0.5).timeout
	if peer and role == "host" and id != partner: peer.disconnect_peer(id)

@rpc("any_peer", "call_remote", "reliable")
## pchar: "캐릭터 id|모습 id" (모습은 장착한 스킨). 인자 수를 바꾸면 옛 빌드와 버전 확인 전에 호출이 어긋나므로 한 칸에 싣는다
func _ask(pname: String, pbuild: int, device: String, pchar: String) -> void:
	if role != "host": return
	var id := multiplayer.get_remote_sender_id()
	var why := ""
	var wait := 0.0
	if pbuild != app.build: why = "version"
	elif float(_rejects.get(device, 0.0)) > _now:
		why = "locked"
		wait = _rejects[device] - _now
	elif partner != 0 or not pending.is_empty(): why = "full"
	if why != "":
		_reply.rpc_id(id, why, wait, "")
		_kick_later(id)
		return
	var cl := pchar.split("|")
	pending = {"peer": id, "name": pname.substr(0, 12), "device": device, "char": cl[0].substr(0, 16), "look": (cl[1] if cl.size() > 1 else cl[0]).substr(0, 32)}
	join_request.emit(pending)

# ── 게스트
func browse_start() -> void:
	close()
	role = "guest"
	_udp = PacketPeerUDP.new()
	if _udp.bind(C.COOP.beacon_port) != OK: _udp = null

func lock_left(host_id: String) -> float:
	return max(0.0, float(locks.get(host_id, 0.0)) - _now)

func join(ip: String, host_id := "") -> void:
	if peer: peer.close()
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip, C.COOP.port) != OK:
		_fail("failed")
		return
	_join_host = host_id
	multiplayer.multiplayer_peer = peer

func _on_connected() -> void:
	_ask.rpc_id(1, app.save.d["name"], app.build, app.save.d.device, "%s|%s" % [app.save.d["char"], my_look if my_look != "" else str(app.save.d["char"])])

@rpc("authority", "call_remote", "reliable")
func _reply(result: String, wait: float, host_name: String) -> void:
	if result == "ok":
		partner = 1
		partner_name = host_name
		joined.emit({"name": host_name})
		return
	if result == "rejected" or result == "locked":
		if _join_host != "": locks[_join_host] = _now + wait
	_fail(result, wait)

func _fail(reason: String, wait := 0.0) -> void:
	if peer and role == "guest":
		peer.close()
		peer = null
		multiplayer.multiplayer_peer = null
	refused.emit(reason, wait)

# ── 공통
func _on_peer_connected(_id: int) -> void:
	pass

func _on_peer_disconnected(id: int) -> void:
	if not pending.is_empty() and pending.peer == id:
		pending = {}
		message.emit("cancel", null)
	if id == partner:
		partner = 0
		_emit_lost.call_deferred()

## 끊김 알림은 다음 프레임에 보낸다. 받는 쪽이 close() 를 부르는데,
## 멀티플레이 신호를 처리하는 도중에 peer 를 닫으면 엔진이 죽는다.
func _emit_lost() -> void:
	lost.emit()

func _on_server_lost() -> void:
	if partner != 0:
		partner = 0
		_emit_lost.call_deferred()
	else: _fail.call_deferred("failed")

func send(kind: String, data) -> void:
	if partner != 0: _msg.rpc_id(partner, kind, data)

func send_fast(kind: String, data) -> void:
	if partner != 0: _fast.rpc_id(partner, kind, data)

@rpc("any_peer", "call_remote", "reliable")
func _msg(kind: String, data) -> void:
	if multiplayer.get_remote_sender_id() != partner: return
	match kind:
		"ev": in_events.append_array(data)
		"req": in_reqs.append_array(data)
		_: message.emit(kind, data)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _fast(kind: String, data) -> void:
	if multiplayer.get_remote_sender_id() != partner: return
	if kind == "snap": snap = data
	elif kind == "gs": gstate = data

func _process(dt: float) -> void:
	_now += dt
	if _close_t > 0.0:
		_close_t -= dt
		if _close_t <= 0.0: close()
	if _udp == null: return
	if role == "host":
		_beacon_t -= dt
		if _beacon_t <= 0.0:
			_beacon_t = 1.0
			_udp.put_packet(JSON.stringify({"dsrl": 1, "id": app.save.d.device, "name": app.save.d["name"], "build": app.build, "port": C.COOP.port, "full": partner != 0}).to_utf8_buffer())
	elif role == "guest":
		while _udp.get_available_packet_count() > 0:
			var pk := _udp.get_packet()
			var j = JSON.parse_string(pk.get_string_from_utf8())
			if j is Dictionary and j.get("dsrl") == 1 and j.get("id") != app.save.d.device:
				hosts[j.id] = {"id": j.id, "name": str(j.name).substr(0, 12), "ip": _udp.get_packet_ip(), "build": int(j.build), "full": j.full, "t": _now}
		for id in hosts.keys():
			if _now - hosts[id].t > 3.5: hosts.erase(id)

## 이 기기의 LAN 주소 (방 화면에 보여 준다).
static func local_ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.split(".")[1]) >= 16 and int(a.split(".")[1]) <= 31): return a
	return ""
