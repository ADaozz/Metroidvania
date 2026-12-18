shader_type canvas_item;
render_mode unshaded;
void fragment(){
    vec2 p=(UV-.5)*2.;
    float a=clamp(1.-dot(p,p),0.,1.);
    COLOR=vec4(.022,.006,.047,a*a*.88);
}
