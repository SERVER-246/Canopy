extends Node

## Host-Authoritative Drop-In Shared-World Co-op Authority (Milestone 6).
## Enforces locked A3 rules:
## - Single-player is the default local host (`player_count == 1`).
## - Dynamic Co-op Scaling: +35% enemy HP and troop scaling per extra co-op partner (1..4 players).
## - Supports local ENet LAN testing out-of-the-box AND auto-detects GodotSteam / SteamMultiplayerPeer
##   once dropped into `addons/` without modifying gameplay scripts!
## - Pipes proximity voice loudness (RMS amplitude) directly into IslandBlackboard acoustic detection.

const MAX_PLAYERS: int = 4
const COOP_SCALE_PER_EXTRA_PLAYER: float = 0.35
const DEFAULT_ENET_PORT: int = 24565
const VOICE_DETECTION_THRESHOLD: float = 0.35

enum TransportMode {
	LOCAL_SOLO,
	ENET_LAN,
	STEAM_P2P,
}

var transport_mode: TransportMode = TransportMode.LOCAL_SOLO
var connected_peers: Dictionary = {1: "Host"} ## peer_id -> display_name
var steam_available: bool = false
var recorded_voice_snippets: Array[Dictionary] = [] ## {speaker_peer_id: int, line: String, pos: Vector3} (Q3.2b Gibbon Co-op Mimicry!)


func _ready() -> void:
	steam_available = Engine.has_singleton("Steam") or ClassDB.class_exists(&"SteamMultiplayerPeer")
	if multiplayer != null:
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func reset_to_solo() -> void:
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	transport_mode = TransportMode.LOCAL_SOLO
	connected_peers = {1: "Host"}


func is_host_authority() -> bool:
	if transport_mode == TransportMode.LOCAL_SOLO or multiplayer == null or multiplayer.multiplayer_peer == null:
		return true
	return multiplayer.is_server()


func get_player_count() -> int:
	return clampi(connected_peers.size(), 1, MAX_PLAYERS)


func is_coop_session() -> bool:
	return get_player_count() > 1


## Dynamic +35% Scaling per additional co-op player (Locked A3):
## 1P = 1.00x | 2P = 1.35x | 3P = 1.70x | 4P = 2.05x
func get_enemy_hp_multiplier() -> float:
	return 1.0 + COOP_SCALE_PER_EXTRA_PLAYER * float(maxi(0, get_player_count() - 1))


func get_scaled_troop_count(base_count: int) -> int:
	return maxi(1, roundi(float(base_count) * get_enemy_hp_multiplier()))


## Starts a local host-authoritative ENet drop-in session (ideal for 2-window testing on one PC).
func host_enet_session(port: int = DEFAULT_ENET_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	transport_mode = TransportMode.ENET_LAN
	connected_peers = {1: "Host"}
	return OK


func join_enet_session(host_ip: String = "127.0.0.1", port: int = DEFAULT_ENET_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host_ip, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	transport_mode = TransportMode.ENET_LAN
	return OK


## Plug-and-play hook for GodotSteam + SteamMultiplayerPeer (Phase 4 Steamworks release).
func try_host_steam_p2p() -> bool:
	if not ClassDB.class_exists(&"SteamMultiplayerPeer"):
		return false
	var steam_peer: Variant = ClassDB.instantiate(&"SteamMultiplayerPeer")
	if steam_peer == null or not steam_peer.has_method("create_host"):
		return false
	var err: int = int(steam_peer.call("create_host", 0))
	if err != OK:
		return false
	multiplayer.multiplayer_peer = steam_peer
	transport_mode = TransportMode.STEAM_P2P
	connected_peers = {1: "SteamHost"}
	return true


## Feeds co-op proximity voice chat loudness (RMS 0.0..1.0) into IslandBlackboard so
## gibbons and chimpanzees triangulate noisy teammates!
func report_voice_mic_amplitude(peer_id: int, rms_amplitude: float, speaker_pos: Vector3, spoken_phrase: String = "Hey—over here in the brush, cover me!") -> bool:
	if rms_amplitude < VOICE_DETECTION_THRESHOLD:
		return false
	recorded_voice_snippets.append({
		"speaker_peer_id": peer_id,
		"line": spoken_phrase,
		"pos": speaker_pos,
	})
	if recorded_voice_snippets.size() > 16:
		recorded_voice_snippets.pop_front()
	if is_inside_tree() and has_node("/root/IslandBlackboard"):
		get_node("/root/IslandBlackboard").register_world_hazard(speaker_pos, "noise", clampf(rms_amplitude, 0.0, 1.0))
	return connected_peers.has(peer_id) or peer_id == 1


## Locked Q3.2b: Northern White-Cheeked Gibbon Co-op Voice-Exclusion Trick!
## Plays a recorded player voice clip ONLY to OTHER teammates — NEVER to the player whose voice was recorded!
func build_gibbon_coop_mimic_for_listener(listener_peer_id: int) -> Dictionary:
	for idx: int in range(recorded_voice_snippets.size() - 1, -1, -1):
		var entry: Dictionary = recorded_voice_snippets[idx]
		var rec_speaker: int = int(entry["speaker_peer_id"])
		if rec_speaker != listener_peer_id:
			return {
				"audible_to_listener": true,
				"recorded_from_peer_id": rec_speaker,
				"excluded_peer_id": rec_speaker,
				"mimicked_line": str(entry["line"]),
			}
	if not recorded_voice_snippets.is_empty():
		var same_entry: Dictionary = recorded_voice_snippets.back()
		var sp_id: int = int(same_entry["speaker_peer_id"])
		return {
			"audible_to_listener": sp_id != listener_peer_id,
			"recorded_from_peer_id": sp_id,
			"excluded_peer_id": sp_id,
			"mimicked_line": str(same_entry["line"]),
		}
	return {"audible_to_listener": false, "recorded_from_peer_id": -1, "excluded_peer_id": -1, "mimicked_line": ""}


## Simulation helper for unit tests & lobby previews.
func register_simulated_peer(peer_id: int, label: String = "CoopPartner") -> bool:
	if connected_peers.size() >= MAX_PLAYERS:
		return false
	connected_peers[peer_id] = label
	return true


func remove_simulated_peer(peer_id: int) -> void:
	if peer_id != 1:
		connected_peers.erase(peer_id)


func _on_peer_connected(peer_id: int) -> void:
	if connected_peers.size() < MAX_PLAYERS:
		connected_peers[peer_id] = "Contractor_%d" % peer_id


func _on_peer_disconnected(peer_id: int) -> void:
	connected_peers.erase(peer_id)
