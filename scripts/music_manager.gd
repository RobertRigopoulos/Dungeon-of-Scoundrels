extends Node
## MusicManager - Background music player with looping and pause between tracks.
## Also handles web audio unlock since browsers require user interaction before audio.
## Autoloaded as a singleton accessible throughout the game.

const PAUSE_BETWEEN_LOOPS: float = 2.0

var music_player: AudioStreamPlayer = null
var pause_timer: Timer = null
var audio_unlocked: bool = false


func _ready() -> void:
	_setup_music_player()
	_setup_pause_timer()
	_start_music()


func _setup_music_player() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.volume_db = -5.0
	add_child(music_player)


func _setup_pause_timer() -> void:
	pause_timer = Timer.new()
	pause_timer.one_shot = true
	pause_timer.timeout.connect(_on_pause_timer_timeout)
	add_child(pause_timer)


func _start_music() -> void:
	var music = load("res://Music/ES_Future Memories - Benjamin Kling.mp3")
	if music:
		music_player.stream = music
		music_player.finished.connect(_on_music_finished)
		music_player.play()


func _on_music_finished() -> void:
	# Brief pause before looping to prevent fatigue
	pause_timer.start(PAUSE_BETWEEN_LOOPS)


func _on_pause_timer_timeout() -> void:
	if music_player:
		music_player.play()


func set_volume(volume_db: float) -> void:
	if music_player:
		music_player.volume_db = volume_db


func pause_music() -> void:
	if music_player:
		music_player.stream_paused = true


func resume_music() -> void:
	if music_player:
		music_player.stream_paused = false


func stop_music() -> void:
	if music_player:
		music_player.stop()


func play_music() -> void:
	if music_player and not music_player.playing:
		music_player.play()


# Convenience aliases
func stop() -> void:
	stop_music()


func play() -> void:
	play_music()


# ============================================================================
# WEB AUDIO UNLOCK
# Browsers require user interaction before allowing audio playback.
# This listens for any input and unlocks audio on first interaction.
# ============================================================================

func _input(event: InputEvent) -> void:
	if not OS.has_feature("web"):
		return
	if audio_unlocked:
		return

	var is_interaction = event is InputEventMouseButton or \
						 event is InputEventKey or \
						 event is InputEventScreenTouch
	if is_interaction and event.pressed:
		_unlock_web_audio()


func _unlock_web_audio() -> void:
	audio_unlocked = true
	AudioServer.unlock()

	# Restart music since it likely failed on _ready
	stop()
	play()

	# Trigger SFX system with a quiet sound
	SoundManager.play("card_hover", -20.0)
