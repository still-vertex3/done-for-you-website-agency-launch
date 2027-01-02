class_name FrostCloth
extends Node3D
## A cloth that never thaws. Touch it to pick it up, then press it on the item
## and hold: everything chills white. Let go, and the frost melts first above
## anything warm inside. Holding on only soaks the rust.
## Touching anything but the item puts it back. Sits after Hand, before Lamp.

@export var item: MusicBox

const GRAB_RADIUS := 75.0       ## Pixels, to pick it up.

var in_hand := false

var _touch := -1
var _home: Transform3D


func _ready() -> void:
	add_to_group(&"hand_tools")
	# One square folded into another, the upper one paler with frost.
	_rumple(0.62, 0.0, Color(0.45, 0.68, 0.86))
	_rumple(0.44, 0.05, Color(0.66, 0.85, 0.97))
	_home = Transform3D(Basis(Vector3.UP, 0.3), position)
	transform = _home


func _physics_process(delta: float) -> void:
	if _touch != -1:
		item.frost(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _press(event):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == _touch:
		_lift()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch:
		_lay(event.position)
		get_viewport().set_input_as_handled()


func put_down() -> void:
	in_hand = false
	_lift()


## Returns false when the touch belongs to something else.
func _press(event: InputEventScreenTouch) -> bool:
	if _touch != -1:
		return true
	if not in_hand:
		var camera := get_viewport().get_camera_3d()
		if camera.unproject_position(global_position).distance_to(event.position) > GRAB_RADIUS:
			return false
		get_tree().call_group(&"hand_tools", &"put_down")
		in_hand = true
		_settle()
		return true
	if not _lay(event.position):
		put_down()
		return false
	_touch = event.index
	return true


## Spreads the cloth on whatever is under the finger. False if nothing is.
func _lay(screen: Vector2) -> bool:
	var camera := get_viewport().get_camera_3d()
	var hit := item.surface_at(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit.is_empty():
		return false
	var parent: Node3D = hit.parent
	var up: Vector3 = (parent.global_basis * hit.normal).normalized()
	global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)),
			parent.to_global(hit.point) + up * 0.03)
	return true


func _lift() -> void:
	_touch = -1
	_settle()


## Lying on the table, or lifted while in hand.
func _settle() -> void:
	transform = _home
	if in_hand:
		transform = Transform3D(Basis(Vector3.RIGHT, 0.5), _home.origin + Vector3(0.05, 0.3, 0))


## A square of cloth, creased by hand.
func _rumple(width: float, height: float, color: Color) -> void:
	var square := PlaneMesh.new()
	square.size = Vector2(width, width * 0.8)
	square.subdivide_width = 14
	square.subdivide_depth = 12
	var arrays := square.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var at := points[i]
		points[i] = Vector3(at.x + 0.02 * sin(at.z * 15.0),
				0.022 * sin(at.x * 21.0 + at.z * 9.0) + 0.016 * sin(at.z * 27.0 - at.x * 8.0),
				at.z + 0.02 * sin(at.x * 13.0))
	arrays[Mesh.ARRAY_VERTEX] = points
	var creased := SurfaceTool.new()
	creased.create_from_arrays(arrays)
	creased.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Pale even in the dark, so it can be found.
	material.emission_enabled = true
	material.emission = color * 0.3
	var node := MeshInstance3D.new()
	node.mesh = creased.commit()
	node.material_override = material
	node.position.y = height
	node.rotation.y = height * 6.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
