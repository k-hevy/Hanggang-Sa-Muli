extends Control
class_name Minigame
## Base for every flashback activity. Flashback only needs a `solved` signal and a `start()` method.
## To make a new minigame: extend this, override _on_start(), and call finish() when the player wins.

signal solved
signal failed

@export var lock_player: bool = true
## Click-based games turn this on so the mouse cursor appears.
@export var needs_cursor: bool = false

var active := false


func _ready() -> void:
	hide()


func start() -> void:
	active = true
	show()
	if lock_player:
		Player.freeze(self, needs_cursor)
	get_tree().call_group(&"hud", "hide")
	_on_start()
	Audio.play_sfx("minigame_start")


## Override in the minigame to build its UI or reset its state.
func _on_start() -> void:
	pass


## Call this when the player wins.
func finish() -> void:
	active = false
	Audio.play_sfx("minigame_solved")
	if lock_player:
		Player.unfreeze(self)
	await get_tree().create_timer(0.4).timeout
	hide()
	get_tree().call_group(&"hud", "show")
	solved.emit()
