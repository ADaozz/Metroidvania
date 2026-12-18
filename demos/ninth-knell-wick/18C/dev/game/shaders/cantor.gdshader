shader_type canvas_item;
uniform float rank;
uniform float hurt;
uniform float wrath;
void fragment(){
    vec4 paint = texture(TEXTURE,UV);
    float g=dot(paint.rgb,vec3(.41,.44,.15));
    vec3 warm=mix(paint.rgb, mix(vec3(.038,.042,.1),vec3(1.,.83,.53),g),.32);
    if (rank>.5) warm=mix(vec3(.084,.05,.11),vec3(.77,.87,1.),g*1.34)+.22*(paint.rgb-g);
    if (rank>1.5) warm=mix(vec3(.06,.028,.11),vec3(1.,.86,.62),g*g*1.66)+.4*(paint.rgb-g);
    warm+=smoothstep(.32,.8,g)*wrath*vec3(.95,.039,.004);
    COLOR=vec4(mix(warm,vec3(1.,.85,.62),.59*hurt),paint.a);
}
