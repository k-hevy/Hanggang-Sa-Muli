extends CanvasLayer

@onready var anim: AnimationPlayer = $AnimationPlayer

func fade_out() -> void:
	anim.play("to_white")
	await anim.animation_finished

func fade_in() -> void:
	anim.play("from_white")
	await anim.animation_finished
