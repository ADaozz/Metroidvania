shader_type canvas_item;
render_mode unshaded;
// Isolated from solid silhouettes: daylight transmitted between the two arcades.
uniform float pulse = 0.0;
uniform float amber = 0.0;
uniform float lifted = 0.0;
uniform float scroll = 0.0;
void fragment() {
    vec2 uv = UV;
    float x = uv.x + scroll + 0.24 * uv.y;
    float rays = 0.33 + 0.35 * sin(11.6*x + .6 * sin(pulse*.45)) + 0.28 * sin(21.2*x + 0.3 * cos(pulse*.44)) + 0.12 * sin(78.0*x);
    float veil = clamp(rays,0.0,1.0) * (1.0 - smoothstep(0.0,0.84,uv.y)) * .20;
    float bank = exp(-abs(uv.y - 0.64 + .013*cos(13.0*x + pulse * .22)) * 8.6);
    vec3 tint = mix(vec3(.64,.84,.96),vec3(1.,.68,.46),amber);
    COLOR = vec4(mix(tint,vec3(1.,.81,.57),lifted),veil + bank*.34);
}
