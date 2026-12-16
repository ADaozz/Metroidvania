shader_type canvas_item;
render_mode unshaded;
uniform float strength = .27;
uniform float penumbra = 3.;
varying vec2 masonry;
uniform vec2 occupied_x=vec2(425.,1538.);
void vertex(){masonry=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
void fragment(){
    // Soft contact cast from the opaque silhouette of the actual piece.
    // Adjacent transparent texels do not cast; depth sets spread and offset.
    vec2 j=penumbra*TEXTURE_PIXEL_SIZE;
    float c=texture(TEXTURE,UV).a*.24;
    c+=(texture(TEXTURE,UV+vec2(j.x,0.)).a+texture(TEXTURE,UV-vec2(j.x,0.)).a
       +texture(TEXTURE,UV+vec2(0.,j.y)).a+texture(TEXTURE,UV-vec2(0.,j.y)).a)*.12;
    c+=(texture(TEXTURE,UV+j).a+texture(TEXTURE,UV-j).a
       +texture(TEXTURE,UV+vec2(j.x,-j.y)).a+texture(TEXTURE,UV+vec2(-j.x,j.y)).a)*.07;
    float wall=smoothstep(occupied_x.x,occupied_x.x+4.,masonry.x)
              *(1.-smoothstep(occupied_x.y-4.,occupied_x.y,masonry.x));
    wall*=1.-smoothstep(604.,614.,masonry.y);
    COLOR=vec4(.031,.031,.057,strength*c*wall);
}
