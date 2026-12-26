@tool
extends Node3D
## Root of the house scene.
## In the editor the ceiling is hidden so you can look down into the rooms and judge the furniture.
## When the game runs the ceiling is always shown.
## Untick the box in the Inspector if you want to see the ceiling in the editor too.

@export var hide_ceiling_in_editor := true:
	set(value):
		hide_ceiling_in_editor = value
		if is_inside_tree():
			_update_ceiling()


func _ready() -> void:
	_update_ceiling()


func _update_ceiling() -> void:
	var ceiling := get_node_or_null("Structure/Ceiling") as CSGShape3D
	if ceiling:
		ceiling.visible = not (Engine.is_editor_hint() and hide_ceiling_in_editor)
