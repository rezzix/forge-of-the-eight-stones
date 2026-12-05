shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 deep_color : source_color = vec4(0.0, 0.18, 0.28, 1.0);
uniform vec4 glow_color : source_color = vec4(0.02, 0.85, 1.0, 1.0);
uniform float swirl_speed = 0.55;
uniform float swirl_strength = 5.0;
uniform float pulse_speed = 1.4;

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float a = atan(p.y, p.x);
    float twist = a + r * swirl_strength - TIME * swirl_speed;
    float bands = 0.5 + 0.5 * sin(twist * 3.0 + sin(r * 13.0 - TIME));
    float veins = 0.5 + 0.5 * sin(twist * 7.0 - r * 18.0);
    float center = 1.0 - smoothstep(0.0, 0.95, r);
    float pulse = 0.88 + 0.12 * sin(TIME * pulse_speed);
    vec3 col = mix(deep_color.rgb, glow_color.rgb, clamp(bands * 0.62 + veins * 0.28, 0.0, 1.0));
    col = mix(col, vec3(0.35, 1.0, 1.0), center * 0.28);
    ALBEDO = col;
    EMISSION = col * (1.1 + 1.0 * bands) * pulse;
    ALPHA = 0.96;
}
