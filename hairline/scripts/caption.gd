class_name Caption
extends Label3D
## Words laid over the view: pale speech near the top, or ink on a paper note
## at the bottom. Keeps its size and place on any screen shape.

@export var on_paper := false

const DEPTH := 2.0              ## In front of the camera.
const PAPER := Vector2(700, 112) ## Screen pixels, as the workbench note.
const SPEECH_HEIGHT := 565.0    ## Pixels above the middle of the screen.

var _paper: MeshInstance3D
var _left := INF


func _ready() -> void:
	font = preload("res://fonts/PatrickHand-Regular.ttf")
	font_size = 36
	line_spacing = -6.0
	width = PAPER.x - 36.0
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_level = true
	no_depth_test = true
	render_priority = 3
	outline_render_priority = 2
	modulate = Color(0.14, 0.09, 0.06) if on_paper else Color(0.95, 0.9, 0.8)
	outline_modulate = Color(0.01, 0.01, 0.015)
	outline_size = 0 if on_paper else 12
	if on_paper:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.83, 0.76, 0.62)
		# Over the scene, and under its own ink, however near the table comes.
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		material.render_priority = 1
		_paper = MeshInstance3D.new()
		_paper.mesh = QuadMesh.new()
		_paper.material_override = material
		_paper.position.z = -0.002
		add_child(_paper)


## Shows words for a while, or until the next ones if no time is given.
func say(words: String, seconds := INF) -> void:
	text = words
	_left = seconds


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		text = ""
	visible = text != ""
	var camera := get_viewport().get_camera_3d()
	var screen := get_viewport().get_visible_rect().size
	pixel_size = 2.0 * DEPTH * tan(deg_to_rad(camera.fov) / 2.0) / screen.x
	var height := minf(SPEECH_HEIGHT, screen.y / 2.0 - 60.0)
	if on_paper:
		height = -screen.y / 2.0 + 10.0 + PAPER.y / 2.0
		_paper.scale = Vector3(PAPER.x * pixel_size, PAPER.y * pixel_size, 1.0)
	global_transform = camera.global_transform.translated_local(Vector3(0, height * pixel_size, -DEPTH))
