// card_dissolve_weapon.gdshader
shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    float time = TIME * 5.0;

    // Sharp angular shards
    vec2 grid_size = vec2(8.0, 10.0);
    vec2 grid_pos = floor(UV * grid_size);
    vec2 grid_uv = fract(UV * grid_size);

    float particle_id = grid_pos.x + grid_pos.y * grid_size.x;
    float random_offset = fract(sin(particle_id * 127.1) * 2.0);

    // Shatter from center outward
    vec2 center_dist = (grid_pos / grid_size) - 0.5;
    float dist_from_center = length(center_dist);
    float threshold = dist_from_center * 0.6 + random_offset * 0.4;

    float adjusted_dissolve = dissolve_amount * 1.3;
    float particle_dissolve = (adjusted_dissolve - threshold) * 3.0;

    if (particle_dissolve > 1.0) {
        discard;
    } else if (particle_dissolve > 0.0) {
        // Shard flies outward and rotates
        vec2 particle_center = vec2(0.5);
        float shrink = 1.0 - particle_dissolve;

        // Fly outward direction
        vec2 fly_dir = normalize(center_dist + 0.001);
        vec2 offset = fly_dir * particle_dissolve * 0.3;

        vec2 shrunk_uv = (grid_uv - particle_center) / max(shrink, 0.1) + particle_center - offset;

        if (shrunk_uv.x < 0.0 || shrunk_uv.x > 1.0 || shrunk_uv.y < 0.0 || shrunk_uv.y > 1.0) {
            discard;
        }

        vec2 original_uv = (grid_pos + shrunk_uv) / grid_size;
        vec4 shrunk_color = texture(TEXTURE, original_uv);

        // Orange/gold metallic sparks
        vec3 spark_color = mix(
            vec3(1.0, 0.6, 0.1),  // Orange
            vec3(1.0, 1.0, 0.6),  // Bright yellow
            fract(time + particle_id * 0.5)
        );
        float glow = particle_dissolve * 0.9;

        COLOR = vec4(mix(shrunk_color.rgb, spark_color, glow), shrunk_color.a * shrink);
    } else {
        COLOR = tex_color;
    }
}