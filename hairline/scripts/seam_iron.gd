class_name SeamIron
extends Node3D
## A hot iron. Touch it to pick it up, then drag steadily along a seam.
## Holding still scorches the seam; rushing smears the heat into the metal
## around it. It only takes to a seam the lamp is showing, so the hairline is
## never mended by accident. Sits after Pick, before Lamp.

@export var item: MusicBox

const GRAB_RADIUS := 75.0       ## Pixels, to pick it up.
const REACH := 90.0             ## Pixels around a seam that count as on it.
const GEARING := 0.35           ## Same finger-to-tip ratio as the pick.
const SMOOTHING := 0.08         ## Seconds. One jittery frame is not a rush.
## How far the tip may wander from each seam. The two never overlap.
const ROAM := {&"crack": Vector3(0.28, 0.0, 0.12), &"cut": Vector3(0.16, 0.0, 0.1)}

var in_hand := false

var _touch := -1
var _finger := Vector2.ZERO
var _seam := &""
var _tip := Vector3.ZERO        ## In the item's space.
var _travel := 0.0
var _speed := 0.0
var _home: Transform3D
var _smoke: CPUParticles3D


func _ready() -> void:
	add_to_group(&"hand_tools")
	# Tip at the origin, handle up +Y. Singed near the heat, worn pale above it.
	_part(_rod(0.012, 0.035, 0.12), 0.06, Color(1.0, 0.42, 0.12), 1.6)
	_part(_rod(0.035, 0.035, 0.26), 0.25, Color(0.5, 0.48, 0.47), 0.15)
	_part(_rod(0.075, 0.06, 0.1), 0.43, Color(0.06, 0.045, 0.04), 0.15)
	_part(_rod(0.065, 0.065, 0.14), 0.55, Color(1.0, 0.82, 0.45), 0.15)
	_part(_rod(0.06, 0.07, 0.24), 0.74, Color(0.25, 0.15, 0.08), 0.15)
	_build_smoke()
	_home = Transform3D(Basis(Vector3.UP, -0.15) * Basis(Vector3.BACK, PI / 2), position)
	transform = _home


func _physics_process(delta: float) -> void:
	if _touch == -1:
		return
	_speed = lerpf(_speed, _travel / delta, 1.0 - exp(-delta / SMOOTHING))
	_travel = 0.0
	item.iron(item.to_global(_tip), _speed, delta)
	var danger := item.heat_danger(_seam)
	_smoke.emitting = item.temperature[_seam] > 120.0 or danger > 0.0
	_smoke.color = Color(0.5, 0.5, 0.52).lerp(Color(1.0, 0.45, 0.15), danger)
	_pose(danger)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _press(event):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == _touch:
		_lift()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch:
		_drag_tip((event.position - _finger) * GEARING)
		_finger = event.position
		get_viewport().set_input_as_handled()


func put_down() -> void:
	in_hand = false
	_lift()


## The seam the finger is on, or &"" when it is not ironing.
func seam_touched() -> StringName:
	return _seam if _touch != -1 else &""


## Returns false when the touch belongs to something else.
func _press(event: InputEventScreenTouch) -> bool:
	if _touch != -1:
		return true
	if not in_hand:
		var middle := _on_screen(to_global(Vector3(0, 0.45, 0)))
		if middle.distance_to(event.position) > GRAB_RADIUS:
			return false
		get_tree().call_group(&"hand_tools", &"put_down")
		in_hand = true
		_settle()
		return true
	_seam = _seam_at(event.position)
	if _seam == &"":
		put_down()
		return false
	_touch = event.index
	_finger = event.position
	_speed = 0.0
	_travel = 0.0
	_tip = item.seam_position(_seam)
	_pose(0.0)
	return true


## The nearest seam under the finger, if the lamp shows it and no wall hides it.
func _seam_at(screen: Vector2) -> StringName:
	if not item.is_open:
		return &""
	var nearest := &""
	var best := REACH
	for seam: StringName in ROAM:
		var away := _on_screen(item.to_global(item.seam_position(seam))).distance_to(screen)
		if away < best:
			best = away
			nearest = seam
	if nearest == &"" or not item.is_seam_lit(nearest):
		return &""
	var at := item.to_global(item.seam_position(nearest))
	var eye := get_viewport().get_camera_3d().global_position
	var hit := item.surface_at(eye, eye.direction_to(at))
	if not hit.is_empty() and eye.distance_to(hit.parent.to_global(hit.point)) \
			< eye.distance_to(at) - 0.1:
		return &""
	return nearest


func _drag_tip(pixels: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var center := item.seam_position(_seam)
	var screen := _on_screen(item.to_global(_tip)) + pixels
	var hit: Variant = Plane(Vector3.UP, center.y).intersects_ray(
			item.to_local(camera.project_ray_origin(screen)),
			item.global_basis.inverse() * camera.project_ray_normal(screen))
	if hit == null:
		return
	var next: Vector3 = hit.clamp(center - ROAM[_seam], center + ROAM[_seam])
	_travel += next.distance_to(_tip)
	_tip = next


func _pose(danger: float) -> void:
	# Lean toward the middle of the box, clear of the walls and the seam.
	var lean := Vector3(0.8 if _seam == &"crack" else -0.8, 1.0, 0.12)
	lean += Vector3(randf_range(-0.08, 0.08), 0.0, randf_range(-0.08, 0.08)) * danger
	global_transform = Transform3D(
			item.global_basis * Basis(Quaternion(Vector3.UP, lean.normalized())),
			item.to_global(_tip))


func _lift() -> void:
	_touch = -1
	_smoke.emitting = false
	_settle()


## Lying on the table, or lifted upright while in hand.
func _settle() -> void:
	transform = _home
	if in_hand:
		transform = Transform3D(Basis(Vector3.BACK, -0.1), _home.origin + Vector3(-0.05, 0.3, 0))


func _on_screen(point: Vector3) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(point)


func _build_smoke() -> void:
	var puff := BoxMesh.new()
	puff.size = Vector3(0.02, 0.02, 0.02)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = material
	_smoke = CPUParticles3D.new()
	_smoke.mesh = puff
	_smoke.emitting = false
	_smoke.local_coords = false
	_smoke.amount = 12
	_smoke.lifetime = 0.6
	_smoke.direction = Vector3(0, 1, 0)
	_smoke.spread = 25.0
	_smoke.initial_velocity_min = 0.2
	_smoke.initial_velocity_max = 0.5
	_smoke.gravity = Vector3(0, 0.4, 0)
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)


func _rod(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	return mesh


func _part(mesh: Mesh, height: float, color: Color, glow: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
