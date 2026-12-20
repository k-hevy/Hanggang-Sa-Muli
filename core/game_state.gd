extends Node

signal flag_changed(flag: StringName)

var _flags: Dictionary[StringName, bool] = {}

func set_flag(flag: StringName, value := true) -> void:
	if _flags.get(flag, false) == value:
		return   # nothing changed, so don't wake every listener
	_flags[flag] = value
	flag_changed.emit(flag)


func has_flag(flag: StringName) -> bool:
	return _flags.get(flag, false)


func reset() -> void:   # for "restart game" later
	_flags.clear()
