extends "res://Motion.gd"
## WICK | compact choreography for a fight rather than a fixed recital.
## rows = tick, pelvis xy, spine°, pelvis°, coil, gaze°, palms xy,xy,
## projected width, blade°, projection, edge°, clavicle x,y, torque°, acceleration
const CUTS = [
 [
 [0,  1,3,4,-2,1,-2,116,61,100,81,0,162,.97,180,0,0,0,0],
 [3, -8,11,-8,7,-2,1,96,22,124,70,-.08,61,.96,180,4,-7,-7,-.56],
 [5, -4,10,-1,3,0,0,113,12,118,71,-.06,51,1.,180,9,-6,-9,-.37],
 [7, 6,7,15,-7,4,-7,140,40,87,84,.07,113,1.,180,10,-4,5,.91],
 [9, 10,17,28,-11,6,-12,151,76,77,83,.13,187,1.,180,11,-2,12,1.14],
 [12,7,20,27,-7,3,-10,124,94,81,83,.08,210,.98,179,4,1,6,-.42],
 [16,4,16,19,0,2,-7,111,94,92,82,.05,213,.97,89,2,2,3,-.19]],
 [
 [0,4,16,19,0,2,-7,111,94,92,82,.05,213,.97,89,2,2,3,-.19],
 [3,0,21,16,8,-1,-4,108,98,88,84,-.06,230,.92,11,3,0,-5,-.42],
 [6,7,17,21,9,4,-6,141,83,76,79,-.05,203,.99,0,9,2,1,.68],
 [8,10,9,16,7,5,-7,154,52,78,70,.03,156,1.,0,12,-1,7,1.14],
 [10,5,1,1,-5,3,-4,124,17,109,75,.06,102,1.,0,9,-7,3,.64],
 [13,0,1,-11,-7,-1,1,97,7,122,70,-.05,61,.96,9,8,-8,-5,-.53],
 [17,-4,7,-13,1,-3,2,71,12,127,66,-.11,26,.99,61,5,-8,-9,-.32]],
 [
 [0,-4,7,-13,1,-3,2,71,12,127,66,-.11,26,.99,61,5,-8,-9,-.32],
 [4,-9,12,-14,11,-4,4,43,41,129,58,-.15,8,.99,125,-2,-4,-12,-.39],
 [8,-10,20,-10,13,-5,2,41,71,131,64,-.15,-10,.97,175,-7,2,-14,-.42],
 [11,0,22,1,-4,-1,-3,70,82,115,80,-.1,-8,.73,180,-2,3,-10,.56],
 [13,8,23,24,-13,5,-11,128,76,83,88,.08,72,.62,180,8,0,8,1.3],
 [15,12,20,32,-12,7,-16,154,66,66,76,.14,161,.88,180,11,-5,14,1.46],
 [17,11,20,35,-9,6,-16,157,56,72,77,.14,185,1.,180,11,-6,13,.67],
 [21,9,19,31,-9,6,-15,148,72,77,80,.11,199,.97,180,7,-3,9,-.91],
 [28,5,12,19,-5,3,-8,128,85,90,84,.06,207,.96,180,4,1,4,-.34]]]
# Distance and lifted heel heights in attack-start space. Support foot always
# fixed, second foot catches the impulse, rear heel follows after touchdown.
const STEPS = [
 [[0,0,0,0,0,0],[3,0,0,0,7,7],[6,7,0,0,28,12],[8,16,0,0,38,0],[11,25,0,0,38,0],[14,28,19,10,38,0],[16,28,28,0,38,0]],
 [[0,0,0,0,0,0],[3,0,0,0,9,6],[6,8,0,0,20,0],[9,16,0,0,20,0],[13,18,13,8,20,0],[17,18,18,0,20,0]],
 [[0,0,0,0,0,0],[4,0,0,0,0,0],[7,0,0,0,6,6],[10,6,0,0,22,14],[13,20,0,0,52,9],[15,32,0,0,65,0],[17,47,17,11,65,0],[20,57,41,13,65,0],[24,62,62,0,65,0],[28,62,62,0,65,0]]]
# Source-branch adaptation: leg contact settles before shoulders and
# projected blade peak. Entries retain exact last travel and slot endpoints.
const DONOR_STEPS=[
 [[0,0,0,0,0,0],[2,0,0,0,8,7],[5,5,0,0,37,6],[7,13,0,0,38,0],[10,23,0,0,38,0],[14,28,19,10,38,0],[16,28,28,0,38,0]],
 [[0,0,0,0,0,0],[2,0,0,0,9,7],[4,7,0,0,20,0],[8,16,0,0,20,0],[12,18,13,8,20,0],[17,18,18,0,20,0]],
 [[0,0,0,0,0,0],[4,0,0,0,0,0],[7,0,0,0,6,6],[10,6,0,0,29,13],[13,22,0,0,65,0],[16,41,13,10,65,0],[20,57,41,13,65,0],[24,62,62,0,65,0],[28,62,62,0,65,0]]
]
const DONOR_ACTIVE=[[8,12],[6,11],[17,22]]
const ACTIVE=[[7,11],[5,10],[13,19]]
const RECOVER=[10,13,15]
const BURST=[[0,0,0,0,0,0],[3,0,9,16,0,0],[5,10,18,30,8,0],[8,44,19,35,14,10],[11,88,18,31,16,9],[14,118,14,26,10,6],[17,131,11,22,4,0],[22,139,2,5,0,0],[24,139,0,0,0,0]]
var combo=0
var range_factor=1.
var pulse=0
var firing=false
var action_id=0
var air_cut=-1
var launch_dir=0
var grounded_at=0.
var guard_contact=-100
var source_strike=false
var diagnostic_original_carry=false
const UAL2=preload("res://ComboDonor.gd")
var donor_angle=0.
var donor_proj=.97
var donor_tick=-1.
var phase3_pilot=false
var phase4_pilot=false
var phase6_hand=false
var phase6_offhand=false
var phase5_guard=false
var snap_absorb=-1
var walk_pilot=false
var walk_distance=0.
var former_walk=false
var hold_walk_rest=false
var stable_walk_feet=[Vector2(67,141),Vector2(111,141)]
var walk_entry_x=0.
var walk_feet_v=[Vector2(67,141),Vector2(111,141)]
var donor_hand=Vector2(116.,61.)
var donor_elbows:Dictionary={}
const BLOCK = [
 # Source Sword_Block (CC0): 0.00 idle, .10 plant/sink, .20 extended
 # hand, .30 deepest hips, .60 supported hold, .83 release, 1.23 idle.
 [0,1,3,4,-2,116,61,100,81,162,.97],
 [3,-1,6,7,1,117,70,107,79,171,.99],
 [6,-5,13,10,5,125,77,107,72,179,.99],
 [10,-8,17,8,7,129,77,110,70,183,.99],
 [16,-8,18,7,7,128,79,111,70,183,.99],
 [23,-7,17,8,5,126,77,109,72,181,.99],
 [31,-3,11,5,1,122,70,104,76,170,.98],
 [39,1,3,4,-2,116,61,100,81,162,.97],
]
func sword_guard(t:float):
    ready_pose()
    var k=curve(BLOCK,t)
    var q=t-float(guard_contact)
    # Contact is sampled from the unchanged guarding pose at q=0.
    # Release develops through the wrist and elbow first, then chest and
    # pelvis bend towards the planted rear foot. No recoil translation.
    var hand_yield=w(0.,1.8,q)*w(10.,3.1,q)
    var shoulder_yield=w(.25,2.3,q)*w(11.,3.6,q)
    var settle=w(1.,3.6,q)*w(12.,4.4,q)
    hips=Vector2(k[1]-10.2*settle,k[2]+6.5*settle)
    pitch=(k[3]-11.2*shoulder_yield+2.2*settle)*R
    tilt=(k[4]+7.2*settle)*R
    main=Vector2(k[5]-8.1*hand_yield-3.*settle,k[6]+2.8*hand_yield+2.8*settle)
    alt=Vector2(k[7]-3.6*shoulder_yield-2.2*settle,k[8]+2.*shoulder_yield)
    angle=k[9]+5.5*hand_yield
    project=k[10]
    collar=Vector2(-5.5,3.2)*shoulder_yield
    torque=-.14*shoulder_yield
    load=.91+.06*settle
    near_contact="AB"
    if t<3.:transition(w(0,3,t))
func sword_guard_active()->bool:
    return state=="guard" and age_at_step>=6 and age_at_step<=25
func absorb_guard():
    guard_contact=age_at_step


func start_move(key,room=999.):
    enter(key)
    base_x=x
    if key=="cut":
        age=0
        previous=take_state()
        if state=="cut":last_state="cut"
        action_id+=1
        range_factor=clampf(room/float(STEPS[combo].back()[1]),0.,1.)
    if key=="drift":range_factor=clampf(room/139.,0.,1.)
    if key=="snap":deflect_frame=-1;snap_absorb=-1
    if key=="guard":guard_contact=-100
    if key=="air":launch_dir=facing

func attack_track(t,room):
    ready_pose()
    var end=CUTS[combo].back()[0]
    var v=curve(CUTS[combo],t)
    body(v)
    main=vec(v,7)
    alt=vec(v,9)
    width=v[11]
    angle=v[12]
    project=v[13]
    edge=v[14]
    collar=vec(v,15)
    torque=v[17]*R
    impulse=v[18]
    var s=curve(DONOR_STEPS[combo] if source_strike else STEPS[combo],t)
    var dx=s[1]*range_factor
    x=base_x+dx*facing
    rear=A+Vector2(s[2]*range_factor-dx,-s[3])
    front=B+Vector2(s[4]*range_factor-dx,-s[5])
    rear_roll=s[3]*.043
    front_roll=-s[5]*.025
    near_contact=("A" if s[3]<.01 else "")+("B" if s[5]<.01 else "")
    load=.9
    useB=1.
    if t<3.: transition(w(0,3,t))
    if source_strike:UAL2.move(self,t,combo)
    var active=DONOR_ACTIVE[combo] if source_strike else ACTIVE[combo]
    if t>=active[0] and t<=active[1]:swing=combo+1
    if t==active[0]-2:sound_ids.append(["swing_a","swing_b","finish"][combo])
    if t==([7,4,13][combo] if source_strike else [8,6,15][combo]):sound_ids.append("step2")
    if t>end:
        var u=w(end,end+RECOVER[combo],t)
        hips=hips.lerp(Vector2(1,3),u)
        pitch=lerpf(pitch,4.*R,u)
        tilt=lerpf(tilt,-2.*R,u)
        coil=lerpf(coil,1.,u)
        look=lerpf(look,-2.*R,u)
        angle=lerpf(angle,162.,u)
        edge=lerpf(edge,180.,u)
        main=main.lerp(Vector2(116,61),u)
        alt=alt.lerp(Vector2(100,81),u)
        width*=1.-u
        collar*=1.-u
        torque*=1.-u
        impulse*=1.-u

func evade(t):
    if carrying:ready_pose()
    var r=curve(BURST,t)
    var lean=w(0,6,t)*w(24,14,t)
    x=base_x+facing*range_factor*r[1]
    hips=Vector2(6.*lean,r[2])
    pitch=r[3]*R
    look=-pitch*.38
    tilt=-.16*lean
    rear=A+Vector2(-17.*lean,-r[4])
    front=B+Vector2(16.*lean,-r[5])
    rear_roll=.52*lean
    front_roll=-.15*lean
    near_contact="A" if t<5 else "B" if t>=16 else ""
    if carrying:
        angle=162.+lean*28.
        main=main.lerp(Vector2(148,87),lean)
    else:
        main=C.lerp(Vector2(62,58),lean)
        useA=lean
    alt=D.lerp(Vector2(145,45),lean)
    useB=lean
    if t==4:sound_ids.append("swing_b")
    if t==16:sound_ids.append("land")

func is_free():
    return state in ["run","rest","idle"] or (state=="brake" and age>=5)

func play(axis,command,room):
    firing=false
    donor_tick=-1.
    donor_elbows.clear()
    var previous_x=x
    if is_free():
        base_x+=640.-x
        x=640.
        previous_x=x
    var spent=false
    if state=="cut" and age>=CUTS[combo].back()[0]:
        if command=="slash" and combo<2:
            combo+=1
            start_move("cut",room)
            spent=true
        elif age>=CUTS[combo].back()[0]+RECOVER[combo] or (command in ["counter","dash"] and age>=CUTS[combo].back()[0]+3):
            enter("rest")
    elif state=="guard" and age>=40:
        enter("rest")
    elif (state=="snap" and age>=23) or (state=="drift" and age>=24) or (state=="flinch" and age>=15):
        enter("rest" if carrying else "idle")
    elif state=="unlock" and age>=13:
        carrying=true
        combo=0
        start_move("cut",room)
        spent=true
    if is_free() and not spent:
        match command:
            "slash":
                combo=0
                start_move("cut" if carrying else "unlock",room)
                spent=true
            "jump":
                start_move("air")
                air_speed=axis*minf(5.2,maxf(absf(speed/60.),2.))
                spent=true
            "guard":
                if carrying:
                    start_move("guard")
                    spent=true
            "counter":
                start_move("snap")
                spent=true
            "dash":
                start_move("drift",room)
                spent=true
            "swap":
                request("swap")
                spent=true
    if state in ["cut","unlock","snap","drift","flinch","guard"]:
        clean()
        match state:
            "cut":attack_track(age,room)
            "guard":sword_guard(age)
            "unlock":
                opening(age*2.5)
                # Remap original 30-tick cues into the shorter combat variant.
                sound_ids.clear()
                if age==4:sound_ids.append("unsling")
                if age==6:sound_ids.append("draw")
                if age<4:transition(w(0,4,age))
            "snap":
                if phase5_guard: deflect_frame=-1
                retort(minf(44.,age*2.))
                if phase5_guard:
                    # Keep a bend in the supporting arm instead of driving
                    # the prop beyond the overlap volume of the two actors.
                    alt.x-=31.*w(10.,16.,age*2.)*w(30.,22.,age*2.)
                    if snap_absorb>=0:
                        var load0:float=curve([[0,0],[1,.59],[3,1.],[6,.60],[10,0.]],float(age-snap_absorb))[1]
                        hips+=Vector2(-5.3,5.2)*load0
                        pitch-=.14*load0
                        alt+=Vector2(-6.3,4.2)*load0

                sound_ids.clear()
                if age==4:sound_ids.append("unsling")
                if age==19:sound_ids.append("locket")
                firing=age==9
                if firing:sound_ids.append("report")
            "drift":evade(age)
            "flinch":
                if carrying:ready_pose()
                var recoil=w(0,3,age)*w(15,4,age)
                pitch=-.20*recoil
                hips=Vector2(-7.,13.)*recoil
                x=base_x-facing*recoil*15.
                if age<5: transition(w(0,5,age))
        y=0.
        speed=(x-previous_x)*60.*facing
        age_at_step=age
        age+=1
    else:
        if state=="air" and age>2 and age<44:air_speed=move_toward(air_speed,axis*5.2,.62)
        if state=="air" and command=="slash" and age>6 and age<=30 and carrying and air_cut<0:
            air_cut=age
            action_id+=1
            spent=true
        tick(axis,"")
        if state=="air" and air_cut>=0:
            var n=age_at_step-air_cut
            var q=curve([[0,116,56,171,4,0],[4,82,13,36,-10,-.51],[7,127,29,99,8,.37],[10,145,78,196,26,1.4],[13,123,94,222,22,-.4],[20,116,56,163,7,0]],n)
            var u=w(0,3,n)*w(20,13,n)
            main=main.lerp(Vector2(q[1],q[2]),u)
            angle=lerpf(angle,q[3],u)
            pitch=lerpf(pitch,q[4]*R,u)
            impulse=q[5]
            collar=Vector2(10,-4)*u
            if n==5:sound_ids.append("swing_a")
            if n>=7 and n<=12:swing=1
        if state!="air":air_cut=-1
    end_tick()
    return [x-previous_x,spent]

