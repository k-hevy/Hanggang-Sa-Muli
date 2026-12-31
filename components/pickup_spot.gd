class_name PickupSpot
extends Interactable
## A small thing lying around a house: it settles on whatever is under (x, z) and glints.
## Make one with PickupSpot.make(), add it to the scene, and connect `interacted`.

var model_path := ""          ## empty = a folded note
var size := 0.3               ## longest side, in metres
var spot := Vector2.ZERO


static func make(node_name: String, prompt: String, model: String, at: Vector2) -> PickupSpot:
	var pickup := PickupSpot.new()
	pickup.name = node_name
	pickup.prompt_text = prompt
	pickup.model_path = model
	pickup.spot = at
	return pickup


func _ready() -> void:
	position = Vector3(spot.x, 0.1, spot.y)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.45, 0.4, 0.45)
	shape.position.y = 0.15
	add_child(shape)
	add_child(_look())
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.5)
	light.light_energy = 0.7
	light.omni_range = 0.8
	light.position.y = 0.3
	add_child(light)
	_settle()


func _look() -> Node3D:
	if model_path == "":
		var paper := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = Vector3(0.22, 0.01, 0.16)
		var cream := StandardMaterial3D.new()
		cream.albedo_color = Color(0.95, 0.9, 0.75)
		cream.emission_enabled = true
		cream.emission = Color(0.4, 0.35, 0.2)
		sheet.material = cream
		paper.mesh = sheet
		paper.position.y = 0.01
		return paper
	var holder := Node3D.new()
	var model: Node3D = (load(model_path) as PackedScene).instantiate()
	holder.add_child(model)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != holder:
			at = node.transform * at
			node = node.get_parent()
		var part := at * mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	var shrink := size / maxf(bounds.get_longest_axis_size(), 0.001)
	holder.scale = Vector3.ONE * shrink
	holder.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * shrink
	return holder


## Rest on the floor or the furniture under the spot.
func _settle() -> void:
	for i in 2:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var from := Vector3(spot.x, 1.3, spot.y)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.0)
	ray.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		global_position = hit.position
