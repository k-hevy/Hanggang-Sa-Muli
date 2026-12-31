class_name Puff
extends CPUParticles3D
## A quick cloud of smoke that hides the moment something appears, changes or goes away.
## Call Puff.over(thing) - it sizes itself to the thing and frees itself afterwards.


static func over(thing: Node3D) -> void:
	if not thing.is_inside_tree():
		return
	var bounds := AABB(thing.global_position, Vector3.ZERO)
	var found := false
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var part := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(part) if found else part
		found = true
	var puff := Puff.new()
	puff._size = clampf(bounds.size.length() * 0.5, 0.2, 0.9)
	thing.get_tree().current_scene.add_child(puff)
	puff.global_position = bounds.get_center()


var _size := 0.4


func _ready() -> void:
	var ball := SphereMesh.new()
	ball.radius = _size * 0.35
	ball.height = _size * 0.7
	ball.radial_segments = 8
	ball.rings = 4
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	ball.material = look
	mesh = ball

	one_shot = true
	explosiveness = 0.95
	amount = 24
	lifetime = 0.9
	emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emission_sphere_radius = _size * 0.6
	direction = Vector3.UP
	spread = 180.0
	gravity = Vector3(0, 0.4, 0)
	initial_velocity_min = 0.1
	initial_velocity_max = 0.5
	scale_amount_min = 0.6
	scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(0.85, 0.83, 0.8, 0.75))
	fade.set_color(1, Color(0.85, 0.83, 0.8, 0.0))
	color_ramp = fade
	emitting = true
	finished.connect(queue_free)
