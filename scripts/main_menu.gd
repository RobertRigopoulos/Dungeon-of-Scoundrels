extends Node2D
## MainMenu - Title screen with mode selection, settings, and achievements.
## Displays three mode cards (Beginner, Normal, Hard) that players can select.

# ============================================================================
# VISUAL ELEMENTS
# ============================================================================
var background_rect: ColorRect = null
var background_material: ShaderMaterial = null
var crt_overlay: ColorRect = null
var transition_overlay: ColorRect = null
var title_sprite: Sprite2D = null
var subtitle_label: Label = null

# Camera parallax (follows mouse slightly)
var camera: Camera2D = null
var camera_offset: Vector2 = Vector2.ZERO
var camera_target_offset: Vector2 = Vector2.ZERO
var camera_max_offset: float = 6.0
var camera_smoothing: float = 3.0

# Title shine effect
var title_shine_material: ShaderMaterial = null
var title_hovered: bool = false
var shine_timer: float = 0.0
var shine_interval: float = 4.0
var shine_duration: float = 0.8
var shine_active: bool = false
var shine_progress: float = 0.0

# ============================================================================
# MENU CARDS (Mode Selection)
# ============================================================================
var menu_cards: Array = []
var card_labels: Array = []
var card_popups: Array = []
var card_spacing: float = 280.0
var cards_target_y: float = 0.0
var cards_animating: bool = true
var selected_mode: int = -1
var mode_selection_popup: Panel = null
var title_area: Area2D = null

var card_tints: Array = [
	Color(0.7, 1.0, 0.75),   # Beginner - green tint
	Color(0.75, 0.85, 1.0),  # Normal - blue tint
	Color(0.4, 0.4, 0.4)     # Hard - gray (locked)
]

var card_tints_unlocked: Array = [
	Color(0.7, 1.0, 0.75),
	Color(0.75, 0.85, 1.0),
	Color(1.0, 0.75, 0.75)   # Hard - red tint (unlocked)
]

var popup_texts: Array = [
	"Extra Player Health\nRecommended For New Players",
	"Classic Scoundrel Experience",
	"5 Cards Per Room \n3 Decks \nCan Buy Items \nJokers & Special Cards"
]

var hard_mode_unlocked: bool = true

# ============================================================================
# DRAWER MENU (Links panel)
# ============================================================================
var drawer_panel: Panel = null
var drawer_tab: Button = null
var drawer_open: bool = false
var drawer_width: float = 220.0
var drawer_animating: bool = false

# ============================================================================
# SETTINGS POPUP
# ============================================================================
var settings_popup: Panel = null
var settings_overlay: ColorRect = null
var settings_current_tab: int = 0
var settings_tab_container: Control = null
var settings_audio_content: Control = null
var settings_visual_content: Control = null
var settings_button: Button = null

# ============================================================================
# BEST RUN POPUP
# ============================================================================
var best_run_button: Button = null
var best_run_popup: Panel = null
var best_run_selected_mode: int = 0
var best_run_mode_buttons: Array = []
var best_run_content_container: Control = null

# ============================================================================
# ACHIEVEMENTS POPUP
# ============================================================================
var achievements_button: Button = null
var achievements_popup: Panel = null
var achievements_selected_mode: int = 0
var achievements_mode_buttons: Array = []
var achievements_content_container: Control = null

# ============================================================================
# CHALLENGES POPUP
# ============================================================================
var challenges_button: Button = null
var challenges_popup: Panel = null
var challenges_locked_label: Label = null
var challenges_locked_timer: float = 0.0

# ============================================================================
# MANUAL POPUP (How to Play)
# ============================================================================
var manual_button: Button = null
var manual_popup: Panel = null
var manual_current_tab: int = 0
var manual_tab_buttons: Array = []
var manual_content_container: Control = null
var manual_suit_buttons: Array = []
var manual_selected_suit: int = 0
var manual_current_item_index: int = 0

var manual_item_keys: Array = ["scissors", "magnifying_glass", "key", "magic_potion", "shield", "poison", "hourglass", "mirror_shard", "phoenix_feather", "crowbar"]

var manual_item_descriptions: Dictionary = {
	"scissors": {"name": "Scissors", "desc": "Drag onto a card to split it into two halves.\nA 10 becomes two 5s, a 7 becomes a 3 and 4."},
	"magnifying_glass": {"name": "Magnifying Glass", "desc": "Use to peek at the next 4 cards in the deck.\nHelps you plan your strategy ahead."},
	"key": {"name": "Key", "desc": "A mysterious key...\nIt opens something special in the dungeon."},
	"magic_potion": {"name": "Magic Potion", "desc": "Instantly grants +5 maximum HP\nand heals you for 5 HP."},
	"shield": {"name": "Shield", "desc": "Activates a protective barrier.\nBlocks the next attack completely."},
	"poison": {"name": "Poison", "desc": "Drag onto a monster to poison it.\nHalves the monster's strength value."},
	"hourglass": {"name": "Hourglass", "desc": "Rewinds time to the start of the room.\nRestores health, cards, and items."},
	"mirror_shard": {"name": "Mirror Shard", "desc": "Drag onto a weapon or potion card.\nCreates an exact duplicate of the card."},
	"phoenix_feather": {"name": "Phoenix Feather", "desc": "PASSIVE: Automatically activates on death.\nSurvive with 1 HP. One use only."},
	"crowbar": {"name": "Crowbar", "desc": "Drag onto your weapon slot.\nResets the weapon's target limit."}
}

var manual_item_textures: Dictionary = {
	"scissors": "res://Items/Scissors.png",
	"magnifying_glass": "res://Items/MagnifyingGlass.png",
	"key": "res://Items/Key.png",
	"magic_potion": "res://Items/MagicPotion.png",
	"shield": "res://Items/Shield.png",
	"poison": "res://Items/Poison.png",
	"hourglass": "res://Items/Hourglass.png",
	"mirror_shard": "res://Items/MirrorShard.png",
	"phoenix_feather": "res://Items/Feather.png",
	"crowbar": "res://Items/Crowbar.png"
}

# ============================================================================
# OTHER UI
# ============================================================================
var quit_button: Button = null
var debug_button: Button = null
var delete_save_button: Button = null
var confirm_delete_popup: Panel = null

# ============================================================================
# TRANSITION STATE
# ============================================================================
var transitioning: bool = false
var transition_target_mode: int = 0
var audio_unlocked: bool = false

# Easter egg
var konami_code: Array = [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
var konami_input: Array = []
var konami_unlocked: bool = false

# ============================================================================
# LAYOUT
# ============================================================================
var screen_size: Vector2
var center: Vector2

# Resources
var text_shader: Shader = null
var balatro_font: Font = null
var card_shader: Shader = null
var rain_card_textures: Array = []
var rain_cards: Array = []

# Color theme (matches game)
var color_theme: Dictionary = {
	"color_dark": Color(0.02, 0.01, 0.05, 1.0),
	"color_mid": Color(0.08, 0.04, 0.15, 1.0),
	"color_light": Color(0.15, 0.08, 0.25, 1.0),
	"color_accent": Color(0.4, 0.2, 0.6, 1.0)
}

# ============================================================================
# LIFECYCLE
# ============================================================================

func _ready() -> void:
	hard_mode_unlocked = true

	_calculate_positions()
	_create_background()
	_create_camera()
	_load_resources()
	_create_title()
	_create_menu_cards()
	_create_buttons()
	_create_drawer_menu()
	_create_crt_overlay()

	SettingsManager.settings_changed.connect(_on_settings_changed)
	_apply_visual_settings()

	get_tree().root.size_changed.connect(_on_screen_resize)

	# Handle transition animation if coming from game
	if TransitionManager.is_transitioning:
		_hide_all_for_transition()
		TransitionManager.transition_finished.connect(_on_transition_finished, CONNECT_ONE_SHOT)
		TransitionManager.scene_is_ready()
	else:
		_start_card_animation()

	# Web browsers require user interaction before audio
	if OS.has_feature("web"):
		set_process_input(true)


## Creates the sliding drawer panel with external links
func _create_drawer_menu() -> void:
	drawer_panel = Panel.new()
	drawer_panel.position = Vector2(-drawer_width, screen_size.y / 2 - 150)
	drawer_panel.size = Vector2(drawer_width, 220)
	drawer_panel.z_index = 50
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.08, 0.12, 0.95)
	panel_style.corner_radius_top_right = 15
	panel_style.corner_radius_bottom_right = 15
	panel_style.border_width_left = 0
	panel_style.border_width_right = 3
	panel_style.border_width_top = 3
	panel_style.border_width_bottom = 3
	panel_style.border_color = Color(0.3, 0.35, 0.5, 0.9)
	drawer_panel.add_theme_stylebox_override("panel", panel_style)
	
	# Header
	var header = Label.new()
	header.text = "Links"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.position = Vector2(0, 15)
	header.size = Vector2(drawer_width, 30)
	header.add_theme_font_size_override("font_size", 18)
	if balatro_font:
		header.add_theme_font_override("font", balatro_font)
	header.add_theme_color_override("font_color", Color(0.7, 0.8, 1.0))
	drawer_panel.add_child(header)
	
	# Divider line
	var divider = ColorRect.new()
	divider.color = Color(0.3, 0.35, 0.5, 0.6)
	divider.position = Vector2(20, 50)
	divider.size = Vector2(drawer_width - 40, 2)
	drawer_panel.add_child(divider)
	
	# Button style (shared)
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.15, 0.18, 0.25, 0.9)
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8
	btn_style.border_width_left = 2
	btn_style.border_width_right = 2
	btn_style.border_width_top = 2
	btn_style.border_width_bottom = 2
	btn_style.border_color = Color(0.4, 0.5, 0.7, 0.7)
	
	var btn_hover = btn_style.duplicate()
	btn_hover.bg_color = Color(0.25, 0.3, 0.45, 0.95)
	btn_hover.border_color = Color(0.5, 0.6, 0.9, 0.9)
	
	var btn_pressed = btn_style.duplicate()
	btn_pressed.bg_color = Color(0.1, 0.12, 0.18, 0.95)
	
	# "My Website" button
	var website_button = Button.new()
	website_button.text = "My Website"
	website_button.position = Vector2(15, 65)
	website_button.size = Vector2(drawer_width - 30, 40)
	website_button.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		website_button.add_theme_font_override("font", balatro_font)
	website_button.add_theme_stylebox_override("normal", btn_style.duplicate())
	website_button.add_theme_stylebox_override("hover", btn_hover.duplicate())
	website_button.add_theme_stylebox_override("pressed", btn_pressed.duplicate())
	website_button.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	website_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	website_button.pressed.connect(_on_website_pressed)
	drawer_panel.add_child(website_button)
	
	# "Athyra" button
	var athyra_button = Button.new()
	athyra_button.text = "Athyra (Steam)"
	athyra_button.position = Vector2(15, 115)
	athyra_button.size = Vector2(drawer_width - 30, 40)
	athyra_button.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		athyra_button.add_theme_font_override("font", balatro_font)
	athyra_button.add_theme_stylebox_override("normal", btn_style.duplicate())
	athyra_button.add_theme_stylebox_override("hover", btn_hover.duplicate())
	athyra_button.add_theme_stylebox_override("pressed", btn_pressed.duplicate())
	athyra_button.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	athyra_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	athyra_button.pressed.connect(_on_athyra_pressed)
	drawer_panel.add_child(athyra_button)
	
	add_child(drawer_panel)
	
	# The tab/handle button (always visible on edge) - MORE NOTICEABLE
	drawer_tab = Button.new()
	drawer_tab.text = "›"
	drawer_tab.position = Vector2(0, screen_size.y / 2 - 40)
	drawer_tab.size = Vector2(32, 80)
	drawer_tab.z_index = 51
	drawer_tab.add_theme_font_size_override("font_size", 32)
	if balatro_font:
		drawer_tab.add_theme_font_override("font", balatro_font)
	
	var tab_style = StyleBoxFlat.new()
	tab_style.bg_color = Color(0.2, 0.25, 0.4, 0.95)
	tab_style.corner_radius_top_left = 0
	tab_style.corner_radius_top_right = 12
	tab_style.corner_radius_bottom_left = 0
	tab_style.corner_radius_bottom_right = 12
	tab_style.border_width_left = 0
	tab_style.border_width_right = 3
	tab_style.border_width_top = 3
	tab_style.border_width_bottom = 3
	tab_style.border_color = Color(0.5, 0.6, 0.9, 0.9)
	drawer_tab.add_theme_stylebox_override("normal", tab_style)
	
	var tab_hover = tab_style.duplicate()
	tab_hover.bg_color = Color(0.3, 0.4, 0.6, 1.0)
	tab_hover.border_color = Color(0.7, 0.8, 1.0, 1.0)
	drawer_tab.add_theme_stylebox_override("hover", tab_hover)
	
	drawer_tab.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	drawer_tab.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	drawer_tab.pressed.connect(_on_drawer_tab_pressed)
	
	add_child(drawer_tab)
	
	# Start pulse animation for the tab
	_start_drawer_tab_pulse()


func _start_drawer_tab_pulse() -> void:
	if not drawer_tab:
		return
	
	var pulse_tween = create_tween()
	pulse_tween.set_loops()  # Loop forever
	pulse_tween.tween_property(drawer_tab, "modulate", Color(1.2, 1.2, 1.3, 1.0), 0.8).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	pulse_tween.tween_property(drawer_tab, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.8).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func _on_website_pressed() -> void:
	OS.shell_open("https://robertrigopoulosdev.netlify.app/#about")


func _on_athyra_pressed() -> void:
	OS.shell_open("https://store.steampowered.com/app/3645650/Athyra_Rock_Paper_Scissors/")


func _on_drawer_tab_pressed() -> void:
	if drawer_animating:
		return
	
	drawer_animating = true
	drawer_open = not drawer_open
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	
	if drawer_open:
		# Slide drawer out
		tween.tween_property(drawer_panel, "position:x", 0.0, 0.4)
		tween.tween_property(drawer_tab, "position:x", drawer_width, 0.4)
		# Flip arrow direction
		tween.tween_callback(func(): drawer_tab.text = "‹").set_delay(0.2)
	else:
		# Slide drawer back in
		tween.tween_property(drawer_panel, "position:x", -drawer_width, 0.4)
		tween.tween_property(drawer_tab, "position:x", 0.0, 0.4)
		# Flip arrow direction
		tween.tween_callback(func(): drawer_tab.text = "›").set_delay(0.2)
	
	tween.tween_callback(func(): drawer_animating = false).set_delay(0.4)


func _on_developer_website_pressed() -> void:
	OS.shell_open("https://robertrigopoulosdev.netlify.app/#about")


func _update_drawer_position() -> void:
	if drawer_panel:
		if drawer_open:
			drawer_panel.position = Vector2(0, screen_size.y / 2 - 150)
		else:
			drawer_panel.position = Vector2(-drawer_width, screen_size.y / 2 - 150)
	
	if drawer_tab:
		if drawer_open:
			drawer_tab.position = Vector2(drawer_width, screen_size.y / 2 - 30)
		else:
			drawer_tab.position = Vector2(0, screen_size.y / 2 - 30)


func _apply_visual_settings() -> void:
	if crt_overlay:
		crt_overlay.visible = SettingsManager.crt_enabled
	
	if background_material:
		var mode = SettingsManager.background_mode
		
		if mode == "animated":
			background_material.set_shader_parameter("use_solid_color", false)
		else:
			background_material.set_shader_parameter("use_solid_color", true)
			var solid_color: Color
			match mode:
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

func _hide_all_for_transition() -> void:
	if title_sprite:
		title_sprite.modulate.a = 0.0
	if subtitle_label:
		subtitle_label.modulate.a = 0.0
	
	for card in menu_cards:
		if card.sprite:
			card.sprite.modulate.a = 0.0
		if card.shadow:
			card.shadow.modulate.a = 0.0
		if card.lock_icon:
			card.lock_icon.modulate.a = 0.0
	
	for label in card_labels:
		label.modulate.a = 0.0
	
	for popup in card_popups:
		popup.panel.modulate.a = 0.0
	
	if settings_button:
		settings_button.modulate.a = 0.0
	if best_run_button:
		best_run_button.modulate.a = 0.0
	if debug_button:
		debug_button.modulate.a = 0.0
	if delete_save_button:
		delete_save_button.modulate.a = 0.0
	if quit_button:
		quit_button.modulate.a = 0.0
	if achievements_button:
		achievements_button.modulate.a = 0.0
	if challenges_button:
		challenges_button.modulate.a = 0.0
	if manual_button:
		manual_button.modulate.a = 0.0
	if drawer_panel:
		drawer_panel.modulate.a = 0.0
	if drawer_tab:
		drawer_tab.modulate.a = 0.0


func _on_transition_finished() -> void:
	var duration = 0.4
	
	if title_sprite:
		var tween = create_tween()
		tween.tween_property(title_sprite, "modulate:a", 1.0, duration)
	
	if subtitle_label:
		var tween = create_tween()
		tween.tween_property(subtitle_label, "modulate:a", 1.0, duration).set_delay(0.1)
	
	for i in range(menu_cards.size()):
		var card = menu_cards[i]
		var delay = 0.1 + i * 0.1
		
		if card.sprite:
			var tween = create_tween()
			tween.tween_property(card.sprite, "modulate:a", 1.0, duration).set_delay(delay)
		if card.shadow:
			var tween = create_tween()
			tween.tween_property(card.shadow, "modulate:a", 0.4, duration).set_delay(delay)
		if card.lock_icon:
			var tween = create_tween()
			tween.tween_property(card.lock_icon, "modulate:a", 1.0, duration).set_delay(delay)
		
		var label = card_labels[i]
		var label_tween = create_tween()
		label_tween.tween_property(label, "modulate:a", 1.0, duration).set_delay(delay + 0.1)
	
	var buttons = [settings_button, best_run_button, achievements_button, challenges_button, manual_button, delete_save_button, quit_button]
	for i in range(buttons.size()):
		var btn = buttons[i]
		if btn:
			var tween = create_tween()
			tween.tween_property(btn, "modulate:a", 1.0, duration).set_delay(0.3 + i * 0.05)
	
	# Drawer menu fade in
	if drawer_tab:
		var tween = create_tween()
		tween.tween_property(drawer_tab, "modulate:a", 1.0, duration).set_delay(0.5)
	if drawer_panel:
		var tween = create_tween()
		tween.tween_property(drawer_panel, "modulate:a", 1.0, duration).set_delay(0.5)
	


func _create_transition_overlay() -> void:
	transition_overlay = ColorRect.new()
	transition_overlay.color = Color(0, 0, 0, 0)
	transition_overlay.z_index = 2000
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(transition_overlay)
	_update_transition_overlay_size()


func _update_transition_overlay_size() -> void:
	if transition_overlay:
		var extra = camera_max_offset * 2 + 50
		transition_overlay.position = Vector2(-extra, -extra)
		transition_overlay.size = get_viewport_rect().size + Vector2(extra * 2, extra * 2)

func _input(event: InputEvent) -> void:
	# Unlock audio on first user interaction (web browsers require this)
	if OS.has_feature("web") and not audio_unlocked:
		if event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch:
			if event.pressed:
				_unlock_web_audio()
	
	# Konami code detection
	if event is InputEventKey and event.pressed and not konami_unlocked:
		konami_input.append(event.keycode)
		
		# Keep only the last 10 inputs
		if konami_input.size() > konami_code.size():
			konami_input.pop_front()
		
		# Check if code matches
		if konami_input == konami_code:
			_activate_konami_code()
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode_selection_popup and selected_mode >= 0:
			var popup_rect = Rect2(mode_selection_popup.position, mode_selection_popup.size)
			if not popup_rect.has_point(event.position):
				var clicking_card = false
				for i in range(menu_cards.size()):
					var card = menu_cards[i]
					var card_rect = Rect2(
						card.sprite.position - Vector2(105, 142.5),
						Vector2(210, 285)
					)
					if card_rect.has_point(event.position):
						clicking_card = true
						break
				
				if not clicking_card:
					_close_mode_selection()


func _activate_konami_code() -> void:
	konami_unlocked = true
	
	# Unlock all achievements to enable challenges
	GameData.achievements[GameData.GameMode.BEGINNER]["beaten"] = true
	GameData.achievements[GameData.GameMode.NORMAL]["beaten"] = true
	GameData.achievements[GameData.GameMode.HARD]["beaten"] = true
	GameData.save_data()
	
	# Play a sound if available
	if SoundManager:
		SoundManager.play("buy_sell", -3.0)
	
	# Show unlock message
	var unlock_label = Label.new()
	unlock_label.text = "CHALLENGES UNLOCKED!"
	unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	unlock_label.position = Vector2(screen_size.x / 2 - 200, screen_size.y / 2 - 25)
	unlock_label.size = Vector2(400, 50)
	unlock_label.add_theme_font_size_override("font_size", 28)
	if balatro_font:
		unlock_label.add_theme_font_override("font", balatro_font)
	unlock_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	unlock_label.z_index = 200
	unlock_label.modulate.a = 0.0
	add_child(unlock_label)
	
	# Animate the message
	var tween = create_tween()
	tween.tween_property(unlock_label, "modulate:a", 1.0, 0.3)
	tween.tween_property(unlock_label, "scale", Vector2(1.1, 1.1), 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(unlock_label, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_interval(1.5)
	tween.tween_property(unlock_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(unlock_label.queue_free)
	
	print("Konami Code activated! Challenges unlocked!")


func _unlock_web_audio() -> void:
	audio_unlocked = true
	
	print("Attempting to unlock web audio...")
	
	# Try JavaScript approach as backup
	if OS.has_feature("web"):
		JavaScriptBridge.eval("console.log('Godot: Unlocking audio')")
	
	AudioServer.unlock()
	
	# Check if music player exists and restart
	print("MusicManager playing: ", MusicManager.playing if MusicManager else "NO MANAGER")
	
	MusicManager.stop()
	MusicManager.play()
	
	print("Web audio unlock complete!")
func _create_title() -> void:
	title_sprite = Sprite2D.new()
	title_sprite.texture = load("res://Images/title.png")
	title_sprite.position = Vector2(center.x, -100)
	title_sprite.scale = Vector2(1.5, 1.5)
	title_sprite.z_index = 10
	title_sprite.modulate.a = 0.0
	
	var shine_shader = Shader.new()
	shine_shader.code = """
shader_type canvas_item;

uniform float shine_position : hint_range(-0.5, 1.5) = -0.5;
uniform float shine_width : hint_range(0.05, 0.3) = 0.12;
uniform float shine_intensity : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	
	float angle_offset = (UV.y - 0.5) * 0.3;
	float dist = abs(UV.x - shine_position + angle_offset);
	float shine = smoothstep(shine_width, 0.0, dist) * shine_intensity;
	
	vec3 shine_color = tex_color.rgb + vec3(shine);
	
	COLOR = vec4(shine_color, tex_color.a);
}
"""
	title_shine_material = ShaderMaterial.new()
	title_shine_material.shader = shine_shader
	title_shine_material.set_shader_parameter("shine_position", -0.5)
	title_shine_material.set_shader_parameter("shine_width", 0.12)
	title_shine_material.set_shader_parameter("shine_intensity", 0.6)
	title_sprite.material = title_shine_material
	
	add_child(title_sprite)
	
	_create_title_click_area()
	_preload_rain_card_textures()
	
	subtitle_label = Label.new()
	subtitle_label.text = "The Card Dungeon Crawler"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.position = Vector2(center.x - 400, -80)
	subtitle_label.size = Vector2(800, 40)
	subtitle_label.add_theme_font_size_override("font_size", 16)
	subtitle_label.modulate.a = 0.0
	
	if balatro_font:
		subtitle_label.add_theme_font_override("font", balatro_font)
	subtitle_label.add_theme_color_override("font_color", Color(0.8, 0.5, 0.3))
	
	add_child(subtitle_label)


func _create_title_click_area() -> void:
	title_area = Area2D.new()
	title_area.z_index = 11
	title_area.position = title_sprite.position
	
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	var title_tex = title_sprite.texture
	shape.size = Vector2(title_tex.get_width() * 1.5, title_tex.get_height() * 1.5)
	collision.shape = shape
	
	title_area.add_child(collision)
	title_area.input_event.connect(_on_title_clicked)
	title_area.mouse_entered.connect(_on_title_mouse_entered)
	title_area.mouse_exited.connect(_on_title_mouse_exited)
	
	add_child(title_area)

func _on_title_mouse_entered() -> void:
	title_hovered = true

func _on_title_mouse_exited() -> void:
	title_hovered = false

func _update_title_hover(delta: float) -> void:
	if not title_sprite or not title_area:
		return
	
	title_area.position = title_sprite.position
	
	var target_scale = Vector2(1.6, 1.6) if title_hovered else Vector2(1.5, 1.5)
	title_sprite.scale = title_sprite.scale.lerp(target_scale, delta * 8.0)

func _preload_rain_card_textures() -> void:
	var card_paths = [
		"res://Icons/card_clubs_A.png",
		"res://Icons/card_clubs_J.png",
		"res://Icons/card_clubs_K.png",
		"res://Icons/card_clubs_Q.png",
		"res://Icons/card_diamonds_A.png",
		"res://Icons/card_diamonds_J.png",
		"res://Icons/card_diamonds_K.png",
		"res://Icons/card_diamonds_Q.png",
		"res://Icons/card_hearts_A.png",
		"res://Icons/card_hearts_J.png",
		"res://Icons/card_hearts_K.png",
		"res://Icons/card_hearts_Q.png",
		"res://Icons/card_spades_A.png",
		"res://Icons/card_spades_J.png",
		"res://Icons/card_spades_K.png",
		"res://Icons/card_spades_Q.png"
	]
	
	for path in card_paths:
		var tex = load(path)
		if tex:
			rain_card_textures.append(tex)

func _on_title_clicked(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_spawn_card_rain()

func _spawn_card_rain() -> void:
	if rain_card_textures.is_empty():
		return
	
	var num_cards = randi_range(15, 25)
	
	for i in range(num_cards):
		var card_sprite = Sprite2D.new()
		card_sprite.texture = rain_card_textures[randi() % rain_card_textures.size()]
		
		var spawn_x = title_sprite.position.x + randf_range(-200, 200)
		var spawn_y = title_sprite.position.y - randf_range(20, 80)
		card_sprite.position = Vector2(spawn_x, spawn_y)
		
		var base_scale = randf_range(0.8, 1.5)
		card_sprite.scale = Vector2(base_scale, base_scale)
		card_sprite.rotation = randf_range(-0.3, 0.3)
		card_sprite.z_index = 5
		
		add_child(card_sprite)
		
		var card_data = {
			"sprite": card_sprite,
			"velocity_x": randf_range(-80, 80),
			"velocity_y": randf_range(150, 350),
			"rotation_speed": randf_range(-3.0, 3.0),
			"wobble_phase": randf_range(0, TAU),
			"wobble_speed": randf_range(3.0, 6.0),
			"wobble_amount": randf_range(30, 80),
			"lifetime": 0.0,
			"max_lifetime": randf_range(2.5, 4.0),
			"start_delay": i * 0.02
		}
		rain_cards.append(card_data)
		
		card_sprite.modulate.a = 0.0

func _update_rain_cards(delta: float) -> void:
	var cards_to_remove = []
	
	for card_data in rain_cards:
		card_data.lifetime += delta
		
		if card_data.lifetime < card_data.start_delay:
			continue
		
		var active_time = card_data.lifetime - card_data.start_delay
		var sprite = card_data.sprite
		
		if not is_instance_valid(sprite):
			cards_to_remove.append(card_data)
			continue
		
		if active_time < 0.2:
			sprite.modulate.a = active_time / 0.2
		elif active_time > card_data.max_lifetime - 0.5:
			var fade_progress = (active_time - (card_data.max_lifetime - 0.5)) / 0.5
			sprite.modulate.a = 1.0 - fade_progress
		else:
			sprite.modulate.a = 1.0
		
		sprite.position.x += card_data.velocity_x * delta
		sprite.position.x += sin(active_time * card_data.wobble_speed + card_data.wobble_phase) * card_data.wobble_amount * delta
		sprite.position.y += card_data.velocity_y * delta
		
		card_data.velocity_y += 200 * delta
		sprite.rotation += card_data.rotation_speed * delta
		
		if active_time >= card_data.max_lifetime or sprite.position.y > screen_size.y + 100:
			cards_to_remove.append(card_data)
			sprite.queue_free()
	
	for card_data in cards_to_remove:
		rain_cards.erase(card_data)

func _process(delta: float) -> void:
	if transitioning:
		_update_title_shine(delta)
		return
	_update_title_hover(delta)
	_update_camera_parallax(delta)
	_update_card_animations(delta)
	_update_card_hover_effects(delta)
	_update_popup_animations(delta)
	_update_title_shine(delta)
	_update_rain_cards(delta)
	
	# Handle challenges locked message timer
	if challenges_locked_label:
		challenges_locked_timer -= delta
		if challenges_locked_timer <= 0:
			challenges_locked_label.queue_free()
			challenges_locked_label = null


func _update_title_shine(delta: float) -> void:
	if not title_shine_material:
		return
	
	if title_sprite and title_sprite.modulate.a < 0.99:
		return
	
	shine_timer += delta
	
	if shine_active:
		shine_progress += delta / shine_duration
		if shine_progress >= 1.0:
			shine_active = false
			shine_progress = 0.0
			title_shine_material.set_shader_parameter("shine_position", -0.5)
		else:
			var pos = lerp(-0.3, 1.3, shine_progress)
			title_shine_material.set_shader_parameter("shine_position", pos)
	else:
		if shine_timer >= shine_interval:
			shine_timer = 0.0
			shine_active = true
			shine_progress = 0.0

func _calculate_positions() -> void:
	screen_size = get_viewport_rect().size
	center = screen_size / 2
	cards_target_y = center.y + 30  

func _load_resources() -> void:
	text_shader = load("res://shaders/text_effect.gdshader")
	balatro_font = load("res://fonts/Px437_IBM_BIOS.ttf")
	card_shader = load("res://shaders/card_3d.gdshader")

func _create_background() -> void:
	background_rect = ColorRect.new()
	background_rect.z_index = -100
	background_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var shader = load("res://shaders/background.gdshader")
	background_material = ShaderMaterial.new()
	background_material.shader = shader
	background_rect.material = background_material
	
	for key in color_theme:
		background_material.set_shader_parameter(key, color_theme[key])
	
	background_material.set_shader_parameter("swirl_type_current", 0)
	background_material.set_shader_parameter("swirl_type_next", 0)
	background_material.set_shader_parameter("swirl_blend", 0.0)
	
	add_child(background_rect)
	move_child(background_rect, 0)
	_update_background_size()

func _update_background_size() -> void:
	if background_rect:
		var extra = camera_max_offset * 2 + 50
		background_rect.position = Vector2(-extra, -extra)
		background_rect.size = get_viewport_rect().size + Vector2(extra * 2, extra * 2)

func _create_camera() -> void:
	camera = Camera2D.new()
	camera.enabled = true
	camera.position = center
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

func _create_menu_cards() -> void:
	var card_texture = load("res://assets/cards/card_back.png")
	var lock_texture = load("res://Icons/lock.png")
	var mode_names = ["Beginner", "Normal", "Hard"]
	var card_positions = [
		Vector2(center.x - card_spacing, -200),
		Vector2(center.x, -200),
		Vector2(center.x + card_spacing, -200)
	]
	
	for i in range(3):
		var is_locked = (i == 2 and not hard_mode_unlocked)
		
		var card_data = {
			"sprite": null,
			"shadow": null,
			"shader_material": null,
			"position": card_positions[i],
			"target_y": cards_target_y,
			"start_delay": i * 0.15,
			"is_hovered": false,
			"hover_intensity": 0.0,
			"wave_phase": randf() * TAU,
			"wave_time": 0.0,
			"is_locked": is_locked,
			"lock_icon": null,
			"tint": card_tints[i] if is_locked or i != 2 else card_tints_unlocked[i]
		}
		
		var popup_data = _create_popup(i, card_positions[i])
		card_popups.append(popup_data)
		
		var shadow = Sprite2D.new()
		shadow.texture = card_texture
		shadow.modulate = Color(0, 0, 0, 0.4)
		shadow.position = card_positions[i] + Vector2(8, 8)
		shadow.scale = Vector2(3, 3)
		shadow.z_index = 9
		add_child(shadow)
		card_data.shadow = shadow
		
		var card_sprite = Sprite2D.new()
		card_sprite.texture = card_texture
		card_sprite.position = card_positions[i]
		card_sprite.scale = Vector2(3, 3)
		card_sprite.z_index = 10
		
		var shader_mat = ShaderMaterial.new()
		shader_mat.shader = card_shader
		shader_mat.set_shader_parameter("hover_intensity", 0.0)
		shader_mat.set_shader_parameter("card_tint", card_data.tint)
		card_sprite.material = shader_mat
		card_data.shader_material = shader_mat
		
		add_child(card_sprite)
		card_data.sprite = card_sprite
		
		if is_locked:
			var lock_icon = Sprite2D.new()
			lock_icon.texture = lock_texture
			lock_icon.position = card_positions[i]
			lock_icon.scale = Vector2(2, 2)
			lock_icon.z_index = 11
			add_child(lock_icon)
			card_data.lock_icon = lock_icon
		
		var area = Area2D.new()
		area.position = card_positions[i]
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(70, 95) * 3
		collision.shape = shape
		area.add_child(collision)
		area.input_event.connect(_on_card_clicked.bind(i))
		area.mouse_entered.connect(_on_card_mouse_entered.bind(i))
		area.mouse_exited.connect(_on_card_mouse_exited.bind(i))
		add_child(area)
		card_data.area = area
		
		menu_cards.append(card_data)
		
		var label = Label.new()
		label.text = mode_names[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(card_positions[i].x - 75, -200 + 125)
		label.size = Vector2(150, 30)
		label.add_theme_font_size_override("font_size", 14)
		label.modulate.a = 0.0
		
		if balatro_font:
			label.add_theme_font_override("font", balatro_font)
		label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		
		var label_mat = ShaderMaterial.new()
		label_mat.shader = text_shader
		label_mat.set_shader_parameter("wave_amount", 0.3)
		label_mat.set_shader_parameter("pulse_amount", 0.02)
		label_mat.set_shader_parameter("wave_speed", 2.0)
		label_mat.set_shader_parameter("label_size", label.size)
		label.material = label_mat
		
		add_child(label)
		card_labels.append(label)

func _create_popup(card_index: int, card_pos: Vector2) -> Dictionary:
	var popup_height = 70
	var popup_width = 250
	if card_index == 2:
		popup_height = 130
		popup_width = 220
	
	var popup_panel = Panel.new()
	popup_panel.z_index = 15
	popup_panel.size = Vector2(popup_width, popup_height)
	popup_panel.position = Vector2(card_pos.x - popup_width / 2, cards_target_y - 140)
	popup_panel.modulate.a = 0.0
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.4, 0.45, 0.9)
	popup_panel.add_theme_stylebox_override("panel", style)
	
	var popup_label = Label.new()
	popup_label.text = popup_texts[card_index]
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.position = Vector2(10, 5)
	popup_label.size = Vector2(popup_width - 20, popup_height - 10)
	popup_label.add_theme_font_size_override("font_size", 10)
	popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	if balatro_font:
		popup_label.add_theme_font_override("font", balatro_font)
	popup_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	
	popup_panel.add_child(popup_label)
	add_child(popup_panel)
	
	return {
		"panel": popup_panel,
		"label": popup_label,
		"target_y_hidden": cards_target_y - 120,
		"target_y_visible": cards_target_y - 220 if card_index != 2 else cards_target_y - 260,
		"current_y": cards_target_y - 120,
		"visible": false,
		"width": popup_width
	}

func _update_popup_animations(delta: float) -> void:
	for i in range(card_popups.size()):
		var popup = card_popups[i]
		var card = menu_cards[i]
		
		var target_y = popup.target_y_visible if card.is_hovered else popup.target_y_hidden
		var target_alpha = 1.0 if card.is_hovered else 0.0
		
		popup.current_y = lerp(popup.current_y, target_y, delta * 8.0)
		popup.panel.position.y = popup.current_y
		popup.panel.modulate.a = lerp(popup.panel.modulate.a, target_alpha, delta * 8.0)

func _create_buttons() -> void:
	var button_y = screen_size.y - 80
	var button_size = Vector2(60, 60)
	
	# Settings button - bottom left
	settings_button = Button.new()
	settings_button.text = ""
	settings_button.position = Vector2(20, screen_size.y - 80)
	settings_button.size = button_size
	settings_button.pressed.connect(_on_settings_pressed)
	
	var settings_icon = TextureRect.new()
	settings_icon.texture = load("res://Icons/tool_wrench.png")
	settings_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	settings_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	settings_icon.custom_minimum_size = Vector2(32, 32)
	settings_icon.position = Vector2(14, 14)
	settings_button.add_child(settings_icon)
	
	var settings_style = StyleBoxFlat.new()
	settings_style.bg_color = Color(0.15, 0.15, 0.18, 0.9)
	settings_style.corner_radius_top_left = 12
	settings_style.corner_radius_top_right = 12
	settings_style.corner_radius_bottom_left = 12
	settings_style.corner_radius_bottom_right = 12
	settings_style.border_width_left = 2
	settings_style.border_width_right = 2
	settings_style.border_width_top = 2
	settings_style.border_width_bottom = 2
	settings_style.border_color = Color(0.4, 0.4, 0.45, 0.9)
	settings_button.add_theme_stylebox_override("normal", settings_style)
	
	var settings_hover = settings_style.duplicate()
	settings_hover.bg_color = Color(0.25, 0.25, 0.28, 0.95)
	settings_button.add_theme_stylebox_override("hover", settings_hover)
	
	var settings_pressed = settings_style.duplicate()
	settings_pressed.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	settings_button.add_theme_stylebox_override("pressed", settings_pressed)
	
	add_child(settings_button)
	
	# Quit button - next to settings
	quit_button = Button.new()
	quit_button.text = ""
	quit_button.position = Vector2(90, screen_size.y - 80)
	quit_button.size = button_size
	quit_button.add_theme_stylebox_override("normal", settings_style.duplicate())
	quit_button.add_theme_stylebox_override("hover", settings_hover.duplicate())
	quit_button.add_theme_stylebox_override("pressed", settings_pressed.duplicate())
	quit_button.pressed.connect(_on_quit_pressed)
	
	var quit_icon = TextureRect.new()
	quit_icon.texture = load("res://Icons/door_disabled.png")
	quit_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quit_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	quit_icon.custom_minimum_size = Vector2(32, 32)
	quit_icon.position = Vector2(14, 14)
	quit_button.add_child(quit_icon)
	
	add_child(quit_button)
	
	# Delete Save button (bottom right)
	delete_save_button = Button.new()
	delete_save_button.text = "Delete Save"
	delete_save_button.position = Vector2(screen_size.x - 140, button_y)
	delete_save_button.size = Vector2(120, 40)
	delete_save_button.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		delete_save_button.add_theme_font_override("font", balatro_font)
	delete_save_button.pressed.connect(_on_delete_save_pressed)
	
	var delete_style = StyleBoxFlat.new()
	delete_style.bg_color = Color(0.25, 0.1, 0.1, 0.9)
	delete_style.corner_radius_top_left = 8
	delete_style.corner_radius_top_right = 8
	delete_style.corner_radius_bottom_left = 8
	delete_style.corner_radius_bottom_right = 8
	delete_style.border_width_left = 2
	delete_style.border_width_right = 2
	delete_style.border_width_top = 2
	delete_style.border_width_bottom = 2
	delete_style.border_color = Color(0.5, 0.2, 0.2, 0.9)
	delete_save_button.add_theme_stylebox_override("normal", delete_style)
	
	var delete_hover = delete_style.duplicate()
	delete_hover.bg_color = Color(0.4, 0.15, 0.15, 0.95)
	delete_save_button.add_theme_stylebox_override("hover", delete_hover)
	
	var delete_pressed = delete_style.duplicate()
	delete_pressed.bg_color = Color(0.15, 0.05, 0.05, 0.95)
	delete_save_button.add_theme_stylebox_override("pressed", delete_pressed)
	
	add_child(delete_save_button)
	
# Replace the CENTER BUTTONS section in _create_buttons() with this:

	# Replace the CENTER BUTTONS section in _create_buttons() with this:

# Alternative approach - let buttons auto-size, then position them centered as a group

# CENTER BUTTONS - Create first, then position based on actual sizes
	var btn_h = 40
	var gap = 15
	var screen_center_x = screen_size.x / 2.0
	
	# Create buttons first without positioning
	best_run_button = Button.new()
	best_run_button.text = "Best Runs"
	best_run_button.custom_minimum_size = Vector2(95, btn_h)
	best_run_button.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		best_run_button.add_theme_font_override("font", balatro_font)
	best_run_button.pressed.connect(_on_best_run_pressed)
	best_run_button.add_theme_stylebox_override("normal", settings_style.duplicate())
	best_run_button.add_theme_stylebox_override("hover", settings_hover.duplicate())
	best_run_button.add_theme_stylebox_override("pressed", settings_pressed.duplicate())
	add_child(best_run_button)
	
	achievements_button = Button.new()
	achievements_button.text = "Achievements"
	achievements_button.custom_minimum_size = Vector2(95, btn_h)
	achievements_button.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		achievements_button.add_theme_font_override("font", balatro_font)
	achievements_button.pressed.connect(_on_achievements_pressed)
	achievements_button.add_theme_stylebox_override("normal", settings_style.duplicate())
	achievements_button.add_theme_stylebox_override("hover", settings_hover.duplicate())
	achievements_button.add_theme_stylebox_override("pressed", settings_pressed.duplicate())
	add_child(achievements_button)
	
	challenges_button = Button.new()
	challenges_button.text = "Challenges"
	challenges_button.custom_minimum_size = Vector2(95, btn_h)
	challenges_button.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		challenges_button.add_theme_font_override("font", balatro_font)
	challenges_button.pressed.connect(_on_challenges_pressed)
	challenges_button.add_theme_stylebox_override("normal", settings_style.duplicate())
	challenges_button.add_theme_stylebox_override("hover", settings_hover.duplicate())
	challenges_button.add_theme_stylebox_override("pressed", settings_pressed.duplicate())
	add_child(challenges_button)
	
	manual_button = Button.new()
	manual_button.text = "Manual"
	manual_button.custom_minimum_size = Vector2(95, btn_h)
	manual_button.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		manual_button.add_theme_font_override("font", balatro_font)
	manual_button.pressed.connect(_on_manual_pressed)
	manual_button.add_theme_stylebox_override("normal", settings_style.duplicate())
	manual_button.add_theme_stylebox_override("hover", settings_hover.duplicate())
	manual_button.add_theme_stylebox_override("pressed", settings_pressed.duplicate())
	add_child(manual_button)
	
	# Wait for sizes to be calculated, then position as centered group
	await get_tree().process_frame
	
	var w1 = best_run_button.size.x
	var w2 = achievements_button.size.x
	var w3 = challenges_button.size.x
	var w4 = manual_button.size.x
	var total_width = w1 + gap + w2 + gap + w3 + gap + w4
	var start_x = screen_center_x - (total_width / 2.0)
	
	best_run_button.position = Vector2(start_x, button_y)
	achievements_button.position = Vector2(start_x + w1 + gap, button_y)
	challenges_button.position = Vector2(start_x + w1 + gap + w2 + gap, button_y)
	manual_button.position = Vector2(start_x + w1 + gap + w2 + gap + w3 + gap, button_y)






func _on_challenges_pressed() -> void:
	# Close other popups if open
	if best_run_popup:
		_close_best_run_popup()
	if achievements_popup:
		_close_achievements_popup()
	
	if not GameData.are_challenges_unlocked():
		_show_challenges_locked_message()
	else:
		_show_challenges_popup()


func _show_challenges_locked_message() -> void:
	if challenges_locked_label:
		challenges_locked_label.queue_free()
		challenges_locked_label = null
	
	challenges_locked_label = Label.new()
	challenges_locked_label.text = "Beat all 3 modes to unlock Challenges!"
	challenges_locked_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenges_locked_label.position = Vector2(center.x - 200, challenges_button.position.y - 35)
	challenges_locked_label.size = Vector2(400, 30)
	challenges_locked_label.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		challenges_locked_label.add_theme_font_override("font", balatro_font)
	challenges_locked_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3))
	challenges_locked_label.z_index = 50
	add_child(challenges_locked_label)
	
	challenges_locked_timer = 2.5



func _show_challenges_popup() -> void:
	if challenges_popup:
		challenges_popup.queue_free()
	
	challenges_popup = Panel.new()
	var popup_width = 460
	var popup_height = 580
	challenges_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	challenges_popup.size = Vector2(popup_width, popup_height)
	challenges_popup.z_index = 100
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.12, 0.95)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.7, 0.3, 0.3, 0.9)
	challenges_popup.add_theme_stylebox_override("panel", style)
	
	# Title
	var title = Label.new()
	title.text = "Challenges"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 12)
	title.size = Vector2(popup_width, 30)
	title.add_theme_font_size_override("font_size", 24)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	challenges_popup.add_child(title)
	
	# Subtitle
	var subtitle = Label.new()
	subtitle.text = "Only one challenge can be active at a time"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(0, 40)
	subtitle.size = Vector2(popup_width, 18)
	subtitle.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		subtitle.add_theme_font_override("font", balatro_font)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	challenges_popup.add_child(subtitle)
	
	# Challenge rows - NONE first, then the others
	var challenges = [
		GameData.Challenge.NONE,
		GameData.Challenge.NO_JOKERS,
		GameData.Challenge.NO_SELLING,
		GameData.Challenge.NO_POTIONS,
		GameData.Challenge.THE_MERCHANT,
		GameData.Challenge.DECK_OF_THIEVES
	]
	
	var y_pos = 65
	var row_height = 70
	var margin = 15
	var btn_width = popup_width - margin * 2
	var row_spacing = 5
	
	for challenge in challenges:
		_create_challenge_row(challenges_popup, challenge, y_pos, btn_width, row_height, margin)
		y_pos += row_height + row_spacing
	
	# Close button
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.position = Vector2((popup_width - 100) / 2, popup_height - 48)
	close_btn.size = Vector2(100, 35)
	close_btn.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		close_btn.add_theme_font_override("font", balatro_font)
	close_btn.pressed.connect(_close_challenges_popup)
	
	var close_style = StyleBoxFlat.new()
	close_style.bg_color = Color(0.2, 0.18, 0.22, 0.9)
	close_style.corner_radius_top_left = 8
	close_style.corner_radius_top_right = 8
	close_style.corner_radius_bottom_left = 8
	close_style.corner_radius_bottom_right = 8
	close_btn.add_theme_stylebox_override("normal", close_style)
	var close_hover = close_style.duplicate()
	close_hover.bg_color = Color(0.3, 0.25, 0.3, 0.95)
	close_btn.add_theme_stylebox_override("hover", close_hover)
	challenges_popup.add_child(close_btn)
	
	add_child(challenges_popup)

func _create_challenge_option(parent: Panel, popup_width: float, y_pos: float, challenge: int) -> void:
	var is_active = GameData.active_challenge == challenge
	var btn_width = popup_width - 40
	var btn_height = 55 if challenge != GameData.Challenge.NONE else 35
	
	var btn = Button.new()
	btn.position = Vector2(20, y_pos)
	btn.size = Vector2(btn_width, btn_height)
	btn.pressed.connect(_on_challenge_selected.bind(challenge))
	
	var btn_style = StyleBoxFlat.new()
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8
	
	if is_active:
		btn_style.bg_color = Color(0.3, 0.5, 0.3, 0.9)
		btn_style.border_width_left = 2
		btn_style.border_width_right = 2
		btn_style.border_width_top = 2
		btn_style.border_width_bottom = 2
		btn_style.border_color = Color(0.5, 1.0, 0.5, 0.9)
	else:
		btn_style.bg_color = Color(0.15, 0.15, 0.18, 0.9)
		btn_style.border_width_left = 1
		btn_style.border_width_right = 1
		btn_style.border_width_top = 1
		btn_style.border_width_bottom = 1
		btn_style.border_color = Color(0.3, 0.3, 0.35, 0.9)
	
	btn.add_theme_stylebox_override("normal", btn_style)
	
	var hover_style = btn_style.duplicate()
	hover_style.bg_color = btn_style.bg_color.lightened(0.1)
	btn.add_theme_stylebox_override("hover", hover_style)
	
	var pressed_style = btn_style.duplicate()
	pressed_style.bg_color = btn_style.bg_color.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	
	parent.add_child(btn)
	
	# Challenge name
	var name_label = Label.new()
	if challenge == GameData.Challenge.NONE:
		name_label.text = "No Challenge"
	else:
		name_label.text = GameData.challenge_data[challenge]["name"]
	name_label.position = Vector2(30, y_pos + 5)
	name_label.size = Vector2(btn_width - 40, 20)
	name_label.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		name_label.add_theme_font_override("font", balatro_font)
	
	if is_active:
		name_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	else:
		name_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(name_label)
	
	# Description (not for NONE)
	if challenge != GameData.Challenge.NONE:
		var desc_label = Label.new()
		var data = GameData.challenge_data[challenge]
		
		if data.has("description"):
			desc_label.text = data["description"]
		else:
			desc_label.text = "+ " + data["positive"] + "\n- " + data["negative"]
		
		desc_label.position = Vector2(30, y_pos + 25)
		desc_label.size = Vector2(btn_width - 40, 30)
		desc_label.add_theme_font_size_override("font_size", 10)
		if balatro_font:
			desc_label.add_theme_font_override("font", balatro_font)
		desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(desc_label)


func _on_challenge_selected(challenge: int) -> void:
	# If selecting a different challenge, delete the Hard mode saved run
	if challenge != GameData.active_challenge:
		if GameData.has_saved_run(GameData.GameMode.HARD):
			GameData.delete_saved_run(GameData.GameMode.HARD)
			print("Deleted Hard mode saved run due to challenge change")
	
	GameData.set_challenge(challenge)
	GameData.save_data()
	_show_challenges_popup()


func _close_challenges_popup() -> void:
	if challenges_popup:
		challenges_popup.queue_free()
		challenges_popup = null

func _on_quit_pressed() -> void:
	if OS.has_feature("web"):
		# Web builds can't quit - reload to "reset" the game
		JavaScriptBridge.eval("window.location.reload()")
	else:
		get_tree().quit()

func _on_debug_pressed() -> void:
	GameData.debug_mode = not GameData.debug_mode
	GameData.save_data()
	_update_debug_button_style()
	
	if GameData.debug_mode:
		GameData.unlock_hard_mode()
		hard_mode_unlocked = true
		
		if menu_cards.size() > 2:
			var card = menu_cards[2]
			card.is_locked = false
			card.tint = card_tints_unlocked[2]
			if card.shader_material:
				card.shader_material.set_shader_parameter("card_tint", card.tint)
			if card.lock_icon:
				card.lock_icon.queue_free()
				card.lock_icon = null

func _update_debug_button_style() -> void:
	if not debug_button:
		return
	
	debug_button.text = "DEBUG: ON" if GameData.debug_mode else "DEBUG: OFF"
	
	var debug_style = StyleBoxFlat.new()
	debug_style.bg_color = Color(0.15, 0.3, 0.15, 0.9) if GameData.debug_mode else Color(0.15, 0.15, 0.3, 0.9)
	debug_style.corner_radius_top_left = 8
	debug_style.corner_radius_top_right = 8
	debug_style.corner_radius_bottom_left = 8
	debug_style.corner_radius_bottom_right = 8
	debug_style.border_width_left = 2
	debug_style.border_width_right = 2
	debug_style.border_width_top = 2
	debug_style.border_width_bottom = 2
	debug_style.border_color = Color(0.3, 0.6, 0.3, 0.9) if GameData.debug_mode else Color(0.3, 0.3, 0.6, 0.9)
	debug_button.add_theme_stylebox_override("normal", debug_style)
	
	var debug_hover = debug_style.duplicate()
	debug_hover.bg_color = Color(0.2, 0.4, 0.2, 0.95) if GameData.debug_mode else Color(0.2, 0.2, 0.4, 0.95)
	debug_button.add_theme_stylebox_override("hover", debug_hover)
	
	var debug_pressed = debug_style.duplicate()
	debug_pressed.bg_color = Color(0.1, 0.2, 0.1, 0.95) if GameData.debug_mode else Color(0.1, 0.1, 0.2, 0.95)
	debug_button.add_theme_stylebox_override("pressed", debug_pressed)

func _on_delete_save_pressed() -> void:
	_show_delete_confirm_popup()

func _show_delete_confirm_popup() -> void:
	if confirm_delete_popup:
		confirm_delete_popup.queue_free()
	
	confirm_delete_popup = Panel.new()
	var popup_width = 450
	var popup_height = 220
	confirm_delete_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	confirm_delete_popup.size = Vector2(popup_width, popup_height)
	confirm_delete_popup.z_index = 200
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.08, 0.08, 0.98)
	style.corner_radius_top_left = 15
	style.corner_radius_top_right = 15
	style.corner_radius_bottom_left = 15
	style.corner_radius_bottom_right = 15
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.6, 0.2, 0.2, 0.9)
	confirm_delete_popup.add_theme_stylebox_override("panel", style)
	
	var title = Label.new()
	title.text = "Delete All Save Data?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 30)
	title.size = Vector2(popup_width, 30)
	title.add_theme_font_size_override("font_size", 16)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	confirm_delete_popup.add_child(title)
	
	var warning = Label.new()
	warning.text = "This will delete all best runs\nand achievements.\nThis cannot be undone!"
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.position = Vector2(30, 75)
	warning.size = Vector2(popup_width - 60, 60)
	warning.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		warning.add_theme_font_override("font", balatro_font)
	warning.add_theme_color_override("font_color", Color(0.8, 0.7, 0.7))
	confirm_delete_popup.add_child(warning)
	
	var confirm_btn = Button.new()
	confirm_btn.text = "DELETE"
	confirm_btn.position = Vector2(popup_width / 2 - 115, popup_height - 65)
	confirm_btn.size = Vector2(100, 40)
	confirm_btn.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		confirm_btn.add_theme_font_override("font", balatro_font)
	confirm_btn.pressed.connect(_confirm_delete_save)
	
	var confirm_style = StyleBoxFlat.new()
	confirm_style.bg_color = Color(0.5, 0.15, 0.15, 0.95)
	confirm_style.corner_radius_top_left = 8
	confirm_style.corner_radius_top_right = 8
	confirm_style.corner_radius_bottom_left = 8
	confirm_style.corner_radius_bottom_right = 8
	confirm_btn.add_theme_stylebox_override("normal", confirm_style)
	
	var confirm_hover = confirm_style.duplicate()
	confirm_hover.bg_color = Color(0.7, 0.2, 0.2, 0.95)
	confirm_btn.add_theme_stylebox_override("hover", confirm_hover)
	
	confirm_delete_popup.add_child(confirm_btn)
	
	var cancel_btn = Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.position = Vector2(popup_width / 2 + 15, popup_height - 65)
	cancel_btn.size = Vector2(100, 40)
	cancel_btn.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		cancel_btn.add_theme_font_override("font", balatro_font)
	cancel_btn.pressed.connect(_close_delete_confirm_popup)
	confirm_delete_popup.add_child(cancel_btn)
	
	add_child(confirm_delete_popup)

func _confirm_delete_save() -> void:
	for mode in GameData.best_runs:
		GameData.best_runs[mode] = null
	
	GameData.clear_achievements()
	
	GameData.delete_saved_run(GameData.GameMode.BEGINNER)
	GameData.delete_saved_run(GameData.GameMode.NORMAL)
	GameData.delete_saved_run(GameData.GameMode.HARD)
	
	# Also reset active challenge
	GameData.set_challenge(GameData.Challenge.NONE)
	
	GameData.save_data()
	_close_delete_confirm_popup()
	get_tree().reload_current_scene()

func _close_delete_confirm_popup() -> void:
	if confirm_delete_popup:
		confirm_delete_popup.queue_free()
		confirm_delete_popup = null

func _on_best_run_pressed() -> void:
	if achievements_popup:
		_close_achievements_popup()
	if challenges_popup:
		_close_challenges_popup()
	_show_best_run_popup()

func _show_best_run_popup() -> void:
	if best_run_popup:
		best_run_popup.queue_free()
	
	best_run_selected_mode = 0
	best_run_mode_buttons.clear()
	
	best_run_popup = Panel.new()
	var popup_width = 400
	var popup_height = 320
	best_run_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	best_run_popup.size = Vector2(popup_width, popup_height)
	best_run_popup.z_index = 100
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.5, 0.4, 0.3, 0.9)
	best_run_popup.add_theme_stylebox_override("panel", style)
	
	var title = Label.new()
	title.text = "Best Runs"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 15)
	title.size = Vector2(popup_width, 35)
	title.add_theme_font_size_override("font_size", 26)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	best_run_popup.add_child(title)
	
	var mode_names = ["Beginner", "Normal", "Hard"]
	var button_width = 110
	var button_spacing = 10
	var total_buttons_width = (button_width * 3) + (button_spacing * 2)
	var buttons_start_x = (popup_width - total_buttons_width) / 2
	
	for i in range(3):
		var btn = Button.new()
		btn.text = mode_names[i]
		btn.position = Vector2(buttons_start_x + i * (button_width + button_spacing), 55)
		btn.size = Vector2(button_width, 35)
		btn.add_theme_font_size_override("font_size", 12)
		if balatro_font:
			btn.add_theme_font_override("font", balatro_font)
		btn.pressed.connect(_on_best_run_mode_selected.bind(i))
		best_run_mode_buttons.append(btn)
		best_run_popup.add_child(btn)
	
	best_run_content_container = Control.new()
	best_run_content_container.position = Vector2(0, 100)
	best_run_content_container.size = Vector2(popup_width, 160)
	best_run_popup.add_child(best_run_content_container)
	
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.position = Vector2((popup_width - 100) / 2, popup_height - 55)
	close_btn.size = Vector2(100, 35)
	close_btn.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		close_btn.add_theme_font_override("font", balatro_font)
	close_btn.pressed.connect(_close_best_run_popup)
	best_run_popup.add_child(close_btn)
	
	add_child(best_run_popup)
	
	_on_best_run_mode_selected(0)

func _on_best_run_mode_selected(mode_index: int) -> void:
	best_run_selected_mode = mode_index
	_update_best_run_button_styles()
	_update_best_run_content()

func _update_best_run_content() -> void:
	if not best_run_content_container:
		return
	
	for child in best_run_content_container.get_children():
		child.queue_free()
	
	var modes = [GameData.GameMode.BEGINNER, GameData.GameMode.NORMAL, GameData.GameMode.HARD]
	var mode_names = ["Beginner", "Normal", "Hard"]
	var mode = modes[best_run_selected_mode]
	var data = GameData.get_best_run(mode)
	
	var container_width = best_run_content_container.size.x
	
	var mode_title = Label.new()
	mode_title.text = mode_names[best_run_selected_mode] + " Mode"
	mode_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_title.position = Vector2(0, 10)
	mode_title.size = Vector2(container_width, 30)
	mode_title.add_theme_font_size_override("font_size", 18)
	if balatro_font:
		mode_title.add_theme_font_override("font", balatro_font)
	mode_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	best_run_content_container.add_child(mode_title)
	
	if data.has_data:
		var y_pos = 50
		var stats = [
			["Score", str(data.score)],
			["Monsters Defeated", str(data.monsters_defeated)],
			["Damage Dealt", str(data.damage_dealt)],
			["Damage Taken", str(data.damage_taken)]
		]
		
		if best_run_selected_mode == 2:
			stats.append(["Coins Collected", str(data.coins_collected)])
		
		for stat in stats:
			var stat_label = Label.new()
			stat_label.text = stat[0] + ":"
			stat_label.position = Vector2(50, y_pos)
			stat_label.size = Vector2(180, 24)
			stat_label.add_theme_font_size_override("font_size", 13)
			if balatro_font:
				stat_label.add_theme_font_override("font", balatro_font)
			stat_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
			best_run_content_container.add_child(stat_label)
			
			var value_label = Label.new()
			value_label.text = stat[1]
			value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value_label.position = Vector2(container_width - 180, y_pos)
			value_label.size = Vector2(130, 24)
			value_label.add_theme_font_size_override("font_size", 13)
			if balatro_font:
				value_label.add_theme_font_override("font", balatro_font)
			value_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
			best_run_content_container.add_child(value_label)
			
			y_pos += 22
	else:
		var no_data_label = Label.new()
		no_data_label.text = "No runs completed yet"
		no_data_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_data_label.position = Vector2(0, 60)
		no_data_label.size = Vector2(container_width, 30)
		no_data_label.add_theme_font_size_override("font_size", 14)
		if balatro_font:
			no_data_label.add_theme_font_override("font", balatro_font)
		no_data_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		best_run_content_container.add_child(no_data_label)

func _update_best_run_button_styles() -> void:
	var mode_colors = [
		Color(0.2, 0.5, 0.3),
		Color(0.3, 0.35, 0.5),
		Color(0.5, 0.2, 0.2)
	]
	
	for i in range(best_run_mode_buttons.size()):
		var btn = best_run_mode_buttons[i]
		var is_selected = (i == best_run_selected_mode)
		
		var btn_style = StyleBoxFlat.new()
		btn_style.corner_radius_top_left = 8
		btn_style.corner_radius_top_right = 8
		btn_style.corner_radius_bottom_left = 8
		btn_style.corner_radius_bottom_right = 8
		
		if is_selected:
			btn_style.bg_color = mode_colors[i]
			btn_style.border_width_left = 2
			btn_style.border_width_right = 2
			btn_style.border_width_top = 2
			btn_style.border_width_bottom = 2
			btn_style.border_color = Color(1.0, 0.85, 0.5, 0.9)
		else:
			btn_style.bg_color = Color(0.15, 0.15, 0.18, 0.9)
			btn_style.border_width_left = 1
			btn_style.border_width_right = 1
			btn_style.border_width_top = 1
			btn_style.border_width_bottom = 1
			btn_style.border_color = Color(0.3, 0.3, 0.35, 0.9)
		
		btn.add_theme_stylebox_override("normal", btn_style)
		
		var hover_style = btn_style.duplicate()
		if is_selected:
			hover_style.bg_color = mode_colors[i].lightened(0.1)
		else:
			hover_style.bg_color = Color(0.25, 0.25, 0.28, 0.95)
		btn.add_theme_stylebox_override("hover", hover_style)
		
		var pressed_style = btn_style.duplicate()
		pressed_style.bg_color = mode_colors[i].darkened(0.2)
		btn.add_theme_stylebox_override("pressed", pressed_style)

func _close_best_run_popup() -> void:
	if best_run_popup:
		best_run_popup.queue_free()
		best_run_popup = null
	best_run_mode_buttons.clear()
	best_run_content_container = null

func _start_card_animation() -> void:
	cards_animating = true

func _update_card_animations(delta: float) -> void:
	if not cards_animating:
		return
	
	var all_done = true
	var time = Time.get_ticks_msec() / 1000.0
	
	if title_sprite:
		var title_target_y = cards_target_y - 260
		var title_current_y = title_sprite.position.y
		
		if abs(title_current_y - title_target_y) > 1.0:
			var new_y = lerp(title_current_y, title_target_y, delta * 4.0)
			title_sprite.position.y = new_y
			all_done = false
			
			var progress = 1.0 - (abs(new_y - title_target_y) / abs(-100 - title_target_y))
			title_sprite.modulate.a = clamp(progress * 2.0, 0.0, 1.0)
		else:
			title_sprite.position.y = title_target_y
			title_sprite.modulate.a = 1.0
	
	if subtitle_label:
		var subtitle_target_y = cards_target_y - 150
		var subtitle_current_y = subtitle_label.position.y
		
		if abs(subtitle_current_y - subtitle_target_y) > 1.0:
			var new_y = lerp(subtitle_current_y, subtitle_target_y, delta * 4.0)
			subtitle_label.position.y = new_y
			all_done = false
			
			var progress = 1.0 - (abs(new_y - subtitle_target_y) / abs(-50 - subtitle_target_y))
			subtitle_label.modulate.a = clamp(progress * 2.0 - 0.3, 0.0, 1.0)
		else:
			subtitle_label.position.y = subtitle_target_y
			subtitle_label.modulate.a = 1.0
	
	for i in range(menu_cards.size()):
		var card = menu_cards[i]
		var popup = card_popups[i]
		
		if time < card.start_delay + 0.5:
			all_done = false
			continue
		
		var current_y = card.sprite.position.y
		var target_y = card.target_y
		
		if abs(current_y - target_y) > 1.0:
			var new_y = lerp(current_y, target_y, delta * 4.0)
			card.sprite.position.y = new_y
			card.shadow.position.y = new_y + 8
			card.area.position.y = new_y
			
			if card.lock_icon:
				card.lock_icon.position.y = new_y
			
			card_labels[i].position.y = new_y + 155
			
			popup.target_y_hidden = new_y - 120
			popup.target_y_visible = new_y - 220 if i != 2 else new_y - 260
			popup.panel.position.y = new_y - 120
			
			all_done = false
			
			var progress = 1.0 - (abs(new_y - target_y) / abs(-200 - target_y))
			card_labels[i].modulate.a = clamp(progress * 2.0 - 0.5, 0.0, 1.0)
		else:
			card.sprite.position.y = target_y
			card.shadow.position.y = target_y + 8
			card.area.position.y = target_y
			card_labels[i].position.y = target_y + 155
			card_labels[i].modulate.a = 1.0
			
			if card.lock_icon:
				card.lock_icon.position.y = target_y
			
			popup.target_y_hidden = target_y - 120
			popup.target_y_visible = target_y - 220 if i != 2 else target_y - 260
	
	if all_done:
		cards_animating = false

func _update_card_hover_effects(delta: float) -> void:
	for i in range(menu_cards.size()):
		var card = menu_cards[i]
		
		var can_hover = not card.is_locked
		
		var target_intensity = 1.0 if (card.is_hovered and can_hover) else 0.0
		card.hover_intensity = lerp(card.hover_intensity, target_intensity, delta * 5.0)
		
		if card.shader_material:
			card.shader_material.set_shader_parameter("hover_intensity", card.hover_intensity)
		
		if card.hover_intensity > 0 and card.shader_material:
			var local_mouse = card.sprite.get_local_mouse_position()
			var sprite_size = card.sprite.texture.get_size() if card.sprite.texture else Vector2(70, 95)
			var normalized_pos = (local_mouse / sprite_size) + Vector2(0.5, 0.5)
			normalized_pos = normalized_pos.clamp(Vector2.ZERO, Vector2.ONE)
			card.shader_material.set_shader_parameter("mouse_pos", normalized_pos)
		
		card.wave_time += delta
		var wave_offset = sin(card.wave_time * 1.5 + card.wave_phase) * 0.8
		var current_wave = lerp(card.sprite.position.y - card.target_y, wave_offset, delta * 15.0)
		
		if not cards_animating:
			card.sprite.position.y = card.target_y + current_wave
			card.shadow.position.y = card.target_y + current_wave + 8
			
			if card.lock_icon:
				card.lock_icon.position.y = card.target_y + current_wave
		
		var target_scale = Vector2(3.15, 3.15) if (card.is_hovered and can_hover) else Vector2(3, 3)
		card.sprite.scale = card.sprite.scale.lerp(target_scale, delta * 8.0)
		card.shadow.scale = card.sprite.scale
		
		if card.lock_icon:
			var lock_target_scale = Vector2(2.1, 2.1) if (card.is_hovered and can_hover) else Vector2(2, 2)
			card.lock_icon.scale = card.lock_icon.scale.lerp(lock_target_scale, delta * 8.0)

func _on_card_mouse_entered(card_index: int) -> void:
	if card_index < menu_cards.size():
		menu_cards[card_index].is_hovered = true

func _on_card_mouse_exited(card_index: int) -> void:
	if card_index < menu_cards.size():
		menu_cards[card_index].is_hovered = false

func _on_card_clicked(_viewport: Node, event: InputEvent, _shape_idx: int, card_index: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if menu_cards[card_index].is_locked:
				return
			_show_mode_selection(card_index)


func _show_mode_selection(mode: int) -> void:
	if mode_selection_popup:
		mode_selection_popup.queue_free()
	
	selected_mode = mode
	var has_save = GameData.has_saved_run(mode)
	
	var card = menu_cards[mode]
	var card_pos = card.sprite.position
	
	var popup_width = 200
	var popup_height = 120 if has_save else 70
	
	mode_selection_popup = Panel.new()
	mode_selection_popup.z_index = 50
	mode_selection_popup.size = Vector2(popup_width, popup_height)
	mode_selection_popup.position = Vector2(card_pos.x - popup_width / 2, card_pos.y + 170)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.5, 0.4, 0.3, 0.9)
	mode_selection_popup.add_theme_stylebox_override("panel", style)
	
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.18, 0.15, 0.9)
	button_style.corner_radius_top_left = 6
	button_style.corner_radius_top_right = 6
	button_style.corner_radius_bottom_left = 6
	button_style.corner_radius_bottom_right = 6
	
	var y_offset = 15
	
	if has_save:
		var continue_btn = Button.new()
		continue_btn.text = "Continue Run"
		continue_btn.position = Vector2(20, y_offset)
		continue_btn.size = Vector2(popup_width - 40, 40)
		continue_btn.add_theme_font_size_override("font_size", 14)
		if balatro_font:
			continue_btn.add_theme_font_override("font", balatro_font)
		continue_btn.add_theme_stylebox_override("normal", button_style.duplicate())
		continue_btn.add_theme_stylebox_override("hover", button_style.duplicate())
		continue_btn.add_theme_stylebox_override("pressed", button_style.duplicate())
		continue_btn.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
		continue_btn.pressed.connect(_on_continue_run_pressed)
		mode_selection_popup.add_child(continue_btn)
		y_offset += 50
	
	var new_btn = Button.new()
	new_btn.text = "New Run"
	new_btn.position = Vector2(20, y_offset)
	new_btn.size = Vector2(popup_width - 40, 40)
	new_btn.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		new_btn.add_theme_font_override("font", balatro_font)
	new_btn.add_theme_stylebox_override("normal", button_style.duplicate())
	new_btn.add_theme_stylebox_override("hover", button_style.duplicate())
	new_btn.add_theme_stylebox_override("pressed", button_style.duplicate())
	new_btn.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	new_btn.pressed.connect(_on_new_run_pressed)
	mode_selection_popup.add_child(new_btn)
	
	add_child(mode_selection_popup)

func _on_continue_run_pressed() -> void:
	if mode_selection_popup:
		mode_selection_popup.queue_free()
		mode_selection_popup = null
	
	GameData.load_saved_run = true
	_start_game(selected_mode)

func _on_new_run_pressed() -> void:
	if mode_selection_popup:
		mode_selection_popup.queue_free()
		mode_selection_popup = null
	
	GameData.delete_saved_run(selected_mode)
	GameData.load_saved_run = false
	_start_game(selected_mode)

func _close_mode_selection() -> void:
	if mode_selection_popup:
		mode_selection_popup.queue_free()
		mode_selection_popup = null
	selected_mode = -1

func _start_game(mode: int) -> void:
	if transitioning:
		return
	
	transitioning = true
	transition_target_mode = mode
	GameData.set_mode(transition_target_mode)
	
	TransitionManager.start_transition("res://scenes/main.tscn")
	
	_animate_menu_exit()

func _animate_menu_exit() -> void:
	var screen_bottom = screen_size.y + 300
	var base_duration = 0.6
	
	for card in menu_cards:
		if card.area:
			card.area.input_event.disconnect(_on_card_clicked)
			card.area.mouse_entered.disconnect(_on_card_mouse_entered)
			card.area.mouse_exited.disconnect(_on_card_mouse_exited)
	
	if title_sprite:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(title_sprite, "position:y", -300, base_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(title_sprite, "modulate:a", 0.0, base_duration * 0.8)
	
	if subtitle_label:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(subtitle_label, "position:y", -200, base_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(subtitle_label, "modulate:a", 0.0, base_duration * 0.8)
	
	for i in range(menu_cards.size()):
		var card = menu_cards[i]
		var popup = card_popups[i]
		var label = card_labels[i]
		var delay = i * 0.08
		
		popup.panel.modulate.a = 0.0
		
		var card_tween = create_tween()
		card_tween.set_parallel(true)
		card_tween.tween_property(card.sprite, "position:y", screen_bottom, base_duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		card_tween.tween_property(card.shadow, "position:y", screen_bottom + 8, base_duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		card_tween.tween_property(card.sprite, "modulate:a", 0.0, base_duration * 0.8).set_delay(delay)
		card_tween.tween_property(card.shadow, "modulate:a", 0.0, base_duration * 0.8).set_delay(delay)
		
		if card.lock_icon:
			card_tween.tween_property(card.lock_icon, "position:y", screen_bottom, base_duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			card_tween.tween_property(card.lock_icon, "modulate:a", 0.0, base_duration * 0.8).set_delay(delay)
		
		var label_tween = create_tween()
		label_tween.set_parallel(true)
		label_tween.tween_property(label, "position:y", screen_bottom, base_duration).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		label_tween.tween_property(label, "modulate:a", 0.0, base_duration * 0.8).set_delay(delay)
	
	var buttons = [settings_button, best_run_button, achievements_button, challenges_button, delete_save_button, quit_button]
	for i in range(buttons.size()):
		var btn = buttons[i]
		if btn:
			var btn_tween = create_tween()
			btn_tween.tween_property(btn, "modulate:a", 0.0, 0.3).set_delay(i * 0.05)
	
	# Drawer menu slide out and fade
	if drawer_panel:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(drawer_panel, "position:x", -drawer_width - 50, 0.4)
		tween.tween_property(drawer_panel, "modulate:a", 0.0, 0.3)
	if drawer_tab:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(drawer_tab, "position:x", -50, 0.4)
		tween.tween_property(drawer_tab, "modulate:a", 0.0, 0.3)
	
	var final_tween = create_tween()
	final_tween.tween_interval(base_duration + 0.3)
	final_tween.tween_callback(_do_wipe_transition)

func _do_wipe_transition() -> void:
	TransitionManager.do_wipe_to_black(_on_wipe_complete)

func _on_wipe_complete() -> void:
	TransitionManager.show_title_screen()

func _on_settings_pressed() -> void:
	_show_settings_popup()

func _on_screen_resize() -> void:
	_calculate_positions()
	if camera:
		camera.position = center
	_update_background_size()
	_update_crt_overlay_size()
	_update_transition_overlay_size()
	_reposition_elements()

func _reposition_elements() -> void:
	# DEBUG - print button positions
	if achievements_button:
		print("_reposition_elements called - Achievements current pos: ", achievements_button.position)
	
	if title_sprite:
		title_sprite.position.x = center.x
		if not cards_animating:
			title_sprite.position.y = cards_target_y - 260
	
	if subtitle_label:
		subtitle_label.position.x = center.x - 400
		if not cards_animating:
			subtitle_label.position.y = cards_target_y - 150
	
	var card_positions = [
		Vector2(center.x - card_spacing, cards_target_y),
		Vector2(center.x, cards_target_y),
		Vector2(center.x + card_spacing, cards_target_y)
	]
	
	for i in range(menu_cards.size()):
		var card = menu_cards[i]
		var popup = card_popups[i]
		
		card.target_y = cards_target_y
		popup.target_y_hidden = cards_target_y - 120
		popup.target_y_visible = cards_target_y - 220 if i != 2 else cards_target_y - 260
		popup.panel.position.x = card_positions[i].x - popup.width / 2
		
		if not cards_animating:
			card.sprite.position.x = card_positions[i].x
			card.shadow.position.x = card_positions[i].x + 8
			card.area.position.x = card_positions[i].x
			if card.lock_icon:
				card.lock_icon.position.x = card_positions[i].x
		
		card_labels[i].position.x = card_positions[i].x - 75
		if not cards_animating:
			card_labels[i].position.y = cards_target_y + 125
	
	var button_y = screen_size.y - 80
	
	if settings_button:
		settings_button.position = Vector2(20, button_y)
	if quit_button:
		quit_button.position = Vector2(90, button_y)
	if delete_save_button:
		delete_save_button.position = Vector2(screen_size.x - 140, button_y)
	if debug_button:
		debug_button.position = Vector2(170, button_y)
	
	# CENTER BUTTONS - use screen_size.x / 2.0 directly
	var btn_w = 100
	var btn_h = 40
	var gap = 15
	var screen_center_x = screen_size.x / 2.0
	
	var achievements_x = screen_center_x - (btn_w / 2.0)
	var best_runs_x = achievements_x - gap - btn_w
	var challenges_x = achievements_x + btn_w + gap
	
	print("_reposition_elements - Setting positions:")
	print("  Best Runs: ", best_runs_x)
	print("  Achievements: ", achievements_x)
	print("  Challenges: ", challenges_x)
	
	#if best_run_button:
		#best_run_button.position = Vector2(best_runs_x, button_y)
		#best_run_button.size = Vector2(btn_w, btn_h)
	#if achievements_button:
		#achievements_button.position = Vector2(achievements_x, button_y)
		#achievements_button.size = Vector2(btn_w, btn_h)
	#if challenges_button:
		#challenges_button.position = Vector2(challenges_x, button_y)
		#challenges_button.size = Vector2(btn_w, btn_h)
	
	if title_area:
		title_area.position = title_sprite.position


func _on_achievements_pressed() -> void:
	if best_run_popup:
		_close_best_run_popup()
	if challenges_popup:
		_close_challenges_popup()
	_show_achievements_popup()


func _show_achievements_popup() -> void:
	if achievements_popup:
		achievements_popup.queue_free()
	
	achievements_selected_mode = 0
	achievements_mode_buttons.clear()
	
	achievements_popup = Panel.new()
	var popup_width = 420
	var popup_height = 520
	achievements_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	achievements_popup.size = Vector2(popup_width, popup_height)
	achievements_popup.z_index = 100
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.95)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.6, 0.5, 0.2, 0.9)
	achievements_popup.add_theme_stylebox_override("panel", style)
	
	var title = Label.new()
	title.text = "Achievements"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 15)
	title.size = Vector2(popup_width, 35)
	title.add_theme_font_size_override("font_size", 26)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	achievements_popup.add_child(title)
	
	var mode_names = ["Beginner", "Normal", "Hard"]
	var button_width = 110
	var button_spacing = 10
	var total_buttons_width = (button_width * 3) + (button_spacing * 2)
	var buttons_start_x = (popup_width - total_buttons_width) / 2
	
	for i in range(3):
		var btn = Button.new()
		btn.text = mode_names[i]
		btn.position = Vector2(buttons_start_x + i * (button_width + button_spacing), 55)
		btn.size = Vector2(button_width, 35)
		btn.add_theme_font_size_override("font_size", 12)
		if balatro_font:
			btn.add_theme_font_override("font", balatro_font)
		btn.pressed.connect(_on_achievements_mode_selected.bind(i))
		achievements_mode_buttons.append(btn)
		achievements_popup.add_child(btn)
	
	achievements_content_container = Control.new()
	achievements_content_container.position = Vector2(0, 100)
	achievements_content_container.size = Vector2(popup_width, 350)
	achievements_popup.add_child(achievements_content_container)
	
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.position = Vector2((popup_width - 100) / 2, popup_height - 55)
	close_btn.size = Vector2(100, 35)
	close_btn.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		close_btn.add_theme_font_override("font", balatro_font)
	close_btn.pressed.connect(_close_achievements_popup)
	achievements_popup.add_child(close_btn)
	
	add_child(achievements_popup)
	
	_on_achievements_mode_selected(0)

func _on_achievements_mode_selected(mode_index: int) -> void:
	achievements_selected_mode = mode_index
	_update_achievements_button_styles()
	_update_achievements_content()

func _update_achievements_button_styles() -> void:
	var mode_colors = [
		Color(0.2, 0.5, 0.3),
		Color(0.3, 0.35, 0.5),
		Color(0.5, 0.2, 0.2)
	]
	
	for i in range(achievements_mode_buttons.size()):
		var btn = achievements_mode_buttons[i]
		var is_selected = (i == achievements_selected_mode)
		
		var btn_style = StyleBoxFlat.new()
		btn_style.corner_radius_top_left = 8
		btn_style.corner_radius_top_right = 8
		btn_style.corner_radius_bottom_left = 8
		btn_style.corner_radius_bottom_right = 8
		
		if is_selected:
			btn_style.bg_color = mode_colors[i]
			btn_style.border_width_left = 2
			btn_style.border_width_right = 2
			btn_style.border_width_top = 2
			btn_style.border_width_bottom = 2
			btn_style.border_color = Color(1.0, 0.85, 0.5, 0.9)
		else:
			btn_style.bg_color = Color(0.15, 0.15, 0.18, 0.9)
			btn_style.border_width_left = 1
			btn_style.border_width_right = 1
			btn_style.border_width_top = 1
			btn_style.border_width_bottom = 1
			btn_style.border_color = Color(0.3, 0.3, 0.35, 0.9)
		
		btn.add_theme_stylebox_override("normal", btn_style)
		
		var hover_style = btn_style.duplicate()
		if is_selected:
			hover_style.bg_color = mode_colors[i].lightened(0.1)
		else:
			hover_style.bg_color = Color(0.25, 0.25, 0.28, 0.95)
		btn.add_theme_stylebox_override("hover", hover_style)
		
		var pressed_style = btn_style.duplicate()
		pressed_style.bg_color = mode_colors[i].darkened(0.2)
		btn.add_theme_stylebox_override("pressed", pressed_style)

func _update_achievements_content() -> void:
	if not achievements_content_container:
		return
	
	for child in achievements_content_container.get_children():
		child.queue_free()
	
	var modes = [GameData.GameMode.BEGINNER, GameData.GameMode.NORMAL, GameData.GameMode.HARD]
	var mode_names = ["Beginner", "Normal", "Hard"]
	var mode = modes[achievements_selected_mode]
	var mode_achievements = GameData.get_achievements_for_mode(mode)
	
	var container_width = achievements_content_container.size.x
	var lock_texture = load("res://Icons/lock.png")
	
	var y_pos = 10
	var icon_size = 24
	var row_height = 28
	
	var beaten = mode_achievements["beaten"]
	_create_achievement_row(container_width, y_pos, icon_size, "Beat " + mode_names[achievements_selected_mode] + " Mode", beaten, lock_texture)
	y_pos += row_height + 10
	
	var separator = ColorRect.new()
	separator.position = Vector2(30, y_pos)
	separator.size = Vector2(container_width - 60, 2)
	separator.color = Color(0.3, 0.3, 0.35, 0.8)
	achievements_content_container.add_child(separator)
	y_pos += 15
	
	var win_title = Label.new()
	win_title.text = "Victory Ranks"
	win_title.position = Vector2(30, y_pos)
	win_title.size = Vector2(container_width - 60, 24)
	win_title.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		win_title.add_theme_font_override("font", balatro_font)
	win_title.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	achievements_content_container.add_child(win_title)
	y_pos += 28
	
	var win_ranks = ["Survived", "Great!", "Not a Scratch!", "INSANE!"]
	for rank in win_ranks:
		var unlocked = false
		if mode_achievements["ranks"] is Dictionary:
			unlocked = mode_achievements["ranks"].get(rank, false)
		_create_achievement_row(container_width, y_pos, icon_size, rank, unlocked, lock_texture)
		y_pos += row_height
	
	y_pos += 10
	
	var loss_title = Label.new()
	loss_title.text = "Defeat Ranks"
	loss_title.position = Vector2(30, y_pos)
	loss_title.size = Vector2(container_width - 60, 24)
	loss_title.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		loss_title.add_theme_font_override("font", balatro_font)
	loss_title.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	achievements_content_container.add_child(loss_title)
	y_pos += 28
		
	var loss_ranks = ["So Close!", "Almost!", "Not Bad... But Not Good", "Awful!"]
	for rank in loss_ranks:
		var unlocked = false
		if mode_achievements["ranks"] is Dictionary:
			unlocked = mode_achievements["ranks"].get(rank, false)
		_create_achievement_row(container_width, y_pos, icon_size, rank, unlocked, lock_texture)
		y_pos += row_height

func _create_achievement_row(container_width: float, y_pos: float, icon_size: int, achievement_name: String, unlocked: bool, lock_texture: Texture2D) -> void:
	var row_height = 24
	var icon_y = y_pos + (row_height - icon_size) / 2.0
	
	if unlocked:
		var unlocked_icon = ColorRect.new()
		unlocked_icon.position = Vector2(40, icon_y)
		unlocked_icon.size = Vector2(icon_size, icon_size)
		unlocked_icon.color = Color(0.3, 0.8, 0.3, 0.9)
		achievements_content_container.add_child(unlocked_icon)
		
		var check = Label.new()
		check.text = "✓"
		check.position = Vector2(40, icon_y - 3)
		check.size = Vector2(icon_size, icon_size)
		check.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		check.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		check.add_theme_font_size_override("font_size", 16)
		check.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		achievements_content_container.add_child(check)
	else:
		var icon = TextureRect.new()
		icon.texture = lock_texture
		icon.position = Vector2(40, icon_y)
		icon.size = Vector2(icon_size, icon_size)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color(0.5, 0.5, 0.5, 0.8)
		achievements_content_container.add_child(icon)
	
	var name_label = Label.new()
	name_label.text = achievement_name
	name_label.position = Vector2(75, y_pos)
	name_label.size = Vector2(container_width - 100, row_height)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 13)
	if balatro_font:
		name_label.add_theme_font_override("font", balatro_font)
	
	if unlocked:
		name_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	else:
		name_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	
	achievements_content_container.add_child(name_label)

func _close_achievements_popup() -> void:
	if achievements_popup:
		achievements_popup.queue_free()
		achievements_popup = null
	achievements_mode_buttons.clear()
	achievements_content_container = null


func _show_settings_popup() -> void:
	if settings_popup:
		settings_popup.queue_free()
	if settings_overlay:
		settings_overlay.queue_free()
	
	settings_current_tab = 0
	
	var screen_sz = get_viewport_rect().size
	
	settings_overlay = ColorRect.new()
	settings_overlay.color = Color(0, 0, 0, 0.7)
	settings_overlay.z_index = 90
	settings_overlay.position = Vector2(-100, -100)
	settings_overlay.size = screen_sz + Vector2(200, 200)
	settings_overlay.gui_input.connect(_on_settings_overlay_click)
	add_child(settings_overlay)
	
	var popup_width = 360
	var popup_height = 420
	
	settings_popup = Panel.new()
	settings_popup.position = Vector2((screen_sz.x - popup_width) / 2, (screen_sz.y - popup_height) / 2)
	settings_popup.size = Vector2(popup_width, popup_height)
	settings_popup.z_index = 100
	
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
	
	var tab_y = 45
	var tab_width = 100
	var tab_spacing = 10
	var tabs_start_x = (popup_width - (tab_width * 2 + tab_spacing)) / 2
	
	var audio_tab = _create_tab_button("Audio", Vector2(tabs_start_x, tab_y), Vector2(tab_width, 30), 0)
	var visual_tab = _create_tab_button("Visuals", Vector2(tabs_start_x + tab_width + tab_spacing, tab_y), Vector2(tab_width, 30), 1)
	settings_popup.add_child(audio_tab)
	settings_popup.add_child(visual_tab)
	
	settings_tab_container = Control.new()
	settings_tab_container.position = Vector2(0, 85)
	settings_tab_container.size = Vector2(popup_width, 240)
	settings_popup.add_child(settings_tab_container)
	
	_create_audio_tab_content(popup_width)
	_create_visual_tab_content(popup_width)
	
	_switch_settings_tab(0)
	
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
	
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(160, 35)
	close_btn.size = Vector2(160, 35)
	close_btn.position = Vector2((popup_width - 160) / 2, popup_height - 50)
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
	
	add_child(settings_popup)

func _on_reset_settings_pressed() -> void:
	SettingsManager.reset_to_defaults()
	_close_settings_popup()
	_show_settings_popup()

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


func _on_fullscreen_toggled(enabled: bool) -> void:
	SettingsManager.set_fullscreen(enabled)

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
	
	# Secret code hint at the bottom
	var code_hint = Label.new()
	code_hint.text = "↑↑↓↓←→←→BA"
	code_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_hint.position = Vector2(0, 180)
	code_hint.size = Vector2(popup_width, 20)
	code_hint.add_theme_font_size_override("font_size", 9)
	if balatro_font:
		code_hint.add_theme_font_override("font", balatro_font)
	code_hint.add_theme_color_override("font_color", Color(0.3, 0.28, 0.25, 0.6))
	settings_audio_content.add_child(code_hint)

func _on_mute_all_toggled(enabled: bool) -> void:
	AudioServer.set_bus_mute(0, enabled)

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


func _switch_settings_tab(tab_index: int) -> void:
	settings_current_tab = tab_index
	
	if settings_audio_content:
		settings_audio_content.visible = (tab_index == 0)
	if settings_visual_content:
		settings_visual_content.visible = (tab_index == 1)
	
	var tab0 = settings_popup.get_node_or_null("Tab0")
	var tab1 = settings_popup.get_node_or_null("Tab1")
	if tab0:
		_style_tab_button(tab0, tab_index == 0)
	if tab1:
		_style_tab_button(tab1, tab_index == 1)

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

# REPLACE _create_settings_slider function with this:

# ============================================
# REPLACE _create_settings_slider function in main.gd
# ============================================

func _create_settings_slider(parent: Control, label_text: String, y_pos: float, popup_width: float, current_value: float, callback: Callable, min_val: float = 0.0, max_val: float = 1.0) -> float:
	var label = Label.new()
	label.text = label_text
	label.position = Vector2(25, y_pos)
	label.size = Vector2(85, 20)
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
	slider.position = Vector2(145, y_pos + 2)
	slider.size = Vector2(130, 18)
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

func _on_crt_toggled(enabled: bool) -> void:
	SettingsManager.set_crt_enabled(enabled)

func _on_background_selected(mode: String) -> void:
	SettingsManager.set_background_mode(mode)
	if settings_visual_content:
		settings_visual_content.queue_free()
	_create_visual_tab_content(360)
	settings_visual_content.visible = (settings_current_tab == 1)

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


func _create_challenge_row(parent: Control, challenge: GameData.Challenge, y_pos: float, btn_width: float, row_height: float, margin: float) -> void:
	var is_active = GameData.active_challenge == challenge
	var is_none = challenge == GameData.Challenge.NONE
	
	# Get data - handle NONE specially
	var challenge_name = "No Challenge"
	var challenge_desc = "Play without any challenge modifiers."
	
	if not is_none:
		var data = GameData.challenge_data[challenge]
		challenge_name = data["name"]
		if data.has("description"):
			challenge_desc = data["description"]
		else:
			challenge_desc = "+ " + data["positive"] + "\n- " + data["negative"]
	
	# Container to hold button and text (clips content)
	var container = Control.new()
	container.position = Vector2(margin, y_pos)
	container.size = Vector2(btn_width, row_height)
	container.clip_contents = true
	parent.add_child(container)
	
	# Row button
	var row_btn = Button.new()
	row_btn.position = Vector2(0, 0)
	row_btn.size = Vector2(btn_width, row_height)
	row_btn.pressed.connect(_on_challenge_selected.bind(challenge))
	
	var btn_style = StyleBoxFlat.new()
	btn_style.corner_radius_top_left = 10
	btn_style.corner_radius_top_right = 10
	btn_style.corner_radius_bottom_left = 10
	btn_style.corner_radius_bottom_right = 10
	
	if is_active:
		btn_style.bg_color = Color(0.3, 0.15, 0.15, 0.95)
		btn_style.border_color = Color(1.0, 0.4, 0.4, 0.9)
		btn_style.border_width_left = 2
		btn_style.border_width_right = 2
		btn_style.border_width_top = 2
		btn_style.border_width_bottom = 2
	else:
		btn_style.bg_color = Color(0.15, 0.12, 0.18, 0.9)
		btn_style.border_width_left = 1
		btn_style.border_width_right = 1
		btn_style.border_width_top = 1
		btn_style.border_width_bottom = 1
		btn_style.border_color = Color(0.3, 0.25, 0.35, 0.8)
	
	row_btn.add_theme_stylebox_override("normal", btn_style)
	
	var hover_style = btn_style.duplicate()
	hover_style.bg_color = btn_style.bg_color.lightened(0.12)
	row_btn.add_theme_stylebox_override("hover", hover_style)
	
	var pressed_style = btn_style.duplicate()
	pressed_style.bg_color = btn_style.bg_color.darkened(0.1)
	row_btn.add_theme_stylebox_override("pressed", pressed_style)
	
	container.add_child(row_btn)
	
	# Challenge name
	var name_label = Label.new()
	name_label.text = challenge_name + (" ✓" if is_active else "")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.position = Vector2(12, 8)
	name_label.size = Vector2(btn_width - 24, 20)
	name_label.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		name_label.add_theme_font_override("font", balatro_font)
	
	if is_active:
		name_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.4))
	else:
		name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.7))
	
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(name_label)
	
	# Description with scroll
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(12, 30)
	scroll.size = Vector2(btn_width - 24, row_height - 38)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	container.add_child(scroll)
	
	var desc_label = Label.new()
	desc_label.text = challenge_desc
	desc_label.custom_minimum_size = Vector2(btn_width - 36, 0)
	desc_label.add_theme_font_size_override("font_size", 9)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if balatro_font:
		desc_label.add_theme_font_override("font", balatro_font)
	desc_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	scroll.add_child(desc_label)


## Add this function to main.gd (or main_menu.gd if you want it there too)
#
#func _export_background_shader() -> void:
	#if not background_material:
		#print("No background material to export")
		#return
	#
	#var viewport_size = get_viewport_rect().size
	#
	## Create a SubViewport to render just the background
	#var sub_viewport = SubViewport.new()
	#sub_viewport.size = viewport_size
	#sub_viewport.transparent_bg = false
	#sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	#add_child(sub_viewport)
	#
	## Create a ColorRect with the same shader
	#var capture_rect = ColorRect.new()
	#capture_rect.size = viewport_size
	#capture_rect.material = background_material.duplicate()
	#sub_viewport.add_child(capture_rect)
	#
	## Wait for render
	#await get_tree().process_frame
	#await get_tree().process_frame
	#
	## Capture the image
	#var image = sub_viewport.get_texture().get_image()
	#
	## Create screenshots folder
	#var dir = DirAccess.open("user://")
	#if not dir.dir_exists("screenshots"):
		#dir.make_dir("screenshots")
	#
	## Save with timestamp
	#var timestamp = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	#var filepath = "user://screenshots/background_%s.png" % timestamp
	#var error = image.save_png(filepath)
	#
	## Cleanup
	#sub_viewport.queue_free()
	#
	#if error == OK:
		#print("Background saved to: ", filepath)
		#print("Full path: ", ProjectSettings.globalize_path(filepath))
	#else:
		#print("Failed to save background: ", error)
#
#func _unhandled_input(event: InputEvent) -> void:
	#if event is InputEventKey and event.pressed:
		#if event.keycode == KEY_F12:  # Or whatever key you prefer
			#_export_background_shader()


func _on_manual_pressed() -> void:
	# Close other popups
	if best_run_popup:
		_close_best_run_popup()
	if achievements_popup:
		_close_achievements_popup()
	if challenges_popup:
		_close_challenges_popup()
	
	_show_manual_popup()


func _show_manual_popup() -> void:
	if manual_popup:
		manual_popup.queue_free()
	
	manual_current_tab = 0
	manual_selected_suit = 0
	manual_current_item_index = 0
	manual_tab_buttons.clear()
	manual_suit_buttons.clear()
	
	manual_popup = Panel.new()
	var popup_width = 580
	var popup_height = 520
	manual_popup.position = Vector2((screen_size.x - popup_width) / 2, (screen_size.y - popup_height) / 2)
	manual_popup.size = Vector2(popup_width, popup_height)
	manual_popup.z_index = 100
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.1, 0.98)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.4, 0.5, 0.6, 0.9)
	manual_popup.add_theme_stylebox_override("panel", style)
	
	# Title
	var title = Label.new()
	title.text = "Game Manual"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 15)
	title.size = Vector2(popup_width, 35)
	title.add_theme_font_size_override("font_size", 26)
	if balatro_font:
		title.add_theme_font_override("font", balatro_font)
	title.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	manual_popup.add_child(title)
	
	# Tab buttons - now 4 tabs
	var tab_names = ["Cards", "Suits", "Items", "Jokers"]
	var tab_width = 110
	var tab_spacing = 12
	var total_tabs_width = (tab_width * 4) + (tab_spacing * 3)
	var tabs_start_x = (popup_width - total_tabs_width) / 2
	
	for i in range(4):
		var btn = Button.new()
		btn.text = tab_names[i]
		btn.position = Vector2(tabs_start_x + i * (tab_width + tab_spacing), 55)
		btn.size = Vector2(tab_width, 35)
		btn.add_theme_font_size_override("font_size", 12)
		if balatro_font:
			btn.add_theme_font_override("font", balatro_font)
		btn.pressed.connect(_on_manual_tab_selected.bind(i))
		manual_tab_buttons.append(btn)
		manual_popup.add_child(btn)
	
	# Content container
	manual_content_container = Control.new()
	manual_content_container.position = Vector2(0, 100)
	manual_content_container.size = Vector2(popup_width, 360)
	manual_popup.add_child(manual_content_container)
	
	# Close button
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.position = Vector2((popup_width - 100) / 2, popup_height - 55)
	close_btn.size = Vector2(100, 35)
	close_btn.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		close_btn.add_theme_font_override("font", balatro_font)
	close_btn.pressed.connect(_close_manual_popup)
	manual_popup.add_child(close_btn)
	
	add_child(manual_popup)
	
	_update_manual_tab_styles()
	_on_manual_tab_selected(0)


func _on_manual_tab_selected(tab_index: int) -> void:
	manual_current_tab = tab_index
	_update_manual_tab_styles()
	_update_manual_content()


func _update_manual_tab_styles() -> void:
	var tab_colors = [
		Color(0.35, 0.35, 0.25),  # Cards - tan
		Color(0.3, 0.4, 0.5),     # Suits - blue-ish
		Color(0.4, 0.35, 0.2),    # Items - gold-ish
		Color(0.4, 0.25, 0.4)     # Jokers - purple-ish
	]
	
	for i in range(manual_tab_buttons.size()):
		var btn = manual_tab_buttons[i]
		var is_selected = (i == manual_current_tab)
		
		var btn_style = StyleBoxFlat.new()
		btn_style.corner_radius_top_left = 8
		btn_style.corner_radius_top_right = 8
		btn_style.corner_radius_bottom_left = 8
		btn_style.corner_radius_bottom_right = 8
		
		if is_selected:
			btn_style.bg_color = tab_colors[i]
			btn_style.border_width_bottom = 3
			btn_style.border_color = Color(1.0, 0.9, 0.6)
		else:
			btn_style.bg_color = Color(0.15, 0.15, 0.18)
		
		btn.add_theme_stylebox_override("normal", btn_style)
		btn.add_theme_stylebox_override("hover", btn_style)
		btn.add_theme_stylebox_override("pressed", btn_style)



func _update_manual_content() -> void:
	if not manual_content_container:
		return
	
	for child in manual_content_container.get_children():
		child.queue_free()
	
	manual_suit_buttons.clear()
	
	match manual_current_tab:
		0:
			_create_cards_tab_content()
		1:
			_create_suits_tab_content()
		2:
			_create_items_tab_content()
		3:
			_create_jokers_tab_content()


func _create_cards_tab_content() -> void:
	var container_width = manual_content_container.size.x
	var container_height = manual_content_container.size.y
	
	# Title
	var title_label = Label.new()
	title_label.text = "CARD VALUES"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.position = Vector2(0, 10)
	title_label.size = Vector2(container_width, 30)
	title_label.add_theme_font_size_override("font_size", 18)
	if balatro_font:
		title_label.add_theme_font_override("font", balatro_font)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	manual_content_container.add_child(title_label)
	
	# Explanation text
	var explain_label = Label.new()
	explain_label.text = "Each card's power equals its face value."
	explain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	explain_label.position = Vector2(0, 45)
	explain_label.size = Vector2(container_width, 25)
	explain_label.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		explain_label.add_theme_font_override("font", balatro_font)
	explain_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	manual_content_container.add_child(explain_label)
	
	# Card value list
	var values_data = [
		{"card": "2 - 10", "value": "Face Value", "color": Color(0.7, 0.7, 0.75)},
		{"card": "Jack (J)", "value": "11", "color": Color(0.6, 0.8, 0.6)},
		{"card": "Queen (Q)", "value": "12", "color": Color(0.8, 0.6, 0.8)},
		{"card": "King (K)", "value": "13", "color": Color(0.8, 0.7, 0.5)},
		{"card": "Ace (A)", "value": "14", "color": Color(1.0, 0.8, 0.4)}
	]
	
	var list_start_y = 85
	var row_height = 40
	var card_col_x = container_width / 2 - 120
	var value_col_x = container_width / 2 + 40
	
	# Column headers
	var card_header = Label.new()
	card_header.text = "Card"
	card_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_header.position = Vector2(card_col_x - 50, list_start_y)
	card_header.size = Vector2(150, 25)
	card_header.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		card_header.add_theme_font_override("font", balatro_font)
	card_header.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
	manual_content_container.add_child(card_header)
	
	var value_header = Label.new()
	value_header.text = "Value"
	value_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_header.position = Vector2(value_col_x - 30, list_start_y)
	value_header.size = Vector2(100, 25)
	value_header.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		value_header.add_theme_font_override("font", balatro_font)
	value_header.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
	manual_content_container.add_child(value_header)
	
	# Divider line under headers
	var header_divider = ColorRect.new()
	header_divider.position = Vector2(container_width / 2 - 150, list_start_y + 28)
	header_divider.size = Vector2(300, 1)
	header_divider.color = Color(0.4, 0.4, 0.45)
	manual_content_container.add_child(header_divider)
	
	# Value rows
	for i in range(values_data.size()):
		var data = values_data[i]
		var row_y = list_start_y + 40 + (i * row_height)
		
		var card_label = Label.new()
		card_label.text = data.card
		card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_label.position = Vector2(card_col_x - 50, row_y)
		card_label.size = Vector2(150, 30)
		card_label.add_theme_font_size_override("font_size", 13)
		if balatro_font:
			card_label.add_theme_font_override("font", balatro_font)
		card_label.add_theme_color_override("font_color", data.color)
		manual_content_container.add_child(card_label)
		
		var value_label = Label.new()
		value_label.text = data.value
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.position = Vector2(value_col_x - 30, row_y)
		value_label.size = Vector2(100, 30)
		value_label.add_theme_font_size_override("font_size", 13)
		if balatro_font:
			value_label.add_theme_font_override("font", balatro_font)
		value_label.add_theme_color_override("font_color", data.color)
		manual_content_container.add_child(value_label)
	
	# Bottom note
	var note_label = Label.new()
	note_label.text = "Higher value = Stronger card"
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_label.position = Vector2(0, container_height - 50)
	note_label.size = Vector2(container_width, 25)
	note_label.add_theme_font_size_override("font_size", 11)
	if balatro_font:
		note_label.add_theme_font_override("font", balatro_font)
	note_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.5))
	manual_content_container.add_child(note_label)


func _create_suits_tab_content() -> void:
	var container_width = manual_content_container.size.x
	var container_height = manual_content_container.size.y
	
	# Left side: suit buttons
	var suit_names = ["Diamonds", "Hearts", "Monsters"]
	var suit_colors = [
		Color(0.3, 0.5, 0.8),   # Diamonds - blue
		Color(0.8, 0.3, 0.3),   # Hearts - red
		Color(0.3, 0.3, 0.35)   # Monsters - dark
	]
	
	var btn_width = 110
	var btn_height = 45
	var btn_spacing = 15
	var total_btn_height = (btn_height * 3) + (btn_spacing * 2)
	var buttons_start_y = (container_height - total_btn_height) / 2 - 20
	
	for i in range(3):
		var btn = Button.new()
		btn.text = suit_names[i]
		btn.position = Vector2(25, buttons_start_y + i * (btn_height + btn_spacing))
		btn.size = Vector2(btn_width, btn_height)
		btn.add_theme_font_size_override("font_size", 12)
		if balatro_font:
			btn.add_theme_font_override("font", balatro_font)
		btn.pressed.connect(_on_manual_suit_selected.bind(i))
		manual_suit_buttons.append(btn)
		manual_content_container.add_child(btn)
	
	_update_manual_suit_styles()
	_update_suits_display()


func _on_manual_suit_selected(suit_index: int) -> void:
	manual_selected_suit = suit_index
	_update_manual_suit_styles()
	_update_suits_display()


func _update_manual_suit_styles() -> void:
	var suit_colors = [
		Color(0.2, 0.4, 0.7),   # Diamonds
		Color(0.7, 0.2, 0.2),   # Hearts
		Color(0.25, 0.25, 0.3)  # Monsters
	]
	
	for i in range(manual_suit_buttons.size()):
		var btn = manual_suit_buttons[i]
		var is_selected = (i == manual_selected_suit)
		
		var btn_style = StyleBoxFlat.new()
		btn_style.corner_radius_top_left = 8
		btn_style.corner_radius_top_right = 8
		btn_style.corner_radius_bottom_left = 8
		btn_style.corner_radius_bottom_right = 8
		
		if is_selected:
			btn_style.bg_color = suit_colors[i]
			btn_style.border_width_left = 3
			btn_style.border_width_right = 3
			btn_style.border_width_top = 3
			btn_style.border_width_bottom = 3
			btn_style.border_color = Color(1.0, 0.9, 0.6)
		else:
			btn_style.bg_color = Color(0.12, 0.12, 0.15)
		
		btn.add_theme_stylebox_override("normal", btn_style)
		btn.add_theme_stylebox_override("hover", btn_style)
		btn.add_theme_stylebox_override("pressed", btn_style)



func _update_suits_display() -> void:
	# Remove old display elements (keep buttons)
	for child in manual_content_container.get_children():
		if child not in manual_suit_buttons:
			child.queue_free()
	
	var display_x = 160
	var display_width = 380
	var container_height = manual_content_container.size.y
	
	# Card display area
	var card_container = Control.new()
	card_container.position = Vector2(display_x, 0)
	card_container.size = Vector2(display_width, container_height - 20)
	manual_content_container.add_child(card_container)
	
	match manual_selected_suit:
		0:  # Diamonds
			var title_label = Label.new()
			title_label.text = "WEAPONS"
			title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title_label.position = Vector2(0, 5)
			title_label.size = Vector2(display_width, 25)
			title_label.add_theme_font_size_override("font_size", 16)
			if balatro_font:
				title_label.add_theme_font_override("font", balatro_font)
			title_label.add_theme_color_override("font_color", Color(0.5, 0.7, 1.0))
			card_container.add_child(title_label)
			
			var card = TextureRect.new()
			card.texture = load("res://assets/cards/card_diamonds_A.png")
			card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card.position = Vector2(display_width/2 - 60, 35)
			card.size = Vector2(120, 160)
			card_container.add_child(card)
			
			var desc = Label.new()
			desc.text = "Drag to weapon slot to equip.\nAttack monsters to reduce damage.\nDamage = Monster - Weapon Power"
			desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			desc.position = Vector2(10, 205)
			desc.size = Vector2(display_width - 20, 80)
			desc.add_theme_font_size_override("font_size", 11)
			if balatro_font:
				desc.add_theme_font_override("font", balatro_font)
			desc.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
			card_container.add_child(desc)
			
		1:  # Hearts
			var title_label = Label.new()
			title_label.text = "POTIONS"
			title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title_label.position = Vector2(0, 5)
			title_label.size = Vector2(display_width, 25)
			title_label.add_theme_font_size_override("font_size", 16)
			if balatro_font:
				title_label.add_theme_font_override("font", balatro_font)
			title_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
			card_container.add_child(title_label)
			
			var card = TextureRect.new()
			card.texture = load("res://assets/cards/card_hearts_A.png")
			card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card.position = Vector2(display_width/2 - 60, 35)
			card.size = Vector2(120, 160)
			card_container.add_child(card)
			
			var desc = Label.new()
			desc.text = "Drag to heart slot to drink.\nRestores HP equal to card value.\nCannot exceed maximum health."
			desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			desc.position = Vector2(10, 205)
			desc.size = Vector2(display_width - 20, 80)
			desc.add_theme_font_size_override("font_size", 11)
			if balatro_font:
				desc.add_theme_font_override("font", balatro_font)
			desc.add_theme_color_override("font_color", Color(1.0, 0.7, 0.7))
			card_container.add_child(desc)
			
		2:  # Monsters
			var title_label = Label.new()
			title_label.text = "MONSTERS"
			title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title_label.position = Vector2(0, 5)
			title_label.size = Vector2(display_width, 25)
			title_label.add_theme_font_size_override("font_size", 16)
			if balatro_font:
				title_label.add_theme_font_override("font", balatro_font)
			title_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
			card_container.add_child(title_label)
			
			var card1 = TextureRect.new()
			card1.texture = load("res://assets/cards/card_clubs_A.png")
			card1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card1.position = Vector2(display_width/2 - 115, 35)
			card1.size = Vector2(100, 135)
			card_container.add_child(card1)
			
			var card2 = TextureRect.new()
			card2.texture = load("res://assets/cards/card_spades_A.png")
			card2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card2.position = Vector2(display_width/2 + 15, 35)
			card2.size = Vector2(100, 135)
			card_container.add_child(card2)
			
			var desc = Label.new()
			desc.text = "Attack with weapon or bare hands.\nWeapon: Damage = Monster - Weapon\nBare Hands: Take full damage."
			desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			desc.position = Vector2(10, 180)
			desc.size = Vector2(display_width - 20, 80)
			desc.add_theme_font_size_override("font_size", 11)
			if balatro_font:
				desc.add_theme_font_override("font", balatro_font)
			desc.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
			card_container.add_child(desc)


func _create_items_tab_content() -> void:
	var container_width = manual_content_container.size.x
	var container_height = manual_content_container.size.y
	
	# Left arrow
	var left_btn = Button.new()
	left_btn.text = "<"
	left_btn.position = Vector2(40, container_height / 2 - 30)
	left_btn.size = Vector2(60, 60)
	left_btn.add_theme_font_size_override("font_size", 28)
	if balatro_font:
		left_btn.add_theme_font_override("font", balatro_font)
	left_btn.pressed.connect(_on_manual_item_prev)
	manual_content_container.add_child(left_btn)
	
	# Right arrow
	var right_btn = Button.new()
	right_btn.text = ">"
	right_btn.position = Vector2(container_width - 100, container_height / 2 - 30)
	right_btn.size = Vector2(60, 60)
	right_btn.add_theme_font_size_override("font_size", 28)
	if balatro_font:
		right_btn.add_theme_font_override("font", balatro_font)
	right_btn.pressed.connect(_on_manual_item_next)
	manual_content_container.add_child(right_btn)
	
	# Item display container
	var item_display = Control.new()
	item_display.name = "ItemDisplay"
	item_display.position = Vector2(110, 0)
	item_display.size = Vector2(container_width - 220, container_height)
	manual_content_container.add_child(item_display)
	
	_update_items_display()


func _on_manual_item_prev() -> void:
	manual_current_item_index -= 1
	if manual_current_item_index < 0:
		manual_current_item_index = manual_item_keys.size() - 1
	_update_items_display()


func _on_manual_item_next() -> void:
	manual_current_item_index += 1
	if manual_current_item_index >= manual_item_keys.size():
		manual_current_item_index = 0
	_update_items_display()


func _update_items_display() -> void:
	var item_display = manual_content_container.get_node_or_null("ItemDisplay")
	if not item_display:
		return
	
	for child in item_display.get_children():
		child.queue_free()
	
	var display_width = item_display.size.x
	var display_height = item_display.size.y
	var item_key = manual_item_keys[manual_current_item_index]
	var item_data = manual_item_descriptions[item_key]
	
	# Item counter at top
	var counter = Label.new()
	counter.text = str(manual_current_item_index + 1) + " / " + str(manual_item_keys.size())
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.position = Vector2(0, 10)
	counter.size = Vector2(display_width, 25)
	counter.add_theme_font_size_override("font_size", 12)
	if balatro_font:
		counter.add_theme_font_override("font", balatro_font)
	counter.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
	item_display.add_child(counter)
	
	# Item name
	var name_label = Label.new()
	name_label.text = item_data.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(0, 40)
	name_label.size = Vector2(display_width, 35)
	name_label.add_theme_font_size_override("font_size", 20)
	if balatro_font:
		name_label.add_theme_font_override("font", balatro_font)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	item_display.add_child(name_label)
	
	# Item image - centered
	var item_sprite = TextureRect.new()
	item_sprite.texture = load(manual_item_textures[item_key])
	item_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_sprite.position = Vector2(display_width/2 - 48, 85)
	item_sprite.size = Vector2(96, 96)
	item_display.add_child(item_sprite)
	
	# Item description - below the image
	var desc_label = Label.new()
	desc_label.text = item_data.desc
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.position = Vector2(10, 200)
	desc_label.size = Vector2(display_width - 20, 120)
	desc_label.add_theme_font_size_override("font_size", 13)
	if balatro_font:
		desc_label.add_theme_font_override("font", balatro_font)
	desc_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_display.add_child(desc_label)


func _create_jokers_tab_content() -> void:
	var container_width = manual_content_container.size.x
	var container_height = manual_content_container.size.y
	var half_width = container_width / 2
	
	# Trader Joker (left side)
	var trader_container = Control.new()
	trader_container.position = Vector2(15, 5)
	trader_container.size = Vector2(half_width - 30, container_height - 30)
	manual_content_container.add_child(trader_container)
	
	var trader_title = Label.new()
	trader_title.text = "Trader Joker"
	trader_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trader_title.position = Vector2(0, 0)
	trader_title.size = Vector2(half_width - 30, 25)
	trader_title.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		trader_title.add_theme_font_override("font", balatro_font)
	trader_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	trader_container.add_child(trader_title)
	
	var trader_card = TextureRect.new()
	trader_card.texture = load("res://assets/cards/card_joker_trader.png")
	trader_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trader_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trader_card.position = Vector2((half_width - 30)/2 - 45, 30)
	trader_card.size = Vector2(90, 125)
	trader_container.add_child(trader_card)
	
	var trader_desc = Label.new()
	trader_desc.text = "Equip to Joker slot to\nopen a shop.\n\nBuy and sell cards\nfor coins."
	trader_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trader_desc.position = Vector2(5, 160)
	trader_desc.size = Vector2(half_width - 40, 100)
	trader_desc.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		trader_desc.add_theme_font_override("font", balatro_font)
	trader_desc.add_theme_color_override("font_color", Color(0.7, 0.95, 0.7))
	trader_container.add_child(trader_desc)
	
	# Divider line
	var divider = ColorRect.new()
	divider.position = Vector2(half_width - 1, 15)
	divider.size = Vector2(2, container_height - 50)
	divider.color = Color(0.35, 0.35, 0.4)
	manual_content_container.add_child(divider)
	
	# Armorer Joker (right side)
	var armorer_container = Control.new()
	armorer_container.position = Vector2(half_width + 15, 5)
	armorer_container.size = Vector2(half_width - 30, container_height - 30)
	manual_content_container.add_child(armorer_container)
	
	var armorer_title = Label.new()
	armorer_title.text = "Armorer Joker"
	armorer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armorer_title.position = Vector2(0, 0)
	armorer_title.size = Vector2(half_width - 30, 25)
	armorer_title.add_theme_font_size_override("font_size", 14)
	if balatro_font:
		armorer_title.add_theme_font_override("font", balatro_font)
	armorer_title.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	armorer_container.add_child(armorer_title)
	
	var armorer_card = TextureRect.new()
	armorer_card.texture = load("res://assets/cards/card_joker_armorer.png")
	armorer_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	armorer_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	armorer_card.position = Vector2((half_width - 30)/2 - 45, 30)
	armorer_card.size = Vector2(90, 125)
	armorer_container.add_child(armorer_card)
	
	var armorer_desc = Label.new()
	armorer_desc.text = "Equip to Joker slot to\nopen the Armory.\n\nCraft special weapons\nfrom discarded cards."
	armorer_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armorer_desc.position = Vector2(5, 160)
	armorer_desc.size = Vector2(half_width - 40, 100)
	armorer_desc.add_theme_font_size_override("font_size", 10)
	if balatro_font:
		armorer_desc.add_theme_font_override("font", balatro_font)
	armorer_desc.add_theme_color_override("font_color", Color(1.0, 0.85, 0.65))
	armorer_container.add_child(armorer_desc)


func _close_manual_popup() -> void:
	if manual_popup:
		manual_popup.queue_free()
		manual_popup = null
	manual_tab_buttons.clear()
	manual_suit_buttons.clear()
	manual_content_container = null
