class_name Spinner
extends Node
## Spins a part of a model (like the blades of a fan).
## Put it next to the model's PropModel; `part_name` is the name of the node inside the model to spin.

@export var part_name := "Blades"
@export var axis := Vector3.BACK            ## the part's own axis to spin around (Z for the fan)
@export var degrees_per_second := 540.0

var _part: Node3D


func _ready() -> void:
	_part = get_parent().find_child(part_name, true, false) as Node3D
	if _part == null:
		push_warning("Spinner: no part called '%s' found." % part_name)
		set_process(false)


func _process(delta: float) -> void:
	_part.rotate_object_local(axis.normalized(), deg_to_rad(degrees_per_second) * delta)
