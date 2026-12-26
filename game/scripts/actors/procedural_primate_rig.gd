class_name ProceduralPrimateRig
extends Node3D

## Articulated Multi-Part Procedural Primate Body & Limb Animator.
## Replaces blocky single-capsule placeholders with recognizable Hominoidea anatomy
## (knuckle-walking posture, broad shoulders, muzzle/brow, species traits like Siamang throat sac,
## Orangutan cheek flanges, Gibbon white cheek tufts, Gorilla silver saddle & skull crest,
## Western Chimp wooden spear, Alpha chest scars, and wounded cave ape gauze bandages).
## Lives inside `VisualAnchor` — automatically yields if a custom `.glb` AnimationPlayer is added later!

var body_pivot: Node3D = null
var head_pivot: Node3D = null
var left_arm_pivot: Node3D = null
var right_arm_pivot: Node3D = null
var left_leg_pivot: Node3D = null
var right_leg_pivot: Node3D = null
var held_scrap_shield: MeshInstance3D = null
var held_stolen_weapon: MeshInstance3D = null
var held_disarmed_trap: MeshInstance3D = null
var hurtboxes: Array[PrimateHurtbox] = []
var leg_crippled: bool = false

var _anim_time: float = 0.0
var _base_lean_rad: float = 0.42
var _base_hip_y: float = 0.55
var _profile_ref: SpeciesProfile = null
var _is_gorilla_flag: bool = false
var _fur_shader_mat: ShaderMaterial = null
var _skin_shader_mat: ShaderMaterial = null
var _eye_shader_mat: ShaderMaterial = null
var broken_hope_mode: bool = false ## Act III Titan-Fall passive cowering/trembling posture!

static var _coat_shader_cached: Shader = null


func build_for_species(
	profile: SpeciesProfile,
	species_id: String,
	is_alpha: bool,
	is_raid_captain: bool,
	is_passive_wounded: bool
) -> void:
	var h: float = profile.greybox_scale.y
	var w: float = profile.greybox_scale.x
	var group: String = profile.taxonomic_group

	var fur_col: Color = profile.greybox_color
	if is_raid_captain:
		fur_col = fur_col.lerp(Color(0.72, 0.18, 0.12), 0.55)
	elif is_alpha:
		fur_col = fur_col.lightened(0.10)

	var skin_col: Color = fur_col.darkened(0.28)
	if species_id == "western_chimpanzee":
		skin_col = Color(0.52, 0.40, 0.32)
	elif species_id == "bonobo":
		skin_col = Color(0.14, 0.11, 0.12)

	var fur_mat: Material = _make_coat_material(fur_col, 0.88, false)
	var skin_mat: Material = _make_coat_material(skin_col, 0.72, false)

	var is_gorilla: bool = (group == "Gorilla")
	var is_orang: bool = (group == "Orangutan")
	var is_lesser: bool = (group == "Lesser Ape")
	_profile_ref = profile
	_is_gorilla_flag = is_gorilla

	_base_lean_rad = deg_to_rad(32.0 if is_gorilla else (14.0 if is_lesser else 25.0))
	_base_hip_y = h * (0.44 if is_gorilla else 0.48)

	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	body_pivot.position = Vector3(0.0, _base_hip_y, 0.0)
	body_pivot.rotation.x = -_base_lean_rad
	add_child(body_pivot)

	# Pelvis & Muscular Torso + Broad Primate Chest
	var chest_scale: float = 1.20 if is_gorilla else (1.10 if is_orang else (0.85 if is_lesser else 1.02))
	_add_sphere(body_pivot, Vector3(w * 0.34, h * 0.16, w * 0.32), fur_mat, Vector3(0.0, 0.0, 0.03))
	_add_capsule(body_pivot, w * 0.28 * chest_scale, h * 0.44, fur_mat, Vector3(0.0, h * 0.20, 0.0))
	_add_sphere(body_pivot, Vector3(w * 0.36 * chest_scale, h * 0.21, w * 0.32 * chest_scale), fur_mat, Vector3(0.0, h * 0.32, -0.02))

	# Gorilla Silverback Saddle
	if is_gorilla:
		var silver_mat := _make_mat(Color(0.62, 0.64, 0.66), 0.82)
		_add_sphere(body_pivot, Vector3(w * 0.34 * chest_scale, h * 0.20, w * 0.28), silver_mat, Vector3(0.0, h * 0.22, 0.08))

	# Alpha Battle-Scar & Intimidating Bulk (1.35x Towering Titan Scale for Eastern Mountain Gorilla — Q3.10a!)
	if is_alpha:
		scale = Vector3.ONE * (1.36 if species_id == "eastern_mountain_gorilla" else 1.18)
		var scar_mat := _make_mat(Color(0.84, 0.52, 0.46), 0.65)
		var scar := _add_capsule(body_pivot, w * 0.022, h * 0.18, scar_mat, Vector3(0.02, h * 0.32, -w * 0.31 * chest_scale))
		scar.rotation.z = deg_to_rad(38.0)

	# Passive Wounded Sanctuary Ape Bandages
	if is_passive_wounded:
		var gauze_mat := _make_mat(Color(0.92, 0.89, 0.84), 0.9)
		_add_cylinder(body_pivot, w * 0.42 * chest_scale, w * 0.40 * chest_scale, h * 0.16, gauze_mat, Vector3(0.0, h * 0.24, 0.0))
		scale = Vector3.ONE * 0.90

	# Head, Muzzle, Brow Ridge, Eyes & Species-Specific Anatomy
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, h * 0.46, -0.06)
	head_pivot.rotation.x = _base_lean_rad * 0.85
	body_pivot.add_child(head_pivot)

	var head_r: float = w * (0.29 if is_gorilla else 0.26)
	_add_sphere(head_pivot, Vector3(head_r, head_r * 1.08, head_r * 1.05), fur_mat, Vector3.ZERO)
	_add_sphere(head_pivot, Vector3(head_r * 0.72, head_r * 0.62, head_r * 0.78), skin_mat, Vector3(0.0, -head_r * 0.22, -head_r * 0.72))
	_add_sphere(head_pivot, Vector3(head_r * 0.88, head_r * 0.26, head_r * 0.45), skin_mat, Vector3(0.0, head_r * 0.34, -head_r * 0.68))

	# Light-gated tapetum primate eyes (ONLY glint inside active flashlight/flare/floodlight cone!)
	var eye_mat: Material = _make_coat_material(Color(0.88, 0.58, 0.18), 0.22, true)
	_add_sphere(head_pivot, Vector3.ONE * (head_r * 0.13), eye_mat, Vector3(-head_r * 0.34, head_r * 0.16, -head_r * 0.86))
	_add_sphere(head_pivot, Vector3.ONE * (head_r * 0.13), eye_mat, Vector3(head_r * 0.34, head_r * 0.16, -head_r * 0.86))

	# Ears (Pan / Lesser Ape) or Species Traits
	if group == "Pan" or is_lesser:
		_add_sphere(head_pivot, Vector3(head_r * 0.18, head_r * 0.34, head_r * 0.12), skin_mat, Vector3(-head_r * 0.96, head_r * 0.08, -0.02))
		_add_sphere(head_pivot, Vector3(head_r * 0.18, head_r * 0.34, head_r * 0.12), skin_mat, Vector3(head_r * 0.96, head_r * 0.08, -0.02))
	if species_id == "siamang":
		var sac_mat := _make_mat(Color(0.32, 0.12, 0.14), 0.7)
		_add_sphere(head_pivot, Vector3(head_r * 0.68, head_r * 0.65, head_r * 0.68), sac_mat, Vector3(0.0, -head_r * 0.78, -head_r * 0.35))
	elif species_id == "white_cheeked_gibbon":
		var tuft_mat := _make_mat(Color(0.92, 0.90, 0.84), 0.85)
		_add_sphere(head_pivot, Vector3(head_r * 0.28, head_r * 0.52, head_r * 0.35), tuft_mat, Vector3(-head_r * 0.82, -head_r * 0.10, -head_r * 0.35))
		_add_sphere(head_pivot, Vector3(head_r * 0.28, head_r * 0.52, head_r * 0.35), tuft_mat, Vector3(head_r * 0.82, -head_r * 0.10, -head_r * 0.35))
	elif species_id in ["bornean_orangutan", "tapanuli_orangutan"]:
		_add_sphere(head_pivot, Vector3(head_r * 0.26, head_r * 0.92, head_r * 0.62), skin_mat, Vector3(-head_r * 0.95, 0.0, -head_r * 0.25))
		_add_sphere(head_pivot, Vector3(head_r * 0.26, head_r * 0.92, head_r * 0.62), skin_mat, Vector3(head_r * 0.95, 0.0, -head_r * 0.25))
	elif is_gorilla:
		_add_sphere(head_pivot, Vector3(head_r * 0.52, head_r * 0.48, head_r * 0.75), fur_mat, Vector3(0.0, head_r * 0.78, 0.04))

	# Long Articulated Primate Arms (Knuckle-Reach!)
	var arm_len: float = h * (0.62 if (is_lesser or is_orang) else 0.52)
	var arm_r: float = w * (0.17 if is_gorilla else (0.09 if is_lesser else 0.13))
	var shoulder_x: float = w * 0.48 * chest_scale

	left_arm_pivot = _build_limb("LeftArmPivot", Vector3(-shoulder_x, h * 0.36, -0.02), arm_r, arm_len, fur_mat, skin_mat, _base_lean_rad * 0.7)
	right_arm_pivot = _build_limb("RightArmPivot", Vector3(shoulder_x, h * 0.36, -0.02), arm_r, arm_len, fur_mat, skin_mat, _base_lean_rad * 0.7)
	body_pivot.add_child(left_arm_pivot)
	body_pivot.add_child(right_arm_pivot)

	# Western Chimpanzee carries a sharpened wooden hunting spear!
	if species_id == "western_chimpanzee":
		var spear_mat := _make_mat(Color(0.48, 0.34, 0.18), 0.85)
		var spear := _add_cylinder(right_arm_pivot, 0.012, 0.024, h * 1.25, spear_mat, Vector3(0.0, -arm_len * 0.88, -0.15))
		spear.rotation.x = deg_to_rad(78.0)

	# Muscular Bent Primate Legs (attached at hip level)
	var leg_len: float = _base_hip_y * 0.96
	var leg_r: float = w * (0.18 if is_gorilla else 0.13)
	var hip_x: float = w * 0.28
	left_leg_pivot = _build_limb("LeftLegPivot", Vector3(-hip_x, _base_hip_y, 0.04), leg_r, leg_len, fur_mat, skin_mat, 0.0)
	right_leg_pivot = _build_limb("RightLegPivot", Vector3(hip_x, _base_hip_y, 0.04), leg_r, leg_len, fur_mat, skin_mat, 0.0)
	add_child(left_leg_pivot)
	add_child(right_leg_pivot)

	# Toggleable physical props held by primates (Scrap Shield Q3.9b | Carried Trap Q3.3b | Stolen Rifle A6)!
	var scrap_mat := _make_mat(Color(0.42, 0.38, 0.35), 0.55)
	held_scrap_shield = MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(w * 0.95, h * 0.62, 0.06)
	sbox.material = scrap_mat
	held_scrap_shield.mesh = sbox
	held_scrap_shield.position = Vector3(0.0, h * 0.22, -w * 0.48)
	held_scrap_shield.visible = false
	body_pivot.add_child(held_scrap_shield)

	var gun_mat := _make_mat(Color(0.16, 0.17, 0.19), 0.45)
	held_stolen_weapon = MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(0.08, 0.14, 0.72)
	gbox.material = gun_mat
	held_stolen_weapon.mesh = gbox
	held_stolen_weapon.position = Vector3(0.0, -arm_len * 0.88, -0.25)
	held_stolen_weapon.visible = false
	right_arm_pivot.add_child(held_stolen_weapon)

	var trap_mat := _make_mat(Color(0.32, 0.36, 0.28), 0.65)
	held_disarmed_trap = MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(0.34, 0.12, 0.34)
	tbox.material = trap_mat
	held_disarmed_trap.mesh = tbox
	held_disarmed_trap.position = Vector3(-0.08, -arm_len * 0.72, -0.14)
	held_disarmed_trap.visible = false
	left_arm_pivot.add_child(held_disarmed_trap)


func attach_anatomical_hurtboxes(ape: Node3D, profile: SpeciesProfile) -> void:
	if body_pivot == null or profile == null:
		return
	for hb: PrimateHurtbox in hurtboxes:
		if is_instance_valid(hb):
			hb.queue_free()
	hurtboxes.clear()

	var h: float = profile.greybox_scale.y
	var w: float = profile.greybox_scale.x
	var group: String = profile.taxonomic_group
	var is_gorilla: bool = (group == "Gorilla")
	var is_orang: bool = (group == "Orangutan")
	var is_lesser: bool = (group == "Lesser Ape")
	var chest_scale: float = 1.20 if is_gorilla else (1.10 if is_orang else (0.85 if is_lesser else 1.02))

	# 1) Head / Cranium + Muzzle Hurtbox (follows animated forward lean & Alpha/Titan scale!)
	if head_pivot != null:
		var head_r: float = w * (0.29 if is_gorilla else 0.26)
		var hshape := SphereShape3D.new()
		hshape.radius = maxf(0.16, head_r * 1.22)
		hurtboxes.append(PrimateHurtbox.attach_zone(head_pivot, ape, "head", hshape, Vector3(0.0, 0.0, -head_r * 0.22)))

	# 2) Front Torso/Chest Hurtbox + Rear/Back Hurtbox on BodyPivot
	var tshape := CapsuleShape3D.new()
	tshape.radius = maxf(0.16, w * 0.36 * chest_scale)
	tshape.height = maxf(tshape.radius * 2.1, h * 0.54)
	hurtboxes.append(PrimateHurtbox.attach_zone(body_pivot, ape, "body", tshape, Vector3(0.0, h * 0.22, -0.02)))

	var bshape := BoxShape3D.new()
	bshape.size = Vector3(w * 0.62 * chest_scale, h * 0.44, maxf(0.18, w * 0.26))
	hurtboxes.append(PrimateHurtbox.attach_zone(body_pivot, ape, "rear", bshape, Vector3(0.0, h * 0.22, w * 0.22 * chest_scale)))

	# 3) Left & Right Arm Hurtboxes (shot -> disarms held shield/rifle/trap!)
	var arm_len: float = h * (0.62 if (is_lesser or is_orang) else 0.52)
	var arm_r: float = maxf(0.09, w * (0.19 if is_gorilla else (0.12 if is_lesser else 0.15)))
	if left_arm_pivot != null:
		var lashape := CapsuleShape3D.new()
		lashape.radius = arm_r
		lashape.height = maxf(arm_r * 2.1, arm_len)
		hurtboxes.append(PrimateHurtbox.attach_zone(left_arm_pivot, ape, "left_arm", lashape, Vector3(0.0, -arm_len * 0.46, 0.0)))
	if right_arm_pivot != null:
		var rashape := CapsuleShape3D.new()
		rashape.radius = arm_r
		rashape.height = maxf(arm_r * 2.1, arm_len)
		hurtboxes.append(PrimateHurtbox.attach_zone(right_arm_pivot, ape, "right_arm", rashape, Vector3(0.0, -arm_len * 0.46, 0.0)))

	# 4) Left & Right Leg Hurtboxes (shot -> persistent limp & breaks Gorilla charges!)
	var leg_len: float = _base_hip_y * 0.96
	var leg_r: float = maxf(0.10, w * (0.20 if is_gorilla else 0.15))
	if left_leg_pivot != null:
		var llshape := CapsuleShape3D.new()
		llshape.radius = leg_r
		llshape.height = maxf(leg_r * 2.1, leg_len)
		hurtboxes.append(PrimateHurtbox.attach_zone(left_leg_pivot, ape, "left_leg", llshape, Vector3(0.0, -leg_len * 0.46, 0.0)))
	if right_leg_pivot != null:
		var rlshape := CapsuleShape3D.new()
		rlshape.radius = leg_r
		rlshape.height = maxf(leg_r * 2.1, leg_len)
		hurtboxes.append(PrimateHurtbox.attach_zone(right_leg_pivot, ape, "right_leg", rlshape, Vector3(0.0, -leg_len * 0.46, 0.0)))


func apply_golden_buff_coat() -> void:
	apply_golden_buff_gibbon_coat()


func apply_golden_buff_gibbon_coat() -> void:
	var buff_col := Color(0.86, 0.72, 0.40)
	if _fur_shader_mat != null:
		_fur_shader_mat.set_shader_parameter("base_coat_color", buff_col)
		return
	var buff_mat := _make_mat(buff_col, 0.85)
	for piv: Node3D in [body_pivot, head_pivot, left_arm_pivot, right_arm_pivot, left_leg_pivot, right_leg_pivot]:
		if piv == null:
			continue
		for c: Node in piv.get_children():
			if c is MeshInstance3D and c != held_scrap_shield and c != held_stolen_weapon and c != held_disarmed_trap:
				(c as MeshInstance3D).material_override = buff_mat


func update_coat_environment(wetness: float, thermal_on: bool, mud_masked: bool, cone_illum: float, rim_col: Color, rim_str: float) -> void:
	var t_val := 1.0 if thermal_on else 0.0
	var t_mask := 0.04 if mud_masked else 1.0
	for sm: ShaderMaterial in [_fur_shader_mat, _skin_shader_mat]:
		if sm != null:
			sm.set_shader_parameter("weather_wetness", wetness)
			sm.set_shader_parameter("thermal_mode", t_val)
			sm.set_shader_parameter("thermal_mask", t_mask)
			sm.set_shader_parameter("rim_tint_color", rim_col)
			sm.set_shader_parameter("rim_strength", rim_str)
	if _eye_shader_mat != null:
		_eye_shader_mat.set_shader_parameter("thermal_mode", t_val)
		_eye_shader_mat.set_shader_parameter("thermal_mask", t_mask)
		_eye_shader_mat.set_shader_parameter("active_cone_illumination", clampf(cone_illum, 0.0, 1.0))


func _build_limb(limb_name: String, pos: Vector3, radius: float, total_len: float, fur_mat: Material, skin_mat: Material, rest_x: float) -> Node3D:
	var piv := Node3D.new()
	piv.name = limb_name
	piv.position = pos
	piv.rotation.x = rest_x
	var upper_l := total_len * 0.52
	var lower_l := total_len * 0.50
	_add_capsule(piv, radius, upper_l, fur_mat, Vector3(0.0, -upper_l * 0.45, 0.0))
	_add_capsule(piv, radius * 0.86, lower_l, fur_mat, Vector3(0.0, -upper_l * 0.88 - lower_l * 0.42, -0.03))
	_add_sphere(piv, Vector3(radius * 1.15, radius * 0.85, radius * 1.35), skin_mat, Vector3(0.0, -total_len * 0.94, -0.05))
	return piv


func animate_procedural(action_name: String, delta: float) -> void:
	if body_pivot == null:
		return
	_anim_time += delta

	match action_name:
		"die":
			body_pivot.rotation.x = lerpf(body_pivot.rotation.x, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			left_arm_pivot.rotation.x = 0.6
			right_arm_pivot.rotation.x = -0.4
			return

		"territorial_threat":
			# Dramatic wild primate bluff display: rears upright, beats chest / waves arms & sways!
			var t := _anim_time * 11.0
			body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -deg_to_rad(8.0), clampf(delta * 8.0, 0.0, 1.0))
			body_pivot.position.y = _base_hip_y + absf(sin(t * 0.5)) * 0.06
			left_arm_pivot.rotation.x = -deg_to_rad(105.0) + sin(t) * 0.55
			right_arm_pivot.rotation.x = -deg_to_rad(105.0) - sin(t) * 0.55
			left_arm_pivot.rotation.z = deg_to_rad(24.0)
			right_arm_pivot.rotation.z = -deg_to_rad(24.0)
			head_pivot.rotation.y = sin(t * 0.4) * 0.25

		"climb_canopy":
			var t := _anim_time * 9.5
			body_pivot.rotation.x = -deg_to_rad(6.0)
			left_arm_pivot.rotation.x = -deg_to_rad(145.0) + sin(t) * 0.65
			right_arm_pivot.rotation.x = -deg_to_rad(145.0) - sin(t) * 0.65
			left_leg_pivot.rotation.x = sin(t) * 0.45
			right_leg_pivot.rotation.x = -sin(t) * 0.45

		"attack_melee", "swing_rifle", "ram_charge":
			var t := _anim_time * 14.0
			body_pivot.rotation.x = -_base_lean_rad + sin(t) * 0.25
			left_arm_pivot.rotation.x = -deg_to_rad(85.0) + sin(t) * 0.95
			right_arm_pivot.rotation.x = -deg_to_rad(85.0) + sin(t + 0.4) * 0.95
			left_leg_pivot.rotation.x = -sin(t) * 0.55
			right_leg_pivot.rotation.x = sin(t) * 0.55

		"move_ground", "sprint_chase":
			var rate := 12.5 if action_name == "sprint_chase" else 7.8
			if leg_crippled:
				rate *= 0.62
			var t := _anim_time * rate
			var swing := 0.72 if action_name == "sprint_chase" else 0.46
			var limp_roll := sin(t) * 0.14 if leg_crippled else 0.0
			body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -_base_lean_rad - 0.12, clampf(delta * 10.0, 0.0, 1.0))
			body_pivot.rotation.z = lerpf(body_pivot.rotation.z, limp_roll, clampf(delta * 10.0, 0.0, 1.0))
			body_pivot.position.y = _base_hip_y + absf(sin(t)) * 0.055
			left_arm_pivot.rotation.x = _base_lean_rad * 0.7 + sin(t) * swing
			right_arm_pivot.rotation.x = _base_lean_rad * 0.7 - sin(t) * swing
			left_arm_pivot.rotation.z = 0.0
			right_arm_pivot.rotation.z = 0.0
			left_leg_pivot.rotation.x = -sin(t) * swing * 0.85
			right_leg_pivot.rotation.x = sin(t) * swing * (0.35 if leg_crippled else 0.85)
			head_pivot.rotation.y = 0.0

		_:
			if broken_hope_mode:
				# Act III Titan-Fall Broken-Hope Huddle: crouched low, arms cradling head/infant, subtle trembling
				var tr := _anim_time * 19.0
				body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -deg_to_rad(52.0), clampf(delta * 6.0, 0.0, 1.0))
				body_pivot.position.y = _base_hip_y * 0.68 + sin(tr) * 0.008
				left_arm_pivot.rotation.x = -deg_to_rad(68.0) + sin(tr * 1.1) * 0.04
				right_arm_pivot.rotation.x = -deg_to_rad(68.0) - sin(tr * 1.1) * 0.04
				left_arm_pivot.rotation.z = -deg_to_rad(18.0)
				right_arm_pivot.rotation.z = deg_to_rad(18.0)
				head_pivot.rotation.x = -deg_to_rad(18.0)
				head_pivot.rotation.y = sin(tr * 0.7) * 0.06
				return
			# Natural idle foraging / breathing / curious scanning
			var t := _anim_time * 2.1
			body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -_base_lean_rad, clampf(delta * 6.0, 0.0, 1.0))
			body_pivot.position.y = _base_hip_y + sin(t) * 0.018
			left_arm_pivot.rotation.x = _base_lean_rad * 0.75
			right_arm_pivot.rotation.x = _base_lean_rad * 0.75 + sin(t * 1.3) * 0.18
			left_arm_pivot.rotation.z = 0.0
			right_arm_pivot.rotation.z = 0.0
			left_leg_pivot.rotation.x = 0.0
			right_leg_pivot.rotation.x = 0.0
			head_pivot.rotation.y = sin(t * 0.7) * 0.32


static var _shared_mat_cache: Dictionary = {}


func _make_coat_material(col: Color, rough: float, is_eye: bool) -> Material:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return _make_mat(col, rough, false)
	if _coat_shader_cached == null and ResourceLoader.exists("res://shaders/lookdev_primate_coat.gdshader"):
		_coat_shader_cached = load("res://shaders/lookdev_primate_coat.gdshader") as Shader
	if _coat_shader_cached == null:
		return _make_mat(col, rough, false)
	var sm := ShaderMaterial.new()
	sm.shader = _coat_shader_cached
	sm.set_shader_parameter("base_coat_color", col)
	sm.set_shader_parameter("is_eye_surface", is_eye)
	sm.set_shader_parameter("rim_tint_color", Color(0.91, 0.66, 0.34))
	sm.set_shader_parameter("rim_strength", 0.22)
	sm.set_shader_parameter("active_cone_illumination", 0.0)
	if is_eye:
		_eye_shader_mat = sm
	elif _fur_shader_mat == null:
		_fur_shader_mat = sm
	else:
		_skin_shader_mat = sm
	return sm


func _make_mat(col: Color, rough: float, emissive: bool = false) -> StandardMaterial3D:
	var key := "%s_%.2f_%s" % [col.to_html(false), rough, "E" if emissive else "N"]
	if _shared_mat_cache.has(key):
		return _shared_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if not emissive:
		# Subtle natural sunlit fur Fresnel rim separation (Q16-A: reacts to daylight/lights; zero night neon!)
		m.rim_enabled = true
		m.rim = 0.34
		m.rim_tint = 0.55
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.8
	_shared_mat_cache[key] = m
	return m


func _add_sphere(parent: Node3D, radii: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 10
	sp.rings = 5
	sp.material = mat
	mi.mesh = sp
	mi.scale = radii * 2.0
	mi.position = pos
	if radii.x < 0.16:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_capsule(parent: Node3D, radius: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = maxf(0.015, radius)
	cap.height = maxf(cap.radius * 2.05, height)
	cap.radial_segments = 10
	cap.rings = 4
	cap.material = mat
	mi.mesh = cap
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, top_r: float, bot_r: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = height
	cyl.radial_segments = 10
	cyl.material = mat
	mi.mesh = cyl
	mi.position = pos
	parent.add_child(mi)
	return mi
