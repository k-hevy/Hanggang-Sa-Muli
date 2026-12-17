extends Node

signal flag_changed(flag: StringName)

var flags := {}

func set_flag(flag: StringName, value := true) -> void:
	flags[flag] = value
	flag_changed.emit(flag)

func has_flag(flag: StringName) -> bool:
	return flags.get(flag, false)
