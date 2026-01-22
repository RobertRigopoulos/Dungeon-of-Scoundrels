extends Area2D
## Card - Interactive playing card with drag-and-drop, visual effects, and animations.
## Handles all card types: monsters (spades/clubs), weapons (diamonds), potions (hearts),
## jokers, and special variants (armored, powered).

signal card_picked_up(card)
signal card_released(card)
signal dissolve_complete(card)
signal appear_complete(card)

@onready var card_sprite: Sprite2D = $CardSprite

const CARD_PATH = "res://assets/cards/"

# Card identity
var suit: String = ""
var value: int = 0
var card_name: String = ""
var is_face_up: bool = true

# Special card variants (Hard mode floor 2+)
var is_armored: bool = false
var is_powered: bool = false

# Shader materials for visual effects
var shader_material: ShaderMaterial = null
var dissolve_material: ShaderMaterial = null
var dissolve_material_potion: ShaderMaterial = null
var dissolve_material_weapon: ShaderMaterial = null
var dissolve_material_monster: ShaderMaterial = null
var metallic_material: ShaderMaterial = null

# Visual elements
var shadow_sprite: Sprite2D = null
var value_label: Label = null
var shadow_offset: Vector2 = Vector2(8, 8)
var shadow_color: Color = Color(0, 0, 0, 0.4)

# Hover effect state
var is_hovered: bool = false
var hover_intensity: float = 0.0
var target_hover_intensity: float = 0.0
var hover_transition_speed: float = 5.0

# Scale animation
var current_scale: float = 1.0
var target_scale: float = 1.0
var scale_transition_speed: float = 8.0
var base_scale: Vector2 = Vector2(2, 2)
var pickup_scale_bonus: float = 0.15

# Idle wave animation (cards bob up and down when in room)
var wave_enabled: bool = true
var wave_time: float = 0.0
var wave_speed: float = 1.5
var wave_amount: float = 0.8
var wave_phase: float = 0.0
var current_wave_offset: float = 0.0

# Drag physics
var velocity: Vector2 = Vector2.ZERO
var target_position: Vector2 = Vector2.ZERO
var drag_smoothing: float = 18.0
var rotation_amount: float = 0.08
var max_rotation: float = 0.25
var rotation_smoothing: float = 10.0
var current_rotation: float = 0.0

# Dissolve animation state
var is_dissolving: bool = false
var is_appearing: bool = false
var dissolve_progress: float = 0.0
var dissolve_speed: float = 2.5

# Interaction state
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var original_position: Vector2 = Vector2.ZERO
var is_in_room: bool = true
var is_animating: bool = false


## Initializes the card with a suit and value. Call this after instantiating.
func setup(card_suit: String, card_value: int) -> void:
	suit = card_suit
	value = card_value

	if suit == "joker":
		# Joker types: 0 = Trader, 1 = Armorer
		if card_value == 1:
			card_name = "card_joker_armorer.png"
		else:
			card_name = "card_joker_trader.png"
		base_scale = Vector2(1.0, 1.0)
		scale = base_scale

		# Jokers use different card art dimensions, adjust collision to match
		var collision = get_node_or_null("CollisionShape2D")
		if collision and collision.shape is RectangleShape2D:
			collision.shape.size = Vector2(70, 95)
	elif suit == "ability":
		card_name = "card_empty.png"
		base_scale = Vector2(2, 2)
		scale = base_scale
	elif suit == "door":
		card_name = "door"
	elif suit == "powered":
		# Powered cards are special monsters that appear on floor 3
		card_name = "powered"
		is_powered = true
	else:
		# Standard playing card - build filename from suit and value
		var value_str: String
		match value:
			14: value_str = "A"
			11: value_str = "J"
			12: value_str = "Q"
			13: value_str = "K"
			_:  value_str = str(value).pad_zeros(2)
		card_name = "card_" + suit + "_" + value_str + ".png"

	_update_texture()



# ============================================================================
# SPECIAL CARD VARIANTS (Armored/Powered)
# These appear in Hard mode on later floors to increase difficulty
# ============================================================================

func _apply_powered_effects() -> void:
	_apply_metallic_shader(
		Color(0.6, 0.3, 0.8),  # Purple tint
		0.8, 1.5, 0.3, 0.2, 0.15
	)
	_create_value_label()


func set_armored(armored: bool) -> void:
	is_armored = armored
	if armored:
		# Silver metallic effect - requires two hits to defeat
		_apply_metallic_shader(
			Color(0.75, 0.8, 0.9),  # Silver-blue
			0.5,   # intensity
			0.8,   # shine speed
			0.3,   # edge glow
			0.15,  # pulse
			0.08   # shine width
		)
	else:
		_remove_metallic_shader()


func set_powered(powered: bool, power_value: int = 0) -> void:
	is_powered = powered
	if powered:
		value = power_value
		# Purple metallic effect - variable strength monsters
		_apply_metallic_shader(
			Color(0.6, 0.3, 0.8),  # Purple
			0.8, 1.5, 0.3, 0.2, 0.15
		)
		_create_value_label()
	else:
		_remove_metallic_shader()
		_remove_value_label()


func _apply_metallic_shader(color: Color, intensity: float = 0.6, speed: float = 1.5, edge: float = 0.0, pulse: float = 0.0, width: float = 0.15) -> void:
	var shader = load("res://shaders/card_metallic.gdshader")
	if not shader:
		return

	metallic_material = ShaderMaterial.new()
	metallic_material.shader = shader
	metallic_material.set_shader_parameter("metallic_color", Vector3(color.r, color.g, color.b))
	metallic_material.set_shader_parameter("metallic_intensity", intensity)
	metallic_material.set_shader_parameter("shine_speed", speed)
	metallic_material.set_shader_parameter("time_offset", randf() * 10.0)
	metallic_material.set_shader_parameter("edge_glow", edge)
	metallic_material.set_shader_parameter("pulse_intensity", pulse)
	metallic_material.set_shader_parameter("shine_width", width)
	card_sprite.material = metallic_material


func _remove_metallic_shader() -> void:
	if shader_material:
		card_sprite.material = shader_material
	else:
		card_sprite.material = null
	metallic_material = null


## Creates an overlay label showing the powered card's attack value
func _create_value_label() -> void:
	if value_label:
		value_label.queue_free()

	value_label = Label.new()
	value_label.text = str(value)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	value_label.position = Vector2(-20, -38)
	value_label.size = Vector2(40, 20)
	value_label.add_theme_font_size_override("font_size", 10)
	value_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	value_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	value_label.add_theme_constant_override("outline_size", 2)

	var font = load("res://fonts/Px437_IBM_BIOS.ttf")
	if font:
		value_label.add_theme_font_override("font", font)

	value_label.z_index = 10
	add_child(value_label)


func _remove_value_label() -> void:
	if value_label:
		value_label.queue_free()
		value_label = null


# ============================================================================
# CARD TYPE HELPERS
# ============================================================================

func is_joker() -> bool:
	return suit == "joker"


func _get_card_filename() -> String:
	var value_str: String
	match value:
		14: value_str = "A"
		11: value_str = "J"
		12: value_str = "Q"
		13: value_str = "K"
		_:  value_str = str(value).pad_zeros(2)

	return "card_" + suit + "_" + value_str + ".png"


## Loads and applies the correct texture based on card type and face-up state
func _update_texture() -> void:
	if not card_sprite:
		return

	if is_face_up:
		var tex: Texture2D = null

		if card_name == "door" or suit == "door":
			tex = load("res://Items/Door.png")
		elif card_name == "powered" or suit == "powered":
			tex = load("res://assets/cards/blankcardspade.png")
			if tex:
				call_deferred("_apply_powered_effects")
		elif suit == "ability":
			tex = load("res://assets/cards/card_empty.png")
		elif suit == "joker":
			tex = load(CARD_PATH + card_name)
		else:
			tex = load(CARD_PATH + card_name)

		if tex:
			card_sprite.texture = tex
		else:
			push_warning("Card texture not found: " + card_name)
	else:
		card_sprite.texture = load(CARD_PATH + "card_back.png")

	if shadow_sprite and card_sprite.texture:
		shadow_sprite.texture = card_sprite.texture


func set_poison_tint(poisoned: bool) -> void:
	if not shader_material:
		return
	var tint = Vector3(0.6, 1.0, 0.6) if poisoned else Vector3(1.0, 1.0, 1.0)
	shader_material.set_shader_parameter("poison_tint", tint)


func flip_face_up() -> void:
	is_face_up = true
	_update_texture()


func flip_face_down() -> void:
	is_face_up = false
	_update_texture()


func is_monster() -> bool:
	return suit == "spades" or suit == "clubs" or suit == "powered" or is_powered


func is_weapon() -> bool:
	return suit == "diamonds"


func is_potion() -> bool:
	return suit == "hearts"


func get_display_value() -> String:
	match value:
		14: return "A"
		11: return "J"
		12: return "Q"
		13: return "K"
		_:  return str(value)


# ============================================================================
# LIFECYCLE
# ============================================================================

func _ready() -> void:
	input_event.connect(_on_input_event)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	scale = base_scale
	set_process_input(true)

	_setup_shadow()
	_setup_shader()
	_setup_dissolve_shader()

	# Randomize wave phase so cards don't bob in sync
	wave_phase = randf() * TAU


func _setup_shadow() -> void:
	shadow_sprite = Sprite2D.new()
	shadow_sprite.modulate = shadow_color
	shadow_sprite.position = shadow_offset / base_scale
	shadow_sprite.z_index = -1
	add_child(shadow_sprite)


func _setup_shader() -> void:
	var shader = load("res://shaders/card_3d.gdshader")
	shader_material = ShaderMaterial.new()
	shader_material.shader = shader
	card_sprite.material = shader_material


## Preloads all dissolve shader variants for different card types
func _setup_dissolve_shader() -> void:
	var shader_potion = load("res://shaders/card_dissolve_potion.gdshader")
	dissolve_material_potion = ShaderMaterial.new()
	dissolve_material_potion.shader = shader_potion

	var shader_weapon = load("res://shaders/card_dissolve_weapon.gdshader")
	dissolve_material_weapon = ShaderMaterial.new()
	dissolve_material_weapon.shader = shader_weapon

	var shader_monster = load("res://shaders/card_dissolve_monster.gdshader")
	dissolve_material_monster = ShaderMaterial.new()
	dissolve_material_monster.shader = shader_monster

	# Default fallback for other card types
	var shader = load("res://shaders/card_dissolve.gdshader")
	dissolve_material = ShaderMaterial.new()
	dissolve_material.shader = shader


func _get_dissolve_material() -> ShaderMaterial:
	match suit:
		"hearts":
			return dissolve_material_potion
		"diamonds":
			return dissolve_material_weapon
		"spades", "clubs":
			return dissolve_material_monster
		_:
			return dissolve_material


# ============================================================================
# HOVER & INPUT HANDLING
# ============================================================================

func _on_mouse_entered() -> void:
	if is_in_room and not is_animating and not is_dissolving:
		is_hovered = true
		target_hover_intensity = 1.0


func _on_mouse_exited() -> void:
	is_hovered = false
	target_hover_intensity = 0.0


func _process(delta: float) -> void:
	# Handle dissolve/appear animations first (they take priority)
	if is_dissolving:
		dissolve_progress += delta * dissolve_speed
		if dissolve_progress >= 1.0:
			dissolve_progress = 1.0
			is_dissolving = false
			dissolve_complete.emit(self)
		_update_dissolve()
		return

	if is_appearing:
		dissolve_progress -= delta * dissolve_speed
		if dissolve_progress <= 0.0:
			dissolve_progress = 0.0
			is_appearing = false
			card_sprite.material = shader_material
			if shadow_sprite:
				shadow_sprite.visible = true
			appear_complete.emit(self)
		_update_dissolve()
		return

	# Drag handling with smooth follow and rotation based on velocity
	if is_dragging:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_cancel_drag()
			return

		target_position = get_global_mouse_position() + drag_offset
		var old_pos = global_position
		global_position = global_position.lerp(target_position, delta * drag_smoothing)
		velocity = (global_position - old_pos) / delta

		# Tilt card based on horizontal drag velocity
		var target_rotation = clamp(-velocity.x * rotation_amount * 0.001, -max_rotation, max_rotation)
		current_rotation = lerp(current_rotation, target_rotation, delta * rotation_smoothing)
		rotation = current_rotation
	else:
		# Return rotation to neutral when not dragging
		if abs(current_rotation) > 0.001:
			current_rotation = lerp(current_rotation, 0.0, delta * rotation_smoothing)
			rotation = current_rotation
		velocity = Vector2.ZERO

	_update_hover_effect(delta)
	_update_scale_animation(delta)
	_update_shadow(delta)
	_update_wave_animation(delta)


func _update_hover_effect(delta: float) -> void:
	if hover_intensity != target_hover_intensity:
		hover_intensity = lerp(hover_intensity, target_hover_intensity, delta * hover_transition_speed)
		if abs(hover_intensity - target_hover_intensity) < 0.01:
			hover_intensity = target_hover_intensity
		if shader_material:
			shader_material.set_shader_parameter("hover_intensity", hover_intensity)

	# Update 3D tilt effect based on mouse position
	if hover_intensity > 0 and shader_material:
		var local_mouse = get_local_mouse_position()
		var sprite_size = card_sprite.texture.get_size() if card_sprite.texture else Vector2(70, 95)
		var normalized_pos = (local_mouse / sprite_size) + Vector2(0.5, 0.5)
		normalized_pos = normalized_pos.clamp(Vector2.ZERO, Vector2.ONE)
		shader_material.set_shader_parameter("mouse_pos", normalized_pos)


func _update_scale_animation(delta: float) -> void:
	if current_scale != target_scale:
		current_scale = lerp(current_scale, target_scale, delta * scale_transition_speed)
		if abs(current_scale - target_scale) < 0.01:
			current_scale = target_scale
		scale = base_scale * current_scale


func _update_shadow(delta: float) -> void:
	if not shadow_sprite:
		return

	# Shadow moves further when card is picked up (simulates height)
	var target_shadow_offset = shadow_offset * (1.5 if is_dragging else 1.0) / base_scale
	shadow_sprite.position = lerp(shadow_sprite.position, target_shadow_offset, delta * scale_transition_speed)

	var target_alpha = 0.3 if is_dragging else 0.4
	shadow_sprite.modulate.a = lerp(shadow_sprite.modulate.a, target_alpha, delta * scale_transition_speed)


func _update_wave_animation(delta: float) -> void:
	if wave_enabled and is_in_room and not is_dragging and not is_animating:
		wave_time += delta
		var target_wave_offset = sin(wave_time * wave_speed + wave_phase) * wave_amount
		current_wave_offset = lerp(current_wave_offset, target_wave_offset, delta * 15.0)
	elif not is_dragging:
		current_wave_offset = lerp(current_wave_offset, 0.0, delta * 10.0)

	card_sprite.position.y = current_wave_offset
	if shadow_sprite:
		shadow_sprite.position.y = (shadow_offset.y / base_scale.y) + current_wave_offset

# ============================================================================
# DISSOLVE ANIMATION
# Cards dissolve with different effects based on type (potion/weapon/monster)
# ============================================================================

func _update_dissolve() -> void:
	var mat = card_sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("dissolve_amount", dissolve_progress)


func start_dissolve() -> void:
	is_dissolving = true
	dissolve_progress = 0.0
	card_sprite.material = _get_dissolve_material()

	if shadow_sprite:
		shadow_sprite.visible = false
	_update_dissolve()


func start_appear() -> void:
	is_appearing = true
	dissolve_progress = 1.0
	card_sprite.material = dissolve_material
	if shadow_sprite:
		shadow_sprite.visible = false
	_update_dissolve()


## Smoothly moves the card to a target position with optional delay
func animate_to_position(target_pos: Vector2, duration: float = 0.3, delay: float = 0.0) -> void:
	original_position = target_pos

	var tween = create_tween()
	if delay > 0:
		tween.tween_interval(delay)
	tween.tween_callback(func(): SoundManager.play("card_deal", -5.0))
	tween.tween_property(self, "position", target_pos, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func(): is_in_room = true)


# ============================================================================
# DRAG AND DROP
# ============================================================================

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	if event.pressed:
		if is_in_room and not is_animating and not is_dissolving:
			_start_drag()
	else:
		if is_dragging:
			_end_drag()


func _start_drag() -> void:
	is_dragging = true
	drag_offset = global_position - get_global_mouse_position()
	target_scale = 1.0 + pickup_scale_bonus
	z_index = 100
	card_picked_up.emit(self)


func _end_drag() -> void:
	is_dragging = false
	target_scale = 1.0
	z_index = 0
	card_released.emit(self)


func _cancel_drag() -> void:
	is_dragging = false
	target_scale = 1.0
	z_index = 0
	global_position = original_position
	card_released.emit(self)
