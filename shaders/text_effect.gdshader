shader_type canvas_item;
uniform float wave_amount : hint_range(0.0, 5.0) = 1.0;
uniform float wave_speed : hint_range(0.0, 10.0) = 3.0;
uniform float wave_frequency : hint_range(0.0, 20.0) = 8.0;
uniform float pulse_amount : hint_range(0.0, 0.5) = 0.05;
uniform float pulse_speed : hint_range(0.0, 10.0) = 2.0;
uniform vec2 label_size = vec2(100.0, 30.0);
uniform vec4 tint_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);

void vertex() {
	float wave = sin(VERTEX.x * wave_frequency * 0.01 + TIME * wave_speed) * wave_amount;
	VERTEX.y += wave;

	float pulse = 1.0 + sin(TIME * pulse_speed) * pulse_amount;
	vec2 center = label_size / 2.0;
	VERTEX = center + (VERTEX - center) * pulse;
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	float brightness = 1.0 + sin(TIME * pulse_speed + UV.x * 5.0) * 0.1;
	COLOR = vec4(tint_color.rgb * brightness, tex_color.a);
}