extends RefCounted
## All the sparkly things, made in code so there are no textures to import.
##   burst(parent, where)   a pop of sparks and a flash of light
##   shower(tree)           sparkles raining down the screen
##   glitter(thing)         a soft twinkle that stays around an object

const COLOURS: Array[Color] = [Color(1.0, 0.82, 0.35), Color(1.0, 0.95, 0.75),
		Color(1.0, 0.45, 0.35), Color(0.55, 1.0, 0.55)]

static var _star: Texture2D


## A little four-pointed star with a soft glow.
static func star() -> Texture2D:
	if _star == null:
		var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for x in 32:
			for y in 32:
				var p := Vector2(x - 15.5, y - 15.5) / 15.5
				var glow := pow(clampf(1.0 - p.length(), 0.0, 1.0), 2.0)
				var rays := clampf(1.0 - (absf(p.x * p.y) * 14.0 + p.length()), 0.0, 1.0)
				image.set_pixel(x, y, Color(1, 1, 1, clampf(glow + rays * 1.6, 0.0, 1.0)))
		_star = ImageTexture.create_from_image(image)
	return _star


## A glowing, always-facing-you square showing the star.
static func quad(size: float, billboard: BaseMaterial3D.BillboardMode) -> QuadMesh:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = billboard
	look.billboard_keep_scale = true
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = star()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	mesh.material = look
	return mesh


static func _colour_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	ramp.colors = PackedColorArray(COLOURS)
	return ramp


static func _twinkle() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


static func burst(parent: Node, where: Vector3) -> void:
	var sparks := CPUParticles3D.new()
	sparks.mesh = quad(0.09, BaseMaterial3D.BILLBOARD_PARTICLES)
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.amount = 70
	sparks.lifetime = 1.4
	sparks.direction = Vector3.UP
	sparks.spread = 110.0
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 2.2
	sparks.gravity = Vector3(0, -2.4, 0)
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.2
	sparks.scale_amount_curve = _twinkle()
	sparks.color_initial_ramp = _colour_ramp()
	parent.add_child(sparks)
	sparks.global_position = where
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)

	var flash := OmniLight3D.new()
	flash.light_color = COLOURS[0]
	flash.omni_range = 3.5
	flash.light_energy = 0.0
	parent.add_child(flash)
	flash.global_position = where + Vector3.UP * 0.3
	var tween := flash.create_tween()
	tween.tween_property(flash, "light_energy", 2.0, 0.15)
	tween.tween_property(flash, "light_energy", 0.0, 1.3)
	tween.tween_callback(flash.queue_free)


static func shower(tree: SceneTree) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	var size := tree.root.get_visible_rect().size
	var rain := CPUParticles2D.new()
	rain.texture = star()
	rain.position = Vector2(size.x / 2.0, -20.0)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(size.x / 2.0, 10.0)
	rain.one_shot = true
	rain.explosiveness = 0.6
	rain.amount = 90
	rain.lifetime = 2.8
	rain.direction = Vector2.DOWN
	rain.spread = 25.0
	rain.initial_velocity_min = 80.0
	rain.initial_velocity_max = 260.0
	rain.gravity = Vector2(0, 180)
	rain.scale_amount_min = 0.3
	rain.scale_amount_max = 0.9
	rain.color_initial_ramp = _colour_ramp()
	layer.add_child(rain)
	tree.root.add_child(layer)
	rain.emitting = true
	tree.create_timer(4.5).timeout.connect(layer.queue_free)


static func glitter(thing: Node3D) -> void:
	if not thing.is_inside_tree() or thing.has_node("Glitter"):
		return
	var bounds := AABB(thing.global_position, Vector3.ZERO)
	var found := false
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree():
			continue
		var part := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(part) if found else part
		found = true

	var dust := CPUParticles3D.new()
	dust.name = "Glitter"
	dust.mesh = quad(0.08, BaseMaterial3D.BILLBOARD_PARTICLES)
	dust.amount = 18
	dust.lifetime = 1.6
	dust.preprocess = 1.6
	dust.randomness = 1.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = (bounds.size / 2.0).clamp(Vector3.ONE * 0.15, Vector3.ONE * 0.9) + Vector3.ONE * 0.06
	dust.direction = Vector3.UP
	dust.spread = 30.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.1
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.1
	dust.scale_amount_curve = _twinkle()
	dust.color_initial_ramp = _colour_ramp()
	thing.add_child(dust)
	dust.global_transform = Transform3D(Basis(), bounds.get_center())
