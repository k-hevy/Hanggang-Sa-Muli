class_name Surface
## Rests a prop on whatever visible mesh is under it (table, counter, bed), else the floor.


static func drop(prop: Node3D) -> void:
	if not prop.is_inside_tree():
		return
	var scene := prop.get_tree().current_scene
	var from := prop.global_position + Vector3.UP * 0.35
	var best := 0.0
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or prop.is_ancestor_of(mesh) or not mesh.is_visible_in_tree():
			continue
		var inverse := mesh.global_transform.affine_inverse()
		var hit := mesh.mesh.generate_triangle_mesh().intersect_ray(inverse * from, inverse.basis * Vector3.DOWN)
		if not hit.is_empty():
			var y: float = (mesh.global_transform * (hit.position as Vector3)).y
			if y <= from.y:
				best = maxf(best, y)
	prop.global_position.y = best
