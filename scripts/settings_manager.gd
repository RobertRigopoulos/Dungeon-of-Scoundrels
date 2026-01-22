extends Node
## SettingsManager - Handles user preferences for audio and visuals.
## Persists settings to disk and provides a global signal when settings change.
## Autoloaded as a singleton accessible throughout the game.

const SETTINGS_PATH = "user://settings.cfg"

signal settings_changed

# Audio settings (0.0 to 1.0 linear scale)
var master_volume: float = 1.0
var sfx_volume: float = 1.0
var music_volume: float = 1.0

# Visual settings
var fullscreen: bool = false
var crt_enabled: bool = true
var background_mode: String = "animated"
var brightness: float = 1.0
var contrast: float = 1.0

# Post-processing for brightness/contrast
var post_process_overlay: ColorRect = null
var post_process_material: ShaderMaterial = null


func _ready() -> void:
	_setup_audio_buses()
	load_settings()
	apply_audio_settings()
	call_deferred("_create_post_process_overlay")
	call_deferred("_apply_fullscreen")

## Creates SFX and Music audio buses if they don't exist
func _setup_audio_buses() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		var sfx_idx = AudioServer.bus_count
		AudioServer.add_bus(sfx_idx)
		AudioServer.set_bus_name(sfx_idx, "SFX")
		AudioServer.set_bus_send(sfx_idx, "Master")

	if AudioServer.get_bus_index("Music") == -1:
		var music_idx = AudioServer.bus_count
		AudioServer.add_bus(music_idx)
		AudioServer.set_bus_name(music_idx, "Music")
		AudioServer.set_bus_send(music_idx, "Master")

## Creates a full-screen overlay for brightness/contrast adjustment
func _create_post_process_overlay() -> void:
	var canvas_layer = CanvasLayer.new()
	canvas_layer.name = "BrightnessContrastLayer"
	canvas_layer.layer = 100
	get_tree().root.add_child.call_deferred(canvas_layer)

	var back_buffer = BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	canvas_layer.add_child(back_buffer)

	var shader_code = """
shader_type canvas_item;

uniform float brightness : hint_range(0.5, 1.5) = 1.0;
uniform float contrast : hint_range(0.5, 1.5) = 1.0;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec4 color = texture(screen_texture, SCREEN_UV);
	color.rgb *= brightness;
	color.rgb = (color.rgb - 0.5) * contrast + 0.5;
	color.rgb = clamp(color.rgb, 0.0, 1.0);
	COLOR = color;
}
"""
	var shader = Shader.new()
	shader.code = shader_code

	post_process_material = ShaderMaterial.new()
	post_process_material.shader = shader

	post_process_overlay = ColorRect.new()
	post_process_overlay.name = "BrightnessContrastOverlay"
	post_process_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_process_overlay.material = post_process_material
	post_process_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_process_overlay.size = get_viewport().get_visible_rect().size

	back_buffer.add_child(post_process_overlay)
	_apply_brightness_contrast()


func _apply_brightness_contrast() -> void:
	if post_process_material:
		post_process_material.set_shader_parameter("brightness", brightness)
		post_process_material.set_shader_parameter("contrast", contrast)

	# Only show overlay when values differ from defaults (optimization)
	if post_process_overlay:
		var is_default = abs(brightness - 1.0) < 0.01 and abs(contrast - 1.0) < 0.01
		post_process_overlay.visible = not is_default

func apply_audio_settings() -> void:
	var master_idx = AudioServer.get_bus_index("Master")
	var sfx_idx = AudioServer.get_bus_index("SFX")
	var music_idx = AudioServer.get_bus_index("Music")

	AudioServer.set_bus_volume_db(master_idx, linear_to_db(master_volume))
	AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(sfx_volume))
	AudioServer.set_bus_volume_db(music_idx, linear_to_db(music_volume))

	AudioServer.set_bus_mute(master_idx, master_volume <= 0.0)
	AudioServer.set_bus_mute(sfx_idx, sfx_volume <= 0.0)
	AudioServer.set_bus_mute(music_idx, music_volume <= 0.0)


# ============================================================================
# SETTERS - Each setter saves and emits signal for immediate UI updates
# ============================================================================

func set_master_volume(value: float) -> void:
	master_volume = clamp(value, 0.0, 1.0)
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clamp(value, 0.0, 1.0)
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_music_volume(value: float) -> void:
	music_volume = clamp(value, 0.0, 1.0)
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_crt_enabled(enabled: bool) -> void:
	crt_enabled = enabled
	save_settings()
	settings_changed.emit()


func set_background_mode(mode: String) -> void:
	background_mode = mode
	save_settings()
	settings_changed.emit()


func set_brightness(value: float) -> void:
	brightness = clamp(value, 0.5, 1.5)
	_apply_brightness_contrast()
	save_settings()
	settings_changed.emit()


func set_contrast(value: float) -> void:
	contrast = clamp(value, 0.5, 1.5)
	_apply_brightness_contrast()
	save_settings()
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_fullscreen()
	save_settings()
	settings_changed.emit()


func _apply_fullscreen() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func reset_to_defaults() -> void:
	master_volume = 1.0
	sfx_volume = 1.0
	music_volume = 1.0
	crt_enabled = true
	background_mode = "animated"
	brightness = 1.0
	contrast = 1.0
	fullscreen = false

	_apply_fullscreen()
	apply_audio_settings()
	_apply_brightness_contrast()
	save_settings()
	settings_changed.emit()

# ============================================================================
# PERSISTENCE
# ============================================================================

func save_settings() -> void:
	var config = ConfigFile.new()

	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_volume", music_volume)

	config.set_value("visual", "fullscreen", fullscreen)
	config.set_value("visual", "crt_enabled", crt_enabled)
	config.set_value("visual", "background_mode", background_mode)
	config.set_value("visual", "brightness", brightness)
	config.set_value("visual", "contrast", contrast)

	config.save(SETTINGS_PATH)


func load_settings() -> void:
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	if err != OK:
		return

	master_volume = config.get_value("audio", "master_volume", 1.0)
	sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
	music_volume = config.get_value("audio", "music_volume", 1.0)

	fullscreen = config.get_value("visual", "fullscreen", false)
	crt_enabled = config.get_value("visual", "crt_enabled", true)
	background_mode = config.get_value("visual", "background_mode", "animated")
	brightness = config.get_value("visual", "brightness", 1.0)
	contrast = config.get_value("visual", "contrast", 1.0)
