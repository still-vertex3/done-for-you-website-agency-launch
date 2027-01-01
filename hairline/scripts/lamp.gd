class_name Lamp
extends Node3D
## A hand lamp. Drag it anywhere in front of the item; it always faces the item.
## Held high it flattens the surface, held low it makes damage stand out.
## Must sit below MusicBox and Chalk in the tree, so it is offered touches first.

@export var item: MusicBox

const GRAB_RADIUS := 85.0       ## Pixels.
const DEPTH := 1.1              ## Distance in front of the item's centre.
const LOWEST := Vector2(-1.2, -0.3)
const HIGHEST := Vector2(1.2, 2.35)

var _touch := -1
var _grab_offset := Vector2.ZERO
var _rest := Vector3(-0.8, 2.3, DEPTH)
var _sway := 0.16               ## Starts swinging, to invite a hand.
var _sway_time := 0.0
var _touched := false


func _ready() -> void:
	_part(_cone(0.07, 0.24, 0.24), Vector3(0, 0, 0.02), Color(0.16, 0.2, 0.2))
	# Grip: dark, except where a thumb has polished it pale.
	_part(_cone(0.045, 0.045, 0.34), Vector3(0, 0, 0.3), Color(0.25, 0.15, 0.08))
	_part(_cone(0.052, 0.052, 0.13), Vector3(0, 0, 0.27), Color(1.0, 0.82, 0.45))


func _physics_process(delta: float) -> void:
	_sway_time += delta
	if _touched:
		_sway = move_toward(_sway, 0.0, delta * 0.05)
	var swing := sin(_sway_time * 2.4) * _sway if _touch == -1 else 0.0
	global_position = _rest + Vector3(swing, 0.0, 0.0)
	look_at(item.global_position)
	item.rake(global_position)


func _unhandled_input(event: InputEvent) -> void:
	var camera := get_viewport().get_camera_3d()
	if event is InputEventScreenTouch:
		var on_screen := camera.unproject_position(global_position)
		var away := on_screen.distance_to(event.position)
		# The lamp often hangs beside the crank: the nearer one is meant.
		if event.pressed and _touch == -1 and away < GRAB_RADIUS \
				and away < item.crank_distance(event.position):
			_touch = event.index
			_touched = true
			_rest = global_position
			_grab_offset = on_screen - event.position
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _touch:
			_touch = -1
			_sway = 0.05
			_sway_time = 0.0
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch:
		var at: Vector2 = event.position + _grab_offset
		var hit: Variant = Plane(Vector3.BACK, DEPTH).intersects_ray(
				camera.project_ray_origin(at), camera.project_ray_normal(at))
		if hit != null:
			_rest = Vector3(clampf(hit.x, LOWEST.x, HIGHEST.x),
					clampf(hit.y, LOWEST.y, HIGHEST.y), DEPTH)
		get_viewport().set_input_as_handled()


func _cone(front: float, back: float, length: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = front
	mesh.bottom_radius = back
	mesh.height = length
	return mesh


func _part(mesh: Mesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	# The lamp cannot light its own back, so give it a faint glow.
	material.emission_enabled = true
	material.emission = color * 0.45
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation.x = PI / 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
