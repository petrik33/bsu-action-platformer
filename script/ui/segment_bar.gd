@tool
class_name SegmentBar extends Control

@export var filled_color: Color = Color(0.9, 0.9, 0.9)
@export var empty_color: Color = Color(0.32, 0.32, 0.36)
@export var gap: float = 2.0

@export_range(0, 32) var capacity: int = 3:
	set(value):
		capacity = maxi(value, 0)
		queue_redraw()

@export_range(0, 32) var filled: int = 3:
	set(value):
		filled = maxi(value, 0)
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func set_segments(count: int, slots: int) -> void:
	var next_filled := maxi(count, 0)
	var next_capacity := maxi(slots, 0)
	if next_filled == filled and next_capacity == capacity:
		return
	filled = next_filled
	capacity = next_capacity


func _draw() -> void:
	if capacity <= 0:
		return
	# Clamp at draw time, not in the setters: Godot applies exported properties
	# in file order, so a setter that clamped against the *other* property would
	# zero the preview depending on which one loaded first.
	var drawn := mini(filled, capacity)
	var width := maxf((size.x - gap * (capacity - 1)) / capacity, 1.0)
	for index in capacity:
		var color := filled_color if index < drawn else empty_color
		draw_rect(Rect2(Vector2(index * (width + gap), 0.0), Vector2(width, size.y)), color)
