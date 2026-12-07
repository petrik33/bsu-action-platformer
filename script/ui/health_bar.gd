class_name HealthBar extends Control
## A health bar drawn as three rectangles: background, fill, border.
## Shared by the player HUD and the floating enemy markers so both read the
## same way. Call `set_health` whenever the owning HealthComponent changes.

@export var fill_color: Color = Color(0.9, 0.29, 0.23)
@export var background_color: Color = Color(0.08, 0.08, 0.1)
@export var border_color: Color = Color(0.94, 0.93, 0.89)
@export var border_width: float = 1.0

var value: float = 0.0
var maximum: float = 1.0


func set_health(current: float, max_value: float) -> void:
	value = maxf(current, 0.0)
	maximum = maxf(max_value, 1.0)
	queue_redraw()

func get_ratio() -> float:
	return clampf(value / maximum, 0.0, 1.0)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * get_ratio(), size.y)), fill_color)
	if border_width > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), border_color, false, border_width)
