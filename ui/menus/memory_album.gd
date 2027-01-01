class_name MemoryAlbum
extends ColorRect
## The album in the pause menu. A page fills in after each memory.

const PAGES := [
	# flag, photo, line
	["level_1_done", "album_1", "Ten years ago. Everybody was loud, and nobody was leaving."],
	["level_2_done", "album_2", "Small gifts, a new cough, and a flyer about working abroad."],
	["level_3_done", "album_3", "Two suitcases. They said two years."],
	["level_4_done", "album_4", "The quiet one. His chair, and everyone getting ready to go."],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.06, 0.08, 0.14, 0.97)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	centre.add_child(page)
	page.add_child(_words("Memory album", 34))
	var notes := 0
	for i in PAGES.size():
		var done := GameState.has_flag(PAGES[i][0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var photo := TextureRect.new()
		photo.custom_minimum_size = Vector2(144, 108)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if done:
			photo.texture = load("res://assets/portraits/%s.jpg" % PAGES[i][1])
		row.add_child(photo)
		var line := _words(PAGES[i][2] if done else "An empty page.", 22)
		line.custom_minimum_size.x = 520
		line.autowrap_mode = TextServer.AUTOWRAP_WORD
		row.add_child(line)
		page.add_child(row)
		if GameState.has_flag("note_%d" % (i + 1)):
			notes += 1
	page.add_child(_words("Lolo's notes found: %d / 4" % notes, 22))
	var back := Button.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 200
	back.pressed.connect(queue_free)
	page.add_child(back)
	back.grab_focus()


func _words(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label
