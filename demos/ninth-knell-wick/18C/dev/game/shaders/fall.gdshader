shader_type canvas_item;
render_mode unshaded;
void fragment(){
    vec2 p = (UV-.5)*2.;
    float dark = .49*pow(smoothstep(.5,1.58,length(p)),.88) + .49*smoothstep(.77,1.,UV.y);
    COLOR=vec4(.009,.008,.042,dark);
}
