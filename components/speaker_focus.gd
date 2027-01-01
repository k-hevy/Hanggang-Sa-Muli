class_name SpeakerFocus
extends Node
## Child of the Player: turns and zooms the camera toward whoever is talking.
## A character is found by node name, which must match the dialogue name.

@export var zoom_fov := 55.0
@export var max_distance := 25.0   ## the whole house
@export var time := 0.45

@onready var _player: Player = get_parent()
@onready var _camera: Camera3D = _player.get_node("Head/Camera3D")
@onready var _fov := _camera.fov
var _tween: Tween
var _pitch := INF   # where you were looking before the conversation


func _ready() -> void:
	DialogueManager.got_dialogue.connect(_on_line)
	DialogueManager.dialogue_ended.connect(_on_end)


func _on_line(line: DialogueLine) -> void:
	var who := _find(line.character)
	if who == null:
		_zoom(_fov)
		return
	var to := _face_of(who) - _camera.global_position
	if _pitch == INF:
		_pitch = _player.head.rotation.x
	_zoom(zoom_fov)
	var yaw := atan2(-to.x, -to.z)
	_tween.tween_property(_player, "rotation:y", _player.rotation.y + angle_difference(_player.rotation.y, yaw), time)
	_tween.tween_property(_player.head, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), time)


func _on_end(_resource: Resource) -> void:
	_zoom(_fov)
	if _pitch != INF:
		_tween.tween_property(_player.head, "rotation:x", _pitch, time)
		_pitch = INF


## False when a wall or furniture is between the camera and the face.
func _can_see(who: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_camera.global_position, _face_of(who))
	var skip: Array[RID] = [_player.get_rid()]
	while true:
		query.exclude = skip
		var hit := _camera.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or (hit.collider as Node).is_ancestor_of(who):
			return true
		if not hit.collider is Interactable:   # their own "Talk" shape is not a wall
			return false
		skip.append(hit.rid)
	return false


func _zoom(fov: float) -> void:
	if not _camera.is_inside_tree():
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_camera, "fov", fov, time)


## Only someone you can actually see; otherwise the camera would stare into a wall.
func _find(character: String) -> Node3D:
	if character == "" or character == "Me":
		return null
	for node: Node3D in get_tree().root.find_children(character, "Node3D", true, false):
		if node.is_visible_in_tree() and node.global_position.distance_to(_player.global_position) < max_distance \
				and _can_see(node):
			return node
	return null


## Where their head really is, whether they stand, sit or lie down.
func _face_of(who: Node3D) -> Vector3:
	var found := who.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		var skeleton := found[0] as Skeleton3D
		for i in skeleton.get_bone_count():
			if skeleton.get_bone_name(i).ends_with("Head"):
				return (skeleton.global_transform * skeleton.get_bone_global_pose(i)).origin
	return who.global_position + Vector3.UP * 1.5 * who.global_basis.get_scale().y
