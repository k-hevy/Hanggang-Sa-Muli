class_name Arrival
extends Node
## The family comes in: when `flag` is set, each person walks from the front door to their
## spot, turns to face you, then waves.
## Put it under the node that holds the characters.

@export var flag: StringName = &"door_open"
@export var door := Vector3(-2.0, 0.0, -4.3)    ## where they come in (world position)
@export var seconds := 1.6
## Where each person ends up (world position). Edit to restage the ending.
@export var spots: Dictionary[String, Vector3] = {
	"Nanay": Vector3(-1.55, 0.0, -3.5),
	"Ate": Vector3(0.15, 0.0, -3.55),
	"Bunso": Vector3(-2.9, 0.0, -3.7),
	"Tatay": Vector3(-2.2, 0.0, -3.8),
}


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)


func _on_flag(changed: StringName) -> void:
	if changed != flag:
		return
	var delay := 0.0
	for person in get_parent().get_children():
		if person is Node3D:
			_walk(person, delay)
			delay += 0.7   # one at a time, so nobody walks through anybody


func _walk(person: Node3D, delay: float) -> void:
	var spot: Vector3 = spots.get(String(person.name), person.global_position)
	spot.y = person.global_position.y
	person.global_position = Vector3(door.x, spot.y, door.z)
	person.visible = false
	var motion := MixamoMotion.on(person)
	await get_tree().create_timer(delay).timeout
	person.visible = true
	_face(person, spot, 0.01)
	motion.play(MixamoMotion.WALK)
	var tween := create_tween()
	tween.tween_property(person, "global_position", spot, seconds)
	await tween.finished
	motion.play(MixamoMotion.IDLE)
	var you := get_viewport().get_camera_3d()
	if you:
		_face(person, you.global_position, 0.6)
	for life: IdleLife in person.find_children("*", "IdleLife", true, false):
		life.wave()


## Turn (the short way round) until the character's front, +Z, points at `target`.
func _face(person: Node3D, target: Vector3, time: float) -> void:
	var to := target - person.global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return
	var yaw := person.rotation.y + angle_difference(person.rotation.y, atan2(to.x, to.z))
	create_tween().tween_property(person, "rotation:y", yaw, time)
