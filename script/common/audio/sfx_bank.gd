class_name SfxBank extends Resource
## One cue -> many streams. Generated from `res://asset/audio/sfx/<cue>/`
## by `tools/build_sfx_bank.py`; never hand-written.
##
## Keeping the cue table in a resource (instead of scanning the folder at
## runtime) is what makes the game work in an exported build: imported audio
## lives under `.godot/imported/` with hashed names, so `DirAccess` on
## `res://asset/audio/sfx/` finds nothing there.

@export var cues: Dictionary = {}


func streams_for(cue: StringName) -> Array:
	var variants: Variant = cues.get(cue, null)
	if variants is Array:
		return variants
	return []


func cue_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for key: Variant in cues.keys():
		names.append(StringName(key))
	return names
