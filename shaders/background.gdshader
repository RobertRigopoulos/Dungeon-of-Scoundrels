shader_type canvas_item;


uniform float time_scale : hint_range(0.1, 2.0) = 0.5;
uniform float swirl_intensity : hint_range(0.0, 5.0) = 2.0;
uniform float pattern_scale : hint_range(1.0, 20.0) = 8.0;
uniform vec4 color_dark : source_color = vec4(0.02, 0.01, 0.03, 1.0);
uniform vec4 color_mid : source_color = vec4(0.15, 0.06, 0.02, 1.0);
uniform vec4 color_light : source_color = vec4(0.4, 0.15, 0.03, 1.0);
uniform vec4 color_accent : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.1;
uniform float scanline_frequency : hint_range(100.0, 800.0) = 400.0;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.4;
uniform float warp_amount : hint_range(0.0, 0.1) = 0.02;

// Swirl pattern controls - now with blending
uniform int swirl_type_current = 0;
uniform int swirl_type_next = 0;
uniform float swirl_blend : hint_range(0.0, 1.0) = 0.0;
uniform float swirl_speed : hint_range(0.1, 2.0) = 1.0;
uniform vec2 swirl_center_1 = vec2(0.5, 0.5);
uniform vec2 swirl_center_2 = vec2(0.3, 0.7);
uniform vec2 swirl_center_3 = vec2(0.7, 0.3);

// Solid color mode for settings
uniform bool use_solid_color = false;
uniform vec4 solid_color : source_color = vec4(0.02, 0.02, 0.02, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);

	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));

	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p, float time) {
	float value = 0.0;
	float amplitude = 0.5;
	float frequency = 1.0;

	for (int i = 0; i < 5; i++) {
		value += amplitude * noise(p * frequency + time * 0.5);
		frequency *= 2.0;
		amplitude *= 0.5;
	}
	return value;
}

vec2 swirl(vec2 uv, vec2 center, float strength, float time) {
	vec2 delta = uv - center;
	float dist = length(delta);
	float angle = strength / (dist + 0.3) + time;
	float s = sin(angle);
	float c = cos(angle);
	delta = vec2(delta.x * c - delta.y * s, delta.x * s + delta.y * c);
	return center + delta;
}

vec2 wave_distort(vec2 uv, float time) {
	uv.x += sin(uv.y * 8.0 + time) * 0.03;
	uv.y += cos(uv.x * 8.0 + time * 1.3) * 0.03;
	return uv;
}

vec2 spiral(vec2 uv, vec2 center, float strength, float time) {
	vec2 delta = uv - center;
	float dist = length(delta);
	float angle = dist * strength + time;
	float s = sin(angle);
	float c = cos(angle);
	delta = vec2(delta.x * c - delta.y * s, delta.x * s + delta.y * c);
	return center + delta;
}

vec2 apply_swirl_pattern(vec2 uv, float time, int pattern) {
	vec2 result = uv;

	if (pattern == 0) {
		// Classic single swirl
		result = swirl(result, swirl_center_1, swirl_intensity, time * 0.2 * swirl_speed);
		result = wave_distort(result, time * 0.5 * swirl_speed);
	}
	else if (pattern == 1) {
		// Triple swirl - three rotating centers
		result = swirl(result, swirl_center_1, swirl_intensity * 0.7, time * 0.25 * swirl_speed);
		result = swirl(result, swirl_center_2, swirl_intensity * 0.5, -time * 0.2 * swirl_speed);
		result = swirl(result, swirl_center_3, swirl_intensity * 0.5, time * 0.15 * swirl_speed);
	}
	else if (pattern == 2) {
		// Spiral galaxy
		result = spiral(result, swirl_center_1, swirl_intensity * 3.0, time * 0.1 * swirl_speed);
		result = swirl(result, swirl_center_1, swirl_intensity * 0.3, -time * 0.3 * swirl_speed);
	}
	else if (pattern == 3) {
		// Turbulent waves
		result = wave_distort(result, time * swirl_speed);
		result = wave_distort(result, -time * 0.7 * swirl_speed + 3.14);
		result = swirl(result, swirl_center_1, swirl_intensity * 0.4, time * 0.1 * swirl_speed);
	}
	else if (pattern == 4) {
		// Double helix
		vec2 center_a = vec2(0.35, 0.5 + sin(time * 0.3 * swirl_speed) * 0.2);
		vec2 center_b = vec2(0.65, 0.5 - sin(time * 0.3 * swirl_speed) * 0.2);
		result = swirl(result, center_a, swirl_intensity * 0.8, time * 0.2 * swirl_speed);
		result = swirl(result, center_b, swirl_intensity * 0.8, -time * 0.2 * swirl_speed);
	}
	else if (pattern == 5) {
		// Flowing river
		result.x += sin(result.y * 5.0 + time * swirl_speed) * 0.05 * swirl_intensity;
		result.y += sin(result.x * 3.0 - time * 0.7 * swirl_speed) * 0.03 * swirl_intensity;
		result = swirl(result, vec2(0.5, 0.0), swirl_intensity * 0.3, time * 0.15 * swirl_speed);
		result = swirl(result, vec2(0.5, 1.0), swirl_intensity * 0.3, -time * 0.15 * swirl_speed);
	}

	return result;
}

void fragment() {
	if (use_solid_color) {
		COLOR = solid_color;
	} else {
		float time = TIME * time_scale;
		vec2 uv = UV;

		// CRT screen warp
		vec2 centered_uv = uv - 0.5;
		float dist_from_center = length(centered_uv);
		centered_uv *= 1.0 + warp_amount * dist_from_center * dist_from_center;
		uv = centered_uv + 0.5;

		// Apply both swirl patterns and blend between them
		vec2 swirl_uv_current = apply_swirl_pattern(uv, time, swirl_type_current);
		vec2 swirl_uv_next = apply_swirl_pattern(uv, time, swirl_type_next);
		vec2 swirl_uv = mix(swirl_uv_current, swirl_uv_next, swirl_blend);

		// Generate flowing pattern
		float pattern1 = fbm(swirl_uv * pattern_scale, time);
		float pattern2 = fbm(swirl_uv * pattern_scale * 0.5 + vec2(100.0), -time * 0.7);
		float pattern3 = fbm(swirl_uv * pattern_scale * 2.0 + vec2(50.0), time * 0.5);

		// Combine patterns
		float combined = pattern1 * 0.5 + pattern2 * 0.3 + pattern3 * 0.2;

		// Create color gradient based on pattern
		vec3 color;
		if (combined < 0.4) {
			color = mix(color_dark.rgb, color_mid.rgb, combined / 0.4);
		} else {
			color = mix(color_mid.rgb, color_light.rgb, (combined - 0.4) / 0.6);
		}

		// Add accent highlights
		float highlight = pow(pattern3, 3.0) * 0.4;
		color += color_accent.rgb * highlight * 0.3;

		// Add subtle glow in brighter areas
		float glow = smoothstep(0.5, 0.8, combined) * 0.2;
		color += color_accent.rgb * glow;

		COLOR = vec4(color, 1.0);
	}
}