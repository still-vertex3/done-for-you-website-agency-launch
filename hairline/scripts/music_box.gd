class_name MusicBox
extends Node3D
## The first heirloom. Owns its faults, heat, scars and sound.
## Tools never change state directly: they call the "tool contact" methods
## below, and the box decides what physically happens.
##
## Clean order: open > pick spindle > fuse bed crack > seat gear > close > crank.
## Any other order is allowed. It just leaves marks.

signal opened
signal closed
signal struck(dullness: float)
signal rattled(strength: float)
signal scarred(kind: StringName)
signal note_played(index: int, sounded: bool)
signal tune_finished(complete: bool)

const SPINDLE := Vector3(-0.65, -0.3, 0.35)
const CRACK := Vector3(-0.28, -0.345, 0.42)
const CUT := Vector3(0.6, -0.13, 0.16)
const SCREW := Vector3(0.0, 0.49, 0.5)
const CRANK := Vector3(1.22, 0.0, 0.0)
const HANDLE := Vector3(0.22, 0.0, 0.0)  ## From the crank's axle to its grip.
const CRANK_TAP := 130.0        ## Pixels around the crank that count as a tap on it.
const TAP_SLIP := 32.0          ## Pixels a finger may slide and still be tapping.

const SCREW_TURNS := 3.0        ## Turns until the lid lifts.
const STRIP_TURNS := 1.5        ## Turns past tight before the slot strips.
const PICK_SAFE_SPEED := 1.8    ## Box units per second. Faster scratches.
                                ## A person's normal rub runs at 0.5 to 1.5.
const TOUCH_RADIUS := 0.38

const IRON_HEAT := 400.0        ## Degrees per second with the tip held still.
const COOLING := 0.8
const FUSE_TEMP := 200.0
const SCORCH_TEMP := 420.0
const CREEP_SPEED := 0.05       ## Slower than this is holding still.
const SLOW_SPEED := 0.3         ## Any slower rub works as well as this one.
const RUSH_SPEED := 1.8         ## Iron faster than this heats the metal, not the seam.
const STEADY_SPEED := 0.45      ## From here up to a rush, the seam heats no slower.
const STAIN_TEMP := 170.0       ## Smeared heat that discolours it for good.
const WARP_TEMP := 120.0        ## The gear is resin: it softens early.
const CLEAN_ENOUGH := 0.1       ## Corrosion the gear can still slide over.
const GRACE := 1.2              ## Seconds of warning before a tool leaves a mark.
const GRACE_HOLD := 0.35        ## Turning round mid-stroke does not end the rush.
const SPREAD_WARNING := 70.0    ## Smeared heat worth a warning.
const HEAT_WARNING := 310.0     ## Hotter than any moving iron makes a seam.
const NEARLY_CLEAN := 0.25      ## The last of it comes away without a scratch.
const FUSE_LENGTH := {&"crack": 0.8, &"cut": 0.25}

const TUNE: Array[float] = [523.25, 659.25, 783.99, 698.46, 659.25, 987.77, 880.0, 783.99]
const CUT_NOTE := 5             ## The tooth Oda's cut silences.

# --- State. Everything another script or a save file needs. ---
var screw_out := 0.0            ## 0 = tight, SCREW_TURNS = free.
var corrosion := 1.0
var _risky_for := {}            ## Scar kind -> seconds it has been courted.
var _risky_left := {}           ## Scar kind -> seconds until that is forgotten.
var screw_spared := false       ## Held by the note until its warning has been read.
var gear_seated := false
var fused := {&"crack": 0.0, &"cut": 0.0}
var temperature := {&"crack": 20.0, &"cut": 20.0}
var spread := {&"crack": 20.0, &"cut": 20.0}  ## Heat smeared around each seam.
var gear_temperature := 20.0
var scars: Array[StringName] = []

var is_open: bool:
	get: return screw_out >= SCREW_TURNS

var gear: Node3D                ## Public so a finger can carry it later.

var _overtight := 0.0
var _gear_velocity := Vector2.ZERO
var _gear_held := false
var _playing := false
var _yaw := -0.45
var _pitch := 0.15
var _yaw_speed := 0.0
var _touch := -1
var _pressed_at := Vector2.ZERO
var _slid := 0.0                ## The furthest the finger has been from there.
var _near_crank := false

var _lid: Node3D
var _screw: Node3D
var _crank: Node3D
var _drum: Node3D
var _rust: MeshInstance3D
var _marks := {&"crack": [], &"cut": []}
var _tints := {}
var _listener: MeshInstance3D
var _hiss := 0.0
var _pry_marks: Array[MeshInstance3D] = []
var _walls: Array[MeshInstance3D] = []
var _teeth: Array[MeshInstance3D] = []
var _frost: Array[MeshInstance3D] = []
var _tones: Tones
var _lid_tween: Tween
var _drop_tween: Tween
var _pulse_tween: Tween
var _seam_glow: MeshInstance3D
var _blue: OmniLight3D
var _on_crank := false
var _winding := 0.0             ## Radians the hand has asked for.
var _wound := 0.0               ## Progress toward the next note.
var _note := 0
var _wound_complete := true


func _ready() -> void:
	_build()
	_tones = Tones.new()
	add_child(_tones)
	rotation = Vector3(_pitch, _yaw, 0.0)


func _physics_process(delta: float) -> void:
	_update_heat(delta)
	_forget_risks(delta)
	_update_frost(delta)
	_slide_gear(delta)
	_update_winding(delta)
	_yaw_speed = move_toward(_yaw_speed, 0.0, delta * 20.0)


# --- Handling: turn the box in your hand, wind its crank, or tap the crank ---
# A tool held above this node in input order marks the event as handled,
# so a drag with a tool in hand never turns the box.

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch == -1:
			_touch = event.index
			_on_crank = crank_distance(event.position) < 80.0
			_near_crank = _on_crank or _crank_at(event.position)
			_pressed_at = event.position
			_slid = 0.0
		elif not event.pressed and event.index == _touch:
			_touch = -1
			if _near_crank and _slid < TAP_SLIP:
				play()
	elif event is InputEventScreenDrag and event.index == _touch:
		_slid = maxf(_slid, event.position.distance_to(_pressed_at))
		if _near_crank and _slid < TAP_SLIP:
			return  # Still a tap: neither the box nor the crank moves yet.
		if not _on_crank:
			turn(event.relative * 0.008)
		else:
			# Seen edge-on a circle looks like up and down, so any motion winds.
			wind(event.relative.length() / 50.0)


## Rotates the box. x = yaw, y = pitch, in radians.
func turn(amount: Vector2) -> void:
	_yaw = wrapf(_yaw + amount.x, -PI, PI)
	_pitch = clampf(_pitch + amount.y, -0.5, 0.95)
	_yaw_speed = clampf(amount.x * 60.0, -8.0, 8.0)
	# Pitch is applied in view space, so "drag down" always tips toward you.
	basis = Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.UP, _yaw)


## Roomy on a closed box. Over an open one, that room belongs to the insides.
func _crank_at(screen_position: Vector2) -> bool:
	return crank_distance(screen_position) < (80.0 if is_open else CRANK_TAP)


## Pixels from the crank, or INF while the box hides it.
func crank_distance(screen_position: Vector2) -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return INF
	var crank := to_global(CRANK)
	var hidden_behind_box := crank.distance_to(camera.global_position) \
			> global_position.distance_to(camera.global_position) + 0.5
	if hidden_behind_box:
		return INF
	return minf(camera.unproject_position(crank).distance_to(screen_position),
			camera.unproject_position(to_global(CRANK + HANDLE)).distance_to(screen_position))


# --- Tool contact ------------------------------------------------------------
# Positions are global. Speeds are in box units per second.

## Lamp. Damage shows when light skims its surface and vanishes under high light.
## The deliberate hairline is finer, so it needs a lower lamp than the crack.
func rake(light: Vector3) -> void:
	for mark in _pry_marks:
		_reveal(mark, light, 38.0, 55.0)
	for mark: MeshInstance3D in _marks[&"crack"]:
		_reveal(mark, light, 38.0, 55.0)
	for mark: MeshInstance3D in _marks[&"cut"]:
		_reveal(mark, light, 24.0, 34.0)


## How plainly the lamp shows the pry marks: 0 = not at all, 1 = fully.
func scratches_shown() -> float:
	var shown := 0.0
	for mark in _pry_marks:
		shown = maxf(shown, mark.material_override.albedo_color.a)
	return shown


func _reveal(mark: MeshInstance3D, light: Vector3, full: float, none: float) -> void:
	var up := mark.global_basis.y.normalized()
	var angle := rad_to_deg(asin(up.dot(mark.global_position.direction_to(light))))
	var shown := 1.0 - smoothstep(full, none, angle) if angle > 0.0 else 0.0
	var material: StandardMaterial3D = mark.material_override
	# A seam glowing from the iron shows itself whatever the lamp does.
	var glow := minf(material.emission_energy_multiplier, 1.0) if material.emission_enabled else 0.0
	material.albedo_color.a = maxf(shown, glow)


## Chalk. First surface a ray meets: {point, normal, parent, shape}, local to parent.
func surface_at(from: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	var solids: Array = [[_lid, AABB(Vector3(-1.04, -0.04, -0.74), Vector3(2.08, 0.08, 1.48))]]
	if is_open:
		solids.append_array([
			[self, AABB(Vector3(-0.92, -0.46, -0.62), Vector3(1.84, 0.11, 1.24))],
			[self, AABB(Vector3(-1.0, -0.4, 0.62), Vector3(2.0, 0.8, 0.08))],
			[self, AABB(Vector3(-1.0, -0.4, -0.7), Vector3(2.0, 0.8, 0.08))],
			[self, AABB(Vector3(0.92, -0.4, -0.62), Vector3(0.08, 0.8, 1.24))],
			[self, AABB(Vector3(-1.0, -0.4, -0.62), Vector3(0.08, 0.8, 1.24))],
			[self, AABB(Vector3(-0.27, -0.34, 0.01), Vector3(1.18, 0.2025, 0.35))],
			[self, AABB(Vector3(-0.475, -0.31, -0.33), Vector3(1.25, 0.34, 0.34))],
		])
	else:
		solids.append([self, AABB(Vector3(-1.0, -0.46, -0.7), Vector3(2.0, 0.86, 1.4))])
	for solid: Array in solids:
		var parent: Node3D = solid[0]
		var shape: AABB = solid[1]
		var point: Variant = shape.intersects_ray(parent.to_local(from),
				parent.global_basis.inverse() * direction)
		if point == null or from.distance_to(parent.to_global(point)) >= nearest:
			continue
		nearest = from.distance_to(parent.to_global(point))
		var side: Vector3 = (point - shape.get_center()) / (shape.size / 2.0)
		var axis := side.abs().max_axis_index()
		var normal := Vector3.ZERO
		normal[axis] = signf(side[axis])
		best = {"point": point, "normal": normal, "parent": parent, "shape": shape}
	return best


## Driver. Positive loosens, negative tightens. The screw is soft: past tight it
## creaks and strains, then strips. A stripped slot only catches half of each turn.
func turn_screw(radians: float) -> void:
	var was_open := is_open
	var turns := radians / TAU * (0.5 if &"stripped" in scars else 1.0)
	var wanted := screw_out + turns
	var before := screw_out - _overtight
	screw_out = clampf(wanted, 0.0, SCREW_TURNS)
	_overtight = maxf(_overtight - (wanted if wanted < 0.0 else maxf(turns, 0.0)), 0.0)
	if _overtight > STRIP_TURNS and not screw_spared and not &"stripped" in scars:
		_scar(&"stripped", SCREW + Vector3(0.05, 0.03, 0.0), _lid)
	_turn_feedback(before, screw_out - _overtight)
	# Past tight the head barely moves, however far the hand goes.
	_screw.rotation.y = (screw_out - minf(_overtight, STRIP_TURNS) * 0.15) * TAU
	_screw.position.y = SCREW.y - _lid_rest().y + screw_out * 0.05
	if is_open != was_open:
		_move_lid()


## Turns forced past tight, so far.
func overtight() -> float:
	return _overtight


## Where the driver's blade sits, turning with the slot.
func screw_transform() -> Transform3D:
	return _screw.global_transform.translated_local(Vector3(0, 0.02, 0))


func _turn_feedback(before: float, after: float) -> void:
	if floorf(before * 8.0) == floorf(after * 8.0):
		return
	if _overtight <= 0.0:
		_sound(900.0, 80.0, 0.6, -14.0)
		_buzz(6)
	elif not &"stripped" in scars:
		# Warnings before the strip: a rising creak, a harder buzz, a flinch.
		var strain := minf(_overtight / STRIP_TURNS, 1.0)
		_sound(lerpf(200.0, 420.0, strain), 20.0, 0.35, -4.0)
		_buzz(int(lerpf(15.0, 45.0, strain)))
		_hop(lerpf(0.01, 0.04, strain))


## Striker. Returns 0 (clear ring) to 1 (dull thud over the crack).
func strike(at: Vector3) -> float:
	var local := to_local(at)
	var over_crack := Vector2(local.x - CRACK.x, local.z - CRACK.z).length()
	var dullness: float = (1.0 - fused[&"crack"]) * clampf(1.0 - over_crack / 0.8, 0.0, 1.0)
	_sound(lerpf(620.0, 150.0, dullness), lerpf(5.0, 28.0, dullness), dullness * 0.5)
	_buzz(int(lerpf(12.0, 45.0, dullness)))
	_hop(lerpf(0.01, 0.035, dullness))
	# A cracked bed cannot hold the spindle still, so the gear jumps off.
	if gear_seated and fused[&"crack"] < 1.0:
		unseat_gear()
	_gear_velocity += Vector2(randf_range(-1.5, 1.5), 0.0)
	struck.emit(dullness)
	return dullness


## Frost cloth. Chills everything, and wets whatever is still corroded.
func frost(delta: float) -> void:
	for patch in _frost:
		_set_frost(patch, minf(_frost_on(patch) + delta * 1.2, 0.85))
	for spot: StringName in temperature:
		temperature[spot] = lerpf(temperature[spot], 0.0, minf(delta * 3.0, 1.0))
		spread[spot] = lerpf(spread[spot], 0.0, minf(delta * 3.0, 1.0))
	gear_temperature = lerpf(gear_temperature, 0.0, minf(delta * 3.0, 1.0))
	if corrosion > 0.1:
		_set_corrosion(minf(corrosion + delta * 0.15, 1.6))


## Keeps count of how long a tool has been asking for this scar. A mark already
## made is not asked for twice.
func _court(kind: StringName, now: bool, delta: float) -> float:
	if kind in scars:
		_risky_left.erase(kind)
	elif now:
		_risky_left[kind] = GRACE_HOLD
	if not _risky_left.has(kind):
		_risky_for.erase(kind)
		return 0.0
	_risky_for[kind] = _risky_for.get(kind, 0.0) + delta
	return _risky_for[kind]


func _forget_risks(delta: float) -> void:
	for kind: StringName in _risky_left.keys():
		_risky_left[kind] -= delta
		if _risky_left[kind] <= 0.0:
			_risky_left.erase(kind)
			_risky_for.erase(kind)


## The scar a tool is about to leave, or &"" while all is well.
func risk() -> StringName:
	return _risky_left.keys().back() if not _risky_left.is_empty() else &""


## Pick. Slow strokes lift corrosion, fast ones gouge the brass.
func pick(at: Vector3, speed: float, delta: float) -> void:
	if not is_open or gear_seated or to_local(at).distance_to(SPINDLE) > TOUCH_RADIUS:
		return
	var rushed := speed > PICK_SAFE_SPEED and corrosion > NEARLY_CLEAN
	var risky := _court(&"scratched", rushed, delta)
	if rushed and risky >= GRACE:
		_scar(&"scratched", SPINDLE + Vector3(0.05, -0.04, -0.26), self)
	elif rushed or risky > 0.0:
		pass  # A rushing pick skates over the rust, so hurrying gains nothing.
	elif speed > 0.02:
		var before := corrosion
		_set_corrosion(maxf(corrosion - speed * delta * 1.2, 0.0))
		_scrape_feedback(before, speed / PICK_SAFE_SPEED)


## Gritty ticks that turn shrill near the unsafe speed, then a clear ring
## when the last of it comes away.
func _scrape_feedback(before: float, strain: float) -> void:
	if before > 0.05 and corrosion <= 0.05:
		_sound(1570.0, 5.0, 0.0, -6.0)
		_buzz(25)
	elif floorf(before * 12.0) != floorf(corrosion * 12.0):
		_sound(lerpf(400.0, 1800.0, strain * strain), 60.0, 0.6, -12.0)
		_buzz(int(lerpf(4.0, 16.0, strain)))


## Seam iron. Holding still scorches the seam. Too fast never fuses it, and smears
## the heat into the metal around. Either kind of heat can reach the gear.
func iron(at: Vector3, speed: float, delta: float) -> void:
	if not is_open:
		return
	var local := to_local(at)
	var spot := &"crack" if local.distance_to(CRACK) < local.distance_to(CUT) else &"cut"
	if local.distance_to(_spot_position(spot)) > TOUCH_RADIUS:
		return
	if fused[spot] >= 1.0:
		return  # Done. A hand that rubs on past the ring does no harm.
	# A slow rub counts as a steady one. Only holding still, or rushing, does not.
	var steady := speed > CREEP_SPEED and speed <= RUSH_SPEED
	var carried := clampf(speed, SLOW_SPEED, STEADY_SPEED) if steady else speed
	temperature[spot] += IRON_HEAT / (1.0 + carried * 3.0) * delta
	if speed > RUSH_SPEED:
		spread[spot] += IRON_HEAT * 0.6 * delta
	var rushed := speed > RUSH_SPEED
	var hurried := _court(StringName("stained_" + spot), rushed and spread[spot] > SPREAD_WARNING, delta)
	if rushed and spread[spot] > STAIN_TEMP and hurried >= GRACE:
		_stain(spot)
	var still := speed <= CREEP_SPEED
	var idled := _court(StringName("scorched_" + spot), still and temperature[spot] > HEAT_WARNING, delta)
	if still and temperature[spot] > SCORCH_TEMP and idled >= GRACE:
		_scar(StringName("scorched_" + spot), _spot_position(spot), self)
	if temperature[spot] > FUSE_TEMP:
		var before: float = fused[spot]
		fused[spot] = minf(before + (maxf(speed, SLOW_SPEED) if steady else speed) * delta / FUSE_LENGTH[spot], 1.0)
		_refresh_marks(spot)
		if before < 1.0 and fused[spot] >= 1.0:
			_seam_closed(spot)
			return
	_hiss += delta
	if _hiss > 0.12 and temperature[spot] > 80.0:
		_hiss = 0.0
		var danger := heat_danger(spot)
		_sound(lerpf(300.0, 1500.0, danger), 30.0, 0.85, lerpf(-22.0, -8.0, danger))
		_buzz(int(lerpf(3.0, 22.0, danger)))


## 0 = safe, 1 = about to mark the metal, whether from dwelling or rushing.
func heat_danger(spot: StringName) -> float:
	return clampf(maxf(inverse_lerp(240.0, SCORCH_TEMP, temperature[spot]),
			inverse_lerp(70.0, STAIN_TEMP, spread[spot])), 0.0, 1.0)


func seam_position(spot: StringName) -> Vector3:
	return _spot_position(spot)


## True while the lamp is showing this seam.
func is_seam_lit(spot: StringName) -> bool:
	for mark: MeshInstance3D in _marks[spot]:
		if mark.material_override.albedo_color.a > 0.35:
			return true
	return false


func _seam_closed(spot: StringName) -> void:
	_buzz(30)
	if spot == &"crack":
		_sound(780.0, 5.0, 0.0, -6.0)
		return
	# The ship is listening again: a low answer, and a light that never stops.
	_sound(98.0, 2.5, 0.0, -2.0)
	_listener.material_override.emission_enabled = true
	var pulse := create_tween().set_loops()
	pulse.tween_property(_listener.material_override, "emission_energy_multiplier", 1.0, 0.9)
	pulse.tween_property(_listener.material_override, "emission_energy_multiplier", 0.15, 1.6)


func _stain(spot: StringName) -> void:
	var kind := StringName("stained_" + spot)
	if kind in scars:
		return
	scars.append(kind)
	_sound(95.0, 18.0, 0.7)
	_buzz(60)
	scarred.emit(kind)


## Lifts the gear out from under a finger's control rules.
func hold_gear() -> bool:
	if not is_open:
		return false
	gear_seated = false
	_gear_held = true
	if _drop_tween:
		_drop_tween.kill()
	return true


## Lets go of the gear. It seats only on a clean spindle; otherwise it drops.
func release_gear() -> bool:
	if not _gear_held:
		return false
	_gear_held = false
	var above_spindle := Vector2(gear.position.x - SPINDLE.x, gear.position.z - SPINDLE.z)
	if is_open and corrosion <= CLEAN_ENOUGH and above_spindle.length() < 0.25:
		gear_seated = true
		gear.position = SPINDLE
		_sound(1400.0, 30.0, 0.1)
		_buzz(25)
		return true
	unseat_gear()
	return false


func unseat_gear() -> void:
	gear_seated = false
	gear.position.x = clampf(gear.position.x, -0.75, 0.75)
	if _drop_tween:
		_drop_tween.kill()
	_drop_tween = create_tween().set_parallel()
	_drop_tween.tween_property(gear, "position:y", -0.3, 0.2)
	_drop_tween.tween_property(gear, "position:z", -0.48, 0.2)
	_gear_velocity = Vector2(1.5, 0.0)


## Gear's resting lean: a warped one never sits flat again.
func gear_tilt() -> float:
	return 0.14 if &"warped" in scars else 0.0


## A tap on the crank: it runs through the whole tune by itself.
func play() -> void:
	if _playing:
		return
	_playing = true
	_winding = 0.0
	_note = 0
	var complete := true
	for i in TUNE.size():
		var beat := _beat(i)
		create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x + PI / 2, beat)
		if gear_seated:
			create_tween().tween_property(_drum, "rotation:x", _drum.rotation.x - TAU / 8, beat)
			create_tween().tween_property(gear, "rotation:y", gear.rotation.y + PI / 4, beat)
		complete = _strike_note(i) and complete
		await get_tree().create_timer(beat).timeout
		if not is_inside_tree():
			return
	_playing = false
	_finish_tune(complete)


## Winding by hand. The tune follows the finger, holds when it stops, and
## a governor keeps it from racing.
func wind(radians: float) -> void:
	if not _playing:
		_winding = minf(_winding + radians, PI / 2)


func _update_winding(delta: float) -> void:
	if _winding <= 0.0:
		return
	var step := minf(_winding, PI / 2 * delta / (_beat(_note) * 0.8))
	_winding -= step
	_crank.rotation.x += step
	if gear_seated:
		_drum.rotation.x -= step / 2.0
		gear.rotation.y += step / 2.0
	_wound += step
	if _wound < PI / 2:
		return
	_wound -= PI / 2
	_wound_complete = _strike_note(_note) and (_wound_complete or _note == 0)
	_note += 1
	if _note == TUNE.size():
		_note = 0
		_finish_tune(_wound_complete)


## A warped gear limps on every other beat.
func _beat(index: int) -> float:
	return 0.28 + (0.13 if &"warped" in scars and index % 2 == 1 else 0.0)


func _strike_note(index: int) -> bool:
	var mended: bool = fused[&"cut"] >= 1.0
	var sounded := gear_seated and (index != CUT_NOTE or mended)
	if sounded:
		# An unfused bed buzzes.
		_sound(TUNE[index], 4.0, 0.0 if fused[&"crack"] >= 1.0 else 0.25)
		_hop(0.012)
		_pluck(index)
		if mended:
			_pulse(1.0 if index == CUT_NOTE else 0.45, 0.35)
	elif not gear_seated:
		_sound(2200.0, 90.0, 0.8, -18.0)
	note_played.emit(index, sounded)
	return sounded


func _finish_tune(complete: bool) -> void:
	if complete:
		answer()
	tune_finished.emit(complete)


## Something aboard heard: a low note and one long blue pulse.
func answer() -> void:
	_sound(98.0, 2.5, 0.0, -4.0)
	_pulse(1.0, 2.2)


## The listener's blue, leaking under the closed lid and onto the table.
func _pulse(strength: float, fade: float) -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	_set_pulse(strength)
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_pulse, strength, 0.0, fade)


func _set_pulse(strength: float) -> void:
	_seam_glow.visible = strength > 0.01 and not is_open
	_seam_glow.material_override.albedo_color = Color(0.1, 0.75, 1.0) * strength
	_blue.visible = strength > 0.01
	_blue.light_energy = strength * 2.5


## What the owner receives. The ending reads "connected"; no menu ever asks.
func result() -> Dictionary:
	return {
		"item": &"music_box",
		"connected": fused[&"cut"] >= 1.0,
		"works": gear_seated and not is_open,
		"sound_bed": fused[&"crack"] >= 1.0,
		"scars": scars.duplicate(),
	}


# --- Physics -----------------------------------------------------------------

func _update_heat(delta: float) -> void:
	var reaching_gear := 20.0
	for spot: StringName in temperature:
		temperature[spot] = lerpf(temperature[spot], 20.0, minf(COOLING * delta, 1.0))
		var distance := gear.position.distance_to(_spot_position(spot))
		spread[spot] = lerpf(spread[spot], 20.0, minf(COOLING * delta, 1.0))
		reaching_gear = maxf(reaching_gear,
				maxf(temperature[spot], spread[spot]) * exp(-distance * 1.5))
		_show_spread(spot)
		var glow := clampf((temperature[spot] - 120.0) / 240.0, 0.0, 1.0)
		for mark: MeshInstance3D in _marks[spot]:
			var material: StandardMaterial3D = mark.material_override
			material.emission_energy_multiplier = glow * 4.0
	gear_temperature = lerpf(gear_temperature, reaching_gear, minf(1.5 * delta, 1.0))
	if gear_temperature > WARP_TEMP and not &"warped" in scars:
		scars.append(&"warped")
		gear.scale = Vector3(1.12, 0.8, 0.9)
		gear.rotation.z = 0.14
		scarred.emit(&"warped")


	# The tooth is sprung: a half-mended cut pulls open again as it cools.
	if fused[&"cut"] < 1.0 and temperature[&"cut"] < FUSE_TEMP * 0.6:
		fused[&"cut"] = maxf(fused[&"cut"] - delta * 0.5, 0.0)


## A red flush while heat is spreading, and blue-violet oxide if it stayed.
func _show_spread(spot: StringName) -> void:
	var flush := clampf(inverse_lerp(40.0, STAIN_TEMP, spread[spot]), 0.0, 1.0)
	var stained := StringName("stained_" + spot) in scars
	var material: StandardMaterial3D = _tints[spot].material_override
	material.albedo_color = Color(0.9, 0.25, 0.08, flush * 0.6)
	if stained:
		material.albedo_color = Color(0.24, 0.16, 0.5).lerp(Color(0.9, 0.25, 0.08), flush * 0.5)
		material.albedo_color.a = 0.8
	_tints[spot].visible = material.albedo_color.a > 0.01


## The listener behind the cut still draws power, so frost clears there first.
func _update_frost(delta: float) -> void:
	for patch in _frost:
		if patch.visible:
			var distance := Vector2(patch.position.x - CUT.x, patch.position.z - CUT.z).length()
			var melt := 0.07 + 0.6 * exp(-distance * 5.0)
			_set_frost(patch, _frost_on(patch) - melt * delta)


# Frost lives in material alpha: the Compatibility renderer ignores
# GeometryInstance3D.transparency.
func _frost_on(patch: MeshInstance3D) -> float:
	return patch.material_override.albedo_color.a


func _set_frost(patch: MeshInstance3D, amount: float) -> void:
	patch.material_override.albedo_color.a = maxf(amount, 0.0)
	patch.visible = amount > 0.0


## A loose gear slides along the back of the case and knocks on the walls.
func _slide_gear(delta: float) -> void:
	if gear_seated or _gear_held:
		return
	var pull := global_basis.inverse() * Vector3.DOWN
	_gear_velocity.x += (pull.x * 9.0 - _yaw_speed * 1.5) * delta
	_gear_velocity.x *= 1.0 - minf(1.2 * delta, 1.0)
	gear.position.x += _gear_velocity.x * delta
	gear.rotation.y -= _gear_velocity.x * delta * 4.0
	if absf(gear.position.x) > 0.75:
		gear.position.x = clampf(gear.position.x, -0.75, 0.75)
		var impact := absf(_gear_velocity.x)
		_gear_velocity.x *= -0.35
		if impact > 0.35:
			var strength := clampf(impact / 3.0, 0.1, 1.0)
			_sound(1700.0, 60.0, 0.5, lerpf(-16.0, -2.0, strength))
			_buzz(int(8 + strength * 20))
			_hop(0.02 * strength)
			rattled.emit(strength)


func _spot_position(spot: StringName) -> Vector3:
	return CRACK if spot == &"crack" else CUT


func _set_corrosion(value: float) -> void:
	corrosion = value
	_rust.visible = corrosion > 0.05
	_rust.scale = Vector3.ONE * lerpf(0.45, 1.0, minf(corrosion, 1.6))


func _refresh_marks(spot: StringName) -> void:
	# The seam closes along its length, leaving a faint bright line.
	var marks: Array = _marks[spot]
	for i in marks.size():
		if fused[spot] >= float(i + 1) / marks.size():
			marks[i].material_override.albedo_color = Color(0.85, 0.66, 0.36)
			marks[i].scale.z = 0.5


func _scar(kind: StringName, at: Vector3, parent: Node3D) -> void:
	if kind in scars:
		return
	scars.append(kind)
	var mark := _box(parent, Vector3(0.24, 0.012, 0.035),
			at - (parent.position if parent == _lid else Vector3.ZERO), Color(0.04, 0.03, 0.03))
	mark.rotation.y = 0.5
	if kind.begins_with("scorched"):
		mark.scale = Vector3(1.3, 1.0, 5.0)
		# Soot, not a lid: the seam under it can still be seen and fused.
		mark.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mark.material_override.albedo_color.a = 0.65
		mark.material_override.render_priority = -1
	_sound(95.0, 18.0, 0.7)
	_buzz(60)
	scarred.emit(kind)


# --- Feedback: every sound also moves something, so it reads with sound off --

func _hop(height: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "position:y", height, 0.03)
	tween.tween_property(self, "position:y", 0.0, 0.09)


func _pluck(index: int) -> void:
	var tooth := _teeth[index]
	tooth.rotation.x = -0.25
	create_tween().tween_property(tooth, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC)


func _buzz(milliseconds: int) -> void:
	Input.vibrate_handheld(milliseconds)


func _sound(frequency: float, decay: float, noise: float, volume := 0.0) -> void:
	_tones.play(frequency, decay, noise, volume)


# --- Construction from primitives, to be swapped for real art later ----------

func _lid_rest() -> Vector3:
	return Vector3(0.0, 0.44, 0.0)


func _move_lid() -> void:
	if _lid_tween:
		_lid_tween.kill()
	_lid_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_parallel()
	var target := Vector3(0.0, 0.76, -1.36) if is_open else _lid_rest()
	_lid_tween.tween_property(_lid, "position", target, 0.6)
	# Propped on the back wall, face toward you, so its screw stays in reach.
	_lid_tween.tween_property(_lid, "rotation:x", 0.5 if is_open else 0.0, 0.6)
	# Let a low lamp reach the bed of an open box instead of hitting the walls.
	for wall in _walls:
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_open \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if is_open:
		opened.emit()
	else:
		closed.emit()


func _build() -> void:
	var wood := Color(0.34, 0.17, 0.09)
	var brass := Color(0.72, 0.52, 0.24)
	var steel := Color(0.62, 0.65, 0.68)
	var dark := Color(0.02, 0.015, 0.015)

	# Case
	_box(self, Vector3(2.0, 0.08, 1.4), Vector3(0, -0.42, 0), wood)
	_walls.append(_box(self, Vector3(2.0, 0.8, 0.08), Vector3(0, 0.0, 0.66), wood))
	_walls.append(_box(self, Vector3(2.0, 0.8, 0.08), Vector3(0, 0.0, -0.66), wood))
	_walls.append(_box(self, Vector3(0.08, 0.8, 1.24), Vector3(0.96, 0.0, 0), wood))
	_walls.append(_box(self, Vector3(0.08, 0.8, 1.24), Vector3(-0.96, 0.0, 0), wood))
	_box(self, Vector3(1.84, 0.03, 1.24), Vector3(0, -0.365, 0), brass * 0.7, 0.6)

	# Lid, with a fresh bright screw slot and a pry mark beside it
	_lid = Node3D.new()
	_lid.position = _lid_rest()
	add_child(_lid)
	_box(_lid, Vector3(2.08, 0.08, 1.48), Vector3.ZERO, wood * 1.15)
	_screw = Node3D.new()
	_screw.position = SCREW - _lid_rest()
	_lid.add_child(_screw)
	_cylinder(_screw, 0.09, 0.04, Vector3.ZERO, brass * 0.8, 0.8)
	_box(_screw, Vector3(0.15, 0.01, 0.025), Vector3(0, 0.022, 0), Color(1.0, 0.95, 0.8), 0.2)
	for i in 3:
		var pry := _box(_lid, Vector3(0.2 - i * 0.05, 0.014, 0.012),
				Vector3(0.2 + i * 0.03, 0.045, 0.06 + 0.46 + i * 0.035), wood * 1.9)
		pry.rotation.y = 0.35
		pry.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pry_marks.append(pry)
	for x in 7:
		for z in 5:
			var patch := _box(_lid, Vector3(0.28, 0.012, 0.27),
					Vector3((x - 3) * 0.285, 0.05, (z - 2) * 0.28), Color(0.85, 0.93, 1.0))
			patch.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_set_frost(patch, 0.0)
			_frost.append(patch)

	# Crank, its knob polished pale by a thumb
	_crank = Node3D.new()
	_crank.position = Vector3(1.0, 0.0, 0.0)
	add_child(_crank)
	var shaft := _cylinder(_crank, 0.035, 0.3, Vector3(0.12, 0, 0), brass, 0.8)
	shaft.rotation.z = PI / 2
	_box(_crank, Vector3(0.05, 0.34, 0.07), Vector3(0.25, 0.14, 0), brass, 0.8)
	var knob := _cylinder(_crank, 0.06, 0.2, Vector3(0.36, 0.28, 0), Color(1.0, 0.86, 0.55), 0.5)
	knob.rotation.z = PI / 2

	# Drum and comb
	_drum = Node3D.new()
	_drum.position = Vector3(0.15, -0.14, -0.16)
	add_child(_drum)
	var barrel := _cylinder(_drum, 0.17, 1.25, Vector3.ZERO, brass, 0.8)
	barrel.rotation.z = PI / 2
	for i in TUNE.size():
		var angle := TAU * i / TUNE.size()
		_box(_drum, Vector3(0.03, 0.03, 0.03),
				Vector3(_tooth_x(i), cos(angle) * 0.18, sin(angle) * 0.18) - Vector3(0.15, 0, 0), steel, 0.7)
		var tooth := _box(self, Vector3(0.1, 0.025, 0.26), Vector3(_tooth_x(i), -0.15, 0.14), steel, 0.7)
		_teeth.append(tooth)
	_box(self, Vector3(1.1, 0.2, 0.12), Vector3(0.28, -0.24, 0.3), steel * 0.7, 0.7)

	# Spindle, corrosion, and the gear that fell off it
	_cylinder(self, 0.05, 0.16, SPINDLE, steel, 0.7)
	var outline := _cylinder(self, 0.21, 0.006, Vector3(SPINDLE.x, -0.347, SPINDLE.z), brass * 1.1, 0.7)
	outline.name = "CleanOutline"
	_rust = _cylinder(self, 0.11, 0.17, SPINDLE, Color(0.16, 0.5, 0.52))
	gear = Node3D.new()
	gear.position = Vector3(0.3, -0.3, -0.48)
	add_child(gear)
	var amber := Color(0.85, 0.45, 0.12)
	_cylinder(gear, 0.16, 0.06, Vector3.ZERO, amber)
	_cylinder(gear, 0.05, 0.07, Vector3.ZERO, dark)
	for i in 10:
		var cog := _box(gear, Vector3(0.05, 0.06, 0.07), Vector3.ZERO, amber)
		cog.basis = Basis(Vector3.UP, TAU * i / 10)
		cog.position = cog.basis.z * 0.175

	# The bed crack: jagged, accidental
	for i in 6:
		var piece := _box(self, Vector3(0.11, 0.008, 0.022),
				CRACK + Vector3(-0.2 + i * 0.08, 0.0, 0.035 * (1 if i % 2 else -1)), dark)
		piece.rotation.y = 0.7 if i % 2 else -0.7
		_marks[&"crack"].append(piece)
	# The hairline: tiny, straight, deliberate
	_marks[&"cut"].append(_box(self, Vector3(0.1, 0.006, 0.01), CUT - Vector3(0, 0.005, 0), dark))
	# Metal around each seam, invisible until heat spreads into it
	_tints[&"crack"] = _cylinder(self, 0.19, 0.004, CRACK - Vector3(0, 0.0025, 0), brass)
	_tints[&"crack"].scale.x = 1.7
	_tints[&"cut"] = _box(self, Vector3(0.1, 0.004, 0.25), CUT - Vector3(0, 0.0065, 0.02), steel)
	for tint: MeshInstance3D in _tints.values():
		tint.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.material_override.render_priority = -1
		tint.visible = false
	# The listener: a dull bead on the comb until the cut is mended
	_listener = _box(self, Vector3(0.05, 0.02, 0.05), Vector3(CUT.x, -0.135, 0.31), steel * 0.5)
	_listener.material_override.emission = Color(0.0, 0.65, 0.75)
	# Light that escapes around a closed lid when the listener answers
	_seam_glow = _box(self, Vector3(2.02, 0.03, 1.42), Vector3(0, 0.383, 0), dark)
	_seam_glow.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seam_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blue = OmniLight3D.new()
	_blue.light_color = Color(0.1, 0.7, 1.0)
	_blue.omni_range = 4.0
	_blue.position.y = 0.2
	add_child(_blue)
	_set_pulse(0.0)
	for spot: StringName in _marks:
		for mark: MeshInstance3D in _marks[spot]:
			mark.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mark.material_override.emission_enabled = true
			mark.material_override.emission = Color(1.0, 0.35, 0.08)
			mark.material_override.emission_energy_multiplier = 0.0


func _tooth_x(index: int) -> float:
	return CUT.x + (index - CUT_NOTE) * 0.13


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color, metal := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _place(parent, mesh, at, color, metal)


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3,
		color: Color, metal := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	return _place(parent, mesh, at, color, metal)


func _place(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, metal: float) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 1.0)
	material.metallic = metal * 0.5
	material.roughness = 0.75 - metal * 0.4
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
