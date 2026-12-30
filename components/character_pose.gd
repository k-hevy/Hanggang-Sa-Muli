@tool
class_name CharacterPose
extends Node
## Lowers the arms of a T-posed character so they stand naturally.
## Put this node next to (or under the same parent as) the character's model.
## It works on any Mixamo-style rig (bones named ...LeftArm / ...RightArm), and it is safe on
## characters that are already posed: it only moves the arms toward "hanging down".
## The pose is applied each time the scene loads and is never saved into the character.

@export_range(0.0, 45.0) var arm_spread_degrees := 10.0   ## how far the arms hang away from the body
@export_range(0.0, 60.0) var elbow_bend_degrees := 12.0   ## a little bend so the arms are not rigid


func _ready() -> void:
	# the model may have been added by a sibling (PropModel) a moment ago, so look in the whole parent
	var host: Node = get_parent()
	if host == null:
		return
	for skeleton: Skeleton3D in host.find_children("*", "Skeleton3D", true, false):
		_lower_arms(skeleton)


func _lower_arms(skeleton: Skeleton3D) -> void:
	for side in ["Left", "Right"]:
		var arm := _find_bone(skeleton, side + "Arm")
		var forearm := _find_bone(skeleton, side + "ForeArm")
		if arm < 0 or forearm < 0:
			continue
		var to_world := skeleton.global_transform.basis
		# which way is "outward" for this arm? read it from where the elbow is right now
		var current: Vector3 = to_world * (skeleton.get_bone_global_pose(forearm).origin - skeleton.get_bone_global_pose(arm).origin)
		var outward := signf(current.x) if absf(current.x) > 0.01 else (1.0 if side == "Left" else -1.0)
		var spread := deg_to_rad(arm_spread_degrees)
		var target_world := Vector3(outward * sin(spread), -cos(spread), 0.0).normalized()
		_aim_bone(skeleton, arm, forearm, target_world)
		# forearm: continue downward with a small bend forward
		var hand := _find_bone(skeleton, side + "Hand")
		if hand >= 0:
			var bend := deg_to_rad(elbow_bend_degrees)
			var fore_world := Vector3(outward * sin(spread) * 0.5, -cos(bend), sin(bend)).normalized()
			_aim_bone(skeleton, forearm, hand, fore_world)


## Rotates `bone` so that the line from it to `child` points along `target_world`.
func _aim_bone(skeleton: Skeleton3D, bone: int, child: int, target_world: Vector3) -> void:
	var to_world := skeleton.global_transform.basis
	var global_pose := skeleton.get_bone_global_pose(bone)
	var current: Vector3 = (skeleton.get_bone_global_pose(child).origin - global_pose.origin).normalized()
	var target: Vector3 = (to_world.inverse() * target_world).normalized()
	if current.length() < 0.001 or target.length() < 0.001:
		return
	var turn := Quaternion(current, target)
	var new_global := Basis(turn) * global_pose.basis
	var parent := skeleton.get_bone_parent(bone)
	var parent_basis := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	skeleton.set_bone_pose_rotation(bone, (parent_basis.inverse() * new_global).get_rotation_quaternion())


## Mixamo bones look like "mixamorig_LeftArm" (or "mixamorig:LeftArm"); match the end of the name exactly.
func _find_bone(skeleton: Skeleton3D, suffix: String) -> int:
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(suffix):
			return i
	return -1
