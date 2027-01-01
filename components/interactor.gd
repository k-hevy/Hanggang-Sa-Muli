class_name Interactor
extends RayCast3D
## Sits on the player's camera. Finds the Interactable being looked at,
## tells the HUD its prompt, and uses it on request.
##
## Furniture colliders are simple boxes, much bigger than the furniture looks
## (a bed's box covers the empty air above the mattress). So the look ray does not
## stop at the first thing it hits: it can reach a little way INTO furniture,
## but only barely past a wall or a shut door.

## How far past the first piece of furniture something can still be used.
@export var reach_through_furniture := 1.0
## Same for walls and shut doors. Keep this small, or you can click through them.
@export var reach_through_wall := 0.25

const MAX_HITS := 8   ## how many things one look can pass through

var enable := true   ## the Player turns this off while it is locked
var _target: Interactable


func _physics_process(_delta: float) -> void:
	_set_target(_find_target())


## What you are looking at right now (or null).
func target() -> Interactable:
	return _target if is_instance_valid(_target) else null


## The middle of the thing you are looking at, for pinning the button to it.
func aim_point() -> Vector3:
	for child in _target.get_children():
		if child is CollisionShape3D:
			return (child as CollisionShape3D).global_position
	return _target.global_position


func try_interact(by: Node) -> bool:
	if not is_instance_valid(_target):
		return false
	_target.interact(by)
	return true


func _find_target() -> Interactable:
	if not enable:
		return null
	var from := global_position
	var query := PhysicsRayQueryParameters3D.create(from, to_global(target_position), collision_mask)
	var skip: Array[RID] = [(owner as CollisionObject3D).get_rid()]
	var space := get_world_3d().direct_space_state
	var limit := INF   # how far we may still look, set by whatever is in the way
	for i in MAX_HITS:
		query.exclude = skip
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var distance := from.distance_to(hit.position)
		if distance > limit:
			break
		var body := hit.collider as Node
		var thing := body as Interactable
		if thing and thing.can_interact():
			return thing
		# Not usable (furniture, wall, or a switched-off object): note it and look past it.
		var is_wall := body is CSGShape3D or (thing != null and body.name == &"Leaf")
		limit = minf(limit, distance + (reach_through_wall if is_wall else reach_through_furniture))
		skip.append(hit.rid)
	return null


func _set_target(new_target: Interactable) -> void:
	if new_target == _target:
		return
	_target = new_target
	Events.prompt_changed.emit(_target.prompt_text if _target else "")
