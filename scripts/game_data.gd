extends Node
## GameData - Global persistent state manager
## Handles game modes, achievements, run tracking, and save/load functionality.
## Autoloaded as a singleton accessible throughout the game.

enum GameMode { BEGINNER, NORMAL, HARD }
enum Challenge { NONE, NO_JOKERS, NO_SELLING, NO_POTIONS, THE_MERCHANT, DECK_OF_THIEVES }

# Current game configuration
var current_mode: GameMode = GameMode.NORMAL
var active_challenge: Challenge = Challenge.NONE
var debug_mode: bool = false
var load_saved_run: bool = false

# Challenge mode definitions - unlocked after beating all three difficulties
var challenge_data: Dictionary = {
	Challenge.NO_JOKERS: {
		"name": "No Jokers",
		"description": "No trader joker or armorer ever appears"
	},
	Challenge.NO_SELLING: {
		"name": "No Selling",
		"description": "Cannot sell anything in game"
	},
	Challenge.NO_POTIONS: {
		"name": "No Potions",
		"description": "No potion cards ever appear but can still buy magic potion from trader"
	},
	Challenge.THE_MERCHANT: {
		"name": "The Merchant",
		"description": "Free shop items, but no rerolls anywhere"
	},
	Challenge.DECK_OF_THIEVES: {
		"name": "Deck of Thieves",
		"description": "Taking damage removes 1 coin per damage"
	}
}
# Achievement tracking per game mode
# TODO: Consider refactoring to use a helper function to generate default rank structure
var achievements: Dictionary = {
	GameMode.BEGINNER: {
		"beaten": false,
		"ranks": {
			"Survived": false,
			"Great!": false,
			"Not a Scratch!": false,
			"INSANE!": false,
			"So Close!": false,
			"Almost!": false,
			"Not Bad... But Not Good": false,
			"Awful!": false
		}
	},
	GameMode.NORMAL: {
		"beaten": false,
		"ranks": {
			"Survived": false,
			"Great!": false,
			"Not a Scratch!": false,
			"INSANE!": false,
			"So Close!": false,
			"Almost!": false,
			"Not Bad... But Not Good": false,
			"Awful!": false
		}
	},
	GameMode.HARD: {
		"beaten": false,
		"ranks": {
			"Survived": false,
			"Great!": false,
			"Not a Scratch!": false,
			"INSANE!": false,
			"So Close!": false,
			"Almost!": false,
			"Not Bad... But Not Good": false,
			"Awful!": false
		}
	}
}
# Difficulty balancing - each mode has different starting conditions
var mode_settings: Dictionary = {
	GameMode.BEGINNER: {
		"starting_health": 25,
		"max_health": 25,
		"max_rerolls": 2
	},
	GameMode.NORMAL: {
		"starting_health": 20,
		"max_health": 20,
		"max_rerolls": 1
	},
	GameMode.HARD: {
		"starting_health": 20,
		"max_health": 20,
		"max_rerolls": 1,
		"floors": 3
	}
}

var hard_mode_unlocked: bool = false

# Stores the player's best stats for each mode
var best_runs: Dictionary = {
	GameMode.BEGINNER: null,
	GameMode.NORMAL: null,
	GameMode.HARD: null
}

const SAVE_PATH = "user://castro_save.dat"

func _ready() -> void:
	load_data()


func get_current_settings() -> Dictionary:
	return mode_settings[current_mode]


func set_mode(mode: int) -> void:
	current_mode = mode as GameMode


func unlock_hard_mode() -> void:
	hard_mode_unlocked = true
	save_data()


## Updates the best run if the new score is higher. Returns true if it's a new record.
func update_best_run(mode: GameMode, score: int, coins_collected: int, monsters_defeated: int, damage_taken: int, damage_dealt: int) -> bool:
	var current_best = best_runs[mode]
	var is_new_best = false

	if current_best == null or score > current_best.get("score", -999999):
		best_runs[mode] = {
			"score": score,
			"coins_collected": coins_collected,
			"monsters_defeated": monsters_defeated,
			"damage_taken": damage_taken,
			"damage_dealt": damage_dealt
		}
		is_new_best = true
		save_data()

	return is_new_best


func get_best_run(mode: GameMode) -> Dictionary:
	if best_runs[mode] == null:
		return {"has_data": false}
	var result = best_runs[mode].duplicate()
	result["has_data"] = true
	return result


func has_best_run(mode: GameMode) -> bool:
	return best_runs[mode] != null


## Persists all game data to disk using Godot's binary serialization
func save_data() -> void:
	var save_dict = {
		"hard_mode_unlocked": hard_mode_unlocked,
		"debug_mode": debug_mode,
		"best_runs": {},
		"achievements": {},
		"active_challenge": active_challenge
	}

	# Convert enum keys to strings for JSON compatibility
	for mode in best_runs.keys():
		if best_runs[mode] != null:
			save_dict.best_runs[str(mode)] = best_runs[mode]

	for mode in achievements.keys():
		save_dict.achievements[str(mode)] = achievements[mode]

	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(save_dict)
		file.close()

## Resets all achievements to default state (used for testing/debug)
func clear_achievements() -> void:
	for mode in achievements.keys():
		achievements[mode] = {
			"beaten": false,
			"ranks": {
				"Survived": false,
				"Great!": false,
				"Not a Scratch!": false,
				"INSANE!": false,
				"So Close!": false,
				"Almost!": false,
				"Not Bad... But Not Good": false,
				"Awful!": false
			}
		}
	save_data()


## Loads persistent game data from disk
func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return

	var save_dict = file.get_var()
	file.close()

	if not save_dict:
		return

	hard_mode_unlocked = save_dict.get("hard_mode_unlocked", false)
	debug_mode = save_dict.get("debug_mode", false)
	active_challenge = save_dict.get("active_challenge", Challenge.NONE) as Challenge

	# Restore best runs from saved data
	var saved_runs = save_dict.get("best_runs", {})
	if saved_runs is Dictionary:
		for mode_str in saved_runs.keys():
			var mode = int(mode_str) as GameMode
			best_runs[mode] = saved_runs[mode_str]

	# Restore achievements with validation to handle save format changes
	var saved_achievements = save_dict.get("achievements", {})
	if saved_achievements is Dictionary:
		for mode_str in saved_achievements.keys():
			var mode = int(mode_str) as GameMode
			if achievements.has(mode):
				var saved_mode_data = saved_achievements[mode_str]
				if saved_mode_data is Dictionary:
					achievements[mode]["beaten"] = saved_mode_data.get("beaten", false)
					var saved_ranks = saved_mode_data.get("ranks", {})
					if saved_ranks is Dictionary:
						for rank_name in saved_ranks.keys():
							if achievements[mode]["ranks"].has(rank_name):
								achievements[mode]["ranks"][rank_name] = saved_ranks[rank_name]

# ============================================================================
# MID-RUN SAVE SYSTEM
# Allows players to quit and resume their current run later
# Uses JSON for human-readable saves (useful for debugging)
# ============================================================================

const RUN_SAVE_PATH = "user://save_data.json"


## Saves the current run state so the player can continue later
func save_run(mode: int, data: Dictionary) -> void:
	var save_key = "saved_run_" + str(mode)
	var run_data = {
		"mode": mode,
		"timestamp": Time.get_unix_time_from_system(),
		"data": data
	}

	var all_data = _load_run_file()
	all_data[save_key] = run_data
	_write_run_file(all_data)


## Loads a saved run for the given mode, returns empty dict if none exists
func load_run(mode: int) -> Dictionary:
	var save_key = "saved_run_" + str(mode)
	var all_data = _load_run_file()

	if all_data.has(save_key):
		return all_data[save_key].data
	return {}


func has_saved_run(mode: int) -> bool:
	var save_key = "saved_run_" + str(mode)
	var all_data = _load_run_file()
	return all_data.has(save_key)


func delete_saved_run(mode: int) -> void:
	var save_key = "saved_run_" + str(mode)
	var all_data = _load_run_file()

	if all_data.has(save_key):
		all_data.erase(save_key)
		_write_run_file(all_data)


## Helper to read the run save file
func _load_run_file() -> Dictionary:
	var file = FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
	if not file:
		return {}

	var json = JSON.new()
	var parse_result = json.parse(file.get_as_text())
	file.close()

	if parse_result != OK:
		return {}
	return json.data


## Helper to write the run save file
func _write_run_file(data: Dictionary) -> void:
	var file = FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
# ============================================================================
# ACHIEVEMENT SYSTEM
# ============================================================================

func unlock_achievement(mode: GameMode, achievement_type: String, rank_name: String = "") -> void:
	if achievement_type == "beaten":
		achievements[mode]["beaten"] = true
	elif achievement_type == "rank" and rank_name != "":
		if achievements[mode]["ranks"].has(rank_name):
			achievements[mode]["ranks"][rank_name] = true
	save_data()


func is_achievement_unlocked(mode: GameMode, achievement_type: String, rank_name: String = "") -> bool:
	if achievement_type == "beaten":
		return achievements[mode]["beaten"]
	elif achievement_type == "rank" and rank_name != "":
		if achievements[mode]["ranks"].has(rank_name):
			return achievements[mode]["ranks"][rank_name]
	return false


func get_achievements_for_mode(mode: GameMode) -> Dictionary:
	return achievements[mode]


# ============================================================================
# CHALLENGE MODE SYSTEM
# Challenges are unlocked after beating all three difficulty modes
# ============================================================================

func are_challenges_unlocked() -> bool:
	return achievements[GameMode.BEGINNER]["beaten"] and \
		   achievements[GameMode.NORMAL]["beaten"] and \
		   achievements[GameMode.HARD]["beaten"]


func set_challenge(challenge: Challenge) -> void:
	active_challenge = challenge


func get_active_challenge() -> Challenge:
	return active_challenge


func get_challenge_name(challenge: Challenge) -> String:
	if challenge == Challenge.NONE:
		return "None"
	return challenge_data[challenge]["name"]


func is_challenge_active(challenge: Challenge) -> bool:
	return active_challenge == challenge
