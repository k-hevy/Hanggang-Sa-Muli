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
	_update_ceiling()
	_update_lights()


func _update_ceiling() -> void:
	var ceiling := get_node_or_null("Structure/Ceiling") as CSGShape3D
	if ceiling:
		ceiling.visible = not (Engine.is_editor_hint() and hide_ceiling_in_editor)


func _update_lights() -> void:
	for light: Light3D in find_children("*", "Light3D", true, false):
		light.light_energy = light_energy
		light.light_color = light_color
