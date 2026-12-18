shader_type canvas_item;
uniform float attend=0.0;
uniform float warmth=0.0;
uniform float breath=0.0;
uniform float answer=0.0;
uniform float direction=-1.0;
uniform float greeting_weight=0.0;
uniform float greeting_turn=0.0;

void vertex() {
    vec2 p=VERTEX;
    // Local deform only: seated feet, hip and coat hem stay rooted in the cradle.
    float high=1.0-smoothstep(39.0,68.0,p.y);
    float head=(1.0-smoothstep(23.0,39.0,p.y))*smoothstep(14.0,26.0,p.x);
    float shoulder=smoothstep(26.0,38.0,p.y)*(1.0-smoothstep(41.0,64.0,p.y))*smoothstep(20.0,34.0,p.x);
    VERTEX.x+=attend*direction*(head*5.0+shoulder*2.8);
    VERTEX.y+=high*breath-head*(attend*5.6+warmth*1.5)+shoulder*attend*1.8;
    // True head silhouette turn about the neck, with the shoulder following
    // at lower gain. Leave wrists, seat contacts and lower body unaltered.
    vec2 neck=vec2(35.0,28.0);
    vec2 from_neck=p-neck;
    float turn=greeting_turn*greeting_weight;
    float c=cos(turn), s=sin(turn);
    vec2 posed=vec2(c*from_neck.x-s*from_neck.y,s*from_neck.x+c*from_neck.y);
    float skull=(1.0-smoothstep(22.0,36.0,p.y))*smoothstep(18.0,27.0,p.x);
    VERTEX+=skull*(posed-from_neck);
    VERTEX+=shoulder*vec2(turn*6.5,turn*4.5);
    // Rotate the forearm about the supported elbow. At rest, the hand drops
    // toward the near knee. The reply briefly extends beyond the coat edge.
    vec2 pivot=vec2(25.0,42.0);
    float forearm=(1.0-smoothstep(19.0,28.0,p.x))*smoothstep(16.0,24.0,p.y)*(1.0-smoothstep(43.0,51.0,p.y));
    float angle=mix(-.85,.29,answer);
    vec2 v=p-pivot;
    vec2 rotated=vec2(v.x*cos(angle)-v.y*sin(angle),v.x*sin(angle)+v.y*cos(angle));
    VERTEX+=forearm*(rotated-v+answer*vec2(-3.0,-1.0));
}

void fragment() {
    // A dim cool side on the exposed face before release; warm direction
    // comes from the existing lamp east of the stopped carrier only.
    vec4 base=COLOR;
    float top=1.0-smoothstep(.28,.79,UV.y);
    float face=top*smoothstep(.18,.55,1.0-UV.x);
    float east=top*smoothstep(.24,.84,UV.x);
    base.rgb*=vec3(1.04,1.06,1.09)+face*vec3(.09,.095,.10)+east*warmth*vec3(.24,.15,.05);
    COLOR=base;
}
