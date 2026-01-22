shader_type canvas_item;

uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.04;
uniform float scanline_frequency : hint_range(100.0, 800.0) = 400.0;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.15;
uniform float warp_amount : hint_range(0.0, 0.1) = 0.008;
uniform float aberration_amount : hint_range(0.0, 0.02) = 0.001;
uniform float flicker_intensity : hint_range(0.0, 0.1) = 0.005;
uniform float noise_intensity : hint_range(0.0, 0.1) = 0.015;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;

	// CRT screen warp
	vec2 centered_uv = uv - 0.5;
	float dist_from_center = length(centered_uv);
	centered_uv *= 1.0 + warp_amount * dist_from_center * dist_from_center;
	vec2 warped_uv = centered_uv + 0.5;

	// Start with transparent
	vec4 color = vec4(0.0, 0.0, 0.0, 0.0);

	// CRT scanlines - darken
	float scanline = sin(warped_uv.y * scanline_frequency) * 0.5 + 0.5;
	scanline = pow(scanline, 1.5);
	float scanline_dark = scanline * scanline_intensity;

	// Horizontal scanline variation
	float h_scanline = sin(warped_uv.x * scanline_frequency * 0.5 + TIME * 0.5) * 0.5 + 0.5;
	scanline_dark += h_scanline * scanline_intensity * 0.2;

	// Vignette - darken edges
	float vignette = dist_from_center * vignette_intensity * 2.0;
	vignette = pow(vignette, 1.5);

	// Subtle flicker
	float flicker = sin(TIME * 8.0) * flicker_intensity * 0.5 + flicker_intensity * 0.5;

	// Film grain noise
	float grain = (hash(warped_uv * 500.0 + TIME * 100.0) - 0.5) * noise_intensity;

	// Combine all darkening effects
	float darkness = scanline_dark + vignette + flicker;
	darkness = clamp(darkness, 0.0, 0.8);

	// Apply as darkening overlay
	color = vec4(0.0, 0.0, 0.0, darkness);

	// Add slight noise
	color.rgb += vec3(grain);

	// Color aberration at edges (subtle color fringing)
	float aberration = dist_from_center * aberration_amount;
	color.r += aberration * 0.5;
	color.b -= aberration * 0.3;

	COLOR = color;
}