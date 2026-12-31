extends HeroStateBase

@export_group("Animation Thresholds")
@export var sprint_threshold: float = 500.0
@export var run_threshold: float = 250.0
@export var walk_threshold: float = 10.0

@export_group("Animation Names")
@export var sprint_animation: StringName = &"sprint"
@export var run_animation: StringName = &"run"
@export var walk_animation: StringName = &"walk"
@export var idle_animation: StringName = &"idle"

@export_group("Speed Multipliers")
@export var walk_multiplier: float = 0.5
@export var run_multiplier: float = 1.0
@export var sprint_multiplier: float = 1.5

var _current_multiplier := 1.0
var _step_timer := 0.0


func process(delta: float) -> void:
	var speed := absf(hero.velocity.x)
	
	if speed > sprint_threshold:
		hero.play_animation(sprint_animation)
	elif speed > run_threshold:
		hero.play_animation(run_animation)
	elif speed > walk_threshold:
		hero.play_animation(walk_animation)
	else:
		hero.play_animation(idle_animation)

	_update_footsteps(speed, delta)


## Footsteps are timed by the state, not by the animation: the walk/run sprites
## are 8–20 fps and their heel strikes do not line up, so a timer driven by the
## current speed lands the step where the eye expects it.
func _update_footsteps(speed: float, delta: float) -> void:
	if speed <= walk_threshold or not hero.is_on_floor():
		_step_timer = 0.0
		return

	var cue: StringName = &"footstep_run"
	var interval := 0.30
	if speed > sprint_threshold:
		interval = 0.23
	elif speed <= run_threshold:
		cue = &"footstep_walk"
		interval = 0.42

	_step_timer -= delta
	if _step_timer > 0.0:
		return
	_step_timer = interval
	Sfx.play(cue, {"volume_db": -7.0, "pitch_jitter": 0.08})


func update(_delta: float) -> StringName:
	if Input.is_action_just_pressed("walk"):
		_current_multiplier = walk_multiplier if not is_equal_approx(_current_multiplier, walk_multiplier) else run_multiplier
	elif Input.is_action_just_pressed("sprint"):
		_current_multiplier = sprint_multiplier if not is_equal_approx(_current_multiplier, sprint_multiplier) else run_multiplier
	
	hero.move_horizontally(_current_multiplier)
	
	if is_zero_approx(hero.movement_direction) and is_zero_approx(hero.velocity.x):
		return &"Idle"
	
	return &""
