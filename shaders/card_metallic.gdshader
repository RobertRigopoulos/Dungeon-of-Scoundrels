shader_type canvas_item;

uniform vec3 metallic_color : source_color = vec3(0.7, 0.75, 0.85);
uniform float metallic_intensity : hint_range(0.0, 2.0) = 0.6;
uniform float shine_speed : hint_range(0.5, 5.0) = 1.5;
uniform float time_offset : hint_range(0.0, 10.0) = 0.0;
uniform float edge_glow : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float shine_width : hint_range(0.05, 0.4) = 0.15;

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);

	float time = TIME + time_offset;

	// Diagonal shine sweep - moves across the card
	float shine_pos = fract(time * shine_speed * 0.3);
	float diagonal = (UV.x + UV.y) * 0.5;
	float shine = smoothstep(shine_pos - shine_width, shine_pos, diagonal) *
	              smoothstep(shine_pos + shine_width, shine_pos, diagonal);

	// Secondary faster shine for extra sparkle
	float shine_pos2 = fract(time * shine_speed * 0.5 + 0.5);
	float shine2 = smoothstep(shine_pos2 - shine_width * 0.5, shine_pos2, diagonal) *
	               smoothstep(shine_pos2 + shine_width * 0.5, shine_pos2, diagonal);
	shine2 *= 0.5;

	// Combine shines
	float total_shine = shine + shine2;

	// Pulsing glow effect
	float pulse = (sin(time * 3.0) * 0.5 + 0.5) * pulse_intensity;

	// Edge detection for border glow
	float edge_dist = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float edge = (1.0 - smoothstep(0.0, 0.08, edge_dist)) * edge_glow;
	edge *= 0.7 + 0.3 * sin(time * 2.5);

	// Calculate metallic overlay
	float luminance = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
	vec3 metallic_overlay = metallic_color * (luminance * 0.5 + 0.5);

	// Bright specular highlight from shine
	vec3 specular = vec3(1.0, 1.0, 1.0) * total_shine * metallic_intensity * 1.5;

	// Blend original with metallic
	vec3 result = mix(tex_color.rgb, metallic_overlay, metallic_intensity * 0.6);

	// Add specular highlights
	result += specular;

	// Add pulse glow
	result += metallic_color * pulse * 0.4;

	// Add edge glow
	result += metallic_color * edge * 1.2;

	// Slight saturation reduction for metallic look
	float result_lum = dot(result, vec3(0.299, 0.587, 0.114));
	result = mix(result, vec3(result_lum), 0.15);

	COLOR = vec4(result, tex_color.a);
}