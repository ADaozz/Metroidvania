extends Node
## Authored joint targets, inertial channels and foot contacts. One tick is one
## 60-Hz physics step; the timeline never selects whole-body pose sprites.
## This is an AnimationPlayer-driven scalar clock with shape-preserving
## piecewise Hermite key interpolation for the physical control handles.
const RUN=preload("res://RunCycle.gd")
const CRUISE=preload("res://CruiseDrive.gd")
const PROFILE=preload("res://CruiseProfile.gd")
const HIP=Vector2(92,77)
const A=Vector2(67,141)
const B=Vector2(111,141)
const C=Vector2(71,87)
const D=Vector2(112,87)
const R=PI/180.
const PERIOD=24
const VELOCITY=264.
const DURATIONS={"pivot":16,"brake":15}
var clock=AnimationPlayer.new()
var film=AnimationLibrary.new()
var sample_time=0.
var x=268.
var y=0.
var facing=1
var speed=0.
var drop=0.
var at=0
var state="idle"
var age=0
var hips=Vector2.ZERO
var tilt=0.
var pitch=0.
var coil=0.
var collar=Vector2.ZERO
var torque=0.
var ground_role='rest'
var impulse=0.
var width=0.
var look=0.
var turnLean=0.
var rear=A
var front=B
var rear_roll=0.
var front_roll=0.
var load=0.
var main=C
var alt=D
var useA=0.
var useB=0.
var wrist=0.
var bank=0.
var lock=0.
var slide=0.
var take=0.
var armed=false
var pistol=0.
var holster_lock=0.
var gun=0.
var angle=-34.
var project=1.
var edge=0.
var swing=0
var carrying=false
var pending=""
var opening_for_reprise=false
var running=false
var options=[]
var base_x=0.
var last_state="idle"
var last_face=1
var stride=0.
var previous={}
var sound_ids=[]
var aim=0
var time_scale=1.
var guard_time=0
var deflect_frame=-1
var parry_phase="none"
var near_contact=""
var air_speed=0.
var hit=false
var grounded=true
var last_speed=0.
var pace_start=0.
var foot_track={}
var direction=1
var prev_x=268.
var slide_buffer=0
var age_at_step=0
var run_trace={}
var brake_track={}
var previous_run_y=0.
var torso_follow=0.
var lane_actor=Vector2.INF
var lane_solids=[]
var veer_start=0.
var veer_near=0.
var veer_turn=0.
var veer_pins={}
var veer_air=0.
var veer_phase=-1
var veer_compact=false
var veer_ground_speed=0.
var veer_last={}
var travel_proof={}
var cruise_enabled=false
var cruise_profile:Resource=PROFILE.new()
var cruise_walk_request=false
var cruise_walking=false
var cruise_v=0.
var cruise_clip=INF

func setup():
    add_child(clock)
    clock.name="JointMotion"
    clock.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    for key in DURATIONS:
        var clip=Animation.new()
        clip.length=float(DURATIONS[key])/60.
        var track=clip.add_track(Animation.TYPE_VALUE)
        clip.track_set_path(track,NodePath(".:sample_time"))
        clip.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
        clip.track_insert_key(track,0.,0.)
        clip.track_insert_key(track,clip.length,float(DURATIONS[key]))
        film.add_animation(key,clip)
    clock.add_animation_library("",film)

func tangent(a,b):
    if a*b<=0.:return 0.
    return 2.*a*b/(a+b)

func curve(table,t:float):
    # Multi-dimensional PoseTime tracks, end velocities zero, local extrema
    # attenuated. Do not overshoot a hand latch or a planted foot.
    var n=table.size()
    if t<=table[0][0]:return table[0]
    if t>=table.back()[0]:return table.back()
    var k=0
    while k+2<n and t>=table[k+1][0]:k+=1
    var z=table[k]
    var b=table[k+1]
    var gap=float(b[0]-z[0])
    var u=(t-z[0])/gap
    var w=u*u*(3.-2.*u)
    var ans=[t]
    for col in range(1,z.size()):
        var ratio=float(b[col]-z[col])/gap
        var m=0.
        var j=0.
        if k>0:
            var a=table[k-1]
            m=tangent(ratio,float(z[col]-a[col])/float(z[0]-a[0]))
        if k+2<n:
            var c=table[k+2]
            j=tangent(ratio,float(c[col]-b[col])/float(c[0]-b[0]))
        ans.append(lerpf(float(z[col]),float(b[col]),w)+gap*u*(1.-u)*(m*(1.-u)-j*u))
    return ans

func w(a,b,t):
    if a<b:return smoothstep(a,b,t)
    return 1.-smoothstep(b,a,t)

func vec(a,i):
    return Vector2(a[i],a[i+1])

func clean():
    run_trace={}
    travel_proof={}
    torso_follow=0.
    hips=Vector2.ZERO
    tilt=0.
    pitch=0.
    coil=0.
    collar=Vector2.ZERO
    torque=0.
    ground_role='rest'
    impulse=0.
    width=0.
    look=0.
    turnLean=0.
    rear=A
    front=B
    rear_roll=0.
    front_roll=0.
    load=0.
    main=C
    alt=D
    useA=0.
    useB=0.
    wrist=0.
    bank=0.
    lock=0.
    slide=0.
    take=0.
    armed=false
    pistol=0.
    holster_lock=0.
    gun=0.
    angle=-34.
    project=1.
    edge=0.
    swing=0
    sound_ids=[]
    grounded=true
    drop=0.
    near_contact="AB"

func ready_pose():
    armed=true
    take=1.
    slide=1.
    hips=Vector2(1.,3.)
    tilt=-2.*R
    pitch=4.*R
    coil=1.
    look=-2.*R
    load=.62
    main=Vector2(116,61)
    alt=Vector2(100,81)
    useA=1.
    useB=.84
    angle=162.
    project=.97
    edge=180.

func breathe():
    if carrying:
        ready_pose()
        var a=sin(float(guard_time)*.07)
        angle+=1.35*a
        main.y+=a*.70
        guard_time+=1

func gallop():
    if cruise_enabled:
        var displacement=CRUISE.advance(self,cruise_profile)
        RUN.update(self,displacement)
        travel_proof={"mode":"cruise_walk" if cruise_walking else "cruise_run",
            "requested":displacement.wish_px_s,"consumed":displacement.actual*60.,
            "target":displacement.target,"blocked":displacement.hit}
    else:RUN.update(self)

func take_state():
    return {"hips":hips,"pitch":pitch,"tilt":tilt,"coil":coil,"look":look,"main":main,"alt":alt,"rear":rear,
        "front":front,"rear_roll":rear_roll,"front_roll":front_roll,"useA":useA,"useB":useB,"load":load,"angle":angle,
        "project":project,"edge":edge,"slide":slide,"take":take,"width":width}

func transition(weight):
    for field in previous:
        var new=get(field)
        if typeof(new)==TYPE_VECTOR2:set(field,previous[field].lerp(new,weight))
        else:set(field,lerpf(float(previous[field]),float(new),weight))

func stopping(t):
    RUN.brakes(self,t,cruise_clip if cruise_enabled else INF)

func turning(t):
    var u=sin(t*PI/16.)
    var v=absf(1.-t/8.)
    var turn=1.-w(.095,.965,v)
    if t>=8.:facing=-last_face
    turnLean=-turn
    pitch=(-3.5*u+4.*sin(t*TAU/16.))*R
    hips=Vector2((-2.7 if t<8. else 2.7)*sin(t*TAU/16.),5.*u)
    tilt=sin(t*TAU/16.)*.065
    look=-pitch*.51
    width=.12*u
    rear=A.lerp(Vector2(70,141),u)
    front=B.lerp(Vector2(110,141),u)
    main=C.lerp(Vector2(69,85),u)
    alt=D.lerp(Vector2(111,85),u)
    load=.68*u
    useA=.47*u;useB=.47*u
    bank=-R*7.*u
    near_contact="pivot"
    if carrying:
        armed=true;take=1.;slide=1.;project=.97-.78*turn
        angle=lerpf(162.,95.,turn)
        edge=180.;useA=1.
        main=Vector2(116,61).lerp(Vector2(91,74),u)
    if t<5.:transition(w(0,5,t))

func enter(key):
    if state==key:return
    last_state=state
    previous=take_state()
    last_speed=speed
    state=key
    if key=="draw":opening_for_reprise=(pending=="reprise")
    age=0
    base_x=x
    last_face=facing
    if key=="run":
        stride=RUN.initial_phase(self)
        previous_run_y=0.
        if cruise_enabled:
            cruise_v=0.
            cruise_walking=cruise_walk_request
            if cruise_walking:stride=RUN.walk_start(previous.front,cruise_profile.walk_stride_metric)
            else:stride=RUN.initial_phase(self,RUN.STRIDE_PX*cruise_profile.run_stride_metric)
    if key=="brake":
        brake_track=run_trace.duplicate(true)
        cruise_clip=CRUISE.room(base_x,facing,lane_solids) if cruise_enabled else INF
    if key=="rest" or key=="idle":guard_time=0
    if DURATIONS.has(key):
        clock.play(key)
        clock.seek(0.,true)
    else:clock.stop()


func tick(input_dir:int,order:String):
    var old_x=x
    if DURATIONS.has(state) and age>DURATIONS[state]:enter("idle")
    if order=="pivot" and state in ["idle","run","brake"]:
        if state=="run":
            pending="pivot"
            enter("brake")
        elif state=="idle":enter("pivot")
        else:pending="pivot"
    if pending=="pivot" and state=="idle":
        pending=""
        enter("pivot")
    if input_dir>0 and x>=1075.-.001 or input_dir<0 and x<=205.+.001:input_dir=0
    if cruise_enabled and input_dir==facing and CRUISE.room(x,facing,lane_solids)<=.001:input_dir=0
    if state in ["idle","run"]:
        if input_dir!=0 and input_dir!=facing:enter("brake" if state=="run" else "pivot")
        elif input_dir!=0:enter("run")
        elif state=="run":enter("brake")
    clean()
    var t=float(age)
    if DURATIONS.has(state):
        clock.seek(t/60.,true)
        t=snappedf(sample_time,.001)
    match state:
        "run":gallop()
        "brake":stopping(t)
        "pivot":turning(t)
        _:breathe()
    x=clampf(x,205.,1075.)
    speed=(x-old_x)*60.*facing
    age_at_step=age
    age+=1

func end_tick():
    at+=1

func record():
    var result={"frame":at,"tick":age_at_step,"phase":state,"root":[snappedf(x,.001),snappedf(y+616.,.001)],"heading":facing,
        "velocity":[speed,drop],"contact":near_contact,"pilot":clock.current_animation,"time":sample_time,
        "turn":turnLean,"dynamics":{"role":ground_role,"collar":[collar.x,collar.y],"twist":torque,"pitch":pitch,"tilt":tilt,"impulse":impulse},"parry":parry_phase,"events":sound_ids.duplicate(),"fx":false,"camera":[640,360]}
    if not run_trace.is_empty():result["gait"]=run_trace.duplicate(true)
    if not travel_proof.is_empty():result["travel"]=travel_proof.duplicate(true)
    return result

