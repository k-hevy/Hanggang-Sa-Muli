extends Control
class_name TimingGame
## Reusable timing minigame: an arrow spins around a ring. Press the action key
## while it is inside the glowing zone. Hit it `steps_required` times in a row to
## solve. One miss and you start over from zero.
##
## It only talks through signals, so any task can use it:
##   solved  -> connect to Flashback.complete_task
##   start() -> connect from an Intro dialogue's "finished" signal (or tick auto_start)

signal step_succeeded(step: int, total: int)
signal failed
signal solved

@export var title: String = ""

@export_group("Difficulty")
@export var steps_required: int = 3
@export var spin_speed: float = 180.0          ## degrees per second
@export var speed_up_per_step: float = 30.0    ## gets faster after every hit
@export var zone_size: float = 60.0            ## width of the target zone, in degrees
@export var shrink_per_step: float = 8.0       ## zone gets smaller after every hit
@export var min_zone_size: float = 24.0

@export_group("Behaviour")
@export var action: StringName = &"interact"
@export var auto_start: bool = false
@export var lock_player: bool = true           ## freeze player movement while playing

@export_group("Look")
@export var radius: float = 120.0
@export var ring_color: Color = Color(0.75, 0.75, 0.8, 0.8)
@export var zone_color: Color = Color(1.0, 0.8, 0.4)
@export var arrow_color: Color = Color.WHITE
@export var success_color: Color = Color(0.5, 1.0, 0.6)
@export var fail_color: Color = Color(1.0, 0.35, 0.3)

var _active := false
var _angle := 0.0        # arrow, degrees, 0 = straight up, clockwise
var _target := 0.0       # centre of the zone, same system
var _progress := 0
var _speed := 0.0
var _zone := 0.0
var _flash := 0.0        # 0..1, fades out; tints the ring on hit/miss
var _flash_color := Color.WHITE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	if auto_start:
		start()


func start() -> void:
	%Title.text = title
	Audio.play_sfx("minigame_start")
	get_tree().call_group(&"hud", "hide")
	_progress = 0
	_reset_difficulty()
	_angle = 0.0
	_pick_target()
	_active = true
	show()
	if lock_player:
		Player.freeze(self)


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	if _active:
		_angle = fposmod(_angle + _speed * delta, 360.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _active and event.is_action_pressed(action):
		get_viewport().set_input_as_handled()
		_attempt()


func _attempt() -> void:
	var off := absf(rad_to_deg(angle_difference(deg_to_rad(_angle), deg_to_rad(_target))))
	if off <= _zone / 2.0:
		_on_hit()
	else:
		_on_miss()


func _on_hit() -> void:
	_progress += 1
	Audio.play_sfx("minigame_hit")
	_flash = 1.0
	_flash_color = success_color
	step_succeeded.emit(_progress, steps_required)
	if _progress >= steps_required:
		_active = false
		Audio.play_sfx("minigame_solved")
		if lock_player:
			Player.unfreeze(self)
		await get_tree().create_timer(0.4).timeout
		hide()
		get_tree().call_group(&"hud", "show")
		solved.emit()
		return
	_speed += speed_up_per_step
	_zone = maxf(_zone - shrink_per_step, min_zone_size)
	_pick_target()


func _on_miss() -> void:
	_progress = 0
	_flash = 1.0
	Audio.play_sfx("minigame_miss")
	_flash_color = fail_color
	_reset_difficulty()
	_pick_target()
	failed.emit()


func _reset_difficulty() -> void:
	_speed = spin_speed
	_zone = zone_size


## New zone somewhere ahead of the arrow, never right under it.
func _pick_target() -> void:
	_target = fposmod(_angle + randf_range(90.0, 270.0), 360.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.02, 0.65))
	var c := size / 2.0
	draw_arc(c, radius, 0.0, TAU, 96, ring_color.lerp(_flash_color, _flash), 6.0, true)

	# zone
	var half := deg_to_rad(_zone) / 2.0
	var t := deg_to_rad(_target) - PI / 2.0
	draw_arc(c, radius, t - half, t + half, 32, zone_color, 14.0, true)

	# arrow
	var dir := Vector2.from_angle(deg_to_rad(_angle) - PI / 2.0)
	var base := c + dir * (radius - 26.0)
	var tip := c + dir * (radius + 10.0)
	var side := dir.orthogonal() * 10.0
	draw_line(c, base, arrow_color, 4.0, true)
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), arrow_color)

	# progress dots under the ring
	for i in steps_required:
		var pos := c + Vector2((i - (steps_required - 1) / 2.0) * 28.0, radius + 50.0)
		if i < _progress:
			draw_circle(pos, 8.0, success_color)
		else:
			draw_arc(pos, 8.0, 0.0, TAU, 24, ring_color, 2.0, true)
