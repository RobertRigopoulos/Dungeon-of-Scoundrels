extends Node2D
## Main - Core gameplay controller for Scoundrel
## Manages the dungeon crawl: deck, rooms, combat, shops, items, and UI.
## This file has grown organically and could benefit from being split into
## separate systems (combat, shop, ui, etc.) in a future refactor.
##
## TODO: Consider breaking this into smaller, focused scripts:
##   - combat_manager.gd (damage, weapons, monsters)
##   - shop_manager.gd (joker shops, buying/selling)
##   - item_manager.gd (consumables, passive effects)
##   - armory_manager.gd (armorer crafting system)

const CardScene = preload("res://scenes/card.tscn")
const MainMenuScene = preload("res://scenes/MainMenu.tscn")

# ============================================================================
# CACHED RESOURCES
# Loaded once at startup to avoid repeated disk access
# ============================================================================
var cached_font: Font = null
var cached_coin_texture: Texture2D = null
var cached_card_textures: Dictionary = {}
var cached_tooltip_style: StyleBoxFlat = null
var cached_popup_style: StyleBoxFlat = null
var cached_armored_tooltip_style: StyleBoxFlat = null
var cached_powered_tooltip_style: StyleBoxFlat = null

# ============================================================================
# ARMORY SYSTEM (Armorer Joker)
# Allows crafting special weapons from discarded cards
# ============================================================================
var armorer_equipped: bool = false
var armory_active: bool = false
var armory_transitioning: bool = false
var armory_processing: bool = false
var armory_container: Node2D = null
var armory_slots: Array = []
var armory_slot_cards: Array = [null, null, null, null, null]
var armory_slot_sprites: Array = [null, null, null, null, null]
var armory_slot_click_areas: Array = []
var armory_slot_dragging: bool = false
var armory_slot_drag_index: int = -1
var armory_slot_drag_sprite: Sprite2D = null
var armory_discard_container: Node2D = null
var armory_discard_cards: Array = []
var armory_hovered_card_index: int = -1
var armory_dragging_card: bool = false
var armory_dragged_card_data: Dictionary = {}
var armory_dragged_card_sprite: Sprite2D = null
var armory_craft_button: Button = null
var armory_close_button: Button = null
var armory_craft_cost: int = 20
var armory_fan_mouse_inside: bool = false
var armory_shown_card_indices: Array = []
var armory_reroll_button: Button = null
var armory_sort_button: Button = null
var armory_sort_mode: int = 0
var armorer_badge: Label = null

const ARMORY_REROLL_COST = 5
const ARMORY_MAX_CARDS = 12

# ============================================================================
# UI ELEMENTS
# ============================================================================
var discard_count_label: Label = null
var ability_card_nodes: Array = []

const MAX_DIALOGUE_LENGTH: int = 3000
var typing_timer: float = 0.0


# ============================================================================
# HARD MODE - FLOOR SYSTEM
# Hard mode spans 3 floors with increasing difficulty
# ============================================================================
const FLOOR_1_CARDS = 44  # "The Entrance"
const FLOOR_2_CARDS = 44  # "The Great Hall"
const FLOOR_3_CARDS = 44  # "The Dungeon"
const TOTAL_HARD_CARDS = 132

const FLOOR_NAMES = {
	1: "The Entrance",
	2: "The Great Hall",
	3: "The Dungeon"
}

# Armored monsters require two hits to defeat
const FLOOR_ARMORED_CHANCE = {
	1: 0.0,
	2: 0.25,
	3: 0.20
}

# Powered monsters have variable strength (floor 3 only)
const FLOOR_POWERED_CHANCE = {
	1: 0.0,
	2: 0.0,
	3: 0.15
}

const MIN_POWERED_CARDS: int = 3
const MAX_COINS_IN_WORLD: int = 50

var current_floor: int = 1
var last_announced_floor: int = 0
var powered_cards_spawned: int = 0

# ============================================================================
# GAME STATE
# ============================================================================
var intro_animating: bool = true
var loading_saved_run: bool = false
var hovered_card_for_sound: Node = null

# Void transition effect (between floors)
var void_transition_overlay: ColorRect = null
var void_shader: ShaderMaterial = null
var void_element_data: Array = []

# ============================================================================
# SETTINGS POPUP
# ============================================================================
var settings_popup: Panel = null
var settings_overlay: ColorRect = null
var settings_current_tab: int = 0
var settings_tab_container: Control = null
var settings_audio_content: Control = null
var settings_visual_content: Control = null



# ============================================================================
# SPECIAL WEAPON SYSTEM (Crafted from Armory)
# ============================================================================
const SPECIAL_WEAPON_MAX_DURABILITY: int = 3

var special_weapon_slot: Area2D = null
var special_weapon_slot_sprite: Sprite2D = null
var special_weapon_slot_bg: ColorRect = null
var special_weapon_icon: Sprite2D = null
var special_weapon_data: Dictionary = {}
var special_weapon_label_node: Label = null
var special_weapon_recharge_label: Label = null
var special_weapon_damage_taken: int = 0
var special_weapon_used_this_room: bool = false
var special_weapon_ready: bool = false


# ============================================================================
# TOOLTIPS
# ============================================================================
var armored_tooltip: Panel = null
var powered_tooltip: Panel = null
var door_tooltip: Panel = null
var joker_tooltip: Panel = null

# ============================================================================
# SCENE NODE REFERENCES
# ============================================================================
@onready var health_label: Label = $HealthLabel
@onready var weapon_label: Label = $WeaponLabel
@onready var new_room_button: Button = $UI/NewRoomButton
@onready var deck_count_label: Label = $DeckCountLabel
@onready var hand_label: Label = $HandLabel
@onready var discard_label: Label = $DiscardLabel
@onready var hand_slot: Area2D = $HandSlot
@onready var weapon_slot: Area2D = $WeaponSlot
@onready var deck_sprite: Sprite2D = $DeckSprite
@onready var health_icon: Sprite2D = $HealthIcon
@onready var dialogue_scroll: ScrollContainer = $UI/DialogueScroll
@onready var dialogue_label: RichTextLabel = $UI/DialogueScroll/MarginContainer/DialogueLabel

# ============================================================================
# SHOP SYSTEM (Trader Joker)
# ============================================================================
var shop_item_drag_data: Dictionary = {}
var shop_reroll_cost: int = 5
var shop_reroll_base_cost: int = 5
var shop_items_in_shop: Array = []
var shop_slots_remaining: int = 0
var joker_shop_inventory: Array = []
var joker_has_shop: bool = false
var joker_instance_id: int = -1

# ============================================================================
# ROOM ITEMS (Collectible items that spawn in dungeon rooms)
# ============================================================================
var room_item_hovered: Node2D = null
var room_item_dragging: bool = false
var room_item_drag_node: Node2D = null
var room_item_drag_offset: Vector2 = Vector2.ZERO
var room_item_original_pos: Vector2 = Vector2.ZERO
var room_item_nodes: Array = []
var room_item_data: Array = []
var floor_items_spawned: int = 0
var items_per_floor: int = 2

# Slot machine animation (visual effect when items spawn)
var slot_machine_spinning: bool = false
var slot_spin_duration: float = 1.5
var slot_spin_interval: float = 0.08

var shop_item_nodes: Array = []

# Hourglass item - room state save/restore
var saved_state: Dictionary = {}
var has_saved_state: bool = false

# Shield item visual
var shield_visual: Sprite2D = null

# Shop item dragging
var shop_item_dragging: bool = false
var shop_item_drag_sprite: Sprite2D = null
var shop_item_original_pos: Vector2 = Vector2.ZERO

var rooms_since_joker_discarded: int = 0

# ============================================================================
# ITEM SYSTEM
# Player can hold up to 3 items, some are active (usable) and some passive
# ============================================================================
var item_slots: Array = []
var item_slot_areas: Array = []
var item_slot_sprites: Array = []
var item_container: Node2D = null
var dragged_item: Dictionary = {}
var item_drag_sprite: Sprite2D = null
var item_dragging: bool = false
var item_drag_offset: Vector2 = Vector2.ZERO
var item_drag_start_slot: int = -1
var shop_item_sprite: Sprite2D = null
var shop_item_area: Area2D = null
var shop_item_type: String = ""

# Item definitions - prices balanced around coin economy
# TODO: Consider moving to a separate items.gd resource file
var ITEM_TYPES: Dictionary = {
	"scissors": {"name": "Scissors", "texture": "res://Items/Scissors.png", "price": 6, "passive": false, "description": "Splits a card into two halves."},
	"magnifying_glass": {"name": "Magnifying Glass", "texture": "res://Items/MagnifyingGlass.png", "price": 5, "passive": false, "description": "Peek at the next 4 cards in the deck."},
	"key": {"name": "Key", "texture": "res://Items/Key.png", "price": 3, "passive": false, "description": "It Opens Something..."},
	"magic_potion": {"name": "Magic Potion", "texture": "res://Items/MagicPotion.png", "price": 8, "passive": false, "description": "+5 max HP and heals 5 HP Instantly."},
	"shield": {"name": "Shield", "texture": "res://Items/Shield.png", "price": 10, "passive": false, "description": "Blocks the next attack completely."},
	"poison": {"name": "Poison", "texture": "res://Items/Poison.png", "price": 8, "passive": false, "description": "Halves a monster's strength."},
	"hourglass": {"name": "Hourglass", "texture": "res://Items/Hourglass.png", "price": 8, "passive": false, "description": "Rewinds to the start of the room."},
	"mirror_shard": {"name": "Mirror Shard", "texture": "res://Items/MirrorShard.png", "price": 5, "passive": false, "description": "Duplicates a weapon or potion."},
	"phoenix_feather": {"name": "Phoenix Feather", "texture": "res://Items/Feather.png", "price": 15, "passive": true, "description": "Survive death with 1 HP. (Passive)"},
	"crowbar": {"name": "Crowbar", "texture": "res://Items/Crowbar.png", "price": 6, "passive": false, "description": "Resets weapon target limit."}
}

var shop_item_hover_data: Dictionary = {}















# Active item states
var shield_active: bool = false
var peek_active: bool = false
var peek_cards: Array = []
var peek_button: Button = null

var last_action: Dictionary = {}
var last_game_state: Dictionary = {}

var player_items: Array = [null, null, null]

# Special weapon crafting (from armory)
var special_weapon_slots: Array = []
var special_weapon_cards: Array = []
var special_weapon_sprites: Array = []
var special_weapon_container: Node2D = null
var special_weapon_label: Label = null
var craft_button: Button = null
var sell_special_button: Button = null
var special_weapon_crafted: bool = false
var special_weapon_value: int = 0
var special_weapon_type: String = ""
var special_weapon_max_target: int = 0
var special_weapon_highlight: ColorRect = null

# Buy/Sell slots
var buy_slot: Area2D = null
var buy_slot_sprite: Sprite2D = null
var buy_label: Label = null
var sell_slot: Area2D = null
var sell_slot_sprite: Sprite2D = null
var sell_label: Label = null

var rerolled_this_room: bool = false
var selected_shop_card: Node = null
var buy_button: Button = null
var shop_card_prices: Dictionary = {}
var shop_purchased_something: bool = false
var saved_room_cards: Array = []
var using_bought_cards: bool = false
var bought_cards_highlight: bool = false

# ============================================================================
# REROLL SYSTEM
# First reroll each room is free, subsequent rerolls cost coins
# ============================================================================
var free_reroll_used: bool = false
var paid_reroll_cost: int = 5
var base_reroll_cost: int = 5
var reroll_cost_increase: int = 3
var earned_free_reroll: bool = true
var free_reroll_used_this_room: bool = false
var shop_saved_room_cards: Array = []

# ============================================================================
# COIN SYSTEM
# ============================================================================
var coin_auto_magnet_delay: float = 2.0
var dragged_coin: RigidBody2D = null
var coin_drag_offset: Vector2 = Vector2.ZERO
var coins: int = 0
var coin_label: Label = null
var coin_nodes: Array = []
var coin_container: Node2D = null
var coin_boundary: StaticBody2D = null

# ============================================================================
# JOKER SYSTEM
# Jokers provide special abilities: Trader opens shop, Armorer opens armory
# ============================================================================
var joker_slot: Area2D = null
var joker_slot_sprite: Sprite2D = null
var joker_label: Label = null
var equipped_joker: Node = null

var shop_active: bool = false
var shop_cards: Array = []
var shop_overlay: ColorRect = null

# Bought cards deck (cards purchased from shop go here)
var bought_cards_pile: Array = []
var bought_cards_deck_sprite: Sprite2D = null
var bought_cards_deck_shadow: Sprite2D = null
var bought_cards_label: Label = null
var bought_cards_area: Area2D = null
var bought_cards_popup: Panel = null
var bought_cards_popup_visible: bool = false

var room_label_current_color: Color = Color(1.0, 0.6, 0.2)
var room_label_target_color: Color = Color(1.0, 0.6, 0.2)

# ============================================================================
# VISUAL SETTINGS
# ============================================================================
var cards_per_room: int = 4

# Background swirl animation
var current_swirl_type: int = 0
var next_swirl_type: int = 0
var swirl_blend: float = 0.0
var swirl_transitioning: bool = false
var swirl_transition_speed: float = 0.1

var text_shader: Shader = null
var balatro_font: Font = null
var room_label: Label = null
var crt_overlay: ColorRect = null

# Camera follows mouse slightly for juice
var camera: Camera2D = null
var camera_offset: Vector2 = Vector2.ZERO
var camera_target_offset: Vector2 = Vector2.ZERO
var camera_max_offset: float = 9.0
var camera_smoothing: float = 3.0

# ============================================================================
# STATISTICS (for end-game scoring)
# ============================================================================
var stats_monsters_defeated: int = 0
var stats_damage_taken: int = 0
var stats_damage_dealt: int = 0
var stats_coins_collected: int = 0

# ============================================================================
# GAME OVER
# ============================================================================
var game_over: bool = false
var game_over_active: bool = false
var game_over_container: Node2D = null
var defeated_cards_data: Array = []

# ============================================================================
# BACKGROUND SHADER
# ============================================================================
var background_material: ShaderMaterial = null
var bg_color_transition_speed: float = 0.15
var bg_current_colors: Dictionary = {}
var bg_target_colors: Dictionary = {}
var bg_transitioning: bool = false

var dialogue_scrollbar_tween: Tween = null
var dialogue_scrollbar_visible: bool = false

# Color themes for background - changes as player progresses
var color_themes: Array = [
	{"color_dark": Color(0.03, 0.02, 0.04, 1.0), "color_mid": Color(0.12, 0.06, 0.04, 1.0), "color_light": Color(0.25, 0.12, 0.06, 1.0), "color_accent": Color(0.6, 0.4, 0.2, 1.0), "swirl_type": 0},
	{"color_dark": Color(0.04, 0.02, 0.05, 1.0), "color_mid": Color(0.08, 0.04, 0.10, 1.0), "color_light": Color(0.18, 0.08, 0.22, 1.0), "color_accent": Color(0.5, 0.35, 0.6, 1.0), "swirl_type": 1},
	{"color_dark": Color(0.05, 0.02, 0.02, 1.0), "color_mid": Color(0.12, 0.04, 0.04, 1.0), "color_light": Color(0.25, 0.08, 0.06, 1.0), "color_accent": Color(0.6, 0.25, 0.2, 1.0), "swirl_type": 2},
	{"color_dark": Color(0.02, 0.04, 0.03, 1.0), "color_mid": Color(0.04, 0.08, 0.05, 1.0), "color_light": Color(0.08, 0.18, 0.10, 1.0), "color_accent": Color(0.25, 0.5, 0.35, 1.0), "swirl_type": 3},
	{"color_dark": Color(0.02, 0.03, 0.05, 1.0), "color_mid": Color(0.04, 0.06, 0.12, 1.0), "color_light": Color(0.08, 0.14, 0.25, 1.0), "color_accent": Color(0.25, 0.45, 0.6, 1.0), "swirl_type": 4},
	{"color_dark": Color(0.04, 0.03, 0.02, 1.0), "color_mid": Color(0.10, 0.07, 0.03, 1.0), "color_light": Color(0.22, 0.16, 0.06, 1.0), "color_accent": Color(0.55, 0.45, 0.25, 1.0), "swirl_type": 5}
]
var current_theme_index: int = 0

# ============================================================================
# CARD SLOTS & DECK
# ============================================================================
var card_slots: Array = []
var discard_highlight: bool = false
var background_rect: ColorRect = null
var deck_shadow: Sprite2D = null

var discard_popup: Panel = null
var discard_popup_visible: bool = false
var discard_area: Area2D = null

var settings_button: Button = null
var menu_button: Button = null

var deck: Array = []
var room_cards: Array = []
var deck_visual_cards: Array = []
var discard_pile_cards: Array = []
var player_health: int = 20
var max_health: int = 20

var discard_pile_data: Array = []
var last_discard_card: Node = null

const COIN_AUTO_COLLECT_DELAY = 1.5
const CARD_PATH = "res://assets/cards/"

# ============================================================================
# COMBAT STATE
# ============================================================================
var equipped_weapon: Node = null
var weapon_max_target: int = 0
var last_monster_card: Node = null

var cards_interacted_this_room: bool = false
var can_reroll: bool = true
var max_rerolls: int = 1
var rerolls_used: int = 0
var has_rerolled_last_room: bool = false

# ============================================================================
# LAYOUT
# ============================================================================
var screen_size: Vector2
var center: Vector2
var card_spacing: float = 140
var card_scale: Vector2 = Vector2(2, 2)
var dragged_card: Node = null
var room_count: int = 0

# ============================================================================
# DIALOGUE SYSTEM
# ============================================================================
var dialogue_queue: String = ""
var dialogue_full_text: String = ""
var dialogue_history: String = ""
var typing_speed: float = 0.01
var is_typing: bool = false

# ============================================================================
# LIFECYCLE
# ============================================================================

func _ready() -> void:
	# Hard mode uses 5 cards per room instead of 4
	cards_per_room = 5 if GameData.current_mode == GameData.GameMode.HARD else 4

	_calculate_positions()
	_create_background()
	_create_camera()
	get_tree().root.size_changed.connect(_on_screen_resize)
	new_room_button.pressed.connect(_on_new_room_pressed)
	_create_card_slots()
	_setup_visuals()
	_setup_text_effects()
	_setup_dialogue_scroll()
	_create_ui_buttons()
	_cache_resources()

	# Hard mode has additional systems: jokers, shops, items, crafting
	if GameData.current_mode == GameData.GameMode.HARD:
		_create_joker_slot()
		_create_sell_slot()
		_create_buy_slot()
		_create_coin_system()
		_create_bought_cards_deck()
		_create_special_weapon_slot()
		_create_item_slots()
		_create_challenge_label()

	_create_crt_overlay()
	_create_fps_label()

	SettingsManager.settings_changed.connect(_on_settings_changed)
	_apply_visual_settings()

	# Resume saved run or start fresh
	if GameData.load_saved_run:
		GameData.load_saved_run = false
		if not _load_saved_run():
			_start_game()
	else:
		_start_game()

	# Signal to TransitionManager that scene is ready for reveal animation
	if TransitionManager.is_transitioning:
		TransitionManager.scene_is_ready()

func _cache_resources() -> void:
	cached_font = load("res://fonts/Px437_IBM_BIOS.ttf")
	cached_coin_texture = load("res://coins/coin.png")



func _save_current_run() -> void:
	var save_data = {
		# Core stats
		"player_health": player_health,
		"max_health": max_health,
		"room_count": room_count,
		"current_floor": current_floor,
		"last_announced_floor": last_announced_floor,
		
		# Stats
		"stats_monsters_defeated": stats_monsters_defeated,
		"stats_damage_taken": stats_damage_taken,
		"stats_damage_dealt": stats_damage_dealt,
		"stats_coins_collected": stats_coins_collected,
		
		# Economy
		"coins": coins,
		"paid_reroll_cost": paid_reroll_cost,
		"earned_free_reroll": earned_free_reroll,
		
		# Deck
		"deck": [],
		
		# Discard pile
		"discard_pile_data": discard_pile_data.duplicate(),
		
		# Room cards
		"room_cards_data": [],
		
		# Equipped weapon
		"equipped_weapon_data": null,
		
		# Weapon state
		"weapon_max_target": weapon_max_target,
		
		# Last monster card (the one showing on weapon)
		"last_monster_data": null,
		
		# Items
		"player_items": [],
		
		# Room items (items on the floor)
		"room_items_data": [],
		
		# Bought cards
		"bought_cards_pile": bought_cards_pile.duplicate(),
		
		# Special weapon (Hard mode)
		"special_weapon_data": special_weapon_data.duplicate() if special_weapon_data else {},
		"special_weapon_damage_taken": special_weapon_damage_taken,
		"special_weapon_used_this_room": special_weapon_used_this_room,
		
		# Joker state
		"has_equipped_joker": equipped_joker != null and is_instance_valid(equipped_joker),
		"equipped_joker_type": 0,
		"armorer_equipped": armorer_equipped,
		"rooms_since_joker_discarded": rooms_since_joker_discarded,
		
		# Reroll state
		"rerolls_used": rerolls_used,
		"cards_interacted_this_room": cards_interacted_this_room,
		
		# Defeated cards for end screen
		"defeated_cards_data": defeated_cards_data.duplicate(),
		
		# Floor items
		"floor_items_spawned": floor_items_spawned,
		
		# Background theme
		"current_theme_index": current_theme_index,
		
		# Shop state
		"shop_reroll_cost": shop_reroll_cost,
		"joker_has_shop": joker_has_shop,
		"joker_shop_inventory": joker_shop_inventory.duplicate(true),
		"shop_saved_room_cards": shop_saved_room_cards.duplicate(true),
		
	}
	
	# Save deck
	for card_data in deck:
		save_data.deck.append({
			"suit": card_data.suit,
			"value": card_data.value,
			"is_armored": card_data.get("is_armored", false),
			"is_powered": card_data.get("is_powered", false)
		})
	
	# Save room cards
	for card in room_cards:
		if is_instance_valid(card):
			var card_info = {
				"suit": card.suit,
				"value": card.value,
				"is_armored": card.is_armored if "is_armored" in card else false,
				"is_powered": card.is_powered if "is_powered" in card else false
			}
			if card.has_meta("poisoned"):
				card_info["poisoned"] = card.get_meta("poisoned")
			if card.has_meta("original_value"):
				card_info["original_value"] = card.get_meta("original_value")
			save_data.room_cards_data.append(card_info)
	
	# Save equipped weapon
	if equipped_weapon and is_instance_valid(equipped_weapon):
		save_data.equipped_weapon_data = {
			"suit": equipped_weapon.suit,
			"value": equipped_weapon.value
		}
	
	# Save last monster card
	if last_monster_card and is_instance_valid(last_monster_card):
		save_data.last_monster_data = {
			"suit": last_monster_card.suit,
			"value": last_monster_card.value
		}
	
	# Save joker type
	if equipped_joker and is_instance_valid(equipped_joker):
		save_data.equipped_joker_type = equipped_joker.value
	
	# Save items
	for i in range(player_items.size()):
		save_data.player_items.append(player_items[i])
	
	# Save room items (items on the floor)
	for item in room_item_nodes:
		if is_instance_valid(item):
			var item_type = item.get_meta("item_type") if item.has_meta("item_type") else ""
			if item_type != "":
				save_data.room_items_data.append({
					"item_type": item_type,
					"position_x": item.position.x,
					"position_y": item.position.y
				})
	
	GameData.save_run(GameData.current_mode, save_data)


func _load_saved_run() -> bool:
	var save_data = GameData.load_run(GameData.current_mode)
	if save_data.is_empty():
		return false
	
	loading_saved_run = true
	
	# Clear FIRST before loading anything
	_clear_all_cards()
	_clear_room_items()
	
	# Set max_rerolls from game mode settings (ADD THIS!)
	var settings = GameData.get_current_settings()
	max_rerolls = settings.max_rerolls
	

	
	# Core stats
	player_health = save_data.get("player_health", 20)
	max_health = save_data.get("max_health", 20)
	room_count = save_data.get("room_count", 0)
	current_floor = save_data.get("current_floor", 1)
	last_announced_floor = save_data.get("last_announced_floor", 0)
	
	# Stats
	stats_monsters_defeated = save_data.get("stats_monsters_defeated", 0)
	stats_damage_taken = save_data.get("stats_damage_taken", 0)
	stats_damage_dealt = save_data.get("stats_damage_dealt", 0)
	stats_coins_collected = save_data.get("stats_coins_collected", 0)
	
	# Economy
	coins = save_data.get("coins", 0)
	paid_reroll_cost = int(save_data.get("paid_reroll_cost", base_reroll_cost))
	earned_free_reroll = save_data.get("earned_free_reroll", true)
	
	# Weapon state
	weapon_max_target = int(save_data.get("weapon_max_target", 0))
	
	# Reroll state
	rerolls_used = int(save_data.get("rerolls_used", 0))
	cards_interacted_this_room = save_data.get("cards_interacted_this_room", false)
	
	# Joker state
	armorer_equipped = save_data.get("armorer_equipped", false)
	rooms_since_joker_discarded = int(save_data.get("rooms_since_joker_discarded", 0))
	
	# Floor items
	floor_items_spawned = int(save_data.get("floor_items_spawned", 0))
	
	# Background theme
	current_theme_index = int(save_data.get("current_theme_index", 0))
	
	# Defeated cards
	defeated_cards_data = save_data.get("defeated_cards_data", [])
	
	# Discard pile - ensure values are integers (JSON converts to float)
	var loaded_discard = save_data.get("discard_pile_data", [])
	discard_pile_data.clear()
	for card_data in loaded_discard:
		discard_pile_data.append({
			"suit": card_data.suit,
			"value": int(card_data.value)
		})
	
	# Bought cards - ensure values are integers
	var loaded_bought = save_data.get("bought_cards_pile", [])
	bought_cards_pile.clear()
	for card_data in loaded_bought:
		bought_cards_pile.append({
			"suit": card_data.suit,
			"value": int(card_data.value)
		})
	
	special_weapon_data = save_data.get("special_weapon_data", {})
	special_weapon_damage_taken = int(save_data.get("special_weapon_damage_taken", 0))
	special_weapon_used_this_room = save_data.get("special_weapon_used_this_room", false)
	
	# Items
	var saved_items = save_data.get("player_items", [null, null, null])
	player_items = [null, null, null]
	for i in range(min(saved_items.size(), 3)):
		if saved_items[i] != null:
			player_items[i] = saved_items[i]
	
	# Rebuild deck from saved data - ensure values are integers
	deck.clear()
	var saved_deck = save_data.get("deck", [])
	for card_data in saved_deck:
		deck.append({
			"suit": card_data.suit,
			"value": int(card_data.value),
			"is_armored": card_data.get("is_armored", false),
			"is_powered": card_data.get("is_powered", false)
		})
	
	# Shop state
	shop_reroll_cost = int(save_data.get("shop_reroll_cost", 5))
	joker_has_shop = save_data.get("joker_has_shop", false)
	
	# Load joker_shop_inventory with int casting for values
	var loaded_shop_inv = save_data.get("joker_shop_inventory", [])
	joker_shop_inventory.clear()
	for item in loaded_shop_inv:
		var fixed_item = item.duplicate()
		if fixed_item.has("value"):
			fixed_item["value"] = int(fixed_item["value"])
		if fixed_item.has("price"):
			fixed_item["price"] = int(fixed_item["price"])
		joker_shop_inventory.append(fixed_item)
	
	# Load shop_saved_room_cards with int casting
	var loaded_shop_room = save_data.get("shop_saved_room_cards", [])
	shop_saved_room_cards.clear()
	for card_data in loaded_shop_room:
		shop_saved_room_cards.append({
			"suit": card_data.suit,
			"value": int(card_data.value),
			"is_armored": card_data.get("is_armored", false),
			"is_powered": card_data.get("is_powered", false)
		})
	

	
	# Update visuals
	_update_deck_visual()
	_update_coin_label()
	_update_bought_cards_visual()
	_update_special_weapon_slot_ui()
	
	for i in range(3):
		_update_item_slot_visual(i)
	
	# Recreate room cards
	var room_positions = _get_room_positions()
	var deck_pos = _get_deck_position()
	var saved_room_cards_data = save_data.get("room_cards_data", [])
	
	for i in range(saved_room_cards_data.size()):
		var card_data = saved_room_cards_data[i]
		var card_instance = CardScene.instantiate()
		add_child(card_instance)
		card_instance.setup(card_data.suit, int(card_data.value))
		
		if i < room_positions.size():
			card_instance.position = room_positions[i]
			card_instance.original_position = room_positions[i]
		else:
			card_instance.position = room_positions[0]
			card_instance.original_position = room_positions[0]
		
		card_instance.is_in_room = true
		card_instance.card_picked_up.connect(_on_card_picked_up)
		card_instance.card_released.connect(_on_card_released)
		room_cards.append(card_instance)
		
		# Restore armored state
		if card_data.get("is_armored", false):
			card_instance.set_armored(true)
		
		# Restore powered state
		if card_data.get("is_powered", false):
			card_instance.set_powered(true, int(card_data.value))
		
		# Restore poison state
		if card_data.get("poisoned", false):
			card_instance.set_meta("poisoned", true)
			if card_data.has("original_value"):
				card_instance.set_meta("original_value", int(card_data.original_value))
			card_instance.set_poison_tint(true)
			card_instance.modulate = Color(0.6, 1.0, 0.6)
	
	# Recreate equipped weapon
	var weapon_data = save_data.get("equipped_weapon_data", null)
	if weapon_data != null:
		var weapon_instance = CardScene.instantiate()
		add_child(weapon_instance)
		weapon_instance.setup(weapon_data.suit, int(weapon_data.value))
		weapon_instance.position = weapon_slot.position
		weapon_instance.is_in_room = false
		equipped_weapon = weapon_instance
	
# Recreate last monster card
	var monster_data = save_data.get("last_monster_data", null)
	if monster_data != null:
		var monster_instance = CardScene.instantiate()
		add_child(monster_instance)
		monster_instance.setup(monster_data.suit, int(monster_data.value))
		monster_instance.position = _get_last_monster_position()
		monster_instance.z_index = 50
		monster_instance.is_in_room = false
		last_monster_card = monster_instance
	
	# Recreate joker if saved
	if save_data.get("has_equipped_joker", false):
		var joker_instance = CardScene.instantiate()
		add_child(joker_instance)
		var joker_type = int(save_data.get("equipped_joker_type", 0))
		joker_instance.setup("joker", joker_type)
		joker_instance.position = joker_slot.position if joker_slot else center
		joker_instance.is_in_room = false
		equipped_joker = joker_instance
		
		if joker_slot_sprite:
			joker_slot_sprite.visible = false
	
	# Recreate room items
	var room_items_data = save_data.get("room_items_data", [])
	for item_data in room_items_data:
		var item_type = item_data.get("item_type", "")
		if item_type != "" and ITEM_TYPES.has(item_type):
			var pos = Vector2(item_data.get("position_x", center.x), item_data.get("position_y", center.y))
			_spawn_item_at_position({"type": item_type}, pos)
	
	# Update UI
	_update_card_slots()
	_update_ui()
	
	_add_dialogue("Continuing your adventure...")
	_add_dialogue("")
	
	loading_saved_run = false
	return true



func _spawn_item_at_position(item_data: Dictionary, pos: Vector2) -> void:
	var item_type = ""
	for type_name in ITEM_TYPES:
		if ITEM_TYPES[type_name].texture == item_data.get("texture", ""):
			item_type = type_name
			break
	
	if item_type == "":
		item_type = item_data.get("type", "scissors")
	
	if not ITEM_TYPES.has(item_type):
		return
	
	var stored_data = ITEM_TYPES[item_type]
	
	var item_node = Node2D.new()
	item_node.name = "RoomItem_" + item_type
	item_node.position = pos
	item_node.z_index = 10
	item_node.set_meta("item_type", item_type)
	item_node.set_meta("original_position", pos)
	item_node.set_meta("is_hovered", false)
	item_node.set_meta("hover_intensity", 0.0)
	item_node.set_meta("wave_phase", randf() * TAU)
	item_node.set_meta("wave_time", 0.0)
	item_node.set_meta("is_in_room", true)
	item_node.set_meta("is_animating", false)
	add_child(item_node)
	
	# Shadow
	var shadow = Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = load(stored_data.texture)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.position = Vector2(4, 4)
	shadow.scale = Vector2(1.5, 1.5)
	shadow.z_index = -1
	item_node.add_child(shadow)
	
	# Main sprite
	var sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(stored_data.texture)
	sprite.scale = Vector2(1.5, 1.5)
	sprite.z_index = 0
	item_node.add_child(sprite)
	
	# Price label - THE MERCHANT CHALLENGE shows "FREE"
	var price_label = Label.new()
	price_label.name = "PriceLabel"
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		price_label.text = "FREE"
		price_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	else:
		price_label.text = str(stored_data.price) + "c"
		price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.position = Vector2(-25, 50)
	price_label.size = Vector2(50, 20)
	price_label.add_theme_font_size_override("font_size", 12)
	price_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	price_label.z_index = 5
	item_node.add_child(price_label)
	
	# Popup panel for description
	var popup_width = 140
	var popup_height = 460
	var popup_panel = Panel.new()
	popup_panel.name = "DescPopup"
	popup_panel.size = Vector2(popup_width, popup_height)
	popup_panel.position = Vector2(-popup_width/2, -80)
	popup_panel.z_index = 100
	popup_panel.modulate.a = 0.0
	
	var popup_style = StyleBoxFlat.new()
	popup_style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	popup_style.corner_radius_top_left = 8
	popup_style.corner_radius_top_right = 8
	popup_style.corner_radius_bottom_left = 8
	popup_style.corner_radius_bottom_right = 8
	popup_style.border_width_left = 2
	popup_style.border_width_right = 2
	popup_style.border_width_top = 2
	popup_style.border_width_bottom = 2
	popup_style.border_color = Color(0.6, 0.5, 0.3, 0.9)
	popup_panel.add_theme_stylebox_override("panel", popup_style)
	
	var popup_label = Label.new()
	popup_label.name = "PopupLabel"
	popup_label.text = stored_data.name + "\n" + stored_data.description
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.anchor_left = 0
	popup_label.anchor_top = 0
	popup_label.anchor_right = 1
	popup_label.anchor_bottom = 1
	popup_label.offset_left = 8
	popup_label.offset_top = 5
	popup_label.offset_right = -8
	popup_label.offset_bottom = -5
	popup_label.add_theme_font_size_override("font_size", 8)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	popup_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	popup_panel.add_child(popup_label)
	
	item_node.add_child(popup_panel)
	
	# Area for interaction
	var area = Area2D.new()
	area.name = "Area"
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(50, 50)
	collision.shape = shape
	area.add_child(collision)
	area.input_event.connect(_on_room_item_input.bind(item_node))
	area.mouse_entered.connect(_on_room_item_mouse_entered.bind(item_node))
	area.mouse_exited.connect(_on_room_item_mouse_exited.bind(item_node))
	item_node.add_child(area)
	
	room_item_nodes.append(item_node)
	room_item_data.append({"type": item_type, "node": item_node})

func _hide_all_for_transition() -> void:
	# Hide everything until transition completes
	if deck_sprite:
		deck_sprite.modulate.a = 0.0
	if deck_shadow:
		deck_shadow.modulate.a = 0.0
	if deck_count_label:
		deck_count_label.modulate.a = 0.0
	if health_icon:
		health_icon.modulate.a = 0.0
	if health_label:
		health_label.modulate.a = 0.0
	if hand_slot:
		hand_slot.modulate.a = 0.0
	if hand_label:
		hand_label.modulate.a = 0.0
	if weapon_slot:
		weapon_slot.modulate.a = 0.0
	if weapon_label:
		weapon_label.modulate.a = 0.0
	if new_room_button:
		new_room_button.modulate.a = 0.0
	if dialogue_scroll:
		dialogue_scroll.modulate.a = 0.0
	if settings_button:
		settings_button.modulate.a = 0.0
	if menu_button:
		menu_button.modulate.a = 0.0
	
	for slot in card_slots:
		if slot.container:
			slot.container.modulate.a = 0.0
	
	if GameData.current_mode == GameData.GameMode.HARD:
		if joker_slot:
			joker_slot.modulate.a = 0.0
		if joker_slot_sprite:
			joker_slot_sprite.modulate.a = 0.0
		if joker_label:
			joker_label.modulate.a = 0.0
		if sell_slot:
			sell_slot.modulate.a = 0.0
		if sell_label:
			sell_label.modulate.a = 0.0
		if buy_slot:
			buy_slot.modulate.a = 0.0
		if buy_label:
			buy_label.modulate.a = 0.0
		if coin_label:
			coin_label.modulate.a = 0.0
		if bought_cards_deck_sprite:
			bought_cards_deck_sprite.modulate.a = 0.0
		if bought_cards_deck_shadow:
			bought_cards_deck_shadow.modulate.a = 0.0
		if bought_cards_label:
			bought_cards_label.modulate.a = 0.0
		if special_weapon_slot_bg:
			special_weapon_slot_bg.modulate.a = 0.0
		if special_weapon_label_node:
			special_weapon_label_node.modulate.a = 0.0
		if special_weapon_recharge_label:
			special_weapon_recharge_label.modulate.a = 0.0
		for i in range(item_slot_sprites.size()):
			if item_slot_sprites[i]:
				item_slot_sprites[i].modulate.a = 0.0

func _on_transition_finished() -> void:
	_animate_intro()

func _animate_intro() -> void:
	intro_animating = true
	var base_duration = 0.5
	var screen_bottom = get_viewport_rect().size.y + 300
	
	# Store original positions
	var deck_target = deck_sprite.position if deck_sprite else Vector2.ZERO
	var deck_shadow_target = deck_shadow.position if deck_shadow else Vector2.ZERO
	var health_target = health_icon.position if health_icon else Vector2.ZERO
	var hand_target = hand_slot.position if hand_slot else Vector2.ZERO
	var weapon_target = weapon_slot.position if weapon_slot else Vector2.ZERO
	
	# Start elements off screen (below)
	if deck_sprite:
		deck_sprite.position.y = screen_bottom
		deck_sprite.modulate.a = 0.0
	if deck_shadow:
		deck_shadow.position.y = screen_bottom + 8
		deck_shadow.modulate.a = 0.0
	if deck_count_label:
		deck_count_label.modulate.a = 0.0
	if health_icon:
		health_icon.position.y = screen_bottom
		health_icon.modulate.a = 0.0
	if health_label:
		health_label.modulate.a = 0.0
	if hand_slot:
		hand_slot.position.y = screen_bottom
	if hand_label:
		hand_label.modulate.a = 0.0
	if weapon_slot:
		weapon_slot.position.y = screen_bottom
	if weapon_label:
		weapon_label.modulate.a = 0.0
	if new_room_button:
		new_room_button.modulate.a = 0.0
	if dialogue_scroll:
		dialogue_scroll.modulate.a = 0.0
	if settings_button:
		settings_button.modulate.a = 0.0
	if menu_button:
		menu_button.modulate.a = 0.0
	
	# Hide card slot containers
	for slot in card_slots:
		if slot.container:
			slot.container.modulate.a = 0.0
	
	# Hard mode elements
	if GameData.current_mode == GameData.GameMode.HARD:
		if joker_slot:
			joker_slot.position.y = screen_bottom
		if joker_slot_sprite:
			joker_slot_sprite.position.y = screen_bottom
		if joker_label:
			joker_label.modulate.a = 0.0
		if sell_slot:
			sell_slot.position.y = screen_bottom
		if sell_label:
			sell_label.modulate.a = 0.0
		if buy_slot:
			buy_slot.position.y = screen_bottom
		if buy_label:
			buy_label.modulate.a = 0.0
		if coin_label:
			coin_label.modulate.a = 0.0
		if bought_cards_deck_sprite:
			bought_cards_deck_sprite.position.y = screen_bottom
		if bought_cards_deck_shadow:
			bought_cards_deck_shadow.position.y = screen_bottom
		if bought_cards_label:
			bought_cards_label.modulate.a = 0.0
		if special_weapon_slot_bg:
			special_weapon_slot_bg.modulate.a = 0.0
		if special_weapon_label_node:
			special_weapon_label_node.modulate.a = 0.0
		if special_weapon_recharge_label:
			special_weapon_recharge_label.modulate.a = 0.0
		for i in range(item_slot_sprites.size()):
			if item_slot_sprites[i]:
				item_slot_sprites[i].modulate.a = 0.0
	
	# Animate deck in
	var deck_tween = create_tween()
	deck_tween.set_parallel(true)
	if deck_sprite:
		deck_tween.tween_property(deck_sprite, "position:y", deck_target.y, base_duration).set_delay(0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		deck_tween.tween_property(deck_sprite, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.1)
	if deck_shadow:
		deck_tween.tween_property(deck_shadow, "position:y", deck_shadow_target.y, base_duration).set_delay(0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		deck_tween.tween_property(deck_shadow, "modulate:a", 0.4, base_duration * 0.6).set_delay(0.1)
	if deck_count_label:
		deck_tween.tween_property(deck_count_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.2)
	
	# Animate health in
	var health_tween = create_tween()
	health_tween.set_parallel(true)
	if health_icon:
		health_tween.tween_property(health_icon, "position:y", health_target.y, base_duration).set_delay(0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		health_tween.tween_property(health_icon, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.15)
	if health_label:
		health_tween.tween_property(health_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.25)
	
	# Animate slots in
	var slots_tween = create_tween()
	slots_tween.set_parallel(true)
	if hand_slot:
		slots_tween.tween_property(hand_slot, "position:y", hand_target.y, base_duration).set_delay(0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if hand_label:
		slots_tween.tween_property(hand_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.3)
	if weapon_slot:
		slots_tween.tween_property(weapon_slot, "position:y", weapon_target.y, base_duration).set_delay(0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if weapon_label:
		slots_tween.tween_property(weapon_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.35)
	
	# Animate card slot containers
	for i in range(card_slots.size()):
		var slot = card_slots[i]
		if slot.container:
			slots_tween.tween_property(slot.container, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.2 + i * 0.05)
	
	# Animate UI in
	var ui_tween = create_tween()
	ui_tween.set_parallel(true)
	if new_room_button:
		ui_tween.tween_property(new_room_button, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.35)
	if dialogue_scroll:
		ui_tween.tween_property(dialogue_scroll, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.25)
	if settings_button:
		ui_tween.tween_property(settings_button, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.4)
	if menu_button:
		ui_tween.tween_property(menu_button, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.4)
	
	# Hard mode elements animation
	if GameData.current_mode == GameData.GameMode.HARD:
		var hard_tween = create_tween()
		hard_tween.set_parallel(true)
		
		var joker_target = _get_joker_slot_position().y
		var sell_target = _get_sell_slot_position().y
		var buy_target = _get_buy_slot_position().y
		var bought_target = _get_bought_cards_position().y
		
		if joker_slot:
			hard_tween.tween_property(joker_slot, "position:y", joker_target, base_duration).set_delay(0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if joker_slot_sprite:
			hard_tween.tween_property(joker_slot_sprite, "position:y", joker_target, base_duration).set_delay(0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if joker_label:
			hard_tween.tween_property(joker_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.4)
		if sell_slot:
			hard_tween.tween_property(sell_slot, "position:y", sell_target, base_duration).set_delay(0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if sell_label:
			hard_tween.tween_property(sell_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.45)
		if buy_slot:
			hard_tween.tween_property(buy_slot, "position:y", buy_target, base_duration).set_delay(0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if buy_label:
			hard_tween.tween_property(buy_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.5)
		if coin_label:
			hard_tween.tween_property(coin_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.35)
		if bought_cards_deck_sprite:
			hard_tween.tween_property(bought_cards_deck_sprite, "position:y", bought_target, base_duration).set_delay(0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if bought_cards_deck_shadow:
			hard_tween.tween_property(bought_cards_deck_shadow, "position:y", bought_target + 4, base_duration).set_delay(0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if bought_cards_label:
			hard_tween.tween_property(bought_cards_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.55)
		if special_weapon_slot_bg:
			hard_tween.tween_property(special_weapon_slot_bg, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.4)
		if special_weapon_label_node:
			hard_tween.tween_property(special_weapon_label_node, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.45)
		if special_weapon_recharge_label:
			hard_tween.tween_property(special_weapon_recharge_label, "modulate:a", 1.0, base_duration * 0.6).set_delay(0.45)
		for i in range(item_slot_sprites.size()):
			if item_slot_sprites[i]:
				hard_tween.tween_property(item_slot_sprites[i], "modulate:a", 1.0, base_duration * 0.6).set_delay(0.5 + i * 0.05)
	
	# Complete intro and start game
	var final_tween = create_tween()
	final_tween.tween_interval(base_duration + 0.6)
	final_tween.tween_callback(_on_intro_complete)


func _on_intro_complete() -> void:
	intro_animating = false
	_start_game()


func _check_floor_transition() -> void:
	if GameData.current_mode != GameData.GameMode.HARD:
		return
	
	var current = _get_current_floor()
	
	if current != last_announced_floor:
		_announce_floor_transition(current)

func _announce_floor_transition(floor_num: int) -> void:
	last_announced_floor = floor_num
	var floor_name = FLOOR_NAMES.get(floor_num, "Unknown")
	
	_add_dialogue("")
	_add_dialogue("═══════════════════════════")
	
	match floor_num:
		1:
			_add_dialogue("   FLOOR 1: " + floor_name.to_upper())
			_add_dialogue("   The journey begins...")
		2:
			_add_dialogue("   FLOOR 2: " + floor_name.to_upper())
			_add_dialogue("   Armored foes lurk here!")
			_add_dialogue("   Beware of powered entities...")
		3:
			_add_dialogue("   FLOOR 3: " + floor_name.to_upper())
			_add_dialogue("   Only the strongest monsters remain!")
			_add_dialogue("   Steel yourself for battle!")
	
	_add_dialogue("═══════════════════════════")
	_add_dialogue("")
	


func _get_bottom_slot_positions() -> Dictionary:
	# Order: Sell, Health, Weapon, Bare Hand, Buy, Special Weapon
	# 6 slots equally spaced
	var num_slots = 6
	var total_width = screen_size.x - 200  # Padding on sides
	var spacing = total_width / (num_slots - 1)
	var start_x = 100
	var y = screen_size.y - 100
	
	return {
		"sell": Vector2(start_x, y),
		"health": Vector2(start_x + spacing, y),
		"weapon": Vector2(start_x + spacing * 2, y),
		"hand": Vector2(start_x + spacing * 3, y),
		"buy": Vector2(start_x + spacing * 4, y),
		"special": Vector2(start_x + spacing * 5, y)
	}


func _create_fps_label() -> void:
	var fps_label = Label.new()
	fps_label.name = "FPSLabel"
	fps_label.position = Vector2(10, 10)
	fps_label.size = Vector2(300, 100)
	fps_label.z_index = 1000
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	fps_label.add_theme_color_override("font_color", Color(0, 1, 0))
	add_child(fps_label)
	

func _debug_spawn_armored() -> void:
	var card_instance = CardScene.instantiate()
	add_child(card_instance)
	var monster_suit = "spades" if randf() > 0.5 else "clubs"
	var monster_value = randi_range(6, 14)
	card_instance.setup(monster_suit, monster_value)
	card_instance.set_armored(true)
	card_instance.position = get_global_mouse_position()
	card_instance.original_position = card_instance.position
	card_instance.is_in_room = true
	card_instance.card_picked_up.connect(_on_card_picked_up)
	card_instance.card_released.connect(_on_card_released)
	room_cards.append(card_instance)
	
	_add_dialogue("[DEBUG] Spawned Armored Monster!")
	_add_dialogue("")

func _debug_spawn_powered() -> void:
	var card_instance = CardScene.instantiate()
	add_child(card_instance)
	var power_value = randi_range(15, 20)
	card_instance.setup("powered", power_value)
	card_instance.position = get_global_mouse_position()
	card_instance.original_position = card_instance.position
	card_instance.is_in_room = true
	card_instance.card_picked_up.connect(_on_card_picked_up)
	card_instance.card_released.connect(_on_card_released)
	room_cards.append(card_instance)
	
	_add_dialogue("[DEBUG] Spawned Powered Monster (Value: " + str(power_value) + ")!")
	_add_dialogue("")


func _show_door_tooltip(card: Node) -> void:
	if door_tooltip and is_instance_valid(door_tooltip):
		return
	
	var popup_width = 150
	var popup_height = 55
	
	door_tooltip = Panel.new()
	door_tooltip.z_index = 100
	door_tooltip.size = Vector2(popup_width, popup_height)
	door_tooltip.position = Vector2(card.global_position.x - popup_width / 2.0, card.global_position.y + 50)
	door_tooltip.modulate.a = 0.0
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.1, 0.1, 0.95)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.6, 0.4, 0.3, 0.8)
	door_tooltip.add_theme_stylebox_override("panel", style)
	
	var popup_label = Label.new()
	popup_label.text = "CREEPY DOOR\nLocked: Requires Key"
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.anchor_left = 0
	popup_label.anchor_top = 0
	popup_label.anchor_right = 1
	popup_label.anchor_bottom = 1
	popup_label.offset_left = 8
	popup_label.offset_top = 5
	popup_label.offset_right = -8
	popup_label.offset_bottom = -5
	popup_label.add_theme_font_size_override("font_size", 9)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	popup_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	door_tooltip.add_child(popup_label)
	
	add_child(door_tooltip)
	
	var target_y = card.global_position.y + 70
	var tween = create_tween()
	tween.tween_property(door_tooltip, "modulate:a", 1.0, 0.15)
	tween.parallel().tween_property(door_tooltip, "position:y", target_y, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)



func _hide_door_tooltip() -> void:
	if door_tooltip and is_instance_valid(door_tooltip):
		door_tooltip.queue_free()
		door_tooltip = null

func _save_room_start_state() -> void:
	var room_positions = _get_room_positions()
	
	saved_state = {
		# Player stats
		"player_health": player_health,
		"max_health": max_health,
		"coins": coins,
		
		# Weapon state
		"weapon_max_target": weapon_max_target,
		"equipped_weapon_data": null,
		"last_monster_data": null,
		
		# Special weapon state
		"special_weapon_crafted": special_weapon_crafted,
		"special_weapon_value": special_weapon_value,
		"special_weapon_type": special_weapon_type,
		"special_weapon_max_target": special_weapon_max_target,
		"special_weapon_cards": [],
		
		# Room state
		"room_cards_data": [],
		"deck_data": deck.duplicate(true),
		
		# Items
		"player_items": player_items.duplicate(),
		"shield_active": shield_active,
		
		# Room progress
		"room_count": room_count,
		"rerolls_used": rerolls_used,
		"free_reroll_used_this_room": free_reroll_used_this_room,
		"earned_free_reroll": earned_free_reroll,
		"paid_reroll_cost": paid_reroll_cost,
		
		# Stats
		"stats_monsters_defeated": stats_monsters_defeated,
		"stats_damage_taken": stats_damage_taken,
		"stats_damage_dealt": stats_damage_dealt,
		"stats_coins_collected": stats_coins_collected,
		
		# Coin positions
		"coin_positions": [],
		
		# Room positions
		"room_positions": room_positions
	}
	
	# Save equipped weapon
	if equipped_weapon and is_instance_valid(equipped_weapon):
		saved_state.equipped_weapon_data = {"suit": equipped_weapon.suit, "value": equipped_weapon.value}
	
	# Save last monster card
	if last_monster_card and is_instance_valid(last_monster_card):
		saved_state.last_monster_data = {"suit": last_monster_card.suit, "value": last_monster_card.value}
	
	# Save room cards with slot index
	for i in range(room_cards.size()):
		var card = room_cards[i]
		if is_instance_valid(card):
			var card_data = {
				"suit": card.suit,
				"value": card.value,
				"slot_index": i,
				"poisoned": false,
				"poison_value": card.value
			}
			saved_state.room_cards_data.append(card_data)
	
	# Save special weapon cards
	for i in range(special_weapon_cards.size()):
		if special_weapon_cards[i] != null:
			saved_state.special_weapon_cards.append(special_weapon_cards[i].duplicate())
		else:
			saved_state.special_weapon_cards.append(null)
	
	# Save coin positions
	for coin in coin_nodes:
		if is_instance_valid(coin):
			saved_state.coin_positions.append(coin.position)
	
	has_saved_state = true


func _save_game_state() -> void:
	last_game_state = {
		"player_health": player_health,
		"max_health": max_health,
		"coins": coins,
		"weapon_max_target": weapon_max_target,
		"special_weapon_max_target": special_weapon_max_target,
		"equipped_weapon_data": null,
		"last_monster_data": null,
		"room_cards_data": [],
		"player_items": player_items.duplicate(),
		"shield_active": shield_active,
		"special_weapon_crafted": special_weapon_crafted,
		"special_weapon_value": special_weapon_value,
		"special_weapon_type": special_weapon_type,
		"special_weapon_cards": special_weapon_cards.duplicate()
	}
	
	if equipped_weapon and is_instance_valid(equipped_weapon):
		last_game_state.equipped_weapon_data = {"suit": equipped_weapon.suit, "value": equipped_weapon.value}
	
	if last_monster_card and is_instance_valid(last_monster_card):
		last_game_state.last_monster_data = {"suit": last_monster_card.suit, "value": last_monster_card.value}
	
	for card in room_cards:
		if is_instance_valid(card):
			last_game_state.room_cards_data.append({
				"suit": card.suit,
				"value": card.value,
				"position": card.position,
				"poisoned": card.has_meta("poisoned") and card.get_meta("poisoned")
			})


func _create_item_slots() -> void:
	item_container = Node2D.new()
	item_container.z_index = 10
	add_child(item_container)
	
	var room_positions = _get_room_positions()
	var padding = 30
	var bottom_y = room_positions[0].y + 95 + padding
	
	var slot_size = 40
	var slot_spacing = 50
	var total_width = slot_spacing * 2
	var start_x = center.x - total_width / 2
	
	# Items label ABOVE the slots - BIGGER and MORE SPACE
	var items_label = Label.new()
	items_label.text = "ITEMS"
	items_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_label.position = Vector2(center.x - 60, bottom_y - 5)  # Moved up (was +5)
	items_label.size = Vector2(120, 30)
	items_label.add_theme_font_size_override("font_size", 14)  # Bigger (was 10)
	items_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	items_label.add_theme_color_override("font_color", Color(0.7, 0.6, 0.5))
	items_label.z_index = 20
	item_container.add_child(items_label)
	
	for i in range(3):
		var slot_x = start_x + (i * slot_spacing)
		var slot_pos = Vector2(slot_x, bottom_y + 45)  # More space from label (was +35)
		
		# Border first (behind)
		var slot_border = ColorRect.new()
		slot_border.position = Vector2(slot_pos.x - slot_size/2 - 2, slot_pos.y - slot_size/2 - 2)
		slot_border.size = Vector2(slot_size + 4, slot_size + 4)
		slot_border.color = Color(0.3, 0.3, 0.35, 0.9)
		slot_border.z_index = 9
		slot_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_container.add_child(slot_border)
		
		# Background
		var slot_bg = ColorRect.new()
		slot_bg.position = Vector2(slot_pos.x - slot_size/2, slot_pos.y - slot_size/2)
		slot_bg.size = Vector2(slot_size, slot_size)
		slot_bg.color = Color(0.12, 0.12, 0.15, 0.8)
		slot_bg.z_index = 10
		slot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_container.add_child(slot_bg)
		
		# Clickable area
		var slot_area = Area2D.new()
		slot_area.name = "ItemSlot" + str(i)
		slot_area.position = slot_pos
		slot_area.z_index = 20
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(slot_size, slot_size)
		collision.shape = shape
		slot_area.add_child(collision)
		slot_area.input_event.connect(_on_item_slot_input.bind(i))
		item_container.add_child(slot_area)
		
		item_slot_areas.append(slot_area)
		item_slots.append({"area": slot_area, "bg": slot_bg, "border": slot_border, "position": slot_pos})
		item_slot_sprites.append(null)


func _on_item_slot_input(_viewport: Node, event: InputEvent, _shape_idx: int, slot_index: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if player_items[slot_index] != null and not item_dragging:
				_start_item_drag(slot_index)

func _start_item_drag(slot_index: int) -> void:
	var item_type = player_items[slot_index]
	if item_type == null:
		return
	
	item_dragging = true
	item_drag_start_slot = slot_index
	dragged_item = ITEM_TYPES[item_type].duplicate()
	dragged_item["type"] = item_type
	
	# Create drag sprite at higher z-index
	item_drag_sprite = Sprite2D.new()
	item_drag_sprite.texture = load(ITEM_TYPES[item_type].texture)
	item_drag_sprite.position = get_global_mouse_position()
	item_drag_sprite.scale = Vector2(2, 2)  # Larger when dragging for visibility
	item_drag_sprite.z_index = 200  # Very high so it's always on top
	add_child(item_drag_sprite)  # Add to main scene, not item_container
	
	# Hide the slot sprite
	if item_slot_sprites[slot_index]:
		item_slot_sprites[slot_index].visible = false

func _update_item_drag() -> void:
	if item_dragging and item_drag_sprite:
		item_drag_sprite.position = get_global_mouse_position()
		_update_item_drop_highlights()

func _end_item_drag() -> void:
	if not item_dragging:
		return
	
	var drop_result = _get_item_drop_target()
	var item_used = false
	
	if drop_result.valid:
		item_used = await _use_item_on_target(dragged_item.type, drop_result)
	
	if not item_used:
		if item_slot_sprites[item_drag_start_slot]:
			item_slot_sprites[item_drag_start_slot].visible = true
	
	if item_drag_sprite:
		item_drag_sprite.queue_free()
		item_drag_sprite = null
	
	item_dragging = false
	item_drag_start_slot = -1
	dragged_item = {}
	_clear_item_drop_highlights()

func _get_item_drop_target() -> Dictionary:
	var mouse_pos = get_global_mouse_position()
	var drop_radius = 80
	
	if mouse_pos.distance_to(hand_slot.global_position) < drop_radius:
		return {"valid": true, "target": "hand", "card": null}
	
	if mouse_pos.distance_to(weapon_slot.global_position) < drop_radius:
		return {"valid": true, "target": "weapon", "card": null}
	
	if mouse_pos.distance_to(health_icon.global_position) < drop_radius:
		return {"valid": true, "target": "health", "card": null}
	
	for card in room_cards:
		if is_instance_valid(card) and mouse_pos.distance_to(card.global_position) < 70:
			return {"valid": true, "target": "card", "card": card}
	
	return {"valid": false, "target": "", "card": null}

func _update_item_drop_highlights() -> void:
	var target = _get_item_drop_target()
	var item_type = dragged_item.get("type", "")
	
	hand_slot.modulate = Color(1, 1, 1)
	weapon_slot.modulate = Color(1, 1, 1)
	health_icon.modulate = Color(1, 1, 1)
	health_icon.scale = Vector2(4, 4)
	
	for card in room_cards:
		if is_instance_valid(card):
			# Preserve green tint if poisoned
			if card.has_meta("poisoned") and card.get_meta("poisoned"):
				card.modulate = Color(0.6, 1.0, 0.6)
			else:
				card.modulate = Color(1, 1, 1)
	
	if not target.valid:
		if item_drag_sprite:
			item_drag_sprite.modulate = Color(1, 0.5, 0.5)
		return
	
	var highlight_color = Color(1, 1, 0.5)
	var valid_target = false
	
	match item_type:
		"scissors":
			if target.target == "card" and target.card:
				target.card.modulate = highlight_color
				valid_target = true
		"magnifying_glass":
			if target.target == "hand":
				hand_slot.modulate = highlight_color
				valid_target = true
		"key":
			if target.target == "card" and target.card and target.card.suit == "door":
				target.card.modulate = highlight_color
				valid_target = true
		"magic_potion":
			if target.target == "health":
				health_icon.modulate = Color(0.5, 1, 0.5)
				health_icon.scale = Vector2(4.5, 4.5)
				valid_target = true
		"shield":
			if target.target == "hand":
				hand_slot.modulate = highlight_color
				valid_target = true
		"poison":
			if target.target == "card" and target.card and target.card.is_monster():
				target.card.modulate = Color(0.5, 1, 0.5)
				valid_target = true
		"hourglass":
			if last_action.size() > 0:
				valid_target = true
		"mirror_shard":
			if target.target == "card" and target.card and (target.card.is_weapon() or target.card.is_potion()):
				target.card.modulate = highlight_color
				valid_target = true
		"crowbar":
			if target.target == "weapon" and equipped_weapon:
				weapon_slot.modulate = highlight_color
				valid_target = true
	
	if item_drag_sprite:
		item_drag_sprite.modulate = Color(1.3, 1.3, 0.7) if valid_target else Color(1, 0.5, 0.5)

func _clear_item_drop_highlights() -> void:
	hand_slot.modulate = Color(1, 1, 1)
	weapon_slot.modulate = Color(1, 1, 1)
	health_icon.modulate = Color(1, 1, 1)
	health_icon.scale = Vector2(4, 4)
	
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.add_theme_color_override("font_color", Color(0.1, 0.4, 0.1))
	
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))
	
	if joker_slot_sprite and not equipped_joker:
		joker_slot_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
	
	if dragged_card and is_instance_valid(dragged_card):
		# Preserve green tint if poisoned
		if dragged_card.has_meta("poisoned") and dragged_card.get_meta("poisoned"):
			dragged_card.modulate = Color(0.6, 1.0, 0.6)
		else:
			dragged_card.modulate = Color(1, 1, 1)
	
	for card in room_cards:
		if is_instance_valid(card):
			# Preserve green tint if poisoned
			if card.has_meta("poisoned") and card.get_meta("poisoned"):
				card.modulate = Color(0.6, 1.0, 0.6)
			else:
				card.modulate = Color(1, 1, 1)

func _use_item_on_target(item_type: String, target: Dictionary) -> bool:
	match item_type:
		"scissors":
			if target.target == "card" and target.card:
				return _use_scissors(target.card)
		"magnifying_glass":
			if target.target == "hand":
				return _use_magnifying_glass()
		"key":
			if target.target == "card" and target.card and target.card.suit == "door":
				return await _use_key(target.card)  # Add await here
		"magic_potion":
			if target.target == "health":
				return _use_magic_potion()
		"shield":
			if target.target == "hand":
				return _use_shield()
		"poison":
			if target.target == "card" and target.card and target.card.is_monster():
				return _use_poison(target.card)
		"hourglass":
			return _use_hourglass()
		"mirror_shard":
			if target.target == "card" and target.card:
				return _use_mirror_shard(target.card)
		"crowbar":
			if target.target == "weapon" and equipped_weapon:
				return _use_crowbar()
	return false

func _use_scissors(card: Node) -> bool:
	# Can't split joker or door
	if card.suit == "joker" or card.suit == "door":
		_add_dialogue("The scissors can't cut this card!")
		return false
	
	# Can't split a card with value 2 or less
	if card.value <= 2:
		_add_dialogue("This card is too weak to split!")
		return false
	
	# CHECK FOR EMPTY SLOT FIRST
	var room_positions = _get_room_positions()
	var empty_slot_pos = null
	
	for pos in room_positions:
		var pos_occupied = false
		for existing_card in room_cards:
			if is_instance_valid(existing_card) and existing_card.position.distance_to(pos) < 50:
				pos_occupied = true
				break
		if not pos_occupied:
			for existing_item in room_item_nodes:
				if is_instance_valid(existing_item) and existing_item.position.distance_to(pos) < 50:
					pos_occupied = true
					break
		if not pos_occupied:
			empty_slot_pos = pos
			break
	
	# If no empty slot found, refuse to use scissors
	if empty_slot_pos == null:
		_add_dialogue("No room to split! Clear a slot first.")
		return false
	
	_complete_typing_instantly()
	SoundManager.play("scissors", -3.0)
	_save_game_state()
	
	var old_value = card.value
	var half_value = int(floor(float(old_value) / 2.0))
	var other_half = old_value - half_value
	
	# Update original card to half value
	card.value = half_value
	card.setup(card.suit, half_value)
	
	# Create second card at the empty slot
	var new_card = CardScene.instantiate()
	add_child(new_card)
	new_card.setup(card.suit, other_half)
	new_card.position = empty_slot_pos
	new_card.original_position = empty_slot_pos
	new_card.is_in_room = true
	new_card.card_picked_up.connect(_on_card_picked_up)
	new_card.card_released.connect(_on_card_released)
	room_cards.append(new_card)
	
	_add_dialogue("You cut the card in half!")
	_add_dialogue_orange("Split " + str(old_value) + " into " + str(half_value) + " and " + str(other_half) + "!")
	_add_dialogue("")
	
	_remove_item_from_slot(item_drag_start_slot)
	_update_card_slots()
	return true

func _on_scissors_card_dissolve(card: Node) -> void:
	if card.dissolve_complete.is_connected(_on_scissors_card_dissolve):
		card.dissolve_complete.disconnect(_on_scissors_card_dissolve)
	card.queue_free()

func _use_magnifying_glass() -> bool:
	if deck.size() == 0:
		_add_dialogue("The deck is empty, nothing to peek at!")
		return false
	
	if peek_active:
		_add_dialogue("You're already peeking at cards!")
		return false
	
	_complete_typing_instantly()
	SoundManager.play("glass_break", -3.0)
	_add_dialogue("You peer through the magnifying glass...")
	_add_dialogue("You see the next few cards in the deck.")
	_add_dialogue("")
	
	peek_active = true
	var cards_to_peek = min(4, deck.size())
	var room_positions = _get_room_positions()
	var peek_y = room_positions[0].y + 200
	var peek_spacing = 100
	var start_x = center.x - (cards_to_peek - 1) * peek_spacing / 2
	
	for i in range(cards_to_peek):
		var card_data = deck[i]
		var card_instance = CardScene.instantiate()
		add_child(card_instance)
		card_instance.setup(card_data.suit, card_data.value)
		card_instance.position = Vector2(start_x + i * peek_spacing, peek_y)
		card_instance.is_face_up = true  # Force face up
		card_instance._update_texture()   # Update texture to show front
		card_instance.is_in_room = false
		card_instance.modulate = Color(0.7, 0.7, 0.8)
		card_instance.z_index = 50
		peek_cards.append(card_instance)
	
	peek_button = Button.new()
	peek_button.text = "Put Back"
	peek_button.position = Vector2(center.x - 50, peek_y + 100)
	peek_button.size = Vector2(100, 35)
	peek_button.add_theme_font_size_override("font_size", 12)
	peek_button.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	peek_button.pressed.connect(_close_peek)
	peek_button.z_index = 51
	add_child(peek_button)
	
	_remove_item_from_slot(item_drag_start_slot)
	return true

func _close_peek() -> void:
	for card in peek_cards:
		if is_instance_valid(card):
			card.queue_free()
	peek_cards.clear()
	
	if peek_button:
		peek_button.queue_free()
		peek_button = null
	
	peek_active = false
	_add_dialogue("You put the cards back on the deck.")
	_add_dialogue("")

func _use_key(door_card: Node) -> bool:
	_complete_typing_instantly()
	
	SoundManager.play("crowbar", -3.0)  # Unlocking sound
	
	_add_dialogue("You unlock the mysterious door with the key!")
	
	var cards_to_skip = min(15, deck.size())
	if cards_to_skip > 0:
		_add_dialogue_orange("You skip past " + str(cards_to_skip) + " cards!")
	_add_dialogue("You slip through the doorway into a distant chamber...")
	_add_dialogue("")
	
	# Remove cards from deck (skip them)
	for i in range(cards_to_skip):
		if deck.size() > 0:
			deck.pop_front()
	
	# Clean up door card
	room_cards.erase(door_card)
	door_card.is_in_room = false
	if door_card.card_picked_up.is_connected(_on_card_picked_up):
		door_card.card_picked_up.disconnect(_on_card_picked_up)
	if door_card.card_released.is_connected(_on_card_released):
		door_card.card_released.disconnect(_on_card_released)
	door_card.queue_free()
	
	_remove_item_from_slot(item_drag_start_slot)
	_mark_interaction()
	
	# Clear ALL remaining room cards
	for card in room_cards:
		if is_instance_valid(card):
			if card.card_picked_up.is_connected(_on_card_picked_up):
				card.card_picked_up.disconnect(_on_card_picked_up)
			if card.card_released.is_connected(_on_card_released):
				card.card_released.disconnect(_on_card_released)
			card.queue_free()
	room_cards.clear()
	
	_clear_room_items()
	_update_deck_visual()
	_update_ui()
	
	await get_tree().create_timer(0.3).timeout
	_deal_room()
	return true

func _use_magic_potion() -> bool:
	_complete_typing_instantly()
	
	SoundManager.play("potion", -3.0)  # Play potion/heal sound
	
	max_health += 5
	player_health += 5
	
	_add_dialogue("You drink the Magic Potion!")
	_add_dialogue_orange("Your maximum health increased by 5!")
	_add_dialogue("")
	
	_show_heal_popup(health_icon.global_position, 5)
	
	_remove_item_from_slot(item_drag_start_slot)
	_update_ui()
	return true



func _use_shield() -> bool:
	_complete_typing_instantly()
	
	_save_game_state()
	
	# Play slot card sound when shield is equipped
	SoundManager.play("slot_card", -3.0)
	
	shield_active = true
	
	_add_dialogue("You raise the Shield!")
	_add_dialogue("The next attack will be blocked.")
	_add_dialogue("")
	
	_show_shield_visual()
	
	_remove_item_from_slot(item_drag_start_slot)
	return true



func _use_poison(card: Node) -> bool:
	_complete_typing_instantly()
	
	# Check if already poisoned
	if card.has_meta("poisoned") and card.get_meta("poisoned"):
		_add_dialogue("This monster is already poisoned!")
		_add_dialogue("")
		return false
	
	SoundManager.play("potion", -3.0)  # Play potion sound for poison
	
	_save_game_state()
	
	var old_value = card.value
	var new_value = int(ceil(float(card.value) / 2.0))
	
	# Save original value for when card is discarded
	card.set_meta("original_value", old_value)
	card.set_meta("poisoned", true)
	card.value = new_value
	
	_add_dialogue("You coat the monster in poison!")
	_add_dialogue_orange("Its strength reduced from " + str(old_value) + " to " + str(new_value) + "!")
	_add_dialogue("")
	
	# Apply green tint via shader
	card.set_poison_tint(true)
	
	# Also set modulate for additional visual feedback
	card.modulate = Color(0.6, 1.0, 0.6)
	
	# Add damage label showing the new poisoned value
	var damage_label = Label.new()
	damage_label.name = "PoisonDamageLabel"
	damage_label.text = str(new_value)
	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	damage_label.position = Vector2(-20, -20)
	damage_label.size = Vector2(40, 40)
	damage_label.add_theme_font_size_override("font_size", 24)
	damage_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	damage_label.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
	damage_label.z_index = 100
	card.add_child(damage_label)
	
	_remove_item_from_slot(item_drag_start_slot)
	return true




func _use_hourglass() -> bool:
	if not has_saved_state or saved_state.size() == 0:
		_add_dialogue("Nothing to undo!")
		return false
	
	_complete_typing_instantly()
	_add_dialogue("You turn back time with the Hourglass!")
	_add_dialogue("The room resets to how it was when you entered...")
	_add_dialogue("")
	
	# Restore player stats
	player_health = saved_state.player_health
	max_health = saved_state.max_health
	
	# Restore coins
	for coin in coin_nodes:
		if is_instance_valid(coin):
			coin.queue_free()
	coin_nodes.clear()
	coins = saved_state.coins
	
	for pos in saved_state.coin_positions:
		_create_coin(pos, Vector2.ZERO)
	_update_coin_label()
	
	# Restore weapon state
	weapon_max_target = saved_state.weapon_max_target
	
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.queue_free()
		equipped_weapon = null
	
	if saved_state.equipped_weapon_data:
		var wpn = CardScene.instantiate()
		add_child(wpn)
		wpn.setup(saved_state.equipped_weapon_data.suit, saved_state.equipped_weapon_data.value)
		wpn.position = weapon_slot.global_position
		wpn.is_in_room = false
		equipped_weapon = wpn
	
	# Restore last monster card
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.queue_free()
		last_monster_card = null
	
	if saved_state.last_monster_data:
		var mon = CardScene.instantiate()
		add_child(mon)
		mon.setup(saved_state.last_monster_data.suit, saved_state.last_monster_data.value)
		mon.position = _get_last_monster_position()
		mon.z_index = 50
		mon.is_in_room = false
		last_monster_card = mon
	
	# Clear current room cards
	for card in room_cards:
		if is_instance_valid(card):
			if card.card_picked_up.is_connected(_on_card_picked_up):
				card.card_picked_up.disconnect(_on_card_picked_up)
			if card.card_released.is_connected(_on_card_released):
				card.card_released.disconnect(_on_card_released)
			card.queue_free()
	room_cards.clear()
	
	# Restore room cards to their original positions
	var room_positions = saved_state.room_positions
	
	for card_data in saved_state.room_cards_data:
		var card = CardScene.instantiate()
		add_child(card)
		card.setup(card_data.suit, card_data.value)
		
		var slot_index = card_data.slot_index
		if slot_index >= 0 and slot_index < room_positions.size():
			card.position = room_positions[slot_index]
			card.original_position = room_positions[slot_index]
		else:
			card.position = room_positions[0]
			card.original_position = room_positions[0]
		
		card.is_in_room = true
		card.card_picked_up.connect(_on_card_picked_up)
		card.card_released.connect(_on_card_released)
		room_cards.append(card)
	
	# Restore deck
	deck = saved_state.deck_data.duplicate(true)
	
	# Restore special weapon data (NOT the armory UI slots - those only exist when armory is open)
	special_weapon_crafted = saved_state.special_weapon_crafted
	special_weapon_value = saved_state.special_weapon_value
	special_weapon_type = saved_state.special_weapon_type
	special_weapon_max_target = saved_state.special_weapon_max_target
	
	# Clear special weapon sprites if they exist (these are for the crafting UI, not main game)
	for i in range(special_weapon_sprites.size()):
		if special_weapon_sprites[i] != null:
			special_weapon_sprites[i].queue_free()
			special_weapon_sprites[i] = null
	
	# Restore special weapon cards data (just the data, not UI)
	for i in range(special_weapon_cards.size()):
		special_weapon_cards[i] = null
	
	for i in range(saved_state.special_weapon_cards.size()):
		if i < special_weapon_cards.size() and saved_state.special_weapon_cards[i] != null:
			special_weapon_cards[i] = saved_state.special_weapon_cards[i].duplicate()
	
	# Restore shield
	shield_active = saved_state.shield_active
	if shield_active:
		_show_shield_visual()
	else:
		_hide_shield_visual()
	
	# Restore items (remove hourglass)
	var hourglass_slot = item_drag_start_slot
	player_items = saved_state.player_items.duplicate()
	player_items[hourglass_slot] = null
	for i in range(3):
		_update_item_slot_visual(i)
	
	# Restore room progress
	cards_interacted_this_room = false
	room_count = saved_state.room_count
	rerolls_used = saved_state.rerolls_used
	free_reroll_used_this_room = saved_state.free_reroll_used_this_room
	earned_free_reroll = saved_state.earned_free_reroll
	paid_reroll_cost = saved_state.paid_reroll_cost
	
	# Restore stats
	stats_monsters_defeated = saved_state.stats_monsters_defeated
	stats_damage_taken = saved_state.stats_damage_taken
	stats_damage_dealt = saved_state.stats_damage_dealt
	stats_coins_collected = saved_state.stats_coins_collected
	
	_add_dialogue_orange("The room has been reset!")
	_add_dialogue("")
	
	_update_deck_visual()
	_update_card_slots()
	_update_ui()
	return true



func _show_shield_visual() -> void:
	if shield_visual:
		shield_visual.queue_free()
	
	shield_visual = Sprite2D.new()
	shield_visual.texture = load("res://Items/Shield.png")
	shield_visual.position = hand_slot.global_position
	shield_visual.scale = Vector2(1.5, 1.5)
	shield_visual.z_index = 50
	# Full opacity - no transparency
	shield_visual.modulate = Color(1.0, 1.0, 1.0, 1.0)
	add_child(shield_visual)
	
	# Hide the hand slot completely when shield is active
	hand_slot.visible = false
	
	# Change label to "Shield"
	if hand_label:
		hand_label.text = "Shield"

func _hide_shield_visual() -> void:
	if shield_visual:
		shield_visual.queue_free()
		shield_visual = null
	# Show the hand slot again
	hand_slot.visible = true
	hand_slot.modulate = Color(1, 1, 1)
	
	# Change label back to "Bare Hand"
	if hand_label:
		hand_label.text = "Bare Hand"


func _use_mirror_shard(card: Node) -> bool:
	if not card.is_weapon() and not card.is_potion():
		return false
	
	var room_positions = _get_room_positions()
	var empty_slot = -1
	
	for i in range(room_positions.size()):
		var slot_empty = true
		for existing_card in room_cards:
			if existing_card.position.distance_to(room_positions[i]) < 50:
				slot_empty = false
				break
		if slot_empty:
			empty_slot = i
			break
	
	if empty_slot < 0:
		_add_dialogue("No empty slot to create a duplicate!")
		return false
	
	_complete_typing_instantly()
	SoundManager.play("crystal", -3.0)
	_add_dialogue("The Mirror Shard creates a perfect copy!")
	_add_dialogue("")
	
	var duplicate = CardScene.instantiate()
	add_child(duplicate)
	duplicate.setup(card.suit, card.value)
	duplicate.position = card.position
	duplicate.is_in_room = true
	duplicate.card_picked_up.connect(_on_card_picked_up)
	duplicate.card_released.connect(_on_card_released)
	duplicate.animate_to_position(room_positions[empty_slot], 0.3)
	room_cards.append(duplicate)
	
	_remove_item_from_slot(item_drag_start_slot)
	_update_card_slots()
	return true

func _use_crowbar() -> bool:
	if not equipped_weapon:
		return false
	
	_complete_typing_instantly()
	
	_save_game_state()
	SoundManager.play("crowbar", -3.0)
	_add_dialogue("You pry off the rust with the Crowbar!")
	_add_dialogue_orange("Your weapon can now hit any monster again!")
	_add_dialogue("")
	
	weapon_max_target = 0
	
	# Remove the last monster card visually
	if last_monster_card and is_instance_valid(last_monster_card):
		_add_to_discard_pile(last_monster_card)
		last_monster_card = null
	
	_remove_item_from_slot(item_drag_start_slot)
	_update_ui()
	return true

func _add_item_to_inventory(item_type: String) -> bool:
	for i in range(3):
		if player_items[i] == null:
			player_items[i] = item_type
			_update_item_slot_visual(i)
			return true
	return false

func _remove_item_from_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= 3:
		return
	
	player_items[slot_index] = null
	
	if item_slot_sprites[slot_index]:
		item_slot_sprites[slot_index].queue_free()
		item_slot_sprites[slot_index] = null

func _update_item_slot_visual(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= 3:
		return
	
	# Check if item_slot_sprites has been initialized
	if item_slot_sprites.size() <= slot_index:
		return
	
	if item_slot_sprites[slot_index]:
		item_slot_sprites[slot_index].queue_free()
		item_slot_sprites[slot_index] = null
	
	var item_type = player_items[slot_index]
	# Check for both null AND empty string
	if item_type == null or item_type == "":
		return
	
	# Also verify the item type exists in ITEM_TYPES
	if not ITEM_TYPES.has(item_type):
		return
	
	var sprite = Sprite2D.new()
	sprite.texture = load(ITEM_TYPES[item_type].texture)
	sprite.position = item_slots[slot_index].position
	sprite.scale = Vector2(1.0, 1.0)
	sprite.z_index = 15
	item_container.add_child(sprite)
	item_slot_sprites[slot_index] = sprite

func _has_item(item_type: String) -> bool:
	for item in player_items:
		if item == item_type:
			return true
	return false

func _count_items() -> int:
	var count = 0
	for item in player_items:
		if item != null:
			count += 1
	return count

func _check_phoenix_feather() -> bool:
	for i in range(3):
		if player_items[i] == "phoenix_feather":
			player_health = 1
			SoundManager.play("feather", -3.0)
			if health_label:
				health_label.text = "1/" + str(max_health)
			
			_complete_typing_instantly()
			_add_dialogue_orange("The Phoenix Feather burns bright!")
			_add_dialogue("You survive with 1 HP!")
			_add_dialogue("")
			
			_remove_item_from_slot(i)
			return true
	return false


func _detect_poker_hand() -> Dictionary:
	var result = {"type": "", "value": 0, "valid": false}
	
	var cards = []
	for card_data in special_weapon_cards:
		if card_data != null:
			cards.append(card_data)
	
	if cards.size() == 0:
		return result
	
	var total_value = 0
	for card in cards:
		total_value += card.value
	
	var rank_counts = {}
	var suit_counts = {}
	var values = []
	
	for card in cards:
		var rank = card.value
		var suit = card.suit
		values.append(rank)
		
		if not rank_counts.has(rank):
			rank_counts[rank] = 0
		rank_counts[rank] += 1
		
		if not suit_counts.has(suit):
			suit_counts[suit] = 0
		suit_counts[suit] += 1
	
	values.sort()
	
	var is_flush = suit_counts.size() == 1 and cards.size() >= 5
	
	var is_straight = false
	if cards.size() == 5:
		is_straight = true
		for i in range(1, values.size()):
			if values[i] != values[i-1] + 1:
				if not (i == values.size() - 1 and values[0] == 2 and values[values.size()-1] == 14):
					is_straight = false
					break
	
	var count_values = rank_counts.values()
	count_values.sort()
	count_values.reverse()
	
	if cards.size() == 5:
		if count_values[0] == 5:
			if is_flush:
				result = {"type": "Flush Five", "value": total_value * 5, "valid": true}
			else:
				result = {"type": "Five of a Kind", "value": total_value * 4, "valid": true}
		elif count_values[0] == 4:
			result = {"type": "Four of a Kind", "value": total_value * 3, "valid": true}
		elif count_values[0] == 3 and count_values[1] == 2:
			if is_flush:
				result = {"type": "Flush House", "value": total_value * 4, "valid": true}
			else:
				result = {"type": "Full House", "value": total_value * 2, "valid": true}
		elif is_straight and is_flush:
			result = {"type": "Straight Flush", "value": total_value * 4, "valid": true}
		elif is_flush:
			result = {"type": "Flush", "value": total_value * 2, "valid": true}
		elif is_straight:
			result = {"type": "Straight", "value": total_value * 2, "valid": true}
		elif count_values[0] == 3:
			result = {"type": "Three of a Kind", "value": total_value, "valid": true}
		elif count_values[0] == 2 and count_values[1] == 2:
			result = {"type": "Two Pair", "value": total_value, "valid": true}
		elif count_values[0] == 2:
			result = {"type": "Pair", "value": total_value, "valid": true}
		else:
			result = {"type": "High Card", "value": values[values.size()-1], "valid": true}
	elif cards.size() == 4:
		if count_values[0] == 4:
			result = {"type": "Four of a Kind", "value": total_value * 3, "valid": true}
		elif count_values[0] == 3:
			result = {"type": "Three of a Kind", "value": total_value, "valid": true}
		elif count_values[0] == 2 and count_values[1] == 2:
			result = {"type": "Two Pair", "value": total_value, "valid": true}
		elif count_values[0] == 2:
			result = {"type": "Pair", "value": total_value, "valid": true}
	elif cards.size() == 3:
		if count_values[0] == 3:
			result = {"type": "Three of a Kind", "value": total_value, "valid": true}
		elif count_values[0] == 2:
			result = {"type": "Pair", "value": total_value, "valid": true}
	elif cards.size() == 2:
		if count_values[0] == 2:
			result = {"type": "Pair", "value": total_value, "valid": true}
	elif cards.size() == 1:
		result = {"type": "High Card", "value": total_value, "valid": true}
	
	return result



func _create_buy_slot() -> void:
	var buy_pos = _get_buy_slot_position()
	
	var dollar_label = Label.new()
	dollar_label.name = "BuyDollarSign"
	dollar_label.text = "$"
	dollar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dollar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dollar_label.position = Vector2(buy_pos.x - 30, buy_pos.y - 30)
	dollar_label.size = Vector2(60, 60)
	dollar_label.add_theme_font_size_override("font_size", 48)
	dollar_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	dollar_label.add_theme_color_override("font_color", Color(0.4, 0.35, 0.1))
	dollar_label.z_index = 5
	add_child(dollar_label)
	
	buy_slot = Area2D.new()
	buy_slot.position = buy_pos
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 40
	collision.shape = shape
	buy_slot.add_child(collision)
	add_child(buy_slot)
	
	buy_label = Label.new()
	buy_label.text = "BUY"
	buy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buy_label.position = Vector2(buy_pos.x - 50, buy_pos.y + 40)
	buy_label.size = Vector2(100, 30)
	buy_label.add_theme_font_size_override("font_size", 14)
	buy_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	buy_label.add_theme_color_override("font_color", Color(0.6, 0.5, 0.2))
	
	var shader = load("res://shaders/text_effect.gdshader")
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("wave_amount", 0.3)
	mat.set_shader_parameter("pulse_amount", 0.02)
	mat.set_shader_parameter("label_size", buy_label.size)
	mat.set_shader_parameter("tint_color", Color(0.6, 0.5, 0.2))
	buy_label.material = mat
	
	add_child(buy_label)

func _get_buy_slot_position() -> Vector2:
	return _get_bottom_slot_positions().buy

func _create_sell_slot() -> void:
	var sell_pos = _get_sell_slot_position()
	
	var dollar_label = Label.new()
	dollar_label.name = "DollarSign"
	dollar_label.text = "$"
	dollar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dollar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dollar_label.position = Vector2(sell_pos.x - 30, sell_pos.y - 30)
	dollar_label.size = Vector2(60, 60)
	dollar_label.add_theme_font_size_override("font_size", 48)
	dollar_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	dollar_label.add_theme_color_override("font_color", Color(0.1, 0.4, 0.1))
	dollar_label.z_index = 5
	add_child(dollar_label)
	
	sell_slot_sprite = null
	
	sell_slot = Area2D.new()
	sell_slot.position = sell_pos
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 40
	collision.shape = shape
	sell_slot.add_child(collision)
	add_child(sell_slot)
	
	sell_label = Label.new()
	sell_label.text = "SELL"
	sell_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sell_label.position = Vector2(sell_pos.x - 50, sell_pos.y + 40)
	sell_label.size = Vector2(100, 30)
	sell_label.add_theme_font_size_override("font_size", 14)
	sell_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	sell_label.add_theme_color_override("font_color", Color(0.1, 0.5, 0.1))
	
	var shader = load("res://shaders/text_effect.gdshader")
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("wave_amount", 0.3)
	mat.set_shader_parameter("pulse_amount", 0.02)
	mat.set_shader_parameter("label_size", sell_label.size)
	mat.set_shader_parameter("tint_color", Color(0.1, 0.5, 0.1))
	sell_label.material = mat
	
	add_child(sell_label)
	
	coin_label = Label.new()
	coin_label.text = "0"
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_label.position = Vector2(sell_pos.x - 50, sell_pos.y + 65)
	coin_label.size = Vector2(100, 30)
	coin_label.add_theme_font_size_override("font_size", 18)
	coin_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	coin_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	
	var coin_mat = ShaderMaterial.new()
	coin_mat.shader = shader
	coin_mat.set_shader_parameter("wave_amount", 0.3)
	coin_mat.set_shader_parameter("pulse_amount", 0.02)
	coin_mat.set_shader_parameter("label_size", coin_label.size)
	coin_mat.set_shader_parameter("tint_color", Color(1.0, 0.85, 0.2))
	coin_label.material = coin_mat
	
	add_child(coin_label)

func _get_bought_cards_position() -> Vector2:
	var discard_pos = _get_discard_pile_position()
	return Vector2(discard_pos.x, discard_pos.y - 160)


func _get_joker_type(card: Node) -> String:
	# Check the card's texture or metadata to determine joker type
	if card.card_name == "card_joker_trader.png":
		return "trader"
	elif card.card_name == "card_joker_armorer.png":
		return "armorer"
	return "trader"  # Default


func _create_joker_slot() -> void:
	var joker_pos = _get_joker_slot_position()
	
	joker_slot_sprite = Sprite2D.new()
	joker_slot_sprite.texture = load("res://assets/cards/card_back.png")
	joker_slot_sprite.position = joker_pos
	joker_slot_sprite.scale = Vector2(1.5, 1.5)
	joker_slot_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
	joker_slot_sprite.z_index = 5
	add_child(joker_slot_sprite)
	
	joker_slot = Area2D.new()
	joker_slot.position = joker_pos
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(70, 95) * 1.5
	collision.shape = shape
	joker_slot.add_child(collision)
	joker_slot.input_event.connect(_on_joker_slot_clicked)
	add_child(joker_slot)
	
	joker_label = Label.new()
	joker_label.text = "JOKER"
	joker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joker_label.position = Vector2(joker_pos.x - 50, joker_pos.y + 60)  # Changed from +80 to +60
	joker_label.size = Vector2(100, 30)
	joker_label.add_theme_font_size_override("font_size", 14)
	joker_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	joker_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	
	var shader = load("res://shaders/text_effect.gdshader")
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("wave_amount", 0.3)
	mat.set_shader_parameter("pulse_amount", 0.02)
	mat.set_shader_parameter("label_size", joker_label.size)
	mat.set_shader_parameter("tint_color", Color(1.0, 0.6, 0.2))
	joker_label.material = mat
	
	add_child(joker_label)

func _create_bought_cards_deck() -> void:
	var bought_pos = _get_bought_cards_position()
	
	bought_cards_deck_shadow = Sprite2D.new()
	bought_cards_deck_shadow.texture = load("res://Items/Backpack.png")
	bought_cards_deck_shadow.modulate = Color(0, 0, 0, 0.4)
	bought_cards_deck_shadow.position = bought_pos + Vector2(3, 3)
	bought_cards_deck_shadow.scale = Vector2(1.0, 1.0)
	bought_cards_deck_shadow.z_index = 4
	bought_cards_deck_shadow.visible = false
	add_child(bought_cards_deck_shadow)
	
	bought_cards_deck_sprite = Sprite2D.new()
	bought_cards_deck_sprite.texture = load("res://Items/Backpack.png")
	bought_cards_deck_sprite.position = bought_pos
	bought_cards_deck_sprite.scale = Vector2(1.0, 1.0)
	bought_cards_deck_sprite.z_index = 5
	bought_cards_deck_sprite.modulate = Color(1.0, 1.0, 1.0)
	bought_cards_deck_sprite.visible = false
	add_child(bought_cards_deck_sprite)
	
	bought_cards_area = Area2D.new()
	bought_cards_area.position = bought_pos
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(50, 50)
	collision.shape = shape
	bought_cards_area.add_child(collision)
	bought_cards_area.input_event.connect(_on_bought_cards_clicked)
	bought_cards_area.mouse_entered.connect(_on_bought_cards_mouse_entered)
	bought_cards_area.mouse_exited.connect(_on_bought_cards_mouse_exited)
	add_child(bought_cards_area)
# Label ABOVE the backpack - centered
	bought_cards_label = Label.new()
	bought_cards_label.text = "Backpack"
	bought_cards_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bought_cards_label.position = Vector2(bought_pos.x - 60, bought_pos.y - 70)
	bought_cards_label.size = Vector2(120, 30)
	bought_cards_label.add_theme_font_size_override("font_size", 10)
	bought_cards_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	bought_cards_label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.6))
	bought_cards_label.visible = false
	add_child(bought_cards_label)



func _on_bought_cards_mouse_entered() -> void:
	if bought_cards_pile.size() > 0:
		bought_cards_highlight = true
		_update_bought_cards_highlight()

func _on_bought_cards_mouse_exited() -> void:
	bought_cards_highlight = false
	_update_bought_cards_highlight()

func _update_bought_cards_highlight() -> void:
	if not bought_cards_deck_sprite:
		return
	
	var highlight_color = Color(1.3, 1.2, 1.0) if bought_cards_highlight else Color(1.0, 1.0, 1.0)
	var highlight_scale = Vector2(1.1, 1.1) if bought_cards_highlight else Vector2(1.0, 1.0)
	
	bought_cards_deck_sprite.modulate = highlight_color
	bought_cards_deck_sprite.scale = highlight_scale
	if bought_cards_deck_shadow:
		bought_cards_deck_shadow.scale = highlight_scale

func _on_bought_cards_clicked(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if bought_cards_pile.size() > 0 and not using_bought_cards and not shop_active:
				_use_bought_cards()

func _use_bought_cards() -> void:
	using_bought_cards = true
	
	saved_room_cards.clear()
	for card in room_cards:
		var card_data = {"suit": card.suit, "value": card.value}
		
		# Preserve armored state
		if card.is_armored:
			card_data["is_armored"] = true
		
		# Preserve powered state
		if card.is_powered:
			card_data["is_powered"] = true
		
		# Preserve poison state - save original value for card face
		if card.has_meta("poisoned") and card.get_meta("poisoned"):
			card_data["poisoned"] = true
			if card.has_meta("original_value"):
				card_data["value"] = card.get_meta("original_value")
				card_data["original_value"] = card.get_meta("original_value")
				card_data["poisoned_value"] = card.value
		
		saved_room_cards.append(card_data)
		if card.card_picked_up.is_connected(_on_card_picked_up):
			card.card_picked_up.disconnect(_on_card_picked_up)
		if card.card_released.is_connected(_on_card_released):
			card.card_released.disconnect(_on_card_released)
		card.queue_free()
	room_cards.clear()
	
	# Hide room items while viewing bought cards
	_hide_room_items()
	
	_add_dialogue("You open your backpack...")
	_add_dialogue("")
	
	var room_positions = _get_room_positions()
	var cards_to_deal = min(bought_cards_pile.size(), room_positions.size())
	
	for i in range(cards_to_deal):
		var card_data = bought_cards_pile[i]
		var card_instance = CardScene.instantiate()
		add_child(card_instance)
		card_instance.setup(card_data.suit, card_data.value)
		card_instance.position = _get_bought_cards_position()
		card_instance.is_in_room = true
		card_instance.card_picked_up.connect(_on_card_picked_up)
		card_instance.card_released.connect(_on_card_released)
		card_instance.animate_to_position(room_positions[i], 0.3, i * 0.1)
		card_instance.set_meta("from_bought", true)
		room_cards.append(card_instance)
	
	bought_cards_pile.clear()
	
	_update_bought_cards_visual()
	_update_card_slots()
	_update_ui()



func _show_bought_cards_popup() -> void:
	if bought_cards_popup:
		bought_cards_popup.queue_free()
	
	bought_cards_popup_visible = true
	
	var overlay = ColorRect.new()
	overlay.name = "BoughtOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.7)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(_on_bought_overlay_clicked)
	
	bought_cards_popup = Panel.new()
	var popup_width = min(800, screen_size.x - 100)
	var popup_height = min(500, screen_size.y - 100)
	bought_cards_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	bought_cards_popup.size = Vector2(popup_width, popup_height)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.15, 0.1, 0.95)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.4, 0.6, 0.4, 0.9)
	bought_cards_popup.add_theme_stylebox_override("panel", style)
	
	var title = Label.new()
	title.text = "Backpack (" + str(bought_cards_pile.size()) + " cards)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 15)
	title.size = Vector2(popup_width, 30)
	title.add_theme_font_size_override("font_size", 24)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(0.8, 1.0, 0.8))
	bought_cards_popup.add_child(title)
	
	var subtitle = Label.new()
	subtitle.text = "Drag a card out to use it"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(0, 45)
	subtitle.size = Vector2(popup_width, 20)
	subtitle.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		subtitle.add_theme_font_override("font", balatro_font)
	subtitle.add_theme_color_override("font_color", Color(0.9, 0.8, 0.6))
	bought_cards_popup.add_child(subtitle)
	
	var close_btn = Button.new()
	close_btn.text = "X"
	close_btn.position = Vector2(popup_width - 45, 10)
	close_btn.size = Vector2(35, 35)
	close_btn.pressed.connect(_close_bought_cards_popup)
	bought_cards_popup.add_child(close_btn)
	
	var scroll = ScrollContainer.new()
	scroll.name = "BoughtScroll"
	scroll.position = Vector2(20, 70)
	scroll.size = Vector2(popup_width - 40, popup_height - 90)
	bought_cards_popup.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.name = "BoughtGrid"
	grid.columns = max(1, int((popup_width - 60) / 95))
	grid.add_theme_constant_override("h_separation", 15)
	grid.add_theme_constant_override("v_separation", 15)
	scroll.add_child(grid)
	
	for i in range(bought_cards_pile.size()):
		var card_data = bought_cards_pile[i]
		
		var card_container = Panel.new()
		card_container.name = "BoughtCardContainer" + str(i)
		card_container.custom_minimum_size = Vector2(85, 120)
		
		var card_style = StyleBoxFlat.new()
		card_style.bg_color = Color(0.2, 0.25, 0.2, 0.8)
		card_style.corner_radius_top_left = 8
		card_style.corner_radius_top_right = 8
		card_style.corner_radius_bottom_left = 8
		card_style.corner_radius_bottom_right = 8
		card_container.add_theme_stylebox_override("panel", card_style)
		
		var card_display = TextureRect.new()
		card_display.name = "CardTexture"
		var card_name = _get_card_name_from_data(card_data)
		card_display.texture = load(CARD_PATH + card_name)
		card_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_display.custom_minimum_size = Vector2(85, 120)
		card_display.size = Vector2(85, 120)
		card_container.add_child(card_display)
		
		var drag_area = Button.new()
		drag_area.name = "DragButton"
		drag_area.flat = true
		drag_area.position = Vector2(0, 0)
		drag_area.size = Vector2(85, 120)
		drag_area.mouse_filter = Control.MOUSE_FILTER_STOP
		drag_area.pressed.connect(_on_bought_card_drag_start.bind(i))
		card_container.add_child(drag_area)
		
		grid.add_child(card_container)
	
	$UI.add_child(overlay)
	$UI.add_child(bought_cards_popup)

func _get_card_name_from_data(card_data: Dictionary) -> String:
	var suit = card_data.suit
	var value = card_data.value
	
	if suit == "joker":
		if value == 1:
			return "card_joker_armorer.png"
		return "card_joker_trader.png"
	
	if suit == "door":
		return "card_back.png"
	
	if suit == "powered":
		return "blankcardspade.png"
	
	var value_str: String
	match value:
		14:
			value_str = "A"
		11:
			value_str = "J"
		12:
			value_str = "Q"
		13:
			value_str = "K"
		_:
			value_str = str(value).pad_zeros(2)
	
	return "card_" + suit + "_" + value_str + ".png"

func _on_bought_overlay_clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_close_bought_cards_popup()

func _close_bought_cards_popup() -> void:
	if bought_cards_popup:
		var overlay = $UI.get_node_or_null("BoughtOverlay")
		if overlay:
			overlay.queue_free()
		bought_cards_popup.queue_free()
		bought_cards_popup = null
	bought_cards_popup_visible = false

func _on_bought_card_drag_start(card_index: int) -> void:
	if card_index >= bought_cards_pile.size():
		return
	
	var card_data = bought_cards_pile[card_index]
	
	bought_cards_pile.remove_at(card_index)
	
	_close_bought_cards_popup()
	
	var card_instance = CardScene.instantiate()
	add_child(card_instance)
	card_instance.setup(card_data.suit, card_data.value)
	card_instance.position = get_global_mouse_position()
	card_instance.is_in_room = true
	card_instance.card_picked_up.connect(_on_card_picked_up)
	card_instance.card_released.connect(_on_card_released)
	room_cards.append(card_instance)
	
	card_instance.is_dragging = true
	card_instance.drag_offset = Vector2.ZERO
	card_instance.original_position = card_instance.position
	card_instance.z_index = 100
	card_instance.target_scale = 1.0 + card_instance.pickup_scale_bonus
	card_instance.card_picked_up.emit(card_instance)
	dragged_card = card_instance
	
	_update_bought_cards_visual()
	_update_ui()

func _update_bought_cards_visual() -> void:
	var has_cards = bought_cards_pile.size() > 0
	if bought_cards_deck_sprite:
		bought_cards_deck_sprite.visible = has_cards
	if bought_cards_deck_shadow:
		bought_cards_deck_shadow.visible = has_cards
	if bought_cards_label:
		bought_cards_label.visible = has_cards
		bought_cards_label.text = "Backpack (" + str(bought_cards_pile.size()) + "/5)"

func _create_coin_system() -> void:
	coin_container = Node2D.new()
	coin_container.z_index = -10  # VERY LOW - under everything
	add_child(coin_container)
	
	_create_coin_boundaries()

func _create_coin_boundaries() -> void:
	if coin_boundary:
		coin_boundary.queue_free()
	
	coin_boundary = StaticBody2D.new()
	add_child(coin_boundary)
	
	var wall_thickness = 20
	
	var bottom = CollisionShape2D.new()
	var bottom_shape = RectangleShape2D.new()
	bottom_shape.size = Vector2(screen_size.x + 100, wall_thickness)
	bottom.shape = bottom_shape
	bottom.position = Vector2(center.x, screen_size.y + wall_thickness / 2)
	coin_boundary.add_child(bottom)
	
	var top = CollisionShape2D.new()
	var top_shape = RectangleShape2D.new()
	top_shape.size = Vector2(screen_size.x + 100, wall_thickness)
	top.shape = top_shape
	top.position = Vector2(center.x, -wall_thickness / 2)
	coin_boundary.add_child(top)
	
	var left = CollisionShape2D.new()
	var left_shape = RectangleShape2D.new()
	left_shape.size = Vector2(wall_thickness, screen_size.y + 100)
	left.shape = left_shape
	left.position = Vector2(-wall_thickness / 2, center.y)
	coin_boundary.add_child(left)
	
	var right = CollisionShape2D.new()
	var right_shape = RectangleShape2D.new()
	right_shape.size = Vector2(wall_thickness, screen_size.y + 100)
	right.shape = right_shape
	right.position = Vector2(screen_size.x + wall_thickness / 2, center.y)
	coin_boundary.add_child(right)

func _spawn_coins_from_sale(pos: Vector2, amount: int) -> void:
	for i in range(amount):
		var delay = i * 0.05
		var timer = get_tree().create_timer(delay)
		timer.timeout.connect(func():
			var angle = randf_range(-PI / 2 - 0.5, -PI / 2 + 0.5)
			var force = randf_range(200, 400)
			var impulse = Vector2(cos(angle) * force, sin(angle) * force)
			_create_coin(pos, impulse)
		)
	coins += amount
	stats_coins_collected += amount
	_update_coin_label()

func _update_coin_label() -> void:
	if coin_label:
		coin_label.text = str(coins)

func _get_joker_slot_position() -> Vector2:
	return Vector2(center.x, 80)

func _get_special_weapon_position() -> Vector2:
	return Vector2(screen_size.x - 200, 100)

func _get_sell_slot_position() -> Vector2:
	return _get_bottom_slot_positions().sell













func _create_coin(pos: Vector2, impulse: Vector2 = Vector2.ZERO) -> RigidBody2D:
	# Prevent too many coins from accumulating
	if coin_nodes.size() >= MAX_COINS_IN_WORLD:
		# Auto-collect oldest coin immediately
		var oldest_coin = coin_nodes.pop_front()
		if is_instance_valid(oldest_coin):
			oldest_coin.queue_free()
	
	SoundManager.play("coin", -5.0)
	
	var coin = RigidBody2D.new()
	coin.position = pos
	coin.gravity_scale = 0.0
	coin.linear_damp = 8.0
	coin.angular_damp = 8.0
	coin.physics_material_override = PhysicsMaterial.new()
	coin.physics_material_override.friction = 0.9
	coin.physics_material_override.bounce = 0.2
	coin.set_meta("spawn_time", Time.get_ticks_msec() / 1000.0)
	coin.z_index = -10
	
	var sprite = Sprite2D.new()
	sprite.texture = load("res://coins/coin.png")
	sprite.scale = Vector2(1.5, 1.5)
	coin.add_child(sprite)
	
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 20
	collision.shape = shape
	coin.add_child(collision)
	
	coin_container.add_child(coin)
	coin_nodes.append(coin)
	
	if impulse != Vector2.ZERO:
		coin.apply_central_impulse(impulse)
	
	# Schedule auto-collect with safety check
	var timer = get_tree().create_timer(COIN_AUTO_COLLECT_DELAY)
	timer.timeout.connect(func():
		if is_instance_valid(coin) and coin in coin_nodes:
			_auto_collect_coin(coin)
	)
	
	return coin


# ============================================
# UPDATE _auto_collect_coin - Add blop sound when coin vanishes to sell slot
# ============================================
func _auto_collect_coin(coin: RigidBody2D) -> void:
	if not is_instance_valid(coin):
		return
	if coin not in coin_nodes:
		return
	
	var sell_pos = _get_sell_slot_position()
	
	# Remove from array FIRST to prevent double-processing
	coin_nodes.erase(coin)
	
	var tween = create_tween()
	if not tween:
		coin.queue_free()
		return
	
	tween.tween_property(coin, "position", sell_pos, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(coin, "scale", Vector2(0.1, 0.1), 0.15)
	tween.tween_callback(func():
		if is_instance_valid(coin):
			SoundManager.play("blop", -3.0)
			coin.queue_free()
	)


# Add this cleanup function - call it periodically or when leaving rooms:
func _cleanup_orphaned_coins() -> void:
	var valid_coins: Array[RigidBody2D] = []
	for coin in coin_nodes:
		if is_instance_valid(coin):
			valid_coins.append(coin)
		# Invalid coins are just not added
	coin_nodes = valid_coins


func _create_camera() -> void:
	camera = Camera2D.new()
	camera.enabled = true
	camera.position = get_viewport_rect().size / 2
	add_child(camera)

func _update_camera_parallax(delta: float) -> void:
	if not camera:
		return
	
	var mouse_pos = get_viewport().get_mouse_position()
	
	var normalized_x = (mouse_pos.x - center.x) / center.x
	var normalized_y = (mouse_pos.y - center.y) / center.y
	
	normalized_x = clamp(normalized_x, -1.0, 1.0)
	normalized_y = clamp(normalized_y, -1.0, 1.0)
	
	camera_target_offset = Vector2(normalized_x, normalized_y) * camera_max_offset
	camera_offset = camera_offset.lerp(camera_target_offset, delta * camera_smoothing)
	camera.offset = camera_offset

var frame_counter: int = 0

func _process(delta: float) -> void:
	frame_counter += 1
	
	# Handle typing without creating timers - every frame
	if is_typing and typing_timer > 0:
		typing_timer -= delta
		if typing_timer <= 0:
			_type_next_character()
	
	# Critical drag updates - every frame
	if dragged_card:
		_update_drop_zone_highlights(dragged_card)
	
	if item_dragging:
		_update_item_drag()
	
	if shop_item_dragging:
		_update_shop_item_drag()
	
	if room_item_dragging:
		_update_room_item_drag()
	
	if armory_active:
		_process_armory_drag()
	
	# Camera always needs smooth updates
	_update_camera_parallax(delta)
	
	# Less critical updates - every other frame
	if frame_counter % 2 == 0:
		_update_coin_physics(delta)
		_check_card_hover_sound()
		
		if shop_active:
			_update_shop_item_hover_effects(delta * 2)
		
		_update_room_item_hover_effects(delta * 2)
	
	# Even less critical - every 3rd frame
	if frame_counter % 3 == 0:
		_update_background_colors(delta)
		_check_dialogue_hover()
	
	# Tooltip checks - only when not dragging anything
	if not dragged_card and not shop_active and not item_dragging and not room_item_dragging and not armory_active:
		var joker_hovered = false
		var door_hovered = false
		var armored_hovered = false
		var powered_hovered = false
		
		for card in room_cards:
			if is_instance_valid(card) and card.is_hovered:
				if card.is_joker():
					_show_joker_tooltip(card)
					joker_hovered = true
					break
				elif card.suit == "door":
					_show_door_tooltip(card)
					door_hovered = true
					break
				elif card.is_powered:
					_show_powered_tooltip(card)
					powered_hovered = true
					break
				elif card.is_armored:
					_show_armored_tooltip(card)
					armored_hovered = true
					break
		
		if not joker_hovered:
			_hide_joker_tooltip()
		if not door_hovered:
			_hide_door_tooltip()
		if not armored_hovered:
			_hide_armored_tooltip()
		if not powered_hovered:
			_hide_powered_tooltip()
	
	# Reset counter to avoid overflow
	if frame_counter > 600:
		frame_counter = 0

	


func _update_coin_physics(delta: float) -> void:
	if coin_nodes.size() == 0:
		return
	
	var mouse_pos = get_global_mouse_position()
	
	# Handle manual coin dragging
	if dragged_coin and is_instance_valid(dragged_coin):
		var target_pos = mouse_pos + coin_drag_offset
		var direction = (target_pos - dragged_coin.position)
		dragged_coin.linear_velocity = direction * 20.0
		return
	
	var coins_to_remove: Array = []
	var push_radius_sq = 3600.0  # 60 * 60, avoid sqrt
	var push_force = 300.0
	
	for coin in coin_nodes:
		if not is_instance_valid(coin):
			coins_to_remove.append(coin)
			continue
		
		var dist_sq = coin.position.distance_squared_to(mouse_pos)
		
		if dist_sq < push_radius_sq and dist_sq > 0:
			var dist = sqrt(dist_sq)
			var direction = (coin.position - mouse_pos).normalized()
			var strength = (1.0 - dist / 60.0) * push_force
			coin.apply_central_force(direction * strength)
	
	for coin in coins_to_remove:
		coin_nodes.erase(coin)

func _check_dialogue_hover() -> void:
	if not dialogue_scroll:
		return
	
	var mouse_pos = get_viewport().get_mouse_position()
	var scroll_rect = Rect2(dialogue_scroll.global_position, dialogue_scroll.size)
	var is_hovering = scroll_rect.has_point(mouse_pos)
	
	if is_hovering and not dialogue_scrollbar_visible:
		_show_dialogue_scrollbar()
	elif not is_hovering and dialogue_scrollbar_visible:
		_hide_dialogue_scrollbar()

func _show_dialogue_scrollbar() -> void:
	dialogue_scrollbar_visible = true
	if dialogue_scroll:
		var v_scrollbar = dialogue_scroll.get_v_scroll_bar()
		if dialogue_scrollbar_tween:
			dialogue_scrollbar_tween.kill()
		dialogue_scrollbar_tween = create_tween()
		dialogue_scrollbar_tween.tween_property(v_scrollbar, "modulate:a", 1.0, 0.2)

func _hide_dialogue_scrollbar() -> void:
	dialogue_scrollbar_visible = false
	if dialogue_scroll:
		var v_scrollbar = dialogue_scroll.get_v_scroll_bar()
		if dialogue_scrollbar_tween:
			dialogue_scrollbar_tween.kill()
		dialogue_scrollbar_tween = create_tween()
		dialogue_scrollbar_tween.tween_property(v_scrollbar, "modulate:a", 0.0, 0.2)

func _input(event: InputEvent) -> void:
	# Debug keys
	if event is InputEventKey and event.pressed and event.keycode == KEY_J:
		if GameData.current_mode == GameData.GameMode.HARD and GameData.debug_mode:
			_debug_spawn_joker()
	
	if event is InputEventKey and event.pressed and event.keycode == KEY_K:
		if GameData.current_mode == GameData.GameMode.HARD and GameData.debug_mode:
			_debug_spawn_door()
	
	if event is InputEventKey and event.pressed and event.keycode == KEY_A:
		if GameData.current_mode == GameData.GameMode.HARD and GameData.debug_mode:
			_debug_spawn_armored()
	
	if event is InputEventKey and event.pressed and event.keycode == KEY_P:
		if GameData.current_mode == GameData.GameMode.HARD and GameData.debug_mode:
			_debug_spawn_powered()
	
	# Debug node count - press F11 to check for leaks
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		_debug_print_node_count()
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# Check for armory slot clicks FIRST
				if armory_active and not armory_dragging_card:
					var clicked_slot = _get_armory_slot_at_mouse()
					if clicked_slot >= 0 and armory_slot_cards[clicked_slot] != null:
						_start_armory_slot_drag(clicked_slot)
						return
				
				# Coin drag (optional - can remove if you don't want manual coin dragging)
				if not shop_active:
					var mouse_pos = get_global_mouse_position()
					for coin in coin_nodes:
						if is_instance_valid(coin):
							var dist = coin.position.distance_to(mouse_pos)
							if dist < 25:
								dragged_coin = coin
								coin_drag_offset = coin.position - mouse_pos
								break
			else:
				# ========== MOUSE RELEASED ==========
				
				if armory_slot_dragging:
					_end_armory_slot_drag()
				
				if armory_dragging_card:
					_end_armory_card_drag()
				
				if dragged_coin and is_instance_valid(dragged_coin):
					var mouse_velocity = Input.get_last_mouse_velocity()
					dragged_coin.linear_velocity = mouse_velocity * 0.5
					dragged_coin = null
				
				if item_dragging:
					_end_item_drag()
				
				if shop_item_dragging:
					_end_shop_item_drag()
				
				if room_item_dragging:
					_handle_room_item_release()


func _debug_print_node_count() -> void:
	var total_nodes = _count_nodes_recursive(get_tree().root)
	var coin_count = coin_nodes.size()
	var room_card_count = room_cards.size()
	var shop_item_count = shop_item_nodes.size()
	var discard_count = discard_pile_cards.size()
	
	print("=== NODE COUNT DEBUG ===")
	print("Total nodes in scene tree: ", total_nodes)
	print("Coins tracked: ", coin_count)
	print("Coins in container: ", coin_container.get_child_count() if coin_container else 0)
	print("Room cards: ", room_card_count)
	print("Shop item nodes: ", shop_item_count)
	print("Discard pile cards: ", discard_count)
	print("Children of main: ", get_child_count())
	print("Dialogue text length: ", dialogue_full_text.length())
	print("Dialogue queue length: ", dialogue_queue.length())
	print("========================")


func _count_nodes_recursive(node: Node) -> int:
	var count = 1
	for child in node.get_children():
		count += _count_nodes_recursive(child)
	return count

func _count_timers_recursive(node: Node, count: int) -> int:
	if node is Timer:
		count += 1
	for child in node.get_children():
		count = _count_timers_recursive(child, count)
	return count

func _get_armory_slot_at_mouse() -> int:
	var mouse_pos = get_global_mouse_position()
	for i in range(armory_slots.size()):
		var slot = armory_slots[i]
		var dist = mouse_pos.distance_to(slot.position)
		if dist < 45:  # Close enough to slot center
			return i
	return -1


func _debug_spawn_armorer_joker() -> void:
	var joker_instance = CardScene.instantiate()
	add_child(joker_instance)
	joker_instance.setup("joker", 1)  # 1 = Armorer
	joker_instance.position = get_global_mouse_position()
	joker_instance.original_position = joker_instance.position
	joker_instance.is_in_room = true
	joker_instance.card_picked_up.connect(_on_card_picked_up)
	joker_instance.card_released.connect(_on_card_released)
	room_cards.append(joker_instance)
	
	_add_dialogue("[DEBUG] Spawned Armorer Joker!")
	_add_dialogue("")

func _show_armored_tooltip(card: Node) -> void:
	if armored_tooltip and is_instance_valid(armored_tooltip):
		return
	
	var popup_width = 160
	var popup_height = 55
	
	armored_tooltip = Panel.new()
	armored_tooltip.z_index = 100
	armored_tooltip.size = Vector2(popup_width, popup_height)
	armored_tooltip.position = Vector2(card.global_position.x - popup_width / 2.0, card.global_position.y + 50)
	armored_tooltip.modulate.a = 0.0
	
	# Use cached style instead of creating new StyleBoxFlat
	armored_tooltip.add_theme_stylebox_override("panel", cached_armored_tooltip_style)
	
	var popup_label = Label.new()
	popup_label.text = "ARMORED\nRequires 6+ weapon"
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.anchor_left = 0
	popup_label.anchor_top = 0
	popup_label.anchor_right = 1
	popup_label.anchor_bottom = 1
	popup_label.offset_left = 8
	popup_label.offset_top = 5
	popup_label.offset_right = -8
	popup_label.offset_bottom = -5
	popup_label.add_theme_font_size_override("font_size", 9)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	popup_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
	armored_tooltip.add_child(popup_label)
	
	add_child(armored_tooltip)
	
	var target_y = card.global_position.y + 70
	var tween = create_tween()
	tween.tween_property(armored_tooltip, "modulate:a", 1.0, 0.15)
	tween.parallel().tween_property(armored_tooltip, "position:y", target_y, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _hide_armored_tooltip() -> void:
	if armored_tooltip and is_instance_valid(armored_tooltip):
		armored_tooltip.queue_free()
		armored_tooltip = null


func _show_powered_tooltip(card: Node) -> void:
	if powered_tooltip and is_instance_valid(powered_tooltip):
		return
	
	var popup_width = 160
	var popup_height = 55
	
	powered_tooltip = Panel.new()
	powered_tooltip.z_index = 100
	powered_tooltip.size = Vector2(popup_width, popup_height)
	powered_tooltip.position = Vector2(card.global_position.x - popup_width / 2.0, card.global_position.y + 50)
	powered_tooltip.modulate.a = 0.0
	
	# Use cached style instead of creating new StyleBoxFlat
	powered_tooltip.add_theme_stylebox_override("panel", cached_powered_tooltip_style)
	
	var popup_label = Label.new()
	popup_label.text = "POWERED MONSTER\nStrength: " + str(card.value)
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.anchor_left = 0
	popup_label.anchor_top = 0
	popup_label.anchor_right = 1
	popup_label.anchor_bottom = 1
	popup_label.offset_left = 8
	popup_label.offset_top = 5
	popup_label.offset_right = -8
	popup_label.offset_bottom = -5
	popup_label.add_theme_font_size_override("font_size", 9)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	popup_label.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0))
	powered_tooltip.add_child(popup_label)
	
	add_child(powered_tooltip)
	
	var target_y = card.global_position.y + 70
	var tween = create_tween()
	tween.tween_property(powered_tooltip, "modulate:a", 1.0, 0.15)
	tween.parallel().tween_property(powered_tooltip, "position:y", target_y, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _hide_powered_tooltip() -> void:
	if powered_tooltip and is_instance_valid(powered_tooltip):
		powered_tooltip.queue_free()
		powered_tooltip = null



func _debug_spawn_door() -> void:
	var door_instance = CardScene.instantiate()
	add_child(door_instance)
	door_instance.setup("door", 0)
	door_instance.position = get_global_mouse_position()
	door_instance.original_position = door_instance.position
	door_instance.is_in_room = true
	door_instance.card_picked_up.connect(_on_card_picked_up)
	door_instance.card_released.connect(_on_card_released)
	room_cards.append(door_instance)
	
	_add_dialogue("[DEBUG] Spawned Door Card!")
	_add_dialogue("")

func _debug_spawn_joker() -> void:
	var joker_instance = CardScene.instantiate()
	add_child(joker_instance)
	
	# FIXED: Randomly choose joker type (50/50)
	var joker_type = 0
	if randf() < 0.5:
		joker_type = 1
	
	joker_instance.setup("joker", joker_type)
	joker_instance.position = get_global_mouse_position()
	joker_instance.original_position = joker_instance.position
	joker_instance.is_in_room = true
	joker_instance.card_picked_up.connect(_on_card_picked_up)
	joker_instance.card_released.connect(_on_card_released)
	room_cards.append(joker_instance)
	
	if joker_type == 0:
		_add_dialogue("[DEBUG] Spawned Trader Joker!")
	else:
		_add_dialogue("[DEBUG] Spawned Armorer Joker!")
	_add_dialogue("")


func _add_dialogue_orange(text: String) -> void:
	_add_dialogue("[color=#FF9933]" + text + "[/color]")

func _setup_text_effects() -> void:
	text_shader = load("res://shaders/text_effect.gdshader")
	balatro_font = load("res://fonts/Px437_IBM_BIOS.ttf")
	
	if health_label:
		var mat = ShaderMaterial.new()
		mat.shader = text_shader
		mat.set_shader_parameter("wave_amount", 0.5)
		mat.set_shader_parameter("pulse_amount", 0.03)
		mat.set_shader_parameter("label_size", health_label.size)
		health_label.material = mat
		health_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		if balatro_font:
			health_label.add_theme_font_override("font", balatro_font)
	
	if deck_count_label:
		var mat = ShaderMaterial.new()
		mat.shader = text_shader
		mat.set_shader_parameter("wave_amount", 0.5)
		mat.set_shader_parameter("label_size", health_label.size)
		mat.set_shader_parameter("pulse_amount", 0.03)
		deck_count_label.material = mat
		deck_count_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		if balatro_font:
			deck_count_label.add_theme_font_override("font", balatro_font)
	
	if weapon_label:
		var mat = ShaderMaterial.new()
		mat.shader = text_shader
		mat.set_shader_parameter("wave_amount", 0.5)
		mat.set_shader_parameter("label_size", health_label.size)
		mat.set_shader_parameter("pulse_amount", 0.03)
		weapon_label.material = mat
		weapon_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		if balatro_font:
			weapon_label.add_theme_font_override("font", balatro_font)
	
	if hand_label:
		var mat = ShaderMaterial.new()
		mat.shader = text_shader
		mat.set_shader_parameter("wave_amount", 0.5)
		mat.set_shader_parameter("label_size", health_label.size)
		mat.set_shader_parameter("pulse_amount", 0.03)
		hand_label.material = mat
		hand_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		if balatro_font:
			hand_label.add_theme_font_override("font", balatro_font)
	
	if discard_label:
		var mat = ShaderMaterial.new()
		mat.shader = text_shader
		mat.set_shader_parameter("wave_amount", 0.5)
		mat.set_shader_parameter("label_size", health_label.size)
		mat.set_shader_parameter("pulse_amount", 0.03)
		discard_label.material = mat
		discard_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		if balatro_font:
			discard_label.add_theme_font_override("font", balatro_font)

func _setup_dialogue_scroll() -> void:
	if dialogue_scroll:
		var v_scrollbar = dialogue_scroll.get_v_scroll_bar()
		v_scrollbar.modulate.a = 0.0

func _create_ui_buttons() -> void:
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.15, 0.12, 0.1, 0.9)
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_left = 8
	button_style.corner_radius_bottom_right = 8
	button_style.border_width_left = 2
	button_style.border_width_right = 2
	button_style.border_width_top = 2
	button_style.border_width_bottom = 2
	button_style.border_color = Color(0.4, 0.3, 0.2, 0.8)
	
	var button_hover = button_style.duplicate()
	button_hover.bg_color = Color(0.2, 0.17, 0.14, 0.95)
	
	var button_pressed = button_style.duplicate()
	button_pressed.bg_color = Color(0.1, 0.08, 0.06, 0.95)
	
	# Settings button - top left
	settings_button = Button.new()
	settings_button.text = ""
	settings_button.position = Vector2(20, 20)
	settings_button.size = Vector2(50, 50)
	settings_button.add_theme_stylebox_override("normal", button_style.duplicate())
	settings_button.add_theme_stylebox_override("hover", button_hover.duplicate())
	settings_button.add_theme_stylebox_override("pressed", button_pressed.duplicate())
	settings_button.pressed.connect(_on_settings_pressed)
	
	var settings_icon = TextureRect.new()
	settings_icon.texture = load("res://Icons/tool_wrench.png")
	settings_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	settings_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	settings_icon.custom_minimum_size = Vector2(28, 28)
	settings_icon.position = Vector2(11, 11)
	settings_button.add_child(settings_icon)
	
	$UI.add_child(settings_button)
	
	# Quit/Menu button - next to settings
	menu_button = Button.new()
	menu_button.text = ""
	menu_button.position = Vector2(80, 20)
	menu_button.size = Vector2(50, 50)
	menu_button.add_theme_stylebox_override("normal", button_style.duplicate())
	menu_button.add_theme_stylebox_override("hover", button_hover.duplicate())
	menu_button.add_theme_stylebox_override("pressed", button_pressed.duplicate())
	menu_button.pressed.connect(_on_menu_pressed)
	
	var menu_icon = TextureRect.new()
	menu_icon.texture = load("res://Icons/door_disabled.png")
	menu_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	menu_icon.custom_minimum_size = Vector2(28, 28)
	menu_icon.position = Vector2(11, 11)
	menu_button.add_child(menu_icon)
	
	$UI.add_child(menu_button)

func _on_settings_pressed() -> void:
	_show_settings_popup()

# ============================================
# _on_menu_pressed() - Close shop/armory and restore room before saving
# ============================================

func _on_menu_pressed() -> void:
	print("=== MENU PRESSED ===")
	menu_button.disabled = true
	
	if not game_over and not game_over_active:
		# If armory is open, return slot cards to discard_pile_data before saving
		if armory_active:
			for i in range(5):
				if i < armory_slot_cards.size() and armory_slot_cards[i] != null:
					var card_data = armory_slot_cards[i]
					discard_pile_data.append({
						"suit": card_data.suit,
						"value": int(card_data.value)
					})
					armory_slot_cards[i] = null
			armory_active = false
			if armory_container and is_instance_valid(armory_container):
				armory_container.queue_free()
				armory_container = null
		
		# If shop is open, restore room cards before saving
		if shop_active:
			# Clean up shop cards first
			for card in shop_cards:
				if is_instance_valid(card):
					card.queue_free()
			shop_cards.clear()
			
			# Clear room_cards (which now contains shop card references)
			for card in room_cards:
				if is_instance_valid(card):
					card.queue_free()
			room_cards.clear()
			
			# Clean up shop item nodes
			for node in shop_item_nodes:
				if is_instance_valid(node):
					node.queue_free()
			shop_item_nodes.clear()
			
			# Clean up shop buttons
			var close_btn = get_node_or_null("ShopCloseBtn")
			if close_btn:
				close_btn.queue_free()
			var reroll_btn = get_node_or_null("ShopRerollBtn")
			if reroll_btn:
				reroll_btn.queue_free()
			
			# Recreate room_cards from shop_saved_room_cards
			var room_positions = _get_room_positions()
			for i in range(min(shop_saved_room_cards.size(), room_positions.size())):
				var card_data = shop_saved_room_cards[i]
				var card_instance = CardScene.instantiate()
				add_child(card_instance)
				card_instance.setup(card_data.suit, int(card_data.value))
				card_instance.position = room_positions[i]
				card_instance.original_position = room_positions[i]
				card_instance.is_in_room = true
				
				if card_data.get("is_armored", false):
					card_instance.is_armored = true
				if card_data.get("is_powered", false):
					card_instance.is_powered = true
				if card_data.get("poisoned", false):
					card_instance.set_meta("poisoned", true)
					card_instance.set_meta("original_value", int(card_data.get("original_value", card_data.value)))
				
				room_cards.append(card_instance)
			
			shop_saved_room_cards.clear()
			shop_active = false
			
			# Reset shop state so it generates fresh next time
			joker_has_shop = false
			joker_shop_inventory.clear()
		
		_save_current_run()
	
	# Kill all tweens
	get_tree().call_group("tweens", "kill")
	
	# Reset transition manager
	TransitionManager.is_transitioning = false
	TransitionManager.waiting_for_click = false
	
	# Use set_deferred to change scene on next idle frame
	get_tree().set_deferred("current_scene", null)
	call_deferred("_do_menu_scene_change")


func _do_menu_scene_change() -> void:
	print("=== DOING SCENE CHANGE ===")
	
	var menu_instance = MainMenuScene.instantiate()
	var tree = get_tree()
	var root = tree.root
	
	# Add new scene first
	root.add_child(menu_instance)
	tree.current_scene = menu_instance
	
	# Now remove self
	get_parent().remove_child(self)
	queue_free()
	
	print("Scene changed manually")


func _animate_quit_transition() -> void:
	# Disable interactions
	if new_room_button:
		new_room_button.disabled = true
	if settings_button:
		settings_button.disabled = true
	if menu_button:
		menu_button.disabled = true
	
	# Collect elements to animate out
	var elements = _collect_all_scene_elements()
	
	# Hide labels
	if health_label:
		health_label.visible = false
	if weapon_label:
		weapon_label.visible = false
	if deck_count_label:
		deck_count_label.visible = false
	if hand_label:
		hand_label.visible = false
	if discard_label:
		discard_label.visible = false
	if room_label:
		room_label.visible = false
	if dialogue_scroll:
		dialogue_scroll.visible = false
	if coin_label:
		coin_label.visible = false
	if sell_label:
		sell_label.visible = false
	if joker_label:
		joker_label.visible = false
	if bought_cards_label:
		bought_cards_label.visible = false
	if buy_label:
		buy_label.visible = false
	if special_weapon_label_node:
		special_weapon_label_node.visible = false
	if special_weapon_recharge_label:
		special_weapon_recharge_label.visible = false
	if new_room_button:
		new_room_button.visible = false
	if settings_button:
		settings_button.visible = false
	if menu_button:
		menu_button.visible = false
	
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.visible = false
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.visible = false
	
	for slot in card_slots:
		if slot.container:
			slot.container.visible = false
	
	# Animate elements to center
	var delay = 0.0
	for element in elements:
		if not is_instance_valid(element):
			continue
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(element, "position", center, 0.4 + delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(element, "scale", Vector2(0.01, 0.01), 0.4 + delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(element, "modulate:a", 0.0, 0.25 + delay).set_delay(0.15)
		delay += 0.015
	
	# Wait then do wipe
	var timer = get_tree().create_timer(0.6)
	timer.timeout.connect(_do_quit_wipe)

func _do_quit_wipe() -> void:
	TransitionManager.do_wipe_to_black(_on_quit_wipe_complete)

func _on_quit_wipe_complete() -> void:
	TransitionManager.show_title_screen()

func _create_crt_overlay() -> void:
	crt_overlay = ColorRect.new()
	crt_overlay.z_index = 1000
	crt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var shader = load("res://shaders/crt_overlay.gdshader")
	var material = ShaderMaterial.new()
	material.shader = shader
	
	material.set_shader_parameter("scanline_intensity", 0.1)
	material.set_shader_parameter("vignette_intensity", 0.45)
	material.set_shader_parameter("warp_amount", 0.8)
	material.set_shader_parameter("flicker_intensity", 0.02)
	material.set_shader_parameter("noise_intensity", 0.03)
	
	crt_overlay.material = material
	
	add_child(crt_overlay)
	_update_crt_overlay_size()

func _update_crt_overlay_size() -> void:
	if crt_overlay:
		var extra = camera_max_offset * 2 + 50
		crt_overlay.position = Vector2(-extra, -extra)
		crt_overlay.size = get_viewport_rect().size + Vector2(extra * 2, extra * 2)

func _calculate_positions() -> void:
	screen_size = get_viewport_rect().size
	center = screen_size / 2

func _get_deck_position() -> Vector2:
	return Vector2(120, center.y - 20)

func _get_room_positions() -> Array:
	if cards_per_room == 5:
		return [
			Vector2(center.x - card_spacing * 2, center.y - 20),
			Vector2(center.x - card_spacing, center.y - 20),
			Vector2(center.x, center.y - 20),
			Vector2(center.x + card_spacing, center.y - 20),
			Vector2(center.x + card_spacing * 2, center.y - 20)
		]
	else:
		return [
			Vector2(center.x - card_spacing * 1.5, center.y - 20),
			Vector2(center.x - card_spacing * 0.5, center.y - 20),
			Vector2(center.x + card_spacing * 0.5, center.y - 20),
			Vector2(center.x + card_spacing * 1.5, center.y - 20)
		]

func _create_background() -> void:
	background_rect = ColorRect.new()
	background_rect.z_index = -100
	background_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var shader = load("res://shaders/background.gdshader")
	background_material = ShaderMaterial.new()
	background_material.shader = shader
	background_rect.material = background_material
	
	var initial_theme = color_themes[0]
	for key in initial_theme:
		if key == "swirl_type":
			current_swirl_type = initial_theme[key]
			next_swirl_type = initial_theme[key]
			background_material.set_shader_parameter("swirl_type_current", current_swirl_type)
			background_material.set_shader_parameter("swirl_type_next", next_swirl_type)
			background_material.set_shader_parameter("swirl_blend", 0.0)
		else:
			bg_current_colors[key] = initial_theme[key]
			bg_target_colors[key] = initial_theme[key]
			background_material.set_shader_parameter(key, initial_theme[key])
	
	add_child(background_rect)
	move_child(background_rect, 0)
	_update_background_size()

func _change_background_theme() -> void:
	current_theme_index = (current_theme_index + 1) % color_themes.size()
	var new_theme = color_themes[current_theme_index]
	
	for key in new_theme:
		if key == "swirl_type":
			next_swirl_type = new_theme[key]
			background_material.set_shader_parameter("swirl_type_next", next_swirl_type)
			swirl_blend = 0.0
			swirl_transitioning = true
		else:
			bg_target_colors[key] = new_theme[key]
	
	var accent = new_theme.color_accent
	room_label_target_color = Color(
		min(accent.r + 0.3, 1.0),
		min(accent.g + 0.3, 1.0),
		min(accent.b + 0.3, 1.0)
	)
	
	bg_transitioning = true

func _update_background_colors(delta: float) -> void:
	if not background_material:
		return
	
	# Early exit if nothing is transitioning
	if not bg_transitioning and not swirl_transitioning:
		return
	
	if bg_transitioning:
		var all_done = true
		
		for key in bg_current_colors:
			var current: Color = bg_current_colors[key]
			var target: Color = bg_target_colors[key]
			
			if current != target:
				var new_color = current.lerp(target, delta * bg_color_transition_speed)
				
				var diff = abs(current.r - target.r) + abs(current.g - target.g) + abs(current.b - target.b)
				if diff < 0.01:
					new_color = target
				else:
					all_done = false
				
				bg_current_colors[key] = new_color
				background_material.set_shader_parameter(key, new_color)
		
		if room_label and room_label.material:
			var color_diff = abs(room_label_current_color.r - room_label_target_color.r) + abs(room_label_current_color.g - room_label_target_color.g) + abs(room_label_current_color.b - room_label_target_color.b)
			if color_diff > 0.01:
				room_label_current_color = room_label_current_color.lerp(room_label_target_color, delta * bg_color_transition_speed)
				room_label.material.set_shader_parameter("tint_color", room_label_current_color)
				all_done = false
			else:
				room_label_current_color = room_label_target_color
				room_label.material.set_shader_parameter("tint_color", room_label_current_color)
		
		if all_done:
			bg_transitioning = false
	
	if swirl_transitioning:
		swirl_blend += delta * swirl_transition_speed
		
		if swirl_blend >= 1.0:
			swirl_blend = 0.0
			current_swirl_type = next_swirl_type
			background_material.set_shader_parameter("swirl_type_current", current_swirl_type)
			background_material.set_shader_parameter("swirl_blend", 0.0)
			swirl_transitioning = false
		else:
			background_material.set_shader_parameter("swirl_blend", swirl_blend)

func _update_background_size() -> void:
	if background_rect:
		var extra = camera_max_offset * 2 + 50
		background_rect.position = Vector2(-extra, -extra)
		background_rect.size = get_viewport_rect().size + Vector2(extra * 2, extra * 2)

func _create_deck_shadow() -> void:
	if deck_shadow:
		deck_shadow.queue_free()
	
	deck_shadow = Sprite2D.new()
	deck_shadow.texture = load("res://assets/cards/card_back.png")
	deck_shadow.modulate = Color(0, 0, 0, 0.4)
	deck_shadow.scale = card_scale
	deck_shadow.z_index = -1
	add_child(deck_shadow)

func _create_discard_area() -> void:
	if discard_area:
		discard_area.queue_free()
	
	discard_area = Area2D.new()
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(100, 140)
	collision.shape = shape
	discard_area.add_child(collision)
	discard_area.position = _get_discard_pile_position()
	discard_area.input_event.connect(_on_discard_pile_clicked)
	discard_area.mouse_entered.connect(_on_discard_pile_mouse_entered)
	discard_area.mouse_exited.connect(_on_discard_pile_mouse_exited)
	add_child(discard_area)

func _on_discard_pile_mouse_entered() -> void:
	if discard_pile_data.size() > 0:
		discard_highlight = true
		if last_discard_card and is_instance_valid(last_discard_card):
			last_discard_card.modulate = Color(1.3, 1.3, 0.7)
			last_discard_card.scale = last_discard_card.base_scale * 1.05
		if discard_label:
			discard_label.modulate = Color(1.3, 1.3, 0.7)

func _on_discard_pile_mouse_exited() -> void:
	discard_highlight = false
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.modulate = Color(1, 1, 1)
		last_discard_card.scale = last_discard_card.base_scale
	if discard_label:
		discard_label.modulate = Color(1, 1, 1)

func _update_discard_highlight() -> void:
	var highlight_color = Color(1.3, 1.3, 0.7) if discard_highlight else Color(1, 1, 1)
	
	for card in discard_pile_cards:
		if is_instance_valid(card):
			card.modulate = highlight_color
			if discard_highlight:
				card.scale = card.base_scale * 1.05
			else:
				card.scale = card.base_scale
	
	if discard_label:
		discard_label.modulate = highlight_color

func _on_discard_pile_clicked(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if discard_pile_cards.size() > 0:
				_show_discard_popup()

func _show_discard_popup() -> void:
	
	if discard_popup:
		discard_popup.queue_free()
	
	if discard_pile_data.size() == 0:
		return
	
	discard_popup_visible = true
	
	var overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.7)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(_on_overlay_clicked)
	
	discard_popup = Panel.new()
	var popup_width = min(800, screen_size.x - 100)
	var popup_height = min(500, screen_size.y - 100)
	discard_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	discard_popup.size = Vector2(popup_width, popup_height)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.98)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.4, 0.35, 0.2)
	discard_popup.add_theme_stylebox_override("panel", style)
	
	var title = Label.new()
	title.text = "Discard Pile (" + str(discard_pile_data.size()) + " cards)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 10)
	title.size = Vector2(popup_width, 30)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	title.add_theme_color_override("font_color", Color(0.9, 0.8, 0.3))
	discard_popup.add_child(title)
	
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(10, 50)
	scroll.size = Vector2(popup_width - 20, popup_height - 70)
	discard_popup.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.columns = int((popup_width - 40) / 95)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	
	# Sort by suit then value
	var sorted_data = discard_pile_data.duplicate()
	var suit_order = {"hearts": 0, "diamonds": 1, "clubs": 2, "spades": 3, "joker": 4, "door": 5}
	sorted_data.sort_custom(func(a, b):
		var suit_a = suit_order.get(a.suit, 5)
		var suit_b = suit_order.get(b.suit, 5)
		if suit_a != suit_b:
			return suit_a < suit_b
		return a.value > b.value
	)
	
	for idx in range(sorted_data.size()):
		var card_data = sorted_data[idx]
		
		# Skip jokers in popup
		if card_data.suit == "joker":
			continue
		
		var card_container = Panel.new()
		card_container.custom_minimum_size = Vector2(85, 120)
		
		var card_style = StyleBoxFlat.new()
		card_style.bg_color = Color(0.2, 0.2, 0.25, 0.8)
		card_style.corner_radius_top_left = 8
		card_style.corner_radius_top_right = 8
		card_style.corner_radius_bottom_left = 8
		card_style.corner_radius_bottom_right = 8
		card_container.add_theme_stylebox_override("panel", card_style)
		
		var texture_path = CARD_PATH + _get_card_name_from_data(card_data)
		var card_display = TextureRect.new()
		card_display.texture = load(texture_path)
		card_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_display.custom_minimum_size = Vector2(85, 120)
		card_display.size = Vector2(85, 120)
		card_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_container.add_child(card_display)
		
		grid.add_child(card_container)
	
	$UI.add_child(overlay)
	$UI.add_child(discard_popup)

func _on_discard_buy_pressed(card_index: int) -> void:
	if coins < 10:
		_add_dialogue("Not enough coins! Need 20 coins.")
		return
	
	var has_empty_slot = false
	for slot_card in special_weapon_cards:
		if slot_card == null:
			has_empty_slot = true
			break
	
	if not has_empty_slot:
		_add_dialogue("Special weapon slots are full!")
		return
	
	if special_weapon_crafted:
		_add_dialogue("Sell your current special weapon first!")
		return
	
	if card_index >= discard_pile_cards.size():
		return
	
	var card = discard_pile_cards[card_index]
	if not is_instance_valid(card):
		return
	
	var card_data = {"suit": card.suit, "value": card.value}
	
	


func _animate_coins_to_position(target_pos: Vector2, amount: int) -> void:
	var coins_to_remove = min(amount, coin_nodes.size())
	
	for i in range(coins_to_remove):
		var delay = i * 0.08
		var timer = get_tree().create_timer(delay)
		timer.timeout.connect(func():
			if coin_nodes.size() > 0:
				var coin = coin_nodes.pop_back()
				if is_instance_valid(coin):
					var tween = create_tween()
					tween.tween_property(coin, "position", target_pos, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
					tween.tween_property(coin, "scale", Vector2(0.1, 0.1), 0.1)
					tween.tween_callback(func():
						SoundManager.play("blop", -3.0)
						coin.queue_free()
					)
		)
	
	var final_timer = get_tree().create_timer(coins_to_remove * 0.08 + 0.3)
	final_timer.timeout.connect(func():
		coins -= amount
		coins = max(0, coins)
		_update_coin_label()
	)

func _on_overlay_clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_close_discard_popup()

func _close_discard_popup() -> void:
	if discard_popup:
		var overlay = $UI.get_node_or_null("Overlay")
		if overlay:
			overlay.queue_free()
		discard_popup.queue_free()
		discard_popup = null
	discard_popup_visible = false

func _get_hand_slot_position() -> Vector2:
	if GameData.current_mode == GameData.GameMode.HARD:
		return _get_bottom_slot_positions().hand
	else:
		return Vector2(center.x + 220, screen_size.y - 100)

func _get_weapon_slot_position() -> Vector2:
	if GameData.current_mode == GameData.GameMode.HARD:
		return _get_bottom_slot_positions().weapon
	else:
		return Vector2(center.x, screen_size.y - 100)

func _get_health_icon_position() -> Vector2:
	if GameData.current_mode == GameData.GameMode.HARD:
		return _get_bottom_slot_positions().health
	else:
		return Vector2(center.x - 220, screen_size.y - 100)

func _get_discard_pile_position() -> Vector2:
	return Vector2(screen_size.x - 120, center.y - 20)

func _get_last_monster_position() -> Vector2:
	var weapon_pos = _get_weapon_slot_position()
	return Vector2(weapon_pos.x + 50, weapon_pos.y)

func _on_screen_resize() -> void:
	_calculate_positions()
	if camera:
		camera.position = center
	_update_background_size()
	_update_crt_overlay_size()
	_setup_visuals()
	_reposition_room_cards()
	_update_card_slots()
	_update_deck_shadow()
	if discard_area:
		discard_area.position = _get_discard_pile_position()
	if settings_button:
		settings_button.position = Vector2(20, 20)
	if menu_button:
		menu_button.position = Vector2(screen_size.x - 20 - 50, 20)
	if new_room_button:
		var deck_pos = _get_deck_position()
		new_room_button.position = Vector2(deck_pos.x - 60, deck_pos.y + 120)

func _reposition_room_cards() -> void:
	var room_positions = _get_room_positions()
	for i in range(room_cards.size()):
		if is_instance_valid(room_cards[i]):
			room_cards[i].position = room_positions[i]
			room_cards[i].original_position = room_positions[i]
	_update_deck_visual()
	_update_discard_pile_visual()
	_update_card_slots()

func _create_card_slots() -> void:
	var room_positions = _get_room_positions()
	var padding = 30
	var left = room_positions[0].x - 70 - padding
	var right = room_positions[room_positions.size() - 1].x + 70 + padding
	var top = room_positions[0].y - 95 - padding
	var bottom = room_positions[0].y + 95 + padding
	
	var container = Panel.new()
	container.position = Vector2(left, top)
	container.size = Vector2(right - left, bottom - top)
	container.z_index = -2
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.1, 0.85)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.3, 0.3, 0.35, 0.9)
	
	container.add_theme_stylebox_override("panel", style)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Don't block mouse input
	add_child(container)
	
	card_slots.append({"container": container})
	
	# Load the IBM BIOS font
	var ibm_font = load("res://fonts/Px437_IBM_BIOS.ttf")
	
	room_label = Label.new()
	room_label.text = "Room 1"
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_label.position = Vector2(left, top - 40)
	room_label.size = Vector2(right - left, 35)
	room_label.add_theme_font_size_override("font_size", 14)
	room_label.z_index = -1
	
	# Use IBM BIOS font
	if ibm_font:
		room_label.add_theme_font_override("font", ibm_font)
	
	room_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	
	var label_mat = ShaderMaterial.new()
	label_mat.shader = text_shader
	label_mat.set_shader_parameter("wave_amount", 0.3)
	label_mat.set_shader_parameter("pulse_amount", 0.02)
	label_mat.set_shader_parameter("wave_speed", 2.0)
	label_mat.set_shader_parameter("label_size", room_label.size)
	label_mat.set_shader_parameter("tint_color", Color(1.0, 0.6, 0.2))
	room_label.material = label_mat
	
	add_child(room_label)

func _update_card_slots() -> void:
	if card_slots.size() == 0:
		return
	
	var room_positions = _get_room_positions()
	var padding = 30
	var left = room_positions[0].x - 70 - padding
	var right = room_positions[room_positions.size() - 1].x + 70 + padding
	var top = room_positions[0].y - 95 - padding
	var bottom = room_positions[0].y + 95 + padding
	
	var container = card_slots[0].container
	container.position = Vector2(left, top)
	container.size = Vector2(right - left, bottom - top)
	
	if room_label:
		room_label.position = Vector2(left, top - 40)
		room_label.size = Vector2(right - left, 35)

func _setup_visuals() -> void:
	var deck_pos = _get_deck_position()
	var hand_pos = _get_hand_slot_position()
	var weapon_pos = _get_weapon_slot_position()
	var health_pos = _get_health_icon_position()
	var discard_pos = _get_discard_pile_position()

	hand_slot.position = hand_pos
	hand_slot.scale = Vector2(2, 2)
	weapon_slot.position = weapon_pos
	weapon_slot.scale = Vector2(2, 2)
	deck_sprite.position = deck_pos
	deck_sprite.texture = load("res://assets/cards/card_back.png")
	deck_sprite.scale = card_scale
	health_icon.position = health_pos
	health_icon.texture = load("res://assets/Heart/other_suit_hearts.png")
	health_icon.scale = Vector2(4, 4)
	
	if deck_count_label:
		deck_count_label.position = Vector2(deck_pos.x - 80, deck_pos.y - 15)
	if health_label:
		health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		health_label.position = Vector2(health_pos.x - 50, health_pos.y + 40)
		health_label.size.x = 100
	if weapon_label:
		weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		weapon_label.position = Vector2(weapon_pos.x - 75, weapon_pos.y + 60)
		weapon_label.size.x = 150
	if hand_label:
		hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hand_label.position = Vector2(hand_pos.x - 60, hand_pos.y + 60)
		hand_label.size.x = 120
		hand_label.text = "Bare Hand"
	if discard_label:
		discard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		discard_label.position = Vector2(discard_pos.x - 70, discard_pos.y + 60)
		discard_label.size.x = 140
		discard_label.text = "Discarded"
		discard_label.visible = discard_pile_cards.size() > 0
	
	if new_room_button:
		var button_width = 120
		new_room_button.position = Vector2(deck_pos.x - button_width / 2, deck_pos.y + 80)
		new_room_button.size = Vector2(button_width, 40)
		new_room_button.add_theme_font_size_override("font_size", 12)
		if balatro_font:
			new_room_button.add_theme_font_override("font", balatro_font)
	
	_create_discard_area()
	_create_deck_shadow()
	_update_deck_shadow()

func _update_deck_shadow() -> void:
	if deck_shadow and deck_sprite:
		deck_shadow.position = deck_sprite.position + Vector2(8, 8)
		deck_shadow.visible = deck_sprite.visible


func _start_game() -> void:
	# Reset background to match main menu
	# In _start_game(), add with other variable resets:
	powered_cards_spawned = 0
	current_theme_index = 0
	if background_material:
		var theme = color_themes[0]
		for key in theme:
			if key != "swirl_type":
				background_material.set_shader_parameter(key, theme[key])
				bg_current_colors[key] = theme[key]
				bg_target_colors[key] = theme[key]
		background_material.set_shader_parameter("swirl_type_current", theme.swirl_type)
		background_material.set_shader_parameter("swirl_type_next", theme.swirl_type)
		background_material.set_shader_parameter("swirl_blend", 0.0)
		current_swirl_type = theme.swirl_type
		next_swirl_type = theme.swirl_type
		swirl_blend = 0.0
		swirl_transitioning = false
		bg_transitioning = false
	var settings = GameData.get_current_settings()
	player_health = settings.starting_health
	max_health = settings.max_health
	max_rerolls = settings.max_rerolls
	rerolls_used = 0
	
	if GameData.current_mode == GameData.GameMode.HARD:
		cards_per_room = 5
	else:
		cards_per_room = 4
	
	# Core game state
	cards_interacted_this_room = false
	can_reroll = true
	has_rerolled_last_room = false
	game_over = false
	game_over_active = false
	room_count = 0
	
	# Dialogue system
	dialogue_full_text = ""
	dialogue_history = ""
	dialogue_queue = ""
	is_typing = false
	
	# Reroll system
	earned_free_reroll = true
	free_reroll_used_this_room = false
	paid_reroll_cost = base_reroll_cost
	
	# Stats tracking
	stats_monsters_defeated = 0
	stats_damage_taken = 0
	stats_damage_dealt = 0
	stats_coins_collected = 0
	defeated_cards_data.clear()
	
	# Item system reset
	player_items = [null, null, null]
	shield_active = false
	last_action = {}
	for i in range(3):
		_update_item_slot_visual(i)
	
	# Floor tracking - THIS IS THE KEY ADDITION
	current_floor = 1
	last_announced_floor = 0
	floor_items_spawned = 0
	
	# Coin/shop system reset
	if GameData.current_mode == GameData.GameMode.HARD:
		if GameData.debug_mode:
			coins = 50
		else:
			coins = 0
	else:
		coins = 0
	
	# Joker system reset
	equipped_joker = null
	rooms_since_joker_discarded = 0
	
	# Discard pile reset (data-only system)
	discard_pile_data.clear()
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.queue_free()
		last_discard_card = null
	
	# Bought cards reset
	bought_cards_pile.clear()
	using_bought_cards = false
	_update_bought_cards_visual()
	
	# Special weapon reset
	special_weapon_data = {}
	special_weapon_ready = false

	
	# Armory reset
	armory_active = false
	armory_slot_cards = [null, null, null, null, null]
	armorer_equipped = false
	
	# Clear room items
	_clear_room_items()
	
	# Clear dialogue
	if dialogue_label:
		dialogue_label.clear()
		dialogue_label.bbcode_enabled = true
	
	# Reset cards and deck
	_clear_all_cards()
	_build_deck()
	_shuffle_deck()
	_update_deck_visual()
	_update_ui()
	_update_coin_label()
	
	if discard_label:
		discard_label.visible = false
	
	# Start message
	var mode_name = "Normal"
	match GameData.current_mode:
		GameData.GameMode.BEGINNER:
			mode_name = "Beginner"
		GameData.GameMode.NORMAL:
			mode_name = "Normal"
		GameData.GameMode.HARD:
			mode_name = "Hard"
	
	_add_dialogue("You descend into the dungeon... (" + mode_name + " Mode)")
	_add_dialogue("Your quest begins with " + str(player_health) + " health.")
	
	if GameData.current_mode == GameData.GameMode.HARD:
		_add_dialogue("Floor 1 begins - 44 cards to conquer!")
	
	_add_dialogue("")
	
	_deal_room()

func _complete_typing_instantly() -> void:
	if is_typing and dialogue_queue.length() > 0:
		dialogue_full_text += dialogue_queue
		dialogue_queue = ""
		is_typing = false
		
		# Trim dialogue if it gets too long
		if dialogue_full_text.length() > MAX_DIALOGUE_LENGTH:
			var trim_amount = dialogue_full_text.length() - MAX_DIALOGUE_LENGTH
			dialogue_full_text = dialogue_full_text.substr(trim_amount)
			dialogue_history = dialogue_history.substr(min(trim_amount, dialogue_history.length()))
		
		if dialogue_history.length() > 0:
			dialogue_label.text = "[color=#404040]" + dialogue_history + "[/color]" + dialogue_full_text.substr(dialogue_history.length())
		else:
			dialogue_label.text = dialogue_full_text
		
		dialogue_history = dialogue_full_text
		_scroll_to_bottom()

func _add_dialogue(text: String) -> void:
	if dialogue_label:
		dialogue_queue += text + "\n"
		
		if not is_typing:
			if dialogue_history.length() > 0:
				dialogue_label.text = "[color=#404040]" + dialogue_history + "[/color]"
			_type_next_character()

func _type_next_character() -> void:
	if not is_inside_tree():
		return
	
	if dialogue_queue.length() > 0:
		is_typing = true
		var next_char = dialogue_queue[0]
		dialogue_queue = dialogue_queue.substr(1)
		
		dialogue_full_text += next_char
		
		# Trim dialogue if it gets too long
		if dialogue_full_text.length() > MAX_DIALOGUE_LENGTH:
			var trim_amount = dialogue_full_text.length() - MAX_DIALOGUE_LENGTH
			dialogue_full_text = dialogue_full_text.substr(trim_amount)
			dialogue_history = dialogue_history.substr(min(trim_amount, dialogue_history.length()))
		
		if dialogue_history.length() > 0:
			dialogue_label.text = "[color=#404040]" + dialogue_history + "[/color]" + dialogue_full_text.substr(dialogue_history.length())
		else:
			dialogue_label.text = dialogue_full_text
		
		_scroll_to_bottom()
		
		typing_timer = typing_speed
	else:
		is_typing = false
		dialogue_history = dialogue_full_text

func _scroll_to_bottom() -> void:
	if dialogue_scroll:
		await get_tree().process_frame
		dialogue_scroll.scroll_vertical = dialogue_scroll.get_v_scroll_bar().max_value

func _build_deck() -> void:
	deck.clear()
	var suits = ["hearts", "diamonds", "spades", "clubs"]
	
	if GameData.current_mode == GameData.GameMode.HARD:
		# === FLOOR 1: "The Entrance" (40 cards) ===
		# Standard balanced Scoundrel deck
		_add_floor_1_cards(suits)
		
		# === FLOOR 2: "The Great Hall" (44 cards) ===
		# Same composition as floor 1
		_add_floor_2_cards(suits)
		
		# === FLOOR 3: "The Dungeon" (48 cards) ===
		# High value monsters only (8+), standard weapons/potions
		_add_floor_3_cards(suits)
		
		# Add door card at random position in the deck
		var door_position = randi() % max(deck.size(), 1)
		deck.insert(door_position, {"suit": "door", "value": 0})
		
		print("Hard mode deck built with ", deck.size(), " cards (should be 133: 132 + 1 door)")
		print("Floor 1: ", FLOOR_1_CARDS, " | Floor 2: ", FLOOR_2_CARDS, " | Floor 3: ", FLOOR_3_CARDS)
		
	else:
		# Normal/Beginner mode - standard 44 card deck, no joker
		for suit in suits:
			for value in range(2, 15):
				if _is_excluded_card(suit, value):
					continue
				deck.append({"suit": suit, "value": value})


func _add_floor_1_cards(suits: Array) -> void:
	var floor_cards = []
	
	for suit in suits:
		# NO POTIONS CHALLENGE - Skip hearts (potions) in deck
		if suit == "hearts":
			if GameData.active_challenge == GameData.Challenge.NO_POTIONS:
				continue  # Skip all potions
			# Potions: only 2-7 (fewer and weaker potions in floor 1)
			for value in range(2, 8):
				floor_cards.append({"suit": suit, "value": value})
		elif suit == "diamonds":
			for value in range(2, 11):
				floor_cards.append({"suit": suit, "value": value})
		else:
			for value in range(2, 15):
				floor_cards.append({"suit": suit, "value": value})
	
	floor_cards.shuffle()
	for i in range(min(FLOOR_1_CARDS, floor_cards.size())):
		deck.append(floor_cards[i])


func _add_floor_2_cards(suits: Array) -> void:
	var floor_cards = []
	
	for suit in suits:
		# NO POTIONS CHALLENGE - Skip hearts (potions) in deck
		if suit == "hearts":
			if GameData.active_challenge == GameData.Challenge.NO_POTIONS:
				continue  # Skip all potions
			for value in range(2, 11):
				floor_cards.append({"suit": suit, "value": value})
		elif suit == "diamonds":
			for value in range(2, 11):
				floor_cards.append({"suit": suit, "value": value})
		else:
			for value in range(2, 15):
				floor_cards.append({"suit": suit, "value": value})
	
	floor_cards.shuffle()
	for i in range(min(FLOOR_2_CARDS, floor_cards.size())):
		deck.append(floor_cards[i])


func _add_floor_3_cards(suits: Array) -> void:
	var floor_cards = []
	
	for suit in suits:
		if suit == "spades" or suit == "clubs":
			for value in range(8, 15):
				floor_cards.append({"suit": suit, "value": value})
		elif suit == "hearts":
			# NO POTIONS CHALLENGE - Skip hearts (potions) in deck
			if GameData.active_challenge == GameData.Challenge.NO_POTIONS:
				continue  # Skip all potions
			for value in range(2, 11):
				floor_cards.append({"suit": suit, "value": value})
		else:
			for value in range(2, 11):
				floor_cards.append({"suit": suit, "value": value})
	
	floor_cards.shuffle()
	for i in range(min(FLOOR_3_CARDS, floor_cards.size())):
		deck.append(floor_cards[i])


func _is_excluded_card(suit: String, value: int) -> bool:
	if suit == "hearts":
		if value == 14 or value == 13 or value == 12 or value == 11:
			return true
	if suit == "diamonds":
		if value == 14 or value == 13 or value == 12 or value == 11:
			return true
	return false

func _shuffle_deck() -> void:
	deck.shuffle()

func _update_deck_visual() -> void:
	for card in deck_visual_cards:
		if is_instance_valid(card):
			card.queue_free()
	deck_visual_cards.clear()
	
	var deck_pos = _get_deck_position()
	var cards_to_show = min(deck.size(), 8)
	for i in range(cards_to_show):
		var card_back = Sprite2D.new()
		card_back.texture = load("res://assets/cards/card_back.png")
		card_back.position = deck_pos + Vector2(i * 1.5, -i * 0.8)
		card_back.scale = card_scale
		card_back.z_index = i
		add_child(card_back)
		deck_visual_cards.append(card_back)
	
	deck_sprite.visible = deck.size() > 0
	if deck.size() > 0:
		deck_sprite.position = deck_pos + Vector2(cards_to_show * 1.5, -cards_to_show * 0.8)
		deck_sprite.z_index = cards_to_show
	_update_deck_shadow()

func _update_discard_pile_visual() -> void:
	var discard_pos = _get_discard_pile_position()
	for i in range(discard_pile_cards.size()):
		if is_instance_valid(discard_pile_cards[i]):
			discard_pile_cards[i].position = discard_pos + Vector2(i * 0.8, -i * 0.5)
			discard_pile_cards[i].z_index = i

func _add_to_discard_pile(card: Node) -> void:
	if not is_instance_valid(card):
		return
	
	var card_data = {
		"suit": card.suit,
		"value": card.value,
		"is_armored": card.is_armored if "is_armored" in card else false
	}
	
	if card.has_meta("poisoned") and card.get_meta("poisoned"):
		card_data["poisoned"] = true
		card_data["original_value"] = card.get_meta("original_value") if card.has_meta("original_value") else card.value
	
	discard_pile_data.append(card_data)
	_update_discard_count()
	
	# Only update badge if NOT transitioning
	if not armory_transitioning and not armory_active:
		_update_armorer_badge()
	
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	if card.dissolve_complete.is_connected(_on_discard_dissolve_complete):
		card.dissolve_complete.disconnect(_on_discard_dissolve_complete)
	
	card.is_in_room = false
	card.z_index = 50
	
	card.dissolve_complete.connect(_on_discard_dissolve_complete, CONNECT_ONE_SHOT)
	card.start_dissolve()




func _update_discard_count() -> void:
	if discard_count_label:
		discard_count_label.text = str(discard_pile_data.size())
		
func _spawn_discard_visual(old_card: Node, card_data: Dictionary) -> void:
	# Free the old card
	if is_instance_valid(old_card):
		old_card.queue_free()
	
	# Remove old visual discard card
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.queue_free()
		last_discard_card = null
	
	# Create new card at discard position
	var new_card = CardScene.instantiate()
	add_child(new_card)
	new_card.setup(card_data.suit, card_data.value)
	new_card.position = _get_discard_pile_position()
	new_card.is_in_room = false
	new_card.z_index = 10
	
	if card_data.suit == "joker":
		new_card.base_scale = Vector2(1.0, 1.0)
	else:
		new_card.base_scale = Vector2(2, 2)
	new_card.scale = new_card.base_scale
	
	# Start transparent, fade in
	new_card.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(new_card, "modulate:a", 1.0, 0.2)
	tween.tween_callback(_on_discard_card_appeared.bind(new_card))
	
	# Store as last discard card
	last_discard_card = new_card

func _on_discard_card_dissolved(card: Node, card_data: Dictionary) -> void:
	# Disconnect and free the dissolved card
	if card.dissolve_complete.is_connected(_on_discard_card_dissolved):
		card.dissolve_complete.disconnect(_on_discard_card_dissolved)
	card.queue_free()
	
	# Remove old visual discard card
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.queue_free()
		last_discard_card = null
	
	# Create new card at discard position
	var new_card = CardScene.instantiate()
	add_child(new_card)
	new_card.setup(card_data.suit, card_data.value)
	new_card.position = _get_discard_pile_position()
	new_card.is_in_room = false
	new_card.z_index = 10
	
	if card_data.suit == "joker":
		new_card.base_scale = Vector2(1.0, 1.0)
	else:
		new_card.base_scale = Vector2(2, 2)
	new_card.scale = new_card.base_scale
	
	# Store as last discard card
	last_discard_card = new_card
	
	# Start appear animation, then disable processing when done
	new_card.appear_complete.connect(_on_discard_card_appeared.bind(new_card))
	new_card.start_appear()


func _on_discard_card_appeared(card: Node) -> void:
	if card.appear_complete.is_connected(_on_discard_card_appeared):
		card.appear_complete.disconnect(_on_discard_card_appeared)
	
	# Disable processing for performance
	card.set_process(false)
	card.set_physics_process(false)

func _on_discard_dissolve_complete(card: Node) -> void:
	if is_instance_valid(card):
		# Now safe to disable processing since dissolve is done
		card.set_process(false)
		card.set_physics_process(false)
		card.queue_free()


func _update_discard_label() -> void:
	if discard_count_label:
		discard_count_label.text = str(discard_pile_data.size())

func _on_card_dissolve_complete(card: Node, target_pos: Vector2, target_z: int) -> void:
	if card.dissolve_complete.is_connected(_on_card_dissolve_complete):
		card.dissolve_complete.disconnect(_on_card_dissolve_complete)
	
	card.position = target_pos
	card.z_index = target_z
	card.scale = card.base_scale
	
	card.start_appear()

func _clear_all_cards() -> void:
	_close_discard_popup()
	_close_bought_cards_popup()
	
	for card in room_cards:
		if is_instance_valid(card):
			card.queue_free()
	room_cards.clear()
	
	# Clear discard data and visual
	discard_pile_data.clear()
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.queue_free()
		last_discard_card = null
	
	bought_cards_pile.clear()
	_update_bought_cards_visual()
	
	for coin in coin_nodes:
		if is_instance_valid(coin):
			coin.queue_free()
	coin_nodes.clear()
	coins = 0
	_update_coin_label()
	
	_clear_weapon()

func _clear_weapon() -> void:
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.queue_free()
		equipped_weapon = null
	
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.queue_free()
		last_monster_card = null
	
	weapon_max_target = 0

func _should_spawn_powered_card() -> bool:
	if GameData.current_mode != GameData.GameMode.HARD:
		return false
	
	var current_floor = _get_current_floor()
	
	# Powered cards ONLY appear on Floor 3
	if current_floor != 3:
		return false
	
	# Calculate how many powered cards we still need
	var powered_still_needed = MIN_POWERED_CARDS - powered_cards_spawned
	var cards_remaining = deck.size()
	
	# Debug print to verify it's working
	print("Floor 3 - Powered spawned: ", powered_cards_spawned, " / Still needed: ", powered_still_needed, " / Cards left: ", cards_remaining)
	
	# GUARANTEE: Force spawn if running low on cards and still need powered cards
	# More aggressive threshold - start forcing earlier
	if powered_still_needed > 0 and cards_remaining <= powered_still_needed * 6:
		print("FORCING powered card spawn!")
		return true
	
	# Debug mode: 60% chance for testing
	if GameData.debug_mode:
		return randf() < 0.60
	
	# Floor 3: 60% base chance, increases significantly if we need more
	var base_chance = 0.60
	if powered_still_needed > 0:
		base_chance += 0.15 * powered_still_needed  # +15% per needed card
	
	# Cap at 90%
	base_chance = min(base_chance, 0.90)
	
	var roll = randf()
	print("Powered roll: ", roll, " vs chance: ", base_chance)
	return roll < base_chance



func _should_spawn_armored() -> bool:
	if GameData.current_mode != GameData.GameMode.HARD:
		return false
	
	var current_floor = _get_current_floor()
	
	# Debug mode override
	if GameData.debug_mode:
		return randf() < 0.25
	
	# Use floor-based chances
	var chance = FLOOR_ARMORED_CHANCE.get(current_floor, 0.0)
	return randf() < chance

func _deal_room() -> void:
	if game_over:
		return
	
	# Reset special weapon for new room
	special_weapon_used_this_room = false
	_update_special_weapon_slot_ui()
	
	for card in room_cards:
		if is_instance_valid(card):
			card.queue_free()
	room_cards.clear()
	
	_clear_room_items()
	
	cards_interacted_this_room = false
	can_reroll = true
	free_reroll_used_this_room = false
	
	var cards_to_deal = min(cards_per_room, deck.size())
	
	if cards_to_deal == 0:
		_win_game()
		return
	
	room_count += 1
	
	# Check floor transition BEFORE dealing any cards
	_check_floor_transition()
	
	var room_positions = _get_room_positions()
	var deck_pos = _get_deck_position()
	var current_floor = _get_current_floor()
	
	var spawn_joker = false
	var joker_type = 0  # 0 = Trader, 1 = Armorer
	
	if GameData.current_mode == GameData.GameMode.HARD:
		# NO JOKERS CHALLENGE - Skip joker spawning entirely
		if GameData.active_challenge != GameData.Challenge.NO_JOKERS:
			if not equipped_joker or not is_instance_valid(equipped_joker):
				rooms_since_joker_discarded += 1
				if rooms_since_joker_discarded >= 5 and rooms_since_joker_discarded % 5 == 0:
					spawn_joker = true
					joker_type = 0 if randf() > 0.5 else 1
					cards_to_deal -= 1
	
	# Check if we should spawn a powered card this room
	var spawn_powered = false
	var powered_slot_index = -1
	if _should_spawn_powered_card() and cards_to_deal > 1:
		spawn_powered = true
		powered_slot_index = cards_to_deal - 1
		cards_to_deal -= 1
	
	# Only spawn item if no joker AND no powered card (to prevent overflow)
	var spawn_item_in_room = _should_spawn_room_item() and not spawn_joker and not spawn_powered
	var item_slot_index = -1
	var item_type_to_spawn = ""
	
	if spawn_item_in_room and cards_to_deal > 1:
		item_slot_index = cards_to_deal - 1
		var available_items = ITEM_TYPES.keys()
		item_type_to_spawn = available_items[randi() % available_items.size()]
		cards_to_deal -= 1
		floor_items_spawned += 1
	
	var dealt_cards_data = []
	
	for i in range(cards_to_deal):
		var card_data = deck.pop_front()
		dealt_cards_data.append(card_data)
		var card_instance = CardScene.instantiate()
		add_child(card_instance)
		card_instance.setup(card_data.suit, card_data.value)
		card_instance.position = deck_pos
		card_instance.card_picked_up.connect(_on_card_picked_up)
		card_instance.card_released.connect(_on_card_released)
		card_instance.animate_to_position(room_positions[i], 0.3, i * 0.1)
		room_cards.append(card_instance)
		_apply_poison_from_data(card_instance, card_data, i * 0.1)
		
		# RESTORE powered/armored state if card was rerolled
		if card_data.get("is_powered", false) and not card_instance.is_powered:
			card_instance.set_powered(true, card_data.value)
		
		if card_data.get("is_armored", false) and not card_instance.is_armored:
			card_instance.set_armored(true)
		# Check if this card should be armored (uses floor-based chances)
		# Only apply random armored to non-powered monsters
		elif card_instance.is_monster() and card_instance.suit != "powered" and not card_instance.is_powered:
			if _should_spawn_armored():
				card_instance.set_armored(true)
	
	# Deal powered card if spawning one
	if spawn_powered:
		var powered_delay = cards_to_deal * 0.1
		var power_value = randi_range(15, 20)
		var powered_instance = CardScene.instantiate()
		add_child(powered_instance)
		powered_instance.setup("powered", power_value)
		powered_instance.position = deck_pos
		powered_instance.card_picked_up.connect(_on_card_picked_up)
		powered_instance.card_released.connect(_on_card_released)
		var powered_slot = min(cards_to_deal, room_positions.size() - 1)
		powered_instance.animate_to_position(room_positions[powered_slot], 0.3, powered_delay)
		room_cards.append(powered_instance)
		powered_cards_spawned += 1
		cards_to_deal += 1
	
	# Deal joker if spawning one
	if spawn_joker:
		var joker_slot_idx = min(cards_to_deal, room_positions.size() - 1)
		var joker_delay = cards_to_deal * 0.1
		var joker_instance = CardScene.instantiate()
		add_child(joker_instance)
		
		# Randomly choose joker type (50/50)
		joker_type = 0
		if randf() < 0.5:
			joker_type = 1
		
		joker_instance.setup("joker", joker_type)
		joker_instance.position = deck_pos
		joker_instance.card_picked_up.connect(_on_card_picked_up)
		joker_instance.card_released.connect(_on_card_released)
		joker_instance.animate_to_position(room_positions[joker_slot_idx], 0.3, joker_delay)
		room_cards.append(joker_instance)
		
		# Announce correct joker type
		if joker_type == 0:
			_add_dialogue("A Trader Joker appears!")
		else:
			_add_dialogue("An Armorer Joker appears!")
	
	# Deal item if we're spawning one
	if item_slot_index >= 0:
		var actual_item_slot = item_slot_index
		if spawn_joker:
			actual_item_slot = cards_to_deal + 1
		if spawn_powered:
			actual_item_slot += 1
		
		# CLAMP to valid range to prevent out of bounds error
		actual_item_slot = min(actual_item_slot, room_positions.size() - 1)
		
		var item_delay = (cards_to_deal + (1 if spawn_joker else 0)) * 0.1
		_deal_room_item(item_type_to_spawn, room_positions[actual_item_slot], deck_pos, item_delay)
	
	if room_count == 1 and GameData.current_mode == GameData.GameMode.HARD and GameData.debug_mode:
		_spawn_coins_from_sale(Vector2(center.x, center.y + 100), 20)
	
	_show_room_dialogue(dealt_cards_data)
	
	if spawn_joker:
		if joker_type == 0:
			_add_dialogue("The Trader offers their services...")
		else:
			_add_dialogue("The Armorer awaits your discards...")
	
	if spawn_powered:
		_add_dialogue("A powerful entity emerges from the shadows!")
	
	if item_slot_index >= 0:
		_add_dialogue("You notice a " + ITEM_TYPES[item_type_to_spawn].name + " among the cards...")
	
	_add_dialogue("")
	
	_change_background_theme()
	
	cards_interacted_this_room = false
	can_reroll = true
	
	_update_deck_visual()
	_update_card_slots()
	_update_ui()







func _should_spawn_room_item() -> bool:
	if GameData.current_mode != GameData.GameMode.HARD:
		return false
	
	var cards_dealt = TOTAL_HARD_CARDS - deck.size()
	var new_floor = 1
	if cards_dealt > FLOOR_1_CARDS + FLOOR_2_CARDS:
		new_floor = 3
	elif cards_dealt > FLOOR_1_CARDS:
		new_floor = 2
	
	# Reset counter if floor changed
	if new_floor != current_floor:
		current_floor = new_floor
		floor_items_spawned = 0
	
	# Check if we can spawn more items this floor
	if floor_items_spawned >= items_per_floor:
		return false
	
	# Don't spawn if inventory is full
	if _count_items() >= 3:
		return false
	
	# 40% base chance, higher if we haven't spawned any
	var spawn_chance = 0.40 + (0.25 * (items_per_floor - floor_items_spawned))
	return randf() < spawn_chance

# ============================================
# NEW: Deal item like a card
# ============================================
func _deal_room_item(item_type: String, target_pos: Vector2, start_pos: Vector2, delay: float) -> void:
	var item_data = ITEM_TYPES[item_type]
	
	# Create the item container
	var item_node = Node2D.new()
	item_node.name = "RoomItem_" + item_type
	item_node.position = start_pos
	item_node.z_index = 10
	item_node.set_meta("item_type", item_type)
	item_node.set_meta("original_position", target_pos)
	item_node.set_meta("is_hovered", false)
	item_node.set_meta("hover_intensity", 0.0)
	item_node.set_meta("wave_phase", randf() * TAU)
	item_node.set_meta("wave_time", 0.0)
	item_node.set_meta("is_in_room", true)
	item_node.set_meta("is_animating", true)
	add_child(item_node)
	
	# Shadow
	var shadow = Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = load(item_data.texture)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.position = Vector2(4, 4)
	shadow.scale = Vector2(1.5, 1.5)
	shadow.z_index = -1
	item_node.add_child(shadow)
	
	# Main sprite
	var sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(item_data.texture)
	sprite.scale = Vector2(1.5, 1.5)
	sprite.z_index = 0
	item_node.add_child(sprite)
	
	# Price label - THE MERCHANT CHALLENGE shows "FREE"
	var price_label = Label.new()
	price_label.name = "PriceLabel"
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		price_label.text = "FREE"
		price_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	else:
		price_label.text = str(item_data.price) + "c"
		price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.position = Vector2(-25, 50)
	price_label.size = Vector2(50, 20)
	price_label.add_theme_font_size_override("font_size", 12)
	price_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	price_label.z_index = 5
	item_node.add_child(price_label)
	
	# Popup panel for description (shows on hover) - FIXED NAME to match hover function
	var popup_width = 140
	var popup_height = 60
	var popup_panel = Panel.new()
	popup_panel.name = "DescPopup"
	popup_panel.size = Vector2(popup_width, popup_height)
	popup_panel.position = Vector2(-popup_width/2, -80)
	popup_panel.z_index = 100
	popup_panel.modulate.a = 0.0
	
	var popup_style = StyleBoxFlat.new()
	popup_style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	popup_style.corner_radius_top_left = 8
	popup_style.corner_radius_top_right = 8
	popup_style.corner_radius_bottom_left = 8
	popup_style.corner_radius_bottom_right = 8
	popup_style.border_width_left = 2
	popup_style.border_width_right = 2
	popup_style.border_width_top = 2
	popup_style.border_width_bottom = 2
	popup_style.border_color = Color(0.6, 0.5, 0.3, 0.9)
	popup_panel.add_theme_stylebox_override("panel", popup_style)
	
	var popup_label = Label.new()
	popup_label.name = "PopupLabel"
	popup_label.text = item_data.name + "\n" + item_data.description
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.anchor_left = 0
	popup_label.anchor_top = 0
	popup_label.anchor_right = 1
	popup_label.anchor_bottom = 1
	popup_label.offset_left = 8
	popup_label.offset_top = 5
	popup_label.offset_right = -8
	popup_label.offset_bottom = -5
	popup_label.add_theme_font_size_override("font_size", 8)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	popup_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	popup_panel.add_child(popup_label)
	
	item_node.add_child(popup_panel)
	
	# Clickable area
	var area = Area2D.new()
	area.name = "Area"
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(50, 50)
	collision.shape = shape
	area.add_child(collision)
	area.input_event.connect(_on_room_item_input.bind(item_node))
	area.mouse_entered.connect(_on_room_item_mouse_entered.bind(item_node))
	area.mouse_exited.connect(_on_room_item_mouse_exited.bind(item_node))
	item_node.add_child(area)
	
	room_item_nodes.append(item_node)
	room_item_data.append({"type": item_type, "node": item_node})
	
	# Animate to position
	var tween = create_tween()
	tween.tween_interval(delay)
	tween.tween_property(item_node, "position", target_pos, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func():
		if is_instance_valid(item_node):
			item_node.set_meta("is_animating", false)
	)


# ============================================
# NEW: Room item input handling (drag support)
# ============================================
func _on_room_item_input(_viewport: Node, event: InputEvent, _shape_idx: int, item_node: Node2D) -> void:
	if not is_instance_valid(item_node):
		return
	
	var is_in_room = item_node.get_meta("is_in_room") if item_node.has_meta("is_in_room") else false
	var is_animating = item_node.get_meta("is_animating") if item_node.has_meta("is_animating") else false
	
	if not is_in_room or is_animating:
		return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			# Start dragging
			room_item_dragging = true
			room_item_drag_node = item_node
			room_item_drag_offset = item_node.position - get_global_mouse_position()
			room_item_original_pos = item_node.get_meta("original_position")
			item_node.z_index = 100


func _on_room_item_mouse_entered(item_node: Node2D) -> void:
	if is_instance_valid(item_node):
		item_node.set_meta("is_hovered", true)


func _on_room_item_mouse_exited(item_node: Node2D) -> void:
	if is_instance_valid(item_node):
		item_node.set_meta("is_hovered", false)


# ============================================
# NEW: Update room item dragging in _process
# Add this call in _process
# ============================================
func _update_room_item_drag() -> void:
	if room_item_dragging and room_item_drag_node and is_instance_valid(room_item_drag_node):
		room_item_drag_node.position = get_global_mouse_position() + room_item_drag_offset
		
		# Check proximity to buy slot and sell slot
		var near_buy = buy_slot and room_item_drag_node.position.distance_to(buy_slot.global_position) < 80
		var near_sell = sell_slot and room_item_drag_node.position.distance_to(sell_slot.global_position) < 80
		
		var buy_dollar = get_node_or_null("BuyDollarSign")
		
		if near_sell:
			# Highlight sell slot
			if sell_slot_sprite:
				sell_slot_sprite.modulate = Color(1.3, 1.0, 0.7)
			room_item_drag_node.modulate = Color(1.0, 0.7, 0.7)
			if buy_dollar:
				buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))
		elif near_buy:
			# Highlight buy slot
			if sell_slot_sprite:
				sell_slot_sprite.modulate = Color(1, 1, 1)
			if buy_dollar:
				buy_dollar.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			room_item_drag_node.modulate = Color(1.3, 1.3, 0.7)
		else:
			# Reset highlights
			if sell_slot_sprite:
				sell_slot_sprite.modulate = Color(1, 1, 1)
			if buy_dollar:
				buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))
			room_item_drag_node.modulate = Color(1, 1, 1)


# ============================================
# NEW: Handle room item release in _input
# Add this in _input function
# ============================================
func _handle_room_item_release() -> void:
	if not room_item_dragging or not room_item_drag_node:
		return
	
	var item_node = room_item_drag_node
	var item_type = item_node.get_meta("item_type") if item_node.has_meta("item_type") else ""
	
	# Check if dropped on sell slot
	var near_sell = sell_slot and item_node.position.distance_to(sell_slot.global_position) < 80
	
	# Check if dropped on buy slot
	var near_buy = buy_slot and item_node.position.distance_to(buy_slot.global_position) < 80
	
	if near_sell and item_type != "":
		_sell_room_item(item_node, item_type)
	elif near_buy and item_type != "":
		_purchase_room_item(item_node, item_type)
	else:
		# Return to original position
		var tween = create_tween()
		tween.tween_property(item_node, "position", room_item_original_pos, 0.2).set_ease(Tween.EASE_OUT)
		item_node.z_index = 10
	
	# Reset drag state
	room_item_dragging = false
	room_item_drag_node = null
	
	# Reset slot highlights
	if sell_slot_sprite:
		sell_slot_sprite.modulate = Color(1, 1, 1)
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))

func _sell_room_item(item_node: Node2D, item_type: String) -> void:
	# NO SELLING CHALLENGE
	if GameData.active_challenge == GameData.Challenge.NO_SELLING:
		_complete_typing_instantly()
		_add_dialogue("You cannot sell items during this challenge!")
		_add_dialogue("")
		var tween = create_tween()
		tween.tween_property(item_node, "position", room_item_original_pos, 0.2).set_ease(Tween.EASE_OUT)
		item_node.z_index = 10
		room_item_dragging = false
		room_item_drag_node = null
		return
	var sell_value = 1
	var item_data = ITEM_TYPES[item_type]
	
	_complete_typing_instantly()
	_add_dialogue("You sell the " + item_data.name + " for " + str(sell_value) + " coin!")
	_add_dialogue("")
	
	var item_pos = item_node.global_position
	
	room_item_nodes.erase(item_node)
	item_node.queue_free()
	
	_spawn_coins_from_sale(item_pos, sell_value)
	
	_mark_interaction()
	_update_card_slots()
	
	if not using_bought_cards:
		_check_room_refill()
	
	_update_ui()

# ============================================
# NEW: Purchase room item
# ============================================
func _purchase_room_item(item_node: Node2D, item_type: String) -> void:
	var item_data = ITEM_TYPES[item_type]
	var price = item_data.price
	
	# THE MERCHANT CHALLENGE - Free items
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		price = 0
	
	if coins < price:
		_complete_typing_instantly()
		_add_dialogue("Not enough coins! Need " + str(price) + " coins.")
		_add_dialogue("")
		var tween = create_tween()
		tween.tween_property(item_node, "position", room_item_original_pos, 0.2).set_ease(Tween.EASE_OUT)
		item_node.z_index = 10
		room_item_dragging = false
		room_item_drag_node = null
		return
	
	_complete_typing_instantly()
	if price == 0:
		_add_dialogue("You take the " + item_data.name + " for free!")
	else:
		_add_dialogue("You purchase the " + item_data.name + " for " + str(price) + " coins!")
	_add_dialogue("")
	
	if price > 0:
		_animate_coins_to_button(price)
		coins -= price
		_update_coin_label()
	
	SoundManager.play("buy_sell", -3.0)
	
	var empty_slot = -1
	for i in range(player_items.size()):
		if player_items[i] == null:
			empty_slot = i
			break
	
	if empty_slot >= 0:
		player_items[empty_slot] = item_type
		_update_item_slot_visual(empty_slot)
		
		room_item_nodes.erase(item_node)
		item_node.queue_free()
		
		_mark_interaction()
		_update_card_slots()
		
		if not using_bought_cards:
			_check_room_refill()
		
		_update_ui()
	else:
		_add_dialogue("Your inventory is full!")
		var tween = create_tween()
		tween.tween_property(item_node, "position", room_item_original_pos, 0.2).set_ease(Tween.EASE_OUT)
		item_node.z_index = 10
	
	room_item_dragging = false
	room_item_drag_node = null

func _show_room_dialogue(cards_data: Array) -> void:
	var monster_count = 0
	var weapon_count = 0
	var potion_count = 0
	
	for card in cards_data:
		if card.suit == "spades" or card.suit == "clubs":
			monster_count += 1
		elif card.suit == "diamonds":
			weapon_count += 1
		elif card.suit == "hearts":
			potion_count += 1
	
	_add_dialogue("--- ROOM " + str(room_count) + " ---")
	
	# Show total cards in room
	if GameData.current_mode == GameData.GameMode.HARD:
		_add_dialogue("You enter a chamber with " + str(cards_data.size()) + " cards...")
	else:
		_add_dialogue("You enter a new room...")
	

	
	if monster_count > 0:
		if monster_count == 1:
			_add_dialogue("A monster lurks in the shadows!")
		elif monster_count == 2:
			_add_dialogue("Two monsters await you!")
		elif monster_count == 3:
			_add_dialogue("Three monsters block your path!")
		else:
			_add_dialogue("Four monsters surround you!")
	
	if weapon_count > 0:
		if weapon_count == 1:
			_add_dialogue("You spot a weapon on the ground.")
		else:
			_add_dialogue("You find " + str(weapon_count) + " weapons.")
	
	if potion_count > 0:
		if potion_count == 1:
			_add_dialogue("A health potion glimmers nearby.")
		else:
			_add_dialogue("You discover " + str(potion_count) + " health potions.")
	
	_add_dialogue("")

func _on_card_picked_up(card: Node) -> void:
	if game_over:
		return
	dragged_card = card

func _on_card_released(card: Node) -> void:
	_clear_drop_zone_highlights()
	
	if game_over:
		card.global_position = card.original_position
		dragged_card = null
		return
	
	if dragged_card != card:
		return
	
	var drop_target = _get_drop_target(card)
	var action_taken = false
	
	if shop_active:
		if drop_target == "buy" and card.has_meta("shop_price"):
			_buy_card(card)
			action_taken = true
	else:
		if drop_target == "hand" and card.is_monster():
			_attack_bare_hand(card)
			action_taken = true
		elif drop_target == "hand" and card.suit == "door":
			_force_door_bare_hand(card)
			action_taken = true
		elif drop_target == "weapon" and card.is_monster() and equipped_weapon:
			_attack_with_weapon(card)
			action_taken = true
		elif drop_target == "weapon" and card.suit == "door" and equipped_weapon:
			_force_door_with_weapon(card)
			action_taken = true
		elif drop_target == "health" and card.is_potion():
			_use_potion(card)
			action_taken = true
		elif drop_target == "weapon" and card.is_weapon():
			_equip_weapon(card)
			action_taken = true
		elif drop_target == "sell" and card.is_joker():
			_sell_joker(card)
			action_taken = true
		elif drop_target == "sell" and (card.is_weapon() or card.is_potion()):
			_sell_card(card)
			action_taken = true
		elif drop_target == "joker" and card.is_joker():
			_equip_joker(card)
			action_taken = true
		elif drop_target == "special_weapon_enhance" and card.is_weapon():
			_add_weapon_to_special_slot(card)
			action_taken = true
		elif drop_target == "special_weapon_attack" and card.is_monster():
			_use_special_weapon_on_monster(card)
			action_taken = true
		elif drop_target == "special_weapon_door" and card.suit == "door":
			_force_door_with_special_weapon(card)
			action_taken = true
	
	if not action_taken:
		card.global_position = card.original_position
	
	dragged_card = null
	
	if not shop_active:
		_check_game_state()


func _sell_joker(card: Node) -> void:
	# NO SELLING CHALLENGE
	if GameData.active_challenge == GameData.Challenge.NO_SELLING:
		_complete_typing_instantly()
		_add_dialogue("You cannot sell items during this challenge!")
		_add_dialogue("")
		card.global_position = card.original_position
		return
	_complete_typing_instantly()
	SoundManager.play("buy_sell", -3.0)  # Play sell sound

	var sell_value = 5
	_add_dialogue("You sell the Trader Joker for " + str(sell_value) + " coins!")
	_add_dialogue("")
	
	var card_pos = card.global_position
	
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	
	if not card.dissolve_complete.is_connected(_on_sell_dissolve_complete):
		card.dissolve_complete.connect(_on_sell_dissolve_complete.bind(card_pos, sell_value))
	card.start_dissolve()
	
	_mark_interaction()
	_update_card_slots()
	
	if not using_bought_cards:
		_check_room_refill()
	
	_update_ui()


func _attack_with_special_weapon(card: Node) -> void:
	# OLD SYSTEM - REMOVED
	# Use _use_special_weapon_on_monster() from new Armorer system instead
	pass
	
	if card.is_armored and special_weapon_value < 6:
		_complete_typing_instantly()
		_add_dialogue_orange("Your special weapon is too weak to pierce the armor!")
		_add_dialogue("You need 6+ power to damage it.")
		_add_dialogue("")
		card.global_position = card.original_position
		return
	
	_complete_typing_instantly()
	 
	var damage = max(0, card.value - special_weapon_value)
	
	if shield_active and damage > 0:
		_add_dialogue_orange("Your shield blocks the attack!")
		damage = 0
		shield_active = false
		_hide_shield_visual()
	
	last_action = {"type": "damage", "amount": damage}
	
	player_health -= damage
	
	if player_health <= 0:
		_check_phoenix_feather()
	
	var popup_pos = _get_special_weapon_position()
	if damage > 0:
		_show_damage_popup(popup_pos, damage)
	else:
		_show_zero_damage_popup(popup_pos)
	
	stats_damage_taken += damage
	stats_damage_dealt += card.value
	stats_monsters_defeated += 1
	defeated_cards_data.append({"suit": card.suit, "value": card.value})
	
	_add_dialogue("You strike the monster with your " + special_weapon_type + "!")
	if card.is_armored:
		_add_dialogue("Your special weapon pierces through the armor!")
	if damage > 0:
		_add_dialogue_orange("The monster fights back! You take " + str(damage) + " damage.")
	else:
		_add_dialogue("A devastating hit! You take no damage.")
	
	special_weapon_max_target = card.value
	_add_dialogue_orange("Your special weapon can now only hit monsters below " + str(special_weapon_max_target) + ".")
	
	room_cards.erase(card)
	card.is_in_room = false
	card.card_picked_up.disconnect(_on_card_picked_up)
	card.card_released.disconnect(_on_card_released)
	_add_to_discard_pile(card)
	
	if card.value == 2:
		_add_dialogue("Your special weapon shatters after killing the weakest monster!")
		_destroy_special_weapon()
	
	_add_dialogue("")
	
	_mark_interaction()
	_update_card_slots()
	_check_room_refill()
	_update_ui_no_health()



func _get_current_floor() -> int:
	if GameData.current_mode != GameData.GameMode.HARD:
		return 1
	
	var cards_dealt = TOTAL_HARD_CARDS - deck.size()
	
	if cards_dealt <= FLOOR_1_CARDS:
		return 1
	elif cards_dealt <= FLOOR_1_CARDS + FLOOR_2_CARDS:
		return 2
	else:
		return 3

func _show_zero_damage_popup(position: Vector2) -> void:
	var popup = Label.new()
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup.position = Vector2(position.x - 75, position.y - 60)
	popup.size = Vector2(150, 40)
	popup.add_theme_font_size_override("font_size", 24)
	popup.add_theme_font_override("font", balatro_font)
	popup.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	popup.z_index = 200
	popup.modulate = Color(1, 1, 1, 0)
	popup.scale = Vector2(0.5, 0.5)
	popup.text = "0!"
	add_child(popup)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, 0.1)
	tween.tween_property(popup, "scale", Vector2(1.2, 1.2), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(popup, "position:y", position.y - 110, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.chain().tween_property(popup, "scale", Vector2(1.0, 1.0), 0.1)
	
	var fade_timer = get_tree().create_timer(1.0)
	fade_timer.timeout.connect(func():
		var fade_tween = create_tween()
		fade_tween.tween_property(popup, "modulate:a", 0.0, 0.2)
		fade_tween.tween_property(popup, "position:y", popup.position.y - 30, 0.2)
		fade_tween.tween_callback(popup.queue_free)
	)

func _destroy_special_weapon() -> void:
	print("Special weapon destroyed!")
	_add_dialogue_orange("Your special weapon shatters from overuse!")
	
	# Play break sound
	SoundManager.play("glass_break", -3.0)
	
	# Clear special weapon data
	special_weapon_data = {}
	special_weapon_damage_taken = 0
	special_weapon_crafted = false
	special_weapon_used_this_room = false
	
	# Hide the special weapon icon
	if special_weapon_icon and is_instance_valid(special_weapon_icon):
		special_weapon_icon.visible = false
	
	# Clear the label
	if special_weapon_label_node and is_instance_valid(special_weapon_label_node):
		special_weapon_label_node.text = "Special\nWeapon"
	
	# Clear the recharge label
	if special_weapon_recharge_label and is_instance_valid(special_weapon_recharge_label):
		special_weapon_recharge_label.text = ""
	
	# Reset slot visual
	if special_weapon_slot_bg and is_instance_valid(special_weapon_slot_bg):
		special_weapon_slot_bg.color = Color(0.12, 0.12, 0.15, 0.9)
	
	_update_special_weapon_slot_ui()

func _add_card_to_special_slots(card: Node) -> void:
	# OLD SYSTEM - REMOVED
	pass

func _sell_card(card: Node) -> void:
	# NO SELLING CHALLENGE
	if GameData.active_challenge == GameData.Challenge.NO_SELLING:
		_complete_typing_instantly()
		_add_dialogue("You cannot sell items during this challenge!")
		_add_dialogue("")
		card.global_position = card.original_position
		return
	_complete_typing_instantly()
	SoundManager.play("buy_sell", -3.0)
	
	var sell_value = card.value
	_add_dialogue("You sell a card for " + str(sell_value) + " coins!")
	_add_dialogue("")
	
	var card_pos = card.global_position
	
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	card.queue_free()
	
	_spawn_coins_from_sale(card_pos, sell_value)
	
	_mark_interaction()
	_update_card_slots()
	
	if not using_bought_cards:
		_check_room_refill()
	
	_update_ui()

func _on_sell_dissolve_complete(card: Node, pos: Vector2, value: int) -> void:
	if card.dissolve_complete.is_connected(_on_sell_dissolve_complete):
		card.dissolve_complete.disconnect(_on_sell_dissolve_complete)
	card.queue_free()
	_spawn_coins_from_sale(pos, value)

func _equip_joker(card: Node) -> void:
	_complete_typing_instantly()
	
	SoundManager.play("slot_card", -3.0)
	
	var joker_type = _get_joker_type(card)
	var new_joker_id = card.get_instance_id()
	var is_new_joker = (joker_instance_id != new_joker_id)
	
	if equipped_joker and is_instance_valid(equipped_joker):
		equipped_joker.queue_free()
		equipped_joker = null
	
	# Clear old badge
	if armorer_badge and is_instance_valid(armorer_badge):
		armorer_badge.queue_free()
		armorer_badge = null
	
	if is_new_joker:
		joker_shop_inventory.clear()
		joker_has_shop = false
		joker_instance_id = new_joker_id
		shop_reroll_cost = shop_reroll_base_cost
		armorer_equipped = (joker_type == "armorer")
	else:
		armorer_equipped = (joker_type == "armorer")
	
	room_cards.erase(card)
	card.is_in_room = false
	card.card_picked_up.disconnect(_on_card_picked_up)
	card.card_released.disconnect(_on_card_released)
	
	card.global_position = joker_slot.global_position
	card.base_scale = Vector2(0.75, 0.75)
	card.scale = card.base_scale
	card.z_index = 6
	equipped_joker = card
	
	if joker_slot_sprite:
		joker_slot_sprite.visible = false
	
	if joker_type == "armorer":
		_add_dialogue("The Armorer takes their place!")
		_add_dialogue("Click the Armorer to open the Armory.")
		# Delay badge until joker settles
		get_tree().create_timer(0.3).timeout.connect(_update_armorer_badge)
	else:
		_add_dialogue("The Trader Joker takes their place!")
		_add_dialogue("Click the Joker to open their shop.")
	
	_add_dialogue("")
	
	rooms_since_joker_discarded = 0
	
	_mark_interaction()
	_update_card_slots()
	
	if not using_bought_cards:
		_check_room_refill()
	
	_update_ui()



func _on_joker_slot_clicked(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if equipped_joker and not shop_active and not armory_active:
				if armorer_equipped:
					_open_armory()
				else:
					_open_trader_shop()


# ============================================
# FIX 1: Filter jokers from armory discard fan
# Replace _update_armory_discard_fan()
# ============================================

func _update_armory_discard_fan() -> void:
	for card_node in armory_discard_cards:
		if is_instance_valid(card_node):
			card_node.queue_free()
	armory_discard_cards.clear()
	armory_hovered_card_index = -1
	
	if armory_discard_container:
		var old_area = armory_discard_container.get_node_or_null("FanCollisionArea")
		if old_area:
			old_area.queue_free()
	
	# Get valid (non-joker) cards from data
	var valid_indices = []
	for i in range(discard_pile_data.size()):
		var card_data = discard_pile_data[i]
		if card_data.suit != "joker":
			valid_indices.append(i)
	
	if valid_indices.size() == 0:
		armory_shown_card_indices.clear()
		_update_armory_reroll_button()
		return
	
	if armory_shown_card_indices.size() == 0:
		_select_random_armory_cards(valid_indices)
	else:
		var still_valid = []
		for idx in armory_shown_card_indices:
			if idx < discard_pile_data.size() and discard_pile_data[idx].suit != "joker":
				still_valid.append(idx)
		armory_shown_card_indices = still_valid
	
	if armory_shown_card_indices.size() == 0:
		_update_armory_reroll_button()
		return
	
	var armory_center_x = screen_size.x / 2.0
	var fan_y = screen_size.y - 120
	var card_spacing = 90
	var cards_to_show = armory_shown_card_indices.size()
	var total_width = (cards_to_show - 1) * card_spacing
	var fan_start_x = armory_center_x - total_width / 2.0
	
	armory_discard_container.set_meta("fan_start_x", fan_start_x)
	armory_discard_container.set_meta("card_spacing", card_spacing)
	armory_discard_container.set_meta("card_count", cards_to_show)
	armory_discard_container.set_meta("fan_y", fan_y)
	
	for i in range(cards_to_show):
		var discard_idx = armory_shown_card_indices[i]
		var card_data = discard_pile_data[discard_idx]
		var card_x = fan_start_x + i * card_spacing
		
		var card_container = Node2D.new()
		card_container.position = Vector2(card_x, fan_y)
		card_container.z_index = i
		card_container.set_meta("card_data", card_data)
		card_container.set_meta("index", i)
		card_container.set_meta("discard_index", discard_idx)
		card_container.set_meta("base_y", fan_y)
		
		var shadow = Sprite2D.new()
		shadow.texture = load(CARD_PATH + _get_card_name_from_data(card_data))
		shadow.modulate = Color(0, 0, 0, 0.4)
		shadow.position = Vector2(4, 4)
		shadow.scale = Vector2(1.8, 1.8)
		card_container.add_child(shadow)
		
		var sprite = Sprite2D.new()
		sprite.texture = load(CARD_PATH + _get_card_name_from_data(card_data))
		sprite.scale = Vector2(1.8, 1.8)
		card_container.add_child(sprite)
		
		armory_discard_container.add_child(card_container)
		armory_discard_cards.append(card_container)
	
	# Create collision area for fan
	var card_width = 70 * 1.8
	var collision_width = total_width + card_width + 60
	
	var fan_area = Area2D.new()
	fan_area.name = "FanCollisionArea"
	fan_area.position = Vector2(armory_center_x, fan_y)
	fan_area.z_index = 50
	
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(collision_width, 140)
	collision.shape = shape
	fan_area.add_child(collision)
	
	fan_area.mouse_entered.connect(_on_armory_fan_area_entered)
	fan_area.mouse_exited.connect(_on_armory_fan_area_exited)
	fan_area.input_event.connect(_on_armory_fan_area_input)
	
	armory_discard_container.add_child(fan_area)
	
	_update_armory_reroll_button()


func _select_random_armory_cards(valid_indices: Array) -> void:
	armory_shown_card_indices.clear()
	
	if valid_indices.size() == 0:
		return
	
	# Shuffle and pick up to 12
	var shuffled = valid_indices.duplicate()
	shuffled.shuffle()
	
	var count = mini(shuffled.size(), ARMORY_MAX_CARDS)
	for i in range(count):
		armory_shown_card_indices.append(shuffled[i])
	
	# Sort by index so display order is consistent
	armory_shown_card_indices.sort()

func _update_armory_reroll_button() -> void:
	if not armory_reroll_button or not is_instance_valid(armory_reroll_button):
		return
	
	# THE MERCHANT CHALLENGE - Hide reroll button entirely
	if _is_reroll_blocked_by_merchant():
		armory_reroll_button.visible = false
		return
	
	# Count valid cards in discard data
	var valid_count = 0
	for card_data in discard_pile_data:
		if card_data.suit != "joker":
			valid_count += 1
	
	if valid_count > armory_shown_card_indices.size():
		armory_reroll_button.visible = true
		armory_reroll_button.text = "Reroll (" + str(ARMORY_REROLL_COST) + "c)"
		armory_reroll_button.disabled = coins < ARMORY_REROLL_COST
	else:
		armory_reroll_button.visible = false



func _update_armory_coin_label() -> void:
	if armory_container:
		var armory_coin_label = armory_container.get_node_or_null("ArmoryCoinLabel")
		if armory_coin_label:
			armory_coin_label.text = str(coins)
	


func _reroll_armory_cards() -> void:
	# THE MERCHANT CHALLENGE - No rerolls
	if _is_reroll_blocked_by_merchant():
		_add_dialogue("The Merchant's deal forbids rerolls!")
		return
	
	if coins < ARMORY_REROLL_COST:
		_add_dialogue("Not enough coins to reroll!")
		return
	
	var valid_indices = []
	for i in range(discard_pile_data.size()):
		var card_data = discard_pile_data[i]
		if card_data.suit != "joker":
			valid_indices.append(i)
	
	if valid_indices.size() == 0:
		_add_dialogue("No cards to show!")
		return
	
	var reroll_pos = armory_reroll_button.position + armory_reroll_button.size / 2.0
	_animate_coins_to_armory(reroll_pos, ARMORY_REROLL_COST)
	
	_select_random_armory_cards(valid_indices)
	_update_armory_discard_fan()
	
	_add_dialogue("The Armorer shuffles through the pile...")


func _animate_coins_to_armory(target_pos: Vector2, amount: int) -> void:
	var coins_to_remove = mini(amount, coin_nodes.size())
	
	for i in range(coins_to_remove):
		var delay = i * 0.08
		var timer = get_tree().create_timer(delay)
		timer.timeout.connect(func():
			if coin_nodes.size() > 0:
				var coin = coin_nodes.pop_back()
				if is_instance_valid(coin):
					var tween = create_tween()
					tween.tween_property(coin, "position", target_pos, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
					tween.tween_property(coin, "scale", Vector2(0.1, 0.1), 0.1)
					tween.tween_callback(func():
						SoundManager.play("blop", -3.0)
						coin.queue_free()
					)
		)
	
	var final_timer = get_tree().create_timer(coins_to_remove * 0.08 + 0.3)
	final_timer.timeout.connect(func():
		coins -= amount
		coins = max(0, coins)
		_update_coin_label()
		_update_armory_coin_label()
		_update_armory_reroll_button()
	)


func _on_armory_fan_area_entered() -> void:
	armory_fan_mouse_inside = true

func _on_armory_fan_area_exited() -> void:
	armory_fan_mouse_inside = false
	# Unhover any hovered card
	if armory_hovered_card_index != -1:
		_force_unhover_armory_card(armory_hovered_card_index)
		armory_hovered_card_index = -1


func _on_armory_fan_area_input(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if armory_dragging_card:
		return
	
	var mouse_pos = get_global_mouse_position()
	var card_index = _get_armory_fan_card_at_position(mouse_pos)
	
	if event is InputEventMouseMotion:
		if card_index != armory_hovered_card_index:
			if armory_hovered_card_index != -1:
				_force_unhover_armory_card(armory_hovered_card_index)
			if card_index != -1:
				_apply_armory_card_hover(card_index)
			armory_hovered_card_index = card_index
	
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if card_index >= 0 and card_index < armory_discard_cards.size():
				var card = armory_discard_cards[card_index]
				if is_instance_valid(card):
					var card_data = card.get_meta("card_data")
					var discard_idx = card.get_meta("discard_index")
					card_data["discard_index"] = discard_idx
					_start_armory_card_drag(card_index, card_data)

func _get_armory_fan_card_at_position_in_row(mouse_pos: Vector2, row: int) -> int:
	if not armory_discard_container:
		return -1
	
	var row_data_array = armory_discard_container.get_meta("row_data")
	if row < 0 or row >= row_data_array.size():
		return -1
	
	var row_data = row_data_array[row]
	var start_x = row_data.start_x
	var spacing = row_data.spacing
	var card_count = row_data.card_count
	var first_index = row_data.first_card_index
	
	if card_count == 1:
		return first_index
	
	# Simple position-based detection
	var relative_x = mouse_pos.x - start_x
	var local_index = int(round(relative_x / spacing))
	local_index = clampi(local_index, 0, card_count - 1)
	
	return first_index + local_index


func _get_armory_fan_card_at_position(mouse_pos: Vector2) -> int:
	if not armory_discard_container or armory_discard_cards.size() == 0:
		return -1
	
	var fan_start_x = armory_discard_container.get_meta("fan_start_x")
	var card_spacing = armory_discard_container.get_meta("card_spacing")
	var card_count = armory_discard_container.get_meta("card_count")
	var fan_y = armory_discard_container.get_meta("fan_y")
	
	# Check vertical bounds
	if abs(mouse_pos.y - fan_y) > 80:
		return -1
	
	if card_count == 1:
		return 0
	
	# Simple position-based detection
	var relative_x = mouse_pos.x - fan_start_x
	var local_index = int(round(relative_x / card_spacing))
	return clampi(local_index, 0, card_count - 1)


func _apply_armory_card_hover(index: int) -> void:
	if index >= 0 and index < armory_discard_cards.size():
		var card = armory_discard_cards[index]
		if is_instance_valid(card):
			var base_y = card.get_meta("base_y")
			card.position.y = base_y - 30
			card.z_index = 200


func _open_armory() -> void:
	print("=== OPENING ARMORY ===")
	
	# Destroy badge immediately
	if armorer_badge and is_instance_valid(armorer_badge):
		armorer_badge.queue_free()
		armorer_badge = null
	
	if discard_pile_data.size() == 0:
		_add_dialogue("The Armory needs discarded cards to work with!")
		_add_dialogue("Defeat some monsters first.")
		return
	
	if armory_transitioning:
		return
	
	armory_shown_card_indices.clear()
	
	_add_dialogue("The Armorer opens their forge...")
	_add_dialogue("")
	
	var elements = _collect_game_elements_for_void()
	void_element_data.clear()
	
	for node in elements:
		void_element_data.append({
			"node": node,
			"original_pos": node.position,
			"original_scale": node.scale,
			"original_rotation": node.rotation
		})
	
	armory_transitioning = true
	
	var duration = 0.35
	
	for data in void_element_data:
		var node = data.node
		var delay = randf() * 0.08
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(node, "position", center, duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(node, "scale", Vector2(0.1, 0.1), duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(node, "rotation", node.rotation + randf_range(-0.5, 0.5), duration).set_delay(delay)
		tween.tween_property(node, "modulate:a", 0.0, duration * 0.7).set_delay(delay + duration * 0.3)
	
	var final_tween = create_tween()
	final_tween.tween_interval(duration + 0.15)
	final_tween.tween_callback(_finish_open_armory)

func _finish_open_armory() -> void:
	# Hide all elements
	for data in void_element_data:
		if is_instance_valid(data.node):
			data.node.visible = false
	
	# Hide labels and other UI
	if deck_count_label:
		deck_count_label.visible = false
	if discard_label:
		discard_label.visible = false
	if discard_count_label:
		discard_count_label.visible = false
	if discard_area:
		discard_area.set_deferred("monitorable", false)
		discard_area.set_deferred("monitoring", false)
	if weapon_label:
		weapon_label.visible = false
	if health_label:
		health_label.visible = false
	if buy_label:
		buy_label.visible = false
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.visible = false
	if hand_label:
		hand_label.visible = false
	if joker_slot:
		joker_slot.visible = false
	if joker_label:
		joker_label.visible = false
	if special_weapon_slot:
		special_weapon_slot.visible = false
	if special_weapon_slot_bg:
		special_weapon_slot_bg.visible = false
	if special_weapon_label_node:
		special_weapon_label_node.visible = false
	if special_weapon_recharge_label:
		special_weapon_recharge_label.visible = false
	var special_border = get_node_or_null("SpecialWeaponBorder")
	if special_border:
		special_border.visible = false
	if new_room_button:
		new_room_button.visible = false
	if sell_slot:
		sell_slot.visible = false
	if sell_label:
		sell_label.visible = false
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.visible = false
	if item_container:
		item_container.visible = false
	if room_label:
		room_label.visible = false
	if bought_cards_label:
		bought_cards_label.visible = false
	
	# Hide last_discard_card if it exists
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.visible = false
	
	armory_active = true
	armory_transitioning = false
	
	_create_armory_ui()
	_update_armory_discard_fan()


func _hide_elements_for_armory() -> void:
	# Your existing hide code goes here - copy from your current _open_armory
	# Everything after "armory_active = true" that hides elements
	pass  # Remove this and paste your hide code

# ============================================
# FIX 3: Complete _open_armory() - hide MORE stuff
# Replace _open_armory()
# ============================================
func _hide_game_elements_for_armory() -> void:
	# Hide all game elements (they're already invisible from the void transition,
	# but we set visible = false to be safe)
	if deck_sprite:
		deck_sprite.visible = false
	if deck_shadow:
		deck_shadow.visible = false
	if deck_count_label:
		deck_count_label.visible = false
	
	for card in deck_visual_cards:
		if is_instance_valid(card):
			card.visible = false
	
	for card in discard_pile_cards:
		if is_instance_valid(card):
			card.visible = false
	
	if discard_label:
		discard_label.visible = false
	if discard_area:
		discard_area.set_deferred("monitorable", false)
		discard_area.set_deferred("monitoring", false)
	
	for card in room_cards:
		if is_instance_valid(card):
			card.visible = false
	
	for item_node in room_item_nodes:
		if is_instance_valid(item_node):
			item_node.visible = false
	
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.visible = false
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.visible = false
	if weapon_slot:
		weapon_slot.visible = false
	if weapon_label:
		weapon_label.visible = false
	
	if health_icon:
		health_icon.visible = false
	if health_label:
		health_label.visible = false
	
	if buy_slot:
		buy_slot.visible = false
	if buy_label:
		buy_label.visible = false
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.visible = false
	
	if hand_slot:
		hand_slot.visible = false
	if hand_label:
		hand_label.visible = false
	
	if equipped_joker and is_instance_valid(equipped_joker):
		equipped_joker.visible = false
	if joker_slot:
		joker_slot.visible = false
	if joker_slot_sprite:
		joker_slot_sprite.visible = false
	if joker_label:
		joker_label.visible = false
	
	if special_weapon_slot:
		special_weapon_slot.visible = false
	if special_weapon_icon:
		special_weapon_icon.visible = false
	if special_weapon_slot_bg:
		special_weapon_slot_bg.visible = false
	if special_weapon_label_node:
		special_weapon_label_node.visible = false
	if special_weapon_recharge_label:
		special_weapon_recharge_label.visible = false
	var special_border = get_node_or_null("SpecialWeaponBorder")
	if special_border:
		special_border.visible = false
	
	if new_room_button:
		new_room_button.visible = false
	
	if sell_slot:
		sell_slot.visible = false
	if sell_label:
		sell_label.visible = false
	if sell_slot_sprite:
		sell_slot_sprite.visible = false
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.visible = false
	
	if item_container:
		item_container.visible = false
	

	
	if room_label:
		room_label.visible = false
	
	if bought_cards_deck_sprite:
		bought_cards_deck_sprite.visible = false
	if bought_cards_deck_shadow:
		bought_cards_deck_shadow.visible = false
	if bought_cards_label:
		bought_cards_label.visible = false

func _animate_armory_in() -> void:
	# Animate armory UI expanding from center
	if not armory_container:
		return
	
	# Set initial state - everything at center, scaled down
	for child in armory_container.get_children():
		child.modulate.a = 0.0
	
	_update_armory_discard_fan()
	
	# Fade in armory elements
	var delay = 0.0
	for child in armory_container.get_children():
		var tween = create_tween()
		tween.tween_property(child, "modulate:a", 1.0, 0.3).set_delay(delay)
		delay += 0.03

func _create_armory_ui() -> void:
	armory_container = Node2D.new()
	armory_container.z_index = 100
	add_child(armory_container)
	
	var center_x = screen_size.x / 2.0
	var center_y = screen_size.y / 2.0
	
	# === TITLE ===
	var title = Label.new()
	title.name = "ArmoryTitle"
	title.text = "THE ARMORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(400, 40)
	title.position = Vector2(center_x - 200, 15)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	armory_container.add_child(title)
	
	# === INSTRUCTIONS ===
	var instructions = Label.new()
	instructions.name = "ArmoryInstructions"
	instructions.text = "Drag cards to slots to form a poker hand"
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.size = Vector2(500, 25)
	instructions.position = Vector2(center_x - 250, 50)
	instructions.add_theme_font_size_override("font_size", 11)
	instructions.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	instructions.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	armory_container.add_child(instructions)
	
	# === SLOT DIMENSIONS ===
	var slot_width = 95
	var slot_height = 130
	var slot_spacing = 110
	var border_thickness = 3
	var slots_y = center_y - 20
	
	# Total width of all 5 slots
	var total_slots_width = slot_spacing * 4  # 4 gaps between 5 slots
	var slots_start_x = center_x - total_slots_width / 2.0
	
	# === BOX AROUND SLOTS ===
	var box_padding = 25
	var box_width = total_slots_width + slot_width + box_padding * 2
	var box_height = slot_height + 110
	var box_x = center_x - box_width / 2.0
	var box_y = slots_y - slot_height / 2.0 - box_padding
	
	# Box border (behind)
	var box_border = ColorRect.new()
	box_border.position = Vector2(box_x - 3, box_y - 3)
	box_border.size = Vector2(box_width + 6, box_height + 6)
	box_border.color = Color(0.3, 0.25, 0.15, 0.9)
	box_border.z_index = -1
	armory_container.add_child(box_border)
	
	# Box background
	var bg_box = ColorRect.new()
	bg_box.position = Vector2(box_x, box_y)
	bg_box.size = Vector2(box_width, box_height)
	bg_box.color = Color(0.08, 0.08, 0.1, 0.95)
	armory_container.add_child(bg_box)
	
	# === CREATE 5 SLOTS ===
	armory_slots.clear()
	armory_slot_cards = [null, null, null, null, null]
	armory_slot_sprites = [null, null, null, null, null]
	armory_slot_click_areas = []
	
	for i in range(5):
		var slot_x = slots_start_x + (i * slot_spacing)
		var slot_pos = Vector2(slot_x, slots_y)
		
		# Slot border
		var slot_border = ColorRect.new()
		slot_border.position = Vector2(slot_pos.x - (slot_width + border_thickness * 2) / 2.0, slot_pos.y - (slot_height + border_thickness * 2) / 2.0)
		slot_border.size = Vector2(slot_width + border_thickness * 2, slot_height + border_thickness * 2)
		slot_border.color = Color(0.4, 0.35, 0.2, 0.9)
		armory_container.add_child(slot_border)
		
		# Slot background
		var slot_bg = ColorRect.new()
		slot_bg.position = Vector2(slot_pos.x - slot_width / 2.0, slot_pos.y - slot_height / 2.0)
		slot_bg.size = Vector2(slot_width, slot_height)
		slot_bg.color = Color(0.15, 0.15, 0.18, 0.9)
		armory_container.add_child(slot_bg)
		
		# Click area for slot
		var slot_area = Area2D.new()
		slot_area.name = "ArmorySlot" + str(i)
		slot_area.position = slot_pos
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(slot_width, slot_height)
		collision.shape = shape
		slot_area.add_child(collision)
		slot_area.input_event.connect(_on_armory_slot_clicked.bind(i))
		armory_container.add_child(slot_area)
		
		armory_slots.append({"area": slot_area, "bg": slot_bg, "border": slot_border, "position": slot_pos})
	
	# === HAND TYPE LABEL (below slots) ===
	var label_y = slots_y + slot_height / 2.0 + 15
	var armory_hand_label = Label.new()
	armory_hand_label.name = "ArmoryHandLabel"
	armory_hand_label.text = "Add cards to craft a weapon"
	armory_hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armory_hand_label.size = Vector2(box_width, 30)
	armory_hand_label.position = Vector2(box_x, label_y)
	armory_hand_label.add_theme_font_size_override("font_size", 14)
	armory_hand_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armory_hand_label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.3))
	armory_container.add_child(armory_hand_label)
	
		# === CRAFT & LEAVE BUTTONS (side by side at bottom of box) ===
	var craft_button_width = 110
	var leave_button_width = 130
	var button_height = 35
	var button_gap = 80
	var buttons_y = box_y + box_height - button_height - 12
	var total_buttons_width = craft_button_width + leave_button_width + button_gap
	var buttons_start_x = (screen_size.x - total_buttons_width) / 2.0

	# Craft button (left)
	armory_craft_button = Button.new()
	armory_craft_button.text = "Craft (10c)"
	armory_craft_button.custom_minimum_size = Vector2(craft_button_width, button_height)
	armory_craft_button.size = Vector2(craft_button_width, button_height)
	armory_craft_button.position = Vector2(buttons_start_x, buttons_y)
	armory_craft_button.add_theme_font_size_override("font_size", 14)
	armory_craft_button.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armory_craft_button.pressed.connect(_on_armory_craft_pressed)
	armory_craft_button.disabled = true
	armory_craft_button.modulate = Color(0.5, 0.5, 0.5)
	armory_container.add_child(armory_craft_button)

	# Leave Armory button (right)
	armory_close_button = Button.new()
	armory_close_button.text = "Leave Armory"
	armory_close_button.custom_minimum_size = Vector2(leave_button_width, button_height)
	armory_close_button.size = Vector2(leave_button_width, button_height)
	armory_close_button.position = Vector2(buttons_start_x + craft_button_width + button_gap, buttons_y)
	armory_close_button.add_theme_font_size_override("font_size", 12)
	armory_close_button.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armory_close_button.pressed.connect(_close_armory)
	armory_container.add_child(armory_close_button)
	
	## === REROLL AND SORT BUTTONS ===
	var reroll_button_width = 130
	var sort_button_width = 80

	# Sort button (centered, right below crafting box and above cards)
	armory_sort_button = Button.new()
	armory_sort_button.text = "Sort"
	armory_sort_button.size = Vector2(sort_button_width, button_height)
	armory_sort_button.position = Vector2((screen_size.x - sort_button_width) / 2.0, box_y + box_height + 15)
	armory_sort_button.add_theme_font_size_override("font_size", 12)
	armory_sort_button.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armory_sort_button.pressed.connect(_on_armory_sort_pressed)
	armory_container.add_child(armory_sort_button)

		# Reroll button (centered at bottom of screen, below cards)
	
	armory_reroll_button = Button.new()
	armory_reroll_button.text = "Reroll (5c)"
	armory_reroll_button.size = Vector2(reroll_button_width, button_height)
	armory_reroll_button.position = Vector2((screen_size.x - reroll_button_width) / 2.0, screen_size.y - 45)
	armory_reroll_button.add_theme_font_size_override("font_size", 12)
	armory_reroll_button.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armory_reroll_button.pressed.connect(_reroll_armory_cards)
	armory_container.add_child(armory_reroll_button)

	# Reset sort mode when opening armory
	armory_sort_mode = 0

	
	# === DISCARD FAN CONTAINER ===
	armory_discard_container = Node2D.new()
	armory_discard_container.z_index = 5
	armory_container.add_child(armory_discard_container)
	
	# === COIN DISPLAY (top right) ===
	var coin_display_x = screen_size.x - 100
	var coin_display_y = 20
	
	var coin_icon = Sprite2D.new()
	coin_icon.name = "ArmoryCoinIcon"
	coin_icon.texture = load("res://coins/coin.png")
	coin_icon.position = Vector2(coin_display_x - 30, coin_display_y + 15)
	coin_icon.scale = Vector2(1.2, 1.2)
	armory_container.add_child(coin_icon)
	
	var armory_coin_label = Label.new()
	armory_coin_label.name = "ArmoryCoinLabel"
	armory_coin_label.text = str(coins)
	armory_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	armory_coin_label.position = Vector2(coin_display_x - 10, coin_display_y)
	armory_coin_label.size = Vector2(80, 30)
	armory_coin_label.add_theme_font_size_override("font_size", 20)
	armory_coin_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armory_coin_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	armory_container.add_child(armory_coin_label)
	
	_update_armory_reroll_button()

# ============================================
# CRAFT SPECIAL WEAPON
# ============================================

func _on_armory_craft_pressed() -> void:
	var hand = _detect_armory_poker_hand()
	
	if not hand.valid:
		_add_dialogue("You need at least one card to craft!")
		return
	
	if coins < armory_craft_cost:
		_add_dialogue("Not enough coins! Need 10 coins.")
		return
	
	# Play craft weapon sound
	SoundManager.play("craft_weapon", -3.0)
	
	# Animate coins flying away BEFORE deducting
	_animate_coins_to_position(center, armory_craft_cost)
	
	# Deduct coins
	coins -= armory_craft_cost
	_update_coin_label()
	
	# Create the special weapon
	special_weapon_data = {
		"type": hand.type,
		"base_value": hand.value,
		"bonus_value": 0
	}
	special_weapon_damage_taken = 0
	special_weapon_used_this_room = false

	# Show the icon
	if special_weapon_icon:
		special_weapon_icon.visible = true

	_update_special_weapon_slot_ui()
	print("Crafted special weapon: ", special_weapon_data)
	print("special_weapon_icon: ", special_weapon_icon)
	_add_dialogue("You forged a " + hand.type + " weapon!")
	_add_dialogue_orange("Base power: " + str(hand.value))
	_add_dialogue("")
	
	# Clear the armory slots (cards are consumed)
	for i in range(5):
		if armory_slot_sprites[i]:
			armory_slot_sprites[i].queue_free()
			armory_slot_sprites[i] = null
		armory_slot_cards[i] = null
	
	_update_armory_ui()
	_update_special_weapon_slot_ui()
	
	# DESTROY THE ARMORER JOKER
	if equipped_joker and is_instance_valid(equipped_joker):
		equipped_joker.queue_free()
		equipped_joker = null
		armorer_equipped = false
		
		if joker_slot_sprite:
			joker_slot_sprite.visible = true
		
		_add_dialogue("The Armorer vanishes into the shadows...")
		_add_dialogue("")
	
	# Reset joker tracking
	joker_instance_id = -1
	joker_has_shop = false
	joker_shop_inventory.clear()
	rooms_since_joker_discarded = 0
	
	# Close armory after crafting
	await get_tree().create_timer(0.5).timeout
	_close_armory()



func _close_armory() -> void:
	if armory_transitioning:
		return
	
	# Destroy badge FIRST before anything else
	if armorer_badge and is_instance_valid(armorer_badge):
		armorer_badge.queue_free()
		armorer_badge = null
	
	SoundManager.play("leave_button", -3.0)
	
	armory_transitioning = true
	armory_shown_card_indices.clear()
	armory_reroll_button = null
	
	# Return any cards still in slots back to discard pile data
	for i in range(5):
		if armory_slot_cards[i] != null:
			var card_data = armory_slot_cards[i]
			discard_pile_data.append({
				"suit": card_data.suit,
				"value": int(card_data.value)
			})
	
	# Fade out armory UI
	var duration = 0.3
	
	if armory_container:
		for child in armory_container.get_children():
			var tween = create_tween()
			tween.tween_property(child, "modulate:a", 0.0, duration)
	
	for card in armory_discard_cards:
		if is_instance_valid(card):
			var tween = create_tween()
			tween.set_parallel(true)
			tween.tween_property(card, "position", center, duration).set_ease(Tween.EASE_IN)
			tween.tween_property(card, "scale", Vector2(0.01, 0.01), duration).set_ease(Tween.EASE_IN)
			tween.tween_property(card, "modulate:a", 0.0, duration)
	
	# Wait for fade out, then clean up and restore
	var cleanup_tween = create_tween()
	cleanup_tween.tween_interval(duration + 0.1)
	cleanup_tween.tween_callback(_finish_close_armory)


func _finish_close_armory() -> void:
	# Free armory UI
	if armory_container:
		armory_container.queue_free()
		armory_container = null
	
	# Clear references
	armory_discard_container = null
	armory_discard_cards.clear()
	armory_slots.clear()
	armory_slot_cards = [null, null, null, null, null]
	armory_slot_sprites = [null, null, null, null, null]
	armory_slot_click_areas = []
	armory_craft_button = null
	armory_close_button = null
	armory_reroll_button = null
	armory_sort_button = null
	armory_sort_mode = 0
	armory_slot_dragging = false
	armory_slot_drag_index = -1
	
	armory_active = false
	
	_restore_game_elements_from_armory()
	
	var duration = 0.35
	
	# Store joker's final position BEFORE animation
	var joker_final_pos = Vector2.ZERO
	
	for data in void_element_data:
		var node = data.node
		if not is_instance_valid(node):
			continue
		
		# Store joker's target position
		if node == equipped_joker:
			joker_final_pos = data.original_pos
		
		# SKIP joker_slot_sprite if we have an equipped joker
		if node == joker_slot_sprite and equipped_joker and is_instance_valid(equipped_joker):
			node.visible = false
			continue
		
		node.position = center
		node.scale = Vector2(0.1, 0.1)
		node.modulate.a = 0.0
		node.visible = true
		
		var delay = randf() * 0.08
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(node, "position", data.original_pos, duration).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(node, "scale", data.original_scale, duration).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(node, "rotation", data.original_rotation, duration).set_delay(delay)
		tween.tween_property(node, "modulate:a", 1.0, duration * 0.4).set_delay(delay)
	
	# Store position for callback
	var final_joker_pos = joker_final_pos
	
	var final_tween = create_tween()
	final_tween.tween_interval(duration + 0.15)
	final_tween.tween_callback(func():
		armory_transitioning = false
		void_element_data.clear()
		_add_dialogue("You leave the Armory.")
		# Create badge AFTER animation using stored position
		if armorer_equipped and final_joker_pos != Vector2.ZERO:
			_create_armorer_badge_at_position(final_joker_pos)
	)



func _restore_game_elements_from_armory() -> void:
	if deck_sprite:
		deck_sprite.visible = true
	if deck_shadow:
		deck_shadow.visible = true
	if deck_count_label:
		deck_count_label.visible = true
	
	for card in deck_visual_cards:
		if is_instance_valid(card):
			card.visible = true
	
	# DON'T show discard pile
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.visible = false
	
	if discard_label:
		discard_label.visible = false
	
	if discard_area:
		discard_area.set_deferred("monitorable", true)
		discard_area.set_deferred("monitoring", true)
	
	for card in room_cards:
		if is_instance_valid(card):
			card.visible = true
	
	for item_node in room_item_nodes:
		if is_instance_valid(item_node):
			item_node.visible = true
	
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.visible = true
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.visible = true
	if weapon_slot:
		weapon_slot.visible = true
	if weapon_label:
		weapon_label.visible = true
	
	if health_icon:
		health_icon.visible = true
	if health_label:
		health_label.visible = true
	
	if buy_slot:
		buy_slot.visible = true
	if buy_label:
		buy_label.visible = true
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.visible = true
	
	if hand_slot:
		hand_slot.visible = true
	if hand_label:
		hand_label.visible = true
	
	if joker_slot:
		joker_slot.visible = true
	if joker_label:
		joker_label.visible = true
	
	# ONLY show joker_slot_sprite if NO equipped joker
	if joker_slot_sprite:
		joker_slot_sprite.visible = not (equipped_joker and is_instance_valid(equipped_joker))
	
	if equipped_joker and is_instance_valid(equipped_joker):
		equipped_joker.visible = true
	
	if sell_slot:
		sell_slot.visible = true
	if sell_label:
		sell_label.visible = true
	if sell_slot_sprite:
		sell_slot_sprite.visible = true
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.visible = true
	
	if special_weapon_slot:
		special_weapon_slot.visible = true
	if special_weapon_slot_bg:
		special_weapon_slot_bg.visible = true
	if special_weapon_label_node:
		special_weapon_label_node.visible = true
	if special_weapon_recharge_label:
		special_weapon_recharge_label.visible = true
	var special_border = get_node_or_null("SpecialWeaponBorder")
	if special_border:
		special_border.visible = true
	if special_weapon_icon:
		special_weapon_icon.visible = special_weapon_data.size() > 0
	
	if new_room_button:
		new_room_button.visible = true
	
	if item_container:
		item_container.visible = true
	
	if room_label:
		room_label.visible = true
	
	if bought_cards_label:
		bought_cards_label.visible = bought_cards_pile.size() > 0
	if bought_cards_deck_sprite:
		bought_cards_deck_sprite.visible = bought_cards_pile.size() > 0
	if bought_cards_deck_shadow:
		bought_cards_deck_shadow.visible = bought_cards_pile.size() > 0
	_update_armorer_badge()

func _animate_armory_out(on_complete: Callable) -> void:
	if not armory_container:
		on_complete.call()
		return
	
	armory_transitioning = true
	
	# Fade out and scale down armory elements toward center
	var duration = 0.3
	
	for child in armory_container.get_children():
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(child, "modulate:a", 0.0, duration)
	
	# Also animate armory discard cards
	for card in armory_discard_cards:
		if is_instance_valid(card):
			var tween = create_tween()
			tween.set_parallel(true)
			tween.tween_property(card, "position", center, duration).set_ease(Tween.EASE_IN)
			tween.tween_property(card, "scale", Vector2(0.01, 0.01), duration).set_ease(Tween.EASE_IN)
			tween.tween_property(card, "modulate:a", 0.0, duration)
	
	var final_tween = create_tween()
	final_tween.tween_interval(duration + 0.1)
	final_tween.tween_callback(on_complete)

# ============================================
# NEW SPECIAL WEAPON SLOT (replaces old 5-slot system)
# ============================================
func _get_special_weapon_slot_position() -> Vector2:
	return _get_bottom_slot_positions().special


func _create_special_weapon_slot() -> void:
	var pos = _get_special_weapon_slot_position()
	
	# Background
	special_weapon_slot_bg = ColorRect.new()
	special_weapon_slot_bg.position = Vector2(pos.x - 45, pos.y - 60)
	special_weapon_slot_bg.size = Vector2(90, 120)
	special_weapon_slot_bg.color = Color(0.12, 0.12, 0.15, 0.9)
	special_weapon_slot_bg.z_index = 5
	add_child(special_weapon_slot_bg)
	
	# Border
	var border = ColorRect.new()
	border.name = "SpecialWeaponBorder"
	border.position = Vector2(pos.x - 47, pos.y - 62)
	border.size = Vector2(94, 124)
	border.color = Color(0.4, 0.35, 0.2, 0.9)
	border.z_index = 4
	add_child(border)
	
	# Label ABOVE the slot
	special_weapon_label_node = Label.new()
	special_weapon_label_node.text = "Special\nWeapon"
	special_weapon_label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	special_weapon_label_node.position = Vector2(pos.x - 60, pos.y - 100)
	special_weapon_label_node.size = Vector2(120, 40)
	special_weapon_label_node.add_theme_font_size_override("font_size", 10)
	special_weapon_label_node.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	special_weapon_label_node.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	add_child(special_weapon_label_node)
	
	# Weapon icon (hidden until crafted)
	special_weapon_icon = Sprite2D.new()
	special_weapon_icon.texture = load("res://Items/SpecialWeapon.png")
	special_weapon_icon.position = pos
	special_weapon_icon.scale = Vector2(2, 2)
	special_weapon_icon.z_index = 6
	special_weapon_icon.visible = false
	add_child(special_weapon_icon)
	
	# Recharge/durability label BELOW the slot - CENTERED properly
	special_weapon_recharge_label = Label.new()
	special_weapon_recharge_label.text = ""
	special_weapon_recharge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	special_weapon_recharge_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	special_weapon_recharge_label.position = Vector2(pos.x - 60, pos.y + 65)
	special_weapon_recharge_label.size = Vector2(120, 60)
	special_weapon_recharge_label.add_theme_font_size_override("font_size", 9)
	special_weapon_recharge_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	special_weapon_recharge_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	add_child(special_weapon_recharge_label)
	
	# Click area
	special_weapon_slot = Area2D.new()
	special_weapon_slot.position = pos
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(90, 120)
	collision.shape = shape
	special_weapon_slot.add_child(collision)
	special_weapon_slot.input_event.connect(_on_special_weapon_slot_input)
	add_child(special_weapon_slot)


func _update_special_weapon_slot_ui() -> void:
	if not special_weapon_icon:
		return
	
	var has_weapon = special_weapon_data.size() > 0 and special_weapon_data.get("type", "") != ""
	special_weapon_icon.visible = has_weapon
	
	if has_weapon:
		var total_value = special_weapon_data.base_value + special_weapon_data.bonus_value
		var type_text = special_weapon_data.type
		var durability_left = SPECIAL_WEAPON_MAX_DURABILITY - special_weapon_damage_taken
		
		if special_weapon_used_this_room:
			special_weapon_slot_bg.color = Color(0.2, 0.15, 0.15, 0.9)
			special_weapon_recharge_label.text = type_text + "\nPower: " + str(total_value) + "\nUSED"
			special_weapon_recharge_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		else:
			special_weapon_slot_bg.color = Color(0.2, 0.25, 0.15, 0.9)
			special_weapon_recharge_label.text = type_text + "\nPower: " + str(total_value) + "\nHits: " + str(durability_left)
			# Color based on remaining hits
			if durability_left == 1:
				special_weapon_recharge_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
			elif durability_left == 2:
				special_weapon_recharge_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
			else:
				special_weapon_recharge_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	else:
		special_weapon_slot_bg.color = Color(0.12, 0.12, 0.15, 0.9)
		special_weapon_recharge_label.text = ""
		special_weapon_recharge_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))

func _on_special_weapon_slot_input(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	# This handles dropping weapon cards on the special weapon slot
	pass  # Actual drop logic is in _on_card_released


# ============================================
# SPECIAL WEAPON USAGE - Add to attack functions
# ============================================

func _use_special_weapon_on_monster(monster_card: Node) -> bool:
	if special_weapon_data.size() == 0:
		return false
	if special_weapon_used_this_room:
		_add_dialogue("Special weapon already used this room!")
		return false
	
	var weapon_power = special_weapon_data.base_value + special_weapon_data.bonus_value
	var monster_value = monster_card.value
	
	_complete_typing_instantly()
	SoundManager.play("monster", -3.0)
	
	_add_dialogue("You unleash your " + special_weapon_data.type + "!")
	
	var damage = max(0, monster_value - weapon_power)
	
	if damage > 0:
		player_health -= damage
		_apply_deck_of_thieves_penalty(damage) 
		if player_health <= 0:
			_check_phoenix_feather()
		_show_damage_popup(_get_special_weapon_slot_position(), damage)
		stats_damage_taken += damage
		_add_dialogue_orange("The monster fights back! You take " + str(damage) + " damage.")
		
		_special_weapon_take_damage()
	else:
		_show_zero_damage_popup(_get_special_weapon_slot_position())
		_add_dialogue("A clean hit! You take no damage.")
	
	stats_damage_dealt += monster_value
	stats_monsters_defeated += 1
	defeated_cards_data.append({"suit": monster_card.suit, "value": monster_card.value})
	
	special_weapon_used_this_room = true
	
	room_cards.erase(monster_card)
	monster_card.is_in_room = false
	if monster_card.card_picked_up.is_connected(_on_card_picked_up):
		monster_card.card_picked_up.disconnect(_on_card_picked_up)
	if monster_card.card_released.is_connected(_on_card_released):
		monster_card.card_released.disconnect(_on_card_released)
	
	monster_card.modulate = Color(1, 1, 1)
	monster_card.rotation = 0
	
	_add_to_discard_pile(monster_card)
	
	_update_special_weapon_slot_ui()
	_add_dialogue("")
	
	_mark_interaction()
	_update_card_slots()
	_check_room_refill()
	
	if damage > 0:
		_update_ui_no_health()
	else:
		_update_ui()
	
	return true



func _special_weapon_take_damage() -> void:
	special_weapon_damage_taken += 1
	print("Special weapon took damage: ", special_weapon_damage_taken, " / ", SPECIAL_WEAPON_MAX_DURABILITY)
	
	_update_special_weapon_slot_ui()
	
	# Check if weapon is destroyed
	if special_weapon_damage_taken >= SPECIAL_WEAPON_MAX_DURABILITY:
		_destroy_special_weapon()

func _add_weapon_to_special_slot(card: Node) -> void:
	if special_weapon_data.size() == 0 or special_weapon_data.get("type", "") == "":
		_add_dialogue("Craft a special weapon first!")
		card.global_position = card.original_position
		return
	
	# Add weapon value to special weapon
	special_weapon_data.bonus_value += card.value
	
	_complete_typing_instantly()
	_add_dialogue("You enhance your special weapon with a " + card.get_display_value() + "!")
	_add_dialogue_orange("Special weapon power increased to " + str(special_weapon_data.base_value + special_weapon_data.bonus_value) + "!")
	_add_dialogue("")
	
	# Remove the weapon card
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	card.queue_free()
	
	_mark_interaction()
	_update_special_weapon_slot_ui()
	_update_card_slots()
	_check_room_refill()
	_update_ui()


# ============================================
# MONSTER KILL TRACKING - Add after defeating monsters
# ============================================




func _spawn_joker_in_room(slot_idx: int, delay: float, room_positions: Array, deck_pos: Vector2) -> void:
	var joker_instance = CardScene.instantiate()
	add_child(joker_instance)
	
	# Randomly choose joker type (50/50 for now, adjust as needed)
	var joker_type = 0  # 0 = Trader, 1 = Armorer
	if randf() < 0.5:
		joker_type = 1
	
	joker_instance.setup("joker", joker_type)
	joker_instance.position = deck_pos
	joker_instance.card_picked_up.connect(_on_card_picked_up)
	joker_instance.card_released.connect(_on_card_released)
	joker_instance.animate_to_position(room_positions[slot_idx], 0.3, delay)
	room_cards.append(joker_instance)
	
	if joker_type == 0:
		_add_dialogue("A Trader Joker appears!")
	else:
		_add_dialogue("An Armorer Joker appears!")
	_add_dialogue("")





func _on_armory_fan_card_hover(index: int) -> void:
	# If already dragging, ignore hover
	if armory_dragging_card:
		return
	
	# If a different card is already hovered, unhover it first
	if armory_hovered_card_index != -1 and armory_hovered_card_index != index:
		_force_unhover_armory_card(armory_hovered_card_index)
	
	# Play hover sound only when hovering a NEW card
	if armory_hovered_card_index != index:
		SoundManager.play("armory_card_hover", -8.0)
	
	armory_hovered_card_index = index
	
	if index < armory_discard_cards.size():
		var card = armory_discard_cards[index]
		if is_instance_valid(card):
			var base_y = card.get_meta("base_y")
			card.position.y = base_y - 40
			card.z_index = 100



func _on_armory_fan_card_unhover(index: int) -> void:
	# If dragging, don't process unhover
	if armory_dragging_card:
		return
	
	# Only unhover if this is actually the hovered card
	if armory_hovered_card_index == index:
		armory_hovered_card_index = -1
		_force_unhover_armory_card(index)

func _force_unhover_armory_card(index: int) -> void:
	if index >= 0 and index < armory_discard_cards.size():
		var card = armory_discard_cards[index]
		if is_instance_valid(card):
			var base_y = card.get_meta("base_y")
			card.position.y = base_y
			card.z_index = index

func _on_armory_fan_card_input(_viewport: Node, event: InputEvent, _shape_idx: int, index: int, card_data: Dictionary) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_start_armory_card_drag(index, card_data)

func _start_armory_card_drag(index: int, card_data: Dictionary) -> void:
	# Prevent starting new drag while processing
	if armory_processing:
		return
	
	armory_dragging_card = true
	armory_dragged_card_data = {
		"suit": card_data.suit, 
		"value": card_data.value, 
		"source_index": index,
		"discard_index": card_data.get("discard_index", -1)
	}
	
	# Immediately remove the card from the fan (not just hide)
	if index < armory_discard_cards.size():
		var source_card = armory_discard_cards[index]
		if is_instance_valid(source_card):
			source_card.queue_free()
		armory_discard_cards[index] = null
	
	# Create drag sprite
	armory_dragged_card_sprite = Sprite2D.new()
	armory_dragged_card_sprite.texture = load(CARD_PATH + _get_card_name_from_data(card_data))
	armory_dragged_card_sprite.scale = Vector2(1.8, 1.8)
	armory_dragged_card_sprite.z_index = 200
	armory_dragged_card_sprite.position = get_global_mouse_position()
	add_child(armory_dragged_card_sprite)


func _process_armory_drag() -> void:
	# Handle dragging from discard fan
	if armory_dragging_card and armory_dragged_card_sprite:
		armory_dragged_card_sprite.position = get_global_mouse_position()
		
		# Highlight slot under mouse
		for i in range(armory_slots.size()):
			var slot = armory_slots[i]
			var dist = get_global_mouse_position().distance_to(slot.position)
			if dist < 50 and armory_slot_cards[i] == null:
				slot.bg.color = Color(0.3, 0.4, 0.3, 0.9)
			else:
				slot.bg.color = Color(0.15, 0.15, 0.18, 0.9) if armory_slot_cards[i] == null else Color(0.25, 0.25, 0.3, 0.9)
	
	# Handle dragging from slot
	if armory_slot_dragging and armory_slot_drag_sprite:
		armory_slot_drag_sprite.position = get_global_mouse_position()
		
		# Highlight slots
		for i in range(armory_slots.size()):
			var slot = armory_slots[i]
			var dist = get_global_mouse_position().distance_to(slot.position)
			if dist < 50 and (armory_slot_cards[i] == null or i == armory_slot_drag_index):
				slot.bg.color = Color(0.3, 0.4, 0.3, 0.9)
			else:
				slot.bg.color = Color(0.15, 0.15, 0.18, 0.9) if armory_slot_cards[i] == null else Color(0.25, 0.25, 0.3, 0.9)


func _end_armory_card_drag() -> void:
	if not armory_dragging_card:
		return
	
	armory_processing = true  # Lock to prevent race conditions
	
	var mouse_pos = get_global_mouse_position()
	var dropped_on_slot = false
	
	# Check if dropped on a slot
	for i in range(armory_slots.size()):
		var slot = armory_slots[i]
		var dist = mouse_pos.distance_to(slot.position)
		if dist < 50 and armory_slot_cards[i] == null:
			# Add card to slot
			var card_data = armory_dragged_card_data.duplicate()
			_add_card_to_armory_slot(i, card_data)
			dropped_on_slot = true
			break
	
	# If not dropped on slot, add the card back to shown indices
	if not dropped_on_slot:
		var discard_idx = armory_dragged_card_data.get("discard_index", -1)
		if discard_idx >= 0 and discard_idx not in armory_shown_card_indices:
			armory_shown_card_indices.append(discard_idx)
			armory_shown_card_indices.sort()
		# Rebuild fan to show the card again
		_update_armory_discard_fan()
	
	# Clean up drag sprite
	if armory_dragged_card_sprite:
		armory_dragged_card_sprite.queue_free()
		armory_dragged_card_sprite = null
	
	armory_dragging_card = false
	armory_dragged_card_data = {}
	
	armory_processing = false  # Unlock

func _add_card_to_armory_slot(slot_index: int, card_data: Dictionary) -> void:
	armory_slot_cards[slot_index] = card_data.duplicate()
	
	# Play slot card sound
	SoundManager.play("slot_card", -3.0)
	
	var sprite = Sprite2D.new()
	sprite.texture = load(CARD_PATH + _get_card_name_from_data(card_data))
	sprite.position = armory_slots[slot_index].position
	sprite.scale = Vector2(1.6, 1.6)
	sprite.z_index = 10
	armory_container.add_child(sprite)
	
	while armory_slot_sprites.size() <= slot_index:
		armory_slot_sprites.append(null)
	armory_slot_sprites[slot_index] = sprite
	
	# Create click area
	var click_area = Area2D.new()
	click_area.name = "SlotCardClick" + str(slot_index)
	click_area.position = armory_slots[slot_index].position
	click_area.z_index = 15
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(90, 125)
	collision.shape = shape
	click_area.add_child(collision)
	click_area.input_event.connect(_on_armory_card_in_slot_clicked.bind(slot_index))
	armory_container.add_child(click_area)
	
	while armory_slot_click_areas.size() <= slot_index:
		armory_slot_click_areas.append(null)
	armory_slot_click_areas[slot_index] = click_area
	
	armory_slots[slot_index].bg.color = Color(0.25, 0.25, 0.3, 0.9)
	
	# Remove from discard_pile_data
	var discard_idx = card_data.get("discard_index", -1)
	if discard_idx >= 0 and discard_idx < discard_pile_data.size():
		discard_pile_data.remove_at(discard_idx)
		
		# Remove from shown indices and shift all indices that were higher
		armory_shown_card_indices.erase(discard_idx)
		var new_shown = []
		for idx in armory_shown_card_indices:
			if idx > discard_idx:
				new_shown.append(idx - 1)
			else:
				new_shown.append(idx)
		armory_shown_card_indices = new_shown
	
	# Update discard label
	if discard_label:
		discard_label.text = "DISCARD (" + str(discard_pile_data.size()) + ")"
	
	# Rebuild the fan
	_update_armory_discard_fan()
	_update_armory_ui()
	_update_armory_reroll_button()

func _on_armory_card_in_slot_clicked(_viewport: Node, event: InputEvent, _shape_idx: int, slot_index: int) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	
	if event.pressed:
		if slot_index >= 0 and slot_index < armory_slot_cards.size():
			if armory_slot_cards[slot_index] != null:
				_start_armory_slot_drag(slot_index)


func _on_armory_slot_clicked(_viewport: Node, event: InputEvent, _shape_idx: int, slot_index: int) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	
	if event.pressed:
		# Start dragging if there's a card in this slot
		if slot_index >= 0 and slot_index < armory_slot_cards.size():
			if armory_slot_cards[slot_index] != null:
				_start_armory_slot_drag(slot_index)
	else:
		# Release - end drag
		if armory_slot_dragging:
			_end_armory_slot_drag()


func _start_armory_slot_drag(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= armory_slot_cards.size():
		return
	
	var card_data = armory_slot_cards[slot_index]
	if card_data == null:
		return
	
	armory_slot_dragging = true
	armory_slot_drag_index = slot_index
	
	# Hide the sprite in the slot
	if slot_index < armory_slot_sprites.size() and armory_slot_sprites[slot_index]:
		armory_slot_sprites[slot_index].visible = false
	
	# Create drag sprite
	armory_slot_drag_sprite = Sprite2D.new()
	armory_slot_drag_sprite.texture = load(CARD_PATH + _get_card_name_from_data(card_data))
	armory_slot_drag_sprite.scale = Vector2(1.5, 1.5)
	armory_slot_drag_sprite.z_index = 200
	armory_slot_drag_sprite.position = get_global_mouse_position()
	add_child(armory_slot_drag_sprite)
	
	print("Started dragging card from slot ", slot_index)  


func _end_armory_slot_drag() -> void:
	if not armory_slot_dragging:
		return
	
	var slot_index = armory_slot_drag_index
	var mouse_pos = get_global_mouse_position()
	
	print("Ending slot drag from slot ", slot_index)  # Debug
	
	# Check if dropped back on a slot
	var dropped_on_slot = false
	for i in range(armory_slots.size()):
		var slot = armory_slots[i]
		var dist = mouse_pos.distance_to(slot.position)
		if dist < 50:
			if i == slot_index:
				# Dropped back on same slot - just restore visibility
				dropped_on_slot = true
				if slot_index < armory_slot_sprites.size() and armory_slot_sprites[slot_index]:
					armory_slot_sprites[slot_index].visible = true
				print("Dropped back on same slot")  # Debug
			elif armory_slot_cards[i] == null:
				# Dropped on empty slot - move card there
				dropped_on_slot = true
				_move_card_between_armory_slots(slot_index, i)
				print("Moved to slot ", i)  # Debug
			break
	
	# If not dropped on slot, return card to discard pile
	if not dropped_on_slot:
		print("Returning card to discard pile")  # Debug
		_remove_card_from_armory_slot(slot_index)
	
	# Cleanup drag sprite
	if armory_slot_drag_sprite:
		armory_slot_drag_sprite.queue_free()
		armory_slot_drag_sprite = null
	
	# Reset drag state
	armory_slot_dragging = false
	armory_slot_drag_index = -1
	
	# Reset slot colors
	for i in range(armory_slots.size()):
		if armory_slot_cards[i] == null:
			armory_slots[i].bg.color = Color(0.15, 0.15, 0.18, 0.9)
		else:
			armory_slots[i].bg.color = Color(0.25, 0.25, 0.3, 0.9)


func _move_card_between_armory_slots(from_index: int, to_index: int) -> void:
	var card_data = armory_slot_cards[from_index]
	if card_data == null:
		return
	
	# Clear from old slot
	if from_index < armory_slot_sprites.size() and armory_slot_sprites[from_index]:
		armory_slot_sprites[from_index].queue_free()
		armory_slot_sprites[from_index] = null
	armory_slot_cards[from_index] = null
	armory_slots[from_index].bg.color = Color(0.15, 0.15, 0.18, 0.9)
	
	# Add to new slot
	armory_slot_cards[to_index] = card_data
	
	var sprite = Sprite2D.new()
	sprite.texture = load(CARD_PATH + _get_card_name_from_data(card_data))
	sprite.position = armory_slots[to_index].position
	sprite.scale = Vector2(1.2, 1.2)
	sprite.z_index = 10
	armory_container.add_child(sprite)
	armory_slot_sprites[to_index] = sprite
	
	armory_slots[to_index].bg.color = Color(0.25, 0.25, 0.3, 0.9)
	
	_update_armory_ui()




func _remove_card_from_armory_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= armory_slot_cards.size():
		return
	
	var card_data = armory_slot_cards[slot_index]
	if card_data == null:
		return
	
	# Add back to discard_pile_data
	discard_pile_data.append({"suit": card_data.suit, "value": card_data.value})
	
	# Add to shown indices
	var new_idx = discard_pile_data.size() - 1
	if new_idx not in armory_shown_card_indices:
		armory_shown_card_indices.append(new_idx)
		armory_shown_card_indices.sort()
	
	# Remove sprite from slot
	if slot_index < armory_slot_sprites.size() and armory_slot_sprites[slot_index] != null:
		armory_slot_sprites[slot_index].queue_free()
		armory_slot_sprites[slot_index] = null
	
	# Remove click area
	if slot_index < armory_slot_click_areas.size() and armory_slot_click_areas[slot_index] != null:
		armory_slot_click_areas[slot_index].queue_free()
		armory_slot_click_areas[slot_index] = null
	
	armory_slot_cards[slot_index] = null
	
	if slot_index < armory_slots.size():
		armory_slots[slot_index].bg.color = Color(0.15, 0.15, 0.18, 0.9)
	
	_update_armory_discard_fan()
	_update_armory_ui()
	_update_armory_reroll_button()
	_update_discard_label()


func _update_armory_ui() -> void:
	# Detect poker hand from slots
	var hand = _detect_armory_poker_hand()
	
	var hand_label = armory_container.get_node_or_null("ArmoryHandLabel")
	if hand_label:
		if hand.valid:
			hand_label.text = hand.type + " (Power: " + str(hand.value) + ")"
		else:
			hand_label.text = "Add cards to craft a weapon"
	
	# Update craft button
	if armory_craft_button:
		if hand.valid and coins >= armory_craft_cost:
			armory_craft_button.disabled = false
			armory_craft_button.modulate = Color(1, 1, 1)
		else:
			armory_craft_button.disabled = true
			armory_craft_button.modulate = Color(0.5, 0.5, 0.5)


func _detect_armory_poker_hand() -> Dictionary:
	var result = {"type": "", "value": 0, "valid": false}
	
	var cards = []
	for card_data in armory_slot_cards:
		if card_data != null:
			cards.append(card_data)
	
	if cards.size() == 0:
		return result
	
	var rank_counts = {}
	var suit_counts = {}
	var values = []
	
	for card in cards:
		var rank = card.value
		var suit = card.suit
		values.append(rank)
		
		if not rank_counts.has(rank):
			rank_counts[rank] = 0
		rank_counts[rank] += 1
		
		if not suit_counts.has(suit):
			suit_counts[suit] = 0
		suit_counts[suit] += 1
	
	values.sort()
	
	var is_flush = suit_counts.size() == 1 and cards.size() >= 5
	
	var is_straight = false
	if cards.size() == 5:
		is_straight = true
		for i in range(1, values.size()):
			if values[i] != values[i-1] + 1:
				# Check for A-2-3-4-5 straight (wheel)
				if not (i == values.size() - 1 and values[0] == 2 and values[values.size()-1] == 14):
					is_straight = false
					break
	
	var count_values = rank_counts.values()
	count_values.sort()
	count_values.reverse()
	
	# Fixed values for each hand type
	if cards.size() == 5:
		# Check for Five of a Kind first (need 5 of same rank)
		if count_values[0] == 5:
			if is_flush:
				result = {"type": "Flush Five", "value": 20, "valid": true}
			else:
				result = {"type": "Five of a Kind", "value": 18, "valid": true}
		# Flush House (full house + flush)
		elif count_values[0] == 3 and count_values.size() > 1 and count_values[1] == 2 and is_flush:
			result = {"type": "Flush House", "value": 20, "valid": true}
		# Straight Flush
		elif is_straight and is_flush:
			result = {"type": "Straight Flush", "value": 16, "valid": true}
		# Four of a Kind
		elif count_values[0] == 4:
			result = {"type": "Four of a Kind", "value": 14, "valid": true}
		# Full House
		elif count_values[0] == 3 and count_values.size() > 1 and count_values[1] == 2:
			result = {"type": "Full House", "value": 12, "valid": true}
		# Flush
		elif is_flush:
			result = {"type": "Flush", "value": 10, "valid": true}
		# Straight
		elif is_straight:
			result = {"type": "Straight", "value": 10, "valid": true}
		# Three of a Kind
		elif count_values[0] == 3:
			result = {"type": "Three of a Kind", "value": 8, "valid": true}
		# Two Pair
		elif count_values[0] == 2 and count_values.size() > 1 and count_values[1] == 2:
			result = {"type": "Two Pair", "value": 6, "valid": true}
		# Pair
		elif count_values[0] == 2:
			result = {"type": "Pair", "value": 4, "valid": true}
		# High Card (5 cards, no matches)
		else:
			result = {"type": "High Card", "value": 2, "valid": true}
	elif cards.size() == 4:
		if count_values[0] == 4:
			result = {"type": "Four of a Kind", "value": 14, "valid": true}
		elif count_values[0] == 3:
			result = {"type": "Three of a Kind", "value": 8, "valid": true}
		elif count_values[0] == 2 and count_values.size() > 1 and count_values[1] == 2:
			result = {"type": "Two Pair", "value": 6, "valid": true}
		elif count_values[0] == 2:
			result = {"type": "Pair", "value": 4, "valid": true}
		else:
			result = {"type": "High Card", "value": 2, "valid": true}
	elif cards.size() == 3:
		if count_values[0] == 3:
			result = {"type": "Three of a Kind", "value": 8, "valid": true}
		elif count_values[0] == 2:
			result = {"type": "Pair", "value": 4, "valid": true}
		else:
			result = {"type": "High Card", "value": 2, "valid": true}
	elif cards.size() == 2:
		if count_values[0] == 2:
			result = {"type": "Pair", "value": 4, "valid": true}
		else:
			result = {"type": "High Card", "value": 2, "valid": true}
	elif cards.size() == 1:
		# Single card = High Card with value of 2
		result = {"type": "High Card", "value": 2, "valid": true}
	
	return result

func _open_trader_shop() -> void:
	if shop_active:
		return
	
	shop_active = true
	selected_shop_card = null
	shop_card_prices.clear()
	shop_purchased_something = false
	
	# Save and hide room cards - preserve poison and armored state
	shop_saved_room_cards.clear()
	for card in room_cards:
		if is_instance_valid(card):
			var card_data = {"suit": card.suit, "value": card.value}
			
			# Preserve armored state
			if card.is_armored:
				card_data["is_armored"] = true
			
			# Preserve powered state
			if card.is_powered:
				card_data["is_powered"] = true
			
			# Preserve poison state
			if card.has_meta("poisoned") and card.get_meta("poisoned"):
				card_data["poisoned"] = true
				if card.has_meta("original_value"):
					card_data["value"] = card.get_meta("original_value")
					card_data["original_value"] = card.get_meta("original_value")
					card_data["poisoned_value"] = card.value
			
			shop_saved_room_cards.append(card_data)
			if card.card_picked_up.is_connected(_on_card_picked_up):
				card.card_picked_up.disconnect(_on_card_picked_up)
			if card.card_released.is_connected(_on_card_released):
				card.card_released.disconnect(_on_card_released)
			card.queue_free()
	room_cards.clear()
	
	# HIDE room items (don't destroy them, just hide)
	_hide_room_items()
	
	SoundManager.play("shop_open", -3.0)
	
	_complete_typing_instantly()
	_add_dialogue("Welcome to the Trader's shop!")
	_add_dialogue("")
	
	print("Opening shop - joker_has_shop: ", joker_has_shop, " inventory size: ", joker_shop_inventory.size())
	
	if joker_has_shop and joker_shop_inventory.size() > 0:
		print("Restoring saved inventory")
		_restore_shop_inventory()
	else:
		print("Generating new inventory")
		_generate_shop_inventory()
		joker_has_shop = true
	
	var close_btn = Button.new()
	close_btn.name = "ShopCloseBtn"
	close_btn.text = "Leave Shop"
	close_btn.position = Vector2(_get_deck_position().x - 60, _get_deck_position().y + 80)
	close_btn.size = Vector2(120, 40)
	close_btn.add_theme_font_size_override("font_size", 12)
	close_btn.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	close_btn.z_index = 10
	close_btn.pressed.connect(_close_trader_shop)
	add_child(close_btn)
	
	if not _is_reroll_blocked_by_merchant():
		var reroll_btn = Button.new()
		reroll_btn.name = "ShopRerollBtn"
		reroll_btn.text = "Reroll: " + str(shop_reroll_cost) + "c"
		reroll_btn.position = Vector2(_get_deck_position().x - 60, _get_deck_position().y + 130)
		reroll_btn.size = Vector2(120, 40)
		reroll_btn.add_theme_font_size_override("font_size", 12)
		reroll_btn.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
		reroll_btn.z_index = 10
		reroll_btn.pressed.connect(_reroll_shop)
		add_child(reroll_btn)
	
	_update_card_slots()
	_update_ui()


func _generate_shop_inventory() -> void:
	shop_item_hover_data.clear()
	# Clear existing shop cards
	for card in shop_cards:
		if is_instance_valid(card):
			room_cards.erase(card)
			card.queue_free()
	shop_cards.clear()
	
	# Clear all tracked shop item nodes
	for node in shop_item_nodes:
		if is_instance_valid(node):
			node.queue_free()
	shop_item_nodes.clear()
	
	shop_items_in_shop.clear()
	slot_machine_spinning = true
	
	var room_positions = _get_room_positions()
	var deck_pos = _get_deck_position()
	
	# Pre-determine what each slot will be
	var available_items = ITEM_TYPES.keys().duplicate()
	available_items.shuffle()
	
	var available_cards = []
	# Red aces cost 14 - Apply merchant discount
	var ace_price = 14
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		ace_price = max(1, ace_price - 5)
	available_cards.append({"suit": "hearts", "value": 14, "price": ace_price})
	
	for i in range(10):
		var suit_choice = "diamonds" if randf() > 0.5 else "hearts"
		var value_choice = randi_range(2, 10)
		var card_price = value_choice
		# Apply merchant discount
		if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
			card_price = max(1, card_price - 5)
		available_cards.append({"suit": suit_choice, "value": value_choice, "price": card_price})
	
	var final_slots = []
	for i in range(5):
		var is_item = randf() > 0.5 and available_items.size() > 0
		
		if is_item:
			var item_type = available_items.pop_front()
			final_slots.append({"type": "item", "item_type": item_type})
			shop_items_in_shop.append({"type": "item", "item_type": item_type})
		else:
			if available_cards.size() > 0:
				var card_data = available_cards.pop_front()
				final_slots.append({"type": "card", "data": card_data})
				shop_items_in_shop.append({"type": "card", "suit": card_data.suit, "value": card_data.value, "price": card_data.price})
			elif available_items.size() > 0:
				var item_type = available_items.pop_front()
				final_slots.append({"type": "item", "item_type": item_type})
				shop_items_in_shop.append({"type": "item", "item_type": item_type})
	
	# Start slot machine animation for each slot
	shop_slots_remaining = final_slots.size()
	for i in range(final_slots.size()):
		var slot_data = final_slots[i]
		var delay = i * 0.15
		_start_slot_machine_animation(i, room_positions[i], slot_data, delay)

func _start_slot_machine_animation(slot_index: int, position: Vector2, final_data: Dictionary, start_delay: float) -> void:
	var all_items = ITEM_TYPES.keys()
	var all_cards = [
		{"suit": "hearts", "value": 5},
		{"suit": "diamonds", "value": 7},
		{"suit": "hearts", "value": 10},
		{"suit": "diamonds", "value": 3},
		{"suit": "hearts", "value": 14}
	]
	
	# Create container for this slot's spinning elements
	var spin_container = Node2D.new()
	spin_container.name = "SpinContainer" + str(slot_index)
	spin_container.position = position
	spin_container.z_index = 50
	add_child(spin_container)
	shop_item_nodes.append(spin_container)
	
	var current_sprite: Sprite2D = null
	var spin_count = 0
	var max_spins = int(slot_spin_duration / slot_spin_interval)
	var is_item = final_data.type == "item"
	
	# Start spinning after delay
	var start_timer = get_tree().create_timer(start_delay)
	start_timer.timeout.connect(func():
		_do_spin_cycle(spin_container, slot_index, position, final_data, all_items, all_cards, spin_count, max_spins, current_sprite, is_item)
	)


func _do_spin_cycle(container: Node2D, slot_index: int, position: Vector2, final_data: Dictionary, all_items: Array, all_cards: Array, spin_count: int, max_spins: int, current_sprite: Sprite2D, is_item: bool) -> void:
	# Check if container is still valid (player might have quit)
	if not is_instance_valid(container):
		return
	
	# Remove old sprite
	if current_sprite and is_instance_valid(current_sprite):
		current_sprite.queue_free()
	
	# Check if we're done spinning
	if spin_count >= max_spins:
		# Show final result
		if is_instance_valid(container):
			container.queue_free()
			shop_item_nodes.erase(container)
		
		if final_data.type == "item":
			_create_shop_slot_item(slot_index, position, final_data.item_type)
		else:
			_create_shop_slot_card(slot_index, position, final_data.data, _get_deck_position())
		
		# Decrement counter and check if all done
		shop_slots_remaining -= 1
		if shop_slots_remaining <= 0:
			slot_machine_spinning = false
			print("All slots done spinning")  # DEBUG
		return
	
	# Check again before creating new sprite
	if not is_instance_valid(container):
		return
	
	# Show random item or card
	var new_sprite = Sprite2D.new()
	
	# Slow down as we approach the end
	var progress = float(spin_count) / float(max_spins)
	var current_interval = slot_spin_interval + (progress * progress * 0.15)
	
	if is_item or randf() > 0.5:
		# Show random item
		var random_item = all_items[randi() % all_items.size()]
		new_sprite.texture = load(ITEM_TYPES[random_item].texture)
		new_sprite.scale = Vector2(1.5, 1.5)
	else:
		# Show random card
		var random_card = all_cards[randi() % all_cards.size()]
		var card_name = _get_card_name_from_data(random_card)
		new_sprite.texture = load(CARD_PATH + card_name)
		new_sprite.scale = Vector2(1.0, 1.0)
	
	new_sprite.modulate.a = 0.7
	container.add_child(new_sprite)
	
	# Bounce animation
	var tween = create_tween()
	tween.tween_property(new_sprite, "position:y", -10, current_interval * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(new_sprite, "position:y", 0, current_interval * 0.7).set_ease(Tween.EASE_IN)
	
	# Schedule next spin
	var timer = get_tree().create_timer(current_interval)
	timer.timeout.connect(func():
		_do_spin_cycle(container, slot_index, position, final_data, all_items, all_cards, spin_count + 1, max_spins, new_sprite, is_item)
	)



func _create_shop_slot_card(slot_index: int, position: Vector2, card_data: Dictionary, deck_pos: Vector2) -> void:
	# Card name label ABOVE the card
	var card_display_name = _get_card_display_name(card_data)
	var name_label = Label.new()
	name_label.name = "ShopCardName" + str(slot_index)
	name_label.text = card_display_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(position.x - 70, position.y - 105)
	name_label.size = Vector2(140, 25)
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	name_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.8))
	name_label.z_index = 60
	name_label.modulate.a = 0.0
	add_child(name_label)
	shop_item_nodes.append(name_label)
	
	# Price label
	var price_label = Label.new()
	price_label.name = "ShopCardPrice" + str(slot_index)
	price_label.text = str(card_data.price) + " coins"
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.position = Vector2(position.x - 50, position.y - 88)
	price_label.size = Vector2(100, 20)
	price_label.add_theme_font_size_override("font_size", 11)
	price_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	price_label.z_index = 60
	price_label.modulate.a = 0.0
	add_child(price_label)
	shop_item_nodes.append(price_label)
	
	# Card instance with pop-in animation
	var card_instance = CardScene.instantiate()
	add_child(card_instance)
	card_instance.setup(card_data.suit, card_data.value)
	card_instance.position = position
	card_instance.original_position = position  # FIX: Set original_position!
	card_instance.scale = Vector2(0.1, 0.1)
	
	# IMPORTANT: Force the card to be face up and update texture
	card_instance.is_face_up = true
	card_instance._update_texture()
	
	card_instance.is_in_room = true
	card_instance.is_animating = false  # Not animating, so it can be interacted with
	card_instance.card_picked_up.connect(_on_card_picked_up)
	card_instance.card_released.connect(_on_card_released)
	card_instance.set_meta("shop_price", card_data.price)
	card_instance.set_meta("shop_slot", slot_index)
	
	room_cards.append(card_instance)
	shop_cards.append(card_instance)
	
	# Pop-in animation
	var tween = create_tween()
	tween.tween_property(card_instance, "scale", Vector2(2.3, 2.3), 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(card_instance, "scale", Vector2(2.0, 2.0), 0.08)
	
	# Fade in labels
	var label_tween = create_tween()
	label_tween.tween_property(name_label, "modulate:a", 1.0, 0.2).set_delay(0.1)
	label_tween.parallel().tween_property(price_label, "modulate:a", 1.0, 0.2).set_delay(0.15)

# ============================================
# SHOP ITEM HOVER & DESCRIPTION POPUP SYSTEM
# Add/modify these in main.gd
# ============================================

# In _create_shop_slot_item, ADD hover signals and popup creation:

func _create_shop_slot_item(slot_index: int, position: Vector2, item_type: String) -> void:
	var item_data = ITEM_TYPES[item_type]
	
	# Name label ABOVE the item
	var name_label = Label.new()
	name_label.name = "ShopItemName" + str(slot_index)
	name_label.text = item_data.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(position.x - 60, position.y - 70)
	name_label.size = Vector2(120, 25)
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	name_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.7))
	name_label.z_index = 60
	add_child(name_label)
	shop_item_nodes.append(name_label)
	
	# Price label below name, still above item
	var price_label = Label.new()
	price_label.name = "ShopItemPrice" + str(slot_index)
	price_label.text = str(item_data.price) + " coins"
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.position = Vector2(position.x - 40, position.y - 55)
	price_label.size = Vector2(80, 20)
	price_label.add_theme_font_size_override("font_size", 10)
	price_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	price_label.z_index = 60
	add_child(price_label)
	shop_item_nodes.append(price_label)
	
	# Shadow sprite
	var shadow = Sprite2D.new()
	shadow.name = "ShopItemShadow" + str(slot_index)
	shadow.texture = load(item_data.texture)
	shadow.position = position + Vector2(4, 4)
	shadow.scale = Vector2(1.5, 1.5)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.z_index = 9
	add_child(shadow)
	shop_item_nodes.append(shadow)
	
	# Item sprite
	var sprite = Sprite2D.new()
	sprite.name = "ShopItemSprite" + str(slot_index)
	sprite.texture = load(item_data.texture)
	sprite.position = position
	sprite.scale = Vector2(0.1, 0.1)
	sprite.z_index = 10
	add_child(sprite)
	shop_item_nodes.append(sprite)
	
	# Pop-in animation
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.8, 1.8), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(sprite, "scale", Vector2(1.5, 1.5), 0.1)
	
	# Description popup panel (hidden by default)
	var popup_width = 130
	var popup_height = 45
	
	var popup_panel = Panel.new()
	popup_panel.name = "ShopItemPopup" + str(slot_index)
	popup_panel.z_index = 100
	popup_panel.size = Vector2(popup_width, popup_height)
	# Center the popup below the item
	popup_panel.position = Vector2(position.x - popup_width / 2.0, position.y + 35)
	popup_panel.modulate.a = 0.0
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.4, 0.45, 0.9)
	popup_panel.add_theme_stylebox_override("panel", style)
	
	var popup_label = Label.new()
	popup_label.text = item_data.description
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Fill the entire panel with some padding
	popup_label.anchor_left = 0
	popup_label.anchor_top = 0
	popup_label.anchor_right = 1
	popup_label.anchor_bottom = 1
	popup_label.offset_left = 8
	popup_label.offset_top = 5
	popup_label.offset_right = -8
	popup_label.offset_bottom = -5
	popup_label.add_theme_font_size_override("font_size", 8)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	popup_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	popup_panel.add_child(popup_label)
	
	add_child(popup_panel)
	shop_item_nodes.append(popup_panel)
	
	# Clickable area
	var area = Area2D.new()
	area.name = "ShopItemArea" + str(slot_index)
	area.position = position
	area.z_index = 20
	area.set_meta("item_type", item_type)
	area.set_meta("shop_slot", slot_index)
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(50, 50)
	collision.shape = shape
	area.add_child(collision)
	area.input_event.connect(_on_shop_slot_item_input.bind(slot_index, item_type))
	# ADD hover signals
	area.mouse_entered.connect(_on_shop_item_mouse_entered.bind(slot_index))
	area.mouse_exited.connect(_on_shop_item_mouse_exited.bind(slot_index))
	add_child(area)
	shop_item_nodes.append(area)
	
	# Initialize hover data for this slot
	shop_item_hover_data[slot_index] = {
		"is_hovered": false,
		"hover_intensity": 0.0,
		"wave_time": randf() * TAU,
		"wave_phase": randf() * TAU,
		"position": position
	}

func _on_shop_item_mouse_entered(slot_index: int) -> void:
	if shop_item_hover_data.has(slot_index):
		shop_item_hover_data[slot_index].is_hovered = true


func _on_shop_item_mouse_exited(slot_index: int) -> void:
	if shop_item_hover_data.has(slot_index):
		shop_item_hover_data[slot_index].is_hovered = false


func _update_shop_item_hover_effects(delta: float) -> void:
	for slot_index in shop_item_hover_data.keys():
		var data = shop_item_hover_data[slot_index]
		
		var sprite = get_node_or_null("ShopItemSprite" + str(slot_index))
		var shadow = get_node_or_null("ShopItemShadow" + str(slot_index))
		var popup = get_node_or_null("ShopItemPopup" + str(slot_index))
		
		if not sprite:
			continue
		
		# Skip if being dragged
		if shop_item_dragging and shop_item_drag_data.get("slot_index", -1) == slot_index:
			if popup:
				popup.modulate.a = 0.0
			continue
		
		# Update hover intensity
		var target_intensity = 1.0 if data.is_hovered else 0.0
		data.hover_intensity = lerp(data.hover_intensity, target_intensity, delta * 8.0)
		
		# Update wave time
		data.wave_time += delta
		
		# Scale effect on hover - base is 1.5
		var base_scale = 1.5
		var hover_scale = base_scale + (data.hover_intensity * 0.2)
		sprite.scale = Vector2(hover_scale, hover_scale)
		
		# Tint on hover
		var hover_color = Color(1.0 + data.hover_intensity * 0.3, 1.0 + data.hover_intensity * 0.3, 1.0 + data.hover_intensity * 0.1)
		sprite.modulate = hover_color
		
		# Wave animation
		var wave_offset = sin(data.wave_time * 1.5 + data.wave_phase) * 0.8
		sprite.position.y = data.position.y + wave_offset
		
		# Update shadow
		if shadow:
			shadow.position = Vector2(data.position.x + 4 + data.hover_intensity * 3, data.position.y + 4 + data.hover_intensity * 3 + wave_offset)
			shadow.scale = sprite.scale
			shadow.modulate.a = 0.4 - data.hover_intensity * 0.1
		
		# Update popup visibility
		if popup:
			var target_alpha = 1.0 if data.is_hovered else 0.0
			popup.modulate.a = lerp(popup.modulate.a, target_alpha, delta * 10.0)
			# Slight vertical animation for popup - slides up when hovered
			var popup_base_y = data.position.y + 35
			var popup_target_y = popup_base_y - (data.hover_intensity * 5)
			popup.position.y = lerp(popup.position.y, popup_target_y, delta * 10.0)


func _get_card_display_name(card_data: Dictionary) -> String:
	var value_name = ""
	match card_data.value:
		14:
			value_name = "Ace"
		13:
			value_name = "King"
		12:
			value_name = "Queen"
		11:
			value_name = "Jack"
		_:
			value_name = str(card_data.value)
	
	var suit_name = card_data.suit.capitalize()
	if card_data.suit == "hearts":
		return value_name + " of Hearts"
	elif card_data.suit == "diamonds":
		return value_name + " of Diamonds"
	elif card_data.suit == "spades":
		return value_name + " of Spades"
	elif card_data.suit == "clubs":
		return value_name + " of Clubs"
	return value_name + " of " + suit_name























func _update_room_item_hover_effects(delta: float) -> void:
	for item_node in room_item_nodes:
		if not is_instance_valid(item_node):
			continue
		
		# Skip if being dragged
		if room_item_dragging and room_item_drag_node == item_node:
			continue
		
		var is_hovered = item_node.get_meta("is_hovered") if item_node.has_meta("is_hovered") else false
		var hover_intensity = item_node.get_meta("hover_intensity") if item_node.has_meta("hover_intensity") else 0.0
		var wave_time = item_node.get_meta("wave_time") if item_node.has_meta("wave_time") else 0.0
		var wave_phase = item_node.get_meta("wave_phase") if item_node.has_meta("wave_phase") else 0.0
		
		# Update hover intensity
		var target_intensity = 1.0 if is_hovered else 0.0
		hover_intensity = lerp(hover_intensity, target_intensity, delta * 8.0)
		item_node.set_meta("hover_intensity", hover_intensity)
		
		# Update wave time
		wave_time += delta
		item_node.set_meta("wave_time", wave_time)
		
		var sprite = item_node.get_node_or_null("Sprite")
		var shadow = item_node.get_node_or_null("Shadow")
		var popup = item_node.get_node_or_null("DescPopup")
		
		if sprite:
			# Scale effect on hover - base is now 1.5
			var base_scale = 1.5
			var hover_scale = base_scale + (hover_intensity * 0.2)
			sprite.scale = Vector2(hover_scale, hover_scale)
			
			# Tint on hover
			var hover_color = Color(1.0 + hover_intensity * 0.3, 1.0 + hover_intensity * 0.3, 1.0 + hover_intensity * 0.1)
			sprite.modulate = hover_color
			
			# Wave animation
			var wave_offset = sin(wave_time * 1.5 + wave_phase) * 0.8
			sprite.position.y = wave_offset
		
		if shadow and sprite:
			shadow.position = Vector2(4 + hover_intensity * 3, 4 + hover_intensity * 3 + sprite.position.y)
			shadow.scale = sprite.scale
			shadow.modulate.a = 0.4 - hover_intensity * 0.1
		
		# Update popup visibility - FIXED: popup appears ABOVE item
		if popup:
			var target_alpha = 1.0 if is_hovered else 0.0
			popup.modulate.a = lerp(popup.modulate.a, target_alpha, delta * 10.0)
			# Slight vertical animation for popup - position ABOVE the item
			var popup_base_y = -80  # Fixed: was 35, now -80 to appear above
			var popup_target_y = popup_base_y - (hover_intensity * 5)
			popup.position.y = lerp(popup.position.y, popup_target_y, delta * 10.0)


func _clear_room_items() -> void:
	for node in room_item_nodes:
		if is_instance_valid(node):
			node.queue_free()
	room_item_nodes.clear()
	room_item_data.clear()

func _on_shop_slot_item_input(_viewport: Node, event: InputEvent, _shape_idx: int, slot_index: int, item_type: String) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not shop_item_dragging:
				_start_shop_slot_item_drag(slot_index, item_type)


func _start_shop_slot_item_drag(slot_index: int, item_type: String) -> void:
	var sprite = get_node_or_null("ShopItemSprite" + str(slot_index))
	if not sprite:
		return
	
	shop_item_dragging = true
	shop_item_drag_data = {"slot_index": slot_index, "item_type": item_type}
	
	shop_item_drag_sprite = Sprite2D.new()
	shop_item_drag_sprite.texture = load(ITEM_TYPES[item_type].texture)
	shop_item_drag_sprite.position = get_global_mouse_position()
	shop_item_drag_sprite.scale = Vector2(1.5, 1.5)
	shop_item_drag_sprite.z_index = 200
	add_child(shop_item_drag_sprite)
	
	sprite.modulate.a = 0.3





func _end_shop_item_drag() -> void:
	if not shop_item_dragging:
		return
	
	var mouse_pos = get_global_mouse_position()
	var dropped_on_buy = buy_slot and mouse_pos.distance_to(buy_slot.global_position) < 80
	
	if dropped_on_buy and shop_item_drag_data.size() > 0:
		_buy_shop_slot_item(shop_item_drag_data.slot_index, shop_item_drag_data.item_type)
	else:
		var sprite = get_node_or_null("ShopItemSprite" + str(shop_item_drag_data.slot_index))
		if sprite:
			sprite.modulate.a = 1.0
	
	if shop_item_drag_sprite:
		shop_item_drag_sprite.queue_free()
		shop_item_drag_sprite = null
	
	shop_item_dragging = false
	shop_item_drag_data = {}
	
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))


func _buy_shop_slot_item(slot_index: int, item_type: String) -> void:
	var item_data = ITEM_TYPES[item_type]
	# THE MERCHANT CHALLENGE - Free items
	var price = item_data.price
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		price = 0
	
	if coins < price:
		_complete_typing_instantly()
		_add_dialogue("Not enough coins! Need " + str(price) + " coins.")
		_add_dialogue("")
		var sprite = get_node_or_null("ShopItemSprite" + str(slot_index))
		if sprite:
			sprite.modulate.a = 1.0
		return
	
	if _count_items() >= 3:
		_complete_typing_instantly()
		_add_dialogue("Your item slots are full!")
		_add_dialogue("")
		var sprite = get_node_or_null("ShopItemSprite" + str(slot_index))
		if sprite:
			sprite.modulate.a = 1.0
		return
	
	shop_purchased_something = true
	
	SoundManager.play("buy_sell", -3.0)
	
	if price > 0:
		_animate_coins_to_joker_sequential(price)
	
	if _add_item_to_inventory(item_type):
		if price == 0:
			_add_dialogue("You take " + item_data.name + " for free!")
		else:
			_add_dialogue("You purchased " + item_data.name + " for " + str(price) + " coins!")
		_add_dialogue("")
		
		# Remove from shop
		var sprite = get_node_or_null("ShopItemSprite" + str(slot_index))
		if sprite:
			sprite.queue_free()
		var area = get_node_or_null("ShopItemArea" + str(slot_index))
		if area:
			area.queue_free()
		var price_lbl = get_node_or_null("ShopItemPrice" + str(slot_index))
		if price_lbl:
			price_lbl.queue_free()
		var name_lbl = get_node_or_null("ShopItemName" + str(slot_index))
		if name_lbl:
			name_lbl.queue_free()
		
		shop_items_in_shop.erase(slot_index)
		shop_item_hover_data.erase(slot_index)
		
		_update_card_slots()
		_update_ui()



func _reroll_shop() -> void:
	# THE MERCHANT CHALLENGE - No rerolls
	if _is_reroll_blocked_by_merchant():
		_complete_typing_instantly()
		_add_dialogue("The Merchant's deal forbids rerolls!")
		_add_dialogue("")
		return
	
	if coins < shop_reroll_cost:
		_complete_typing_instantly()
		_add_dialogue("Not enough coins! Need " + str(shop_reroll_cost) + " coins.")
		_add_dialogue("")
		return
	
	_animate_coins_to_joker_sequential(shop_reroll_cost)
	
	_add_dialogue("The Trader shuffles their wares...")
	_add_dialogue("")
	
	shop_reroll_cost += 5
	
	# Update reroll button text
	var reroll_btn = get_node_or_null("ShopRerollBtn")
	if reroll_btn:
		reroll_btn.text = "Reroll: " + str(shop_reroll_cost) + "c"
	
	# Generate new inventory (this replaces old saved inventory)
	_generate_shop_inventory()


func _close_trader_shop() -> void:
	
	SoundManager.play("leave_button", -3.0)  # Play leave sound
	
	shop_active = false
	selected_shop_card = null
	shop_card_prices.clear()
	
	print("Closing shop - slot_machine_spinning: ", slot_machine_spinning)
	
	if slot_machine_spinning:
		print("Animation was playing, will reroll next time")
		joker_has_shop = false
		joker_shop_inventory.clear()
		slot_machine_spinning = false
	else:
		_save_shop_inventory()
		print("Saved inventory, size: ", joker_shop_inventory.size())
	
	if buy_button:
		buy_button.queue_free()
		buy_button = null
	
	for card in shop_cards:
		if is_instance_valid(card):
			room_cards.erase(card)
			card.queue_free()
	shop_cards.clear()
	
	for node in shop_item_nodes:
		if is_instance_valid(node):
			node.queue_free()
	shop_item_nodes.clear()
	
	shop_item_hover_data.clear()
	shop_items_in_shop.clear()
	shop_item_type = ""
	
	var close_btn = get_node_or_null("ShopCloseBtn")
	if close_btn:
		close_btn.queue_free()
	
	var reroll_btn = get_node_or_null("ShopRerollBtn")
	if reroll_btn:
		reroll_btn.queue_free()
	
	if shop_purchased_something:
		if equipped_joker and is_instance_valid(equipped_joker):
			_add_to_discard_pile(equipped_joker)
			equipped_joker = null
			if joker_slot_sprite:
				joker_slot_sprite.visible = true
			joker_shop_inventory.clear()
			joker_has_shop = false
			joker_instance_id = -1
			rooms_since_joker_discarded = 0
		_add_dialogue("The Trader departs with your coins...")
		_add_dialogue("")
	else:
		_add_dialogue("The Trader nods and waits for your return...")
		_add_dialogue("")
	
	shop_purchased_something = false
	
	# Restore room cards from saved state
	var room_positions = _get_room_positions()
	for i in range(shop_saved_room_cards.size()):
		var card_data = shop_saved_room_cards[i]
		var card_instance = CardScene.instantiate()
		add_child(card_instance)
		card_instance.setup(card_data.suit, int(card_data.value))
		card_instance.position = room_positions[i]
		card_instance.original_position = room_positions[i]
		card_instance.is_in_room = true
		card_instance.card_picked_up.connect(_on_card_picked_up)
		card_instance.card_released.connect(_on_card_released)
		room_cards.append(card_instance)
		
		if card_data.get("is_armored", false):
			card_instance.set_armored(true)
		if card_data.get("is_powered", false):
			card_instance.set_powered(true, card_data.value)
		if card_data.get("poisoned", false):
			card_instance.set_meta("poisoned", true)
			card_instance.set_meta("original_value", int(card_data.get("original_value", card_data.value)))
	
	shop_saved_room_cards.clear()
	
	_update_card_slots()
	_update_ui()


func _save_shop_inventory() -> void:
	joker_shop_inventory.clear()
	
	# Save items (check which slots still have items)
	for i in range(5):
		var sprite = get_node_or_null("ShopItemSprite" + str(i))
		var area = get_node_or_null("ShopItemArea" + str(i))
		
		if sprite and is_instance_valid(sprite) and area and is_instance_valid(area):
			var item_type = area.get_meta("item_type") if area.has_meta("item_type") else ""
			if item_type != "":
				joker_shop_inventory.append({"slot": i, "type": "item", "item_type": item_type})
				print("Saved item: ", item_type, " in slot ", i)
	
	# Save cards
	for card in shop_cards:
		if is_instance_valid(card) and card.has_meta("shop_slot"):
			var slot = card.get_meta("shop_slot")
			var price = card.get_meta("shop_price") if card.has_meta("shop_price") else card.value
			joker_shop_inventory.append({
				"slot": slot, 
				"type": "card", 
				"data": {"suit": card.suit, "value": card.value, "price": price}
			})
			print("Saved card: ", card.suit, " ", card.value, " in slot ", slot)


func _restore_shop_inventory() -> void:
	# Clear existing shop content
	for card in shop_cards:
		if is_instance_valid(card):
			room_cards.erase(card)
			card.queue_free()
	shop_cards.clear()
	
	for node in shop_item_nodes:
		if is_instance_valid(node):
			node.queue_free()
	shop_item_nodes.clear()
	
	shop_item_hover_data.clear()
	shop_items_in_shop.clear()
	
	var room_positions = _get_room_positions()
	var deck_pos = _get_deck_position()
	
	# Restore each saved slot
	for saved in joker_shop_inventory:
		var slot_index = saved.slot
		if slot_index >= room_positions.size():
			continue
		
		var position = room_positions[slot_index]
		
		print("Restoring slot ", slot_index, ": ", saved.type)
		
		if saved.type == "item":
			_create_shop_slot_item(slot_index, position, saved.item_type)
		else:
			_create_shop_slot_card(slot_index, position, saved.data, deck_pos)

func _hide_room_items() -> void:
	for item_node in room_item_nodes:
		if is_instance_valid(item_node):
			item_node.visible = false
			item_node.set_meta("is_in_room", false)


# ============================================
# NEW: Show room items (after shop closes)
# ============================================
func _show_room_items() -> void:
	var room_positions = _get_room_positions()
	
	for i in range(room_item_nodes.size()):
		var item_node = room_item_nodes[i]
		if is_instance_valid(item_node):
			item_node.visible = true
			item_node.set_meta("is_in_room", true)
			
			# Reposition to proper slot (after restored cards)
			var slot_index = room_cards.size() + i
			if slot_index < room_positions.size():
				var target_pos = room_positions[slot_index]
				item_node.position = target_pos
				item_node.set_meta("original_position", target_pos)

func _add_shop_item(position: Vector2) -> void:
	var item_keys = ITEM_TYPES.keys()
	var random_item = item_keys[randi() % item_keys.size()]
	shop_item_type = random_item
	
	var item_data = ITEM_TYPES[random_item]
	shop_item_original_pos = position
	
	shop_item_sprite = Sprite2D.new()
	shop_item_sprite.texture = load(item_data.texture)
	shop_item_sprite.position = position
	shop_item_sprite.scale = Vector2(1.5, 1.5)  # Reduced from 2.5
	shop_item_sprite.z_index = 10
	add_child(shop_item_sprite)
	
	shop_item_area = Area2D.new()
	shop_item_area.name = "ShopItemArea"
	shop_item_area.position = position
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(40, 40)  # Reduced from 50
	collision.shape = shape
	shop_item_area.add_child(collision)
	shop_item_area.input_event.connect(_on_shop_item_input)
	add_child(shop_item_area)
	
	var price_label = Label.new()
	price_label.name = "ShopItemPrice"
	price_label.text = str(item_data.price) + "c"
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.position = Vector2(position.x - 30, position.y + 30)
	price_label.size = Vector2(60, 25)
	price_label.add_theme_font_size_override("font_size", 12)
	price_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	price_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	add_child(price_label)
	
	var name_label = Label.new()
	name_label.name = "ShopItemName"
	name_label.text = item_data.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(position.x - 50, position.y - 40)
	name_label.size = Vector2(100, 25)
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	name_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.6))
	add_child(name_label)


# Replace the _on_shop_item_clicked function with this:
func _on_shop_item_input(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not shop_item_dragging and shop_item_type != "":
				_start_shop_item_drag()


func _start_shop_item_drag() -> void:
	if shop_item_type == "" or shop_item_sprite == null:
		return
	
	shop_item_dragging = true
	shop_item_original_pos = shop_item_sprite.position
	
	# Create drag sprite
	shop_item_drag_sprite = Sprite2D.new()
	shop_item_drag_sprite.texture = load(ITEM_TYPES[shop_item_type].texture)
	shop_item_drag_sprite.position = get_global_mouse_position()
	shop_item_drag_sprite.scale = Vector2(2.5, 2.5)
	shop_item_drag_sprite.z_index = 200
	add_child(shop_item_drag_sprite)
	
	# Hide original sprite
	shop_item_sprite.modulate.a = 0.3


func _update_shop_item_drag() -> void:
	if shop_item_dragging and shop_item_drag_sprite:
		shop_item_drag_sprite.position = get_global_mouse_position()
		
		var mouse_pos = get_global_mouse_position()
		var near_buy = buy_slot and mouse_pos.distance_to(buy_slot.global_position) < 80
		
		var buy_dollar = get_node_or_null("BuyDollarSign")
		if buy_dollar:
			if near_buy:
				buy_dollar.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
				shop_item_drag_sprite.modulate = Color(1.3, 1.3, 0.7)
			else:
				buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))
				shop_item_drag_sprite.modulate = Color(1, 1, 1)



func _buy_shop_item() -> void:
	if shop_item_type == "":
		return
	
	var item_data = ITEM_TYPES[shop_item_type]
	# THE MERCHANT CHALLENGE - Free items
	var price = item_data.price
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		price = 0
	
	if coins < price:
		_complete_typing_instantly()
		_add_dialogue("Not enough coins! Need " + str(price) + " coins.")
		_add_dialogue("")
		if shop_item_sprite:
			shop_item_sprite.modulate.a = 1.0
		return
	
	if _count_items() >= 3:
		_complete_typing_instantly()
		_add_dialogue("Your item slots are full!")
		_add_dialogue("")
		if shop_item_sprite:
			shop_item_sprite.modulate.a = 1.0
		return
	
	shop_purchased_something = true
	
	SoundManager.play("buy_sell", -3.0)
	
	if price > 0:
		_animate_coins_to_joker_sequential(price)
	
	if _add_item_to_inventory(shop_item_type):
		if price == 0:
			_add_dialogue("You take " + item_data.name + " for free!")
		else:
			_add_dialogue("You purchased " + item_data.name + " for " + str(price) + " coins!")
		_add_dialogue("")
		
		if shop_item_sprite:
			shop_item_sprite.queue_free()
			shop_item_sprite = null
		if shop_item_area:
			shop_item_area.queue_free()
			shop_item_area = null
		var price_label = get_node_or_null("ShopItemPrice")
		if price_label:
			price_label.queue_free()
		var name_label = get_node_or_null("ShopItemName")
		if name_label:
			name_label.queue_free()
		
		shop_item_type = ""

func _animate_coins_to_joker_sequential(amount: int) -> void:
	var coins_to_remove = min(amount, coin_nodes.size())
	
	for i in range(coins_to_remove):
		var delay = i * 0.08
		var timer = get_tree().create_timer(delay)
		timer.timeout.connect(func():
			if coin_nodes.size() > 0:
				var coin = coin_nodes.pop_back()
				if is_instance_valid(coin):
					var tween = create_tween()
					tween.tween_property(coin, "position", joker_slot.global_position, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
					tween.tween_property(coin, "scale", Vector2(0.1, 0.1), 0.1)
					tween.tween_callback(func():
						SoundManager.play("blop", -3.0)
						coin.queue_free()
					)
		)
	
	var final_timer = get_tree().create_timer(coins_to_remove * 0.08 + 0.3)
	final_timer.timeout.connect(func():
		coins -= amount
		coins = max(0, coins)
		_update_coin_label()
	)



func _buy_card(card: Node) -> void:
	var base_price = card.get_meta("shop_price") if card.has_meta("shop_price") else card.value
	# THE MERCHANT CHALLENGE - Free items
	var price = base_price
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		price = 0
	
	if coins < price:
		_complete_typing_instantly()
		_add_dialogue("Not enough coins! Need " + str(price) + " coins.")
		_add_dialogue("")
		var tween = create_tween()
		tween.tween_property(card, "global_position", card.original_position, 0.2).set_ease(Tween.EASE_OUT)
		return
	
	shop_purchased_something = true
	
	if price > 0:
		_animate_coins_to_joker_sequential(price)
	
	if price == 0:
		_add_dialogue("You take a card for free!")
	else:
		_add_dialogue("You purchase a card for " + str(price) + " coins!")
	_add_dialogue("")
	
	SoundManager.play("buy_sell", -3.0)
	
	# Remove from shop
	shop_cards.erase(card)
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	
	# Add to bought cards pile
	bought_cards_pile.append({"suit": card.suit, "value": card.value})
	_update_bought_cards_visual()
	
	card.queue_free()
	
	_update_card_slots()
	_update_ui()


func _get_drop_target(card: Node) -> String:
	# Use mouse position for more reliable web detection
	var mouse_pos = get_global_mouse_position()
	var drop_radius = 90  # Increased from 80 for better web touch/click detection
	
	# Shop buy slot
	if shop_active and buy_slot:
		if mouse_pos.distance_to(buy_slot.global_position) < drop_radius:
			return "buy"
		return ""
	
	# Joker slot (Hard mode)
	if joker_slot and mouse_pos.distance_to(joker_slot.global_position) < drop_radius:
		if card.is_joker():
			return "joker"
	
	# Sell slot (Hard mode)
	if sell_slot and mouse_pos.distance_to(sell_slot.global_position) < drop_radius:
		if card.is_joker() or card.is_weapon() or card.is_potion():
			return "sell"
	
	# Special weapon slot (Hard mode)
	if GameData.current_mode == GameData.GameMode.HARD and special_weapon_slot_bg:
		var special_pos = _get_special_weapon_slot_position()
		if mouse_pos.distance_to(special_pos) < drop_radius:
			if card.is_weapon() and special_weapon_data.size() > 0:
				return "special_weapon_enhance"
			if card.is_monster() and special_weapon_data.size() > 0 and not special_weapon_used_this_room:
				return "special_weapon_attack"
			if card.suit == "door" and special_weapon_data.size() > 0 and not special_weapon_used_this_room:
				return "special_weapon_door"
	
	# Hand slot (bare hand attacks)
	if mouse_pos.distance_to(hand_slot.global_position) < drop_radius:
		if card.is_monster() or card.suit == "door":
			return "hand"
	
	# Weapon slot
	if mouse_pos.distance_to(weapon_slot.global_position) < drop_radius:
		if card.is_weapon():
			return "weapon"
		if (card.is_monster() or card.suit == "door") and equipped_weapon:
			return "weapon"
	
	# Health/potion slot
	if mouse_pos.distance_to(health_icon.global_position) < drop_radius:
		if card.is_potion():
			return "health"
	
	return ""

func _is_over_special_weapon(pos: Vector2) -> bool:
	if not special_weapon_slot_bg:
		return false
	
	var special_pos = _get_special_weapon_slot_position()
	var rect = Rect2(special_pos.x - 45, special_pos.y - 60, 90, 120)
	return rect.has_point(pos)

func _update_drop_zone_highlights(card: Node) -> void:
	# Use mouse position for consistent behavior with drop detection
	var mouse_pos = get_global_mouse_position()
	var drop_radius = 90  # Match the drop detection radius
	
	var near_hand = mouse_pos.distance_to(hand_slot.global_position) < drop_radius
	var near_weapon = mouse_pos.distance_to(weapon_slot.global_position) < drop_radius
	var near_health = mouse_pos.distance_to(health_icon.global_position) < drop_radius
	var near_sell = sell_slot and mouse_pos.distance_to(sell_slot.global_position) < drop_radius
	var near_joker = joker_slot and mouse_pos.distance_to(joker_slot.global_position) < drop_radius
	var near_buy = buy_slot and mouse_pos.distance_to(buy_slot.global_position) < drop_radius
	
	# Check special weapon slot
	var near_special = false
	if GameData.current_mode == GameData.GameMode.HARD and special_weapon_slot_bg:
		var special_pos = _get_special_weapon_slot_position()
		near_special = mouse_pos.distance_to(special_pos) < drop_radius
	
	# Door can be dropped on hand, weapon (if equipped), or special weapon
	var is_door = card.suit == "door"
	
	var hand_valid = near_hand and (card.is_monster() or is_door) and not shop_active
	var weapon_valid = near_weapon and (card.is_weapon() or ((card.is_monster() or is_door) and equipped_weapon)) and not shop_active
	var health_valid = near_health and card.is_potion() and not shop_active
	var sell_valid = near_sell and (card.is_joker() or card.is_weapon() or card.is_potion()) and not shop_active
	var joker_valid = near_joker and card.is_joker() and not shop_active
	var buy_valid = near_buy and shop_active
	var special_valid = near_special and not shop_active and (
		(card.is_weapon() and special_weapon_data.size() > 0) or
		(card.is_monster() and special_weapon_data.size() > 0 and not special_weapon_used_this_room) or
		(is_door and special_weapon_data.size() > 0 and not special_weapon_used_this_room)
	)
	
	# Reset all highlights first
	hand_slot.modulate = Color(1, 1, 1)
	weapon_slot.modulate = Color(1, 1, 1)
	health_icon.modulate = Color(1, 1, 1)
	health_icon.scale = Vector2(4, 4)
	
	if sell_slot_sprite:
		sell_slot_sprite.modulate = Color(1, 1, 1)
	if joker_slot:
		joker_slot.modulate = Color(1, 1, 1)
	if buy_slot:
		buy_slot.modulate = Color(1, 1, 1)
	if special_weapon_slot_bg:
		# Don't reset color here, it's managed by _update_special_weapon_slot_ui
		pass
	
	# Apply green highlight to valid targets
	var highlight_color = Color(0.5, 1.0, 0.5)  # Green
	var invalid_color = Color(1.0, 0.5, 0.5)  # Red
	
	if hand_valid:
		hand_slot.modulate = highlight_color
	elif near_hand and not shop_active:
		hand_slot.modulate = invalid_color
	
	if weapon_valid:
		weapon_slot.modulate = highlight_color
	elif near_weapon and not shop_active:
		weapon_slot.modulate = invalid_color
	
	if health_valid:
		health_icon.modulate = highlight_color
		health_icon.scale = Vector2(4.5, 4.5)
	elif near_health and not shop_active:
		health_icon.modulate = invalid_color
	
	if sell_valid and sell_slot_sprite:
		sell_slot_sprite.modulate = highlight_color
	
	if joker_valid and joker_slot:
		joker_slot.modulate = highlight_color
	
	if buy_valid and buy_slot:
		buy_slot.modulate = highlight_color
	
	if special_valid and special_weapon_slot_bg:
		special_weapon_slot_bg.color = Color(0.2, 0.4, 0.2, 0.9)  # Green tint

func _clear_drop_zone_highlights() -> void:
	hand_slot.modulate = Color(1, 1, 1)
	weapon_slot.modulate = Color(1, 1, 1)
	health_icon.modulate = Color(1, 1, 1)
	health_icon.scale = Vector2(4, 4)
	
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.add_theme_color_override("font_color", Color(0.1, 0.4, 0.1))
	
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.add_theme_color_override("font_color", Color(0.4, 0.3, 0.1))
	
	if joker_slot_sprite and not equipped_joker:
		joker_slot_sprite.modulate = Color(0.3, 0.3, 0.3, 0.5)
	
	if dragged_card and is_instance_valid(dragged_card):
		dragged_card.modulate = Color(1, 1, 1)








func _attack_bare_hand(card: Node) -> void:
	_complete_typing_instantly()
	SoundManager.play("monster", -3.0)
	var damage = card.value
	
	if shield_active and damage > 0:
		SoundManager.play("shield", -3.0)
		_add_dialogue("You attack the monster of strength " + str(card.value) + " with your bare hands!")
		if card.is_armored:
			_add_dialogue("You punch through the armor with sheer force!")
		_add_dialogue_orange("Your shield blocks the attack!")
		damage = 0
		shield_active = false
		_hide_shield_visual()
	else:
		_add_dialogue("You attack the monster of strength " + str(card.value) + " with your bare hands!")
		if card.is_armored:
			_add_dialogue("You punch through the armor with sheer force!")
		_add_dialogue_orange("You take " + str(damage) + " damage!")
	
	last_action = {"type": "damage", "amount": damage, "card_data": {"suit": card.suit, "value": card.value}}
	
	player_health -= damage
	

	_apply_deck_of_thieves_penalty(damage) 
	
	if player_health <= 0:
		_check_phoenix_feather()
	
	if damage > 0:
		_show_damage_popup(hand_slot.global_position, damage)
	else:
		_show_zero_damage_popup(hand_slot.global_position)
	
	stats_damage_taken += damage
	stats_damage_dealt += card.value
	stats_monsters_defeated += 1
	defeated_cards_data.append({"suit": card.suit, "value": card.value})
	
	_add_dialogue("")
	
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	_add_to_discard_pile(card)
	_mark_interaction()
	_update_card_slots()
	_check_room_refill()
	_update_ui_no_health()



func _attack_with_weapon(card: Node) -> void:
	if weapon_max_target > 0 and card.value >= weapon_max_target:
		_complete_typing_instantly()
		_add_dialogue_orange("Your weapon can only hit monsters below " + str(weapon_max_target) + "!")
		card.global_position = card.original_position
		return
	
	if card.is_armored and equipped_weapon.value < 6:
		_complete_typing_instantly()
		_add_dialogue_orange("Your weapon is too weak to pierce the armor!")
		_add_dialogue("You need a weapon with 6+ power to damage it.")
		_add_dialogue("")
		card.global_position = card.original_position
		return
	
	_complete_typing_instantly()
	SoundManager.play("monster", -3.0)
	
	var weapon_power = equipped_weapon.value
	var damage = max(0, card.value - weapon_power)
	
	last_action = {"type": "damage", "amount": damage, "card_data": {"suit": card.suit, "value": card.value}}
	
	player_health -= damage
	_apply_deck_of_thieves_penalty(damage)
	if player_health <= 0:
		_check_phoenix_feather()
	
	if damage > 0:
		_show_damage_popup(weapon_slot.global_position, damage)
	else:
		_show_zero_damage_popup(weapon_slot.global_position)
	
	stats_damage_taken += damage
	stats_damage_dealt += card.value
	stats_monsters_defeated += 1
	defeated_cards_data.append({"suit": card.suit, "value": card.value})
	
	_add_dialogue("You strike the monster of strength " + str(card.value) + " with your weapon!")
	if card.is_armored:
		_add_dialogue("Your weapon pierces through the armor!")
	if damage > 0:
		_add_dialogue_orange("The monster fights back! You take " + str(damage) + " damage.")
	else:
		_add_dialogue("A clean hit! You take no damage.")
	
	weapon_max_target = card.value
	_add_dialogue_orange("Your weapon can now only hit monsters below " + str(weapon_max_target) + ".")
	
	room_cards.erase(card)
	card.is_in_room = false
	card.card_picked_up.disconnect(_on_card_picked_up)
	card.card_released.disconnect(_on_card_released)
	
	if last_monster_card and is_instance_valid(last_monster_card):
		_add_to_discard_pile(last_monster_card)
	
	card.position = _get_last_monster_position()
	card.z_index = 50
	last_monster_card = card
	
	var weapon_destroyed = card.value == 2
	
	if weapon_destroyed:
		_add_dialogue("Your weapon shatters after killing the weakest monster!")
		if equipped_weapon and is_instance_valid(equipped_weapon):
			_add_to_discard_pile(equipped_weapon)
			equipped_weapon = null
		if last_monster_card and is_instance_valid(last_monster_card):
			_add_to_discard_pile(last_monster_card)
			last_monster_card = null
		weapon_max_target = 0
	
	_add_dialogue("")
	
	_mark_interaction()
	_update_card_slots()
	_check_room_refill()
	_update_ui_no_health()




func _equip_weapon(card: Node) -> void:
	
	_complete_typing_instantly()
	SoundManager.play("weapon_slot", -3.0)  # Play weapon slot sound
	
	if equipped_weapon and is_instance_valid(equipped_weapon):
		_add_dialogue("You discard your old weapon.")
		_add_to_discard_pile(equipped_weapon)
		equipped_weapon = null
	
	if last_monster_card and is_instance_valid(last_monster_card):
		_add_to_discard_pile(last_monster_card)
		last_monster_card = null
	
	room_cards.erase(card)
	card.is_in_room = false
	card.card_picked_up.disconnect(_on_card_picked_up)
	card.card_released.disconnect(_on_card_released)
	
	card.global_position = weapon_slot.global_position
	equipped_weapon = card
	weapon_max_target = 0
	
	_add_dialogue("You pick up a weapon of power " + str(card.value) + "!")
	_add_dialogue("")
	
	_mark_interaction()
	_update_card_slots()
	
	if not using_bought_cards:
		_check_room_refill()
	
	_update_ui()

func _use_potion(card: Node) -> void:
	
	_complete_typing_instantly()
	
	SoundManager.play("potion", -3.0)  # Play potion/heal sound
	
	var heal_amount = card.value
	var actual_heal = min(heal_amount, max_health - player_health)
	var old_health = player_health
	player_health += actual_heal
	
	# Store last action for hourglass
	last_action = {"type": "heal", "amount": actual_heal, "card_data": {"suit": card.suit, "value": card.value}}
	
	_add_dialogue("You drink a potion of strength " + str(card.value) + "!")
	if actual_heal > 0:
		_show_heal_popup(health_icon.global_position, actual_heal)
		_add_dialogue_orange("You recover " + str(actual_heal) + " health.")
	else:
		_add_dialogue("You're already at full health!")
	_add_dialogue("")
	
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	_add_to_discard_pile(card)
	_mark_interaction()
	_update_card_slots()
	
	if not using_bought_cards:
		_check_room_refill()
	
	_update_ui_no_health()

func _mark_interaction() -> void:
	cards_interacted_this_room = true
	can_reroll = false

func _check_room_refill() -> void:
	if game_over:
		return
	
	var total_room_elements = room_cards.size() + room_item_nodes.size()
	
	if total_room_elements > 1:
		_update_remaining_card_state()
		return
	
	if total_room_elements == 1 and deck.size() > 0:
		special_weapon_used_this_room = false
		_update_special_weapon_slot_ui()
		var remaining_is_card = room_cards.size() == 1
		var remaining_is_item = room_item_nodes.size() == 1
		var remaining_card = room_cards[0] if remaining_is_card else null
		var remaining_item = room_item_nodes[0] if remaining_is_item else null
		
		if remaining_is_card:
			room_cards.clear()
		
		if GameData.current_mode == GameData.GameMode.HARD:
			_spawn_room_completion_coin()
			_add_dialogue("You find a coin as you clear the room!")
			if equipped_joker and is_instance_valid(equipped_joker):
				_add_dialogue("The Joker's presence brings extra fortune!")
		
		_add_dialogue("You leave one behind and move deeper...")
		_add_dialogue("")
		
		var room_positions = _get_room_positions()
		var deck_pos = _get_deck_position()
		var cards_to_deal = min(cards_per_room - 1, deck.size())
		
		if remaining_is_card:
			var tween = create_tween()
			tween.tween_property(remaining_card, "position", room_positions[0], 0.2)
			remaining_card.original_position = room_positions[0]
			room_cards.append(remaining_card)
		elif remaining_is_item:
			var tween = create_tween()
			tween.tween_property(remaining_item, "position", room_positions[0], 0.2)
			remaining_item.set_meta("original_position", room_positions[0])
		
		room_count += 1
		var dealt_cards_data = []
		
		if remaining_is_card:
			dealt_cards_data.append({"suit": remaining_card.suit, "value": remaining_card.value})
		
		var start_slot = 1
		
		var spawn_joker = false
		var joker_type = 0
		if GameData.current_mode == GameData.GameMode.HARD:
			# === NO JOKERS CHALLENGE ===
			if GameData.active_challenge != GameData.Challenge.NO_JOKERS:
				if not equipped_joker or not is_instance_valid(equipped_joker):
					rooms_since_joker_discarded += 1
					if rooms_since_joker_discarded >= 5 and rooms_since_joker_discarded % 5 == 0:
						spawn_joker = true
						joker_type = 0 if randf() > 0.5 else 1
						cards_to_deal -= 1
		
		var spawn_item_in_room = _should_spawn_room_item() and not remaining_is_item and not spawn_joker
		var item_slot_index = -1
		var item_type_to_spawn = ""
		
		if spawn_item_in_room and cards_to_deal > 1:
			item_slot_index = start_slot + cards_to_deal - 1
			var available_items = ITEM_TYPES.keys()
			item_type_to_spawn = available_items[randi() % available_items.size()]
			cards_to_deal -= 1
			floor_items_spawned += 1
		
		for i in range(cards_to_deal):
			var card_data = deck.pop_front()
			dealt_cards_data.append(card_data)
			var card_instance = CardScene.instantiate()
			add_child(card_instance)
			card_instance.setup(card_data.suit, card_data.value)
			card_instance.position = deck_pos
			card_instance.card_picked_up.connect(_on_card_picked_up)
			card_instance.card_released.connect(_on_card_released)
			card_instance.animate_to_position(room_positions[start_slot + i], 0.3, i * 0.1)
			room_cards.append(card_instance)
			_apply_poison_from_data(card_instance, card_data, i * 0.1)
			
			if card_data.get("is_powered", false) and not card_instance.is_powered:
				card_instance.set_powered(true, card_data.value)
			
			if card_data.get("is_armored", false) and not card_instance.is_armored:
				card_instance.set_armored(true)
		
		if spawn_joker:
			var joker_slot_idx = start_slot + cards_to_deal
			var joker_delay = cards_to_deal * 0.1
			var joker_instance = CardScene.instantiate()
			add_child(joker_instance)
			
			joker_instance.setup("joker", joker_type)
			joker_instance.position = deck_pos
			joker_instance.card_picked_up.connect(_on_card_picked_up)
			joker_instance.card_released.connect(_on_card_released)
			joker_instance.animate_to_position(room_positions[joker_slot_idx], 0.3, joker_delay)
			room_cards.append(joker_instance)
			
			if joker_type == 0:
				_add_dialogue("A Trader Joker appears!")
			else:
				_add_dialogue("An Armorer Joker appears!")
		
		if item_slot_index >= 0:
			var actual_item_slot = item_slot_index
			if spawn_joker:
				actual_item_slot = start_slot + cards_to_deal + 1
			var item_delay = (cards_to_deal + (1 if spawn_joker else 0)) * 0.1
			_deal_room_item(item_type_to_spawn, room_positions[actual_item_slot], deck_pos, item_delay)
		
		if remaining_is_item:
			var item_type = remaining_item.get_meta("item_type")
			_add_dialogue("The " + ITEM_TYPES[item_type].name + " remains from the previous room...")
		
		if spawn_joker:
			if joker_type == 0:
				_add_dialogue("The Trader offers their services...")
			else:
				_add_dialogue("The Armorer awaits your discards...")
		
		if item_slot_index >= 0:
			_add_dialogue("You notice a " + ITEM_TYPES[item_type_to_spawn].name + " among the cards...")
		
		_show_room_dialogue(dealt_cards_data)
		_change_background_theme()
		
		cards_interacted_this_room = false
		rerolls_used = 0
		free_reroll_used_this_room = false
		earned_free_reroll = true
		paid_reroll_cost = base_reroll_cost
		can_reroll = true
		
		_check_floor_transition()
		_update_deck_visual()
		_update_card_slots()
		_update_ui()
		
		await get_tree().create_timer(0.5).timeout
		_save_room_start_state()
		
	elif total_room_elements == 1 and deck.size() == 0:
		var remaining_is_card = room_cards.size() == 1
		if remaining_is_card:
			var remaining_card = room_cards[0]
			remaining_card.is_in_room = true
		
		if GameData.current_mode == GameData.GameMode.HARD:
			if equipped_joker and is_instance_valid(equipped_joker) and not armorer_equipped:
				_spawn_room_completion_coin()
				_add_dialogue("The Trader flips you a coin for clearing the room!")
		
		_add_dialogue("This is the last card! You must face it.")
		_add_dialogue("")
		_update_card_slots()
		_update_ui()

func _update_remaining_card_state() -> void:
	var total_room_elements = room_cards.size() + room_item_nodes.size()
	
	# Only disable dragging on the last element if there's exactly 1 element total
	# AND there are more cards in the deck (need to leave one behind)
	if total_room_elements == 1 and deck.size() > 0:
		if room_cards.size() == 1 and is_instance_valid(room_cards[0]):
			room_cards[0].is_in_room = false
		# Also disable room item interaction if it's the last element
		if room_item_nodes.size() == 1 and is_instance_valid(room_item_nodes[0]):
			room_item_nodes[0].set_meta("is_in_room", false)
	else:
		for card in room_cards:
			if is_instance_valid(card):
				card.is_in_room = true
		for item in room_item_nodes:
			if is_instance_valid(item):
				item.set_meta("is_in_room", true)

func _check_game_state() -> void:
	if player_health <= 0:
		# Check for phoenix feather
		if _check_phoenix_feather():
			_update_ui()
			return
		_lose_game()
		return
	
	if deck.size() == 0 and room_cards.size() == 0:
		_win_game()
		return

func _on_new_room_pressed() -> void:
	if game_over:
		_start_game()
		return
	
	if using_bought_cards:
		_return_from_bought_cards()
		return
	
	if not cards_interacted_this_room:
		# THE MERCHANT CHALLENGE - No rerolls allowed
		if _is_reroll_blocked_by_merchant():
			_complete_typing_instantly()
			_add_dialogue("The Merchant's deal forbids rerolls!")
			_add_dialogue("")
			return
		
		if GameData.current_mode == GameData.GameMode.HARD:
			# Try free reroll first
			if earned_free_reroll and not free_reroll_used_this_room:
				free_reroll_used_this_room = true
				earned_free_reroll = false
				_add_dialogue("You used your free reroll.")
				_add_dialogue("")
				_perform_reroll()
				return
			# Then try paid reroll
			elif coins >= paid_reroll_cost:
				_animate_coins_to_button(paid_reroll_cost)
				coins -= paid_reroll_cost
				_update_coin_label()
				_add_dialogue("You paid " + str(paid_reroll_cost) + " coins to reroll.")
				_add_dialogue("")
				paid_reroll_cost += reroll_cost_increase
				_perform_reroll()
				return
			else:
				_complete_typing_instantly()
				_add_dialogue("Not enough coins for reroll! Need " + str(paid_reroll_cost) + " coins.")
				_add_dialogue("")
				return
		else:
			# Non-hard mode rerolls
			if rerolls_used < max_rerolls:
				_perform_reroll()
				rerolls_used += 1
				return
	
	_complete_typing_instantly()
	if GameData.current_mode == GameData.GameMode.HARD:
		if cards_interacted_this_room:
			_add_dialogue("You must complete this room first!")
		elif coins < paid_reroll_cost:
			_add_dialogue("Not enough coins for reroll! Need " + str(paid_reroll_cost) + " coins.")
	else:
		if rerolls_used >= max_rerolls:
			_add_dialogue("You've used all your rerolls for this room!")
		elif cards_interacted_this_room:
			_add_dialogue("You must complete this room first!")
	_add_dialogue("")


func _perform_reroll() -> void:
	# Return current room cards to deck - PRESERVE POWERED/ARMORED STATE
	for card in room_cards:
		if is_instance_valid(card):
			var card_data = {
				"suit": card.suit, 
				"value": card.value,
				"is_powered": card.is_powered if "is_powered" in card else false,
				"is_armored": card.is_armored if "is_armored" in card else false
			}
			# Also preserve poison if present
			if card.has_meta("poisoned") and card.get_meta("poisoned"):
				card_data["poisoned"] = true
				card_data["original_value"] = card.get_meta("original_value") if card.has_meta("original_value") else card.value
				card_data["poisoned_value"] = card.value
			deck.append(card_data)
			card.queue_free()
	room_cards.clear()
	
	# Clear room items too
	_clear_room_items()
	
	# Shuffle the deck
	deck.shuffle()
	
	# Deal new room (but don't reset reroll state)
	var old_free_reroll = free_reroll_used_this_room
	var old_paid_cost = paid_reroll_cost
	var old_earned = earned_free_reroll
	
	_deal_room()
	
	# Restore reroll state after deal_room
	free_reroll_used_this_room = old_free_reroll
	paid_reroll_cost = old_paid_cost
	earned_free_reroll = old_earned
	cards_interacted_this_room = false  # Allow another reroll if they have coins





func _apply_poison_from_data(card: Node, card_data: Dictionary, delay: float) -> void:
	if card_data.has("poisoned") and card_data.poisoned:
		print("Will apply poison to card: ", card.suit, " ", card.value)
		
		# Wait for animation to complete before applying poison visual
		var timer = get_tree().create_timer(delay + 0.35)  # Animation is 0.3s + small buffer
		timer.timeout.connect(func():
			if is_instance_valid(card):
				print("Applying poison visual to: ", card.suit, " ", card.value)
				
				# Force card to be face up and update texture
				card.is_face_up = true
				card._update_texture()
				
				card.set_meta("poisoned", true)
				if card_data.has("original_value"):
					card.set_meta("original_value", card_data.original_value)
				card.set_poison_tint(true)
				
				# IMPORTANT: Set the card's actual value to the POISONED value for combat
				# The card was set up with original_value for the texture, but combat uses card.value
				var poisoned_value = card.value  # Default to current value
				if card_data.has("poisoned_value"):
					poisoned_value = card_data.poisoned_value
					card.value = poisoned_value  # Set card value to poisoned value for combat
				
				# Add damage label showing the POISONED value
				var damage_label = Label.new()
				damage_label.name = "PoisonDamageLabel"
				damage_label.text = str(poisoned_value)  # Use poisoned_value, not card.value
				damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				damage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				damage_label.position = Vector2(-20, -20)
				damage_label.size = Vector2(40, 40)
				damage_label.add_theme_font_size_override("font_size", 24)
				damage_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
				damage_label.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
				damage_label.z_index = 100
				card.add_child(damage_label)
		)

func _animate_coins_to_button(amount: int) -> void:
	var coins_to_remove = min(amount, coin_nodes.size())
	var target_pos = new_room_button.global_position if new_room_button else center
	
	for i in range(coins_to_remove):
		var delay = i * 0.08
		var timer = get_tree().create_timer(delay)
		timer.timeout.connect(func():
			if coin_nodes.size() > 0:
				var coin = coin_nodes.pop_back()
				if is_instance_valid(coin):
					var tween = create_tween()
					tween.tween_property(coin, "position", target_pos, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
					tween.tween_property(coin, "scale", Vector2(0.1, 0.1), 0.1)
					tween.tween_callback(func():
						SoundManager.play("blop", -3.0)
						coin.queue_free()
					)
		)

func _return_from_bought_cards() -> void:
	using_bought_cards = false
	
	_add_dialogue("You close your backpack and continue...")
	_add_dialogue("")
	
	bought_cards_pile.clear()
	for card in room_cards:
		if card.has_meta("from_bought") and card.get_meta("from_bought"):
			bought_cards_pile.append({"suit": card.suit, "value": card.value})
			card.queue_free()
	
	var non_bought_cards = []
	for card in room_cards:
		if not (card.has_meta("from_bought") and card.get_meta("from_bought")):
			non_bought_cards.append(card)
	room_cards.clear()
	
	for card in non_bought_cards:
		if is_instance_valid(card):
			card.queue_free()
	
	var room_positions = _get_room_positions()
	var deck_pos = _get_deck_position()
	
	for i in range(saved_room_cards.size()):
		var card_data = saved_room_cards[i]
		var card_instance = CardScene.instantiate()
		add_child(card_instance)
		card_instance.setup(card_data.suit, card_data.value)
		card_instance.position = deck_pos
		card_instance.is_in_room = true
		card_instance.card_picked_up.connect(_on_card_picked_up)
		card_instance.card_released.connect(_on_card_released)
		card_instance.animate_to_position(room_positions[i], 0.3, i * 0.1)
		room_cards.append(card_instance)
		
		# Restore armored state
		if card_data.get("is_armored", false):
			card_instance.set_armored(true)
		
		# Restore powered state
		if card_data.get("is_powered", false):
			card_instance.set_powered(true, card_data.value)
		
		# Restore poison state
		_apply_poison_from_data(card_instance, card_data, i * 0.1)
	
	saved_room_cards.clear()
	
	# Show room items again
	_show_room_items()
	
	_update_bought_cards_visual()
	_update_card_slots()
	_update_ui()

func _win_game() -> void:
	if armorer_badge and is_instance_valid(armorer_badge):
		armorer_badge.queue_free()
		armorer_badge = null
	
	GameData.delete_saved_run(GameData.current_mode)
	game_over = true
	_start_game_over_transition(true)

func _lose_game() -> void:
	game_over = true
	
	if armorer_badge and is_instance_valid(armorer_badge):
		armorer_badge.queue_free()
		armorer_badge = null
	
	SoundManager.stop_music()
	
	GameData.delete_saved_run(GameData.current_mode)
	
	_start_game_over_transition(false)

func _spawn_room_completion_coin() -> void:
	# THE MERCHANT CHALLENGE - No room completion coins
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		return
	
	if not equipped_joker or not is_instance_valid(equipped_joker):
		return
	
	if armorer_equipped:
		return
	
	var joker_pos = joker_slot.position if joker_slot else center
	var impulse = Vector2(randf_range(-50, 50), randf_range(150, 250))
	_create_coin(joker_pos, impulse)
	
	coins += 1
	stats_coins_collected += 1
	_update_coin_label()
		

func _show_joker_tooltip(card: Node) -> void:
	if joker_tooltip and is_instance_valid(joker_tooltip):
		return
	
	var popup_width = 180
	var popup_height = 75
	
	joker_tooltip = Panel.new()
	joker_tooltip.z_index = 150
	joker_tooltip.size = Vector2(popup_width, popup_height)
	joker_tooltip.position = Vector2(card.global_position.x - popup_width / 2, card.global_position.y - popup_height - 70)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.8, 0.6, 0.2, 0.9)
	joker_tooltip.add_theme_stylebox_override("panel", style)
	
	var label = Label.new()
	
	# Check joker type for different tooltip text - use shorter text
	var joker_type = _get_joker_type(card)
	if joker_type == "armorer":
		label.text = "ARMORER\nCraft weapons\nfrom discards"
	else:
		label.text = "TRADER\nDrag to equip\nClick for shop"
	
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 5
	label.offset_top = 5
	label.offset_right = -5
	label.offset_bottom = -5
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	label.clip_text = true
	
	joker_tooltip.add_child(label)
	add_child(joker_tooltip)
	
	joker_tooltip.modulate.a = 0.0
	joker_tooltip.scale = Vector2(0.8, 0.8)
	joker_tooltip.pivot_offset = Vector2(popup_width / 2, popup_height)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(joker_tooltip, "modulate:a", 1.0, 0.15)
	tween.tween_property(joker_tooltip, "scale", Vector2(1.0, 1.0), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _hide_joker_tooltip() -> void:
	if joker_tooltip and is_instance_valid(joker_tooltip):
		joker_tooltip.queue_free()
		joker_tooltip = null

func _show_damage_popup(position: Vector2, damage: int) -> void:
	var popup = Label.new()
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup.position = Vector2(position.x - 75, position.y - 60)
	popup.size = Vector2(150, 40)
	popup.add_theme_font_size_override("font_size", 24)
	popup.add_theme_font_override("font", balatro_font)
	popup.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	popup.z_index = 200
	popup.modulate = Color(1, 1, 1, 0)
	popup.scale = Vector2(0.5, 0.5)
	popup.text = "-" + str(damage)
	
	add_child(popup)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, 0.1)
	tween.tween_property(popup, "scale", Vector2(1.2, 1.2), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(popup, "position:y", position.y - 110, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.chain().tween_property(popup, "scale", Vector2(1.0, 1.0), 0.1)
	
	_animate_health_change(-damage, popup)

func _show_heal_popup(position: Vector2, heal_amount: int) -> void:
	var popup = Label.new()
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup.position = Vector2(position.x - 75, position.y - 60)
	popup.size = Vector2(150, 40)
	popup.add_theme_font_size_override("font_size", 24)
	popup.add_theme_font_override("font", balatro_font)
	popup.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
	popup.z_index = 200
	popup.modulate = Color(1, 1, 1, 0)
	popup.scale = Vector2(0.5, 0.5)
	popup.text = "+" + str(heal_amount)
	
	add_child(popup)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, 0.1)
	tween.tween_property(popup, "scale", Vector2(1.2, 1.2), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(popup, "position:y", position.y - 110, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.chain().tween_property(popup, "scale", Vector2(1.0, 1.0), 0.1)
	
	_animate_health_change(heal_amount, popup)

func _animate_health_change(amount: int, popup: Label) -> void:
	var steps = abs(amount)
	var step_delay = max(0.03, 0.3 / max(steps, 1))
	var direction = 1 if amount > 0 else -1
	var start_health = player_health - amount
	
	for i in range(steps):
		var timer = get_tree().create_timer(i * step_delay + 0.2)
		timer.timeout.connect(func():
			var current = start_health + (i + 1) * direction
			if health_label:
				health_label.text = str(current) + "/" + str(max_health)
				health_label.modulate = Color(1.5, 0.5, 0.5) if direction < 0 else Color(0.5, 1.5, 0.5)
				var flash_tween = create_tween()
				flash_tween.tween_property(health_label, "modulate", Color(1, 1, 1), 0.1)
		)
	
	var fade_timer = get_tree().create_timer(steps * step_delay + 0.8)
	fade_timer.timeout.connect(func():
		var fade_tween = create_tween()
		fade_tween.tween_property(popup, "modulate:a", 0.0, 0.2)
		fade_tween.tween_property(popup, "position:y", popup.position.y - 30, 0.2)
		fade_tween.tween_callback(popup.queue_free)
	)
	
	
	
func _update_ui() -> void:
	if health_label:
		health_label.text = str(player_health) + "/" + str(max_health)
	
	if deck_count_label:
		deck_count_label.text = str(deck.size())
	
	if weapon_label:
		if equipped_weapon:
			weapon_label.text = "Weapon: " + equipped_weapon.get_display_value()
		else:
			weapon_label.text = "No Weapon"
	
	if room_label:
		if GameData.current_mode == GameData.GameMode.HARD:
			var floor_num = _get_current_floor()
			var floor_title = FLOOR_NAMES.get(floor_num, "Unknown")
			room_label.text = floor_title + "  -  Floor " + str(floor_num) + " Room " + str(room_count)
		else:
			room_label.text = "Room " + str(room_count)
	
	if shop_active:
		new_room_button.visible = false
		return
	
	if game_over:
		new_room_button.text = "Play Again"
		new_room_button.modulate = Color(1, 1, 1)
		new_room_button.disabled = false
		new_room_button.visible = true
	elif using_bought_cards:
		new_room_button.text = "Continue Room"
		new_room_button.modulate = Color(0.7, 1.0, 0.7)
		new_room_button.disabled = false
		new_room_button.visible = true
	elif not cards_interacted_this_room:
		# THE MERCHANT CHALLENGE - Hide reroll button entirely
		if _is_reroll_blocked_by_merchant():
			new_room_button.visible = false
		elif GameData.current_mode == GameData.GameMode.HARD:
			if earned_free_reroll and not free_reroll_used_this_room:
				new_room_button.text = "Reroll (Free)"
				new_room_button.modulate = Color(1, 1, 1)
				new_room_button.disabled = false
				new_room_button.visible = true
			elif coins >= paid_reroll_cost:
				new_room_button.text = "Reroll: " + str(paid_reroll_cost) + " coins"
				new_room_button.modulate = Color(1, 1, 1)
				new_room_button.disabled = false
				new_room_button.visible = true
			else:
				new_room_button.text = "Reroll: " + str(paid_reroll_cost) + " coins"
				new_room_button.modulate = Color(0.5, 0.5, 0.5)
				new_room_button.disabled = true
				new_room_button.visible = true
		else:
			if rerolls_used < max_rerolls:
				var remaining = max_rerolls - rerolls_used
				new_room_button.text = "Reroll (" + str(remaining) + ")"
				new_room_button.modulate = Color(1, 1, 1)
				new_room_button.disabled = false
				new_room_button.visible = true
			else:
				new_room_button.visible = false
	else:
		new_room_button.visible = false


func _update_ui_no_health() -> void:
	if deck_count_label:
		deck_count_label.text = str(deck.size())
	
	if weapon_label:
		if equipped_weapon:
			weapon_label.text = "Weapon: " + equipped_weapon.get_display_value()
		else:
			weapon_label.text = "No Weapon"
	
	if room_label:
		if GameData.current_mode == GameData.GameMode.HARD:
			var floor_num = _get_current_floor()
			var floor_title = FLOOR_NAMES.get(floor_num, "Unknown")
			room_label.text = floor_title + "  -  Floor " + str(floor_num) + " Room " + str(room_count)
		else:
			room_label.text = "Room " + str(room_count)
	
	if shop_active:
		new_room_button.visible = false
		return
	
	if game_over:
		new_room_button.text = "Play Again"
		new_room_button.modulate = Color(1, 1, 1)
		new_room_button.disabled = false
		new_room_button.visible = true
	elif using_bought_cards:
		new_room_button.text = "Continue Room"
		new_room_button.modulate = Color(0.7, 1.0, 0.7)
		new_room_button.disabled = false
		new_room_button.visible = true
	elif not cards_interacted_this_room:
		# THE MERCHANT CHALLENGE - Hide reroll button entirely
		if _is_reroll_blocked_by_merchant():
			new_room_button.visible = false
		elif GameData.current_mode == GameData.GameMode.HARD:
			if earned_free_reroll and not free_reroll_used_this_room:
				new_room_button.text = "Reroll (Free)"
				new_room_button.modulate = Color(1, 1, 1)
				new_room_button.disabled = false
				new_room_button.visible = true
			elif coins >= paid_reroll_cost:
				new_room_button.text = "Reroll: " + str(paid_reroll_cost) + " coins"
				new_room_button.modulate = Color(1, 1, 1)
				new_room_button.disabled = false
				new_room_button.visible = true
			else:
				new_room_button.text = "Reroll: " + str(paid_reroll_cost) + " coins"
				new_room_button.modulate = Color(0.5, 0.5, 0.5)
				new_room_button.disabled = true
				new_room_button.visible = true
		else:
			if rerolls_used < max_rerolls:
				var remaining = max_rerolls - rerolls_used
				new_room_button.text = "Reroll (" + str(remaining) + ")"
				new_room_button.modulate = Color(1, 1, 1)
				new_room_button.disabled = false
				new_room_button.visible = true
			else:
				new_room_button.visible = false
	else:
		new_room_button.visible = false


func _collect_all_scene_elements() -> Array:
	var elements = []
	
	# Room cards
	for card in room_cards:
		if is_instance_valid(card):
			elements.append(card)
	
	# Room items (this was missing!)
	for item in room_item_nodes:
		if is_instance_valid(item):
			elements.append(item)
	
	# Discard pile - use last_discard_card instead of discard_pile_cards
	if last_discard_card and is_instance_valid(last_discard_card):
		elements.append(last_discard_card)
	
	# Deck visual cards
	for card in deck_visual_cards:
		if is_instance_valid(card):
			elements.append(card)
	
	# Equipped weapon
	if equipped_weapon and is_instance_valid(equipped_weapon):
		elements.append(equipped_weapon)
	
	# Last monster card
	if last_monster_card and is_instance_valid(last_monster_card):
		elements.append(last_monster_card)
	
	# Equipped joker
	if equipped_joker and is_instance_valid(equipped_joker):
		elements.append(equipped_joker)
	
	# Hand and weapon slots
	if hand_slot:
		elements.append(hand_slot)
	if weapon_slot:
		elements.append(weapon_slot)
	
	# Coins
	for coin in coin_nodes:
		if is_instance_valid(coin):
			elements.append(coin)
	
	# Old special weapon sprites (if still used)
	for sprite in special_weapon_sprites:
		if sprite and is_instance_valid(sprite):
			elements.append(sprite)
	
	if special_weapon_container and is_instance_valid(special_weapon_container):
		elements.append(special_weapon_container)
	
	# Deck sprites
	if deck_sprite:
		elements.append(deck_sprite)
	if deck_shadow:
		elements.append(deck_shadow)
	
	# Health icon
	if health_icon:
		elements.append(health_icon)
	
	# Joker slot sprite
	if joker_slot_sprite and is_instance_valid(joker_slot_sprite):
		elements.append(joker_slot_sprite)
	
	# Bought cards deck
	if bought_cards_deck_sprite and is_instance_valid(bought_cards_deck_sprite):
		elements.append(bought_cards_deck_sprite)
	if bought_cards_deck_shadow and is_instance_valid(bought_cards_deck_shadow):
		elements.append(bought_cards_deck_shadow)
	
	# Buy label and dollar sign
	if buy_label and is_instance_valid(buy_label):
		elements.append(buy_label)
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar and is_instance_valid(buy_dollar):
		elements.append(buy_dollar)
	
	# Item container
	if item_container and is_instance_valid(item_container):
		elements.append(item_container)
	
	# Sell slot elements
	if sell_slot_sprite and is_instance_valid(sell_slot_sprite):
		elements.append(sell_slot_sprite)
	
	# Special weapon slot elements (NEW!)
	if special_weapon_slot_bg and is_instance_valid(special_weapon_slot_bg):
		elements.append(special_weapon_slot_bg)
	if special_weapon_icon and is_instance_valid(special_weapon_icon):
		elements.append(special_weapon_icon)
	var special_border = get_node_or_null("SpecialWeaponBorder")
	if special_border and is_instance_valid(special_border):
		elements.append(special_border)
	
	return elements

func _start_game_over_transition(won: bool) -> void:
	game_over_active = true
	
	var elements = _collect_all_scene_elements()
	
	# Hide buttons
	if new_room_button:
		new_room_button.visible = false
	if settings_button:
		settings_button.visible = false
	if menu_button:
		menu_button.visible = false
	
	# Hide labels
	if health_label:
		health_label.visible = false
	if weapon_label:
		weapon_label.visible = false
	if deck_count_label:
		deck_count_label.visible = false
	if hand_label:
		hand_label.visible = false
	if discard_label:
		discard_label.visible = false
	if room_label:
		room_label.visible = false
	if dialogue_scroll:
		dialogue_scroll.visible = false
	if coin_label:
		coin_label.visible = false
	if sell_label:
		sell_label.visible = false
	if joker_label:
		joker_label.visible = false
	if bought_cards_label:
		bought_cards_label.visible = false
	if buy_label:
		buy_label.visible = false
	
	# Hide special weapon labels
	if special_weapon_label_node:
		special_weapon_label_node.visible = false
	if special_weapon_recharge_label:
		special_weapon_recharge_label.visible = false
	
	# Hide dollar signs
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.visible = false
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.visible = false
	
	# Hide card slot containers
	for slot in card_slots:
		if slot.container:
			slot.container.visible = false
	
	# Animate all elements to center and shrink (the "void" effect)
	var delay = 0.0
	for element in elements:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(element, "position", center, 0.5 + delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(element, "scale", Vector2(0.01, 0.01), 0.5 + delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(element, "modulate:a", 0.0, 0.3 + delay).set_delay(0.2)
		delay += 0.02
	
	# After animation completes, show the game over screen
	var timer = get_tree().create_timer(1.0)
	timer.timeout.connect(_show_game_over_screen.bind(won))

func _show_game_over_screen(won: bool) -> void:
	# CALCULATE SCORE FIRST - before any cleanup!
	var score_data = _calculate_score(won)
	
	var is_new_best = GameData.update_best_run(
		GameData.current_mode,
		score_data.score,
		stats_coins_collected,
		stats_monsters_defeated,
		stats_damage_taken,
		stats_damage_dealt
	)
	
	# === UNLOCK ACHIEVEMENTS ===
	# Unlock "beaten" achievement if won
	if won:
		GameData.unlock_achievement(GameData.current_mode, "beaten")
	
	# Unlock rank achievement (works for both wins and losses)
	GameData.unlock_achievement(GameData.current_mode, "rank", score_data.rank)
	# === END ACHIEVEMENTS ===
	
	# NOW clean up room cards
	for card in room_cards:
		if is_instance_valid(card):
			card.queue_free()
	room_cards.clear()
	
	# Clean up deck visual cards
	for card in deck_visual_cards:
		if is_instance_valid(card):
			card.queue_free()
	deck_visual_cards.clear()
	
	# Clean up coins
	for coin in coin_nodes:
		if is_instance_valid(coin):
			coin.queue_free()
	coin_nodes.clear()
	
	# Clean up equipped weapon
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.queue_free()
		equipped_weapon = null
	
	# Clean up last monster card
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.queue_free()
		last_monster_card = null
	
	# Clean up equipped joker
	if equipped_joker and is_instance_valid(equipped_joker):
		equipped_joker.queue_free()
		equipped_joker = null
	
	# Clean up discard pile card
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.queue_free()
		last_discard_card = null
	
	# Clean up room items
	for item in room_item_nodes:
		if is_instance_valid(item):
			item.queue_free()
	room_item_nodes.clear()
	
	# Create game over container
	game_over_container = Node2D.new()
	game_over_container.z_index = 500
	add_child(game_over_container)
	
	# Title label
	var title_label_go = Label.new()
	title_label_go.name = "TitleLabel"
	title_label_go.text = "You Survived!" if won else "You Perished"
	title_label_go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label_go.position = Vector2(0, -100)
	title_label_go.size = Vector2(screen_size.x, 60)
	title_label_go.add_theme_font_size_override("font_size", 48)
	title_label_go.add_theme_font_override("font", balatro_font)
	title_label_go.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5) if won else Color(1.0, 0.4, 0.4))
	title_label_go.z_index = 520
	game_over_container.add_child(title_label_go)
	
	# Rank label
	var rank_label = Label.new()
	rank_label.name = "RankLabel"
	rank_label.text = score_data.rank
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.position = Vector2(0, -50)
	rank_label.size = Vector2(screen_size.x, 40)
	rank_label.add_theme_font_size_override("font_size", 28)
	rank_label.add_theme_font_override("font", balatro_font)
	rank_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	rank_label.modulate.a = 0.0
	rank_label.z_index = 520
	game_over_container.add_child(rank_label)
	
	# Score label
	var score_label = Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "Score: 0"
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.position = Vector2(0, -50)
	score_label.size = Vector2(screen_size.x, 40)
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_font_override("font", balatro_font)
	score_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	score_label.modulate.a = 0.0
	score_label.z_index = 520
	game_over_container.add_child(score_label)
	
	# Best label
	var best_label = Label.new()
	best_label.name = "BestLabel"
	best_label.text = "NEW BEST!" if is_new_best else ""
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label.position = Vector2(0, -50)
	best_label.size = Vector2(screen_size.x, 30)
	best_label.add_theme_font_size_override("font_size", 18)
	best_label.add_theme_font_override("font", balatro_font)
	best_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	best_label.modulate.a = 0.0
	best_label.z_index = 520
	game_over_container.add_child(best_label)
	
	# Animate title
	var tween = create_tween()
	tween.tween_property(title_label_go, "position:y", 50, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(rank_label, "position:y", 110, 0.3).set_ease(Tween.EASE_OUT)
	
	# Start defeated cards animation
	var timer = get_tree().create_timer(0.8)
	timer.timeout.connect(_animate_defeated_cards.bind(won, score_data, rank_label, score_label, best_label))


func _calculate_score(won: bool) -> Dictionary:
	var result = {
		"score": 0,
		"rank": "",
		"monster_total": 0,
		"health_bonus": 0,
		"potion_bonus": 0,
		"remaining_monsters": []
	}
	
	if won:
		result.health_bonus = player_health
		result.score = player_health
		
		# Check if last card was a potion for bonus
		if last_discard_card and is_instance_valid(last_discard_card) and last_discard_card.is_potion():
			result.potion_bonus = last_discard_card.value
			result.score += last_discard_card.value
		
		# Determine rank based on score
		if result.score >= 30:
			result.rank = "INSANE!"
		elif player_health >= 20:
			result.rank = "Not a Scratch!"
		elif player_health >= 15:
			result.rank = "Great!"
		else:
			result.rank = "Survived"
	else:
		# Loss - count remaining monsters in deck
		for card_data in deck:
			# Include powered monsters too!
			if card_data.suit == "spades" or card_data.suit == "clubs" or card_data.suit == "powered":
				result.remaining_monsters.append(card_data)
				result.monster_total += card_data.value
		
		# Count remaining monsters in room
		for card in room_cards:
			if is_instance_valid(card) and card.is_monster():
				result.remaining_monsters.append({"suit": card.suit, "value": card.value})
				result.monster_total += card.value
		
		result.score = -result.monster_total
		
		# Determine rank based on how badly you lost
		if result.score <= -208:
			result.rank = "Awful!"
		elif result.score <= -30:
			result.rank = "Not Bad... But Not Good"
		elif result.score <= -10:
			result.rank = "Almost!"
		else:
			result.rank = "So Close!"
	
	return result

# Note: The game over animation functions (_animate_defeated_cards, _dissolve_cards_sequential, etc.)
# follow the same pattern as in the original main.gd - they should be copied from there.
func _on_play_again_pressed() -> void:
	# Clean up game over container
	if game_over_container:
		game_over_container.queue_free()
		game_over_container = null
	game_over_active = false
	
	# Delete any saved run since we're starting fresh
	GameData.delete_saved_run(GameData.current_mode)
	GameData.load_saved_run = false
	
	# Reset transition manager state in case it's stuck
	TransitionManager.is_transitioning = false
	TransitionManager.waiting_for_click = false
	TransitionManager.scene_ready_received = false
	TransitionManager.title_animation_done = false
	
	# Hide all current UI elements
	_hide_all_for_transition()
	
	# Start the transition with click prompt (false = not auto)
	TransitionManager.start_transition("res://scenes/main.tscn", false)
	
	# Trigger the wipe to black
	TransitionManager.do_wipe_to_black(func():
		TransitionManager.show_title_screen()
	)

func _reset_ui_visibility() -> void:
	var hand_pos = _get_hand_slot_position()
	var weapon_pos = _get_weapon_slot_position()
	var health_pos = _get_health_icon_position()
	
	if hand_slot:
		hand_slot.position = hand_pos
		hand_slot.scale = Vector2(2, 2)
		hand_slot.modulate = Color(1, 1, 1, 1)
		hand_slot.visible = true
	if weapon_slot:
		weapon_slot.position = weapon_pos
		weapon_slot.scale = Vector2(2, 2)
		weapon_slot.modulate = Color(1, 1, 1, 1)
		weapon_slot.visible = true
	if health_icon:
		health_icon.position = health_pos
		health_icon.scale = Vector2(4, 4)
		health_icon.modulate = Color(1, 1, 1, 1)
		health_icon.visible = true
	
	if deck_sprite:
		deck_sprite.position = _get_deck_position()
		deck_sprite.scale = card_scale
		deck_sprite.modulate = Color(1, 1, 1, 1)
		deck_sprite.visible = true
	if deck_shadow:
		deck_shadow.position = _get_deck_position() + Vector2(8, 8)
		deck_shadow.scale = card_scale
		deck_shadow.modulate = Color(0, 0, 0, 0.4)
		deck_shadow.visible = true
	
	if new_room_button:
		new_room_button.visible = true
		new_room_button.modulate = Color(1, 1, 1)
		new_room_button.disabled = false
	if settings_button:
		settings_button.visible = true
	if menu_button:
		menu_button.visible = true
	if health_label:
		health_label.visible = true
	if weapon_label:
		weapon_label.visible = true
	if deck_count_label:
		deck_count_label.visible = true
	if hand_label:
		hand_label.visible = true
	if discard_label:
		discard_label.visible = false
	if room_label:
		room_label.visible = true
	if dialogue_scroll:
		dialogue_scroll.visible = true
	
	if GameData.current_mode == GameData.GameMode.HARD:
		_reset_hard_mode_elements()
	
	for slot in card_slots:
		if slot.container:
			slot.container.visible = true

func _reset_hard_mode_elements() -> void:
	# Reset special weapon system
	special_weapon_data = {}
	special_weapon_damage_taken = 0
	special_weapon_used_this_room = false
	
	# Update special weapon UI
	_update_special_weapon_slot_ui()
	
	# Reset armory state
	armorer_equipped = false
	armory_active = false
	armory_slot_cards = [null, null, null, null, null]
	
	if craft_button:
		craft_button.text = "Craft"
		craft_button.disabled = true
		craft_button.modulate = Color(0.5, 0.5, 0.5)
	
	var buy_dollar = get_node_or_null("BuyDollarSign")
	if buy_dollar:
		buy_dollar.visible = true
	
	if buy_slot:
		buy_slot.visible = true
	if buy_label:
		buy_label.visible = true
	
	if sell_slot:
		sell_slot.visible = true
	if sell_label:
		sell_label.visible = true
	if sell_slot_sprite:
		sell_slot_sprite.visible = true
	var dollar_sign = get_node_or_null("DollarSign")
	if dollar_sign:
		dollar_sign.visible = true
	
	if joker_slot:
		joker_slot.visible = true
	if joker_slot_sprite:
		joker_slot_sprite.visible = true
	if joker_label:
		joker_label.visible = true
	
	if coin_label:
		coin_label.visible = true
	
	if item_container:
		item_container.visible = true
	
	if bought_cards_deck_sprite:
		bought_cards_deck_sprite.visible = bought_cards_pile.size() > 0
	if bought_cards_deck_shadow:
		bought_cards_deck_shadow.visible = bought_cards_pile.size() > 0
	if bought_cards_label:
		bought_cards_label.visible = bought_cards_pile.size() > 0

func _animate_defeated_cards(won: bool, score_data: Dictionary, rank_label: Label, score_label: Label, best_label: Label) -> void:
	var card_y = center.y - 10
	var card_count = min(defeated_cards_data.size(), 50)
	var spacing = min(35, 500.0 / max(card_count, 1))
	var total_width = (card_count - 1) * spacing
	var start_x = center.x - total_width / 2
	
	var defeated_label = Label.new()
	defeated_label.name = "DefeatedLabel"
	defeated_label.text = "You Defeated:"
	defeated_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	defeated_label.position = Vector2(0, card_y - 100)
	defeated_label.size = Vector2(screen_size.x, 30)
	defeated_label.add_theme_font_size_override("font_size", 20)
	defeated_label.add_theme_font_override("font", balatro_font)
	defeated_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	defeated_label.modulate.a = 0.0
	game_over_container.add_child(defeated_label)
	
	var label_tween = create_tween()
	label_tween.tween_property(defeated_label, "modulate:a", 1.0, 0.3)
	
	var cards_created = []
	
	for i in range(card_count):
		var card_data = defeated_cards_data[i]
		var delay = i * 0.03
		
		var timer = get_tree().create_timer(delay)
		timer.timeout.connect(func():
			var card_sprite = Sprite2D.new()
			var card_name = _get_card_name_from_data(card_data)
			card_sprite.texture = load(CARD_PATH + card_name)
			card_sprite.position = Vector2(center.x, -100)
			card_sprite.scale = Vector2(1.5, 1.5)
			card_sprite.z_index = 501 + i
			card_sprite.set_meta("value", card_data.value)
			card_sprite.set_meta("suit", card_data.suit)
			game_over_container.add_child(card_sprite)
			cards_created.append(card_sprite)
			
			# Play card hover sound for each card as it appears
			SoundManager.play("deal_card_gameover", -5.0)

			
			var target_x = start_x + cards_created.size() * spacing
			var card_tween = create_tween()
			card_tween.tween_property(card_sprite, "position", Vector2(target_x, card_y), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		)
	
	var total_delay = card_count * 0.03 + 0.8
	var next_timer = get_tree().create_timer(total_delay)
	next_timer.timeout.connect(func():
		if won:
			var fade_tween = create_tween()
			fade_tween.tween_property(defeated_label, "modulate:a", 0.0, 0.3)
			fade_tween.tween_callback(defeated_label.queue_free)
			_animate_cards_dissolve_and_count(cards_created, score_data, rank_label, score_label, best_label, true)
		else:
			_fade_out_and_show_remaining(cards_created, score_data, rank_label, score_label, best_label, defeated_label)
	)

func _fade_out_and_show_remaining(old_cards: Array, score_data: Dictionary, rank_label: Label, score_label: Label, best_label: Label, old_label: Label) -> void:
	for card in old_cards:
		if is_instance_valid(card):
			var tween = create_tween()
			tween.tween_property(card, "modulate:a", 0.0, 0.3)
			tween.tween_callback(card.queue_free)
	
	if is_instance_valid(old_label):
		var label_tween = create_tween()
		label_tween.tween_property(old_label, "modulate:a", 0.0, 0.3)
		label_tween.tween_callback(old_label.queue_free)
	
	var timer = get_tree().create_timer(0.5)
	timer.timeout.connect(func():
		var card_y = center.y - 10
		var monsters = score_data.remaining_monsters
		var spacing = min(35, 500.0 / max(monsters.size(), 1))
		var total_width = (monsters.size() - 1) * spacing
		var start_x = center.x - total_width / 2
		
		var remaining_label = Label.new()
		remaining_label.name = "RemainingLabel"
		remaining_label.text = "These Monsters Were Left Behind:"
		remaining_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		remaining_label.position = Vector2(0, card_y - 100)
		remaining_label.size = Vector2(screen_size.x, 30)
		remaining_label.add_theme_font_size_override("font_size", 18)
		remaining_label.add_theme_font_override("font", balatro_font)
		remaining_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
		remaining_label.modulate.a = 0.0
		game_over_container.add_child(remaining_label)
		
		var label_tween = create_tween()
		label_tween.tween_property(remaining_label, "modulate:a", 1.0, 0.3)
		
		var cards_created = []
		
		for i in range(monsters.size()):
			var card_data = monsters[i]
			var delay = i * 0.03
			
			var delay_timer = get_tree().create_timer(delay)
			delay_timer.timeout.connect(func():
				var card_sprite = Sprite2D.new()
				var card_name = _get_card_name_from_data(card_data)
				card_sprite.texture = load(CARD_PATH + card_name)
				card_sprite.position = Vector2(center.x, -100)
				card_sprite.scale = Vector2(1.5, 1.5)
				card_sprite.z_index = 501 + cards_created.size()
				card_sprite.set_meta("value", card_data.value)
				card_sprite.set_meta("suit", card_data.suit)
				game_over_container.add_child(card_sprite)
				cards_created.append(card_sprite)
				
				# Play card hover sound for each remaining card
				SoundManager.play("deal_card_gameover", -5.0)

				
				var target_x = start_x + cards_created.size() * spacing
				var card_tween = create_tween()
				card_tween.tween_property(card_sprite, "position", Vector2(target_x, card_y), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			)
		
		var count_delay = monsters.size() * 0.03 + 0.5
		var count_timer = get_tree().create_timer(count_delay)
		count_timer.timeout.connect(func():
			_animate_cards_dissolve_and_count(cards_created, score_data, rank_label, score_label, best_label, false)
		)
	)

func _animate_cards_dissolve_and_count(cards: Array, score_data: Dictionary, rank_label: Label, score_label: Label, best_label: Label, is_win: bool) -> void:
	var score_tween = create_tween()
	score_tween.set_parallel(true)
	score_tween.tween_property(score_label, "position:y", center.y + 80, 0.3).set_ease(Tween.EASE_OUT)
	score_tween.tween_property(score_label, "modulate:a", 1.0, 0.3)
	
	best_label.position.y = center.y + 120
	
	await get_tree().create_timer(0.4).timeout
	
	if is_win:
		_dissolve_cards_sequential(cards, func():
			var defeated_label = game_over_container.get_node_or_null("DefeatedLabel")
			if defeated_label:
				var fade_tween = create_tween()
				fade_tween.tween_property(defeated_label, "modulate:a", 0.0, 0.3)
				fade_tween.tween_callback(defeated_label.queue_free)
			
			_count_health_score(score_data, score_label, rank_label, best_label)
		)
	else:
		_dissolve_cards_with_score(cards, score_label, rank_label, best_label, score_data)

func _dissolve_cards_sequential(cards: Array, on_complete: Callable) -> void:
	if cards.size() == 0:
		on_complete.call()
		return
	
	var start_delay = 0.08
	var min_delay = 0.01
	_dissolve_card_at_index(cards, 0, on_complete, start_delay, min_delay, cards.size())

func _dissolve_card_at_index(cards: Array, index: int, on_complete: Callable, current_delay: float, min_delay: float, total_cards: int) -> void:
	if index >= cards.size():
		on_complete.call()
		return
	
	var card = cards[index]
	
	var progress = float(index) / float(max(total_cards - 1, 1))
	var next_delay = lerp(current_delay, min_delay, progress)
	var anim_duration = lerp(0.06, 0.02, progress)
	
	if is_instance_valid(card):
		var tween = create_tween()
		tween.tween_property(card, "position:y", card.position.y - 30, anim_duration).set_ease(Tween.EASE_OUT)
		tween.tween_property(card, "modulate:a", 0.0, anim_duration)
		tween.tween_callback(card.queue_free)
		tween.tween_interval(next_delay)
		tween.tween_callback(_dissolve_card_at_index.bind(cards, index + 1, on_complete, next_delay, min_delay, total_cards))
	else:
		_dissolve_card_at_index(cards, index + 1, on_complete, next_delay, min_delay, total_cards)

func _dissolve_cards_with_score(cards: Array, score_label: Label, rank_label: Label, best_label: Label, score_data: Dictionary) -> void:
	var start_delay = 0.1
	var min_delay = 0.01
	var total_cards = cards.size()
	_dissolve_score_card_at_index(cards, 0, 0, score_label, rank_label, best_label, score_data, start_delay, min_delay, total_cards)

func _dissolve_score_card_at_index(cards: Array, index: int, current_score: int, score_label: Label, rank_label: Label, best_label: Label, score_data: Dictionary, current_delay: float, min_delay: float, total_cards: int) -> void:
	if index >= cards.size():
		var remaining_label = game_over_container.get_node_or_null("RemainingLabel")
		if remaining_label:
			var fade_tween = create_tween()
			fade_tween.tween_property(remaining_label, "modulate:a", 0.0, 0.3)
			fade_tween.tween_callback(remaining_label.queue_free)
		
		var timer = get_tree().create_timer(0.5)
		timer.timeout.connect(func():
			_show_final_score_and_rank(score_data, score_label, rank_label, best_label)
		)
		return
	
	var card = cards[index]
	
	if is_instance_valid(card):
		var card_value = card.get_meta("value")
		var new_score = current_score - card_value
		
		var progress = float(index) / float(max(total_cards - 1, 1))
		var next_delay = lerp(current_delay, min_delay, progress)
		var anim_duration = lerp(0.06, 0.02, progress)
		
		var tween = create_tween()
		tween.tween_property(card, "position:y", card.position.y - 40, anim_duration).set_ease(Tween.EASE_OUT)
		tween.tween_property(card, "modulate:a", 0.0, anim_duration)
		tween.tween_callback(func():
			score_label.text = "Score: " + str(new_score)
			card.queue_free()
		)
		tween.tween_interval(next_delay)
		tween.tween_callback(_dissolve_score_card_at_index.bind(cards, index + 1, new_score, score_label, rank_label, best_label, score_data, next_delay, min_delay, total_cards))
	else:
		_dissolve_score_card_at_index(cards, index + 1, current_score, score_label, rank_label, best_label, score_data, current_delay, min_delay, total_cards)

func _count_health_score(score_data: Dictionary, score_label: Label, rank_label: Label, best_label: Label) -> void:
	var target = score_data.health_bonus
	var current = 0
	var step_delay = max(0.03, 1.0 / max(target, 1))
	
	for i in range(target):
		var timer = get_tree().create_timer(i * step_delay)
		timer.timeout.connect(func():
			current += 1
			score_label.text = "Score: +" + str(current)
		)
	
	var final_timer = get_tree().create_timer(target * step_delay + 0.3)
	final_timer.timeout.connect(func():
		if score_data.potion_bonus > 0:
			var bonus_timer = get_tree().create_timer(0.2)
			bonus_timer.timeout.connect(func():
				var final_score = target + score_data.potion_bonus
				score_label.text = "Score: +" + str(final_score) + " (+" + str(score_data.potion_bonus) + " potion!)"
				_show_final_score_and_rank(score_data, score_label, rank_label, best_label)
			)
		else:
			score_label.text = "Score: +" + str(target)
			_show_final_score_and_rank(score_data, score_label, rank_label, best_label)
	)

func _show_final_score_and_rank(score_data: Dictionary, score_label: Label, rank_label: Label, best_label: Label) -> void:
	var title_label = game_over_container.get_node_or_null("TitleLabel")
	
	var title_target_y = center.y - 80
	var rank_target_y = center.y - 20
	var score_target_y = center.y + 30
	var best_target_y = center.y + 70
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	if title_label:
		tween.tween_property(title_label, "position:y", title_target_y, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	tween.tween_property(rank_label, "modulate:a", 1.0, 0.4).set_delay(0.2)
	tween.tween_property(rank_label, "position:y", rank_target_y, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(score_label, "position:y", score_target_y, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	if best_label.text != "":
		tween.tween_property(best_label, "modulate:a", 1.0, 0.4).set_delay(0.3)
		tween.tween_property(best_label, "position:y", best_target_y, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	var delay_timer = get_tree().create_timer(0.8)
	delay_timer.timeout.connect(func():
		if GameData.current_mode == GameData.GameMode.HARD:
			_animate_game_over_coins()
		else:
			_show_game_over_buttons()
	)

func _animate_game_over_coins() -> void:
	var coin_count = stats_coins_collected
	var coin_label_x = center.x - 100
	var coin_spawn_x = center.x + 50
	var coin_y = center.y + 130
	
	var coin_count_label = Label.new()
	coin_count_label.name = "CoinCountLabel"
	coin_count_label.text = "Coins: 0"
	coin_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	coin_count_label.position = Vector2(coin_label_x, coin_y - 15)
	coin_count_label.size = Vector2(200, 30)
	coin_count_label.add_theme_font_size_override("font_size", 20)
	coin_count_label.add_theme_font_override("font", balatro_font)
	coin_count_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	coin_count_label.z_index = 520
	game_over_container.add_child(coin_count_label)
	
	var max_visual_coins = min(coin_count, 30)
	var coins_spawned = 0
	
	if max_visual_coins == 0:
		coin_count_label.text = "Coins: 0"
		_show_game_over_buttons()
		return
	
	for i in range(max_visual_coins):
		var delay = i * 0.05
		var spawn_timer = get_tree().create_timer(delay)
		spawn_timer.timeout.connect(func():
			var coin = RigidBody2D.new()
			coin.gravity_scale = 0.0
			coin.z_index = 510
			
			var sprite = Sprite2D.new()
			sprite.texture = load("res://coins/coin.png")  # Fixed path
			sprite.scale = Vector2(1.5, 1.5)
			coin.add_child(sprite)
			
			var collision = CollisionShape2D.new()
			var shape = CircleShape2D.new()
			shape.radius = 12
			collision.shape = shape
			coin.add_child(collision)
			
			coin.position = Vector2(coin_spawn_x + randf_range(-20, 20), coin_y + randf_range(-10, 10))
			game_over_container.add_child(coin)
			
			var impulse = Vector2(randf_range(-30, 30), randf_range(-50, -20))
			coin.apply_central_impulse(impulse)
			
			SoundManager.play("coin", -5.0)
			
			coins_spawned += 1
			coin_count_label.text = "Coins: " + str(int(float(coins_spawned) / float(max_visual_coins) * coin_count))
		)
	
	var final_timer = get_tree().create_timer(max_visual_coins * 0.05 + 1.0)
	final_timer.timeout.connect(func():
		coin_count_label.text = "Coins: " + str(coin_count)
		_show_game_over_buttons()
	)

func _show_game_over_buttons() -> void:
	var button_y = screen_size.y - 80
	var button_spacing = 140
	
	var play_again_btn = Button.new()
	play_again_btn.name = "PlayAgainBtn"
	play_again_btn.text = "Play Again"
	play_again_btn.position = Vector2(center.x - button_spacing, -50)
	play_again_btn.size = Vector2(120, 45)
	play_again_btn.add_theme_font_size_override("font_size", 14)
	play_again_btn.add_theme_font_override("font", balatro_font)
	play_again_btn.pressed.connect(_on_play_again_pressed)
	play_again_btn.z_index = 530
	
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.15, 0.15, 0.18, 0.9)
	btn_style.corner_radius_top_left = 10
	btn_style.corner_radius_top_right = 10
	btn_style.corner_radius_bottom_left = 10
	btn_style.corner_radius_bottom_right = 10
	btn_style.border_width_left = 2
	btn_style.border_width_right = 2
	btn_style.border_width_top = 2
	btn_style.border_width_bottom = 2
	btn_style.border_color = Color(0.4, 0.4, 0.45, 0.9)
	play_again_btn.add_theme_stylebox_override("normal", btn_style)
	
	var btn_hover = btn_style.duplicate()
	btn_hover.bg_color = Color(0.25, 0.25, 0.28, 0.95)
	play_again_btn.add_theme_stylebox_override("hover", btn_hover)
	
	game_over_container.add_child(play_again_btn)
	
	var menu_btn = Button.new()
	menu_btn.name = "MenuBtn"
	menu_btn.text = "Main Menu"
	menu_btn.position = Vector2(center.x + button_spacing - 120, -50)
	menu_btn.size = Vector2(120, 45)
	menu_btn.add_theme_font_size_override("font_size", 14)
	menu_btn.add_theme_font_override("font", balatro_font)
	menu_btn.pressed.connect(_on_menu_pressed)
	menu_btn.z_index = 530
	menu_btn.add_theme_stylebox_override("normal", btn_style.duplicate())
	menu_btn.add_theme_stylebox_override("hover", btn_hover.duplicate())
	game_over_container.add_child(menu_btn)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(play_again_btn, "position:y", button_y, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(menu_btn, "position:y", button_y, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(0.1)
func _check_card_hover_sound() -> void:
	var current_hovered: Node = null
	
	# Check room cards - exit early if found
	for card in room_cards:
		if is_instance_valid(card) and card.is_hovered:
			current_hovered = card
			break
	
	# Only check shop cards if needed
	if shop_active and current_hovered == null:
		for card in shop_cards:
			if is_instance_valid(card) and card.is_hovered:
				current_hovered = card
				break
	
	# Only check room items if needed
	if current_hovered == null:
		for item in room_item_nodes:
			if is_instance_valid(item) and item.has_meta("is_hovered") and item.get_meta("is_hovered"):
				current_hovered = item
				break
	
	if current_hovered != null and current_hovered != hovered_card_for_sound:
		SoundManager.play("card_hover", -8.0)
		hovered_card_for_sound = current_hovered
	elif current_hovered == null:
		hovered_card_for_sound = null

func _create_void_overlay() -> void:
	if void_transition_overlay:
		return
	
	void_transition_overlay = ColorRect.new()
	void_transition_overlay.z_index = 90  # Below armory UI (100) but above game elements
	void_transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	void_transition_overlay.visible = false
	
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float vortex_strength : hint_range(0.0, 10.0) = 3.0;
uniform vec4 void_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 uv = UV - center;
	float dist = length(uv);
	
	// Create expanding/contracting void circle
	float void_radius = progress * 1.5;
	float edge_soft = 0.15;
	
	float alpha = smoothstep(void_radius - edge_soft, void_radius, dist);
	alpha = 1.0 - alpha;
	
	// Add some swirl distortion at the edge
	float swirl = sin(dist * 20.0 - progress * 10.0) * 0.02 * progress;
	alpha += swirl * (1.0 - progress);
	
	COLOR = vec4(void_color.rgb, clamp(alpha, 0.0, 1.0));
}
"""
	void_shader = ShaderMaterial.new()
	void_shader.shader = shader
	void_shader.set_shader_parameter("progress", 0.0)
	void_shader.set_shader_parameter("center", Vector2(0.5, 0.5))
	void_shader.set_shader_parameter("void_color", Color(0.02, 0.01, 0.03, 1.0))
	void_transition_overlay.material = void_shader
	
	add_child(void_transition_overlay)
	_update_void_overlay_size()

func _update_void_overlay_size() -> void:
	if void_transition_overlay:
		var extra = camera_max_offset * 2 + 50
		void_transition_overlay.position = Vector2(-extra, -extra)
		void_transition_overlay.size = get_viewport_rect().size + Vector2(extra * 2, extra * 2)

func _collect_game_elements_for_void() -> Array:
	var elements = []
	
	for card in room_cards:
		if is_instance_valid(card) and card.visible:
			elements.append(card)
	
	for item in room_item_nodes:
		if is_instance_valid(item) and item.visible:
			elements.append(item)
	
	if equipped_weapon and is_instance_valid(equipped_weapon) and equipped_weapon.visible:
		elements.append(equipped_weapon)
	
	if last_monster_card and is_instance_valid(last_monster_card) and last_monster_card.visible:
		elements.append(last_monster_card)
	
	if last_discard_card and is_instance_valid(last_discard_card) and last_discard_card.visible:
		elements.append(last_discard_card)
	
	if deck_sprite and deck_sprite.visible:
		elements.append(deck_sprite)
	if deck_shadow and deck_shadow.visible:
		elements.append(deck_shadow)
	
	for card in discard_pile_cards:
		if is_instance_valid(card) and card.visible:
			elements.append(card)
	
	if equipped_joker and is_instance_valid(equipped_joker) and equipped_joker.visible:
		elements.append(equipped_joker)
	
	if hand_slot and hand_slot.visible:
		elements.append(hand_slot)
	if weapon_slot and weapon_slot.visible:
		elements.append(weapon_slot)
	if health_icon and health_icon.visible:
		elements.append(health_icon)
	if joker_slot_sprite and joker_slot_sprite.visible:
		elements.append(joker_slot_sprite)
	if sell_slot_sprite and sell_slot_sprite.visible:
		elements.append(sell_slot_sprite)
	if special_weapon_icon and special_weapon_icon.visible:
		elements.append(special_weapon_icon)
	
	if bought_cards_deck_sprite and bought_cards_deck_sprite.visible:
		elements.append(bought_cards_deck_sprite)
	if bought_cards_deck_shadow and bought_cards_deck_shadow.visible:
		elements.append(bought_cards_deck_shadow)
	
	# Room box / card slots
	for slot in card_slots:
		if slot.has("container") and slot.container and slot.container.visible:
			elements.append(slot.container)
	
	for coin in coin_nodes:
		if is_instance_valid(coin) and coin.visible:
			elements.append(coin)
	
	return elements

func _void_suck_in(on_complete: Callable) -> void:
	armory_transitioning = true
	var elements = _collect_game_elements_for_void()
	void_element_data.clear()
	
	for node in elements:
		void_element_data.append({
			"node": node,
			"original_pos": node.position,
			"original_scale": node.scale,
			"original_rotation": node.rotation
		})
	
	var duration = 0.5
	
	for data in void_element_data:
		var node = data.node
		var delay = randf() * 0.15
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(node, "position", center, duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(node, "scale", Vector2(0.01, 0.01), duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(node, "rotation", node.rotation + randf_range(-PI, PI) * 2, duration).set_delay(delay)
		tween.tween_property(node, "modulate:a", 0.0, duration * 0.8).set_delay(delay + duration * 0.2)
	
	var final_tween = create_tween()
	final_tween.tween_interval(duration + 0.2)
	final_tween.tween_callback(func():
		for data in void_element_data:
			if is_instance_valid(data.node):
				data.node.visible = false
		on_complete.call()
	)

func _void_expand_out(on_complete: Callable) -> void:
	var duration = 0.5
	
	for data in void_element_data:
		var node = data.node
		if is_instance_valid(node):
			node.position = center
			node.scale = Vector2(0.01, 0.01)
			node.modulate.a = 0.0
			node.visible = true
	
	for data in void_element_data:
		var node = data.node
		if not is_instance_valid(node):
			continue
		
		var delay = randf() * 0.15
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(node, "position", data.original_pos, duration).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(node, "scale", data.original_scale, duration).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(node, "rotation", data.original_rotation, duration).set_delay(delay)
		tween.tween_property(node, "modulate:a", 1.0, duration * 0.5).set_delay(delay)
	
	var final_tween = create_tween()
	final_tween.tween_interval(duration + 0.2)
	final_tween.tween_callback(func():
		armory_transitioning = false
		void_element_data.clear()
		on_complete.call()
	)

func _set_void_progress(value: float) -> void:
	if void_shader:
		void_shader.set_shader_parameter("progress", value)

func _apply_visual_settings() -> void:
	# Apply CRT setting
	if crt_overlay:
		crt_overlay.visible = SettingsManager.crt_enabled
	
	# Apply background setting
	if background_material:
		if SettingsManager.background_mode == "animated":
			background_material.set_shader_parameter("use_solid_color", false)
		else:
			background_material.set_shader_parameter("use_solid_color", true)
			var solid_color: Color
			match SettingsManager.background_mode:
				"black":
					solid_color = Color(0.02, 0.02, 0.02, 1.0)
				"dark_green":
					solid_color = Color(0.02, 0.06, 0.03, 1.0)
				"dark_blue":
					solid_color = Color(0.02, 0.03, 0.08, 1.0)
				_:
					solid_color = Color(0.02, 0.02, 0.02, 1.0)
			background_material.set_shader_parameter("solid_color", solid_color)


func _on_settings_changed() -> void:
	_apply_visual_settings()

func _show_settings_popup() -> void:
	if settings_popup:
		settings_popup.queue_free()
	if settings_overlay:
		settings_overlay.queue_free()
	
	settings_current_tab = 0
	
	var screen_sz = get_viewport_rect().size
	
	# Dark overlay
	settings_overlay = ColorRect.new()
	settings_overlay.color = Color(0, 0, 0, 0.7)
	settings_overlay.z_index = 490
	settings_overlay.position = Vector2(-100, -100)
	settings_overlay.size = screen_sz + Vector2(200, 200)
	settings_overlay.gui_input.connect(_on_settings_overlay_click)
	$UI.add_child(settings_overlay)
	
	# Popup panel
	var popup_width = 360
	var popup_height = 460
	
	settings_popup = Panel.new()
	settings_popup.position = Vector2((screen_sz.x - popup_width) / 2, (screen_sz.y - popup_height) / 2)
	settings_popup.size = Vector2(popup_width, popup_height)
	settings_popup.z_index = 500
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.1, 0.98)
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.35, 0.3, 0.9)
	settings_popup.add_theme_stylebox_override("panel", style)
	
	# Title
	var title = Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 12)
	title.size = Vector2(popup_width, 28)
	title.add_theme_font_size_override("font_size", 20)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	settings_popup.add_child(title)
	
	# Tab buttons
	var tab_y = 45
	var tab_width = 100
	var tab_spacing = 10
	var tabs_start_x = (popup_width - (tab_width * 2 + tab_spacing)) / 2
	
	var audio_tab = _create_tab_button("Audio", Vector2(tabs_start_x, tab_y), Vector2(tab_width, 30), 0)
	var visual_tab = _create_tab_button("Visuals", Vector2(tabs_start_x + tab_width + tab_spacing, tab_y), Vector2(tab_width, 30), 1)
	settings_popup.add_child(audio_tab)
	settings_popup.add_child(visual_tab)
	
	# Tab content container
	settings_tab_container = Control.new()
	settings_tab_container.position = Vector2(0, 85)
	settings_tab_container.size = Vector2(popup_width, 240)
	settings_popup.add_child(settings_tab_container)
	
	# Create both tab contents
	_create_audio_tab_content(popup_width)
	_create_visual_tab_content(popup_width)
	
	# Show audio tab by default
	_switch_settings_tab(0)
	
# Restart Run button
	var restart_btn = Button.new()
	restart_btn.text = "Restart Run"
	restart_btn.custom_minimum_size = Vector2(160, 32)
	restart_btn.size = Vector2(160, 32)
	restart_btn.position = Vector2((popup_width - 160) / 2, popup_height - 140)
	restart_btn.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		restart_btn.add_theme_font_override("font", balatro_font)
	restart_btn.pressed.connect(_on_restart_run_pressed)
	
	var restart_style = StyleBoxFlat.new()
	restart_style.bg_color = Color(0.5, 0.2, 0.15, 0.95)
	restart_style.corner_radius_top_left = 6
	restart_style.corner_radius_top_right = 6
	restart_style.corner_radius_bottom_left = 6
	restart_style.corner_radius_bottom_right = 6
	restart_style.border_width_left = 2
	restart_style.border_width_right = 2
	restart_style.border_width_top = 2
	restart_style.border_width_bottom = 2
	restart_style.border_color = Color(0.7, 0.3, 0.2, 0.9)
	restart_btn.add_theme_stylebox_override("normal", restart_style)
	var restart_hover = restart_style.duplicate()
	restart_hover.bg_color = Color(0.6, 0.25, 0.2, 0.95)
	restart_btn.add_theme_stylebox_override("hover", restart_hover)
	settings_popup.add_child(restart_btn)
	
	# Reset to Defaults button
	var reset_btn = Button.new()
	reset_btn.text = "Reset to Defaults"
	reset_btn.clip_text = true
	reset_btn.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	reset_btn.custom_minimum_size = Vector2(160, 32)
	reset_btn.size = Vector2(160, 32)
	reset_btn.position = Vector2((popup_width - 160) / 2, popup_height - 95)
	reset_btn.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		reset_btn.add_theme_font_override("font", balatro_font)
	reset_btn.pressed.connect(_on_reset_settings_pressed)
	
	var reset_style = StyleBoxFlat.new()
	reset_style.bg_color = Color(0.4, 0.25, 0.15, 0.9)
	reset_style.corner_radius_top_left = 6
	reset_style.corner_radius_top_right = 6
	reset_style.corner_radius_bottom_left = 6
	reset_style.corner_radius_bottom_right = 6
	reset_btn.add_theme_stylebox_override("normal", reset_style)
	var reset_hover = reset_style.duplicate()
	reset_hover.bg_color = Color(0.5, 0.3, 0.2, 0.95)
	reset_btn.add_theme_stylebox_override("hover", reset_hover)
	settings_popup.add_child(reset_btn)
	
	# Close button
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.position = Vector2((popup_width - 150) / 2, popup_height - 50)
	close_btn.size = Vector2(150, 35)
	close_btn.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		close_btn.add_theme_font_override("font", balatro_font)
	close_btn.pressed.connect(_close_settings_popup)
	
	var close_style = StyleBoxFlat.new()
	close_style.bg_color = Color(0.2, 0.18, 0.15, 0.9)
	close_style.corner_radius_top_left = 8
	close_style.corner_radius_top_right = 8
	close_style.corner_radius_bottom_left = 8
	close_style.corner_radius_bottom_right = 8
	close_btn.add_theme_stylebox_override("normal", close_style)
	var close_hover = close_style.duplicate()
	close_hover.bg_color = Color(0.3, 0.25, 0.2, 0.95)
	close_btn.add_theme_stylebox_override("hover", close_hover)
	settings_popup.add_child(close_btn)
	
	$UI.add_child(settings_popup)

func _create_tab_button(text: String, pos: Vector2, size: Vector2, tab_index: int) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.position = pos
	btn.size = size
	btn.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		btn.add_theme_font_override("font", balatro_font)
	btn.pressed.connect(_switch_settings_tab.bind(tab_index))
	btn.name = "Tab" + str(tab_index)
	_style_tab_button(btn, tab_index == settings_current_tab)
	return btn

func _style_tab_button(btn: Button, is_active: bool) -> void:
	var style = StyleBoxFlat.new()
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	
	if is_active:
		style.bg_color = Color(0.3, 0.25, 0.2, 0.95)
		style.border_width_bottom = 2
		style.border_color = Color(1.0, 0.6, 0.2, 0.9)
	else:
		style.bg_color = Color(0.15, 0.13, 0.12, 0.8)
	
	btn.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	hover.bg_color = style.bg_color.lightened(0.1)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", style)

func _switch_settings_tab(tab_index: int) -> void:
	settings_current_tab = tab_index
	
	if settings_audio_content:
		settings_audio_content.visible = (tab_index == 0)
	if settings_visual_content:
		settings_visual_content.visible = (tab_index == 1)
	
	# Update tab button styles
	var tab0 = settings_popup.get_node_or_null("Tab0")
	var tab1 = settings_popup.get_node_or_null("Tab1")
	if tab0:
		_style_tab_button(tab0, tab_index == 0)
	if tab1:
		_style_tab_button(tab1, tab_index == 1)

func _create_audio_tab_content(popup_width: float) -> void:
	settings_audio_content = Control.new()
	settings_audio_content.size = Vector2(popup_width, 220)
	settings_tab_container.add_child(settings_audio_content)
	
	var y_pos = 10
	y_pos = _create_settings_slider(settings_audio_content, "Master", y_pos, popup_width, SettingsManager.master_volume, _on_master_volume_changed)
	y_pos += 5
	y_pos = _create_settings_slider(settings_audio_content, "SFX", y_pos, popup_width, SettingsManager.sfx_volume, _on_sfx_volume_changed)
	y_pos += 5
	y_pos = _create_settings_slider(settings_audio_content, "Music", y_pos, popup_width, SettingsManager.music_volume, _on_music_volume_changed)

func _create_visual_tab_content(popup_width: float) -> void:
	settings_visual_content = Control.new()
	settings_visual_content.size = Vector2(popup_width, 220)
	settings_tab_container.add_child(settings_visual_content)
	
	var y_pos = 10
	
	# Fullscreen Toggle (NEW - add this first)
	var fs_container = HBoxContainer.new()
	fs_container.position = Vector2(25, y_pos)
	fs_container.size = Vector2(popup_width - 50, 25)
	
	var fs_label = Label.new()
	fs_label.text = "Fullscreen"
	fs_label.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		fs_label.add_theme_font_override("font", balatro_font)
	fs_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	fs_label.custom_minimum_size = Vector2(200, 25)
	fs_container.add_child(fs_label)
	
	var fs_toggle = CheckButton.new()
	fs_toggle.button_pressed = SettingsManager.fullscreen
	fs_toggle.toggled.connect(_on_fullscreen_toggled)
	fs_container.add_child(fs_toggle)
	settings_visual_content.add_child(fs_container)
	y_pos += 30
	
	# Brightness slider
	y_pos = _create_settings_slider(settings_visual_content, "Brightness", y_pos, popup_width, SettingsManager.brightness, _on_brightness_changed, 0.5, 1.5)
	y_pos += 5
	
	# Contrast slider
	y_pos = _create_settings_slider(settings_visual_content, "Contrast", y_pos, popup_width, SettingsManager.contrast, _on_contrast_changed, 0.5, 1.5)
	y_pos += 10
	
	# CRT Effect Toggle
	var crt_container = HBoxContainer.new()
	crt_container.position = Vector2(25, y_pos)
	crt_container.size = Vector2(popup_width - 50, 25)
	
	var crt_label = Label.new()
	crt_label.text = "CRT Effect"
	crt_label.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		crt_label.add_theme_font_override("font", balatro_font)
	crt_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	crt_label.custom_minimum_size = Vector2(200, 25)
	crt_container.add_child(crt_label)
	
	var crt_toggle = CheckButton.new()
	crt_toggle.button_pressed = SettingsManager.crt_enabled
	crt_toggle.toggled.connect(_on_crt_toggled)
	crt_container.add_child(crt_toggle)
	settings_visual_content.add_child(crt_container)
	y_pos += 35
	
	# Background label
	var bg_label = Label.new()
	bg_label.text = "Background"
	bg_label.position = Vector2(25, y_pos)
	bg_label.size = Vector2(100, 20)
	bg_label.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		bg_label.add_theme_font_override("font", balatro_font)
	bg_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	settings_visual_content.add_child(bg_label)
	y_pos += 25
	
	# Background buttons in 2x2 grid
	var bg_options = [
		{"id": "animated", "label": "Animated"},
		{"id": "black", "label": "Black"},
		{"id": "dark_green", "label": "Dark Green"},
		{"id": "dark_blue", "label": "Dark Blue"}
	]
	
	var btn_width = 135
	var btn_height = 26
	var btn_spacing = 8
	var start_x = (popup_width - (btn_width * 2 + btn_spacing)) / 2
	
	for i in range(bg_options.size()):
		var opt = bg_options[i]
		var btn = Button.new()
		btn.text = opt.label
		btn.size = Vector2(btn_width, btn_height)
		btn.position = Vector2(start_x + (i % 2) * (btn_width + btn_spacing), y_pos + (i / 2) * (btn_height + 4))
		btn.add_theme_font_size_override("font_size", 10)
		if balatro_font:
			btn.add_theme_font_override("font", balatro_font)
		btn.pressed.connect(_on_background_selected.bind(opt.id))
		
		var btn_style = StyleBoxFlat.new()
		btn_style.corner_radius_top_left = 5
		btn_style.corner_radius_top_right = 5
		btn_style.corner_radius_bottom_left = 5
		btn_style.corner_radius_bottom_right = 5
		
		if SettingsManager.background_mode == opt.id:
			btn_style.bg_color = Color(0.35, 0.3, 0.22, 0.95)
			btn_style.border_width_left = 2
			btn_style.border_width_right = 2
			btn_style.border_width_top = 2
			btn_style.border_width_bottom = 2
			btn_style.border_color = Color(1.0, 0.6, 0.2, 0.9)
		else:
			btn_style.bg_color = Color(0.18, 0.16, 0.14, 0.9)
		
		btn.add_theme_stylebox_override("normal", btn_style)
		var btn_hover = btn_style.duplicate()
		btn_hover.bg_color = btn_style.bg_color.lightened(0.1)
		btn.add_theme_stylebox_override("hover", btn_hover)
		btn.add_theme_stylebox_override("pressed", btn_style)
		settings_visual_content.add_child(btn)


# Add this new callback function:
func _on_fullscreen_toggled(enabled: bool) -> void:
	SettingsManager.set_fullscreen(enabled)

func _create_settings_slider(parent: Control, label_text: String, y_pos: float, popup_width: float, current_value: float, callback: Callable, min_val: float = 0.0, max_val: float = 1.0) -> float:
	var label = Label.new()
	label.text = label_text
	label.position = Vector2(25, y_pos)
	label.size = Vector2(80, 20)  # Changed from 70 to 80
	label.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		label.add_theme_font_override("font", balatro_font)
	label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	parent.add_child(label)
	
	var slider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = 0.05
	slider.value = current_value
	slider.position = Vector2(110, y_pos + 2)  # Changed from 100 to 110
	slider.size = Vector2(165, 18)  # Changed from 175 to 165
	slider.value_changed.connect(callback)
	parent.add_child(slider)
	
	var display_value: int
	if min_val == 0.0 and max_val == 1.0:
		display_value = int(current_value * 100)
	else:
		display_value = int((current_value - min_val) / (max_val - min_val) * 100)
	
	var value_label = Label.new()
	value_label.text = str(display_value) + "%"
	value_label.position = Vector2(285, y_pos)
	value_label.size = Vector2(45, 20)
	value_label.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		value_label.add_theme_font_override("font", balatro_font)
	value_label.add_theme_color_override("font_color", Color(0.7, 0.65, 0.55))
	value_label.name = label_text + "Value"
	parent.add_child(value_label)
	
	return y_pos + 28

func _create_volume_slider(parent: Panel, label_text: String, y_pos: float, popup_width: float, current_value: float, callback: Callable) -> float:
	var container = HBoxContainer.new()
	container.position = Vector2(30, y_pos)
	container.size = Vector2(popup_width - 60, 30)
	
	var label = Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		label.add_theme_font_override("font", balatro_font)
	label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	label.custom_minimum_size = Vector2(120, 30)
	container.add_child(label)
	
	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = current_value
	slider.custom_minimum_size = Vector2(150, 20)
	slider.value_changed.connect(callback)
	container.add_child(slider)
	
	var value_label = Label.new()
	value_label.text = str(int(current_value * 100)) + "%"
	value_label.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		value_label.add_theme_font_override("font", balatro_font)
	value_label.add_theme_color_override("font_color", Color(0.7, 0.65, 0.55))
	value_label.custom_minimum_size = Vector2(45, 30)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.name = label_text.replace(" ", "") + "Value"
	container.add_child(value_label)
	
	parent.add_child(container)
	return y_pos + 35

func _on_master_volume_changed(value: float) -> void:
	SettingsManager.set_master_volume(value)
	_update_slider_label("MasterValue", value)

func _on_sfx_volume_changed(value: float) -> void:
	SettingsManager.set_sfx_volume(value)
	_update_slider_label("SFXValue", value)

func _on_music_volume_changed(value: float) -> void:
	SettingsManager.set_music_volume(value)
	_update_slider_label("MusicValue", value)

func _on_brightness_changed(value: float) -> void:
	SettingsManager.set_brightness(value)
	_update_slider_label("BrightnessValue", value, 0.5, 1.5)

func _on_contrast_changed(value: float) -> void:
	SettingsManager.set_contrast(value)
	_update_slider_label("ContrastValue", value, 0.5, 1.5)

func _update_slider_label(label_name: String, value: float, min_val: float = 0.0, max_val: float = 1.0) -> void:
	if not settings_popup:
		return
	var label = settings_popup.find_child(label_name, true, false)
	if label:
		var display_value: int
		if min_val == 0.0 and max_val == 1.0:
			display_value = int(value * 100)
		else:
			display_value = int((value - min_val) / (max_val - min_val) * 100)
		label.text = str(display_value) + "%"

func _update_volume_label(label_name: String, value: float) -> void:
	if settings_popup:
		var label = settings_popup.find_child(label_name, true, false)
		if label:
			label.text = str(int(value * 100)) + "%"

func _on_crt_toggled(enabled: bool) -> void:
	SettingsManager.set_crt_enabled(enabled)

func _on_background_selected(mode: String) -> void:
	SettingsManager.set_background_mode(mode)
	# Refresh visual tab to update selection
	if settings_visual_content:
		settings_visual_content.queue_free()
	_create_visual_tab_content(360)
	settings_visual_content.visible = (settings_current_tab == 1)

func _on_reset_settings_pressed() -> void:
	SettingsManager.reset_to_defaults()
	_close_settings_popup()
	_show_settings_popup()

func _on_settings_overlay_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_close_settings_popup()

func _close_settings_popup() -> void:
	if settings_popup:
		settings_popup.queue_free()
		settings_popup = null
	if settings_overlay:
		settings_overlay.queue_free()
		settings_overlay = null
	settings_audio_content = null
	settings_visual_content = null
	settings_tab_container = null

func _on_restart_run_pressed() -> void:
	_close_settings_popup()
	
	# Delete the saved run for current mode
	GameData.delete_saved_run(GameData.current_mode)
	
	# Reset powered cards counter before reload
	powered_cards_spawned = 0
	
	# Simply reload the current scene - cleanest way to restart
	# NOTE: Everything after this line does NOT execute because the scene is reloaded
	get_tree().reload_current_scene()
	
	# Reset all game state and start fresh
	_clear_all_cards()
	_clear_room_items()
	
	# Reset core variables
	player_health = 20
	max_health = 20
	room_count = 0
	stats_monsters_defeated = 0
	stats_damage_taken = 0
	stats_damage_dealt = 0
	stats_coins_collected = 0
	weapon_max_target = 0
	rerolls_used = 0
	cards_interacted_this_room = false
	game_over = false
	game_over_active = false
	
	# Reset floor tracking if it exists
	if "current_floor" in self:
		current_floor = 1
	if "last_announced_floor" in self:
		last_announced_floor = 0
	
	# Reset economy if Hard mode
	if GameData.current_mode == GameData.GameMode.HARD:
		coins = 0
		if "paid_reroll_cost" in self:
			paid_reroll_cost = base_reroll_cost
		if "earned_free_reroll" in self:
			earned_free_reroll = true
		if "bought_cards_pile" in self:
			bought_cards_pile.clear()
	
	# Clear equipped items
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.queue_free()
		equipped_weapon = null
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.queue_free()
		last_monster_card = null
	if "equipped_joker" in self and equipped_joker and is_instance_valid(equipped_joker):
		equipped_joker.queue_free()
		equipped_joker = null
	
	# Reset item slots if they exist
	if "player_items" in self:
		player_items = ["", "", ""]
		for i in range(3):
			_update_item_slot_visual(i)
	
	# Reset special weapon system
	if "special_weapon_data" in self:
		special_weapon_data = {}
	if "special_weapon_damage_taken" in self:
		special_weapon_damage_taken = 0
	if "special_weapon_used_this_room" in self:
		special_weapon_used_this_room = false
	if "special_weapon_icon" in self and special_weapon_icon:
		special_weapon_icon.visible = false
	if "special_weapon_crafted" in self:
		special_weapon_crafted = false
	if "special_weapon_value" in self:
		special_weapon_value = 0
	if "special_weapon_type" in self:
		special_weapon_type = ""
	if "special_weapon_max_target" in self:
		special_weapon_max_target = 0
	
	# Clear special weapon slots if they exist
	if "special_weapon_cards" in self:
		for i in range(special_weapon_cards.size()):
			special_weapon_cards[i] = null
	if "special_weapon_sprites" in self:
		for i in range(special_weapon_sprites.size()):
			if special_weapon_sprites[i] != null:
				special_weapon_sprites[i].queue_free()
				special_weapon_sprites[i] = null
	
	# Reset visuals
	if "joker_slot_sprite" in self and joker_slot_sprite:
		joker_slot_sprite.visible = true
	
	# Clear discard
	discard_pile_data.clear()
	if last_discard_card and is_instance_valid(last_discard_card):
		last_discard_card.queue_free()
		last_discard_card = null
	if discard_label:
		discard_label.visible = false
	
	# Clear game over container if exists
	if game_over_container and is_instance_valid(game_over_container):
		game_over_container.queue_free()
		game_over_container = null
	
	# Clear dialogue
	dialogue_history = ""
	if dialogue_label:
		dialogue_label.text = ""
	
	# Start fresh
	_start_game()

func _force_door_bare_hand(card: Node) -> void:
	_complete_typing_instantly()
	SoundManager.play("monster", -3.0)
	
	var damage = 10
	
	if shield_active and damage > 0:
		SoundManager.play("shield", -3.0)
		_add_dialogue("You force the creepy door open with brute strength!")
		_add_dialogue_orange("Your shield absorbs the impact!")
		damage = 0
		shield_active = false
		_hide_shield_visual()
	else:
		_add_dialogue("You force the creepy door open with brute strength!")
		_add_dialogue_orange("The door fights back! You take " + str(damage) + " damage!")
	
	player_health -= damage
	_apply_deck_of_thieves_penalty(damage)
	
	if player_health <= 0:
		_check_phoenix_feather()
	
	if damage > 0:
		_show_damage_popup(hand_slot.global_position, damage)
	else:
		_show_zero_damage_popup(hand_slot.global_position)
	
	stats_damage_taken += damage
	
	_add_dialogue("You rush through to the next room...")
	_add_dialogue("")
	
	# Remove door card
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	card.queue_free()
	
	_mark_interaction()
	
	# Clear ALL remaining room cards - skipping the current room
	for remaining_card in room_cards:
		if is_instance_valid(remaining_card):
			if remaining_card.card_picked_up.is_connected(_on_card_picked_up):
				remaining_card.card_picked_up.disconnect(_on_card_picked_up)
			if remaining_card.card_released.is_connected(_on_card_released):
				remaining_card.card_released.disconnect(_on_card_released)
			remaining_card.queue_free()
	room_cards.clear()
	
	_clear_room_items()
	_update_deck_visual()
	_update_ui()
	
	await get_tree().create_timer(0.3).timeout
	_deal_room()


func _force_door_with_weapon(card: Node) -> void:
	var door_value = 10
	
	_complete_typing_instantly()
	SoundManager.play("monster", -3.0)
	
	var damage = max(0, door_value - equipped_weapon.value)
	
	_add_dialogue("You smash the door with your weapon!")
	if damage > 0:
		_add_dialogue_orange("The door splinters violently! You take " + str(damage) + " damage.")
	else:
		_add_dialogue("Your weapon cleaves through the door effortlessly!")
	
	player_health -= damage
	_apply_deck_of_thieves_penalty(damage)
	
	if player_health <= 0:
		_check_phoenix_feather()
	
	if damage > 0:
		_show_damage_popup(weapon_slot.global_position, damage)
	else:
		_show_zero_damage_popup(weapon_slot.global_position)
	
	stats_damage_taken += damage
	
	# Destroy the weapon
	_add_dialogue_orange("Your weapon shatters from the impact!")
	
	if equipped_weapon and is_instance_valid(equipped_weapon):
		equipped_weapon.queue_free()
		equipped_weapon = null
	
	if last_monster_card and is_instance_valid(last_monster_card):
		last_monster_card.queue_free()
		last_monster_card = null
	
	weapon_max_target = 0
	
	_add_dialogue("You rush through to the next room...")
	_add_dialogue("")
	
	# Remove door card
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	card.queue_free()
	
	_mark_interaction()
	
	# Clear ALL remaining room cards - skipping the current room
	for remaining_card in room_cards:
		if is_instance_valid(remaining_card):
			if remaining_card.card_picked_up.is_connected(_on_card_picked_up):
				remaining_card.card_picked_up.disconnect(_on_card_picked_up)
			if remaining_card.card_released.is_connected(_on_card_released):
				remaining_card.card_released.disconnect(_on_card_released)
			remaining_card.queue_free()
	room_cards.clear()
	
	_clear_room_items()
	_update_deck_visual()
	_update_ui()
	
	await get_tree().create_timer(0.3).timeout
	_deal_room()


func _force_door_with_special_weapon(card: Node) -> void:
	if special_weapon_data.size() == 0:
		card.global_position = card.original_position
		return
	if special_weapon_used_this_room:
		_add_dialogue("Special weapon already used this room!")
		card.global_position = card.original_position
		return
	
	var door_value = 10
	var weapon_power = special_weapon_data.base_value + special_weapon_data.bonus_value
	
	_complete_typing_instantly()
	SoundManager.play("monster", -3.0)
	
	_add_dialogue("You unleash your " + special_weapon_data.type + " on the door!")
	
	var damage = max(0, door_value - weapon_power)
	
	if damage > 0:
		player_health -= damage
		_apply_deck_of_thieves_penalty(damage)
		if player_health <= 0:
			_check_phoenix_feather()
		_show_damage_popup(_get_special_weapon_slot_position(), damage)
		stats_damage_taken += damage
		_add_dialogue_orange("The door explodes! You take " + str(damage) + " damage.")
		_special_weapon_take_damage()
	else:
		_show_zero_damage_popup(_get_special_weapon_slot_position())
		_add_dialogue("Your special weapon obliterates the door!")
	
	special_weapon_used_this_room = true
	
	_add_dialogue("You rush through to the next room...")
	_add_dialogue("")
	
	# Remove door card
	room_cards.erase(card)
	card.is_in_room = false
	if card.card_picked_up.is_connected(_on_card_picked_up):
		card.card_picked_up.disconnect(_on_card_picked_up)
	if card.card_released.is_connected(_on_card_released):
		card.card_released.disconnect(_on_card_released)
	card.queue_free()
	
	_update_special_weapon_slot_ui()
	_mark_interaction()
	
	# Clear ALL remaining room cards - skipping the current room
	for remaining_card in room_cards:
		if is_instance_valid(remaining_card):
			if remaining_card.card_picked_up.is_connected(_on_card_picked_up):
				remaining_card.card_picked_up.disconnect(_on_card_picked_up)
			if remaining_card.card_released.is_connected(_on_card_released):
				remaining_card.card_released.disconnect(_on_card_released)
			remaining_card.queue_free()
	room_cards.clear()
	
	_clear_room_items()
	_update_deck_visual()
	_update_ui()
	
	await get_tree().create_timer(0.3).timeout
	_deal_room()

func _setup_cached_styles() -> void:
	# Tooltip style (reused for joker, door tooltips)
	cached_tooltip_style = StyleBoxFlat.new()
	cached_tooltip_style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	cached_tooltip_style.corner_radius_top_left = 6
	cached_tooltip_style.corner_radius_top_right = 6
	cached_tooltip_style.corner_radius_bottom_left = 6
	cached_tooltip_style.corner_radius_bottom_right = 6
	cached_tooltip_style.border_width_left = 2
	cached_tooltip_style.border_width_right = 2
	cached_tooltip_style.border_width_top = 2
	cached_tooltip_style.border_width_bottom = 2
	cached_tooltip_style.border_color = Color(0.5, 0.5, 0.55, 0.8)
	
	# Popup style (reused for discard popup, shop, etc.)
	cached_popup_style = StyleBoxFlat.new()
	cached_popup_style.bg_color = Color(0.1, 0.1, 0.12, 0.98)
	cached_popup_style.corner_radius_top_left = 12
	cached_popup_style.corner_radius_top_right = 12
	cached_popup_style.corner_radius_bottom_left = 12
	cached_popup_style.corner_radius_bottom_right = 12
	cached_popup_style.border_width_left = 3
	cached_popup_style.border_width_right = 3
	cached_popup_style.border_width_top = 3
	cached_popup_style.border_width_bottom = 3
	cached_popup_style.border_color = Color(0.4, 0.35, 0.2)
	
	# Armored tooltip style
	cached_armored_tooltip_style = StyleBoxFlat.new()
	cached_armored_tooltip_style.bg_color = Color(0.15, 0.15, 0.2, 0.95)
	cached_armored_tooltip_style.corner_radius_top_left = 6
	cached_armored_tooltip_style.corner_radius_top_right = 6
	cached_armored_tooltip_style.corner_radius_bottom_left = 6
	cached_armored_tooltip_style.corner_radius_bottom_right = 6
	cached_armored_tooltip_style.border_width_left = 2
	cached_armored_tooltip_style.border_width_right = 2
	cached_armored_tooltip_style.border_width_top = 2
	cached_armored_tooltip_style.border_width_bottom = 2
	cached_armored_tooltip_style.border_color = Color(0.7, 0.75, 0.85, 0.8)
	
	# Powered tooltip style
	cached_powered_tooltip_style = StyleBoxFlat.new()
	cached_powered_tooltip_style.bg_color = Color(0.2, 0.1, 0.25, 0.95)
	cached_powered_tooltip_style.corner_radius_top_left = 6
	cached_powered_tooltip_style.corner_radius_top_right = 6
	cached_powered_tooltip_style.corner_radius_bottom_left = 6
	cached_powered_tooltip_style.corner_radius_bottom_right = 6
	cached_powered_tooltip_style.border_width_left = 2
	cached_powered_tooltip_style.border_width_right = 2
	cached_powered_tooltip_style.border_width_top = 2
	cached_powered_tooltip_style.border_width_bottom = 2
	cached_powered_tooltip_style.border_color = Color(0.6, 0.3, 0.8, 0.8)


func _create_tooltip_style(border_color: Color, bg_color: Color = Color(0.1, 0.1, 0.12, 0.95)) -> StyleBoxFlat:
	var style = cached_tooltip_style.duplicate() if cached_tooltip_style else StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	return style


func _setup_discard_count_label() -> void:
	discard_count_label = Label.new()
	var discard_pos = _get_discard_pile_position()
	discard_count_label.position = discard_pos + Vector2(-15, 45)
	discard_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	discard_count_label.custom_minimum_size = Vector2(30, 20)
	discard_count_label.add_theme_font_size_override("font_size", 12)
	discard_count_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	discard_count_label.text = "0"
	discard_count_label.z_index = 100
	add_child(discard_count_label)


func _update_armorer_badge() -> void:
	# During transition or armory active - destroy badge, don't create
	if armory_transitioning or armory_active:
		if armorer_badge and is_instance_valid(armorer_badge):
			armorer_badge.queue_free()
			armorer_badge = null
		return
	
	# Only show badge if armorer is equipped
	if not armorer_equipped or not equipped_joker or not is_instance_valid(equipped_joker):
		if armorer_badge and is_instance_valid(armorer_badge):
			armorer_badge.queue_free()
			armorer_badge = null
		return
	
	# Count valid discard cards (exclude jokers)
	var valid_count = 0
	for card_data in discard_pile_data:
		if card_data.suit != "joker":
			valid_count += 1
	
	# Don't show badge if no cards
	if valid_count == 0:
		if armorer_badge and is_instance_valid(armorer_badge):
			armorer_badge.queue_free()
			armorer_badge = null
		return
	
	# Create badge if it doesn't exist
	if not armorer_badge or not is_instance_valid(armorer_badge):
		armorer_badge = Label.new()
		armorer_badge.name = "ArmorerBadge"
		armorer_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		armorer_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		armorer_badge.size = Vector2(28, 28)
		armorer_badge.add_theme_font_size_override("font_size", 14)
		armorer_badge.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
		armorer_badge.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		armorer_badge.z_index = 150
		
		var bg = ColorRect.new()
		bg.name = "BadgeBG"
		bg.color = Color(0.8, 0.2, 0.2, 0.95)
		bg.size = Vector2(28, 28)
		bg.position = Vector2(0, 0)
		bg.z_index = -1
		armorer_badge.add_child(bg)
		
		add_child(armorer_badge)
	
	armorer_badge.visible = true
	
	var joker_pos = equipped_joker.global_position
	armorer_badge.position = Vector2(joker_pos.x + 20, joker_pos.y - 45)
	armorer_badge.text = str(valid_count)
	
	var bg = armorer_badge.get_node_or_null("BadgeBG")
	if bg:
		if valid_count >= 100:
			bg.size = Vector2(36, 28)
			armorer_badge.size = Vector2(36, 28)
		elif valid_count >= 10:
			bg.size = Vector2(32, 28)
			armorer_badge.size = Vector2(32, 28)
		else:
			bg.size = Vector2(28, 28)
			armorer_badge.size = Vector2(28, 28)

func _on_armory_sort_pressed() -> void:
	SoundManager.play("card_hover", -5.0)
	
	armory_sort_mode = (armory_sort_mode + 1) % 3
	
	_sort_armory_shown_cards()
	_update_armory_discard_fan()



func _sort_armory_shown_cards() -> void:
	if armory_shown_card_indices.size() <= 1:
		return
	
	match armory_sort_mode:
		0:
			armory_shown_card_indices.sort()
		1:
			armory_shown_card_indices.sort_custom(_compare_by_value)
		2:
			armory_shown_card_indices.sort_custom(_compare_by_suit)


func _compare_by_value(idx_a: int, idx_b: int) -> bool:
	var card_a = discard_pile_data[idx_a]
	var card_b = discard_pile_data[idx_b]
	return card_a.value < card_b.value


func _compare_by_suit(idx_a: int, idx_b: int) -> bool:
	var card_a = discard_pile_data[idx_a]
	var card_b = discard_pile_data[idx_b]
	
	var suit_order = {"hearts": 0, "diamonds": 1, "clubs": 2, "spades": 3}
	var suit_a = suit_order.get(card_a.suit, 4)
	var suit_b = suit_order.get(card_b.suit, 4)
	
	if suit_a != suit_b:
		return suit_a < suit_b
	return card_a.value < card_b.value








func _create_armorer_badge_at_position(joker_pos: Vector2) -> void:
	if not armorer_equipped:
		return
	
	var valid_count = 0
	for card_data in discard_pile_data:
		if card_data.suit != "joker":
			valid_count += 1
	
	if valid_count == 0:
		return
	
	if armorer_badge and is_instance_valid(armorer_badge):
		armorer_badge.queue_free()
		armorer_badge = null
	
	armorer_badge = Label.new()
	armorer_badge.name = "ArmorerBadge"
	armorer_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armorer_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	armorer_badge.size = Vector2(28, 28)
	armorer_badge.add_theme_font_size_override("font_size", 14)
	armorer_badge.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	armorer_badge.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	armorer_badge.z_index = 150
	
	var bg = ColorRect.new()
	bg.name = "BadgeBG"
	bg.color = Color(0.8, 0.2, 0.2, 0.95)
	bg.size = Vector2(28, 28)
	bg.position = Vector2(0, 0)
	bg.z_index = -1
	armorer_badge.add_child(bg)
	
	add_child(armorer_badge)
	
	armorer_badge.position = Vector2(joker_pos.x + 20, joker_pos.y - 45)
	armorer_badge.text = str(valid_count)
	
	if valid_count >= 100:
		bg.size = Vector2(36, 28)
		armorer_badge.size = Vector2(36, 28)
	elif valid_count >= 10:
		bg.size = Vector2(32, 28)
		armorer_badge.size = Vector2(32, 28)


# Create a helper function:
func _apply_deck_of_thieves_penalty(damage: int) -> void:
	if GameData.current_mode != GameData.GameMode.HARD:
		return
	if GameData.active_challenge != GameData.Challenge.DECK_OF_THIEVES:
		return
	if damage <= 0:
		return
	
	var coins_to_remove = min(damage, coins)
	if coins_to_remove > 0:
		coins -= coins_to_remove
		_update_coin_label()
		_add_dialogue_orange("The thieves steal " + str(coins_to_remove) + " coins!")
		
		for i in range(min(coins_to_remove, coin_nodes.size())):
			if coin_nodes.size() > 0:
				var coin = coin_nodes.pop_back()
				if is_instance_valid(coin):
					var tween = create_tween()
					tween.tween_property(coin, "modulate:a", 0.0, 0.3)
					tween.tween_callback(coin.queue_free)

func _show_coin_loss_popup(amount: int) -> void:
	var popup = Label.new()
	popup.text = "-" + str(amount) + " coins"
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.position = Vector2(coin_label.position.x - 50, coin_label.position.y - 30)
	popup.size = Vector2(100, 30)
	popup.add_theme_font_size_override("font_size", 14)
	popup.add_theme_font_override("font", balatro_font)
	popup.add_theme_color_override("font_color", Color(1.0, 0.7, 0.2))
	popup.z_index = 200
	popup.modulate.a = 0.0
	add_child(popup)
	
	var tween = create_tween()
	tween.tween_property(popup, "modulate:a", 1.0, 0.15)
	tween.tween_property(popup, "position:y", popup.position.y - 40, 0.8).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(popup, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tween.tween_callback(popup.queue_free)
func _show_active_challenge() -> void:
	if GameData.current_mode != GameData.GameMode.HARD:
		return
	if GameData.active_challenge == GameData.Challenge.NONE:
		return
	
	var challenge_name = GameData.get_challenge_name(GameData.active_challenge)
	_add_dialogue_orange("CHALLENGE ACTIVE: " + challenge_name)
	_add_dialogue("")
func _get_shop_card_price(base_price: int) -> int:
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		return 0  # Free in The Merchant challenge
	return base_price


func _get_shop_item_price(item_type: String) -> int:
	var base_price = ITEM_TYPES[item_type].price
	if GameData.active_challenge == GameData.Challenge.THE_MERCHANT:
		return 0  # Free in The Merchant challenge
	return base_price

func _create_challenge_label() -> void:
	if GameData.current_mode != GameData.GameMode.HARD:
		return
	if GameData.active_challenge == GameData.Challenge.NONE:
		return
	
	var challenge_label = Label.new()
	challenge_label.name = "ChallengeLabel"
	challenge_label.text = "⚔ " + GameData.get_challenge_name(GameData.active_challenge)
	challenge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	challenge_label.position = Vector2(screen_size.x - 200, 10)
	challenge_label.size = Vector2(190, 30)
	challenge_label.add_theme_font_size_override("font_size", 12)
	challenge_label.add_theme_font_override("font", load("res://fonts/Px437_IBM_BIOS.ttf"))
	challenge_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	challenge_label.z_index = 100
	$UI.add_child(challenge_label)


func _is_reroll_blocked_by_merchant() -> bool:
	return GameData.active_challenge == GameData.Challenge.THE_MERCHANT
