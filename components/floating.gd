extends Node
## Makes its parent hover: bobs up and down and turns gently.

var lift := 0.0    ## how far above its own spot it floats
var bob := 0.06
var sway := 0.6    ## radians to each side
var _home: Transform3D
var _time := 0.0


func _ready() -> void:
	_home = (get_parent() as Node3D).transform


func _process(delta: float) -> void:
	_time += delta
	var thing := get_parent() as Node3D
	thing.position = _home.origin + Vector3.UP * (lift + sin(_time * 2.2) * bob)
	thing.basis = Basis(Vector3.UP, sin(_time * 1.3) * sway) * _home.basis


## Flies `thing` up in front of the camera with one spin, like holding it up to look at it.
static func present(thing: Node3D, time := 0.9) -> void:
	var camera := thing.get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := thing.global_position
	var to := camera.global_position - camera.global_basis.z * 0.75 - camera.global_basis.y * 0.12
	var start := thing.global_basis
	var tween := thing.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float) -> void:
		thing.global_position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.15
		thing.global_basis = Basis(Vector3.UP, t * TAU) * start, 0.0, 1.0, time)
