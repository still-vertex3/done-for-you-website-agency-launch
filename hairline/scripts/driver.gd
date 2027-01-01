class_name Driver
extends Node3D
## A screwdriver. Touch it to pick it up, touch the screw to seat the blade,
## then twist: circle one finger around the screw, or turn two fingers.
## Counter-clockwise loosens. Touching anything else puts it back.
## Sits after Chalk and before Lamp in the tree.

@export var item: MusicBox

const GRAB_RADIUS := 75.0       ## Pixels, to pick it up.
const SEAT_RADIUS := 150.0      ## Pixels around the screw. Roomy, for two fingers.
const DEAD_RADIUS := 18.0       ## One finger this close to the screw has no angle.
const LID_BITE := 0.8           ## Radians of tightening before an open lid closes.

var in_hand := false

var _fingers := {}              ## Touch index -> screen position, while seated.
var _last_angle := NAN
var _bite := 0.0
var _spent := false             ## The lid moved: lift off before twisting again.
var _home: Transform3D


func _ready() -> void:
	add_to_group(&"hand_tools")
	var steel := Color(0.75, 0.77, 0.8)
	# The blade is as wide and as bright as the screw's slot.
	var blade := BoxMesh.new()
	blade.size = Vector3(0.15, 0.1, 0.025)
	_part(blade, 0.05, Color(1.0, 0.95, 0.8))
	_part(_rod(0.03, 0.34), 0.27, steel)
	_part(_rod(0.085, 0.42), 0.65, Color(0.25, 0.15, 0.08))
	# Worn pale where a hand has twisted it.
	_part(_rod(0.09, 0.14), 0.56, Color(1.0, 0.82, 0.45))
	# A notch on the cap, so the twist reads from above.
	var notch := BoxMesh.new()
	notch.size = Vector3(0.14, 0.012, 0.03)
	_part(notch, 0.865, Color(1.0, 0.82, 0.45))
	_home = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2), position)
	transform = _home


func _process(_delta: float) -> void:
	if not _fingers.is_empty() and not _spent:
		global_transform = item.screw_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _press(event):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and _fingers.has(event.index):
		_fingers.erase(event.index)
		_last_angle = _angle()
		if _fingers.is_empty():
			_spent = false
			_settle()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_fingers[event.index] = event.position
		_twist()
		get_viewport().set_input_as_handled()


func put_down() -> void:
	in_hand = false
	_fingers.clear()
	_spent = false
	_settle()


## Returns false when the touch belongs to something else.
func _press(event: InputEventScreenTouch) -> bool:
	if not in_hand:
		var middle := to_global(Vector3(0, 0.45, 0))
		if _on_screen(middle).distance_to(event.position) > GRAB_RADIUS:
			return false
		get_tree().call_group(&"hand_tools", &"put_down")
		in_hand = true
		_settle()
		return true
	if _fingers.is_empty():
		if not _screw_in_reach(event.position):
			put_down()
			return false
		_bite = 0.0
	if _fingers.size() < 2:
		_fingers[event.index] = event.position
		_last_angle = _angle()
	return true


func _twist() -> void:
	var angle := _angle()
	if _spent or is_nan(angle) or is_nan(_last_angle):
		_last_angle = angle
		return
	# Screen angles grow clockwise, and clockwise tightens.
	var loosen := -angle_difference(_last_angle, angle)
	_last_angle = angle
	var was_open := item.is_open
	if was_open:
		# A deliberate twist is needed, so a trembling finger can't drop the lid.
		_bite = minf(_bite + loosen, 0.0)
		if _bite < -LID_BITE:
			item.turn_screw(_bite)
	else:
		item.turn_screw(loosen)
	if item.is_open != was_open:
		_spent = true
		_settle()


## Two fingers: the line between them. One finger: its bearing from the screw.
func _angle() -> float:
	var at := _fingers.values()
	if at.size() == 2:
		return (at[1] - at[0]).angle()
	if at.size() == 1:
		var arm: Vector2 = at[0] - _on_screen(item.screw_transform().origin)
		if arm.length() > DEAD_RADIUS:
			return arm.angle()
	return NAN


func _screw_in_reach(screen: Vector2) -> bool:
	var screw := item.screw_transform()
	var to_camera := screw.origin.direction_to(get_viewport().get_camera_3d().global_position)
	return screw.basis.y.normalized().dot(to_camera) > 0.1 \
			and _on_screen(screw.origin).distance_to(screen) < SEAT_RADIUS


func _on_screen(point: Vector3) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(point)


## Lying on the table, or lifted upright while in hand.
func _settle() -> void:
	transform = _home
	if in_hand:
		transform = Transform3D(Basis(Vector3.BACK, 0.25), _home.origin + Vector3(0, 0.3, 0))


func _rod(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return mesh


func _part(mesh: Mesh, height: float, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.15
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
