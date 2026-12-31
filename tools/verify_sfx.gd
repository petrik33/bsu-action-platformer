extends SceneTree
## Smoke test for the sound service: every cue in the bank must load and play,
## leaving a voice with a stream assigned.
##
##   godot --headless --path . --script res://tools/verify_sfx.gd
##
## Autoloads do not exist in `--script` mode, so the service is instantiated by
## hand — which also makes this a test of `Sfx` rather than of the game.
## The work is deferred because a node cannot play audio before the tree runs,
## and headless uses the dummy audio driver, so "playing" is reported but not
## asserted on (it never advances).

const BANK := "res://resource/audio/sfx_bank.tres"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame

	var service: Script = load("res://script/common/audio/sfx.gd")
	var sfx: Node = service.new()
	sfx.name = "SfxTest"
	root.add_child(sfx)
	await process_frame

	var bank: SfxBank = load(BANK)
	if bank == null:
		printerr("bank missing: ", BANK)
		quit(1)
		return

	var failures: Array[String] = []
	var cues := bank.cue_names()
	for cue in cues:
		if not sfx.has_cue(cue):
			failures.append("no streams for %s" % cue)
			continue
		sfx.play(cue)
		sfx.play_at(cue, Vector2.ZERO)

	await process_frame

	var loaded := 0
	var playing := 0
	for child in sfx.get_children():
		var has_stream := false
		var is_playing := false
		if child is AudioStreamPlayer:
			has_stream = child.stream != null
			is_playing = child.playing
		elif child is AudioStreamPlayer2D:
			has_stream = child.stream != null
			is_playing = child.playing
		if has_stream:
			loaded += 1
		if is_playing:
			playing += 1

	print("cues: %d, voices with a stream: %d, reported playing: %d" % [cues.size(), loaded, playing])
	for cue in cues:
		print("  %-18s %d variant(s)" % [cue, bank.streams_for(cue).size()])

	if loaded == 0:
		failures.append("no voice received a stream")

	if not failures.is_empty():
		for item in failures:
			printerr("FAIL: ", item)
		quit(1)
		return
	print("OK")
	quit(0)
