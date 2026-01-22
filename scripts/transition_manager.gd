extends CanvasLayer
## TransitionManager - Handles scene transitions with cinematic wipe effects.
## Shows the game title during transitions and waits for player input (or auto-continues).
## Autoloaded as a singleton accessible throughout the game.

signal transition_finished

# Overlay elements
var black_rect: ColorRect = null
var wipe_rect: ColorRect = null
var wipe_shader: ShaderMaterial = null
var title_sprite: Sprite2D = null
var click_label: Label = null

# Transition state
var is_transitioning: bool = false
var waiting_for_click: bool = false
var next_scene_path: String = ""
var loaded_scene: PackedScene = null
var time_since_prompt: float = 0.0
var auto_continue: bool = false
var scene_ready_received: bool = false
var title_animation_done: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_overlays()


func _process(delta: float) -> void:
	if not waiting_for_click:
		return

	time_since_prompt += delta

	# Brief delay before accepting input to prevent accidental skips
	if time_since_prompt < 1.5:
		return

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		waiting_for_click = false
		time_since_prompt = 0.0
		_wipe_reveal()

func _create_overlays() -> void:
	# Solid black overlay for title screen
	black_rect = ColorRect.new()
	black_rect.color = Color(0, 0, 0, 1)
	black_rect.z_index = 999
	black_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black_rect.visible = false
	add_child(black_rect)

	# Animated wipe overlay with diagonal edge
	wipe_rect = ColorRect.new()
	wipe_rect.z_index = 1000
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.5) = 0.0;
uniform int wipe_direction : hint_range(0, 1) = 0;
uniform float edge_softness : hint_range(0.0, 0.1) = 0.03;
uniform float angle : hint_range(-0.5, 0.5) = 0.15;

void fragment() {
	float adjusted_x = UV.x + (UV.y - 0.5) * angle;
	float alpha = 0.0;

	if (wipe_direction == 0) {
		alpha = 1.0 - smoothstep(progress - edge_softness, progress + edge_softness, adjusted_x);
	} else {
		alpha = smoothstep(progress - edge_softness, progress + edge_softness, adjusted_x);
	}

	COLOR = vec4(0.0, 0.0, 0.0, alpha);
}
"""
	wipe_shader = ShaderMaterial.new()
	wipe_shader.shader = shader
	wipe_shader.set_shader_parameter("progress", 0.0)
	wipe_shader.set_shader_parameter("wipe_direction", 0)
	wipe_shader.set_shader_parameter("edge_softness", 0.03)
	wipe_shader.set_shader_parameter("angle", 0.15)
	wipe_rect.material = wipe_shader
	wipe_rect.visible = false

	add_child(wipe_rect)
	_update_overlay_size()

	get_tree().root.size_changed.connect(_update_overlay_size)

func _update_overlay_size() -> void:
	var size = get_viewport().get_visible_rect().size
	if black_rect:
		black_rect.position = Vector2.ZERO
		black_rect.size = size
	if wipe_rect:
		wipe_rect.position = Vector2.ZERO
		wipe_rect.size = size


## Starts a transition to a new scene. Set auto=true to skip the click prompt.
func start_transition(scene_path: String, auto: bool = false) -> void:
	if is_transitioning:
		return

	is_transitioning = true
	next_scene_path = scene_path
	waiting_for_click = false
	time_since_prompt = 0.0
	auto_continue = auto
	scene_ready_received = false
	title_animation_done = false

	# Start loading the next scene in background
	ResourceLoader.load_threaded_request(scene_path)


## Animates the wipe overlay to black, then calls the completion callback
func do_wipe_to_black(on_complete: Callable) -> void:
	wipe_rect.visible = true
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	wipe_shader.set_shader_parameter("progress", 0.0)
	wipe_shader.set_shader_parameter("wipe_direction", 0)

	var tween = create_tween()
	tween.tween_method(_set_wipe_progress, 0.0, 1.3, 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(on_complete)


func _set_wipe_progress(value: float) -> void:
	wipe_shader.set_shader_parameter("progress", value)


func show_title_screen() -> void:
	wipe_rect.visible = false
	black_rect.visible = true
	black_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	_create_title_screen()

	# Use a brief timer to ensure clean scene change
	var timer = Timer.new()
	timer.wait_time = 0.05
	timer.one_shot = true
	timer.autostart = true
	add_child(timer)
	timer.timeout.connect(_do_actual_scene_change.bind(timer))


func _do_actual_scene_change(timer: Timer) -> void:
	timer.queue_free()
	get_tree().change_scene_to_file(next_scene_path)






func _create_title_screen() -> void:
	var screen_size = get_viewport().get_visible_rect().size
	var center_screen = screen_size / 2

	# Title drops in from top with bounce
	title_sprite = Sprite2D.new()
	title_sprite.texture = load("res://Images/title.png")
	title_sprite.position = Vector2(center_screen.x, -200)
	title_sprite.scale = Vector2(2.0, 2.0)
	title_sprite.z_index = 1001
	add_child(title_sprite)

	var tween = create_tween()
	tween.tween_property(title_sprite, "position:y", center_screen.y - 50, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(_on_title_animation_complete)


func _on_title_animation_complete() -> void:
	title_animation_done = true

	if auto_continue:
		if scene_ready_received:
			_wipe_reveal()
	else:
		if scene_ready_received:
			_show_click_prompt_ui()


## Called by scenes when they're fully initialized and ready to be revealed
func scene_is_ready() -> void:
	scene_ready_received = true

	if auto_continue:
		if title_animation_done:
			_wipe_reveal()
	else:
		if title_animation_done:
			_show_click_prompt_ui()

func _show_click_prompt_ui() -> void:
	if click_label == null:
		var screen_size = get_viewport().get_visible_rect().size
		var center_screen = screen_size / 2

		click_label = Label.new()
		click_label.text = "Click anywhere to continue"
		click_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		click_label.position = Vector2(0, center_screen.y + 150)
		click_label.size = Vector2(screen_size.x, 40)
		click_label.add_theme_font_size_override("font_size", 18)
		click_label.modulate.a = 0.0
		click_label.z_index = 1001

		var font = load("res://fonts/Px437_IBM_BIOS.ttf")
		if font:
			click_label.add_theme_font_override("font", font)
		click_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
		add_child(click_label)

	time_since_prompt = 0.0

	# Pulsing animation to draw attention
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(click_label, "modulate:a", 1.0, 0.8)
	tween.tween_property(click_label, "modulate:a", 0.4, 0.8)

	waiting_for_click = true


func _wipe_reveal() -> void:
	if click_label:
		click_label.visible = false

	# Title slides back up
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(title_sprite, "position:y", -300, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_property(title_sprite, "modulate:a", 0.0, 0.4)

	await tween.finished

	# Reveal the scene underneath with wipe animation
	black_rect.visible = false
	wipe_rect.visible = true
	wipe_shader.set_shader_parameter("progress", 0.0)
	wipe_shader.set_shader_parameter("wipe_direction", 1)

	var reveal_tween = create_tween()
	reveal_tween.tween_method(_set_wipe_progress, 0.0, 1.3, 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	reveal_tween.tween_callback(_complete_transition)


func _complete_transition() -> void:
	if title_sprite:
		title_sprite.queue_free()
		title_sprite = null
	if click_label:
		click_label.queue_free()
		click_label = null

	wipe_rect.visible = false
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
	auto_continue = false
	scene_ready_received = false
	title_animation_done = false

	transition_finished.emit()
