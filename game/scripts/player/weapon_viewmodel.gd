class_name WeaponViewmodel
extends Node3D

## Modular First-Person Greybox Weapon / Tool Viewmodel + Muzzle Flash + 3D Bullet Tracers.
## Keeps a clean `VisualAnchor` child so user-made first-person `.glb` weapon meshes can
## drop in later with zero code rewrites.

const HIP_POS := Vector3(0.24, -0.22, -0.44)
const ADS_POS := Vector3(0.0, -0.155, -0.34)
const CRYO_POS := Vector3(0.0, -0.26, -0.48)

var current_item_id: String = ""
var visual_anchor: Node3D = null
var muzzle_point: Marker3D = null
var muzzle_light: OmniLight3D = null
var muzzle_flash_mesh: MeshInstance3D = null

var _recoil_offset: float = 0.0
var _recoil_pitch: float = 0.0
var _slash_timer: float = 0.0
var _bolt_cycle_timer: float = 0.0
var _flash_timer: float = 0.0
var _bob_phase: float = 0.0


func _ready() -> void:
	name = "WeaponViewmodel"
	position = HIP_POS
	visual_anchor = Node3D.new()
	visual_anchor.name = "VisualAnchor"
	add_child(visual_anchor)

	muzzle_point = Marker3D.new()
	muzzle_point.position = Vector3(0.0, 0.03, -0.58)
	add_child(muzzle_point)

	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.82, 0.42)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 14.0
	muzzle_light.position = Vector3(0.0, 0.04, -0.62)
	add_child(muzzle_light)

	muzzle_flash_mesh = MeshInstance3D.new()
	var flash_box := BoxMesh.new()
	flash_box.size = Vector3(0.11, 0.11, 0.18)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.9, 0.45)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.78, 0.25)
	fmat.emission_energy_multiplier = 4.0
	flash_box.material = fmat
	muzzle_flash_mesh.mesh = flash_box
	muzzle_flash_mesh.position = Vector3(0.0, 0.03, -0.62)
	muzzle_flash_mesh.visible = false
	add_child(muzzle_flash_mesh)

	set_equipped_item("bolt_rifle")


func set_equipped_item(item_id: String) -> void:
	if item_id == current_item_id:
		return
	current_item_id = item_id
	for c: Node in visual_anchor.get_children():
		c.queue_free()

	if item_id.is_empty():
		visible = false
		return
	visible = true

	var metal_dark := Color(0.16, 0.17, 0.19)
	var wood_brown := Color(0.36, 0.23, 0.13)
	var steel_light := Color(0.68, 0.72, 0.75)

	match item_id:
		"cryo_case":
			# Two-handed glowing Cryo-Case holding Alpha sample vials
			_add_part(Vector3(0.38, 0.20, 0.26), Color(0.18, 0.56, 0.74), Vector3(0.0, 0.0, 0.0))
			_add_part(Vector3(0.34, 0.04, 0.04), Color(0.25, 0.92, 0.96), Vector3(0.0, 0.11, 0.0), true)
			muzzle_point.position = Vector3(0.0, 0.0, -0.3)

		"machete":
			_add_part(Vector3(0.04, 0.06, 0.16), wood_brown, Vector3(0.0, -0.04, 0.04))
			_add_part(Vector3(0.018, 0.065, 0.44), steel_light, Vector3(0.0, 0.02, -0.24))
			muzzle_point.position = Vector3(0.0, 0.02, -0.45)

		"suppressed_pistol", "tranq_pistol", "flare_gun":
			var body_col := Color(0.86, 0.22, 0.12) if item_id == "flare_gun" else (Color(0.22, 0.54, 0.78) if item_id == "tranq_pistol" else metal_dark)
			_add_part(Vector3(0.045, 0.065, 0.24), body_col, Vector3(0.0, 0.02, -0.04))
			_add_part(Vector3(0.038, 0.11, 0.055), metal_dark, Vector3(0.0, -0.05, 0.04))
			if item_id == "suppressed_pistol":
				_add_part(Vector3(0.032, 0.032, 0.16), Color(0.11, 0.11, 0.12), Vector3(0.0, 0.03, -0.22))
			muzzle_point.position = Vector3(0.0, 0.03, -0.32)

		"pump_shotgun", "auto_shotgun":
			var stock_col := wood_brown if item_id == "pump_shotgun" else Color(0.14, 0.15, 0.17)
			_add_part(Vector3(0.062, 0.075, 0.32), metal_dark, Vector3(0.0, 0.0, -0.04))
			_add_part(Vector3(0.048, 0.072, 0.26), stock_col, Vector3(0.0, -0.025, 0.22))
			_add_barrel(0.018, 0.48, Color(0.22, 0.23, 0.25), Vector3(0.0, 0.026, -0.40))
			_add_barrel(0.015, 0.42, metal_dark, Vector3(0.0, -0.004, -0.37)) # Underbarrel mag tube!
			_add_part(Vector3(0.054, 0.046, 0.18), stock_col, Vector3(0.0, -0.018, -0.32))
			_add_part(Vector3(0.008, 0.018, 0.012), Color(0.9, 0.35, 0.15), Vector3(0.0, 0.052, -0.62), true) # Front bead sight
			muzzle_point.position = Vector3(0.0, 0.03, -0.64)

		"wp_launcher":
			_add_barrel(0.052, 0.56, Color(0.58, 0.56, 0.48), Vector3(0.0, 0.015, -0.16))
			_add_barrel(0.058, 0.12, Color(0.92, 0.42, 0.12), Vector3(0.0, 0.015, -0.42), true)
			_add_part(Vector3(0.045, 0.11, 0.06), metal_dark, Vector3(0.0, -0.08, 0.05))
			muzzle_point.position = Vector3(0.0, 0.02, -0.52)

		"thermal_rifle", "marksman_rifle", "carbine_smg", _:
			# Contoured Rifle / Carbine / Marksman / Thermal silhouette with cylindrical barrel + iron sights!
			var rec_col := Color(0.20, 0.24, 0.18) if item_id == "marksman_rifle" else (Color(0.16, 0.18, 0.22) if item_id == "thermal_rifle" else metal_dark)
			var stock_c := wood_brown if item_id == "bolt_rifle" else Color(0.18, 0.19, 0.21)
			_add_part(Vector3(0.052, 0.068, 0.34), rec_col, Vector3(0.0, 0.0, -0.05))
			_add_part(Vector3(0.044, 0.072, 0.26), stock_c, Vector3(0.0, -0.024, 0.22))
			_add_part(Vector3(0.036, 0.095, 0.05), metal_dark, Vector3(0.0, -0.068, 0.03)) # Pistol grip
			_add_part(Vector3(0.034, 0.10, 0.072), Color(0.12, 0.13, 0.14), Vector3(0.0, -0.065, -0.12)) # Magazine
			_add_barrel(0.014, 0.48, Color(0.14, 0.15, 0.17), Vector3(0.0, 0.022, -0.42))
			_add_part(Vector3(0.044, 0.042, 0.22), stock_c, Vector3(0.0, 0.006, -0.26)) # Handguard
			if item_id in ["marksman_rifle", "thermal_rifle"]:
				_add_barrel(0.022, 0.22, Color(0.10, 0.12, 0.14), Vector3(0.0, 0.072, -0.06))
				if item_id == "thermal_rifle":
					_add_barrel(0.019, 0.02, Color(0.95, 0.35, 0.12), Vector3(0.0, 0.072, -0.172), true)
			else:
				# Crisp Rear Notch + Glowing Tritium Front Sight Post!
				_add_part(Vector3(0.024, 0.016, 0.012), metal_dark, Vector3(0.0, 0.044, 0.08))
				_add_part(Vector3(0.006, 0.018, 0.010), Color(0.3, 0.95, 0.45), Vector3(0.0, 0.046, -0.63), true)
			muzzle_point.position = Vector3(0.0, 0.025, -0.66)


func _add_barrel(radius: float, length: float, col: Color, offset: Vector3, emissive: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = length
	cyl.radial_segments = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.42
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.8
	cyl.material = m
	mi.mesh = cyl
	mi.rotation_degrees.x = 90.0
	mi.position = offset
	visual_anchor.add_child(mi)


func _add_part(sz: Vector3, col: Color, offset: Vector3, emissive: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.55
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.8
	b.material = m
	mi.mesh = b
	mi.position = offset
	visual_anchor.add_child(mi)


func step_viewmodel(delta: float, is_ads: bool, is_reloading: bool, is_binoculars: bool, is_moving: bool, is_sprinting: bool, reload_progress: float = 0.0) -> void:
	if is_binoculars:
		visible = false
		return
	visible = not current_item_id.is_empty()

	_recoil_offset = lerpf(_recoil_offset, 0.0, clampf(delta * 16.0, 0.0, 1.0))
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	if _slash_timer > 0.0:
		_slash_timer = maxf(0.0, _slash_timer - delta)
	if _bolt_cycle_timer > 0.0:
		_bolt_cycle_timer = maxf(0.0, _bolt_cycle_timer - delta)

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			muzzle_light.light_energy = 0.0
			muzzle_flash_mesh.visible = false

	var bob_speed := 11.5 if is_sprinting else (6.8 if is_moving else 1.8)
	var bob_amp := 0.018 if is_sprinting else (0.008 if is_moving else 0.002)
	if is_ads:
		bob_amp *= 0.22
	_bob_phase += delta * bob_speed

	var base_pos := CRYO_POS if current_item_id == "cryo_case" else (ADS_POS if is_ads else HIP_POS)
	if is_sprinting and not is_ads and current_item_id != "cryo_case":
		# Far Cry 3/4 tactical across-chest sprint carry!
		base_pos += Vector3(-0.08, -0.04, 0.05)
	var target_pos := base_pos + Vector3(cos(_bob_phase * 0.5) * bob_amp, sin(_bob_phase) * bob_amp, _recoil_offset)
	if is_reloading:
		var mag_dip := sin(reload_progress * PI)
		target_pos += Vector3(-0.05, -0.15 * mag_dip - 0.04, 0.05)
	elif _bolt_cycle_timer > 0.0:
		var cycle_t := sin((_bolt_cycle_timer / 0.42) * PI)
		target_pos += Vector3(0.025 * cycle_t, -0.02 * cycle_t, 0.045 * cycle_t)

	# Snappy 0.16s Far Cry ADS interpolation (rate 22.0)!
	position = position.lerp(target_pos, clampf(delta * 22.0, 0.0, 1.0))

	var target_rot := Vector3(deg_to_rad(_recoil_pitch), 0.0, 0.0)
	if is_reloading:
		target_rot.x = deg_to_rad(-24.0 + sin(reload_progress * TAU) * 8.0)
		target_rot.z = deg_to_rad(22.0)
	elif _bolt_cycle_timer > 0.0:
		var ct := sin((_bolt_cycle_timer / 0.42) * PI)
		target_rot.z = deg_to_rad(-18.0 * ct)
		target_rot.x = deg_to_rad(8.0 * ct)
	elif _slash_timer > 0.0:
		var slash_t := sin((_slash_timer / 0.22) * PI)
		target_rot.y = deg_to_rad(68.0 * slash_t)
		target_rot.x = deg_to_rad(-24.0 * slash_t)
	elif is_sprinting and not is_ads and current_item_id != "cryo_case":
		target_rot = Vector3(deg_to_rad(10.0), deg_to_rad(28.0), deg_to_rad(-12.0))
	rotation = rotation.lerp(target_rot, clampf(delta * 22.0, 0.0, 1.0))


func trigger_fire_fx(recoil_kick: float, is_melee: bool = false, is_suppressed: bool = false, cycles_bolt: bool = false) -> void:
	if is_melee:
		_slash_timer = 0.22
		return
	_recoil_offset = clampf(recoil_kick * 0.018, 0.03, 0.11)
	_recoil_pitch = clampf(recoil_kick * 1.4, 2.5, 11.0)
	if cycles_bolt:
		_bolt_cycle_timer = 0.42
	_flash_timer = 0.045
	muzzle_light.light_energy = 1.6 if is_suppressed else 5.5
	muzzle_flash_mesh.visible = not is_suppressed
	muzzle_flash_mesh.rotation.z = randf() * TAU


## Spawns a short-lived GPUParticles3D / burst puff of blood mist (flesh) or bark/dirt sparks (terrain) (`C3`)!
func spawn_impact_burst(world_parent: Node, hit_pos: Vector3, is_flesh: bool) -> void:
	if world_parent == null or DisplayServer.get_name().to_lower().contains("headless"):
		return
	var burst := GPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.amount = 10
	burst.lifetime = 0.32
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 115.0
	pm.initial_velocity_min = 2.2
	pm.initial_velocity_max = 5.6
	pm.gravity = Vector3(0.0, -11.0, 0.0)
	burst.process_material = pm

	var bmesh := SphereMesh.new()
	bmesh.radius = 0.045 if is_flesh else 0.035
	bmesh.height = bmesh.radius * 2.0
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.68, 0.08, 0.08) if is_flesh else Color(0.55, 0.46, 0.30)
	bmesh.material = bmat
	burst.draw_pass_1 = bmesh
	world_parent.add_child(burst)
	burst.global_position = hit_pos
	burst.emitting = true
	var tw := burst.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(burst.queue_free)


## Spawns a crisp, short-lived 3D bullet tracer streak from barrel muzzle to impact point!
func spawn_bullet_tracer(world_parent: Node, target_pos: Vector3) -> void:
	if world_parent == null or DisplayServer.get_name().to_lower().contains("headless"):
		return
	var start_pos := muzzle_point.global_position
	var delta_v := target_pos - start_pos
	var dist := delta_v.length()
	if dist < 0.8:
		return

	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.022, 0.022, minf(dist, 95.0))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.58, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.35)
	mat.emission_energy_multiplier = 3.2
	box.material = mat
	beam.mesh = box
	world_parent.add_child(beam)
	beam.global_position = start_pos + delta_v.normalized() * (minf(dist, 95.0) * 0.5)
	beam.look_at(target_pos, Vector3.UP)

	var tw := beam.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.075)
	tw.tween_callback(beam.queue_free)
