// card_dissolve_monster.gdshader
shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    float time = TIME * 2.0;

    // Creeping decay from edges
    vec2 grid_size = vec2(12.0, 16.0);
    vec2 grid_pos = floor(UV * grid_size);
    vec2 grid_uv = fract(UV * grid_size);

    float particle_id = grid_pos.x + grid_pos.y * grid_size.x;
    float random_offset = fract(sin(particle_id * 43.758) * 2.0);

    // Decay from edges inward with creeping tendrils
    vec2 center_dist = (grid_pos / grid_size) - 0.5;
    float dist_from_center = length(center_dist);
    float dist_from_edge = 0.7 - dist_from_center;

    // Add wavy tendril pattern
    float tendril = sin(atan(center_dist.y, center_dist.x) * 6.0 + time) * 0.1;
    float threshold = dist_from_edge * 0.6 + random_offset * 0.3 + tendril;

    float adjusted_dissolve = dissolve_amount * 1.3;
    float particle_dissolve = (adjusted_dissolve - threshold) * 3.0;

    if (particle_dissolve > 1.0) {
        discard;
    } else if (particle_dissolve > 0.0) {
        vec2 particle_center = vec2(0.5);
        float shrink = 1.0 - particle_dissolve;
        vec2 shrunk_uv = (grid_uv - particle_center) / shrink + particle_center;

        if (shrunk_uv.x < 0.0 || shrunk_uv.x > 1.0 || shrunk_uv.y < 0.0 || shrunk_uv.y > 1.0) {
            discard;
        }

        vec2 original_uv = (grid_pos + shrunk_uv) / grid_size;
        vec4 shrunk_color = texture(TEXTURE, original_uv);

        // Dark purple/red sinister glow
        vec3 decay_color = mix(
            vec3(0.4, 0.0, 0.5),  // Purple
            vec3(0.8, 0.1, 0.2),  // Dark red
            sin(time * 2.0 + particle_id) * 0.5 + 0.5
        );
        float glow = particle_dissolve * 0.8;

        // Darken as it decays
        vec3 darkened = shrunk_color.rgb * (1.0 - particle_dissolve * 0.5);

        COLOR = vec4(mix(darkened, decay_color, glow), shrunk_color.a);
    } else {
        COLOR = tex_color;
    }
}