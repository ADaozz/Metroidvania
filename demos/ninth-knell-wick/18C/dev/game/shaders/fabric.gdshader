shader_type canvas_item;
// Palette replacement affects the layered costumes only. Camera, stone,
// skin and highlights run on separate paths. UVs stay on the pixel grid.
uniform sampler2D dyes : filter_nearest,repeat_disable;
uniform sampler2D eyelid : filter_nearest,repeat_disable;
uniform bool eyes_closed = false;
uniform sampler2D weather : filter_nearest,repeat_disable;
uniform sampler2D front_image : filter_nearest,repeat_disable;
uniform bool has_volume = false;
uniform bool use_self_shade = true;
uniform bool use_silk = true;
uniform bool clip_mount = false;
uniform bool roll_active=false;
// Two complementary depth passes, same rigid transform and texture UV.
uniform int item_depth_pass=0;
uniform vec3 item_depth=vec3(0.);
uniform vec2 profile[160];
uniform float rail_cos=1.;
uniform float roll_hand=1.;
uniform bool clip_hem = false;
uniform bool proof_waist_off = false;
uniform float gate_u = 0.;
uniform vec2 origin_uv = vec2(0.);
uniform vec2 axis_u = vec2(0.);
uniform vec2 axis_v = vec2(0.);
uniform vec4 uv_bounds = vec4(0.);
varying float exposure;
varying float leather;
varying float cloth_depth;
uniform int scheme : hint_range(1,7) = 1;
uniform int kind = 0;
uniform float beat = 0.0;
uniform float breathing = 0.;
uniform bool is_chain = false;
uniform vec4 loose_ends = vec4(0.);
uniform vec4 detail = vec4(0.);
uniform vec4 fixed_palms = vec4(0.);
uniform vec2 waist = vec2(0.);
uniform float toe_lock = 0.0;
uniform vec4 contact_pose=vec4(0.);
uniform vec2 contact_x=vec2(0.);
uniform vec4 cel_box = vec4(0.);
uniform vec4 drape = vec4(0.);
uniform vec2 crown = vec2(0.);
uniform bool use_normals = true;
varying vec4 tint;
varying float hosiery;
varying float metalness;
uniform bool use_specular = true;
float peak(vec3 v){return max(v.r,max(v.g,v.b));}
void vertex(){tint=COLOR;}
vec3 cloth(vec3 x,vec3 ink){
    if(ink.g>.5 && ink.b>.5)return x;
    if(kind==5 || scheme==1 || (kind==4 && ink.b<.5))return x;
    float v=dot(x,vec3(.26,.59,.15));
    vec3 w=vec3(.18,.09,.24);
    vec3 h=vec3(.8,.59,.94);
    vec3 metal=vec3(.97,.80,.46);
    if(scheme==2){w=vec3(.24,.012,.039);h=vec3(.80,.155,.165);}
    if(scheme==3){w=vec3(.10,.082,.12);h=vec3(.99,.98,.89);metal=vec3(1.,.84,.51);}
    if(scheme==4){w=vec3(.04,.13,.28);h=vec3(.51,.75,1.);metal=vec3(.77,.86,.95);}
    if(scheme==5){w=vec3(.029,.18,.13);h=vec3(.44,.78,.52);metal=vec3(.87,.53,.27);}
    if(scheme==6){w=vec3(.23,.053,.078);h=vec3(.73,.31,.28);metal=vec3(.89,.69,.41);}
    if(scheme==7){w=vec3(.067,.075,.095);h=vec3(.44,.47,.55);metal=vec3(.77,.85,.95);}
    if(ink.g>.5)return mix(x,vec3(1.,.98,.93)*v,scheme==2?.24:.11);
    if(ink.b>.5)return mix(x,metal*v*1.14,.63);
    if(ink.r>.5){
        float b=clamp(v*1.41+.04,0.,1.);
        vec3 dye=mix(w,h,pow(b,1.19));
        float cut=smoothstep(.012,.14,v);
        dye*=cut;
        if(kind==2 && scheme==2 && v>.38)dye=mix(dye,vec3(.96,.92,.82),smoothstep(.38,.59,v));
        if(scheme==3 && kind!=3)dye=mix(dye,h,.42*smoothstep(.09,.27,v));
        if(kind==3 && v<.17)dye*=.69;
        return mix(x,dye,.93);
    }
    if(scheme==7)return mix(x,vec3(.82,.85,.94)*v,.74);
    return x;
}
void fragment(){
    vec2 p=UV;
    bool empty_slice=false;
    if(item_depth_pass!=0){
        float d=mix(item_depth.x,item_depth.y,clamp((116.-UV.x/TEXTURE_PIXEL_SIZE.x)/111.,0.,1.));
        if((d<=item_depth.z)!=(item_depth_pass>0))discard;
    }
    if(roll_active){
        // For each measured source slice, project an elliptical section.
        // The narrow glazed rail rolls out of view around a standing rim.
        // A finite side remains visible at 90 degrees; a reflected profile
        // can never pop into existence via a signed Sprite2D.scale.
        vec2 px=p/TEXTURE_PIXEL_SIZE;
        vec2 slice=profile[int(clamp(floor(px.x),0.,159.))];
        float axial=rail_cos;
        float sine=sqrt(max(0.,1.-axial*axial));
        float side=mix(.39,.61,smoothstep(92.,100.,px.x));
        side=mix(side,.91,smoothstep(111.,116.,px.x));
        float breadth=sqrt(axial*axial+sine*sine*side*side);
        float delta=px.y-(14.+(slice.x-14.)*axial);
        float span=max(.6,slice.y*breadth);
        float t=delta/span;
        empty_slice=abs(t)>1.001 || slice.y<.2;
        float rim=sqrt(max(0.,1.-t*t));
        float original=(t*axial+rim*side*sine*roll_hand)/breadth;
        p.y=(slice.x+clamp(original,-.999,.999)*slice.y)*TEXTURE_PIXEL_SIZE.y;
    }
    if(kind>=1 && kind<=5){
        // Each idle layer shares a single chest displacement, never a
        // free-running sway. Only the unsewn tips receive the second mass.
        vec2 movement=vec2(0.,breathing*smoothstep(.15,.58,1.-p.y));
        if(kind==2 || kind==5){
            float back=1.-smoothstep(.285,.465,p.x);
            float bend=back*smoothstep(.13,kind==2?.78:.395,p.y);
            vec2 root=kind==2?drape.zw:drape.xy;
            vec2 extremity=kind==2?loose_ends.zw:loose_ends.xy;
            movement+=bend*mix(root,extremity,smoothstep(.32,.90,bend));
        }else if(kind==1){
            // A fitted panel has one pixel of vertical give. The seam at
            // the collar/belt, face, hands and the leg panels stay fixed.
            vec2 xy=p/TEXTURE_PIXEL_SIZE;
            float inset=smoothstep(91.,98.,xy.x)*(1.-smoothstep(107.,114.,xy.x));
            float chest=smoothstep(42.,51.,xy.y)*(1.-smoothstep(54.,63.,xy.y));
            movement.y+=detail.y*inset*chest;
            float loop=smoothstep(70.,77.,xy.y)*(1.-smoothstep(80.,85.,xy.y));
            movement.x+=detail.z*loop*smoothstep(85.,94.,xy.x)*(1.-smoothstep(100.,107.,xy.x))*.60;
        }else if(is_chain){
            movement+=smoothstep(.27,.33,p.y)*detail.zw*.74;
        }else if(kind==4){
            movement.y+=smoothstep(.25,.34,p.y)*detail.y*.72;
        }
        p+=round(movement)*TEXTURE_PIXEL_SIZE;
    }else if(cel_box.z>0.0){
        // Registered upstream coordinates, all in the actual key's grid.
        // The shoulder drives the loose folds. Neither hand can be moved
        // by a costume dynamic, even when a fist lies behind the temple.
        vec2 px=p/TEXTURE_PIXEL_SIZE-cel_box.xy;
        vec2 rel=vec2(px.x-cel_box.z*.5,cel_box.w-px.y);
        float behind=crown.x-rel.x;
        float hair=smoothstep(crown.y-31.,crown.y-4.,rel.y);
        float flex=smoothstep(33.,78.,behind)*smoothstep(16.,63.,rel.y);
        float end_w=mix(smoothstep(47.,83.,behind),smoothstep(42.,76.,behind),hair);
        vec2 length0=mix(drape.zw,drape.xy,hair);
        vec2 length1=mix(loose_ends.zw,loose_ends.xy,hair);
        float clearance=min(distance(rel,fixed_palms.xy),distance(rel,fixed_palms.zw));
        vec2 offset=flex*mix(length0,length1,end_w);
        vec2 bodice=mix(waist,crown,.56)+vec2(3.,-2.);
        float centre=1.-smoothstep(.26,1.,length((rel-bodice)/vec2(14.,12.)));
        float belt=1.-smoothstep(.19,1.,length((rel-waist-vec2(2.,3.))/vec2(13.,7.)));
        offset.y+=centre*detail.y;
        offset.x+=belt*detail.z*.64;
        offset=round(offset*smoothstep(10.,19.,clearance));
        vec2 q=(cel_box.xy+clamp(px+offset,vec2(.5),cel_box.zw-.5))*TEXTURE_PIXEL_SIZE;
        vec4 a0=texture(dyes,p);
        vec4 a1=texture(dyes,q);
        float silk=max(min(a0.g,a0.b),min(a1.g,a1.b));
        if(silk<.5)p=q;
        if(rel.y<49. && contact_x.y>.5){
            float step_region=smoothstep((contact_x.x+contact_x.y)*.5-5.,(contact_x.x+contact_x.y)*.5+5.,rel.x);
            vec2 seat=mix(contact_pose.xy,contact_pose.zw,step_region);
            float toe=1.-smoothstep(9.,48.,rel.y);
            float near_boot=1.-smoothstep(27.,44.,abs(rel.x-mix(contact_x.x,contact_x.y,step_region)));
            vec2 shift=round(seat*toe*near_boot*smoothstep(8.,16.,clearance));
            vec2 raw=p/TEXTURE_PIXEL_SIZE+vec2(-shift.x,shift.y);
            // Below a genuinely lifted heel means empty space, not the
            // repeated last pixel of its atlas cell. There is no shadow
            // under that foot. Knee, planted shin and both palms are fixed.
            if(raw.y>=cel_box.y+cel_box.w)empty_slice=true;
            p=clamp(raw,cel_box.xy+.5,cel_box.xy+cel_box.zw-.5)*TEXTURE_PIXEL_SIZE;
        }
        if(abs(toe_lock)>.5 && rel.y<40.){
            float correction=round(toe_lock*(1.-smoothstep(8.,40.,rel.y)));
            p.x=clamp(p.x-correction*TEXTURE_PIXEL_SIZE.x,
                (cel_box.x+.5)*TEXTURE_PIXEL_SIZE.x,(cel_box.x+cel_box.z-.5)*TEXTURE_PIXEL_SIZE.x);
        }
    }
    vec4 a=(kind==1&&eyes_closed)?texture(eyelid,p):texture(TEXTURE,p);
    if(empty_slice||p.x<gate_u||p.y<0.0||p.x>1.0||p.y>1.0)a.a=0.;
    if(kind==1 && texture(front_image,p).r>.5)a.a=0.;
    if(proof_waist_off)a.a=0.;
    if(clip_mount || clip_hem){
        vec2 target=origin_uv+axis_u*UV.x+axis_v*UV.y;
        if(target.x>=uv_bounds.x&&target.y>=uv_bounds.y&&target.x<uv_bounds.z&&target.y<uv_bounds.w){
            vec4 block=texture(front_image,target);
            if(block.a>.5&&block.b>.5&&(clip_mount||block.g>.5))a.a=0.;
        }
    }
    vec3 ink=texture(dyes,p).rgb;
    vec3 depth=vec3(1.);
    if(has_volume && use_self_shade)depth=texture(weather,p).rgb;
    exposure=depth.g;
    cloth_depth=depth.r;
    leather=(1.-step(.5,max(max(ink.r,ink.g),ink.b)))*step(.001,a.a);
    vec3 base=cloth(a.rgb,ink);
    hosiery=step(.5,ink.g)*step(.5,ink.b);
    metalness=step(.5,ink.b)*(1.-hosiery);
    if(kind==6 && ink.r>.5 && !roll_active){
        float glint=smoothstep(.80,.997,cos(p.x*5.3-beat*4.2));
        base+=max(base,vec3(.19,.11,.18))*(.03+.19*glint);
    }
    // An occluded face keeps some cool sky fill. The underside of the
    // mantle and the undersides of layers do not share the exposed gain.
    float floor_gain=(kind==6?.91:.857)*mix(.30,1.,cloth_depth);
    vec3 ambient=vec3(.96,.98,1.0)*floor_gain;
    vec3 lit=base*ambient*tint.rgb;
    // Guard against clipping when an animation adds a brief impact tint.
    float top=peak(lit);
    float roll=min(.76,top)+.15*(1.-exp(-max(0.,top-.76)/.15));
    COLOR=vec4(lit*(roll/max(.0001,top)),a.a*tint.a);
    vec3 mapped=use_normals?texture(NORMAL_TEXTURE,p).rgb:vec3(.5,.5,1.);
    if(roll_active)mapped.y=.5+(mapped.y-.5)*rail_cos;
    NORMAL_MAP=mapped;
}

void light(){
    vec3 n=normalize(NORMAL);
    vec3 l=normalize(LIGHT_DIRECTION);
    float nl=dot(n,l);
    // The external blue sources illuminate the back of this plane. The
    // near side sees a reduced scattered fill and just the normals angled
    // towards that side. No neighbouring alpha, distance field or outline.
    float outside=smoothstep(.018,.104,LIGHT_COLOR.b-LIGHT_COLOR.r);
    float face=max(0.,nl);
    float raking=max(0.,dot(n,vec3(l.xy,-abs(l.z)*.48)));
    float high=smoothstep(-.20,.69,-l.y);
    float block=mix(1.,exposure,.51+.49*high);
    float coverage=mix(.081+.97*face,.13+.18*face+.95*raking,outside);
    float reflected=0.;
    if(use_specular){
        vec3 h=normalize(l+vec3(0.,0.,1.));
        float v=max(0.,dot(n,h));
        // Low, broad, anisotropic silk. Projected transverse curvature
        // comes from the individually measured upper/lower leg segments.
        // The cross-section changes with the lamp, not the blade effect.
        float satin=pow(v,9.5)*(.62+.38*sqrt(max(0.,1.-n.z*n.z)));
        float sheen=(use_silk?.205:0.)*hosiery*satin;
        float hard=.215*metalness*pow(v,39.);
        float wax=.046*leather*pow(v,23.);
        reflected=(sheen+hard+wax)*sqrt(face);
    }
    vec3 signal=LIGHT_COLOR.rgb*LIGHT_ENERGY*(COLOR.rgb*coverage+reflected)*block;
    float free=max(.02,.955-peak(COLOR.rgb));
    float s=peak(signal);
    vec3 response=signal*(free/(free+s*1.20));
    LIGHT=vec4(response,LIGHT_COLOR.a);
}
