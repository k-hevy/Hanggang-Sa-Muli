extends Node
class_name StageCamera
## Shows time passing: in early memories the eyes are lower, like a child's.
## Factors multiply your normal eye height. The present day always uses 1.0.

@export var height_factor: Dictionary[int, float] = {1: 0.65, 2: 0.8, 3: 0.92, 4: 0.97}

var _adult_height := -1.0


func _ready() -> void:
	Events.flashback_started.connect(_on_started)
	Events.flashback_finished.connect(_on_finished)


func _on_started(stage_id: int) -> void:
	var player := Player.current
	if player == null:
		return
	if _adult_height < 0.0:
		_adult_height = player.head.position.y
	if height_factor.has(stage_id):
		player.set_eye_height(_adult_height * height_factor[stage_id], 0.0)


func _on_finished(_stage_id: int) -> void:
	if Player.current and _adult_height >= 0.0:
		Player.current.set_eye_height(_adult_height, 0.0)
