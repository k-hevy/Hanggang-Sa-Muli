extends Node
class_name FlagToggle
## Shows/hides (and turns collisions on/off for) its parent based on a GameState flag.
## Examples: the guests appear when "door_open" is set; the phone only works after "all_tasks_done".

enum Mode { SHOW_WHEN_SET, HIDE_WHEN_SET }

@export var flag: StringName
@export var mode: Mode = Mode.SHOW_WHEN_SET
@export var affect_visibility: bool = true
@export var affect_collision: bool = true
@export var target: Node3D            ## leave empty to use the parent


func _ready() -> void:
	if target == null:
		target = get_parent() as Node3D
	if flag == &"":
		push_warning("FlagToggle on '%s' has no flag set, so it does nothing." % target.name)
		return
	GameState.flag_changed.connect(func(_f): _apply())
	_apply()


func _apply() -> void:
	var is_set := GameState.has_flag(flag)
	var on := is_set if mode == Mode.SHOW_WHEN_SET else not is_set
	if affect_visibility:
		target.visible = on
	if affect_collision:
		_set_collisions(target, on)


func _set_collisions(node: Node, on: bool) -> void:
	if node is CollisionShape3D:
		node.set_deferred("disabled", not on)
	for child in node.get_children():
		_set_collisions(child, on)
