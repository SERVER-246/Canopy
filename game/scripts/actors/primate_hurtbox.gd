class_name PrimateHurtbox
extends Area3D

## Full-Body Anatomical Hurtbox Area attached directly to animated skeleton/rig pivots (`Layer 8 = 128`).
## Allows deterministic per-zone damage, arm disarms, leg cripples, and headshots without colliding
## with `Layer 1` physics bodies, traps, or `InteractRay` (`mask = 3`).

var owner_ape: Node3D = null
var hit_zone: String = "body" ## head | body | rear | left_arm | right_arm | left_leg | right_leg


func _ready() -> void:
	collision_layer = 128 # Layer 8: dedicated Combat Hurtbox layer!
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("primate_hurtboxes")


static func attach_zone(parent_piv: Node3D, ape: Node3D, zone: String, shape: Shape3D, local_pos: Vector3) -> PrimateHurtbox:
	var hb := PrimateHurtbox.new()
	hb.name = "Hurtbox_%s" % zone.capitalize().replace("_", "")
	hb.owner_ape = ape
	hb.hit_zone = zone
	hb.position = local_pos
	var coll := CollisionShape3D.new()
	coll.shape = shape
	hb.add_child(coll)
	parent_piv.add_child(hb)
	return hb
