class_name Figure
extends Node3D
## A person, in primitives until there is real art.

@export var coat := Color(0.3, 0.35, 0.4)
@export var hair := Color(0.12, 0.08, 0.06)


func _ready() -> void:
	var body := CapsuleMesh.new()
	body.radius = 0.42
	body.height = 1.7
	_part(body, Vector3(0, 0, 0), coat)
	_part(_ball(0.3), Vector3(0, 1.1, 0), Color(0.62, 0.42, 0.3))
	_part(_ball(0.33), Vector3(0, 1.18, -0.08), hair)
	for side: float in [-1.0, 1.0]:
		_part(_ball(0.035), Vector3(side * 0.1, 1.1, 0.29), Color(0.02, 0.02, 0.02))


## A nod, so it is clear who is speaking with the sound off.
func nod() -> void:
	var tween := create_tween()
	for i in 2:
		tween.tween_property(self, "rotation:x", 0.09, 0.12)
		tween.tween_property(self, "rotation:x", 0.0, 0.16)


func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


func _part(mesh: Mesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.emission_enabled = true
	material.emission = color * 0.12
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
