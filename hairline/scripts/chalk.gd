class_name Chalk
extends Node3D
## A stub of chalk. Touch it to pick it up, then draw on the item.
## A closed ring stays; any other stroke dusts off. Tapping inside a ring
## wipes it. Touching anything but the item puts the chalk back.
## Nothing judges the marks: the player finds out by opening the item.

signal ringed(center: Vector3)  ## Local to the item.

@export var item: MusicBox

const GRAB_RADIUS := 75.0       ## Pixels.
const STEP := 0.025             ## Shortest stroke piece, in box units.

var rings: Array[Node3D] = []
var in_hand := false

var _touch := -1
var _drawing := false
var _stroke: Node3D
var _points: Array[Vector3] = []
var _face := {}
var _normal := Vector3.UP
var _home: Vector3
var _stub: MeshInstance3D


func _ready() -> void:
	add_to_group(&"hand_tools")
	_home = position
	_stub = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.05
	mesh.bottom_radius = 0.06
	mesh.height = 0.34
	_stub.mesh = mesh
	_stub.material_override = _white()
	add_child(_stub)
	_settle()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and _touch == -1:
		var camera := get_viewport().get_camera_3d()
		if not in_hand:
			if camera.unproject_position(global_position).distance_to(event.position) > GRAB_RADIUS:
				return
			in_hand = true
		elif _surface(event.position).is_empty():
			in_hand = false
		else:
			_drawing = true
			_draw_to(event.position)
		_touch = event.index
		if not _drawing:
			_settle()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch:
		if _drawing:
			_draw_to(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and not event.pressed and event.index == _touch:
		_touch = -1
		if _drawing:
			_drawing = false
			_finish_stroke()
			_settle()
		get_viewport().set_input_as_handled()


func put_down() -> void:
	if _drawing:
		_drawing = false
		_finish_stroke()
	_touch = -1
	in_hand = false
	_settle()


func _surface(screen: Vector2) -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	return item.surface_at(camera.project_ray_origin(screen), camera.project_ray_normal(screen))


func _draw_to(screen: Vector2) -> void:
	if _stroke == null:
		_face = _surface(screen)
		_normal = _face.normal
		_stroke = Node3D.new()
		_face.parent.add_child(_stroke)
	var point: Variant = _on_face(screen)
	if point == null:
		return
	if not _points.is_empty():
		if point.distance_to(_points.back()) < STEP:
			return
		_add_piece(_points.back(), point)
	_points.append(point)
	_stub.global_position = _stroke.to_global(point + _normal * 0.16)
	_stub.rotation = Vector3(0.0, 0.0, -0.5)


## A stroke stays on the face it began on, sliding along the edge if it runs off.
func _on_face(screen: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	var parent: Node3D = _face.parent
	var shape: AABB = _face.shape
	var hit: Variant = Plane(_normal, _face.point).intersects_ray(
			parent.to_local(camera.project_ray_origin(screen)),
			parent.global_basis.inverse() * camera.project_ray_normal(screen))
	if hit == null:
		return null
	return hit.clamp(shape.position, shape.end) + _normal * 0.01


func _finish_stroke() -> void:
	var stroke := _stroke
	var points := _points.duplicate()
	_stroke = null
	_points.clear()
	var center := Vector3.ZERO
	var length := 0.0
	for i in points.size():
		center += points[i] / points.size()
		if i > 0:
			length += points[i].distance_to(points[i - 1])
	var gap: float = points[0].distance_to(points.back())
	if length > 0.3 and gap < length * 0.25:
		_add_piece(points.back(), points[0], stroke)
		stroke.set_meta(&"center", center)
		stroke.set_meta(&"radius", length / TAU)
		rings.append(stroke)
		Input.vibrate_handheld(10)
		ringed.emit(item.to_local(stroke.to_global(center)))
		return
	if length < 0.05:
		_wipe_ring(stroke.get_parent(), points[0])
	_dust_off(stroke)


func _wipe_ring(surface: Node, point: Vector3) -> void:
	for ring in rings:
		if ring.get_parent() == surface \
				and point.distance_to(ring.get_meta(&"center")) < ring.get_meta(&"radius"):
			rings.erase(ring)
			_dust_off(ring)
			return


func _dust_off(stroke: Node3D) -> void:
	var tween := create_tween()
	tween.tween_interval(0.25)
	for piece: MeshInstance3D in stroke.get_children():
		tween.parallel().tween_property(piece, "scale", Vector3.ONE * 0.01, 0.4)
	tween.tween_callback(stroke.queue_free)


func _add_piece(from: Vector3, to: Vector3, stroke := _stroke) -> void:
	if from.is_equal_approx(to):
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.028, 0.006, from.distance_to(to) + 0.014)
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = _white()
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stroke.add_child(piece)
	piece.transform = Transform3D(Basis.looking_at(to - from, _normal), (from + to) / 2.0)


## Lying on the table, or lifted and upright while in hand.
func _settle() -> void:
	position = _home + (Vector3(0, 0.3, 0) if in_hand else Vector3.ZERO)
	_stub.position = Vector3.ZERO
	_stub.rotation = Vector3(0, 0, -0.5) if in_hand else Vector3(0, 0.5, PI / 2)


func _white() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.93, 0.92, 0.86)
	material.emission_enabled = true
	material.emission = Color(0.22, 0.22, 0.2)
	return material
