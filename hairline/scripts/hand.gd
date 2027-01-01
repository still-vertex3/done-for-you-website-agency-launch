class_name Hand
extends Node
## The bare hand: lifts the loose gear and drops it on its post.
## Over a clean post the gear settles and waits to be let go. Over a corroded
## one it rocks on the rust, and falls away when released.
## Sits after the tools and before Lamp in the tree.

@export var item: MusicBox

const GRAB_RADIUS := 50.0               ## Pixels around the gear.
const NEAR_MISS := 100.0                ## Around a loose gear, if nothing else is nearer.
const ABOVE_FINGER := Vector2(0, -55)   ## Keeps the gear in sight while carried.
const CARRY_HEIGHT := 0.14              ## Clears the drum, in the item's space.
const POST_PULL := 0.24                 ## Within this of the post, it finds it.

var _touch := -1
var _finger := Vector2.ZERO
var _lift := 0.0                        ## 0 as grabbed, 1 fully above the finger.


func _physics_process(delta: float) -> void:
	if _touch == -1:
		return
	_lift = move_toward(_lift, 1.0, delta * 6.0)
	_carry()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _touch != -1:
			get_viewport().set_input_as_handled()
		elif _gear_in_reach(event.position) and item.hold_gear():
			get_tree().call_group(&"hand_tools", &"put_down")
			_touch = event.index
			_finger = event.position
			_lift = 0.0
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == _touch:
		_lift = 1.0
		_carry()
		_touch = -1
		item.gear.rotation.z = item.gear_tilt()
		item.release_gear()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch:
		_finger = event.position
		get_viewport().set_input_as_handled()


func _gear_in_reach(screen: Vector2) -> bool:
	if not item.is_open:
		return false
	for tool in get_tree().get_nodes_in_group(&"hand_tools"):
		# Chalk may ring the gear, and a seated gear is left to the tools.
		if tool.in_hand and (tool is Chalk or item.gear_seated):
			return false
	var camera := get_viewport().get_camera_3d()
	var at := item.gear.global_position
	var away := camera.unproject_position(at).distance_to(screen)
	if away > GRAB_RADIUS and not _near_miss(screen, away):
		return false
	# Any part of it that shows will do: the drum often hides its middle.
	for part: Vector3 in [Vector3.ZERO, Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0), Vector3(0, 0, -0.12)]:
		if _in_view(at + item.global_basis * part):
			return true
	return false


## A finger just off a loose gear meant the gear, not the box. The crank keeps
## its own touches, as does a tool in hand at the post or a seam.
func _near_miss(screen: Vector2, away: float) -> bool:
	if item.gear_seated or away > NEAR_MISS or away > item.crank_distance(screen):
		return false
	var busy := false
	for tool in get_tree().get_nodes_in_group(&"hand_tools"):
		if tool.in_hand and tool is Driver:
			return false
		busy = busy or tool.in_hand
	if not busy:
		return true
	var camera := get_viewport().get_camera_3d()
	for spot: Vector3 in [MusicBox.SPINDLE, MusicBox.CRACK, MusicBox.CUT]:
		if camera.unproject_position(item.to_global(spot)).distance_to(screen) < away:
			return false
	return true


func _in_view(at: Vector3) -> bool:
	var eye := get_viewport().get_camera_3d().global_position
	var hit := item.surface_at(eye, eye.direction_to(at))
	return hit.is_empty() or eye.distance_to(hit.parent.to_global(hit.point)) \
			> eye.distance_to(at) - 0.15


func _carry() -> void:
	var camera := get_viewport().get_camera_3d()
	var screen := _finger + ABOVE_FINGER * _lift
	var hit: Variant = Plane(Vector3.UP, CARRY_HEIGHT).intersects_ray(
			item.to_local(camera.project_ray_origin(screen)),
			item.global_basis.inverse() * camera.project_ray_normal(screen))
	if hit == null:
		return
	var post := MusicBox.SPINDLE
	var at: Vector3 = hit.clamp(Vector3(-0.72, CARRY_HEIGHT, -0.45), Vector3(0.72, CARRY_HEIGHT, 0.42))
	var tilt := item.gear_tilt()
	if Vector2(at.x - post.x, at.z - post.z).length() < POST_PULL:
		at = Vector3(post.x, post.y + 0.13, post.z)
		if item.corrosion > MusicBox.CLEAN_ENOUGH:
			tilt += 0.3 * sin(Time.get_ticks_msec() * 0.03)
	item.gear.position = item.gear.position.lerp(at, 0.5 if _touch != -1 and _lift < 1.0 else 1.0)
	item.gear.rotation.z = tilt
