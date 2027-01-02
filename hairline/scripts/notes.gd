class_name Notes
extends Node3D
## A paper note at the front of the bench that says what to do next, and a soft
## light on the thing it means. It reads the state of the box, never a script of
## events, so doing things early, late or out of order still gets the right line.
## Sits under Camera3D, and never takes a touch.

@export var item: MusicBox
@export var lamp: Lamp
@export var chalk: Chalk
@export var driver: Driver
@export var pick: Pick
@export var iron: SeamIron
@export var hand_off: HandOff

const LINES := {
	&"lamp": "This music box is broken. Drag the lamp down low to look it over.",
	&"rattle": "See the scratches? Now tap the crank on the right, and listen.",
	&"take_driver": "No tune. Something is loose inside. Tap the screwdriver to pick it up.",
	&"unscrew": "Turn the screw counter-clockwise, like opening a jar. Circle it with one finger, three times.",
	&"tip": "Drag down on the front of the box until you can see straight into it.",
	&"chalk_away": "Tap a bare bit of table to put the chalk down first.",
	&"take_pick": "See the green rust, front left? Tap the thin pick to pick it up.",
	&"scrape": "Rub slowly back and forth on the green rust. Rushing scratches the metal.",
	&"light_crack": "Clean! There is a crack beside that post. Drag the lamp down low on the right to see it.",
	&"take_iron": "There is the crack. Tap the iron, the tool with the glowing tip.",
	&"fuse": "Rub along the crack, slow and steady, until it rings. Don't stop and don't rush.",
	&"gear": "Sealed! Now drag the orange gear onto the post you cleaned, and let go.",
	&"take_driver_close": "It's fixed. Time to close it. Tap the screwdriver.",
	&"close": "Circle the screw clockwise until the lid drops, then lift your finger.",
	&"tighten": "Circle the screw clockwise until it's snug. Stop if it creaks.",
	&"crank": "Tap the crank, and listen.",
	&"choice": "One note skips. Tap the child to hand it back, or the screwdriver to reopen it and mend the cut.",
	&"light_cut": "Drag the lamp down low on the left, and look closely at the metal teeth.",
	&"take_iron_cut": "One tiny cut in the metal teeth, on the right. Tap the iron to mend it, or close the box to leave it.",
	&"mend": "Rub along the tiny cut in the metal teeth, on the right. This can't be undone.",
	&"end": "Every note plays, and something inside woke up. Tap the child to hand the box back.",
	&"gone_left": "You left the cut alone, and the ship heard nothing. That's the end for now.",
	&"gone_mended": "You mended the cut, and far below something answered. That's the end for now.",
}
const THE_END := "That's the end for now."
const SEALED := "That one's sealed. Try the tiny cut in the metal teeth, on the right."
const WARNINGS := {
	&"scratched": "Slow down! You'll scratch it.",
	&"stained_crack": "Slow down! The heat is spreading.",
	&"stained_cut": "Slow down! The heat is spreading.",
	&"scorched_crack": "Keep moving! You'll scorch it.",
	&"scorched_cut": "Keep moving! You'll scorch it.",
}
const WRONG_WAY := "Wrong way! Turn it the other way."
const MISTAKES := {
	&"scratched": "Too fast! That scratch is there for good, but you can carry on. Go slower.",
	&"stripped": "Too tight! The screw is worn for good. Turn it counter-clockwise to open it, only slower now.",
	&"scorched_crack": "Too slow! It scorched. That mark stays, but you can carry on. Keep moving.",
	&"scorched_cut": "Too slow! It scorched. That mark stays, but you can carry on. Keep moving.",
	&"stained_crack": "Too fast! The heat spread and stained it for good. Carry on, a bit slower.",
	&"stained_cut": "Too fast! The heat spread and stained it for good. Carry on, a bit slower.",
	&"warped": "The heat bent the gear. The tune will limp now, but it will still play.",
}

const DEPTH := 2.0              ## In front of the camera, nearer than the bench.
const PAPER := Vector2(700, 112) ## Screen pixels.
const MARGIN := 10.0
const MISTAKE_TIME := 5.0
const WARNING_TIME := 2.0       ## "Wrong way!" is up this long before the screw can wear.
const SEALED_TIME := 3.0
const WARNING_LINGER := 1.0     ## Long enough to read, once the danger has passed.
const RING := 0.13              ## Around the cut, in the item's space.

var step := &""
var onward := THE_END           ## Said last instead, if the story goes on from here.

var _looked := false
var _rattled := false
var _missing_heard := false
var _full_heard := false
var _opening := false           ## The driver was picked up with the box shut.
var _had_driver := false
var _wrong_way := false         ## Tightening a tight screw, when it should open.
var _forced := 0.0              ## How far past tight it was, last frame.
var _warned_for := 0.0
var _warning := &""
var _warning_left := 0.0
var _ironing := &""
var _was_sealed := false        ## Before the finger came down on the crack.
var _sealed_left := 0.0
var _ring: MeshInstance3D
var _mistake := &""
var _mistake_left := 0.0
var _clock := 0.0
var _label: Label3D
var _paper: MeshInstance3D
var _glint: OmniLight3D


func _ready() -> void:
	_paper = MeshInstance3D.new()
	_paper.mesh = QuadMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.83, 0.76, 0.62)
	_paper.material_override = material
	_paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_paper)
	_label = Label3D.new()
	_label.font = preload("res://fonts/PatrickHand-Regular.ttf")
	_label.font_size = 36
	_label.line_spacing = -6.0
	_label.outline_size = 0
	_label.modulate = Color(0.14, 0.09, 0.06)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.width = PAPER.x - 36.0
	_label.position.z = 0.002
	_label.render_priority = 1
	add_child(_label)
	_glint = OmniLight3D.new()
	_glint.light_color = Color(1.0, 0.88, 0.6)
	_glint.omni_range = 1.1
	_glint.top_level = true
	add_child(_glint)
	_build_ring()
	item.tune_finished.connect(_on_tune_finished)
	item.scarred.connect(_on_scarred)


func _process(delta: float) -> void:
	_clock += delta
	_mistake_left -= delta
	# Once it has been open, the steps before that are past.
	var height := lamp.global_position.y
	_looked = _looked or item.is_open or height < 1.2 \
			or (height < 1.8 and item.scratches_shown() > 0.5)
	_rattled = _rattled or item.is_open
	if driver.in_hand != _had_driver:
		_had_driver = driver.in_hand
		_opening = _had_driver and not item.is_open
	_opening = _opening and not item.is_open
	_lie_at_bottom()
	var next := _next_step()
	if next != step:
		step = next
		# The note is swapped for another: a small lift and settle.
		rotation.z = 0.05
		create_tween().tween_property(self, "rotation:z", -0.008, 0.3).set_trans(Tween.TRANS_BACK)
	_watch_screw(delta)
	_watch_iron(delta)
	_warning_left -= delta
	if item.risk() != &"":
		_warning = item.risk()
		_warning_left = WARNING_LINGER
	_label.text = _words()
	_pulse_ring()
	_shine()


## What the paper says now: a danger that can still be helped comes first, then a
## mistake, then a warning, then the step.
func _words() -> String:
	if item.risk() != &"":
		return WARNINGS[item.risk()]
	if _mistake_left > 0.0:
		return MISTAKES[_mistake]
	if _warning_left > 0.0:
		return WARNINGS[_warning]
	if _wrong_way:
		return WRONG_WAY
	return _sealed_line() if _sealed_left > 0.0 else _line().replace(THE_END, onward)


func _sealed_line() -> String:
	return SEALED


## A twist the right way clears the hint at once, however far it was forced.
## The screw is spared until the hint has been up long enough to read.
func _watch_screw(delta: float) -> void:
	var forced := item.overtight()
	if step != &"unscrew" or forced < _forced or item.screw_out > 0.0:
		_wrong_way = false
	elif forced > _forced and forced > 0.04:
		_wrong_way = true
	_forced = forced
	if not _wrong_way:
		_warned_for = 0.0
	elif _mistake_left <= 0.0:
		_warned_for += delta
	item.screw_spared = step == &"unscrew" and _warned_for < WARNING_TIME


## Ironing the crack again, when only the cut is left. Rubbing on just after it
## seals is not that: the finger has to come down on a crack already sealed.
func _watch_iron(delta: float) -> void:
	var seam := iron.seam_touched()
	if seam != _ironing:
		_ironing = seam
		_was_sealed = seam == &"crack" and item.fused[seam] >= 1.0
	_sealed_left -= delta
	if step != &"mend" or seam == &"cut":
		_sealed_left = 0.0
	elif _was_sealed:
		_sealed_left = SEALED_TIME


## A soft amber ring that breathes around the cut while the note is about it.
func _pulse_ring() -> void:
	_ring.visible = step in [&"cut", &"take_iron_cut", &"mend"]
	if _ring.visible:
		var breath := 0.5 + 0.5 * sin(_clock * 3.0)
		_ring.global_transform = Transform3D(item.global_basis.scaled_local(
				Vector3.ONE * lerpf(0.94, 1.08, breath)), item.to_global(MusicBox.CUT + Vector3(0, 0.008, 0)))
		_ring.material_override.albedo_color.a = lerpf(0.25, 0.8, breath)


func _build_ring() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = RING - 0.014
	mesh.outer_radius = RING
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.95, 0.4, 0.05)
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.material_override = material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)


## The words for this step. Another item's note brings its own.
func _line() -> String:
	return LINES[step]


func _next_step() -> StringName:
	if hand_off.given and not hand_off.done:
		return step
	if hand_off.done:
		return &"gone_mended" if item.result().connected else &"gone_left"
	if not _looked and not item.is_open and not driver.in_hand:
		return &"lamp"
	if not _rattled and not item.is_open and item.screw_out == 0.0 and not driver.in_hand:
		return &"rattle"
	if item.fused[&"crack"] < 1.0 or not item.gear_seated:
		return _repair_step()
	if item.fused[&"cut"] >= 1.0:
		return &"end" if _full_heard else _closing_step()
	if not _missing_heard:
		return _closing_step()
	if item.is_open:
		return _cut_step()
	return &"unscrew" if _opening else &"choice"


func _repair_step() -> StringName:
	if not item.is_open:
		return &"unscrew" if driver.in_hand else &"take_driver"
	if not item.gear_seated and item.corrosion > 0.05:
		if not _sees(MusicBox.SPINDLE):
			return _tip()
		return &"scrape" if pick.in_hand else &"take_pick"
	if item.fused[&"crack"] < 1.0:
		if not _sees(MusicBox.CRACK):
			return _tip()
		if not item.is_seam_lit(&"crack"):
			return &"light_crack"
		return &"fuse" if iron.in_hand else &"take_iron"
	if chalk.in_hand:
		return &"chalk_away"
	return &"gear"


func _closing_step() -> StringName:
	if not driver.in_hand and (item.is_open or item.screw_out > 0.3):
		return &"take_driver_close"
	if item.is_open:
		return &"close"
	return &"tighten" if item.screw_out > 0.1 and driver.in_hand else &"crank"


func _cut_step() -> StringName:
	if not _sees(MusicBox.CUT):
		return _tip()
	if not item.is_seam_lit(&"cut"):
		return &"light_cut"
	return &"mend" if iron.in_hand else &"take_iron_cut"


func _tip() -> StringName:
	return &"chalk_away" if chalk.in_hand else &"tip"


## The same test the tools use: open to the eye, with no wall in the way.
func _sees(spot: Vector3) -> bool:
	var eye := get_viewport().get_camera_3d().global_position
	var at := item.to_global(spot)
	var hit := item.surface_at(eye, eye.direction_to(at))
	return hit.is_empty() or eye.distance_to(hit.parent.to_global(hit.point)) \
			> eye.distance_to(at) - 0.1


## Where the light falls: on the tool to take, or the place to use it.
func _spot() -> Vector3:
	var at := Vector3.INF
	match step:
		&"lamp", &"light_crack", &"light_cut":
			at = lamp.global_position
		&"rattle", &"crank":
			at = item.to_global(MusicBox.CRANK)
		&"take_driver", &"take_driver_close":
			at = driver.to_global(Vector3(0, 0.45, 0))
		&"unscrew", &"close", &"tighten":
			at = item.screw_transform().origin
		&"take_pick":
			at = pick.to_global(Vector3(0, 0.4, 0))
		&"scrape":
			at = item.to_global(MusicBox.SPINDLE)
		&"take_iron", &"take_iron_cut":
			at = iron.to_global(Vector3(0, 0.45, 0))
		&"choice", &"end":
			at = hand_off.face() if hand_off.can_take() else at
		&"gear":
			at = item.gear.global_position
	return at


func _shine() -> void:
	var at := _spot()
	_glint.visible = at != Vector3.INF
	if _glint.visible:
		var eye := get_viewport().get_camera_3d().global_position
		_glint.global_position = at + at.direction_to(eye) * 0.45
		# Gentler where it would bleach the colours it points to.
		var strength := 0.3 if step in [&"scrape", &"gear", &"cut", &"take_cloth", &"open_cloth"] else 1.0
		_glint.light_energy = strength * (1.5 + 1.2 * sin(_clock * 4.0))


func _lie_at_bottom() -> void:
	var camera := get_viewport().get_camera_3d()
	var screen := get_viewport().get_visible_rect().size
	var pixel := 2.0 * DEPTH * tan(deg_to_rad(camera.fov) / 2.0) / screen.x
	position = Vector3(0, (-screen.y / 2.0 + MARGIN + PAPER.y / 2.0) * pixel, -DEPTH)
	_paper.scale = Vector3(PAPER.x * pixel, PAPER.y * pixel, 1.0)
	_label.pixel_size = pixel


func _on_tune_finished(complete: bool) -> void:
	_rattled = true
	if item.gear_seated:
		_full_heard = complete
		_missing_heard = not complete


func _on_scarred(kind: StringName) -> void:
	_mistake = kind
	_warning_left = 0.0
	_mistake_left = MISTAKE_TIME
