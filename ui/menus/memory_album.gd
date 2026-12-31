class_name MemoryAlbum
extends ColorRect
## The album in the pause menu. A page fills in after each memory.

const PAGES := [
	# flag, photo, line
	["level_1_done", "family", "The first one. Everybody was loud, and nobody was leaving."],
	["level_2_done", "tatay", "Handmade gifts. Tatay pretended it didn't bother him."],
	["level_3_done", "nanay", "The year Nanay left with one big bag. She said she'd call."],
	["level_4_done", "lolo", "The quiet one. His chair, his song, and us not knowing what to say."],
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
		photo.custom_minimum_size = Vector2(110, 90)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
