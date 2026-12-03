class_name GameFx extends Node

@export var damage_effect: PostProcessEffect
@export var fade_effect: PostProcessEffect
@export var damage_flash_enabled: bool = true
@export var damage_flash_peak: float = 0.9
@export var damage_flash_duration: float = 0.35

var _hero: Hero
var _tweens: Dictionary = {}


func attach(player: Hero) -> void:
	if is_instance_valid(_hero) and _hero.hurt_box != null:
		if _hero.hurt_box.hit_received.is_connected(_on_hero_hit):
			_hero.hurt_box.hit_received.disconnect(_on_hero_hit)

	_hero = player
	if _hero != null and _hero.hurt_box != null:
		_hero.hurt_box.hit_received.connect(_on_hero_hit)


## Animates `effect` to `value` and returns the tween so callers can await it.
func fade(effect: PostProcessEffect, value: float, duration: float = 0.3) -> Tween:
	if effect == null:
		return null
	_kill_tween(effect)
	var tween := create_tween()
	tween.tween_method(effect.set_strength, effect.get_strength(), clampf(value, 0.0, 1.0), duration)
	tween.finished.connect(func() -> void: _tweens.erase(effect))
	_tweens[effect] = tween
	return tween


## Fades the screen to `value` (1 = covered) and waits for the fade to finish.
func fade_screen(value: float, duration: float = 0.3) -> void:
	var tween := fade(fade_effect, value, duration)
	if tween != null:
		await tween.finished

func pulse(effect: PostProcessEffect, peak: float = 1.0, duration: float = 0.25) -> void:
	if effect == null:
		return
	_kill_tween(effect)
	var tween := create_tween()
	tween.tween_method(effect.set_strength, 0.0, clampf(peak, 0.0, 1.0), duration * 0.25)
	tween.tween_method(effect.set_strength, clampf(peak, 0.0, 1.0), 0.0, duration * 0.75)
	tween.finished.connect(func() -> void: _tweens.erase(effect))
	_tweens[effect] = tween

func flash_damage() -> void:
	if damage_effect == null or not damage_flash_enabled:
		return
	pulse(damage_effect, damage_flash_peak, damage_flash_duration)


func _on_hero_hit(_attack: AttackData) -> void:
	flash_damage()

func _kill_tween(effect: PostProcessEffect) -> void:
	var tween: Tween = _tweens.get(effect)
	if tween and tween.is_valid():
		tween.kill()
	_tweens.erase(effect)
