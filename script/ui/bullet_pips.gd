class_name BulletPips extends Control
## One rectangle per slot in the gun clip, drawn left to right.
## Spent bullets keep their slot but fade to `empty_color`, so the player can
## read both "how many are left" and "how big the clip is" at a glance.

@export var bullet_color: Color = Color(0.96, 0.83, 0.45)
@export var empty_color: Color = Color(0.32, 0.32, 0.36)
@export var gap: float = 2.0

var bullets: int = 0
var capacity: int = 0


func set_clip(count: int, clip_size: int) -> void:
	var next_bullets := maxi(count, 0)
	var next_capacity := maxi(clip_size, 0)
	if next_bullets == bullets and next_capacity == capacity:
		return
	bullets = next_bullets
	capacity = next_capacity
	queue_redraw()

func _draw() -> void:
	if capacity <= 0:
		return
	var width := maxf((size.x - gap * (capacity - 1)) / capacity, 1.0)
	for index in capacity:
		var color := bullet_color if index < bullets else empty_color
		draw_rect(Rect2(Vector2(index * (width + gap), 0.0), Vector2(width, size.y)), color)
