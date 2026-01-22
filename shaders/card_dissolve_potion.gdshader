// card_dissolve_potion.gdshader
shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    float time = TIME * 4.0;

    // Bubbles rising up effect
    vec2 grid_size = vec2(10.0, 14.0);
    vec2 grid_pos = floor(UV * grid_size);
    vec2 grid_uv = fract(UV * grid_size);

    float particle_id = grid_pos.x + grid_pos.y * grid_size.x;
    float random_offset = fract(sin(particle_id * 78.233) * 2.0);

    // Dissolve from top down (bubbles rising)
    float threshold = (1.0 - UV.y) * 0.6 + random_offset * 0.4;

    float adjusted_dissolve = dissolve_amount * 1.3;
    float particle_dissolve = (adjusted_dissolve - threshold) * 3.0;

    if (particle_dissolve > 1.0) {
        discard;
    } else if (particle_dissolve > 0.0) {
        // Bubble shrink effect - circular
        vec2 particle_center = vec2(0.5);
        float shrink = 1.0 - particle_dissolve;
        vec2 from_center = grid_uv - particle_center;
        float dist = length(from_center);

        // Circular mask (bubble shape)
        if (dist > shrink * 0.5) {
            discard;
        }

        vec2 shrunk_uv = from_center / shrink + particle_center;
        vec2 original_uv = (grid_pos + shrunk_uv) / grid_size;
        vec4 shrunk_color = texture(TEXTURE, original_uv);

        // Green/pink healing glow
        vec3 glow_color = mix(
            vec3(0.4, 1.0, 0.5),  // Green
            vec3(1.0, 0.5, 0.7),  // Pink
            sin(time + particle_id) * 0.5 + 0.5
        );
        float glow = particle_dissolve * 0.7;

        COLOR = vec4(mix(shrunk_color.rgb, glow_color, glow), shrunk_color.a);
    } else {
        COLOR = tex_color;
    }
}