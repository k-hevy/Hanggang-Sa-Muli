extends CanvasLayer
class_name PhoneUI
## The phone screen. It doesn't know the story: other nodes call it.
##   await phone.play_chat(PackedStringArray(["Nanay: Uuwi ka ba?"]))
##   await phone.ask_reply("Opo, nandito ako.")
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
	reply_button.hide()
	call_button.hide()
	call_status.hide()
	reply_button.pressed.connect(_on_reply_pressed)
	call_button.pressed.connect(_on_call_pressed)
	# keep the newest message in view
	var bar := scroll.get_v_scroll_bar()
	bar.changed.connect(func(): scroll.scroll_vertical = int(bar.max_value))


func open() -> void:
	_set_player_can_move(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()


func close() -> void:
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_player_can_move(true)


func add_message(sender: String, text: String, from_me: bool = false) -> void:
	var label := Label.new()
	label.text = text if sender == "" else "%s: %s" % [sender, text]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 300
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if from_me else HORIZONTAL_ALIGNMENT_LEFT
	messages.add_child(label)


## Lines look like "Nanay: Uuwi ka ba?"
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
	add_message("Ikaw", reply_button.text, true)
	reply_sent.emit(reply_button.text)


func _on_call_pressed() -> void:
	call_button.hide()
	call_status.text = "Calling..."
	call_status.show()
	Audio.play_sfx("phone_ring")
	call_started.emit()
	await get_tree().create_timer(ring_time).timeout
	call_status.text = "No answer."
	await get_tree().create_timer(1.0).timeout
	call_status.hide()
	call_unanswered.emit()


func _set_player_can_move(value: bool) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.can_move = value
