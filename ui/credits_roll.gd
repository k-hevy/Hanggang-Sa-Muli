class_name CreditsRoll
extends CanvasLayer
## After the title card: one picture for each memory, then the credits.
## Click or press E to move on. Edit CREDITS to change the last page.

const CREDITS := """Hanggang Sa Muli
Made for Jame Gam 2026

Suitcase model by itachiill, CC BY 4.0
creativecommons.org/licenses/by/4.0
Dialogue Manager by Nathan Hoad (MIT)
Edu QLD Beginner font (SIL Open Font License)
Character animations from Mixamo (Adobe)

Full credits on the game's itch.io page.

Thank you for coming home."""

@export var page_seconds := 5.0

var _next := false


func _ready() -> void:
	layer = 60   # above the title card


func play() -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	for page: Array in MemoryAlbum.PAGES:
		await _page(back, load("res://assets/portraits/%s.jpg" % page[1]), page[2], page_seconds)
	await _page(back, null, CREDITS, page_seconds * 2.0)


func _page(back: Control, photo: Texture2D, words: String, seconds: float) -> void:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	centre.add_child(column)
	if photo:
		var picture := TextureRect.new()
		picture.texture = photo
		picture.custom_minimum_size = Vector2(520, 380)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		column.add_child(picture)
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	column.add_child(label)
	centre.modulate.a = 0.0
	create_tween().tween_property(centre, "modulate:a", 1.0, 0.8)
	_next = false
	var left := seconds
	while left > 0.0 and not _next:
		await get_tree().process_frame
		left -= get_process_delta_time()
	var out := create_tween()
	out.tween_property(centre, "modulate:a", 0.0, 0.4)
	await out.finished
	centre.queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed):
		_next = true
		get_viewport().set_input_as_handled()
