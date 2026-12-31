class_name SitPose
extends Node
## Puts a character on a seat, playing the sitting clip.

@export var seat_height := 0.5


func _ready() -> void:
	_sit.call_deferred()   # after CharacterPose


func _sit() -> void:
	var person := get_parent() as Node3D
	var motion := MixamoMotion.on(person)
	motion.play(MixamoMotion.SIT)
	var skeleton: Skeleton3D = person.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with("Hips"):
			var hip_y := (skeleton.global_transform * skeleton.get_bone_global_pose(i)).origin.y
			person.global_position.y += seat_height + 0.08 - hip_y
			return
