extends Node
## Authored joint targets, inertial channels and foot contacts. One tick is one
## 60-Hz physics step; the timeline never selects whole-body pose sprites.
## This is an AnimationPlayer-driven scalar clock with shape-preserving
## piecewise Hermite key interpolation for the physical control handles.
const REPRISE=preload("res://Reprise.gd")
const RUN=preload("res://RunCycle.gd")
const WALK09=preload("res://LowWalk09.gd")
const HIP=Vector2(92,77)
const A=Vector2(67,141)
const B=Vector2(111,141)
const C=Vector2(71,87)
const D=Vector2(112,87)
const R=PI/180.
const PERIOD=24
const VELOCITY=264.
const DURATIONS={"draw":30,"stow":27,"three":82,"rebut":44,"pivot":16,"air":58,"brake":15,"reprise":REPRISE.STEP_TICKS}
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
var front_attitude=0.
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
    front_attitude=0.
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

func opening(t):
    if opening_for_reprise:
        reprise_opening(t)
        return
    # Call -> seat -> closed fingers -> guided travel -> clear -> guard.
    # The free hand pose is blended *to a measured socket*, never to a
    # pre-baked hilt coordinate. The slide begins only after 3 seated ticks.
    var m=curve([
        [0,  0,0,  0,0, 0, 0,  71,87,112,87],
        [4, -2,2, -3,1, 0, 0,  84,75,111,85],
        [8, -2,3, -4,2,-1, 1,  96,58,111,82],
        [11,-1,3, -2,1,-1, 1,  98,55,110,82],
        [15, 1,4,  3,0, 1,-3, 111,45,105,80],
        [18, 3,5,  6,-2,2,-4, 123,43, 98,81],
        [21, 3,5,  6,-2,1,-5, 132,53, 95,82],
        [23, 3,5,  6,-2,1,-4, 131,54, 95,82],
        [25, 2,4,  5,-2,1,-3, 122,56, 97,81],
        [30, 1,3,  4,-2,1,-2, 116,61,100,81]],t)
    body(m)
    look=m[6]*R
    main=vec(m,7)
    alt=vec(m,9)
    useA=w(0,7,t)
    useB=.84*w(0,13,t)
    take=w(4,10,t)
    collar=Vector2(6,-4)*w(0,10,t)*w(30,19,t)
    torque=-.07*w(0,10,t)*w(30,19,t)
    lock=w(4,8,t)*w(21,18,t)
    slide=w(11,18,t)
    armed=t>=10
    load=w(0,8,t)*.62
    var b=curve([[0,-34,1,0],[15,-34,.51,0],[18,-29,.414,0],[20,-4,.34,13],[21,21,.28,34],[22,56,.28,58],[23,82,.42,83],[24,111,.67,110],[26,148,.93,155],[28,161,.96,176],[30,162,.97,180]],t)
    angle=b[1];project=b[2];edge=b[3]
    if age==10:sound_ids.append("unsling")
    if age==13:sound_ids.append("draw")

func reprise_opening(t):
    # U only: the hand reaches the independent hilt first; tension is
    # released along the actual scabbard guide before the exterior arc.
    var pose_key=curve([[0,0,0,0,0,0,0,71,87,112,87],
        [4,-3,1,-6,3,-2,2,85,74,109,91],
        [8,-4,3,-9,4,-3,4,99,55,105,92],
        [12,-5,5,-8,4,-4,5,105,50,102,93],
        [16,-8,8,-9,4,-4,5,127,53,97,93],
        [17,-8,8,-9,4,-4,5,134,61,96,94],
        [18,-7,9,-8,3,-4,5,141,72,93,95],
        [19,-6,9,-7,3,-4,5,145,77,91,95],
        [21,-4,10,-4,2,-2,3,146,78,91,94],
        [23,-2,8,1,-2,0,1,146,76,93,91],
        [25,1,6,6,-3,1,-1,142,77,94,86],
        [30,1,3,4,-2,1,-2,116,61,100,81]],t)
    body(pose_key)
    main=vec(pose_key,7);alt=vec(pose_key,9)
    useA=w(0,7,t);useB=.84*w(0,13,t)
    take=w(4,10,t)
    lock=w(4,8,t)*w(20,16,t)
    collar=Vector2(7.,-2.)*w(14,19,t)*w(28,23,t)
    slide=w(10.5,16.25,t)
    armed=t>=10
    load=.68*w(0,8,t)
    var q=curve([[0,-34,1.,0],[16,-34,.82,0],[18,-47,.76,11],[20,-60,.76,26],
        [22,-88,.82,46],[23,-113,.89,72],[25,-151,.96,120],
        [27,-187,.97,164],[30,-198,.97,180]],t)
    angle=q[1];project=q[2];edge=q[3]
    if age==10:sound_ids.append("unsling")
    if age==13:sound_ids.append("draw")

func closing(t):
    # Fold from the open guard in front of the silhouette, turn the plane,
    # re-engage the mouth high, then seat in one stroke and release.
    ready_pose()
    var m=curve([
        [0,  1,3,  4,-2, 1,-2, 116,61,100,81],
        [4,  2,3,  6,-2, 2,-3, 123,59, 97,80],
        [8,  2,5,  8,-3, 2,-5, 127,51, 95,78],
        [11, 1,5,  6,-2, 2,-4, 122,43, 98,79],
        [14, 0,4,  3, 0, 1,-2, 119,40,104,81],
        [18,-1,3, -2, 1,-1, 2,  96,52,108,82],
        [21,-1,2, -2, 1, 0, 2,  91,58,109,84],
        [24, 0,1, -1, 0, 0, 0,  79,75,111,86],
        [27, 0,0,  0, 0, 0, 0,  71,87,112,87]],t)
    body(m)
    look=m[6]*R
    main=vec(m,7);alt=vec(m,9)
    var b=curve([[0,162,.97,180],[3,162,.89,161],[6,133,.61,115],[8,71,.30,80],[10,1,.31,27],[13,-31,.414,0],[27,-34,1,0]],t)
    angle=b[1];project=b[2];edge=b[3]
    collar=Vector2(5,-4)*w(0,10,t)*w(26,16,t)
    torque=.08*w(0,9,t)*w(26,16,t)
    lock=w(10,13,t)*w(23,20,t)
    slide=w(18,13,t)
    armed=t<20
    take=w(24,20,t)
    useA=w(27,21,t)
    useB=.84*w(27,18,t)
    load=.62*w(27,15,t)
    if age==18:sound_ids.append("locket")

func body(m):
    hips=vec(m,1)
    pitch=m[3]*R
    tilt=m[4]*R
    coil=m[5]
    look=m[6]*R

# Local pose anchors authored in the source camera. x,y,pitch,hip roll,thorax
# shift, gaze, palm A, palm B, shoulder-width delta. The rhythm of the first
# two cuts is not reused for the horizontal finale.
# COMPOSITION R2. Keys correspond to docs/pose-design.md, not an atlas.
# Position, lumbar angle, twist, collar, gaze, both palms, frontal plane.
# The pelvis starts travelling before the thorax. The thorax crests before
# the gloved hand. Elbow/reach, prop and feet are then solved, not spun.
const CHORD=[
 [0,   1, 3,  4,-2, 1,-2,116,61,100,81, .00],
 [4,  -4, 6, -2, 2,-1, 1,112,48,112,74,-.05],
 [7,  -6,10, -8, 5,-2, 3,105,28,120,64,-.09],
 [9,  -4,11, -9, 1,-2, 4,107,20,124,61,-.09],
 [11,  1,12, -2,-6, 0, 1,118,24,118,65,-.04],
 [12,  5,12,  8,-8, 2,-3,130,35,109,72, .01],
 [14,  7,15, 21,-9, 5,-9,138,69, 91,79, .08],
 [16,  7,17, 25,-7, 5,-11,131,84,80,84, .11],
 [19,  5,17, 23,-4, 4,-10,118,95,81,86, .11],
 [22,  3,15, 20, 1, 2,-9,112,94, 89,81, .09],
 [24,  2,11, 18, 6, 2,-8,120,86, 92,80, .05],
 [26,  4, 7, 13, 8, 4,-6,134,71, 92,84, .00],
 [28,  6, 4,  7, 7, 4,-4,138,47, 98,82,-.04],
 [30,  5, 2,  0, 5, 2,-2,126,22,108,76,-.06],
 [32,  3, 2, -6, 4, 1, 1,114,12,117,70,-.08],
 [34,  0, 3, -9, 3,-1, 3,107,11,120,66,-.09],
 [36, -3, 7,-11, 4,-2, 4, 91,13,124,61,-.11],
 [38, -6,10,-12, 7,-3, 4, 67,19,125,59,-.13],
 [41, -8,14,-10, 9,-4, 3, 46,46,124,61,-.14],
 [43, -7,16, -9, 9,-4, 3, 46,61,123,65,-.14],
 [46, -4,18, -5, 3,-3, 1, 53,72,123,68,-.14],
 [48,  2,19,  0,-5,-1,-3, 68,79,117,73,-.10],
 [50,  6,20, 10,-10,1,-6, 98,80,106,80,-.03],
 [52,  9,21, 23,-12,5,-11,132,72,86,85, .06],
 [54,  9,21, 29,-10,6,-13,143,64,76,79, .11],
 [56,  9,20, 31,-9, 6,-14,146,61,73,75, .11],
 [59,  8,19, 30,-8, 6,-14,144,64,73,76, .10],
 [62,  7,18, 27,-6, 5,-12,139,73,73,78, .08],
 [65,  6,16, 22,-4, 4,-11,134,82,76,82, .06],
 [69,  5,12, 16,-3, 3,-7,121,87, 89,82, .04],
 [74,  3, 7,  9,-3, 2,-4,111,75, 96,80, .02],
 [82,  1, 3,  4,-2, 1,-2,116,61,100,81, .00]]
# Shoulder girdle protraction (x, y), intercostal twist in degrees and
# residual acceleration of the costume.  The off-side sleeve countershifts.
const CLAVICLE=[
 [0,0,0,0,0],[4, 3,-1,-3,-.22],[8, 8,-6,-7,-.56],
 [10,10,-7,-8,-.40],[12,9,-5,1,.44],[14,7,-2,9,1.],
 [17,4,1,7,.56],[21,2,3,4,-.22],[23,3,1,4,-.12],
 [26,6,0,5,.33],[28,9,-1,2,.51],[31,9,-6,-3,.18],
 [34,9,-9,-7,-.30],[37,8,-6,-9,-.37],[40,1,0,-9,-.59],
 [44,-4,2,-10,-.37],[47,-3,3,-8,.09],[50,1,1,0,.44],
 [52,7,-2,9,.92],[54,9,-4,12,1.2],[56,10,-4,12,1.],
 [59,8,-2,10,-.9],[63,6,1,7,-.6],[68,3,2,4,-.26],[75,1,0,1,.17],[82,0,0,0,0]]
const SWORD=[
 [0,162,.97,180],[4,123,.89,180],[7,80,.92,180],[9,57,.94,180],[10,60,.96,180],
 [11,78,.98,180],[12,110,1.,180],[14,167,1.,180],[16,201,1.,180],
 [18,210,.98,178],[20,211,.97,146],[22,212,.95,83],[24,205,.98,18],
 [25,199,1.,0],[26,185,1.,0],[28,140,1.,0],[30,90,.99,0],
 [32,66,.97,0],[34,58,.94,0],[36,42,.90,11],[38,29,.92,40],
 [41,17,.96,93],[44,1,.99,149],[46,-7,1.,174],[48,-11,1.,180],
 [51,0,.95,180],[55,0,1.,180],[60,194,1.,180],[63,200,.98,180],
 [69,208,.89,180],[75,181,.84,180],[80,164,.94,180],[82,162,.97,180]]
# No mirror. Traverse a positive ellipse and retain a visible thickness at
# the optical crossing. The outstretched end point outlasts the first two.
const FINISH=[
 [48,0,-11],[49,14,-6],[50,36,-3],[51,61,0],[52,82,3],
 [53,100,4],[54,121,2],[55,145,1],[56,169,1],[57,187,4],
 [58,202,9],[60,205,20]]
const TRANSPORT=[[0,0],[7,0],[10,4],[12,10],[15,18],[19,20],[23,20],
 [26,22],[31,29],[35,31],[43,31],[46,33],[49,41],[51,47],[53,54],[55,63],
 [58,72],[61,74],[70,76],[82,76]]
# Planted controls are written once in sequence/world space. Legs follow
# independently; there is no shared airborne tick during the ground trio.
const RAIL_A=[[0,0,0],[18,0,0],[21,11,7],[23,24,5],[25,29,0],
 [33,29,0],[36,37,7],[38,48,5],[40,54,0],[61,54,0],
 [65,54,0],[69,68,6],[72,76,0],[82,76,0]]
const RAIL_B=[[0,0,0],[4,0,0],[7,8,8],[10,25,10],[12,31,0],
 [42,31,0],[46,50,11],[48,68,9],[50,76,0],[82,76,0]]
func trio(t):
    ready_pose()
    var m=curve(CHORD,t)
    body(m);main=vec(m,7);alt=vec(m,9);width=m[11]
    var c=curve(CLAVICLE,t)
    collar=vec(c,1);torque=c[3]*R;impulse=c[4]
    var b=curve(SWORD,t)
    angle=b[1];project=b[2];edge=b[3]
    var dx=curve(TRANSPORT,t)[1]
    # A wall clips the stride instead of sliding a planted ankle through it.
    var available=1075.-base_x if facing==1 else base_x-205.
    var space=clampf(available/76.,0.,1.)
    dx*=space
    x=base_x+dx*facing
    var travel=curve(RAIL_A,t)
    var plant=curve(RAIL_B,t)
    rear=A+Vector2(travel[1]*space-dx,-travel[2])
    front=B+Vector2(plant[1]*space-dx,-plant[2])
    rear_roll=travel[2]*.043
    front_roll=-plant[2]*.030
    near_contact=("A" if travel[2]<.015 else "")+("B" if plant[2]<.015 else "")
    ground_role="load" if t<10. else "step" if t<15. else "drop" if t<23. else "lift" if t<34. else "coil" if t<47. else "transfer" if t<52. else "release" if t<60. else "settle"
    load=.62+.38*w(0,7,t)*w(82,70,t)
    useB=.84+.16*w(0,9,t)*w(82,67,t)
    if t>=48. and t<=60.:
        var sweep=curve(FINISH,t)
        var q=sweep[1]*R
        var span=Vector2(cos(q),-sin(q)*.235)
        angle=rad_to_deg(span.angle())+sweep[2]
        if angle<0. and t>=53.:angle+=360.
        project=span.length()
    swing=1 if age>=12 and age<=17 else 2 if age>=25 and age<=31 else 3 if age>=52 and age<=60 else 0
    if age in [10,24,49]:sound_ids.append("swing_b" if age==24 else "swing_a" if age==10 else "finish")
    if age in [12,25,40,50,72]:sound_ids.append("step2" if age in [25,40,72] else "step1")

func retort(t):
    # A short overlapping double action. The off-hand discovers the outer
    # holster before the object changes parent. The shoulder absorbs the
    # matched counter-pulse. No shake is added to the world or camera.
    var m=curve([
        [0,0,0,0,0,0,0,71,87,112,87,0],
        [4,-1,3,-4,2,-2,1,65,79,91,75,-.05],
        [7,-2,5,-8,4,-3,4,60,75,69,73,-.1],
        [10,-1,5,-7,4,-3,4,59,74,67,73,-.1],
        [12,0,5,-4,2,-1,4,62,78,86,76,-.08],
        [14,1,6,0,0,0,1,65,79,109,74,-.04],
        [16,2,7,7,-4,2,-3,72,80,132,64,.01],
        [18,3,7,9,-4,3,-5,76,81,149,51,.02],
        [19,3,7,9,-4,3,-5,76,81,150,51,.02],
        [20,1,8,2,-1,1,-4,75,82,142,47,.01],
        [21,-1,9,-3,0,-1,0,72,82,131,39,0],
        [23,-2,8,-6,2,-2,2,70,82,126,36,-.04],
        [26,-1,7,-2,1,0,0,69,80,132,43,-.02],
        [29,0,6,1,0,0,-2,65,78,130,52,-.02],
        [32,0,5,0,2,-1,0,62,76,109,73,-.05],
        [35,-1,4,-7,3,-2,3,61,77,77,76,-.10],
        [37,-2,4,-7,3,-2,3,61,77,69,73,-.1],
        [40,-1,2,-3,2,-1,2,65,81,89,77,-.06],
        [44,0,0,0,0,0,0,71,87,112,87,0]],t)
    body(m);main=vec(m,7);alt=vec(m,9);width=m[11]
    useA=.85*w(0,6,t)*w(44,37,t)
    useB=w(0,5,t)*w(44,38,t)
    load=.92*w(0,7,t)*w(44,36,t)
    holster_lock=w(4,7,t)*w(13,10,t)+w(33,36,t)*w(40,38,t)
    pistol=w(3,9,t)*w(41,38,t)
    gun=curve([[0,98],[10,96],[12,54],[15,14],[18,8],[19,8],[20,-4],[22,-19],[24,-16],[27,1],[29,9],[32,31],[35,81],[37,96],[44,98]],t)[1]
    if age==9:sound_ids.append("unsling")
    if age==19:sound_ids.append("report")
    if age==38:sound_ids.append("locket")
    if deflect_frame>=0:
        var ct=at-deflect_frame
        if ct>=0 and ct<9:
            var recoil=[0.,1.40,2.1,-1.0,1.17,.63,-.30,.12,0.][ct]
            hips.x-=recoil
            hips.y+=absf(recoil)*.42
            alt.x-=recoil*1.6
            alt.y-=recoil*.77
            pitch-=recoil*.019
    if carrying:
        armed=true;slide=1.;take=1.
        useA=1.
        var q=curve([[0,116,61,162,.97],[5,101,82,194,.86],[10,96,88,198,.83],
            [17,111,91,192,.87],[23,97,87,199,.84],[33,96,88,196,.79],[38,103,82,190,.85],[44,116,61,162,.97]],t)
        main=vec(q,1)
        angle=q[3];project=q[4];edge=180.

func gallop():
    if get("phase4_pilot")==true and get("walk_pilot")==true and carrying:
        WALK09.update(self)
        return
    if get("phase4_pilot")==true:set("former_walk",false)
    RUN.update(self)

func land_air(t):
    # Anticipation and landing are animated; the flight path between them
    # is a continuous parabola, not an atlas change at apex.
    var m=curve([
        [0, 0,0,  0,0,0, 0,  71,87,112,87,67,141,111,141,0,0],
        [4,-2,9, 10,3,1,-5,  64,81,100,79,67,141,111,141,0,0],
        [6, 0,7, 13,1,2,-7,  66,77,106,74,69,141,111,141,0,0],
        [8, 1,0,  9,-3,1,-6, 76,69,119,65,76,141,108,141,5,3],
        [13,1,0,  7,-6,0,-6, 98,49,101,72,66,135,113,124,18,7],
        [21,2,3, 11,-5,2,-6,114,44, 93,79,59,121,115,108,31,13],
        [27,2,5, 13,-3,2,-5,114,49, 89,77,61,117,114,110,32,11],
        [32,2,5, 11,-1,1,-2,108,54, 95,75,63,119,115,116,32,8],
        [40,1,3,  5,-2,1, 0, 87,69,114,74,64,129,115,132,25,0],
        [46,0,2,  4,-1,1,-1, 72,79,119,74,69,138,112,140,8,0],
        [48,0,2,  6,-1,2,-1, 70,80,117,75,67,141,111,141,0,0],
        [51,2,13,16,-4,2,-5, 68,88,126,80,67,141,111,141,0,0],
        [54,1,7, 10,-2,1,-3, 69,89,119,83,67,141,111,141,0,0],
        [58,0,0,  0,0,0, 0,  71,87,112,87,67,141,111,141,0,0]],t)
    body(m);main=vec(m,7);alt=vec(m,9)
    rear=vec(m,11);front=vec(m,13)
    rear_roll=R*m[15];front_roll=R*m[16]
    useA=w(0,6,t)*w(58,51,t);useB=useA
    load=w(0,5,t)*w(58,52,t)
    # The in-place spring has time for a deeper dip; for a running takeoff
    # release the foot before body momentum would drag it beyond leg reach.
    var launch=8.
    if last_state=="run":
        var use_rear=previous.rear.y>previous.front.y
        var room=previous.rear.x-55. if use_rear else previous.front.x-66.
        launch=clampf(floor(room/maxf(.1,absf(air_speed)))-1.,1.,4.)
    if t>launch and t<48:
        var age_f=(t-launch)/(48.-launch)
        y=-536.*age_f*(1.-age_f)
        drop=(-32160./(48.-launch))*(1.-2.*age_f)
        near_contact=""
        grounded=false
    else:
        y=0.
    if age==int(launch):sound_ids.append("jump")
    if age==48:sound_ids.append("land")
    x+=air_speed
    if t>=42:air_speed=move_toward(air_speed,0.,.74)
    if t<=6:transition(w(0,6,t))
    if last_state=="run":torso_follow=w(7,0,t)
    if last_state=="run" and t<=18.:
        # Lock the actual last ground support when leaving a running stride.
        # Preserve the swing leg's upward path instead of sliding both feet
        # into a symmetric standing-jump pose for eight frames.
        var A_stance=previous.rear.y>previous.front.y
        var planted=previous.rear if A_stance else previous.front
        var swinging=previous.front if A_stance else previous.rear
        var flight_t=w(launch,17,t)
        var rise=w(0,8,t)
        var distance=(x-base_x)*facing
        var travel=minf(distance,absf(air_speed)*(launch+1.))
        var projected=Vector2(planted.x-travel,lerpf(planted.y,141.,w(0.,2.,t)))
        projected.y-=12.*w(launch,launch+4.,t)
        var swing_target=Vector2(114,118) if A_stance else Vector2(61,119)
        var lifted=swinging.lerp(swing_target,rise)
        var start_angle=previous.front_roll if A_stance else previous.rear_roll
        var rolled=lerpf(start_angle,.15 if A_stance else .55,rise)
        if A_stance:
            rear=projected.lerp(rear,flight_t)
            rear_roll=lerpf(0.,rear_roll,flight_t)
            front=lifted.lerp(front,flight_t)
            front_roll=lerpf(rolled,front_roll,flight_t)
        else:
            front=projected.lerp(front,flight_t)
            front_roll=lerpf(0.,front_roll,flight_t)
            rear=lifted.lerp(rear,flight_t)
            rear_roll=lerpf(rolled,rear_roll,flight_t)
        near_contact=("A" if A_stance else "B") if t<=launch else ""
    if carrying:
        armed=true;take=1.;slide=1.;angle=162.+sin(t*.099)*22.;project=.97;edge=180.
        main=Vector2(116,61)+Vector2(2.*sin(t*.18),-17.*sin(t*.054))
        useA=1.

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
    if get("phase4_pilot")==true and get("former_walk")==true:WALK09.stop(self,t)
    else:RUN.brakes(self,t)

func turning(t):
    var u=sin(t*PI/16.)
    var v=absf(1.-t/8.)
    var turn=1.-w(.095,.965,v)
    if t>=8.:facing=-last_face
    turnLean=-turn
    pitch=(-3.5*u+4.*sin(t*TAU/16.))*R
    # A short gathering pivot rather than an outward brace. Work in screen-left
    # and screen-right foot slots so the atlas facing handoff at tick 8 does not
    # move either planted foot. Foot move windows don't overlap at the centre.
    var start_left=-23. if last_face>0 else -21.
    var start_right=21. if last_face>0 else 23.
    var end_left=-21. if last_face>0 else -23.
    var end_right=23. if last_face>0 else 21.
    var gathered_left=-12.5 if carrying else -13.5
    var gathered_right=12.5 if carrying else 7.5
    var outer_in=w(.0,3.6,t)
    var inner_in=w(3.6,7.1,t)
    var outer_out=w(9.,12.45,t)
    var inner_out=w(12.45,16.,t)
    if not carrying:
        # Leave a real two-foot reception interval, then unload the old
        # leg. Only the raised foot follows its track; each plant is fixed.
        if last_face<0:
            outer_in=w(.0,3.22,t)
            inner_in=w(4.8,7.75,t)
            outer_out=w(9.5,12.45,t)
            inner_out=w(12.8,16.,t)
        else:
            outer_out=w(9.,11.86,t)
            inner_out=w(13.25,16.,t)
    var lx=lerpf(lerpf(start_left,gathered_left,inner_in),end_left,inner_out)
    var rx=lerpf(lerpf(start_right,gathered_right,outer_in),end_right,outer_out)
    var lf=3.2*(sin(inner_in*PI)+sin(inner_out*PI))
    var rf=3.2*(sin(outer_in*PI)+sin(outer_out*PI))
    var support_shift=-3.4*(sin(outer_in*PI)+sin(outer_out*PI))+3.4*(sin(inner_in*PI)+sin(inner_out*PI))
    hips=Vector2(support_shift*facing,2.7*u)
    tilt=sin(t*TAU/16.)*.065
    look=-pitch*.51
    width=.12*u
    rear=Vector2(90.+(lx if facing>0 else -rx),141.-(lf if facing>0 else rf))
    front=Vector2(90.+(rx if facing>0 else -lx),141.-(rf if facing>0 else lf))
    main=C.lerp(Vector2(69,85),u)
    alt=D.lerp(Vector2(111,85),u)
    load=.68*u
    useA=.47*u;useB=.47*u
    bank=-R*7.*u
    near_contact=("A" if ((lf if facing>0 else rf)<.03) else "")+("B" if ((rf if facing>0 else lf)<.03) else "")
    if not carrying:
        # Screen-right is the planted attitude from the approved independent
        # F556 art study. Enter after the gathering foot lifts, keep through
        # facing exchange in *screen space*, then walk out of it.
        front_attitude=w(3.8,7.,t)*(1.-w(9.25,14.,t))
        hips=hips.lerp(Vector2(4.9*facing,.34),front_attitude)
        tilt=lerpf(tilt,-facing*3.8*R,front_attitude)
        pitch=lerpf(pitch,facing*2.4*R,front_attitude)
        look=lerpf(look,1.*R,front_attitude)
        width=lerpf(width,.025,front_attitude)
        coil=.6*front_attitude
        load=lerpf(load,.16,front_attitude)
        main=main.lerp(Vector2(67.8,87.1) if facing<0 else Vector2(75.8,86.4),front_attitude)
        alt=alt.lerp(Vector2(104.2,86.4) if facing<0 else Vector2(112.2,87.1),front_attitude)
        useA=lerpf(useA,.44,front_attitude);useB=lerpf(useB,.45,front_attitude)
        var free_pitch=.09*front_attitude
        if facing<0:
            front_roll=free_pitch
            front.y-=maxf(Vector2(2.,19.).rotated(front_roll).y,Vector2(-3.,19.).rotated(front_roll).y)-19.
        else:
            rear_roll=-free_pitch
            rear.y-=maxf(Vector2(2.,19.).rotated(rear_roll).y,Vector2(-3.,19.).rotated(rear_roll).y)-19.
    if carrying:
        armed=true;take=1.;slide=1.;project=.97-.78*turn
        angle=lerpf(162.,95.,turn)
        edge=180.;useA=1.
        main=Vector2(116,61).lerp(Vector2(91,74),u)
    if t<5.:transition(w(0,5,t))

    if not carrying:
        ground_turn(t)

func ground_turn(t):
    # Positive "along" is the requested new heading, not the portrait side.
    # The adjustment boot gathers, holds and opens; the other sole only
    # makes a short turning adjustment once the gathered boot has caught us.
    # Start/end offsets are the untouched ground stance in the two headings.
    var along=-float(last_face)
    var gather=w(1.2,4.65,t)
    var adjust=w(6.8,9.15,t)
    var open=w(10.15,13.55,t)
    var lead=lerpf(lerpf(23.,5.7,gather),21.,open)
    var tail=lerpf(-21.,-23.,adjust)
    var ly=4.1*(sin(PI*gather)+sin(PI*open))
    var ty=2.8*sin(PI*adjust)
    var lead_is_a=along*facing<0.
    var lead_pt=Vector2(90.+lead*along*facing,141.-ly)
    var tail_pt=Vector2(90.+tail*along*facing,141.-ty)
    if lead_is_a:
        rear=lead_pt
        front=tail_pt
    else:
        front=lead_pt
        rear=tail_pt
    near_contact=("A" if ((ly if lead_is_a else ty)<.03) else "")+("B" if ((ty if lead_is_a else ly)<.03) else "")
    # During support, roll only the adjusting shoe and preserve its floor
    # point. The relaxed-foot sole compensation is redundant on this path.
    front_roll=0.
    rear_roll=0.
    var bias=-8.4*w(0.,2.5,t)+12.3*w(3.15,6.55,t)-10.5*w(7.9,10.55,t)+12.2*w(11.9,14.3,t)-5.6*w(14.35,16.,t)
    var sink=2.6*w(0.,2.4,t)-1.1*w(2.4,3.8,t)+2.35*w(4.55,6.5,t)-1.8*w(6.5,8.0,t)+2.5*w(8.85,10.5,t)-1.8*w(10.5,12.,t)+1.45*w(13.0,14.05,t)-4.2*w(13.9,16.,t)
    var neutral=(previous.hips.x*last_face+2.*last_face)*(1.-w(0.,5.5,t))+2.*facing*w(11.,16.,t)
    hips=Vector2((neutral+.83*bias*along)*facing-2.,lerpf(previous.hips.y,0.,w(0.,3.1,t))+sink)
    var hr=-2.3*w(0.,2.2,t)+5.6*w(3.0,6.15,t)-4.2*w(6.8,9.6,t)+3.1*w(11.6,14.2,t)-2.2*w(14.3,16.,t)
    var cr=-1.1*w(.4,2.9,t)+4.1*w(4.15,7.4,t)-3.4*w(8.8,11.3,t)+1.9*w(12.35,14.23,t)-1.5*w(13.95,16.,t)
    tilt=lerpf(previous.tilt,0.,w(0.,2.8,t))+hr*R*along*facing
    pitch=lerpf(previous.pitch,0.,w(0.,3.3,t))+cr*R*along*facing
    # Eyes pick up the new heading early, shoulder/chest continue their
    # delayed turn. A separate head atlas phase in the puppet does the yaw.
    var gaze=-1.0*w(1.0,2.6,t)+3.9*w(3.65,6.1,t)-2.0*w(7.1,10.0,t)-.9*w(12.9,15.6,t)
    look=gaze*R*along*facing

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
    if key=="air":air_speed=signf(speed)*minf(absf(speed)/60.,4.4)*facing
    if get("phase4_pilot")==true and key not in ["rest","brake"]:
        set("hold_walk_rest",false)
    if key=="run":
        if get("phase4_pilot")==true:set("former_walk",false)
        stride=RUN.initial_phase(self)
        previous_run_y=0.
    if key=="brake":brake_track=run_trace.duplicate(true)
    if key=="reprise":REPRISE.begin(self)
    if key=="rebut":deflect_frame=-1;parry_phase="seeking"
    if key=="rest" or key=="idle":guard_time=0
    if DURATIONS.has(key):
        clock.play(key)
        clock.seek(0.,true)
    else:clock.stop()

func request(key):
    if key=="":return
    if key=="swap":key="stow" if carrying else "draw"
    if key=="pivot" and state=="run":
        pending="pivot"
        enter("brake")
        return
    if key in ["three","reprise"] and not carrying:
        if state=="draw":pending=key;return
        pending=key
        key="draw"
    if state in ["idle","rest","run"] or (state=="brake" and age>=9):
        enter(key)
    elif state=="draw" and key in ["three","reprise"]:
        pending=key
    elif DURATIONS.has(state) and age>=DURATIONS[state]-9:
        pending=key

func tick(input_dir:int,order:String):
    var old_x=x
    if state in DURATIONS and age>DURATIONS[state]:
        if state=="draw":carrying=true
        if state=="stow":carrying=false
        enter("rest" if carrying else "idle")
    if pending!="" and state in ["idle","rest"]:
        var key=pending
        pending=""
        request(key)
    request(order)
    if input_dir>0 and x>=1075.-.001 or input_dir<0 and x<=205.+.001:input_dir=0
    if state in ["idle","rest","run"]:
        if input_dir!=0 and input_dir!=facing:
            enter("brake" if state=="run" else "pivot")
        elif input_dir!=0:enter("run")
        elif state=="run":enter("brake")
    clean()
    var t=float(age)
    if state in DURATIONS:
        clock.seek(t/60.,true)
        t=snappedf(sample_time,.001)
    match state:
        "run":gallop()
        "brake":stopping(t)
        "pivot":turning(t)
        "air":land_air(t)
        "draw":opening(t)
        "stow":closing(t)
        "three":trio(t)
        "reprise":REPRISE.pose(self,t)
        "rebut":retort(t)
        _:
            breathe()
            if get("phase4_pilot")==true and get("hold_walk_rest")==true and state=="rest":
                rear=get("stable_walk_feet")[0]
                front=get("stable_walk_feet")[1]
                load=.95
    if last_state=="run" and state in ["draw","rebut","three","stow","reprise"] and age<6:
        transition(w(0,6,t))
        torso_follow=w(6,0,t)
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

