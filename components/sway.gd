class_name Sway
extends Node
## Gently swings the parent, like a hanging lantern in a breeze.

@export var degrees := 3.0
@export var seconds := 3.5

var _rest: Basis
var _time := randf() * 10.0


func _ready() -> void:
	_rest = (get_parent() as Node3D).basis


func _process(delta: float) -> void:
	_time += delta
	var angle := deg_to_rad(degrees) * sin(_time * TAU / seconds)
	(get_parent() as Node3D).basis = Basis(Vector3.BACK, angle) * _rest
