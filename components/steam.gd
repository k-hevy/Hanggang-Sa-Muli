class_name Steam
extends CPUParticles3D
## Soft rising steam. Place it just above a pot.


func _ready() -> void:
	var puff := SphereMesh.new()
	puff.radius = 0.04
	puff.height = 0.08
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	puff.material = look
	mesh = puff
	amount = 14
	lifetime = 2.0
	direction = Vector3.UP
	spread = 12.0
	gravity = Vector3(0, 0.05, 0)
	initial_velocity_min = 0.15
	initial_velocity_max = 0.25
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.25))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	color_ramp = fade
