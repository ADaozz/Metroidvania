extends RefCounted
## A test of leg-driven jump takeoff. It intentionally does not replace
## approved Space/R9e or A6. Velocities are measured from the planted push.
const PD=preload("res://SupportImpulse.gd")
const RUN=preload("res://RunCycle.gd")
const A=Vector2(67.,141.)
const B=Vector2(111.,141.)
const LENGTH=74
const RELEASE=8
const GRAVITY=.43
static func begin(p):
    var a:Vector2=p.previous.rear
    var b:Vector2=p.previous.front
    var ra:float=p.previous.rear_roll
    var rb:float=p.previous.front_roll
    var hi:Vector2=p.previous.hips
    var tilt:float=p.previous.tilt
    var pin_a:float=p.x+float(p.facing)*(a.x+PD.marker("A",ra,"toe").x-90.)
    var pin_b:float=p.x+float(p.facing)*(b.x+PD.marker("B",rb,"heel").x-90.)
    p.leg_launch={"pin_a":pin_a,"pin_b":pin_b,"a_start":PD.angles("A",hi,tilt,a,ra),
        "sword_handover":p.state=="spirit_lift","enter_pose":p.previous.duplicate(true),"base_root":p.x,"last_hip_y":hi.y,"last_root":p.x,"last_vy":0.,"last_vx":0.,
        "y":0.,"vy":0.,"vx":0.,"air_at":-1,"floor_at":-1,"last_pose":[], "b_start":b}
static func toe_pose(p,t:float) -> Dictionary:
    var m:Dictionary=p.leg_launch
    # t5-6 compression with both marks still fixed; t7/8 the thigh
    # extends first, with the boot rolling onto the same physical toe.
    var table=[[0]+m.a_start,[3,-1.,2.,82.,136.,0.],
        [5,-2.,5.,75.,151.,1.],[6,-1.,4.,74.,151.,4.],
        [7,1.,3.,75.,140.,9.],[8,0.,0.,93.,122.,14.]]
    if m.sword_handover:
        table[4]=[7,.7,2.7,77.,138.3,9.]
        table[5]=[8,0.,0.,93.74,120.,14.]
    var a:Array=p.curve(table,t)
    var q=PD.hold_root(p,"A",m.pin_a,m.base_root,a.slice(1),"toe")
    return PD.projected(p,"A",m.pin_a,q,"toe")
static func body(p,t:float,air:bool):
    if p.carrying:p.ready_pose()
    var f=sin(PI*clampf(t/11.,0.,1.))
    var load_lean:float=float(p.curve([[0,0.],[3,15.],[6,25.],[7,21.],[8,5.],[13,6.],[20,4.],[27,0.]],t)[1])
    p.pitch=deg_to_rad(load_lean)
    p.attack_lumbar=.78*smoothstep(1.,5.,t)*(1.-smoothstep(7.,9.,t))
    if p.leg_launch.sword_handover:
        var q:Dictionary=p.leg_launch.enter_pose
        var b=smoothstep(0.,7.,t)
        p.pitch=lerpf(float(q.pitch),p.pitch,b)
        p.main=Vector2(q.main).lerp(p.main,b);p.alt=Vector2(q.alt).lerp(p.alt,b)
        p.angle=rad_to_deg(lerp_angle(deg_to_rad(float(q.angle)),deg_to_rad(p.angle),b))
        p.project=lerpf(float(q.project),p.project,b)
    p.look=-p.pitch*.48
    if not p.carrying:
        p.main=Vector2(70.,85.).lerp(Vector2(97.,65.),f)
        p.alt=Vector2(111.,85.).lerp(Vector2(97.,78.),f)
        p.useA=.71*f;p.useB=.71*f
    p.load=1. if not air else .39
    p.ground_role="ground_load" if not air and t<=6. else "push_off" if not air else "ballistic"
# Spirit-lift only. Closed attack profile starts after the same physical
# A toe release, so it does not change Space, map movement, or launch COM.
const SPIRIT_RISE=[
    [9.,162.,.97,116.,61.,100.,81.,5.],
    [12.,151.,.93,124.,57.,93.,81.,8.],
    [16.,129.,.90,136.,48.,83.,81.,3.],
    [19.,111.,.88,137.,39.,79.,83.,-6.],
    [23.,102.,.91,132.,35.,83.,85.,-8.],
    [27.,100.,.95,128.,35.,90.,88.,-6.],
    [31.,105.,.94,132.,41.,92.,87.,-3.],
    [37.,137.,.89,137.,58.,85.,86.,3.],
    [46.,163.,.97,118.,66.,100.,84.,6.]]
static func spirit_ascent(p,t:float,near:float):
    var pose:Array=p.curve(SPIRIT_RISE,t)
    var w=smoothstep(9.,13.,t)*(1.-near)
    p.main=p.main.lerp(p.vec(pose,3),w);p.alt=p.alt.lerp(p.vec(pose,5),w)
    p.angle=lerpf(p.angle,pose[1],w);p.project=lerpf(p.project,pose[2],w)
    p.pitch=lerpf(p.pitch,deg_to_rad(pose[7]),w);p.look=-p.pitch*.48
    p.useA=maxf(p.useA,w);p.useB=maxf(p.useB,.92*w)
    # F729–740 in the 3D source: a long trailing leg and a much
    # earlier folded free knee; at F741–753 they pass through very
    # different shapes as the pelvis turns over, not a parked hurdler.
    # Pose roots are relative to the existing ballistic movement.
    var gait:Array=p.curve([[9.,59.,130.,116.,116.,-1.,1.,-1.,0.,0.],
        [12.,53.,143.,114.,97.,-3.,2.,-10.,-4.,.25],
        [16.,58.,148.,122.,98.,-4.,1.,-15.,-6.,.58],
        [19.,68.,148.,127.,106.,-2.,-1.,-11.,-3.,.68],
        [22.,72.,142.,132.,118.,3.,-1.,-3.,2.,.68],
        [25.,63.,131.,132.,127.,5.,1.,8.,6.,.55],
        [28.,57.,124.,126.,127.,3.,0.,12.,7.,.43],
        [33.,58.,122.,118.,124.,1.,0.,6.,3.,.20],
        [40.,64.,131.,118.,129.,0.,0.,0.,0.,0.]],t)
    p.rear=p.rear.lerp(p.vec(gait,1),w)
    p.front=p.front.lerp(p.vec(gait,3),w)
    p.hips+=p.vec(gait,5)*w
    p.tilt=lerpf(p.tilt,deg_to_rad(gait[7]),w)
    p.coil+=float(gait[8])*w
    p.attack_lumbar=maxf(p.attack_lumbar,float(gait[9])*w)
    p.width-=.14*w*smoothstep(10.,16.,t)*(1.-smoothstep(24.,30.,t))
    p.rear_roll=lerpf(p.rear_roll,lerpf(.18,-.05,smoothstep(18.,25.,t)),w)
static func pose(p,t:float):
    var m:Dictionary=p.leg_launch
    body(p,t,t>RELEASE)
    if t<=RELEASE:
        var d=toe_pose(p,t)
        p.x=d.root;p.y=0.;p.hips=d.hips;p.tilt=d.tilt
        p.rear=d.ankle;p.rear_roll=d.roll
        var b_mode="toe" if m.sword_handover and t>=7. else "heel"
        var b_roll=.14*smoothstep(6.,8.,t) if b_mode=="toe" else 0.
        # The free knee winds up while the back toe still drives. Hold
        # the front shoe's original toe on the floor as its heel lifts.
        # Ordinary jump/Space and leg-launch control tests keep their sole.
        var b_pin:float=float(m.pin_b)+(11.*p.facing if b_mode=="toe" else 0.)
        var b=RUN.stance(p,Vector2(90.+p.facing*(b_pin-p.x)+(-10. if b_mode=="toe" else 1.),141.),b_roll,"B",b_mode)
        p.front=b.goal;p.front_roll=b_roll
        p.near_contact="AB"
        p.run_trace["A"]=["toe",[d.world_pin,616.-d.sole_offset],d.sole_offset]
        p.run_trace["B"]=[b_mode,b.pin,b.sole_offset]
        if m.sword_handover:
            var deliver=smoothstep(4.,7.,t)
            p.collar+=Vector2(-3.,4.)*deliver
            p.coil-=4.*deliver
            p.main+=Vector2(1.,5.)*deliver
            m.last_front=[b.goal,b_roll]
        p.run_trace["push_authority"]=true
        m.last_vy=p.hips.y-float(m.last_hip_y) if t>0. else 0.
        m.last_vx=p.x-float(m.last_root) if t>0. else 0.
        m.last_pose=[d.ankle,d.roll,d.hips,d.tilt]
        m.last_hip_y=p.hips.y
        m.last_root=p.x
        p.travel_proof={"path":"leg_launch", "stage":p.ground_role,"press_x":p.x,
            "pin":d.world_pin,"femur":rad_to_deg(d.upper),"tibia":rad_to_deg(d.lower),
            "hip_y":p.hips.y,"vy_evidence":m.last_vy,"vx_evidence":m.last_vx}
        return
    if m.air_at<0:
        m.air_at=int(t)
        # Measured 2D participating-body COM, from the actual preceding
        # loaded/extension solve. No preset upward launch speed.
        m.vy=clampf(float(m.get("com_delta_y",m.last_vy)),-11.5,0.)
        m.release_com=m.vy
        m.vx=float(m.last_vx)
        p.sound_ids.append("jump")
    if m.floor_at<0:
        p.x=clampf(p.x+float(m.vx),205.,1075.)
        m.y=minf(0.,float(m.y)+float(m.vy))
        m.vy=float(m.vy)+GRAVITY
        if m.y>=0.:
            m.floor_at=int(t)
            m.impact_vy=m.vy
            m.vx=0.;m.vy=0.
            p.sound_ids.append("land")
    p.y=m.y
    p.air_speed=m.vx
    p.drop=float(m.vy)*60.
    if m.floor_at<0:
        var f=smoothstep(1.,8.,t-RELEASE)
        var anchor=m.last_pose
        p.hips=anchor[2].lerp(Vector2(3.,4.),f)
        p.tilt=lerpf(anchor[3],-.049,f)
        p.rear=anchor[0].lerp(Vector2(54.,123.),f)
        p.rear_roll=lerpf(anchor[1],.36,f)
        p.front=B.lerp(Vector2(117.,112.),f)
        p.front_roll=lerpf(0.,.14,f)
        if m.sword_handover:
            var from:Vector2=m.get("last_front",[B,0.])[0]
            var inherited:float=m.get("last_front",[B,0.])[1]
            var rise=smoothstep(8.,12.,t)
            p.front=from.lerp(Vector2(119.,104.),rise)
            p.front_roll=lerpf(inherited,.17,rise)
        var near=smoothstep(-38.,0.,p.y) if float(m.vy)>0. else 0.
        p.rear=p.rear.lerp(A,near);p.front=p.front.lerp(B,near)
        p.rear_roll=lerpf(p.rear_roll,0.,near);p.front_roll=lerpf(p.front_roll,0.,near)
        if m.sword_handover:spirit_ascent(p,t,near)
        p.near_contact="";p.grounded=false
    else:
        var u=t-float(m.floor_at)
        var absorb=sin(PI*smoothstep(-1.,11.,u))
        var weight=minf(14.,absf(float(m.get("impact_vy",0.)))*1.25)
        p.hips=Vector2(2.,weight)*absorb
        p.pitch=deg_to_rad(13.)*absorb;p.look=-.5*p.pitch
        p.rear=A;p.front=B
        p.near_contact="AB";p.grounded=true;p.ground_role="landing_load"
        p.load=lerpf(.41,1.,smoothstep(0.,3.,u))
    p.travel_proof={"path":"leg_launch","stage":p.ground_role,"y":p.y,"vy":m.vy,"vx":m.vx,
        "launch_at":m.air_at,"landed_at":m.floor_at,"actual_release_vy":m.release_com,"anchor_hip_release_vy":m.last_vy}
