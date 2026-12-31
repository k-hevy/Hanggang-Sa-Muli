class_name HouseWarmth
extends Node
## The house gets a little brighter and warmer with every memory brought back.

@export var house: Node3D
@export var energy_step := 0.09
@export var warm_color := Color(1.0, 0.72, 0.4)
@export var memories := 4
@export var sound := "plate_clink"   ## a small sign of life; empty = silent

var _done := 0
@onready var _start_energy: float = house.light_energy
@onready var _start_color: Color = house.light_color


func _ready() -> void:
	Events.task_completed.connect(_on_task_completed)


func _on_task_completed(_id: StringName) -> void:
	_done += 1
	var t := create_tween().set_parallel()
	t.tween_property(house, "light_energy", _start_energy + energy_step * _done, 2.5)
	t.tween_property(house, "light_color", _start_color.lerp(warm_color, float(_done) / memories), 2.5)
	if sound != "":
		await get_tree().create_timer(2.0).timeout
		Audio.play_sfx(sound, -6.0)
