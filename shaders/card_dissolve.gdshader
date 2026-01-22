// card_dissolve.gdshader - Balatro particle burst style (edges to center)
shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    float time = TIME * 3.0;
    
    // Create a grid of "particles"
    vec2 grid_size = vec2(12.0, 16.0);
    vec2 grid_pos = floor(UV * grid_size);
    vec2 grid_uv = fract(UV * grid_size);
    
    // Each particle has unique timing based on position
    float particle_id = grid_pos.x + grid_pos.y * grid_size.x;
    float random_offset = fract(sin(particle_id * 43.758) * 2.0);
    
    // Dissolve spreads from edges inward - invert distance
    vec2 center_dist = (grid_pos / grid_size) - 0.5;
    float dist_from_center = length(center_dist);
    float dist_from_edge = 0.7 - dist_from_center; // Invert: edges = 0, center = high
    float threshold = dist_from_edge * 0.7 + random_offset * 0.3;
    
    float adjusted_dissolve = dissolve_amount * 1.3;
    
    // Particle state
    float particle_dissolve = (adjusted_dissolve - threshold) * 3.0;
    
    if (particle_dissolve > 1.0) {
        discard;
    } else if (particle_dissolve > 0.0) {
        // Particle is dissolving - shrink toward center and glow
        vec2 particle_center = vec2(0.5);
        float shrink = 1.0 - particle_dissolve;
        vec2 shrunk_uv = (grid_uv - particle_center) / shrink + particle_center;
        
        if (shrunk_uv.x < 0.0 || shrunk_uv.x > 1.0 || shrunk_uv.y < 0.0 || shrunk_uv.y > 1.0) {
            discard;
        }
        
        // Sample from original UV position
        vec2 original_uv = (grid_pos + shrunk_uv) / grid_size;
        vec4 shrunk_color = texture(TEXTURE, original_uv);
        
        // Add glow as particle shrinks
        vec3 glow_color = vec3(1.0, 0.9, 0.5);
        float glow = particle_dissolve * 0.8;
        
        COLOR = vec4(mix(shrunk_color.rgb, glow_color, glow), shrunk_color.a);
    } else {
        COLOR = tex_color;
    }
}