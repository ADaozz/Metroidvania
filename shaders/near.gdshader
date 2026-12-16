shader_type canvas_item;
render_mode unshaded;
// One optical footprint (2 source pixels at most) on the near ironwork.
// No capture ever samples the hero, UI, stone or camera behind the rail.
varying vec4 tint;
void vertex(){tint=COLOR;}
vec4 premul(vec4 tap){
    return vec4(tap.rgb*tap.a,tap.a);
}
void fragment(){
    vec2 j=TEXTURE_PIXEL_SIZE;
    vec4 k=premul(texture(TEXTURE,UV))*.24;
    k+=.12*(premul(texture(TEXTURE,UV+vec2(j.x,0.)))+premul(texture(TEXTURE,UV-vec2(j.x,0.)))
        +premul(texture(TEXTURE,UV+vec2(0.,j.y)))+premul(texture(TEXTURE,UV-vec2(0.,j.y))));
    k+=.07*(premul(texture(TEXTURE,UV+j))+premul(texture(TEXTURE,UV-j))
        +premul(texture(TEXTURE,UV+vec2(j.x,-j.y)))+premul(texture(TEXTURE,UV+vec2(-j.x,j.y))));
    COLOR=vec4(k.rgb/max(.0001,k.a),k.a)*tint;
}
