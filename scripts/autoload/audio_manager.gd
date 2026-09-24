extends Node
## AudioManager: plays music and one-shot sounds, and controls volume per bus.
##
## Buses are defined in res://default_bus_layout.tres: Master, Music, SFX, Voice.
## Phase 0 has no sound files yet; this sets up the plumbing for later phases.

const MUSIC_FADE_TIME := 1.5

var _music_player: AudioStreamPlayer


func _ready() -> void:
	# Keep playing music while the game is paused (pause menu, debug menu).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)


## Fade out whatever is playing, then start the new track.
func play_music(stream: AudioStream) -> void:
	if _music_player.stream == stream and _music_player.playing:
		return
	var tween := create_tween()
	if _music_player.playing:
		tween.tween_property(_music_player, "volume_db", -40.0, MUSIC_FADE_TIME)
	tween.tween_callback(func():
		_music_player.stream = stream
		_music_player.volume_db = 0.0
		_music_player.play())


func stop_music() -> void:
	var tween := create_tween()
	tween.tween_property(_music_player, "volume_db", -40.0, MUSIC_FADE_TIME)
	tween.tween_callback(_music_player.stop)


## Play a non-positional sound (UI clicks, the Lucidity chime).
## The player node deletes itself when the sound ends.
func play_sfx(stream: AudioStream, bus: String = "SFX") -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## volume is linear: 0.0 = silent, 1.0 = full. (Settings sliders use this in Phase 6.)
func set_bus_volume(bus: String, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		push_error("AudioManager: no bus named '%s'" % bus)
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(volume, 0.0, 1.0)))


func get_bus_volume(bus: String) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))
