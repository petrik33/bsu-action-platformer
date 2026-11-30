extends SceneTree
## Headless entry point for the LDtk -> Godot level import.
##
## Usage (from the project root):
##   godot --headless --path . --script res://script/tool/import_levels.gd
##
## Rebuilds every level in source/levels/project.ldtk into scene/level/<name>.tscn.

const LdtkImporter = preload("res://script/tool/ldtk_importer.gd")

const LDtk_PATH := "res://source/levels/project.ldtk"
const OUT_DIR := "res://scene/level"


func _initialize() -> void:
	var importer = LdtkImporter.new()
	var report: Dictionary = importer.import_project(LDtk_PATH, OUT_DIR)

	for path in report["saved"]:
		print("imported: ", path)
	for error in report["errors"]:
		printerr("error: ", error)

	if report["errors"].is_empty():
		print("done: %d level(s)" % report["saved"].size())
		quit(0)
	else:
		quit(1)
