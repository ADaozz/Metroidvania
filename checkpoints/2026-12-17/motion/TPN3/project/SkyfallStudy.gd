extends RefCounted
## Small airborne pose study from reference F732/F764/F789, not a full combo.
## Physics is continuously inherited. A separate state follows ground contact.
const LENGTH=48
const R=PI/180.
const UP=[
 [0,1,3,10,-4,1,-4,115,58,94,78,-.02],
 [4,-4,4,-8,3,-1,4,120,41,112,70,-.06],
 [7,-5,3,-12,4,-2,6,122,34,119,67,-.07],
 [9,-1,5,2,-2,2,-1,125,41,106,72,.01],
 [11,2,6,9,-4,3,-4,129,51,96,81,.03],
 [13,7,9,19,-6,4,-10,141,66,81,91,.08],
 [18,8,10,25,-8,5,-12,146,84,76,93,.09],
 [30,7,10,23,-6,4,-11,141,86,82,91,.08],
 [48,1,3,4,-2,1,-2,116,61,100,81,0.]]
const DOWN=[
 [0,8,10,25,-6,4,-10,145,83,77,89,.09],
 [3,10,17,29,-7,5,-12,141,92,74,91,.10],
 [6,10,19,27,-5,4,-12,134,96,80,94,.09],
 [10,6,12,19,-4,3,-8,129,84,87,89,.06],
 [14,3,7,11,-3,2,-4,123,75,95,84,.03],
 [19,1,3,4,-2,1,-2,116,61,100,81,0.]]
const ARC=[[0,158,.92,180],[4,132,.81,180],[6,122,.76,180],
 [7,147,.68,180],[8,182,.61,180],[9,221,.72,180],[10,225,.81,180],[11,250,.68,180],
 [13,241,.70,180],[16,235,.71,180],[19,225,.79,180],
 [30,220,.90,180],[48,220,.90,180]]
static func allowed(p) -> bool:
    return p.state in ["air","spirit_lift"] and p.carrying and p.y<-62. and p.drop<365. and p.age>=14
static func begin(p) -> void:
    p.sky_v=p.drop
    p.sky_air_y=p.y
    p.sky_landed=-1
    p.sky_world_x=p.x
    p.sky_stride=p.air_speed
static func pose(p,t:float) -> void:
    p.ready_pose()
    var airborne:bool=p.sky_landed<0
    if airborne:
        p.x=clampf(p.x+p.sky_stride,205.,1075.)
        p.sky_stride=move_toward(p.sky_stride,0.,.09+smoothstep(4.,14.,t)*.18)
        p.sky_v+=25.+31.*smoothstep(5.,12.,t)
        p.sky_air_y=minf(0.,p.sky_air_y+p.sky_v/60.)
        if p.sky_air_y>=0.:
            p.sky_landed=int(t)
            p.sky_v=0.
            p.sky_stride=0.
            p.sky_world_x=p.x
    p.y=p.sky_air_y
    p.drop=p.sky_v
    var landed:bool=p.sky_landed>=0
    var u:float=t-float(p.sky_landed) if landed else 0.
    var a:Array=p.curve(UP,t) if not landed else p.curve(DOWN,u)
    var w:Array=p.curve(ARC,t)
    p.body(a);p.main=p.vec(a,7);p.alt=p.vec(a,9);p.width=a[11]
    p.angle=w[1];p.project=w[2];p.edge=w[3]
    p.useA=1.;p.sword_brace=smoothstep(1.,6.,t)*(1.-smoothstep(2.,7.,u))
    p.useB=lerpf(.89,1.,p.sword_brace)
    if not landed:
        var near=smoothstep(-39.,0.,p.y)
        var trail:Array=p.curve([[0,59.,132.,.21],[4,53.,127.,.28],[8,51.,130.,.39],
            [12,50.,125.,.41],[16,49.,125.,.29],[20,58.,135.,.13],[25,67.,141.,0.]],t)
        var lead:Array=p.curve([[0,111.,107.,.13],[5,112.,101.,.11],[9,121.,108.,.04],
            [13,124.,114.,-.04],[16,122.,123.,.02],[20,113.,138.,.03],[25,111.,141.,0.]],t)
        p.rear=p.vec(trail,1).lerp(Vector2(67.,141.),near)
        p.front=p.vec(lead,1).lerp(Vector2(111.,141.),near)
        # The front ankle prepares for the floor before the rear leg. The
        # pelvis and near clavicle start transfer while the blade is still
        # supported overhead; preserve A/B catching geometry at landing.
        var in_air=smoothstep(2.,5.,t)*(1.-smoothstep(8.,11.,t))
        p.hips+=Vector2(-4.,2.)*in_air
        p.pitch-=deg_to_rad(9.)*in_air;p.look=-.5*p.pitch
        p.coil-=5.*in_air
        p.width-=.12*in_air
        p.collar+=Vector2(4.,-2.)*in_air
        p.rear+=Vector2(-10.,-3.)*in_air
        p.front+=Vector2(9.,16.)*in_air
        p.attack_lumbar=maxf(p.attack_lumbar,.73*in_air)
        # Finish wrist articulation through the descent before the
        # existing ground load; no halt and second stab after contact.
        var descend=smoothstep(5.,10.,t)
        p.main=p.main.lerp(Vector2(141.,68.),descend)
        p.alt=p.alt.lerp(Vector2(75.,85.),descend)
        p.rear_roll=lerpf(trail[3],0.,near)
        p.front_roll=lerpf(lead[3],0.,near)
        p.near_contact=""
        p.grounded=false
        p.load=.19
        if t<6.:p.transition(smoothstep(0.,6.,t))
        p.swing=0
        var cap=155.-p.y-p.main.y
        var down_angle=asin(clampf(cap/maxf(1.,111.*p.project),.22,.94))
        if p.angle>180.:p.angle=minf(p.angle,180.+rad_to_deg(down_angle))
        p.impulse=clampf(p.sky_v/680.,-.37,1.19)
    else:
        p.near_contact="AB";p.grounded=true;p.load=lerpf(.19,.93,smoothstep(0.,3.,u))
        var release=smoothstep(0.,19.,u)
        var receive:Array=p.curve([[0.,218.,.79],[1.,213.,.88],[3.,202.,.98],[5.,198.,.98],
            [8.,184.,.94],[19.,162.,.97]],u)
        p.angle=receive[1];p.project=receive[2]
        p.swing=9 if u>=2. and u<=6. else 0
        p.impulse=-.98*exp(-u*.22)
        if u==0.:p.sound_ids.append("land")
    p.ground_role="drop" if not landed else "receive"
    p.travel_proof={"path":"skyfall","y":p.y,"x":p.x,"local_t":int(t),"floor_age":p.sky_landed}
