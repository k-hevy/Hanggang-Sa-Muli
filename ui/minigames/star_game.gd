extends DrawnGame
## The parol: each bulb you click also flips its two neighbours. Light all five.

var _moves := 0
var _on: Array[bool] = [true, true, true, true, true]


func _on_start() -> void:
	_moves = 0
	_on.assign([true, true, true, true, true])
	for i in [0, 2, 3]:   # a fixed scramble, three clicks from solved
		_flip(i)


func _flip(i: int) -> void:
	for j in [i - 1, i, i + 1]:
		var k := posmod(j, 5)
		_on[k] = not _on[k]


func _spot(i: int) -> Vector2:
	return size / 2.0 + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 150.0


func _gui_input(event: InputEvent) -> void:
	if not clicked(event):
		return
	for i in 5:
		if event.position.distance_to(_spot(i)) < 36.0:
			Audio.play_sfx("light_switch")
			_flip(i)
			pop(_spot(i))
			if not _on.has(false):
				finish()
				return
			_moves += 1
			if _moves >= 8:
				fail()


func _draw() -> void:
	super()
	text("Galaw na natitira: %d" % (8 - _moves), size.y - 90, 24)
	for i in 5:
		draw_line(_spot(i), _spot((i + 2) % 5), GOLD.darkened(0.3), 6.0, true)
	for i in 5:
		if _on[i]:
			draw_circle(_spot(i), 48.0, Color(GOLD, 0.3))
		draw_circle(_spot(i), 30.0, GOLD if _on[i] else Color(0.25, 0.2, 0.18))

	draw_pop()
