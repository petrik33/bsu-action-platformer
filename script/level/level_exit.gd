class_name LevelExit extends Area2D

signal triggered

@export_file("*.tscn") var target: String = ""

var _used := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _used or not body.is_in_group(&"player"):
		return
	_used = true
	Sfx.play_at(&"portal", global_position, {"volume_db": -3.0})
	triggered.emit()
