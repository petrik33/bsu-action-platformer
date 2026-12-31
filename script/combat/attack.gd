class_name Attack extends Node

@export var hit_box: HitBox
@export var payload: AttackPayload
## Cue played where the blow lands. Empty means "use `_default_hit_sound()`",
## which lets a subclass (enemy claws vs. the hero's sword) pick its own flesh
## sound without every scene setting the property by hand.
@export var hit_sound: StringName = &""
@export var hit_sound_volume_db: float = -2.0

var _is_active: bool = false
var _targets_hit: Array[HurtBox] = []


func _ready() -> void:
	hit_box.hit.connect(_on_hit_box_hit)

func start():
	if is_active():
		return
	_is_active = true

func end():
	_targets_hit.clear()
	_is_active = false

func is_active() -> bool:
	return _is_active

func _on_hit_box_hit(hurt_box: HurtBox):
	if not _is_active:
		return
	if _targets_hit.has(hurt_box):
		return
	var diff = hurt_box.global_position.x - hit_box.global_position.x
	var direction = Vector2(signf(diff), -payload.knockback_y).normalized()
	var attack := AttackData.new(payload, owner, direction)
	if hurt_box.take_hit(attack):
		_targets_hit.append(hurt_box)
		_play_hit_sound(hurt_box.global_position)


## The sound of contact belongs next to the target, not the attacker: two
## enemies hit in the same frame should not read as one sound at one point.
func _play_hit_sound(at: Vector2) -> void:
	var cue := hit_sound if hit_sound != &"" else _default_hit_sound()
	if cue == &"":
		return
	Sfx.play_at(cue, at, {"volume_db": hit_sound_volume_db, "pitch_jitter": 0.08})


func _default_hit_sound() -> StringName:
	return &"sword_hit"
