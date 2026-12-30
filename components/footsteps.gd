class_name Footsteps
extends Node
## Child of the Player: plays a step every `stride` metres walked.

@export var stride := 1.7
var _walked := 0.0
@onready var _body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	if not _body.is_on_floor():
		return
	_walked += Vector2(_body.velocity.x, _body.velocity.z).length() * delta
	if _walked >= stride:
		_walked = 0.0
		Audio.play_sfx("footstep_%d" % randi_range(1, 3), -8.0)
