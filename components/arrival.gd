class_name Arrival
extends Node
## The family walks in: when `flag` is set, each person steps forward to their spot, then waves.
## Put it under the node that holds the characters.

@export var flag: StringName = &"door_open"
@export var from_offset := Vector3(0, 0, -1.0)   ## where they start, relative to their spot
@export var seconds := 1.3


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)


func _on_flag(changed: StringName) -> void:
	if changed != flag:
		return
	var delay := 0.0
	for person in get_parent().get_children():
		if person is Node3D:
			_walk(person, delay)
			delay += 0.25


func _walk(person: Node3D, delay: float) -> void:
	var spot := person.position
	person.position = spot + from_offset
	var motion := MixamoMotion.on(person)
	await get_tree().create_timer(delay).timeout
	motion.play(MixamoMotion.WALK)
	var tween := create_tween()
	tween.tween_property(person, "position", spot, seconds)
	await tween.finished
	motion.play(MixamoMotion.IDLE)
	for life: IdleLife in person.find_children("*", "IdleLife", true, false):
		life.wave()
