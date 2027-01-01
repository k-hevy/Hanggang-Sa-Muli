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
var _locks: Dictionary = {}   # untyped: a freed key must still be erasable

@export var bob_height := 0.025   ## 0 turns head bob off

@onready var camera: Camera3D = $Head/Camera3D
var _stride := 0.0
var _safe := Vector3(0, 0.9, 0)
var _fov := 0.0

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


const SETTINGS := "user://settings.cfg"


## The mouse sensitivity from last time (or `fallback` on a first visit).
static func saved_sensitivity(fallback: float) -> float:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	return file.get_value("controls", "sensitivity", fallback)


static func save_sensitivity(value: float) -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value("controls", "sensitivity", value)
	file.save(SETTINGS)


func _ready() -> void:
	mouse_sensitivity = saved_sensitivity(mouse_sensitivity)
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
	if global_position.y > -0.5:
		_safe = global_position
	elif global_position.y < -4.0:   # slipped through the floor
		global_position = _safe
		velocity = Vector3.ZERO
	# head bob while walking; settles back when we stop
	if dir != Vector3.ZERO and is_on_floor():
		_stride += delta * 9.0
		camera.position.y = lerpf(camera.position.y, sin(_stride) * bob_height, 0.3)
	else:
		camera.position.y = lerpf(camera.position.y, 0.0, 0.15)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and can_move and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))
	elif can_move and (event.is_action_pressed("interact") or _is_click(event)):
		if interactor.try_interact(self):
			_punch()


## A left click works the pop-up button too (only once the mouse is captured).
func _is_click(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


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


## A small push-in, so using something feels like it happened.
func _punch() -> void:
	if _fov == 0.0:
		_fov = camera.fov
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(camera, "fov", _fov - 4.0, 0.12)
	t.tween_property(camera, "fov", _fov, 0.3)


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
