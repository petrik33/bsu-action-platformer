class_name LevelExit extends Area2D

## A door. Walking into it asks the level, and through it the GameShell, to
## load `target`.
##
## The exit never loads anything itself: a level has to stay runnable on its
## own, so the only thing it does is raise the request.

## The target is a scene *path*, not a PackedScene: a level must not hold a
## reference to the level that leads back to it, or the two scenes reference
## each other and Godot refuses to load either one ("Parse Error: Busy"). A path
## also keeps levels out of memory until they are actually needed.

@export_file("*.tscn") var target: String = ""

var _used := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	# Only the player triggers a door, and only once: the level is about to be
	# replaced, but until then the body keeps overlapping this area.
	if _used or not body is Hero:
		return
	_used = true

	var level := _find_level()
	if level == null:
		push_error("LevelExit: not placed inside a Level.")
		return

	# Deferred: body_entered runs inside the physics query flush, where building
	# the next level (nodes, collision shapes, cameras) is not allowed.
	level.request_exit.call_deferred(target)


func _find_level() -> Level:
	var node := get_parent()
	while node != null:
		if node is Level:
			return node
		node = node.get_parent()
	return null
