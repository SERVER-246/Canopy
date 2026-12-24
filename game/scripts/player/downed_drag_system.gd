class_name DownedDragSystem
extends Node

## Locked A3 Mechanic: Chimp Downed-and-Dragged System (Solo 15s Knife Struggle + Co-op 45s Rescue).
## - When player hits 0 HP near a Pan primate (Chimp/Bonobo):
##   - In SOLO: enters 15-second knife struggle escape window (12 rapid struggle presses with blade
##     breaks free at 25 HP and stuns the dragging ape for 3.0s; failing finishes lethal mauling).
##   - In CO-OP: ape drags player into dark brush during a 45-second bleed-out rescue window;
##     teammate interaction or killing the dragger revives player at 35 HP!

const SOLO_STRUGGLE_WINDOW_SEC: float = 15.0
const COOP_RESCUE_WINDOW_SEC: float = 45.0
const SOLO_REQUIRED_STRUGGLES: int = 12
const DRAG_SPEED_MPS: float = 2.6

var is_downed: bool = false
var is_solo_struggle: bool = true
var remaining_sec: float = 0.0
var struggle_presses: int = 0
var dragging_ape: Node3D = null
var drag_target_pos: Vector3 = Vector3.ZERO


func begin_downed_drag(ape: Node3D, is_coop_session: bool, brush_target: Vector3) -> void:
	is_downed = true
	is_solo_struggle = not is_coop_session
	remaining_sec = COOP_RESCUE_WINDOW_SEC if is_coop_session else SOLO_STRUGGLE_WINDOW_SEC
	struggle_presses = 0
	dragging_ape = ape
	drag_target_pos = brush_target

	if is_inside_tree() and has_node("/root/EventBus"):
		var msg := (
			"DRAGGED BY CHIMP! Mash [E / FIRE] (%d times in 15s) to knife-struggle free!" % SOLO_REQUIRED_STRUGGLES
			if is_solo_struggle
			else "DOWNED! Chimp dragging you into dark brush — teammates have 45s to rescue!"
		)
		get_node("/root/EventBus").radio_voice_line.emit("TRAUMA", msg, 5.0)


## Called on [E] or [FIRE] press while downed in solo mode.
## Returns "escaped" if player broke free, otherwise "struggling".
func attempt_solo_knife_struggle(has_blade: bool = true) -> String:
	if not is_downed or not is_solo_struggle or not has_blade:
		return "blocked"
	struggle_presses += 1
	if struggle_presses >= SOLO_REQUIRED_STRUGGLES:
		if dragging_ape != null and is_instance_valid(dragging_ape) and dragging_ape.has_method("receive_non_lethal_disruptor"):
			dragging_ape.set("stun_remaining_sec", 3.0)
			dragging_ape.set("state", PrimateAgent.AIState.STUNNED)
		_clear()
		return "escaped"
	return "struggling"


## Called by a co-op teammate rescuing a downed player (or killing the dragging ape).
func complete_coop_rescue() -> bool:
	if not is_downed:
		return false
	_clear()
	return true


## Steps drag movement & bleed-out timer. Returns "expired_fatal" if timer hits 0,
## "escaped" if dragging ape died in co-op, or "active".
func step_drag(delta: float, player_node: Node3D) -> String:
	if not is_downed:
		return "inactive"

	# If dragging ape was killed by a teammate, auto-release downed player for quick pickup/stand
	if dragging_ape != null and is_instance_valid(dragging_ape):
		if int(dragging_ape.get("state")) == PrimateAgent.AIState.DEAD:
			_clear()
			return "escaped"
		if player_node != null:
			var diff := drag_target_pos - player_node.global_position
			diff.y = 0.0
			if diff.length_squared() > 0.25:
				var dir := diff.normalized()
				# Fixes Flaw B2: Drive downed drag through Jolt CharacterBody3D move_and_slide() + terrain floor clamp!
				if player_node is CharacterBody3D:
					var cb := player_node as CharacterBody3D
					cb.velocity.x = dir.x * DRAG_SPEED_MPS
					cb.velocity.z = dir.z * DRAG_SPEED_MPS
					if not cb.is_on_floor():
						cb.velocity.y -= 14.5 * delta
					cb.move_and_slide()
					if cb.is_inside_tree() and cb.get_tree().current_scene is PelagusIslandBuilder:
						var fy := PelagusIslandBuilder.sample_height(cb.global_position.x, cb.global_position.z)
						if cb.global_position.y < fy:
							cb.global_position.y = fy
							cb.velocity.y = 0.0
				else:
					player_node.global_position += dir * DRAG_SPEED_MPS * delta

				# Dramatic low-to-mud camera tilt looking toward the dragging chimp!
				if "head" in player_node and player_node.head != null:
					player_node.head.position.y = lerpf(player_node.head.position.y, 0.42, clampf(delta * 8.0, 0.0, 1.0))

	remaining_sec -= delta
	if remaining_sec <= 0.0:
		_clear()
		return "expired_fatal"
	return "active"


func _clear() -> void:
	is_downed = false
	remaining_sec = 0.0
	struggle_presses = 0
	dragging_ape = null
