class_name IdleLife
extends Node
## Makes a character feel alive: plays the breathing clip, and the head turns to
## the player when they are close. Add it as a child of the character.

@export var look_distance := 4.0                      ## metres
@export_range(0.0, 90.0) var max_head_turn := 60.0    ## degrees to each side
@export var turn_speed := 3.0

var _person: Node3D
var _skeleton: Skeleton3D
var _head := -1
var _yaw := 0.0
var _time := 0.0
var _talk := 0.0   # seconds of talking left
var _wave := 0.0   # seconds of waving left
var _right_arm := -1
var _right_forearm := -1
const WAVE_SECONDS := 2.6


func _ready() -> void:
	set_process(false)
	_setup.call_deferred()   # wait, so CharacterPose has finished posing


func _setup() -> void:
	_person = get_parent() as Node3D
	var found := _person.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		push_warning("IdleLife: '%s' has no skeleton." % _person.name)
		return
	_skeleton = found[0]
	_head = _find_bone("Head")
	if _head < 0:
		push_warning("IdleLife: '%s' is not a Mixamo rig." % _person.name)
		return
	_right_arm = _find_bone("RightArm")
	_right_forearm = _find_bone("RightForeArm")
	var motion := MixamoMotion.on(_person)
	if motion.clip == "":   # SitPose may already have chosen sitting
		motion.play(MixamoMotion.IDLE)
	set_process(true)
	DialogueManager.got_dialogue.connect(func(line: DialogueLine) -> void:
		_talk = 0.05 * line.text.length() if line.character == _person.name else 0.0)


func _process(delta: float) -> void:
	_time += delta
	_yaw = lerp_angle(_yaw, _wanted_yaw(), 1.0 - exp(-turn_speed * delta))
	_turn_bone(_head, _skeleton.get_bone_pose_rotation(_head), Vector3.UP, _yaw)
	_move_arms(delta)
	if _talk > 0.0:
		_talk -= delta
		var side := _person.global_basis.x.normalized()
		_turn_bone(_head, _skeleton.get_bone_pose_rotation(_head), side, sin(_time * 11.0) * 0.07)


## Raise the right hand and wave it.
func wave() -> void:
	_wave = WAVE_SECONDS


func _move_arms(delta: float) -> void:
	var forward := _person.global_basis.z.normalized()
	# how far the arm is up: eases in at the start and out at the end
	var up := 0.0
	if _wave > 0.0:
		_wave -= delta
		up = smoothstep(0.0, 0.5, WAVE_SECONDS - _wave) * smoothstep(0.0, 0.5, _wave)
	if up <= 0.0:
		return
	# swinging round "forward" lifts the right arm out to the side and overhead
	_turn_bone(_right_arm, _skeleton.get_bone_pose_rotation(_right_arm), forward, -up * deg_to_rad(80.0))
	_turn_bone(_right_forearm, _skeleton.get_bone_pose_rotation(_right_forearm), forward,
			-up * (deg_to_rad(75.0) + sin(_time * 10.0) * 0.4))


## How far the head should turn to face the camera (0 = look straight ahead).
func _wanted_yaw() -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(_person.global_position) > look_distance:
		return 0.0
	var local := _person.to_local(camera.global_position)
	var yaw := atan2(local.x, local.z)   # characters face +Z
	if absf(yaw) > deg_to_rad(120.0):    # don't twist toward someone behind them
		return 0.0
	return clampf(yaw, -deg_to_rad(max_head_turn), deg_to_rad(max_head_turn))


## Rotates a bone from its resting pose around an axis given in world space.
func _turn_bone(bone: int, rest: Quaternion, world_axis: Vector3, angle: float) -> void:
	var parent := _skeleton.get_bone_parent(bone)
	var parent_basis := _skeleton.global_basis
	if parent >= 0:
		parent_basis = parent_basis * _skeleton.get_bone_global_pose(parent).basis
	var axis := (parent_basis.inverse() * world_axis).normalized()
	_skeleton.set_bone_pose_rotation(bone, Quaternion(axis, angle) * rest)


func _find_bone(suffix: String) -> int:
	for i in _skeleton.get_bone_count():
		if _skeleton.get_bone_name(i).ends_with(suffix):
			return i
	return -1
