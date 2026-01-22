shader_type canvas_item;
uniform vec2 mouse_pos = vec2(0.5, 0.5);
uniform float tilt_amount : hint_range(0.0, 0.3) = 0.15;
uniform float shine_amount : hint_range(0.0, 1.0) = 0.4;
uniform float hover_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 card_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 poison_tint = vec3(1.0, 1.0, 1.0);

void vertex() {
	if (hover_intensity > 0.0) {
		// Calculate tilt based on mouse position (0 to 1 range relative to card)
		vec2 tilt = (mouse_pos - vec2(0.5, 0.5)) * 2.0;

		// Apply perspective distortion scaled by hover intensity
		float perspective = 1.0 + ((UV.y - 0.5) * tilt.y * tilt_amount + (UV.x - 0.5) * tilt.x * tilt_amount) * hover_intensity;
		VERTEX *= perspective;

		// Slight lift effect
		VERTEX.y -= (abs(tilt.x) * 5.0 + abs(tilt.y) * 5.0) * hover_intensity;
	}
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);

	// Apply card tint
	tex_color.rgb *= card_tint.rgb;

	// Apply poison tint
	tex_color.rgb *= poison_tint;

	if (hover_intensity > 0.0) {
		// Calculate shine position based on mouse
		vec2 shine_pos = mouse_pos;
		float dist = distance(UV, shine_pos);

		// Create a gradient shine effect
		float shine = smoothstep(0.8, 0.0, dist) * shine_amount * hover_intensity;

		// Add holographic color shift
		vec3 holo_color = vec3(
			sin(UV.x * 10.0 + mouse_pos.x * 5.0) * 0.5 + 0.5,
			sin(UV.y * 10.0 + mouse_pos.y * 5.0) * 0.5 + 0.5,
			cos((UV.x + UV.y) * 8.0) * 0.5 + 0.5
		);

		// Mix shine with holographic effect
		vec3 shine_color = mix(vec3(1.0), holo_color, 0.3) * shine;

		// Apply to final color
		tex_color.rgb += shine_color * 0.5;

		// Slight brightness boost when hovered, scaled by intensity
		tex_color.rgb *= 1.0 + (0.1 * hover_intensity);
	}

	COLOR = tex_color;
}