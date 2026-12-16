shader_type canvas_item;
render_mode blend_add, unshaded;
// A single, thin scattering volume *behind the play plane*, cut by the
// measured western portal. A low overcast produces no amber sunlight.
void fragment(){
    vec2 world=vec2(32.,0.)+UV*vec2(512.,632.);
    float column=(world.x-20.-(world.y-111.)*.204)/448.;
    float samples=texture(TEXTURE,vec2(clamp(column,.0,1.),UV.y)).r;
    float band=smoothstep(.05,.23,UV.y)*(1.-smoothstep(.73,.995,UV.y));
    float cowl=smoothstep(.085,.204,UV.x)*(1.-smoothstep(366.,428.,world.x));
    float haze=(.008*samples+.061*pow(samples,4.))*band*cowl;
    COLOR=vec4(vec3(.56,.71,.87)*haze,1.);
}
