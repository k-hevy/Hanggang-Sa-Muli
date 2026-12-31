class_name Reveal
extends Node3D
## Shows or hides a set of things when something happens. Put extra props under this
## node, and/or list pieces of house furniture by name.

enum When { NEVER, FLAG_SET, TASK_DONE, UNTIL_TASK_DONE }

@export var when := When.NEVER          ## NEVER = always hidden in this scene
@export var flag: StringName            ## for FLAG_SET
@export var furniture: PackedStringArray ## names under House/Furniture
@export var house: Node3D

var _shown := false
var _started := false   ## no smoke while the scene is first being set up


func _ready() -> void:
	match when:
		When.FLAG_SET:
			GameState.flag_changed.connect(func(_f): _apply(GameState.has_flag(flag)))
			_apply(GameState.has_flag(flag))
		When.TASK_DONE, When.UNTIL_TASK_DONE:
			(owner as Flashback).task_done.connect(_apply.bind(when == When.TASK_DONE))
			_apply(when == When.UNTIL_TASK_DONE)
		_:
			_apply(false)
	_started = true


## One cloud per extra prop, once it has settled into place.
func _smoke() -> void:
	for prop: Node3D in find_children("*", "Node3D", false, false):
		Puff.over(prop)


## Extra props fall onto whatever is under them. Hanging things keep their height.
func _settle() -> void:
	for prop: Node3D in find_children("*", "Node3D", false, false):
		if is_inside_tree() and not prop.name.begins_with("parol"):
			Surface.drop(prop)


func _apply(on: bool) -> void:
	if _started and on == _shown:
		return   # some other flag changed; nothing to redo
	var changed := _started
	_shown = on
	if on:
		_settle.call_deferred()
	var targets: Array[Node] = [self]
	for item in furniture:
		var node := house.get_node_or_null("Furniture/" + item)
		if node:
			targets.append(node)
		else:
			push_warning("Reveal: no furniture called '%s'." % item)
	for target: Node3D in targets:
		target.visible = on
		if changed and target != self:
			Puff.over(target)
		for shape: CollisionShape3D in target.find_children("*", "CollisionShape3D", true, false):
			shape.set_deferred("disabled", not on)
	if changed:
		_smoke.call_deferred()
