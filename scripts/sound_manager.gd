extends Node
## SoundManager - Pooled audio player for sound effects.
## Uses a pool of AudioStreamPlayers to allow overlapping sounds.
## Autoloaded as a singleton accessible throughout the game.

const NUM_PLAYERS: int = 8

var sound_players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer = null
var sounds: Dictionary = {}


func _ready() -> void:
	_create_player_pool()
	_preload_sounds()


func _create_player_pool() -> void:
	for i in range(NUM_PLAYERS):
		var player = AudioStreamPlayer.new()
		player.bus = "SFX"
		player.volume_db = 0.0
		add_child(player)
		sound_players.append(player)

	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)


func _preload_sounds() -> void:
	# All sound effects loaded at startup to prevent hitches during gameplay
	sounds = {
		"card_deal": load("res://Music/Card Slide 1.wav"),
		"card_hover": load("res://Music/Card Slap 1.wav"),
		"weapon_slot": load("res://Music/WeaponSlot.mp3"),
		"coin": load("res://Music/CoinSound.wav"),
		"monster": load("res://Music/Monster.wav"),
		"leave_button": load("res://Music/LeaveButton.mp3"),
		"buy_sell": load("res://Music/BuySell.mp3"),
		"potion": load("res://Music/Potion.mp3"),
		"scissors": load("res://Music/Scissors.mp3"),
		"blop": load("res://Music/Blop.mp3"),
		"craft_weapon": load("res://Music/craftweapon.mp3"),
		"armory_card_hover": load("res://Music/Card Slap 2.wav"),
		"slot_card": load("res://Music/SlotCard.mp3"),
		"deal_card_gameover": load("res://Music/dealcard.mp3"),
		"crowbar": load("res://Music/Crowbar.mp3"),
		"glass_break": load("res://Music/GlassBreak.mp3"),
		"feather": load("res://Music/Feather.mp3"),
		"crystal": load("res://Music/Crystal.mp3"),
		"shield": load("res://Music/Shield.mp3"),
	}


## Plays a sound effect by name. Uses pooled players for overlapping sounds.
func play(sound_name: String, volume_db: float = 0.0) -> void:
	if not sounds.has(sound_name):
		push_warning("Sound not found: " + sound_name)
		return

	# Find an available player from the pool
	for player in sound_players:
		if not player.playing:
			player.stream = sounds[sound_name]
			player.volume_db = volume_db
			player.play()
			return

	# All players busy - interrupt the oldest one
	sound_players[0].stream = sounds[sound_name]
	sound_players[0].volume_db = volume_db
	sound_players[0].play()


func set_volume(volume_db: float) -> void:
	for player in sound_players:
		player.volume_db = volume_db


func play_music(stream: AudioStream, volume_db: float = -5.0) -> void:
	if music_player:
		music_player.stream = stream
		music_player.volume_db = volume_db
		music_player.play()


func stop_music() -> void:
	if music_player and music_player.playing:
		music_player.stop()


func fade_out_music(duration: float = 1.0) -> void:
	if not music_player or not music_player.playing:
		return

	var original_volume = music_player.volume_db
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", -80.0, duration)
	tween.tween_callback(func():
		music_player.stop()
		music_player.volume_db = original_volume
	)
