@tool
extends Node3D
## Root of the house scene.
## `light_energy` and `light_color` drive every lamp under Lights, so each scene
## that uses the house can have its own mood.
## In the editor the ceiling is hidden so you can look down into the rooms.

@export var hide_ceiling_in_editor := true:
	set(value):
		hide_ceiling_in_editor = value
		if is_inside_tree():
			_update_ceiling()

## Off = solid walls: no window holes, curtains or curtain switches.
@export var show_windows := false:
	set(value):
		show_windows = value
		if is_inside_tree():
			_update_windows()

@export_group("Mood")
@export_range(0.0, 3.0) var light_energy := 0.9:
	set(value):
		light_energy = value
		if is_inside_tree():
			_update_lights()

@export var light_color := Color(1.0, 0.95, 0.85):
	set(value):
		light_color = value
		if is_inside_tree():
			_update_lights()


func _ready() -> void:
	if not Engine.is_editor_hint():
		_add_missing_collisions()
	_update_ceiling()
	_update_lights()
	_update_windows()


func _update_windows() -> void:
	# A hidden CSG box no longer cuts its hole, so the wall closes up.
	for hole: Node3D in find_children("Window_*", "CSGBox3D", true, false):
		hole.visible = show_windows
	for curtain: Node3D in find_children("Curtains*", "Node3D", true, false):
		curtain.visible = show_windows
	if Engine.is_editor_hint():
		return
	for switch_name in ["SalaCurtain", "DiningCurtain"]:
		var switch := get_node_or_null("Switches/" + switch_name) as CollisionObject3D
		if switch and not show_windows:
			switch.collision_layer = 0


func _update_ceiling() -> void:
	var ceiling := get_node_or_null("Structure/Ceiling") as CSGShape3D
	if ceiling:
		ceiling.visible = not (Engine.is_editor_hint() and hide_ceiling_in_editor)


func _update_lights() -> void:
	for light: Light3D in find_children("*", "Light3D", true, false):
		light.light_energy = light_energy
		light.light_color = light_color

## Gives a box collider to any chair that was placed without one.
func _add_missing_collisions() -> void:
	for item: Node3D in $Furniture.get_children():
		if not item.name.containsn("chair") or not item.find_children("*", "CollisionShape3D", true, false).is_empty():
			continue
		var bounds := AABB()
		for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
			var box := item.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = bounds.size
		shape.position = bounds.get_center()
		var body := StaticBody3D.new()
		body.add_child(shape)
		item.add_child(body)
