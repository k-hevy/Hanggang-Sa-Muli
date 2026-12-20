class_name Player
extends CharacterBody3D
## The only script allowed to do three jobs:
##   1. walk and look
##   2. decide whether the player may (locks)
##   3. own the mouse cursor

signal control_changed(can_move: bool)

## The player in the scene right now. Anyone can write Player.current.
static var current: Player

@export var speed: float = 4.0
@export var mouse_sensitivity: float = 0.002
@export var gravity: float = 9.8

@onready var head: Node3D = $Head
@onready var interactor: Interactor = $Head/Camera3D/InteractRay

## Who is freezing us right now, and whether that source needs the mouse cursor.
var _locks: Dictionary[Object, bool] = {}

## Read-only on purpose. Change it with lock() and unlock().
var can_move: bool:
	get:
		_prune_locks()
		return _locks.is_empty()


func _enter_tree() -> void:
	current = self   # runs every time we enter the tree, so it survives scene swaps


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	_refresh_control()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var dir := Vector3.ZERO
	if can_move:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		dir = (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and can_move and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))
	elif event.is_action_pressed("ui_cancel"):
		# TEMPORARY dev shortcut. It moves to the debug panel in step 8.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) else Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact") and can_move:
		interactor.try_interact(self)


## Freeze the player. `source` is whoever asks, usually `self`.
func lock(source: Object, needs_cursor := false) -> void:
	_locks[source] = needs_cursor
	_refresh_control()


func unlock(source: Object) -> void:
	_locks.erase(source)
	_refresh_control()


## One-line versions for everyone else. There is always exactly one Player now,
## so the "is there a player?" check lives here once instead of in every script.
static func freeze(source: Object, needs_cursor := false) -> void:
	if current:
		current.lock(source, needs_cursor)


static func unfreeze(source: Object) -> void:
	if current:
		current.unlock(source)


func set_eye_height(h: float, duration: float = 0.5) -> void:
	create_tween().tween_property(head, "position:y", h, duration)


func _refresh_control() -> void:
	var allowed := can_move
	interactor.enable = allowed
	var wants_cursor := _locks.values().has(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if wants_cursor else Input.MOUSE_MODE_CAPTURED
	control_changed.emit(allowed)


## A source that was freed while locking us must never freeze us forever.
func _prune_locks() -> void:
	for source in _locks.keys():
		if not is_instance_valid(source):
			_locks.erase(source)
