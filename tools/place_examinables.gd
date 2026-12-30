@tool
extends EditorScript
## Places the examinables in whichever scene is open: main, level_1, level_2, level_3 or level_4.
## Open the scene, then run this from the script editor (File > Run). Save the scene afterwards.
## Safe to run again: a title that already exists in the scene is left alone.
##
## Each row is  title: {settings}
##   pos   = where the examinable node goes
##   size  = box only (the object is already in the house); the box is centred on pos
##   model = adds a prop model standing on pos (yaw, scale optional)
##   who   = adds characters: [character key, offset from pos, yaw, scale]

const EXAMINABLE := "res://entities/props/examinables/examinable.tscn"
const POSE := "res://components/character_pose.gd"
const SPINNER := "res://components/spinner.gd"
const PROPS := "res://assets/kit/props/"
const KIT := 0.78
const PADDING := 0.08      ## how much bigger than the object the box is
const MIN_SIDE := 0.25     ## tiny objects still need something easy to aim at

const PEOPLE := {
	"lolo": "res://entities/characters/lolo/character_32.tscn",
	"bunso": "res://entities/characters/bunso/character_40_female.tscn",
	"ate": "res://entities/characters/tita1/character_36_female.tscn",
	"tatay": "res://entities/characters/tatay/Character_Male_52.fbx",
}

const SCENES := {
	"main": {
		"dialogue": "res://data/dialogue/opening.dialogue",
		"balloon": "res://ui/balloons/balloon_cold.tscn",
		"items": {
			"clock": {"pos": Vector3(-3.2, 1.9, -4.45), "size": Vector3(0.62, 0.62, 0.14)},
			"fan": {"pos": Vector3(-5.6, 0.0, 1.9), "model": "fan", "yaw": 90.0, "spin": true},
			"fridge": {"pos": Vector3(0.51, 0.99, 3.4), "size": Vector3(0.94, 2.02, 1.22)},
			"table": {"pos": Vector3(-3.0, 0.36, 1.0), "size": Vector3(1.58, 0.72, 1.06)},
			"box": {"pos": Vector3(-5.5, 0.0, -2.65), "model": "box", "scale": KIT},
			"photos": {"pos": Vector3(-5.93, 1.7, -1.05), "size": Vector3(0.14, 0.96, 0.96)},
			"window": {"pos": Vector3(0.0, 1.5, -4.45), "size": Vector3(1.2, 1.0, 0.14)},
			"door": {"pos": Vector3(-1.2, 1.3, -4.45), "size": Vector3(0.46, 0.8, 0.14)},
			"lolo_room": {"pos": Vector3(1.5, 0.35, -1.45), "size": Vector3(0.58, 0.68, 0.44)},
			"tree": {"pos": Vector3(-5.2, 1.2, -3.9), "size": Vector3(1.4, 2.3, 1.4)},
			"tv": {"pos": Vector3(0.69, 0.56, -2.4), "size": Vector3(0.58, 1.02, 1.36)},
			"cookies": {"pos": Vector3(-0.86, 0.6, -2.37), "size": Vector3(0.68, 0.24, 0.68)},
			"teddy": {"pos": Vector3(5.3, 0.75, 4.7), "size": Vector3(0.6, 0.7, 0.66)},
		},
	},
	"level_1": {
		"dialogue": "res://data/dialogue/level_1.dialogue",
		"balloon": "res://ui/balloons/balloon_warm.tscn",
		"items": {
			"table": {"pos": Vector3(-3.0, 0.36, 1.0), "size": Vector3(1.58, 0.72, 1.06)},
			"sala": {"pos": Vector3(-2.1, 0.46, -2.4), "size": Vector3(0.98, 0.92, 1.94)},
			"lolo_song": {"pos": Vector3(0.0, 0.0, -2.45), "who": [["lolo", Vector3.ZERO, -90.0, 1.0]]},
			"kids": {"pos": Vector3(-3.65, 0.0, -2.45), "who": [
				["bunso", Vector3(0, 0, -0.4), 0.0, 0.65], ["ate", Vector3(0, 0, 0.4), 180.0, 0.8]]},
			"parol": {"pos": Vector3(0.0, 1.8, -4.35), "model": "parol", "scale": 0.85},
			"spaghetti": {"pos": Vector3(-3.4, 0.66, 1.0), "model": "plate", "scale": KIT},
		},
	},
	"level_2": {
		"dialogue": "res://data/dialogue/level_2.dialogue",
		"balloon": "res://ui/balloons/balloon_warm.tscn",
		"items": {
			"piggybank": {"pos": Vector3(-3.0, 0.66, 1.0), "model": "piggyBank"},
			"medicine": {"pos": Vector3(-5.5, 0.5, -0.9), "model": "bottle1", "scale": KIT},
			"calendar": {"pos": Vector3(-4.0, 1.5, 2.43), "model": "calendar", "yaw": 90.0},
			"bills": {"pos": Vector3(-2.55, 0.66, 0.8), "model": "book", "scale": KIT, "yaw": 20.0},
			"handmade": {"pos": Vector3(-4.1, 0.0, -3.0), "model": "Gift_Box_Large_Plaid"},
			"lolo_blanket": {"pos": Vector3(-3.1, 0.0, -2.9), "who": [["lolo", Vector3.ZERO, 45.0, 1.0]]},
			"radio": {"pos": Vector3(0.65, 0.73, -1.9), "model": "radio", "scale": KIT, "yaw": -90.0},
		},
	},
	"level_3": {
		"dialogue": "res://data/dialogue/level_3.dialogue",
		"balloon": "res://ui/balloons/balloon_warm.tscn",
		"items": {
			"photo": {"pos": Vector3(5.9, 1.6, 0.25), "size": Vector3(0.14, 0.92, 0.8)},
			"lolo_room": {"pos": Vector3(3.5, 0.0, 3.9), "who": [["lolo", Vector3.ZERO, 180.0, 1.0]]},
			"luggage": {"pos": Vector3(4.85, 0.0, -3.25), "model": "suitcase__itachi_justlogo921"},
			"passport": {"pos": Vector3(5.2, 1.0, -4.15), "model": "book", "scale": KIT},
			"bunso": {"pos": Vector3(3.8, 0.0, -1.5), "who": [["bunso", Vector3.ZERO, -45.0, 0.65]]},
			"tatay_door": {"pos": Vector3(-2.95, 0.0, -4.15), "who": [["tatay", Vector3.ZERO, 20.0, 1.0]]},
			"taxi": {"pos": Vector3(-4.6, 1.5, -4.45), "size": Vector3(1.2, 1.0, 0.14)},
		},
	},
	"level_4": {
		"dialogue": "res://data/dialogue/level_4.dialogue",
		"balloon": "res://ui/balloons/balloon_warm.tscn",
		"items": {
			"chair": {"pos": Vector3(-0.8, 0.47, -3.85), "size": Vector3(1.18, 0.94, 0.98)},
			"photo": {"pos": Vector3(0.65, 0.73, -1.9), "model": "photoFrame", "yaw": -90.0},
			"siblings": {"pos": Vector3(-3.65, 0.0, -2.45), "who": [
				["bunso", Vector3(0, 0, -0.4), 60.0, 1.0], ["ate", Vector3(0, 0, 0.4), 90.0, 0.95]]},
			"phone_nanay": {"pos": Vector3(-0.75, 0.52, -2.15), "model": "phone", "scale": KIT},
			"food": {"pos": Vector3(-3.0, 0.66, 1.0), "model": "plate", "scale": KIT},
			"candle": {"pos": Vector3(0.65, 0.73, -2.85), "model": "candle"},
			"drawer": {"pos": Vector3(5.2, 0.6, -4.05), "size": Vector3(1.0, 0.5, 0.18)},
		},
	},
}


func _run() -> void:
	var root := get_scene()
	if root == null:
		printerr("Open main.tscn or a level scene first.")
		return
	place(root)
	EditorInterface.mark_scene_as_unsaved()


static func place(root: Node) -> void:
	var key := root.scene_file_path.get_file().get_basename()
	if not SCENES.has(key):
		printerr("Nothing to place in '%s'. Open main or level_1..4." % key)
		return
	var data: Dictionary = SCENES[key]
	var host: Node = root.get_node_or_null("World") if key == "main" else root
	var folder := host.get_node_or_null("Examinables") as Node3D
	if folder == null:
		folder = Node3D.new()
		folder.name = "Examinables"
		_adopt(host, folder, root)

	var existing := {}
	for node in folder.get_children():
		existing[node.get("title")] = true

	var added := 0
	for title: String in data.items:
		if existing.has(title):
			print("  skipped (already there): ", title)
			continue
		_add_one(root, folder, title, data.items[title], data)
		added += 1
	print("%s: added %d examinables." % [key, added])


static func _add_one(root: Node, folder: Node3D, title: String, item: Dictionary, data: Dictionary) -> void:
	var ex: Node3D = load(EXAMINABLE).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	ex.name = title
	ex.position = item.pos
	_adopt(folder, ex, root)
	root.set_editable_instance(ex, true)   # so the changes to Collision and Visual are saved
	ex.set("dialogue", load(data.dialogue))
	ex.set("title", title)
	ex.set("balloon_scene", load(data.balloon))
	ex.set("prompt_text", "Look")

	var bounds := AABB()
	if item.has("model"):
		bounds = _add_model(root, ex, item)
	elif item.has("who"):
		bounds = _add_people(root, ex, item.who)
	else:
		bounds = AABB(-item.size / 2.0, item.size)

	var box := BoxShape3D.new()   # a new one each time, never the shared one
	box.size = bounds.size
	var collision := ex.get_node("Collision") as CollisionShape3D
	collision.shape = box
	collision.position = bounds.get_center()

	var placeholder := ex.get_node("Visual") as MeshInstance3D
	placeholder.visible = false
	print("  added: ", title)


## Adds the prop model and returns the box that wraps it (in the examinable's space).
static func _add_model(root: Node, ex: Node3D, item: Dictionary) -> AABB:
	var path: String = PROPS + item.model + ".glb"
	if not ResourceLoader.exists(path):
		printerr("  MISSING model %s - add it under '%s' by hand." % [path, ex.name])
		return AABB(Vector3(-0.3, -0.3, -0.1), Vector3(0.6, 0.6, 0.2))
	var model: Node3D = load(path).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	model.name = "Model"
	model.scale = Vector3.ONE * float(item.get("scale", 1.0))
	model.rotation_degrees.y = item.get("yaw", 0.0)
	_adopt(ex, model, root)

	if item.get("spin", false):
		_add_helper(root, ex, "Spinner", SPINNER)

	var bounds := _measure(ex, model)
	var size := (bounds.size + Vector3.ONE * PADDING).max(Vector3.ONE * MIN_SIDE)
	var center := bounds.get_center()
	if bounds.position.y > -0.05:   # it stands on something: don't let the box sink into it
		center.y = bounds.position.y + size.y / 2.0
	return AABB(center - size / 2.0, size)


static func _add_people(root: Node, ex: Node3D, people: Array) -> AABB:
	var bounds := AABB()
	var first := true
	for row: Array in people:
		var person: Node3D = load(PEOPLE[row[0]]).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		person.name = String(row[0]).capitalize()
		person.position = row[1]
		person.rotation_degrees.y = row[2]
		person.scale = Vector3.ONE * float(row[3])
		_adopt(ex, person, root)

		var size := Vector3(0.6, 1.75, 0.5) * float(row[3])
		var body := AABB(person.position - Vector3(size.x / 2.0, 0.0, size.z / 2.0), size)
		bounds = body if first else bounds.merge(body)
		first = false

	# Tatay's raw model is already posed; everyone else needs their arms lowered.
	if people[0][0] != "tatay":
		for person in ex.get_children():
			if person.name != "Collision" and person.name != "Visual":
				_add_helper(root, person, "CharacterPose", POSE)
	return bounds


static func _add_helper(root: Node, parent: Node, node_name: String, script_path: String) -> void:
	if not ResourceLoader.exists(script_path):
		printerr("  MISSING %s - add %s by hand." % [script_path, node_name])
		return
	var helper := Node.new()
	helper.set_script(load(script_path))
	helper.name = node_name
	_adopt(parent, helper, root)


static func _adopt(parent: Node, child: Node, root: Node) -> void:
	parent.add_child(child, true)
	child.owner = root   # without an owner the node is not saved into the scene


## Bounding box of every mesh under `model`, in `ex`'s local space.
static func _measure(ex: Node3D, model: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var node: Node = mesh
		while node != ex:
			t = (node as Node3D).transform * t
			node = node.get_parent()
		var box: AABB = t * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result
