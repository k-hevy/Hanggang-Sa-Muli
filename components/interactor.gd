class_name Interactor
extends RayCast3D
## Sits on the player's camera. Finds the Interactable being looked at,
## tells the HUD its prompt, and uses it on request.

var enable := true   ## the Player turns this off while it is locked
var _target: Interactable


func _physics_process(_delta: float) -> void:
	_set_target(_find_target())


func try_interact(by: Node) -> bool:
	if not is_instance_valid(_target):
		return false
	_target.interact(by)
	return true


func _find_target() -> Interactable:
	if not enable or not is_colliding():
		return null
	var hit := get_collider() as Interactable   # the first thing hit must be an Interactable
	if hit and hit.can_interact():
		return hit
	return null


func _set_target(new_target: Interactable) -> void:
	if new_target == _target:
		return
	_target = new_target
	Events.prompt_changed.emit(_target.prompt_text if _target else "")
