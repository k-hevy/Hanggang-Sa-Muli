extends PanelContainer
## The little button that pops up next to whatever you are looking at: a key cap and what it does.
## A prompt written "Verb: Thing" shows the verb big and the thing small under it.

const GOLD := Color(1.0, 0.78, 0.4)
const CREAM := Color(1.0, 0.95, 0.83)
const INK := Color(0.16, 0.09, 0.06)

var _verb := Label.new()
var _thing := Label.new()
var _tween: Tween
var _open := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := _box(Color(0.13, 0.08, 0.06, 0.92), GOLD, 13, 2)
	back.set_content_margin_all(6.0)
	back.content_margin_right = 14.0
	back.shadow_color = Color(0, 0, 0, 0.45)
	back.shadow_size = 10
	add_theme_stylebox_override("panel", back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	add_child(row)
	var key := Label.new()
	key.text = "E"
	key.custom_minimum_size = Vector2(32, 32)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.add_theme_font_size_override("font_size", 20)
	key.add_theme_color_override("font_color", INK)
	var cap := _box(CREAM, GOLD.darkened(0.35), 10, 0)
	cap.border_width_bottom = 4   # looks like a key you can push
	key.add_theme_stylebox_override("normal", cap)
	row.add_child(key)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_verb.add_theme_font_size_override("font_size", 19)
	_verb.add_theme_color_override("font_color", CREAM)
	words.add_child(_verb)
	_thing.add_theme_font_size_override("font_size", 14)
	_thing.add_theme_color_override("font_color", GOLD)
	words.add_child(_thing)
	for child: Control in [row, key, words, _verb, _thing]:
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _box(fill: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style


## "" closes it.
func show_prompt(text: String) -> void:
	if _tween:
		_tween.kill()
	_open = text != ""
	if not _open:
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 0.0, 0.1)
		_tween.tween_callback(hide)
		return
	var parts := text.split(": ", true, 1)
	_verb.text = parts[0]
	_thing.visible = parts.size() > 1
	_thing.text = parts[1] if parts.size() > 1 else ""
	reset_size()
	Audio.play_sfx("card_hover", -6.0)
	show()
	_follow(1.0)
	modulate.a = 0.0
	scale = Vector2.ONE * 0.6
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, 0.12)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if visible and _open:
		_follow(1.0 - exp(-14.0 * delta))


## Sits over the thing itself, but never far from the middle of the screen.
func _follow(weight: float) -> void:
	var screen := get_viewport_rect().size
	var at := screen / 2.0 + Vector2(0, 90)
	var camera := get_viewport().get_camera_3d()
	var player := Player.current
	if camera and player and player.interactor.target():
		var point := player.interactor.aim_point()
		if not camera.is_position_behind(point):
			at = camera.unproject_position(point)
	at = at.clamp(screen * Vector2(0.28, 0.3), screen * Vector2(0.72, 0.78))
	pivot_offset = size / 2.0
	position = position.lerp(at - size / 2.0, weight)
