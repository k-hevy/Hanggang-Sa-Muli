class_name Player
extends CharacterBody3D

@export var speed : float = 4.0
@export var mouse_sensitivity : float = 0.002
@export var gravity : float = 9.8
@onready var head : Node3D = $Head
@onready var ray : RayCast3D = $Head/Camera3D/InteractRay


#Runtime variables
var can_move : bool = true
var _looked_at: Interactable


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ensure_inputs()


func _process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var dir := Vector3.ZERO
	if can_move:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		dir = (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()
	_update_prompt()


func _try_interact() -> void:
	if not ray.is_colliding():
		print("Ray hit nothing")
		return
	var collider := ray.get_collider()
	print("Ray hit collider: ", collider, " | parent: ", collider.get_parent())
	var target := collider as Node
	while target and not target.has_method("interact"):
		target = target.get_parent()
	if target:
		print("Calling interact on: ", target)
		target.interact(self)
	else:
		print("No node with interact() found")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and can_move and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) else Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact") and can_move:
		_try_interact()


# change Height
func set_eye_height(h: float, duration: float = 0.5) -> void: 
	create_tween().tween_property(head, "position:y", h, duration)
	

func ensure_inputs() -> void:
	var keys := {
		"move_forward": KEY_W, "move_backward": KEY_S,
		"move_left": KEY_A, "move_right": KEY_D, "interact": KEY_E
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[action]
			InputMap.action_add_event(action, event)


func _update_prompt() -> void:
	var target: Interactable = null
	if can_move and ray.is_colliding():
		target = ray.get_collider() as Interactable
		if target and not target.can_interact():
			target = null
	if target != _looked_at:
		_looked_at = target
		Events.prompt_changed.emit(target.prompt_text if target else "")
