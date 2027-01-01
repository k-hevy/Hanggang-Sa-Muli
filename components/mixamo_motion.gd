class_name MixamoMotion
extends Node
## Plays a Mixamo clip (an .fbx in assets/animations) on one of our characters.
## The clips come from a different Mixamo body, so instead of playing them directly we copy
## how far each bone has turned from its T-pose. IdleLife adds head turns and waves on top.

const IDLE := "res://assets/animations/Breathing_Idle.fbx"
const SIT := "res://assets/animations/Sitting_Idle.fbx"
const WALK := "res://assets/animations/Standard_Walk.fbx"
const CLIP_NAME := "mixamo_com"

static var _cache := {}   # path -> {anim, bones, parents, rests, rotations, hips}

var clip := ""
var _skeleton: Skeleton3D
var _data: Dictionary
var _time := 0.0
var _map := PackedInt32Array()   # our bone -> the clip's bone (-1 = not in the clip)
var _align: Array[Quaternion] = []   # turns our T-pose limbs to lie the way the clip's do


## The motion player of this character, created the first time it is asked for.
static func on(person: Node) -> MixamoMotion:
	for child in person.get_children():
		if child is MixamoMotion:
			return child
	var found := person.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	var motion := MixamoMotion.new()
	motion._skeleton = found[0]
	motion.process_priority = -1   # pose first, then IdleLife adds to it
	person.add_child(motion)
	return motion


func play(path: String) -> void:
	clip = path
	_data = _load(path)
	_time = randf() * _data.anim.length if path == SIT else 0.0
	_map.resize(_skeleton.get_bone_count())
	for i in _map.size():
		_map[i] = _data.bones.get(_skeleton.get_bone_name(i), -1)
	_find_alignment()
	_apply()


## The two bodies do not rest with their arms and legs at quite the same angle.
func _find_alignment() -> void:
	var rest: Array[Transform3D] = []
	for i in _data.parents.size():
		var parent: int = _data.parents[i]
		rest.append(_data.rests[i] if parent < 0 else rest[parent] * (_data.rests[i] as Transform3D))
	_align.clear()
	for i in _skeleton.get_bone_count():
		var parent := _skeleton.get_bone_parent(i)
		var turn := Quaternion.IDENTITY if parent < 0 else _align[parent]   # hands follow forearms
		var bone := _skeleton.get_bone_name(i)
		var limb := bone.ends_with("Arm") or bone.ends_with("Leg") or bone.ends_with("Shoulder")
		if limb and _map[i] >= 0:
			var child := _skeleton.get_bone_children(i)[0]
			if _map[child] >= 0:
				var ours := _skeleton.get_bone_global_rest(child).origin - _skeleton.get_bone_global_rest(i).origin
				var theirs := rest[_map[child]].origin - rest[_map[i]].origin
				turn = Quaternion(ours.normalized(), theirs.normalized())
		_align.append(turn)


static func _load(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var scene: Node = (load(path) as PackedScene).instantiate()
	var source: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var data := {"anim": player.get_animation(CLIP_NAME), "bones": {}, "parents": [], "rests": [],
			"rotations": [], "hips": -1}
	for i in source.get_bone_count():
		data.bones[source.get_bone_name(i)] = i
		data.parents.append(source.get_bone_parent(i))
		data.rests.append(source.get_bone_rest(i))
		data.rotations.append(-1)
	var anim: Animation = data.anim
	for track in anim.get_track_count():
		var bone: int = data.bones.get(str(anim.track_get_path(track).get_concatenated_subnames()), -1)
		if bone < 0:
			continue
		if anim.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			data.rotations[bone] = track
		elif anim.track_get_type(track) == Animation.TYPE_POSITION_3D and data.parents[bone] < 0:
			data.hips = track
	scene.free()
	_cache[path] = data
	return data


func _process(delta: float) -> void:
	if clip == "":
		return
	if clip != IDLE:   # standing people hold one pose: no swaying
		_time = fposmod(_time + delta, _data.anim.length)
	_apply()


func _apply() -> void:
	# the clip's bones in skeleton space, at rest and right now (parents always come first)
	var rest: Array[Quaternion] = []
	var now: Array[Quaternion] = []
	for i in _data.parents.size():
		var parent: int = _data.parents[i]
		var own: Quaternion = _data.rests[i].basis.get_rotation_quaternion()
		var turned := own
		if _data.rotations[i] >= 0:
			turned = _data.anim.rotation_track_interpolate(_data.rotations[i], _time)
		rest.append(own if parent < 0 else rest[parent] * own)
		now.append(turned if parent < 0 else now[parent] * turned)
	var ours: Array[Quaternion] = []
	for i in _skeleton.get_bone_count():
		var parent := _skeleton.get_bone_parent(i)
		var from := Quaternion.IDENTITY if parent < 0 else ours[parent]
		var j := _map[i]
		if j < 0:
			ours.append(from * _skeleton.get_bone_pose_rotation(i))
			continue
		var target := now[j] * rest[j].inverse() * _align[i] * _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
		ours.append(target)
		_skeleton.set_bone_pose_rotation(i, (from.inverse() * target).normalized())
		if parent < 0 and _data.hips >= 0:
			# only the up-and-down part, scaled to this body: the code decides where people stand
			var home := _skeleton.get_bone_rest(i).origin
			var source_home: Vector3 = _data.rests[j].origin
			var moved: Vector3 = _data.anim.position_track_interpolate(_data.hips, _time)
			home.y += (moved.y - source_home.y) * home.y / source_home.y
			_skeleton.set_bone_pose_position(i, home)
