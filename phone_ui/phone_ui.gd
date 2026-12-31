extends CanvasLayer
class_name PhoneUI
## The phone screen. It doesn't know the story: other nodes call it.
##   await phone.play_chat(PackedStringArray(["Nanay: Are you coming home?"]))
##   await phone.ask_reply("Yes, I'm here.")
##   await phone.offer_call("Nanay")      # returns after "No answer."

signal reply_sent(text: String)
signal call_started
signal call_unanswered

@export var ring_time: float = 4.0
@export var message_delay: float = 0.9

@onready var scroll: ScrollContainer = %Scroll
@onready var messages: VBoxContainer = %Messages
@onready var reply_button: Button = %ReplyButton
@onready var call_button: Button = %CallButton
@onready var call_status: Label = %CallStatus


func _ready() -> void:
	hide()
	var frame := _box(Color(0.09, 0.06, 0.05), 36, 14)
	frame.border_color = Color(0.02, 0.02, 0.02)
	frame.set_border_width_all(10)
	$Phone.add_theme_stylebox_override("panel", frame)
	var column: VBoxContainer = $Phone/VBoxContainer
	column.offset_left = 22
	column.offset_top = 22
	column.offset_right = -22
	column.offset_bottom = -22
	var header: Label = $Phone/VBoxContainer/Label
	header.text = "Family ♥"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 30)
	call_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	call_status.add_theme_font_size_override("font_size", 30)
	reply_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply_button.hide()
	call_button.hide()
	call_status.hide()
	reply_button.pressed.connect(_on_reply_pressed)
	call_button.pressed.connect(_on_call_pressed)
	# keep the newest message in view
	var bar := scroll.get_v_scroll_bar()
	bar.changed.connect(func(): scroll.scroll_vertical = int(bar.max_value))


func open() -> void:
	Player.freeze(self, true)
	show()


func close() -> void:
	hide()
	Player.unfreeze(self)


func add_message(sender: String, text: String, from_me: bool = false) -> void:
	var label := Label.new()
	label.text = text if sender == "" else "%s: %s" % [sender, text]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 240
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", _box(Color(0.55, 0.33, 0.12) if from_me else Color(0.23, 0.17, 0.14), 16, 12))
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if from_me else Control.SIZE_SHRINK_BEGIN
	bubble.add_child(label)
	messages.add_child(bubble)
	if not from_me:
		Audio.play_sfx("phone_message")


func _box(color: Color, radius: int, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(margin)
	return box


## Lines look like "Nanay: Are you coming home?"
func play_chat(lines: PackedStringArray) -> void:
	for line in lines:
		var parts := line.split(": ", true, 1)
		if parts.size() == 2:
			add_message(parts[0], parts[1])
		else:
			add_message("", line)
		await get_tree().create_timer(message_delay).timeout


func ask_reply(text: String) -> void:
	reply_button.text = text
	reply_button.show()
	reply_button.grab_focus()
	await reply_sent


func offer_call(contact: String) -> void:
	call_button.text = "Call %s" % contact
	call_button.show()
	call_button.grab_focus()
	await call_unanswered


func _on_reply_pressed() -> void:
	reply_button.hide()
	add_message("Me", reply_button.text, true)
	Audio.play_sfx("phone_send")
	reply_sent.emit(reply_button.text)


func _on_call_pressed() -> void:
	call_button.hide()
	call_status.text = "Calling..."
	call_status.show()
	Audio.play_sfx("videocall_ring")
	call_started.emit()
	await get_tree().create_timer(ring_time).timeout
	call_status.text = "No answer."
	await get_tree().create_timer(1.0).timeout
	call_status.hide()
	call_unanswered.emit()
