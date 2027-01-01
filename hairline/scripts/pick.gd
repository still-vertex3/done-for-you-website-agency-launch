class_name Pick
extends Node3D
## A scraping pick. Touch it to pick it up, then drag slowly on the corrosion.
## Rushing gouges the brass for good; first the pick chatters and throws sparks.
## Touching anything else puts it back. Sits after Driver, before Lamp.

@export var item: MusicBox

const GRAB_RADIUS := 75.0       ## Pixels, to pick it up.
const REACH := 110.0            ## Pixels around the spindle that count as on it.
const GEARING := 0.35           ## The tip moves finer than the finger, which
                                ## keeps the work steady and out from under it.
const ROAM := 0.3               ## How far the tip may wander from the spindle.
const BED := -0.34              ## Height of the bed, in the item's space.
const SMOOTHING := 0.08         ## Seconds. One jittery frame is not a rush.
const STRAIN := 0.7             ## Share of the safe speed where warnings begin.

var in_hand := false

var _touch := -1
var _finger := Vector2.ZERO
var _tip := Vector3.ZERO        ## On the bed, in the item's space.
var _travel := 0.0
var _speed := 0.0
var _pace := 0.0                ## Finger speed before smoothing.
var _last_travel := 0.0
var _last_took := 0.0
var _frame := -1
var _clock := 0                 ## Microseconds, at the last frame's first tick.
var _home: Transform3D
var _flakes: CPUParticles3D


func _ready() -> void:
	add_to_group(&"hand_tools")
	# Tip at the origin, handle up +Y, worn pale low down where fingers pinch it.
	_part(_rod(0.006, 0.022, 0.4), 0.2, Color(0.75, 0.77, 0.8))
	_part(_rod(0.045, 0.06, 0.42), 0.6, Color(0.25, 0.15, 0.08))
	_part(_rod(0.05, 0.053, 0.12), 0.46, Color(1.0, 0.82, 0.45))
	_build_flakes()
	_home = Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, PI / 2), position)
	transform = _home


func _physics_process(delta: float) -> void:
	_keep_pace(delta)
	if _touch == -1:
		return
	_speed = lerpf(_speed, _pace, 1.0 - exp(-delta / SMOOTHING))
	var before := item.corrosion
	item.pick(item.to_global(_tip), _speed, delta)
	var strained := _speed > MusicBox.PICK_SAFE_SPEED * STRAIN
	_flakes.emitting = strained or item.corrosion < before
	_flakes.color = Color(1.0, 0.7, 0.3) if strained else Color(0.25, 0.62, 0.62)
	_pose(strained)


## A stalled frame delivers all its finger travel at once, or one frame late.
## That is not a rush: measure it over the real time of the last two frames, and
## hold it through the catch-up ticks. Runs between touches, so a press that
## lands during a stall is timed fairly too.
func _keep_pace(delta: float) -> void:
	if _frame == Engine.get_process_frames():
		return
	_frame = Engine.get_process_frames()
	var now := Time.get_ticks_usec()
	var took := maxf((now - _clock) / 1000000.0, delta)
	_clock = now
	_pace = (_travel + _last_travel) / (took + _last_took)
	_last_travel = _travel
	_last_took = took
	_travel = 0.0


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


## Returns false when the touch belongs to something else.
func _press(event: InputEventScreenTouch) -> bool:
	if _touch != -1:
		return true
	if not in_hand:
		var middle := _on_screen(to_global(Vector3(0, 0.4, 0)))
		if middle.distance_to(event.position) > GRAB_RADIUS:
			return false
		get_tree().call_group(&"hand_tools", &"put_down")
		in_hand = true
		_settle()
		return true
	if not _spindle_in_reach(event.position):
		put_down()
		return false
	_touch = event.index
	_finger = event.position
	_speed = 0.0
	_travel = 0.0
	_last_travel = 0.0
	# The point finds the rust itself, so a fingertip need not be exact.
	_tip = Vector3(MusicBox.SPINDLE.x, BED, MusicBox.SPINDLE.z)
	_pose(false)
	return true


## Open, in view, and under the finger. A wall in the way means "tip the box".
func _spindle_in_reach(screen: Vector2) -> bool:
	if not item.is_open or item.gear_seated:
		return false
	var spindle := item.to_global(MusicBox.SPINDLE)
	if _on_screen(spindle).distance_to(screen) > REACH:
		return false
	var eye := get_viewport().get_camera_3d().global_position
	var hit := item.surface_at(eye, eye.direction_to(spindle))
	return hit.is_empty() or eye.distance_to(hit.parent.to_global(hit.point)) \
			> eye.distance_to(spindle) - 0.1


func _drag_tip(pixels: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var screen := _on_screen(item.to_global(_tip)) + pixels
	var hit: Variant = Plane(Vector3.UP, BED).intersects_ray(
			item.to_local(camera.project_ray_origin(screen)),
			item.global_basis.inverse() * camera.project_ray_normal(screen))
	if hit == null:
		return
	var center := Vector3(MusicBox.SPINDLE.x, BED, MusicBox.SPINDLE.z)
	var next: Vector3 = center + (hit - center).limit_length(ROAM)
	next = next.clamp(Vector3(-0.9, BED, -0.6), Vector3(0.9, BED, 0.6))
	_travel += next.distance_to(_tip)
	_tip = next


func _pose(strained: bool) -> void:
	# Ride up over the spindle, and lean aside so the handle hides nothing.
	var off := Vector2(_tip.x - MusicBox.SPINDLE.x, _tip.z - MusicBox.SPINDLE.z).length()
	var at := _tip + Vector3(0, 0.13 * (1.0 - smoothstep(0.08, 0.14, off)), 0)
	var lean := Vector3(0.9, 1.0, 0.1)
	if strained:
		lean += Vector3(randf_range(-0.08, 0.08), 0.0, randf_range(-0.08, 0.08))
	global_transform = Transform3D(
			item.global_basis * Basis(Quaternion(Vector3.UP, lean.normalized())),
			item.to_global(at))


func _lift() -> void:
	_touch = -1
	_flakes.emitting = false
	_settle()


## Lying on the table, or lifted upright while in hand.
func _settle() -> void:
	transform = _home
	if in_hand:
		transform = Transform3D(Basis(Vector3.BACK, 0.25), _home.origin + Vector3(-0.3, 0.3, 0))


func _on_screen(point: Vector3) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(point)


func _build_flakes() -> void:
	var speck := BoxMesh.new()
	speck.size = Vector3(0.022, 0.006, 0.016)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck.material = material
	_flakes = CPUParticles3D.new()
	_flakes.mesh = speck
	_flakes.emitting = false
	_flakes.local_coords = false
	_flakes.amount = 14
	_flakes.lifetime = 0.45
	_flakes.direction = Vector3(0, 1, 0)
	_flakes.spread = 60.0
	_flakes.initial_velocity_min = 0.3
	_flakes.initial_velocity_max = 0.9
	_flakes.gravity = Vector3(0, -4, 0)
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)


func _rod(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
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
