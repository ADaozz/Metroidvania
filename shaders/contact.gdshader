shader_type canvas_item;
render_mode unshaded;
varying vec4 tone;
void vertex(){tone=COLOR;}
void fragment(){
    COLOR=vec4(tone.rgb,texture(TEXTURE,UV).r*tone.a);
}
