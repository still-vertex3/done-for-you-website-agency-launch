class_name Main
extends Node
## The story, one scene after another, with no menu. The scenes know nothing of
## it: played by itself, each one ends where it always did.
## Progress is saved as each scene ends, so the game reopens at the next one.
## A half-done repair is not kept.

const ORDER: Array[StringName] = [&"bench", &"noodles", &"night_lamp"]
## What a bench note says last, in place of "That's the end for now."
const ONWARD := {
	&"bench": "You're hungry. Tap to go and eat.",
	&"night_lamp": "That's the end for now. Tap to play again from the start.",
}
const FADE := 0.6
const SETTLE := 1.0             ## Before a tap can leave, so a late one does not.

@export var save_path := "user://story.cfg"

var scene: Node
var at := 0                     ## Which scene of ORDER is up.
var returned: Array = []        ## Each item's result(), in the order handed back.

var _may_leave := false
var _leaving := false
var _curtain: ColorRect


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_curtain = ColorRect.new()
	_curtain.color = Color.BLACK
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)
	# "#new" on the web link: forget the saved game.
	if "--new" in OS.get_cmdline_user_args():
		_save(&"")
	else:
		_recall()
	_open()


## First in line for a touch, so "tap" can mean anywhere, even on the lamp.
func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if _may_leave and event is InputEventScreenTouch and event.pressed:
		_move_on()
	if _leaving:
		get_viewport().set_input_as_handled()


func _open() -> void:
	scene = load("res://scenes/%s.tscn" % ORDER[at]).instantiate()
	add_child(scene)
	if scene is Noodles:
		scene.left.connect(_on_left)
	else:
		scene.get_node("Camera3D/Notes").onward = ONWARD[ORDER[at]]
		scene.get_node("HandOff").handed_over.connect(_on_handed_over)
	create_tween().tween_property(_curtain, "modulate:a", 0.0, FADE)


func _on_handed_over(result: Dictionary) -> void:
	returned.append(result)
	_save(ORDER[at])
	await get_tree().create_timer(SETTLE).timeout
	_may_leave = true


func _on_left() -> void:
	_save(ORDER[at])
	_move_on()


func _move_on() -> void:
	_may_leave = false
	_leaving = true
	var fall := create_tween()
	fall.tween_property(_curtain, "modulate:a", 1.0, FADE)
	await fall.finished
	scene.queue_free()
	await scene.tree_exited
	at += 1
	if at == ORDER.size():
		at = 0
		returned = []
	_leaving = false
	_open()


func _save(finished: StringName) -> void:
	var file := ConfigFile.new()
	file.set_value("story", "finished", finished)
	file.set_value("story", "returned", returned)
	var error := file.save(save_path)
	if error != OK:
		push_warning("Progress was not saved: %s" % error_string(error))


## Picks up after the last scene that ended. A finished story starts over, and
## so does a save that cannot be read.
func _recall() -> void:
	var file := ConfigFile.new()
	if file.load(save_path) != OK:
		return
	var next := ORDER.find(StringName(str(file.get_value("story", "finished", "")))) + 1
	var kept: Variant = file.get_value("story", "returned", [])
	if next > 0 and next < ORDER.size() and kept is Array:
		at = next
		returned = kept
