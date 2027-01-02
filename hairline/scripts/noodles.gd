class_name Noodles
extends Node3D
## Day 1, the noodle counter. It leads on to the night lamp.
## The bowl is the clock: every mouthful moves the talk on. You hear whoever
## your stool faces. Whichever way you turn, you leave with all three beats:
## something overheard, a request, and a shift in the main plot.

signal finished(beats: Array[StringName])
signal left                     ## The lamp is in hand, and the line has been read.

const BEATS: Array[StringName] = [&"overheard", &"request", &"plot"]
const MEDICS := &"medics"
const COOK := &"cook"
const FACING := {MEDICS: 0.42, COOK: -0.42}   ## Where each sits, in radians.

## One entry per mouthful, both sides talking at once.
const TALK: Array[Dictionary] = [
	{MEDICS: "Bed nine again. Won't settle.", COOK: "New hands on the repair bench, I see."},
	{MEDICS: "She only sleeps with the lamp on.", COOK: "Oda had that bench. Never said goodbye."},
	{MEDICS: "And now the lamp's started flickering.", COOK: "Left her tea behind. It was still warm."},
]
## Then these, in order, loud enough to hear from any seat.
const LOUD: Array[Dictionary] = [
	{who = MEDICS, beat = &"overheard", words = "If that lamp goes dark again, she'll scream the whole ward down!"},
	{who = COOK, beat = &"request", words = "Hear that? They left the lamp with me. Mend it, and your noodles are free."},
	{who = COOK, beat = &"plot", words = "And mind yourself. They say Oda retired. She didn't. One morning she was gone."},
]
const NOTE := {
	&"turn": "Drag sideways to turn on your stool. You only hear whoever you face.",
	&"eat": "Tap the bowl to eat. With every mouthful, they say a little more.",
	&"listen": "",
	&"take": "Tap the lamp to take the job.",
	&"done": "The lamp is yours to mend. Back to your bench.",
}

const BENCH := "res://scenes/night_lamp.tscn"
const LINE_TIME := 4.2
const CHEW := 1.1               ## Seconds before the next mouthful.
const TURN_LIMIT := 0.55
const BOWL_RADIUS := 150.0      ## Pixels.
const LAMP_RADIUS := 110.0

var step := &"turn"
var mouthfuls := 0
var heard: Array[String] = []
var beats: Array[StringName] = []

var _touch := -1
var _drag := 0.0
var _chewing := 0.0
var _clock := 0.0
var _people := {}
var _stool: Node3D
var _bowl: Node3D
var _soup: MeshInstance3D
var _lamp: Node3D
var _glow: OmniLight3D
var _speech: Caption
var _note: Caption
var _tones: Tones


func _ready() -> void:
	for beat in BEATS:
		if not LOUD.any(func(line: Dictionary) -> bool: return line.beat == beat):
			push_error("Downtime scene has no '%s' beat" % beat)
	_build()
	_note.say(NOTE[step])


func _process(delta: float) -> void:
	_clock += delta
	_chewing -= delta
	# A night lamp that is failing: mostly steady, sometimes a dip.
	_glow.light_energy = 1.4 * (0.25 if fposmod(_clock * 1.3, 2.1) < 0.12 else 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and _touch == -1:
		_touch = event.index
		_drag = 0.0
	elif event is InputEventScreenDrag and event.index == _touch:
		_drag += event.relative.length()
		_stool.rotation.y = clampf(_stool.rotation.y + event.relative.x * 0.003, -TURN_LIMIT, TURN_LIMIT)
		if step == &"turn" and absf(_stool.rotation.y) > 0.2:
			_go(&"eat")
	elif event is InputEventScreenTouch and event.index == _touch:
		_touch = -1
		if _drag < 12.0:
			_tap(event.position)


func facing() -> StringName:
	return MEDICS if _stool.rotation.y > 0.0 else COOK


func _tap(screen: Vector2) -> void:
	if step == &"take" and _near(_lamp, screen, LAMP_RADIUS):
		_take_lamp()
	elif step in [&"turn", &"eat"] and _chewing <= 0.0 and _near(_bowl, screen, BOWL_RADIUS):
		_eat()


func _near(thing: Node3D, screen: Vector2, radius: float) -> bool:
	return get_viewport().get_camera_3d().unproject_position(thing.global_position).distance_to(screen) < radius


func _eat() -> void:
	_chewing = CHEW
	mouthfuls += 1
	_go(&"eat")
	_tones.play(240.0, 14.0, 0.85, -10.0)
	Input.vibrate_handheld(12)
	var left := 1.0 - float(mouthfuls) / (TALK.size() + 1)
	var soup := create_tween().set_parallel()
	soup.tween_property(_soup, "position:y", lerpf(0.06, 0.17, left), 0.3)
	soup.tween_property(_soup, "scale", Vector3(lerpf(0.6, 1.0, left), 1, lerpf(0.6, 1.0, left)), 0.3)
	if mouthfuls <= TALK.size():
		var near := facing()
		var far := COOK if near == MEDICS else MEDICS
		_say(near, TALK[mouthfuls - 1][near])
		_murmur(far, -26.0)
		return
	_go(&"listen")
	for line in LOUD:
		if line.beat == &"request":
			_set_lamp_down()
		_say(line.who, line.words)
		beats.append(line.beat)
		await get_tree().create_timer(LINE_TIME).timeout
	_go(&"take")


func _say(who: StringName, words: String) -> void:
	heard.append(words)
	_speech.say(words, LINE_TIME)
	_people[who][0].nod()
	_murmur(who, -12.0)


func _murmur(who: StringName, volume: float) -> void:
	var pitch := 300.0 if who == MEDICS else 190.0
	for i in 5:
		_tones.play(pitch * [1.0, 1.15, 0.95, 1.1, 0.9][i], 24.0, 0.15, volume)
		await get_tree().create_timer(0.13).timeout


func _go(next: StringName) -> void:
	step = next
	_note.say(NOTE[step])


func _set_lamp_down() -> void:
	_lamp.visible = true
	_glow.visible = true
	_lamp.position.y = 0.6
	create_tween().tween_property(_lamp, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE)
	_tones.play(210.0, 30.0, 0.5, -4.0)


func _take_lamp() -> void:
	_go(&"done")
	_tones.play(780.0, 5.0, 0.0, -8.0)
	var take := create_tween().set_parallel()
	take.tween_property(_lamp, "position", _lamp.position + Vector3(0, 0.5, 0.6), 0.5)
	take.chain().tween_interval(1.7)
	take.chain().tween_callback(_leave)
	finished.emit(beats)


## By itself it goes straight to the lamp. In the story, main.gd sees to that.
func _leave() -> void:
	left.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(BENCH)


# --- Construction from primitives --------------------------------------------

func _build() -> void:
	_tones = Tones.new()
	add_child(_tones)
	_speech = Caption.new()
	add_child(_speech)
	_note = Caption.new()
	_note.on_paper = true
	add_child(_note)

	# A round counter with you in its bend, so the bowl stays put as you turn.
	_cylinder(self, 2.3, 0.12, Vector3(0, -0.06, 0), Color(0.3, 0.16, 0.09))
	_seat(MEDICS, -0.16, Color(0.55, 0.62, 0.62), Color(0.25, 0.14, 0.08))
	_seat(MEDICS, 0.14, Color(0.5, 0.58, 0.6), Color(0.06, 0.05, 0.05))
	_seat(COOK, 0.0, Color(0.6, 0.24, 0.14), Color(0.5, 0.48, 0.46))

	_stool = get_node("Stool")
	_bowl = Node3D.new()
	_bowl.position = Vector3(0, 0, -0.75)
	_stool.add_child(_bowl)
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.34
	bowl.bottom_radius = 0.17
	bowl.height = 0.2
	bowl.cap_top = false
	var shell := _place(_bowl, bowl, Vector3(0, 0.1, 0), Color(0.75, 0.72, 0.66))
	shell.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_soup = _cylinder(_bowl, 0.3, 0.01, Vector3(0, 0.17, 0), Color(0.72, 0.4, 0.14))
	for i in 5:
		var noodle := TorusMesh.new()
		noodle.inner_radius = 0.05 + i * 0.03
		noodle.outer_radius = noodle.inner_radius + 0.022
		_place(_soup, noodle, Vector3(0.03 * (i % 3 - 1), 0.004, 0.02 * (i % 2)), Color(0.93, 0.8, 0.5))
	_build_steam()

	# The night lamp, under the counter until the cook sets it down
	_lamp = Node3D.new()
	_lamp.visible = false
	var holder := Node3D.new()
	holder.position = Vector3(-sin(FACING[COOK]), 0, -cos(FACING[COOK])) * 1.65
	add_child(holder)
	holder.add_child(_lamp)
	_cylinder(_lamp, 0.13, 0.08, Vector3(0, 0.04, 0), Color(0.35, 0.33, 0.3))
	var globe := SphereMesh.new()
	globe.radius = 0.15
	globe.height = 0.3
	var glass := _place(_lamp, globe, Vector3(0, 0.2, 0), Color(1.0, 0.85, 0.55))
	glass.material_override.emission_enabled = true
	glass.material_override.emission = Color(0.9, 0.6, 0.25)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.75, 0.4)
	_glow.omni_range = 2.5
	_glow.position.y = 0.45
	_glow.visible = false
	_lamp.add_child(_glow)


func _seat(who: StringName, aside: float, coat: Color, hair: Color) -> void:
	var person := Figure.new()
	person.coat = coat
	person.hair = hair
	var angle: float = FACING[who] + aside
	person.position = Vector3(-sin(angle), 0, -cos(angle)) * 2.9
	var turned := Node3D.new()
	turned.position = person.position
	turned.rotation.y = angle
	person.position = Vector3(0, 0.1, 0)
	add_child(turned)
	turned.add_child(person)
	_people.get_or_add(who, []).append(person)


func _build_steam() -> void:
	var puff := SphereMesh.new()
	puff.radius = 0.07
	puff.height = 0.14
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.9, 0.85, 0.8, 0.05)
	puff.material = material
	var steam := CPUParticles3D.new()
	steam.mesh = puff
	steam.amount = 14
	steam.lifetime = 1.8
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.16
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.initial_velocity_min = 0.15
	steam.initial_velocity_max = 0.3
	steam.gravity = Vector3.ZERO
	steam.position.y = 0.2
	_bowl.add_child(steam)


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _place(parent, mesh, at, color)


func _place(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
