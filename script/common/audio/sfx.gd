extends Node
## Global sound-effect service, autoloaded as `Sfx`.
##
## A *cue* is a folder: `res://asset/audio/sfx/<cue>/<variant>.wav`. Every cue
## holds one or more variants and one is picked at random on each play — that
## is what keeps footsteps, sword hits and UI blips from turning mechanical
## after the third repetition.
##
## Calls are fire-and-forget and never allocate: both voice pools are built once
## in `_ready`. When every voice is busy the oldest is stolen, so a burst of
## hits degrades into slightly clipped tails instead of a dropped frame.
##
##     Sfx.play(&"ui_click")
##     Sfx.play(&"footstep_run", {"pitch_jitter": 0.08, "cooldown": 0.05})
##     Sfx.play_at(&"sword_hit", global_position)
##
## Options understood by `play` / `play_at`:
##   volume_db       float   added to the variant's own level (default 0)
##   pitch           float   pitch multiplier (default 1)
##   pitch_jitter    float   ± random pitch, in scale units (default 0)
##   volume_jitter   float   ± random dB (default 0)
##   cooldown        float   seconds before this cue may retrigger (default 0)
##   bus             String  override the bus the cue normally picks
##   max_distance    float   only for `play_at` (default 600)

const BANK_PATH := "res://resource/audio/sfx_bank.tres"
const SFX_DIR := "res://asset/audio/sfx"
const SFX_BUS := &"SFX"
const UI_BUS := &"UI"
const UI_CUE_PREFIXES: Array[String] = ["ui_", "menu_", "pause_"]
const SPATIAL_MAX_DISTANCE := 600.0

## Voices per pool. 24 is far more than this game can trigger in a frame and
## costs nothing when idle (an idle `AudioStreamPlayer` is a bare node).
@export var voices: int = 24

var _cues: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _spatial_players: Array[AudioStreamPlayer2D] = []
var _cursor := 0
var _spatial_cursor := 0
var _last_played: Dictionary = {}
var _warned: Dictionary = {}
var _rng := RandomNumberGenerator.new()

## How many times each cue has been played this session. Cheap (one increment)
## and the only way to prove from a headless run that a hook actually fired.
var cue_counts: Dictionary = {}


func _ready() -> void:
	# UI lives on a bus that keeps sounding while the tree is paused, and the
	# service must be able to spawn a voice from a paused scene.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ensure_loaded()
	_install_ui_sounds()


## Autoload order is not guaranteed (`Transition` fades in during *its* _ready
## and asks for a cue), so every entry point loads what it needs instead of
## trusting `_ready` to have run first.
func _ensure_loaded() -> void:
	if _players.is_empty():
		_build_pool()
	if _cues.is_empty():
		_load_bank()


## True when the cue has at least one variant loaded; useful for tests and for
## callers that want to fall back to a different sound.
func has_cue(cue: StringName) -> bool:
	_ensure_loaded()
	return _cues.has(cue)


## Plays a cue through the non-positional pool (player sounds, UI, anything the
## camera should hear at a constant level).
func play(cue: StringName, options: Dictionary = {}) -> void:
	_ensure_loaded()
	var variant := _pick_variant(cue, options)
	if variant == null:
		return
	var player := _next_player(_players)
	player.stream = variant
	player.bus = _bus_for(cue, options)
	player.volume_db = _volume_for(variant, options)
	player.pitch_scale = _pitch_for(options)
	player.play()
	cue_counts[cue] = int(cue_counts.get(cue, 0)) + 1


## Plays a cue from a world position, attenuated by distance to the camera.
func play_at(cue: StringName, position: Vector2, options: Dictionary = {}) -> void:
	_ensure_loaded()
	var variant := _pick_variant(cue, options)
	if variant == null:
		return
	var player := _next_spatial_player()
	player.global_position = position
	player.stream = variant
	player.bus = _bus_for(cue, options)
	player.max_distance = float(options.get("max_distance", SPATIAL_MAX_DISTANCE))
	player.volume_db = _volume_for(variant, options)
	player.pitch_scale = _pitch_for(options)
	player.play()
	cue_counts[cue] = int(cue_counts.get(cue, 0)) + 1


## Stops every voice — used by the level shell before a hard scene change.
func stop_all() -> void:
	for player in _players:
		player.stop()
	for player in _spatial_players:
		player.stop()


# --- cue lookup -------------------------------------------------------------

func _variants(cue: StringName) -> Array:
	if _cues.has(cue):
		return _cues[cue]
	if _warned.has(cue):
		return []
	_warned[cue] = true
	push_warning("Sfx: unknown cue '%s' (no folder %s/%s)." % [cue, SFX_DIR, cue])
	return []


func _pick_variant(cue: StringName, options: Dictionary) -> AudioStream:
	var variants := _variants(cue)
	if variants.is_empty():
		return null

	var cooldown := float(options.get("cooldown", 0.0))
	if cooldown > 0.0:
		var now := Time.get_ticks_msec()
		var last: int = _last_played.get(cue, -100000)
		if now - last < int(cooldown * 1000.0):
			return null
		_last_played[cue] = now

	return variants[_rng.randi() % variants.size()]


func _bus_for(cue: StringName, options: Dictionary) -> StringName:
	if options.has("bus"):
		return StringName(options["bus"])
	var text := String(cue)
	for prefix in UI_CUE_PREFIXES:
		if text.begins_with(prefix):
			return UI_BUS
	return SFX_BUS


func _volume_for(variant: AudioStream, options: Dictionary) -> float:
	# `AudioStream` has no per-file gain in Godot 4, so callers pass absolute
	# levels; jitter is applied here so every call site gets it for free.
	var gain := float(options.get("volume_db", 0.0))
	var jitter := float(options.get("volume_jitter", 0.0))
	if jitter > 0.0:
		gain += _rng.randf_range(-jitter, jitter)
	return gain


func _pitch_for(options: Dictionary) -> float:
	var pitch := float(options.get("pitch", 1.0))
	var jitter := float(options.get("pitch_jitter", 0.0))
	if jitter > 0.0:
		pitch *= 1.0 + _rng.randf_range(-jitter, jitter)
	return maxf(pitch, 0.01)


# --- pools ------------------------------------------------------------------

func _next_player(pool: Array[AudioStreamPlayer]) -> AudioStreamPlayer:
	for player in pool:
		if not player.playing:
			return player
	# Everything is busy: steal the next voice in round-robin order.
	_cursor = (_cursor + 1) % pool.size()
	return pool[_cursor]


func _next_spatial_player() -> AudioStreamPlayer2D:
	for player in _spatial_players:
		if not player.playing:
			return player
	_spatial_cursor = (_spatial_cursor + 1) % _spatial_players.size()
	return _spatial_players[_spatial_cursor]


func _build_pool() -> void:
	_players.clear()
	_spatial_players.clear()
	for index in voices:
		var player := AudioStreamPlayer.new()
		player.name = "Voice%d" % index
		player.bus = SFX_BUS
		add_child(player)
		_players.append(player)

		var spatial := AudioStreamPlayer2D.new()
		spatial.name = "Spatial%d" % index
		spatial.bus = SFX_BUS
		spatial.attenuation = 1.0
		spatial.max_distance = SPATIAL_MAX_DISTANCE
		add_child(spatial)
		_spatial_players.append(spatial)


# --- bank -------------------------------------------------------------------

func _load_bank() -> void:
	if ResourceLoader.exists(BANK_PATH):
		var bank := load(BANK_PATH) as SfxBank
		if bank != null:
			_cues = bank.cues
	if _cues.is_empty():
		# Only reachable in the editor, where the source folder is listable.
		# Regenerate the bank instead of depending on this path.
		push_warning("Sfx: %s is missing or empty — scanning %s at runtime." % [BANK_PATH, SFX_DIR])
		_scan_directory()


func _scan_directory() -> void:
	var root := DirAccess.open(SFX_DIR)
	if root == null:
		push_error("Sfx: cannot open %s." % SFX_DIR)
		return
	for folder in root.get_directories():
		var path := "%s/%s" % [SFX_DIR, folder]
		var dir := DirAccess.open(path)
		if dir == null:
			continue
		var variants: Array = []
		for file in dir.get_files():
			if file.ends_with(".import") or file.ends_with(".uid"):
				continue
			var resource := load("%s/%s" % [path, file])
			if resource is AudioStream:
				variants.append(resource)
		if not variants.is_empty():
			_cues[StringName(folder)] = variants


# --- UI coverage ------------------------------------------------------------

## Every button in the project gets a hover blip and a click for free, so new
## menus are not silent by omission. Sounds are skipped for disabled buttons,
## and focus + mouse both firing at once is deduped by the cue cooldown.
func _install_ui_sounds() -> void:
	get_tree().node_added.connect(_on_node_added)
	for node in get_tree().root.find_children("*", "BaseButton", true, false):
		_attach_button(node as BaseButton)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_attach_button(node as BaseButton)


func _attach_button(button: BaseButton) -> void:
	if button.has_meta(&"sfx_hooked"):
		return
	button.set_meta(&"sfx_hooked", true)

	button.mouse_entered.connect(_on_button_hover.bind(button))
	button.focus_entered.connect(_on_button_hover.bind(button))
	button.pressed.connect(_on_button_pressed.bind(button))
	if button is BaseButton and button.toggle_mode:
		button.toggled.connect(_on_button_toggled.bind(button))


func _on_button_hover(button: BaseButton) -> void:
	if button.disabled or not button.is_visible_in_tree():
		return
	play(&"ui_hover", {"cooldown": 0.03})


func _on_button_pressed(button: BaseButton) -> void:
	# No `disabled` check: a handler that runs before this one may have disabled
	# the button already (`MainMenu` does exactly that to stop double clicks),
	# and the click that got us here should still be audible.
	# A toggle emits `pressed` *and* `toggled`; the on/off click below is the
	# one it gets, otherwise every checkbox double-clicks.
	if button.toggle_mode:
		return
	play(&"ui_click")


func _on_button_toggled(pressed: bool, _button: BaseButton) -> void:
	play(&"ui_toggle" if pressed else &"ui_toggle_off")
