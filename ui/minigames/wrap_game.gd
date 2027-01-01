extends DrawnGame
## Gift wrapping. Hold to pull the ribbon, let go inside the gold band. Every gift
## needs two ribbons, the band gets thinner, and from the second gift it moves.

@export var names: PackedStringArray = ["Nanay", "Ate", "Bunso", "Lolo"]
@export var pull_speed := 0.85

const BAR := Rect2(340, 500, 600, 34)
const PAPERS := [Color(0.75, 0.16, 0.16), Color(0.18, 0.46, 0.27), Color(0.2, 0.34, 0.66), Color(0.55, 0.24, 0.52)]

var _done := 0       # finished ribbons: two per gift
var _pull := 0.0
var _holding := false
var _armed := false  # the button must be up once before a pull counts
var _creak: AudioStreamPlayer   # the ribbon sound, only while pulling


func _stop_creak() -> void:
	if is_instance_valid(_creak):
		_creak.queue_free()
	_creak = null


func _ready() -> void:
	super()
	helper = "tatay"
	how_to = ["Hold E or the mouse to pull the ribbon.", "Let go while the knob is inside the gold.", "Each gift needs two ribbons, and the gold never stays still."]
	cheers = ["Tatay: Clean! Very clean.", "Tatay: Look at those hands.", "Tatay: Better than mine."]
	oops = ["Tatay: Oops, too loose.", "Tatay: Easy, we only have one roll.", "Me: Almost..."]


func _on_start() -> void:
	help = "Hold E or the mouse to pull. Let go inside the gold"
	_done = 0
	_pull = 0.0
	_holding = false
	_armed = false
	_stop_creak()


func _on_leave() -> void:
	_holding = false
	_stop_creak()


func _gift() -> int:
	return mini(_done / 2, names.size() - 1)


func _band() -> Vector2:
	var width := 0.11 - 0.014 * _gift() + 0.015 * mini(fails, 3)
	var center := 0.66 + sin(clock * (1.2 + 0.45 * _gift())) * 0.2   # it moves from the first gift
	return Vector2(center - width / 2.0, center + width / 2.0)


func tick(delta: float) -> void:
	var down := Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not down:
		if _holding:
			_release()
		_armed = true
	elif _armed:
		if not _holding:
			_creak = Audio.play_sfx("ribbon_pull")
		_holding = true
		_pull += pull_speed * (1.0 + 0.15 * _gift()) * delta
		if _pull >= 1.0:
			_caption("Me: It ripped!")
			_stop_creak()
			Audio.play_sfx("paper_rip")
			_armed = false
			_holding = false
			_pull = 0.0
			miss()


func _release() -> void:
	_holding = false
	_stop_creak()
	var band := _band()
	if _pull >= band.x and _pull <= band.y:
		_done += 1
		Audio.play_varied("ribbon_tie")
		Audio.play_sfx("minigame_hit", -6.0)
		pop(Vector2(640, 330))
		cheer()
		if _done % 2 == 0:
			say_step()
			Audio.play_sfx("ornament_hang")   # that present is finished
		_pull = 0.0
		if _done >= names.size() * 2:
			help = ""
			finish()
	else:
		_pull = 0.0
		miss()


func paint() -> void:
	var gift := _gift()
	var half := _done % 2   # 0 = pulling the upright ribbon, 1 = the one across
	var wrapped := _done >= names.size() * 2
	box(Rect2(200, 438, 880, 24), WOOD.lightened(0.15), 8)
	# finished presents pile up on the left
	for i in _done / 2:
		var at := Vector2(190 + (i % 2) * 100, 372 - (i / 2) * 76)
		_present(Rect2(at, Vector2(86, 64)), PAPERS[i % 4], 1.0, 1.0, true)
	var r := Rect2(510, 250, 260, 190)
	var up := 1.0 if half == 1 or wrapped else _pull
	var across := 1.0 if wrapped else (_pull if half == 1 else 0.0)
	_present(r, PAPERS[gift % 4], up, across, wrapped)
	# name tag
	var swing := sin(clock * 2.0) * 6.0
	draw_line(Vector2(770, 270), Vector2(860 + swing, 300), GOLD, 3.0, true)
	box(Rect2(835 + swing, 290, 190, 82), CREAM, 14, GOLD.darkened(0.2), 3)
	label("For", Vector2(930 + swing, 314), 22, INK)
	label(names[gift], Vector2(930 + swing, 348), 34, RED)
	# pull meter
	box(BAR.grow(6), Color(0, 0, 0, 0.6), 22)
	box(BAR, Color(0.32, 0.2, 0.16), 17)
	var band := _band()
	var zone := Rect2(BAR.position.x + BAR.size.x * band.x, BAR.position.y, BAR.size.x * (band.y - band.x), BAR.size.y)
	box(zone.grow(3), Color(GOLD, 0.35), 8)
	box(zone, GOLD, 6)
	if _pull > 0.02:
		box(Rect2(BAR.position, Vector2(BAR.size.x * _pull, BAR.size.y)), Color(CREAM, 0.35), 17)
	var knob := Vector2(BAR.position.x + BAR.size.x * _pull, BAR.get_center().y)
	draw_circle(knob, 22.0, RED)
	draw_circle(knob, 10.0, CREAM)
	label("Ribbon %d / %d" % [mini(_done + 1, names.size() * 2), names.size() * 2], Vector2(230, 200), 28, GOLD)


func _present(r: Rect2, paper: Color, up: float, across: float, bow: bool) -> void:
	var lid := Vector2(r.size.x * 0.12, r.size.y * 0.22)
	draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(lid.x, -lid.y),
			Vector2(r.end.x + lid.x, r.position.y - lid.y), Vector2(r.end.x, r.position.y)]), paper.lightened(0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, r.position.y), Vector2(r.end.x + lid.x, r.position.y - lid.y),
			Vector2(r.end.x + lid.x, r.end.y - lid.y), r.end]), paper.darkened(0.28))
	box(r, paper, 4)
	for x in 5:
		for y in 3:
			star(r.position + r.size * Vector2(0.11 + x * 0.195, 0.18 + y * 0.32), r.size.x * 0.032, Color(1, 1, 1, 0.22))
	var w := r.size.x * 0.1
	if up > 0.0:
		draw_rect(Rect2(r.get_center().x - w / 2.0, r.end.y - r.size.y * up, w, r.size.y * up), GOLD)
	if across > 0.0:
		draw_rect(Rect2(r.position.x, r.get_center().y - w / 2.0, r.size.x * across, w), GOLD)
	if bow:
		var top := Vector2(r.get_center().x + lid.x / 2.0, r.position.y - lid.y / 2.0)
		for side: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([top, top + Vector2(side * w * 2.0, -w * 1.3), top + Vector2(side * w * 2.2, w * 0.3)]), GOLD)
		draw_circle(top, w * 0.45, GOLD.darkened(0.15))
