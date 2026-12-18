shader_type canvas_item;
uniform float t;
uniform float phase;
void vertex(){
    VERTEX.x+=UV.y*UV.y*(4.2*sin(t*2.1+phase+UV.y*4.)+10.);
}
void fragment(){
    float q = UV.y*UV.y;
    vec2 v=UV+q*vec2(.015*sin(UV.y*6.+t*3.+phase),.02*sin(UV.y*9.+t*2.+phase));
    COLOR=texture(TEXTURE,v)*vec4(.67,.55,.67,1.);
}
