shader_type canvas_item;
uniform bool cut_mouth=true;
uniform bool cross_section=false;
varying vec2 world_px;
void vertex(){
  world_px=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
}
void fragment(){
  // Cut only the foreground skirt of the through-aisle at its actual opening;
  // the original upper route continues on the rear bridge.
  if(cut_mouth && world_px.x>5958. && world_px.x<6064. && world_px.y>542.) discard;
  // Above the descending walk this is the floor deck itself, not a hanging wall.
  if(cross_section && world_px.x>5930. && world_px.x<6581. && world_px.y>579.) discard;
}
