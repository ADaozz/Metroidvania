extends RefCounted
## P4 reconstruction: MH08 leg-driven three bands on the existing W01.
const PD=preload("res://SupportImpulse.gd")
const RUN=preload("res://RunCycle.gd")
const LENGTH=65
const CUTS=[[0,0],[12,13],[17,0],[27,14],[32,0],[43,15],[48,0]]
const A=Vector2(67.,141.)
const B=Vector2(111.,141.)
const SHAPE=[
 [0,159,.95,120,66,102,80,10.,0.],[5,213,.76,103,84,78,86,26.,-.09],
 [9,231,.75,111,88,79,82,31.,-.10],[11,221,.85,119,81,81,86,22.,.03],
 [13,190,.99,124,69,77,83,8.,.15],[15,148,.98,124,60,72,83,-11.,.10],
 [18,118,.80,124,52,92,73,-13.,-.04],[22,128,.71,114,73,100,74,14.,-.12],
 [25,188,.86,118,81,91,87,23.,-.04],[27,196,1.,143,79,75,88,8.,.05],
 [29,126,.98,129,53,69,86,-8.,.04],[31,73,.91,119,32,75,83,-15.,-.05],
 [33,71,.87,111,35,83,83,-12.,-.11],[35,103,.85,111,46,85,90,2.,-.16],
 [37,143,.82,113,75,80,94,29.,-.18],[39,181,.75,119,83,72,91,37.,-.14],
 [41,172,.87,126,77,74,88,34.,-.04],[43,159,.97,133,63,77,83,20.,.13],
 [45,199,1.,139,73,75,83,15.,.20],[47,200,.98,124,74,75,84,0.,.13],
 [51,188,.91,129,70,88,79,3.,.06],[58,153,.97,122,60,95,81,4.,.03],
 [65,162,.97,116,61,100,81,4.,0.]]
static func pose_state(p) -> Dictionary:
    return {"hips":p.hips,"tilt":p.tilt,"A":p.rear,"B":p.front,"ra":p.rear_roll,"rb":p.front_roll}
static func start_phase(p,k:String,old:Dictionary,band:int)->Dictionary:
    var roll:float=old.ra if k=="A" else old.rb
    var mark=PD.marker(k,roll,"toe")
    var pin:float=p.x+float(p.facing)*(Vector2(old[k]).x+mark.x-90.)
    var q=PD.angles(k,old.hips,old.tilt,old[k],roll)
    return {"k":k,"band":band,"pin":pin,"p0":q,"last":q.duplicate(),"at_x":p.x,"old":old}
static func enter(p):
    var prev={"hips":p.previous.hips,"tilt":p.previous.tilt,"A":p.previous.rear,"B":p.previous.front,
         "ra":p.previous.rear_roll,"rb":p.previous.front_roll}
    var key="A" if "A" in p.near_contact else "B"
    p.push_meta["finish_band"]=start_phase(p,key,prev,0)
    p.push_meta["finish_last"]=prev
static func timed_support(p,m:Dictionary,u:float,band:int)->Dictionary:
    var f:Array
    if band==1:
        f=p.curve([[0]+m.p0,[4,-2.,2.,41.,111.,0.],[7,-4.,4.,34.,126.,2.],
            [11,0.,-1.,43.,91.,6.],[14,2.,-3.,50.,69.,10.],[16,2.,-3.,50.,69.,10.]],u)
    else:
        var long_cut=band==2
        f=p.curve([[0]+m.p0,[4,-4.,4.,76.,146.,.5],[7,-6.,5.,76.,147.,2.],
            [11,3. if long_cut else 1.,-1.,118. if long_cut else 104.,142. if long_cut else 132.,5. if long_cut else 4.],
            [14,5. if long_cut else 4.,-3.,128. if long_cut else 117.,143. if long_cut else 133.,8.],
            [16,4. if not long_cut else 7.,-4.,122. if not long_cut else 134.,135. if not long_cut else 145.,9.]],u)
    var q=f.slice(1)
    if u<11.:
        var hold=PD.hold_root(p,m.k,m.pin,m.at_x,q,"toe")
        var advance=smoothstep(6.,11.,u)
        for k in 5:q[k]=lerpf(float(hold[k]),float(q[k]),advance)
    if band in [1,2]:
        var proj=PD.projected(p,m.k,m.pin,q,"toe")
        var dir=-1. if band==1 else 1.
        if (float(proj.root)-p.x)*float(p.facing)*dir<-.001:
            q=PD.hold_root(p,m.k,m.pin,p.x,q,"toe")
    return PD.accepted(p,m.k,m.pin,m.last,q,"toe")
static func body_and_weapon(p,t:float):
    p.ready_pose()
    var z:Array=p.curve(SHAPE,t)
    var take=smoothstep(0.,4.,t)
    p.main=Vector2(p.previous.main).lerp(p.vec(z,3),take);p.alt=Vector2(p.previous.alt).lerp(p.vec(z,5),take)
    p.pitch=lerpf(float(p.previous.pitch),deg_to_rad(z[7]),take);p.look=-p.pitch*.48
    p.width=z[8];p.torque=clampf(p.pitch*.39,-.14,.16)
    p.collar=Vector2(2.2,0.)*absf(p.torque)*4.
    # The trailing arm and shoulders lead the backward pitch and release
    # down-left before forming a low, wider third setup. They do not ride
    # a repeated high guard; existing third-hit geometry is untouched.
    var coil=smoothstep(24.,29.,t)*(1.-smoothstep(32.,36.,t))
    var counter=smoothstep(33.,38.,t)*(1.-smoothstep(40.,43.,t))
    p.coil+=-6.*coil+7.*counter
    p.collar+=Vector2(3.,-2.)*coil+Vector2(-5.,4.)*counter
    var above_clearance=smoothstep(30.,34.,t)*(1.-smoothstep(37.,41.,t))
    p.main+=Vector2(23.,-5.)*above_clearance
    p.collar+=Vector2(12.,-2.)*above_clearance
    var second_out=smoothstep(24.,27.,t)*(1.-smoothstep(27.,30.,t))
    p.collar+=Vector2(16.,1.)*second_out
    p.pitch+=deg_to_rad(18.)*second_out
    p.look=-p.pitch*.48
    p.main+=Vector2(4.,3.)*second_out
    var third_out=smoothstep(41.,45.,t)*(1.-smoothstep(46.,51.,t))
    p.collar+=Vector2(8.,0.)*third_out
    # Pronate to the outside of the hat in the third compression. This is
    # the same rigid sword and unchanged contact; no depth hide/blade flip.
    p.collar+=Vector2(5.4,-.4)*smoothstep(33.,37.,t)*(1.-smoothstep(40.,44.,t))
    p.attack_lumbar=.89*maxf(smoothstep(0.,6.,t)*(1.-smoothstep(8.,15.,t)),smoothstep(32.,40.,t)*(1.-smoothstep(42.,48.,t)))
    p.angle=lerpf(float(p.previous.angle),z[1],take);p.project=lerpf(float(p.previous.project),z[2],take)
    p.edge=180.;p.useA=1.;p.useB=.93;p.load=1.;p.y=0.;p.drop=0.
static func sample(p,t:float):
    var owner:Dictionary=p.push_meta
    if not owner.has("finish_band"):enter(p)
    var m:Dictionary=owner.finish_band
    var band=0 if t<17. else 1 if t<33. else 2 if t<50. else 3
    var u=t if band==0 else t-17. if band==1 else t-33. if band==2 else t-50.
    if m.band!=band:
        var alternate="B" if m.k=="A" else "A"
        m=start_phase(p,alternate,owner.finish_last,band);owner.finish_band=m
    body_and_weapon(p,t)
    var sol:Dictionary
    if band==3:
        var settle_ankle=A if m.k=="A" else B
        var settle=PD.angles(m.k,Vector2(1.,3.),deg_to_rad(-2.),settle_ankle,0.)
        var steps:Array=m.p0.duplicate()
        for j in 5:steps[j]=lerpf(float(steps[j]),float(settle[j]),smoothstep(0.,15.,u))
        sol=PD.accepted(p,m.k,m.pin,m.last,steps,"toe")
    else:sol=timed_support(p,m,minf(u,16.),band)
    m.last=sol.target_pose;p.x=sol.root;p.hips=sol.hips;p.tilt=sol.tilt
    var other="B" if m.k=="A" else "A"
    var off=Vector2(m.old[other])
    var want=B if other=="B" else A
    var target=want+Vector2(13.,0.) if band in [0,2] else want+Vector2(-11.,0.) if band==1 else want
    var floatstep=smoothstep(2. if band==3 else 3.,15.,u)
    var swing=off.lerp(target,floatstep)
    swing.y-=sin(PI*floatstep)*(9. if band!=1 else 7.)
    var inherited_roll:float=m.old.ra if other=="A" else m.old.rb
    var rr=inherited_roll*(1.-smoothstep(2.,7.,u))+sin(PI*floatstep)*(.14 if band!=1 else -.15)
    var double_press=band>0 and u<=(2. if band==3 else 3.)
    if double_press:
        var marker=PD.marker(other,inherited_roll,"toe")
        var old_world=float(m.at_x)+float(p.facing)*(off.x+marker.x-90.)
        var toe_neutral=5. if other=="A" else 10.
        var neutral=Vector2(90.+float(p.facing)*(old_world-p.x)-toe_neutral,141.)
        var support=RUN.stance(p,neutral,inherited_roll,other,"toe")
        swing=support.goal;p.run_trace[other]=["toe",support.pin,support.sole_offset]
    if m.k=="A":
        p.rear=sol.ankle;p.rear_roll=sol.roll;p.front=swing;p.front_roll=rr
    else:
        p.front=sol.ankle;p.front_roll=sol.roll;p.rear=swing;p.rear_roll=rr
    p.run_trace[m.k]=["toe",[sol.world_pin,616.-sol.sole_offset],sol.sole_offset]
    p.run_trace["push_authority"]=true
    p.near_contact="AB" if double_press or u>=15. else m.k
    p.grounded=true;p.ground_role="finish_compress" if u<7. else "finish_drive" if u<15. else "finish_receive"
    owner.finish_last=pose_state(p)
    var id=0
    for row in CUTS:
        if t>=row[0]:id=row[1]
    p.swing=id
    p.travel_proof={"path":"release_three_plants","finish_segment":id,"band":band,"local_t":u,
        "support":m.k,"pin":m.pin,"femur_deg":rad_to_deg(sol.upper),"tibia_deg":rad_to_deg(sol.lower),
        "hip_y":p.hips.y,"blocked":sol.blocked,"start":m.at_x,"double_press":double_press}
