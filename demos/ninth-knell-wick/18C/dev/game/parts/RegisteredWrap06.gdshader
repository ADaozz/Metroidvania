shader_type canvas_item;
uniform sampler2D ridge : filter_nearest;
uniform sampler2D sweep : filter_nearest;
uniform sampler2D closed0 : filter_nearest;
uniform float side_amount;
uniform float back_amount;
uniform bool active_wrap=false;
varying vec4 tint;
void vertex(){tint=COLOR;}
vec4 assoc(vec4 c){return vec4(c.rgb*c.a,c.a);}
void fragment(){
    if (active_wrap) {
        vec4 a=assoc(texture(ridge,UV));
        vec4 b=assoc(texture(sweep,UV));
        vec4 c=assoc(texture(closed0,UV));
        vec4 k=mix(mix(a,c,back_amount),b,side_amount);
        // Preserve the pixels at the grip and avoid a pale ghost edge.
        COLOR=vec4(k.rgb/max(.001,k.a),smoothstep(.46,.74,k.a))*tint;
    }
}
