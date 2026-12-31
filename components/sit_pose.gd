class_name SitPose
extends Node
## Bends a standing Mixamo character into a sitting position on a seat.

@export var seat_height := 0.5


func _ready() -> void:
	_sit.call_deferred()   # after CharacterPose


func _sit() -> void:
	var person := get_parent() as Node3D
	var skeleton: Skeleton3D = person.find_children("*", "Skeleton3D", true, false)[0]
	var hips := -1
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		if bone.ends_with("Hips"):
			hips = i
		var angle := 0.0
		if bone.ends_with("UpLeg"):
			angle = -PI / 2.0
		elif bone.ends_with("Leg"):
			angle = PI / 2.0
		if angle != 0.0:
			var basis := skeleton.global_basis * skeleton.get_bone_global_pose(skeleton.get_bone_parent(i)).basis
			var axis := (basis.inverse() * person.global_basis.x).normalized()
			skeleton.set_bone_pose_rotation(i, Quaternion(axis, angle) * skeleton.get_bone_pose_rotation(i))
	var hip_y := (skeleton.global_transform * skeleton.get_bone_global_pose(hips)).origin.y
	person.global_position.y += seat_height + 0.08 - hip_y
