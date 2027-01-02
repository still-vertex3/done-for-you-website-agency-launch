class_name NightLamp
extends MusicBox
## Bed nine's night lamp, from the noodle counter. It is built on the music box:
## the same handling, screw, heat, scars and sound, with its faults where the
## tools already reach, so every tool works on it unchanged.
##
## A film too thin to see joins two wires, and runs hot. Frost wets it green, and
## melts first above it. Once the lamp burns steady, its own light shows the cut.
## Clean order: frost > open > pick the film > fuse the copper > close.
##
## It has no crank. Closing it is the test, and tune_finished says the light holds.

const GLOBE := Vector3(0.0, 0.56, -0.14)    ## In the lid's space.
const GLOBE_RADIUS := 0.48
const WARM := Color(1.0, 0.72, 0.38)
const BLUE := Color(0.1, 0.7, 1.0)

const CHILL := 0.6              ## Frost laid per second under the cloth.
const THAW := 0.05              ## Frost lost per second where nothing is warm.
const SHORT_HEAT := 0.9         ## Lost on top of that, right above the short.
const WHITE := 0.8              ## Enough frost to show a warm place.

const FROST := "
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform vec3 offset;            // From the mesh to the lamp.
uniform float cold;             // Frost laid, 0 to 1.
uniform float melting;          // Seconds of thaw, times the heat of the short.
uniform float listening;        // The same, for the listener behind the cut.
varying vec3 at;

float speck(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.55);
}

float crystals(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(cell), speck(cell + vec2(1, 0)), f.x),
			mix(speck(cell + vec2(0, 1)), speck(cell + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX + offset;
	VERTEX += NORMAL * 0.004;
}

void fragment() {
	// The short, and the wire it heats, make a streak. The listener is a dot.
	vec2 start = vec2(-0.65, 0.35);
	vec2 wire = vec2(0.6, 0.06);
	float along = clamp(dot(at.xz - start, wire) / dot(wire, wire), 0.0, 1.0);
	float streak = length((at.xz - start - wire * along) * vec2(1.0, 0.65)) / 0.17;
	float bead = distance(at.xz, vec2(0.6, 0.16)) / 0.1;
	float rime = cold - melting * exp(-streak * streak) * (1.0 - 0.6 * along)
			- listening * exp(-bead * bead);
	vec2 p = vec2(at.x + at.z * 0.7, at.y + at.z * 0.7);
	rime += (crystals(p * 14.0) + crystals(p * 41.0) - 1.0) * 0.14 * cold;
	ALBEDO = vec3(0.84, 0.92, 1.0);
	EMISSION = vec3(0.03, 0.05, 0.07);
	ROUGHNESS = 1.0;
	ALPHA = smoothstep(0.05, 0.7, rime) * 0.94;
}
"

var found := false              ## Frost has shown where the short is.
var steady := false             ## Both faults mended. It never flickers again.

## White enough to let go of the cloth and watch.
var frosted: bool:
	get: return _cold >= WHITE

var _cold := 0.0
var _thawing := 0.0             ## Seconds since the cloth came off.
var _pressed := 0.0
var _skins: Array[ShaderMaterial] = []
var _clock := 0.0
var _level := 1.0
var _dipped := false
var _blue_share := 0.0
var _holds := false
var _glass: StandardMaterial3D
var _glow: OmniLight3D
var _halo: StandardMaterial3D


func _physics_process(delta: float) -> void:
	super(delta)
	if not steady and corrosion <= 0.05 and fused[&"crack"] >= 1.0:
		_burn_steady()
	_flicker(delta)
	var holds: bool = result().works
	if holds and not _holds:
		_finish_tune(fused[&"cut"] >= 1.0)
	_holds = holds


# --- Tool contact, where a lamp differs from a music box ---------------------

## Hand lamp. The night lamp lights its own insides: the cracked copper always,
## and the cut once it burns steady. Before that the cut takes a low light.
func rake(light: Vector3) -> void:
	super(light)
	for mark: MeshInstance3D in _marks[&"crack"]:
		mark.material_override.albedo_color.a = 1.0
	if steady:
		for mark: MeshInstance3D in _marks[&"cut"]:
			mark.material_override.albedo_color.a = 1.0


## Chalk, cloth, and what hides what: the same shapes, and the globe.
func surface_at(from: Vector3, direction: Vector3) -> Dictionary:
	var best := super(from, direction)
	var hit := Geometry3D.segment_intersects_sphere(_lid.to_local(from),
			_lid.to_local(from + direction * 20.0), GLOBE, GLOBE_RADIUS)
	if hit.is_empty() or (not best.is_empty()
			and from.distance_to(best.parent.to_global(best.point))
			< from.distance_to(_lid.to_global(hit[0]))):
		return best
	var half := Vector3.ONE * GLOBE_RADIUS
	return {"point": hit[0], "normal": hit[1], "parent": _lid, "shape": AABB(GLOBE - half, half * 2.0)}


## Frost cloth. Lays frost over everything. Holding on soaks the film, so there
## is more of it to scrape.
func frost(delta: float) -> void:
	super(delta)
	var was_white := frosted
	_cold = minf(_cold + CHILL * delta, 1.0)
	_thawing = lerpf(_thawing, 0.0, minf(delta * 8.0, 1.0))
	_pressed = 0.15
	_hiss += delta
	if frosted and not was_white:
		_sound(2090.0, 9.0, 0.0, -10.0)
		_buzz(25)
	elif _hiss > 0.13:
		_hiss = 0.0
		_sound(lerpf(2200.0, 3600.0, _cold), 60.0, 0.9, -20.0)
		_buzz(5)


## Pick. Nothing to scrape until the frost has shown it.
func pick(at: Vector3, speed: float, delta: float) -> void:
	if found:
		super(at, speed, delta)


func crank_distance(_screen_position: Vector2) -> float:
	return INF


func result() -> Dictionary:
	var lamp := super()
	lamp.item = &"night_lamp"
	lamp.works = steady and not is_open
	return lamp


# --- What the lamp does by itself --------------------------------------------

func _update_frost(delta: float) -> void:
	if _cold <= 0.0:
		return
	_pressed -= delta
	var shorting := corrosion > 0.05
	if _pressed <= 0.0:
		_thawing += delta
		_cold = maxf(_cold - THAW * delta, 0.0)
		if shorting and not found and _cold > 0.35 and _thawing * SHORT_HEAT > _cold:
			_find_short()
	for skin in _skins:
		skin.set_shader_parameter(&"cold", _cold)
		skin.set_shader_parameter(&"melting", _thawing * SHORT_HEAT if shorting else 0.0)
		skin.set_shader_parameter(&"listening", _thawing * 0.25)


func _find_short() -> void:
	found = true
	_set_corrosion(corrosion)
	_sound(1200.0, 10.0, 0.9, -12.0)
	_buzz(20)


func _set_corrosion(value: float) -> void:
	super(value)
	_rust.visible = _rust.visible and found


func _burn_steady() -> void:
	steady = true
	# Empty hands: what to do about the cut is a choice, not the next stroke.
	get_tree().call_group(&"hand_tools", &"put_down")
	var bloom := create_tween()
	bloom.tween_property(self, "_level", 1.7, 0.25)
	bloom.tween_property(self, "_level", 1.25, 1.2).set_trans(Tween.TRANS_SINE)
	for i in 3:
		_sound(TUNE[i], 4.0, 0.0, -10.0)
		await get_tree().create_timer(0.14).timeout


## Mostly steady, sometimes a dip, as at the counter. It never goes fully dark.
## Once the short is wet, each dip crackles.
func _flicker(delta: float) -> void:
	_clock += delta
	var dip := not steady and (fposmod(_clock * 1.3, 2.1) < 0.12 or fposmod(_clock * 1.7, 3.7) < 0.22)
	if dip and not _dipped and found:
		_sound(1900.0, 90.0, 0.9, -24.0)
	_dipped = dip
	var level := _level * (0.25 if dip else 1.0)
	var color := WARM.lerp(BLUE, _blue_share)
	_glass.emission = color
	_glass.emission_energy_multiplier = level * 0.9
	_glow.light_color = color
	_glow.light_energy = level * 1.3
	_halo.albedo_color = color * level * 0.4


func _seam_closed(spot: StringName) -> void:
	super(spot)
	if spot == &"cut":
		_pulse(1.0, 1.6)


## The listener's blue fills the globe.
func _set_pulse(strength: float) -> void:
	_blue_share = strength


func _slide_gear(_delta: float) -> void:
	pass


# --- Construction from primitives, to be swapped for real art later ----------

func _build() -> void:
	var enamel := Color(0.36, 0.43, 0.39)
	var brass := Color(0.72, 0.52, 0.24)
	var copper := Color(0.75, 0.34, 0.16)
	var steel := Color(0.62, 0.65, 0.68)
	var dark := Color(0.02, 0.015, 0.015)

	# Base, the size of the music box
	_box(self, Vector3(2.0, 0.08, 1.4), Vector3(0, -0.42, 0), enamel)
	for side: float in [-1.0, 1.0]:
		_walls.append(_box(self, Vector3(2.0, 0.8, 0.08), Vector3(0, 0, side * 0.66), enamel))
		_walls.append(_box(self, Vector3(0.08, 0.8, 1.24), Vector3(side * 0.96, 0, 0), enamel))
		for end: float in [-1.0, 1.0]:
			_cylinder(self, 0.055, 0.86, Vector3(side * 0.98, -0.04, end * 0.68), brass, 0.8)
	var bed := _box(self, Vector3(1.84, 0.03, 1.24), Vector3(0, -0.365, 0), Color(0.12, 0.1, 0.09))
	var bed_number := Label3D.new()
	bed_number.font = preload("res://fonts/PatrickHand-Regular.ttf")
	bed_number.text = "9"
	bed_number.font_size = 96
	bed_number.pixel_size = 0.005
	bed_number.outline_size = 0
	bed_number.shaded = true
	bed_number.modulate = Color(0.9, 0.86, 0.74)
	bed_number.position = Vector3(-0.7, 0.02, 0.702)
	add_child(bed_number)

	# Lid, its screw, and the globe that lifts off with it
	_lid = Node3D.new()
	_lid.position = _lid_rest()
	add_child(_lid)
	var plate := _box(_lid, Vector3(2.08, 0.08, 1.48), Vector3.ZERO, enamel * 1.15)
	_screw = Node3D.new()
	_screw.position = SCREW - _lid_rest()
	_lid.add_child(_screw)
	_cylinder(_screw, 0.09, 0.04, Vector3.ZERO, brass * 0.8, 0.8)
	_box(_screw, Vector3(0.15, 0.01, 0.025), Vector3(0, 0.022, 0), Color(1.0, 0.95, 0.8), 0.2)
	_cylinder(_lid, 0.34, 0.1, Vector3(GLOBE.x, 0.08, GLOBE.z), brass, 0.8)
	gear = Node3D.new()         # What stray heat could warp. Up here, none reaches it.
	gear.position = GLOBE
	_lid.add_child(gear)
	var globe := SphereMesh.new()
	globe.radius = GLOBE_RADIUS
	globe.height = GLOBE_RADIUS * 2.0
	_glass = _place(gear, globe, Vector3.ZERO, Color(0.35, 0.27, 0.16), 0.0).material_override
	_glass.emission_enabled = true
	_glow = OmniLight3D.new()
	_glow.omni_range = 4.5
	gear.add_child(_glow)
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var air := QuadMesh.new()
	air.size = Vector2.ONE * GLOBE_RADIUS * 4.2
	_halo = _place(gear, air, Vector3.ZERO, WARM, 0.0).material_override
	_halo.albedo_texture = fade
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	# Power cell, and the steel block that hides the listener
	var cell := _cylinder(self, 0.17, 1.25, Vector3(0.15, -0.14, -0.16), Color(0.16, 0.15, 0.17), 0.4)
	cell.rotation.z = PI / 2
	for side: float in [-1.0, 1.0]:
		var cap := _cylinder(self, 0.175, 0.1, Vector3(0.15 + side * 0.58, -0.14, -0.16), brass, 0.8)
		cap.rotation.z = PI / 2
	var block := _box(self, Vector3(1.18, 0.2, 0.35), Vector3(0.32, -0.2375, 0.185), steel * 0.7, 0.7)
	_listener = _box(self, Vector3(0.05, 0.02, 0.05), Vector3(CUT.x, -0.13, 0.31), steel * 0.3)
	_listener.material_override.emission = Color(0.0, 0.65, 0.75)

	# Two wires that must never touch: one ends at a post, one is a copper strip
	_box(self, Vector3(0.1, 0.004, 0.9), Vector3(SPINDLE.x, -0.349, -0.1), copper, 0.6)
	_cylinder(self, 0.05, 0.16, SPINDLE, brass, 0.7)
	_box(self, Vector3(1.44, 0.004, 0.17), Vector3(0.18, -0.349, 0.42), copper, 0.6)
	_rust = _cylinder(self, 0.11, 0.17, SPINDLE, Color(0.16, 0.5, 0.52))
	var bridge := _cylinder(_rust, 0.1, 0.07, Vector3(0.13, -0.05, 0.05), Color(0.16, 0.5, 0.52))
	bridge.scale.x = 1.5
	_rust.visible = false

	# The strip has cracked in the heat: jagged. The cut is straight, and no accident
	for i in 6:
		var piece := _box(self, Vector3(0.11, 0.008, 0.022),
				CRACK + Vector3(-0.2 + i * 0.08, 0.0, 0.035 * (1 if i % 2 else -1)), dark)
		piece.rotation.y = 0.7 if i % 2 else -0.7
		_marks[&"crack"].append(piece)
	_marks[&"cut"].append(_box(self, Vector3(0.1, 0.006, 0.01), CUT - Vector3(0, 0.005, 0), dark))
	_tints[&"crack"] = _cylinder(self, 0.19, 0.004, CRACK - Vector3(0, 0.0025, 0), copper)
	_tints[&"crack"].scale.x = 1.7
	_tints[&"cut"] = _box(self, Vector3(0.1, 0.004, 0.25), CUT - Vector3(0, 0.0065, 0.02), steel)
	for tint: MeshInstance3D in _tints.values():
		tint.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.material_override.render_priority = -1
		tint.visible = false
	for spot: StringName in _marks:
		for mark: MeshInstance3D in _marks[spot]:
			mark.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mark.material_override.emission_enabled = true
			mark.material_override.emission = Color(1.0, 0.35, 0.08)
			mark.material_override.emission_energy_multiplier = 0.0

	var shader := Shader.new()
	shader.code = FROST
	for part: MeshInstance3D in _walls + [plate, bed, cell, block]:
		var skin := ShaderMaterial.new()
		skin.shader = shader
		skin.render_priority = 1
		skin.set_shader_parameter(&"offset", part.position)
		part.material_overlay = skin
		_skins.append(skin)
