class_name Flags
extends RefCounted
## Every flag name in the game lives here. Type "Flags." and autocomplete lists them all.

const ALL: Array[StringName] = [MISTLETOE, ALL_TASKS_DONE, DOOR_OPEN]   # add new flags here too
const MISTLETOE := &"mistletoe"
const ALL_TASKS_DONE := &"all_tasks_done"
const DOOR_OPEN := &"door_open"


## Every finished task sets "<task_id>_done".
static func done(task_id: StringName) -> StringName:
	return StringName(str(task_id, "_done"))
