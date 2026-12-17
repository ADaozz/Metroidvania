extends RefCounted
## C01 R7 retarget of measured Ex-03 side-view joints at equivalent gait phases.
## Phase depends on world displacement, not elapsed time or bootstrap FPS.
## The source clip's displayed 12 poses are not taken as 12 runtime ticks.
const SPEED=5.20 # The original game movement speed.
const STRIDE_PX=7.05 # Keep target step reach and retarget in normalized phase, not root speed.
const PERIOD=34.
const HALF=17.
const OFF=9.05
const FLOOR=160.
const LAND=141.
const R=PI/180.
const A=Vector2(67,141)
const B=Vector2(111,141)
const C=Vector2(71,87)
const D=Vector2(112,87)
# Asymmetric projected hip anchors, but comparable whole silhouette at contact.
# Both feet retain an unshifted world pin through stance.
const CONTACT_A=132.
const CONTACT_B=138.
# Body compression and lift are based on reference poses. Head receives
# additional compensation so lateral force reads without pogoing the hat.
const BODY=[
 [-2,9.2,32.4,-1.,5.3],[0,10.8,32.3,-2.,5.1],[.9,11.25,32.45,-1.95,5.0],
 [2.5,12.6,32.6,-1.7,4.8],[5,8.7,31.6,0.5,3.3],
 [7.5,5.8,32.8,1.4,3.1],[10,7.9,32.3,1.8,3.3],
 [12.5,8.5,31.8,0.5,4.7],[14.1,10.1,32.1,-1.0,4.9],[15,10.8,32.3,-2.,5.1]]

# Compact forearm rise at the two ends; speed through the waist. The
# far shoulder gets the opposite phase, not a swapped bitmap.
const ARM=[
    [-2,130,54, 1.8],
    [0, 129,49, 2.1],
    [2, 127,50, 2.1],
    [4, 124,55, 1.8],
    [6, 115,66, 1.2],
    [8, 101,77, .4],
    [9,  88,75,-.2],
    [11, 77,65,-1.4],
    [13, 73,62,-2.1],
    [15, 74,62,-2.3],
    [18, 77,64,-2.0],
    [20, 83,71,-1.4],
    [22, 95,77,-.7],
    [24,112,73, .2],
    [26,125,64, 1.3],
    [28,130,54, 1.8],
    [30,129,49, 2.1],
    [32,127,50, 2.1]]
# (time, projected ankle-x relative to incoming contact, rise, roll)
# The rear heel arrives higher before the knee swings through. The leg
# opens late before contact, instead of reaching with a rigid shin.
# Palm arc authored around the solved shoulder, not through it.
# Avoid the small-radius two-bone IK singularity at the waist.
# Forward kinematics: upper-arm direction first, forearm flex second.
# Angle 90 is down the screen. The lead fist moves through a compact
# curve in front of the ribs, never an orbit through the shoulder.
const RUN_ARMS=[
 [-2,51.,94.],[0,48.,91.],[2.5,53.,103.],[5.,74.,86.],
 [7.5,113.,72.],[10.,146.,79.],[12.5,177.,81.],[15.,192.,75.],
 [17.5,193.,65.],[20.,180.,64.],[22.5,155.,74.],[25.,94.,96.],
 [27.5,52.,97.],[30.,48.,91.],[32.,53.,101.]]
# Travel extends behind the hip before heel pickup. The heel folds once,
# passes under the pelvis, then the knee leads the forward opening.
const FOLD=[
 [9.05,-63.80,0.,.55],[9.32,-65.6,1.7,.61],[9.75,-70.3,9.2,.67],
 [10.55,-75.2,17.0,.82],[11.7,-79.,22.6,.97],[12.6,-80.,24.,1.08],
 [14.15,-77.,34.,1.11],[15.35,-74.,38.,1.16],
 [17.,-70.,41.,1.13],[19.80,-59.,30.,.90],
 [22.65,-40.,19.,.67],[25.50,-25.,16.,.63],
 [26.85,-13.4,20.,.66],[28.0,-10.2,18.,.60],
 [30.,-9.,12.,.38],[31.20,-3.4,10.,.10],
 [32.5,-0.6,6.,-.12],[33.4,-.1,2.8,-.20],[34.,0.,0.,-.20]]
# Screen-side segment directions transcribed from the user-supplied
# Ex-03 F23/F29/F36/F44 (first split flight) and F25/F31/F39/F47 (late).
# Root coordinates, normalized support and bone rest lengths are not retargeted.
const AIR_LEAD=[[0.,17.,120.],[.16,17.,120.],[.40,18.,118.],[.67,26.,80.],[.86,28.,67.],[1.,28.,67.]]
const AIR_TRAIL=[[0.,134.,153.],[.16,134.,153.],[.40,134.,154.],[.67,129.,190.],[.86,131.,201.],[1.,131.,201.]]
const ROLLS=[[-2,-.24],[0,-.24],[1.25,-.14],[2.9,0.],
 [4.5,0.],[6.1,.13],[7.5,.31],[8.45,.46],[9.05,.55],[9.85,.69]]

static func initial_phase(p,meter:float=STRIDE_PX) -> float:
    var old:Vector2=p.front
    return clampf((CONTACT_B-old.x)/meter,1.8,5.5)

static func stance(p,target:Vector2,roll:float,side:String,part:String) -> Dictionary:
    # The toe is on a separate bone (93% of the boot's roll). Move the
    # ankle by the contact point's exact rotational offset so the point
    # remains on its world-space pin, not under a rotating shin.
    var heel=Vector2(-3.,19.) if side=="A" else Vector2(-1.,18.)
    var toe_base=Vector2(4.,16.) if side=="A" else Vector2(6.,16.)
    var toe_end=Vector2(1.,3.) if side=="A" else Vector2(4.,3.)
    var foot=heel if part=="heel" else toe_base+toe_end
    var turned=heel.rotated(roll) if part=="heel" else toe_base.rotated(roll)+toe_end.rotated(roll*.93)
    # B's boot mesh includes an opaque sole one row below its nominal heel
    # pivot in flat contact. Roll onto that actual sole, not the UV marker.
    var allowance=0.
    if side=="B":
        # Re-tested with isolated rendered soles. At full toe roll the
        # forefoot seam, like the flat heel, extends below its rig marker.
        allowance=smoothstep(-.10,-.035,roll) if part=="heel" else smoothstep(.105,.160,roll)
    var intended=target+Vector2(foot.x-turned.x,19.-turned.y-allowance)
    var pin=p.x+p.facing*(target.x-90.+foot.x)
    return {"goal":intended,"roll":roll,"mode":part,"pin":[snappedf(pin,.001),616.-allowance],"sole_offset":allowance}

static func leg_at(p,phase:float,side:String,gain:float,meter:float=STRIDE_PX) -> Dictionary:
    var c=fposmod(phase+(HALF if side=="A" else 0.),PERIOD)
    var contact=CONTACT_A if side=="A" else CONTACT_B
    if c<OFF:
        var x=contact-meter*c
        var roll=float(p.curve(ROLLS,c)[1])*gain
        var part="heel" if c<2.05 or roll<.001 else "toe"
        return stance(p,Vector2(x,LAND),roll,side,part)
    var q=p.curve(FOLD,c)
    var arrival=smoothstep(24.9,27.0,c)*(1.-smoothstep(28.2,32.0,c))
    var heel_extension=7. if side=="A" else 8.
    var settled=smoothstep(OFF+.48,OFF+3.1,c)
    var transfer_back=(1.-smoothstep(29.2,34.,c))*settled
    var last_support=Vector2(contact-meter*OFF,LAND)
    var toeoff=stance(p,last_support,.55*gain,side,"toe")
    var settle_from_toe=1.-smoothstep(OFF,OFF+2.2,c)
    var carry:Vector2=(toeoff.goal-last_support)*settle_from_toe
    var release_stretch=smoothstep(OFF,OFF+.83,c)*(1.-smoothstep(OFF+1.9,OFF+3.9,c))
    var swing_adjust=5.1*arrival-5.8*release_stretch if side=="A" else -1.25*release_stretch
    var x=contact+(q[1]-heel_extension*transfer_back+swing_adjust)*(meter/STRIDE_PX)+carry.x
    var shoe_ease=smoothstep(OFF+.52,OFF+1.65,c)*(1.-smoothstep(OFF+2.8,OFF+4.3,c)) if side=="B" else 0.
    var y=LAND-q[2]+carry.y+3.0*shoe_ease
    # Keep reach authored in screen space rather than changing bone
    # proportions. A short airborne heel arc crosses underneath its thigh.
    return {"goal":Vector2(x,y),"roll":(float(q[3])-.14*shoe_ease)*gain,"mode":"flight","pin":[]}

const WALK_SUPPORT=18.6
const WALK_A=113.
const WALK_B=118.
static func walk_start(boot:Vector2,scale:float)->float:
    return clampf((WALK_B-boot.x)/(STRIDE_PX*scale),.5,6.5)

static func walk_leg(p,phase:float,side:String,gain:float,metric:float)->Dictionary:
    var c=fposmod(phase+(HALF if side=="A" else 0.),PERIOD)
    var reach=WALK_A if side=="A" else WALK_B
    if c<WALK_SUPPORT:
        var roll=float(p.curve([[0.,-.12],[2.5,0.],[13.,0.],[16.,.12],[WALK_SUPPORT,.34]],c)[1])*gain
        return stance(p,Vector2(reach-c*metric,LAND),roll,side,"heel" if c<14. else "toe")
    var u=clampf((c-WALK_SUPPORT)/(PERIOD-WALK_SUPPORT),0.,1.)
    var front=smoothstep(0.,1.,u)
    var origin=Vector2(reach-WALK_SUPPORT*metric,LAND)
    var from=stance(p,origin,.34*gain,side,"toe").goal
    var end=stance(p,Vector2(reach,LAND),-.12*gain,side,"heel").goal
    var foot:Vector2=from.lerp(end,front)
    foot.y-=11.8*pow(maxf(0.,sin(PI*u)),1.35)
    return {"goal":foot,"roll":lerpf(.34,-.12,front)*gain,"mode":"flight","pin":[]}

static func update(p,kinematic:Dictionary={}) -> void:
    var a0=float(p.age)
    var setup=smoothstep(0.,9.,a0)
    if a0==0.:p.foot_track.erase("r7_prev_hip_y")
    var d=lerpf(1.05,SPEED,smoothstep(-1.,8.,a0))
    var limit=1075. if p.facing>0 else 205.
    var real=minf(d,maxf(0.,p.facing*(limit-p.x)))
    var cruise=not kinematic.is_empty()
    var walking=bool(kinematic.get("walk",false))
    var meter=STRIDE_PX*float(kinematic.get("scale",1.))
    if cruise:real=float(kinematic.actual)
    else:p.x+=p.facing*real
    p.stride+=real/meter
    var cycle=fposmod(p.stride,PERIOD)
    var half=fposmod(cycle,HALF)
    var prior=fposmod(p.stride-real/meter,PERIOD)
    var arm_a=p.curve(ARM,cycle*30./PERIOD)
    var arm_b=p.curve(ARM,fposmod(cycle+HALF,PERIOD)*30./PERIOD)
    var torso=p.curve(BODY,half*15./HALF)
    var s=sin(cycle*TAU/PERIOD)
    # Seam-continuous expression of the existing forward weight transfer.
    # The heel stays world-pinned; anticipate its compression over the last
    # airborne samples rather than applying/releasing a one-tick pelvis brake.
    # End and beginning tangent neighborhoods are intentionally identical.
    var travel=[[ -3.,4.4],[-2.,1.3],[-1.,-1.6],[0.,-3.4],
        [.72,-3.65],[1.47,-2.9],[2.6,-.8],[3.8,2.25],[5.3,6.8],
        [6.9,11.3],[8.25,14.7],[9.45,14.6],[11.,12.1],
        [12.55,8.5],[14.,4.4],[15.,1.3],[16.,-1.6],[17.,-3.4],
        [17.72,-3.65],[18.47,-2.9]]
    var shift=float(p.curve(travel,half)[1])
    # Retain the trailing-leg extension without bringing the sharp heel
    # seam back. The weight is spread across middle/late stance and release.
    var support_arc=smoothstep(4.35,8.0,half)*(1.-smoothstep(8.8,12.5,half))
    shift+=support_arc*(3.40 if cycle<HALF else 2.60)
    p.hips=Vector2((.75*s+shift)*setup,torso[1]*setup)
    p.pitch=torso[2]*R*setup
    if cruise:
        # Keep modest weight transfer across heel/brake phases without
        # placing a fake acceleration on the torso or on the camera.
        p.hips.x=(2.0+1.25*s)*setup if walking else (6.2+(.75*s+shift-5.4)*float(kinematic.sway))*setup
        if walking:
            p.hips.y=(6.0+1.15*cos(half*TAU/HALF))*setup
            p.pitch=deg_to_rad(10.5+1.35*cos(cycle*TAU/PERIOD))*setup

    p.torso_follow=setup*.45 if walking else setup
    # Coupled torso oscillators: phase is continuous across both foot
    # exchanges; shoulders lead their own arc opposite the pelvis.
    var pelvis_wave=cos(cycle*TAU/PERIOD)
    var shoulder_wave=-cos((cycle-1.5)*TAU/PERIOD)
    p.tilt=4.1*pelvis_wave*R*setup
    p.collar=Vector2(5.2*shoulder_wave,-1.35*s)*setup*(.45 if walking else 1.)
    p.torque=.11*shoulder_wave*setup
    p.width=.036*absf(shoulder_wave)*setup
    p.coil=-1.7*shoulder_wave*setup
    p.look=-.61*p.pitch+.011*setup*s+(torso[1]-10.)*.0019*setup
    p.load=setup
    p.useA=setup
    p.useB=setup
    p.impulse=(real-p.speed/60.)*.32
    p.ground_role="contact" if half<1.5 else "compress" if half<3.8 else "pass" if half<6.0 else "drive" if half<OFF else "flight"
    var float_swing=sin(PI*clampf((half-OFF)/(HALF-OFF),0.,1.))
    p.y=0. if walking else -5.6*pow(float_swing,1.32)*setup
    p.drop=(p.y-float(p.previous_run_y))*60.
    p.previous_run_y=p.y
    # Aim fists in the shoulder's local rhythm, independently of foot
    # support, preserving sleeve volume and the existing bone lengths.
    var chest=Vector2(1.5*setup,(torso[1]-9.)*.40*p.load)
    p.main=C.lerp(Vector2(arm_a[1],arm_a[2])+chest,setup)
    p.alt=D.lerp(Vector2(arm_b[1]+8.,arm_b[2]+1.6)+chest,setup)
    var a=walk_leg(p,cycle,"A",setup,meter) if walking else leg_at(p,cycle,"A",setup,meter)
    var b=walk_leg(p,cycle,"B",setup,meter) if walking else leg_at(p,cycle,"B",setup,meter)
    # Body read starts from the last real pose, not the mid-loop silhouette.
    # B retains its support pin on launch. A peels off the previous print.
    if a0<9.:
        var adv=(p.x-p.base_x)*float(p.facing)
        if a.mode=="flight":
            var from:Vector2=p.previous.rear
            a.goal=Vector2(from.x-adv,from.y).lerp(a.goal,smoothstep(0.,8.,a0))
            if a0==0.:
                a.mode="heel";a.pin=[snappedf(p.x+p.facing*(a.goal.x-93.),.001),616.]
        if b.mode=="flight" and a0<3.:
            var from:Vector2=p.previous.front
            b=stance(p,Vector2(from.x-adv,141.),0.,"B","heel")
    p.rear=a.goal
    p.front=b.goal
    p.rear_roll=a.roll
    p.front_roll=b.roll
    p.near_contact=("A" if a.mode!="flight" else "")+("B" if b.mode!="flight" else "")
    p.grounded=not p.near_contact.is_empty()
    # The hips may lower slightly to preserve extension at the end of the
    # heavier stance. No upper/lower leg length is modified.
    var req_y=p.hips.y
    for k in ["A","B"]:
        var point:Vector2=p.rear if k=="A" else p.front
        var planted=(k=="A" and a.mode!="flight") or (k=="B" and b.mode!="flight")
        var local_c=fposmod(cycle+(HALF if k=="A" else 0.),PERIOD)
        var release_load=0. if walking else 1.-smoothstep(OFF+.44,OFF+3.1,local_c)
        if planted or (local_c>=OFF and release_load>.0001):
            var kx=86. if k=="A" else 99.
            var dx=point.x-kx-p.hips.x
            var max_leg=65.60 if k=="A" else 65.80
            if k=="A" and planted:max_leg+=.87*(1.-smoothstep(.52,1.85,local_c))
            var need=point.y-78.-sqrt(maxf(1.,max_leg*max_leg-dx*dx))+.70
            # Continue the support-height guide as the toe unfolds instead
            # of lifting the whole pelvis and causing a reach clamp sideways.
            req_y=maxf(req_y,lerpf(p.hips.y,need,1. if planted else release_load))
    if p.near_contact.is_empty() and half<OFF+3.3:
        # Unloading a support cannot drop the pelvis. A rear foot still recovering
        # is given height via its own IK target, not by pushing the whole body down.
        req_y=minf(req_y,float(p.foot_track.get("r7_prev_hip_y",req_y))+.22)
    p.hips.y=req_y
    p.foot_track["r7_prev_hip_y"]=req_y
    # The original character has tall, inflexible boots. Preserve a finite
    # minimum pelvis-to-ankle projection instead of folding a leg back into
    # the same point. This correction only happens in flight.
    for side in ["A","B"]:
        if side in p.near_contact:continue
        var kx=86. if side=="A" else 99.
        var hip_ref=Vector2(92.,77.)+p.hips+Vector2(kx-92.,1.).rotated(p.tilt)
        var heel:Vector2=p.rear if side=="A" else p.front
        var span=heel-hip_ref
        const SAFE=22.7
        if span.length_squared()<SAFE*SAFE and a0>=6.:
            # Keep fold-back toe behind the hip until crossing underneath it.
            # Rise along a rounded ellipse, not hip-centre snapping.
            var floor_taper=1.-smoothstep(124.,136.,heel.y)
            var ny=hip_ref.y+sqrt(maxf(0.,SAFE*SAFE-span.x*span.x))
            heel.y=lerpf(heel.y,maxf(heel.y,ny),floor_taper)
        # Preserve vertical clearance but constrain all floating targets
        # to the same unscaled leg, including the landing preparation.
        var own_phase=fposmod(cycle+(HALF if side=="A" else 0.),PERIOD)
        if side=="A" and own_phase>=OFF and own_phase<OFF+2.7 and a0>=7.:
            var dx=clampf(heel.x-hip_ref.x,-63.,63.)
            var max_drop=sqrt(64.15*64.15-dx*dx)
            heel.y=minf(heel.y,hip_ref.y+max_drop)
        if cruise:
            # Non-support shoe silhouette has a subpixel material margin.
            # Leave existing planted pivots and the old profile untouched.
            var roll=float(p.rear_roll if side=="A" else p.front_roll)
            var wide=Vector2(7. if side=="A" else 14.,19.)
            var back=Vector2(-5. if side=="A" else -3.,18.)
            var heel_mark=Vector2(-3.,19.) if side=="A" else Vector2(-1.,18.)
            var toe_joint=Vector2(4.,16.) if side=="A" else Vector2(6.,16.)
            var toe_tip=Vector2(1.,3.) if side=="A" else Vector2(4.,3.)
            var articulated=toe_joint.rotated(roll)+toe_tip.rotated(roll*.93)
            var low=maxf(maxf(wide.rotated(roll).y,back.rotated(roll).y),
                maxf(heel_mark.rotated(roll).y,articulated.y))
            heel.y=minf(heel.y,160.-p.y-low-.18)
        var dy=clampf(heel.y-hip_ref.y,-62.,62.)
        var knee_reserve=smoothstep(OFF+.28,OFF+1.0,own_phase)*(1.-smoothstep(OFF+2.7,OFF+4.7,own_phase)) if side=="B" else 0.
        var budget=64.2-1.45*knee_reserve
        var reach=sqrt(maxf(1.,budget*budget-dy*dy))
        heel.x=hip_ref.x+clampf(heel.x-hip_ref.x,-reach,reach)
        if side=="A":p.rear=heel
        else:p.front=heel
    var hands_a=p.curve(RUN_ARMS,cycle*30./PERIOD)
    var hands_b=p.curve(RUN_ARMS,fposmod(cycle+HALF,PERIOD)*30./PERIOD)
    # Same contralateral phase and elbow rhythm, a slightly calmer silhouette.
    p.run_trace={"swingFK_A":[lerpf(123.,hands_a[1],.88),lerpf(84.,hands_a[2],.92)],
        "swingFK_B":[lerpf(123.,hands_b[1],.88),lerpf(84.,hands_b[2],.92)],
        "phase":snappedf(cycle,.001),"offset":snappedf(real,.001),
        "hip_y":snappedf(p.hips.y,.001),"tilt":p.tilt,"torque":p.torque,"A":[a.mode,a.pin,a.get("sole_offset",0.)],"B":[b.mode,b.pin,b.get("sole_offset",0.)],"air":snappedf(p.y,.001)}
    # Only complete flight is retargeted. Keep the last toe and prospective
    # heel on the ordinary footprint path; fade FK at both air boundaries.
    if not walking and p.near_contact.is_empty() and a0>=11. and half>=OFF:
        var t=clampf((half-OFF)/(HALF-OFF),0.,1.)
        var weight=smoothstep(.0,.19,t)*(1.-smoothstep(.58,.97,t))
        var first="A" if cycle<HALF else "B"
        for side in ["A","B"]:
            var leads=side==first
            var track=p.curve(AIR_LEAD if leads else AIR_TRAIL,t)
            # Individual C01 hip roots differ from the mannequin's center guide.
            # Re-orient the measured pair locally, preserving both segment lengths
            # and the kneebend for the leading pair. Never solve back from a toe.
            var hip_projection=1.-smoothstep(.4,.92,t)
            var bias_upper=0.
            var bias_lower=0.
            if leads:
                bias_upper=9.3 if side=="B" else -9.4
                bias_lower=bias_upper
            else:
                bias_upper=9.4 if side=="B" else -6.7
                bias_lower=5.3 if side=="B" else -3.4
            var upper_weight=weight
            var lower_weight=weight
            if side=="B" and not leads:
                # The released B-limb follows the support impulse in two
                # related arcs rather than locking thigh/boot in the same tick.
                # Reach the same projected spread later in flight.
                var follow=p.curve([[0.,0.,0.],[.059,.22,.22],[.151,.48,.45],
                    [.245,.74,.72],[.347,1.,1.],[.58,1.,1.],[.97,0.,0.],[1.,0.,0.]],t)
                upper_weight=follow[1]
                lower_weight=follow[2]
            p.run_trace["flight_fk_"+side]=[track[1]+bias_upper*hip_projection,
                track[2]+bias_lower*hip_projection,upper_weight,160.-p.y-(.42 if cruise else 0.),lower_weight]
    if p.carrying:
        p.armed=true;p.take=1.;p.project=.97;p.edge=180.;p.slide=1.
        p.main=Vector2(116,61).lerp(Vector2(117.+5.*s,67.+5.8*s+chest.y),setup)
        p.angle=162.+12.*setup*s;p.useA=1.
    if a0>5. and (cycle<prior or (prior<HALF and cycle>=HALF)):p.sound_ids.append("step1" if cycle<HALF else "step2")

static func brakes(p,t:float,safe:float=INF) -> void:
    var runway=minf(safe,maxf(0.,1075.-p.base_x if p.facing>0 else p.base_x-205.))
    # Low-speed taps should not kick forward on release. The full-speed
    # lane is unchanged exactly; shorter nudges dissipate proportionally.
    var incoming=minf(SPEED,absf(p.last_speed)/60.)
    var entry=1. if incoming>=SPEED-.003 else clampf(incoming/SPEED,0.,1.)
    var slide=minf(23.*entry,runway)
    # Integrate the first deceleration tick on entry. The old zero-distance
    # t=0 sample stopped the body for one tick and resumed it a beat later.
    # Original 23px travel budget and wall clipping remain unchanged. The
    # planted target below subtracts this cumulative offset in local space.
    var s=slide*p.curve([[0,4.5/23.],[1,8.7/23.],[2,12.3/23.],
        [3,15.3/23.],[4,17.8/23.],[5,19.7/23.],[6,21.1/23.],
        [7,22.1/23.],[8,22.7/23.],[9,1.],[15,1.]],t)[1]
    p.x=p.base_x+s*float(p.facing)
    if p.carrying:p.ready_pose()
    var body=p.curve([[0,0.,0.,0.],[3,2.,12.,11.],[5,3.,13.,9.],[8,2.5,8.,3.],[12,1.,3.,0.],[15,0.,0.,0.]],t)
    p.hips+=Vector2(body[1],body[2])
    p.pitch+=body[3]*R
    p.look-=p.pitch*.45
    p.load=maxf(p.load,smoothstep(0.,3.,t)*(1.-smoothstep(8.,15.,t)))
    p.transition(smoothstep(0.,9.,t))
    p.torso_follow=1.-smoothstep(1.,9.,t)
    p.near_contact=""
    var last=p.brake_track
    var last_a:String=last.get("A",["flight",[]])[0]
    var last_b:String=last.get("B",["flight",[]])[0]
    # Pick the existing supporting foot. At a release during flight use the
    # lower boot as the one that catches first instead.
    var first="A" if last_b!="flight" else "B" if last_a!="flight" else "A" if p.previous.rear.y>p.previous.front.y else "B"
    for k in ["A","B"]:
        var prev:Vector2=p.previous.rear if k=="A" else p.previous.front
        var roll:float=p.previous.rear_roll if k=="A" else p.previous.front_roll
        var foot_state:String=last_a if k=="A" else last_b
        var settle=smoothstep(.4,7.,t) if k==first else smoothstep(8.,14.,t)
        if k!=first and foot_state=="flight":settle=smoothstep(5.,12.,t)
        var goal=(A if k=="A" else B)+Vector2(slide,0.)
        var flexible=minf(14.,maxf(5.,absf(goal.x-prev.x)*.24))
        var offset=sin(PI*settle)*flexible
        var boot=prev.lerp(goal,settle)-Vector2(s,offset)
        # Short recovery roll fades *while lifted*, then both settle flat.
        var pitch=roll*(1.-settle)+sin(PI*settle)*.12
        if settle>=.9999:
            boot.y=LAND
            p.near_contact+=k
        elif settle<=.0001 and foot_state!="flight":
            p.near_contact+=k
        if settle>0.01 and settle<.96:
            var hip=Vector2((86. if k=="A" else 99.)+p.hips.x,78.+p.hips.y)
            var v=boot-hip
            if v.length_squared()<22.2*22.2:
                boot.y=maxf(boot.y,hip.y+sqrt(maxf(0.,22.2*22.2-v.x*v.x)))
        if k=="A":p.rear=boot;p.rear_roll=pitch
        else:p.front=boot;p.front_roll=pitch
    p.y=float(last.get("air",0.))*(1.-smoothstep(0.,2.,t))
    p.grounded=not p.near_contact.is_empty()
    p.ground_role="catch" if t<6. else "recover"
    if int(t)==6:p.sound_ids.append("step1")

