shader_type canvas_item;
render_mode unshaded;
uniform float amber;
uniform float lifted;
void fragment(){
    vec3 c = texture(TEXTURE,UV).rgb;
    float g = dot(c,vec3(.2,.7,.1));
    float moon = smoothstep(.78,1.,g);
    vec3 low = mix(vec3(.077,.12,.23),vec3(.145,.055,.16),amber);
    vec3 high = mix(vec3(.58,.81,.87),vec3(1.,.59,.32),amber);
    high=mix(high,vec3(1.,.86,.68),lifted);
    vec3 bg=mix(low,high,clamp((g-.26)*1.48,0.,1.));
    bg += (c-g)*.36 + vec3(.45,.32,.16)*moon;
    COLOR=vec4(bg*(1.-smoothstep(.46,.85,UV.y)*.64),1.);
}
