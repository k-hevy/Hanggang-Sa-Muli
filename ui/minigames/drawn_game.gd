class_name DrawnGame
extends Minigame
## Base for minigames that draw themselves: dim backdrop, title and a help line.

const GOLD := Color(1.0, 0.75, 0.35)
const CREAM := Color(1.0, 0.95, 0.85)

@export var title := ""
@export var help := ""


func _ready() -> void:
	super()
	needs_cursor = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


var _pop_at := Vector2.ZERO
var _pop := 0.0   # 1 = just succeeded, fades to 0


func pop(at: Vector2) -> void:
	_pop_at = at
	_pop = 1.0
	say_step()


## A burst of sparks; call last in _draw so it sits on top.
func draw_pop() -> void:
	if _pop <= 0.0:
		return
	for i in 10:
		var dir := Vector2.from_angle(TAU * i / 10.0)
		draw_line(_pop_at + dir * (30.0 + 70.0 * (1.0 - _pop)), _pop_at + dir * (45.0 + 85.0 * (1.0 - _pop)), Color(GOLD, _pop), 5.0, true)


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta * 2.0, 0.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.02, 0.8))
	text(title, 90, 46, GOLD)
	text(help, size.y - 50, 24)


func text(words: String, y: float, font_size: int, color := CREAM, x := 0.0, width := -1.0) -> void:
	draw_string(get_theme_default_font(), Vector2(x, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x if width < 0 else width, font_size, color)


func clicked(event: InputEvent) -> bool:
	return active and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
