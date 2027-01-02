class_name HandOff
extends Node3D
## The owner turns up when a mended item first works, and waits across the
## bench. Touch them to hand it over. What they say depends on the item.
## For the music box it is a child. Another scene sets its own owner and words.
## Sits last in the tree, and leaves a touch alone if the lamp is nearer to it.

signal handed_over(result: Dictionary)

@export var item: MusicBox
@export var lamp: Lamp

@export var coat := Color(0.55, 0.3, 0.16)
@export var hair := Color(0.12, 0.08, 0.06)
@export var height := 0.85
@export var voice := 1.0        ## Pitch, against a child's.
@export var held_at := Vector3(0.0, 0.0, 0.95)  ## Where the item ends up, from the owner.
@export var arrives := ARRIVES
@export var takes := TAKES
@export var scarred := SCARRED

const GRAB_RADIUS := 110.0      ## Pixels around the child's face.
const LINE_TIME := 3.6
const HIDDEN := -3.1            ## Below the bench.

const ARRIVES := {
	false: "That's my song! It always did skip that bit.",
	true: "That's my song! It never used to play that bit.",
}
const TAKES := {
	false: "Gran says it skipped for her, too. I like it that way.",
	true: "Gran said nobody was ever meant to fix that bit. Why is it glowing?",
}
const SCARRED := "There's a new mark on it. That's all right. Now it's a bit yours."

var here := false
var given := false
var done := false               ## The child has gone, box and all.

var _child: Figure
var _speech: Caption
var _tones: Tones


func _ready() -> void:
	_child = Figure.new()
	_child.coat = coat
	_child.hair = hair
	_child.scale = Vector3.ONE * height
	_child.position.y = HIDDEN
	_child.visible = false
	add_child(_child)
	_speech = Caption.new()
	add_child(_speech)
	_tones = Tones.new()
	add_child(_tones)
	item.tune_finished.connect(_on_tune_finished)


## Where to touch, and where the note's light falls.
func face() -> Vector3:
	return _child.to_global(Vector3(0, 1.1, 0.3))


func can_take() -> bool:
	var box := item.result()
	return here and not given and box.works and box.sound_bed


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed and can_take()):
		return
	var camera := get_viewport().get_camera_3d()
	var away := camera.unproject_position(face()).distance_to(event.position)
	var lamp_away := camera.unproject_position(lamp.global_position).distance_to(event.position)
	if away < GRAB_RADIUS and away < lamp_away:
		_give()
		get_viewport().set_input_as_handled()


func _on_tune_finished(complete: bool) -> void:
	var box := item.result()
	if given or not (box.works and box.sound_bed):
		return
	if not here:
		here = true
		_child.visible = true
		for i in 3:
			_tones.play(140.0, 40.0, 0.4, -4.0)
			await get_tree().create_timer(0.16).timeout
		create_tween().tween_property(_child, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_BACK)
	_speak(arrives[complete])


func _give() -> void:
	given = true
	var box := item.result()
	# The bench is done with this box: nothing may turn, open or mark it now.
	get_tree().call_group(&"hand_tools", &"put_down")
	get_tree().call_group(&"hand_tools", &"set_process_unhandled_input", false)
	item.set_process_unhandled_input(false)
	var start := item.transform
	var end := Transform3D(Basis(Vector3.RIGHT, 0.15), position + held_at)
	var slide := create_tween()
	slide.tween_method(func(t: float) -> void: item.transform = start.interpolate_with(end, t),
			0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	await slide.finished
	_speak(takes[box.connected])
	if box.connected:
		item.answer()
	await get_tree().create_timer(LINE_TIME).timeout
	if not box.scars.is_empty():
		_speak(scarred)
		await get_tree().create_timer(LINE_TIME).timeout
	var leave := create_tween().set_parallel()
	leave.tween_property(_child, "position:y", HIDDEN, 0.8)
	leave.tween_property(item, "position:y", HIDDEN, 0.8)
	done = true
	handed_over.emit(box)


func _speak(words: String) -> void:
	_speech.say(words, LINE_TIME)
	_child.nod()
	for i in 4:
		_tones.play([520.0, 600.0, 560.0, 640.0][i] * voice, 26.0, 0.12, -14.0)
		await get_tree().create_timer(0.11).timeout
