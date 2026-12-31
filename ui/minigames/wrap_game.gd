extends DrawnGame
## Gift wrapping: hold to pull the ribbon, let go inside the gold band.

@export var names: PackedStringArray = ["Nanay", "Ate", "Bunso", "Lolo"]
@export var pull_speed := 0.6

var _done := 0
var _pull := 0.0
var _holding := false


func _on_start() -> void:
	_done = 0
	_pull = 0.0


func _band() -> Vector2:
	var width := 0.2 - 0.025 * _done
	return Vector2(0.72 - width / 2.0, 0.72 + width / 2.0)


func _process(delta: float) -> void:
	super(delta)
	if not active:
		return
	var down := Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if down:
		_holding = true
		_pull = minf(_pull + pull_speed * delta, 1.0)
	elif _holding:
		_release()


func _release() -> void:
	_holding = false
	if _pull >= _band().x and _pull <= _band().y:
		Audio.play_sfx("cloth_fold")
		_done += 1
		pop(size / 2.0 - Vector2(0, 40))
		if _done >= names.size():
			finish()
	else:
		Audio.play_sfx("minigame_miss")
		miss()
	_pull = 0.0


func _draw() -> void:
	super()
	var c := size / 2.0
	var box := Rect2(c - Vector2(100, 120), Vector2(200, 160))
	draw_rect(box, Color(0.65, 0.15, 0.12))
	draw_rect(Rect2(c.x - 14, box.position.y, 28, box.size.y * _pull), GOLD)
	draw_rect(Rect2(box.position.x, c.y - 54, box.size.x * _pull, 28), GOLD)
	var bar := Rect2(c.x - 250, c.y + 90, 500, 28)
	draw_rect(bar, Color(0.2, 0.15, 0.12))
	var band := _band()
	draw_rect(Rect2(bar.position.x + 500 * band.x, bar.position.y, 500 * (band.y - band.x), 28), GOLD)
	draw_rect(Rect2(bar.position.x + 500 * _pull - 3, bar.position.y - 8, 6, 44), CREAM)
	text("Regalo para kay %s  (%d / %d)" % [names[mini(_done, names.size() - 1)], _done, names.size()], c.y + 165, 28)

	draw_pop()
