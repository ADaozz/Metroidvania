extends RefCounted
## 返钟 / Reprise. A screen-side reinterpretation of the *return* movement
## visible just after 38.46s in the specified game video, not the 3D camera
## trajectory or asset. Facing is unchanged between the two launches.
const BOUND=preload("res://TravelBounds.gd")
const STEP_TICKS=68
const ADVANCE=132.
const AWAY=204.
const LINGER=23.
const TURN=36.
const END=47.
const A=Vector2(67,141)
const B=Vector2(111,141)
const H=[
[0,1,3,4,-2,1,-2,116,61,100,81,.00],
 [4,-5,10,-8,6,-4,4,110,78,114,88,-.07],
 [8,-12,23,-13,8,-5,6,95,94,126,92,-.12],
 [10,-5,26,-1,4,-2,5,101,96,129,94,-.10],
 [12,9,19,17,-5,1,-5,112,91,114,90,.02],
 [13,12,15,22,-6,3,-7,115,83,105,92,.05],
 [14,15,11,26,-8,5,-8,117,84,97,94,.08],
 [16,15,15,39,-13,9,-12,107,74,82,92,.13],
 [17,16,15,37,-11,8,-11,111,66,79,93,.13],
 [18,15,19,37,-12,8,-11,128,83,80,89,.13],
 [19,15,22,34,-11,8,-11,147,82,81,89,.11],
 [22,7,20,19,-7,5,-6,132,74,101,87,.04],
 [24,-1,22,-6,4,-1,2,118,74,119,86,-.06],
 [27,-10,16,-20,8,-5,8,105,62,124,79,-.12],
 [30,-12,12,-22,9,-6,10,110,52,121,75,-.13],
 [33,-14,22,-15,5,-4,7,114,58,120,83,-.08],
 [35,-13,29,-7,5,-3,7,116,68,122,92,-.06],
 [37,-3,26,13,-2,2,-3,112,76,111,92,-.02],
 [39,11,18,29,-8,5,-10,126,79,90,93,.07],
 [41,15,17,40,-13,9,-15,147,87,76,94,.13],
 [43,18,23,43,-14,10,-16,155,89,69,92,.15],
 [46,14,27,38,-12,9,-15,149,87,70,91,.13],
 [49,10,24,31,-8,6,-11,142,87,75,88,.10],
 [54,6,16,22,-6,4,-9,131,86,87,84,.05],
 [59,3,9,12,-4,2,-5,119,75,96,82,.03],
 [64,1,5,6,-3,1,-3,116,65,99,81,.0],
 [68,1,3,4,-2,1,-2,116,61,100,81,.0
 ]]
const CLAV=[
 [0,0,0,0,0],[6,1,2,-7,-.23],[9,-2,4,-11,-.62],
 [12,3,2,2,.63],[14,7,-2,6,.90],[17,10,-7,9,.34],[20,9,-7,5,-.38],
 [23,4,-6,-4,-.62],[26,1,-4,-9,-.71],[30,1,-5,-13,-.40],[32,2,-8,-13,-.74],
 [34,3,-8,-11,-.24],[36,6,-6,-3,.56],[38,9,-3,8,1.10],[41,11,-2,13,1.28],
 [44,12,-2,12,-.98],[45,13,-1,13,-1.22],
 [49,10,0,11,-.64],[53,6,1,7,-.21],[58,1,1,2,.15],[68,0,0,0,0]]
const W=[
 [0,162,.97,180],[6,185,.88,180],[9,215,.90,177],[12,212,.95,161],
 [14,271,.68,145],[15,274,.74,134],[16,267,.81,123],[17,256,.87,102],[18,222,.99,83],[19,194,1.,64],[20,158,.96,44],
 [22,144,.94,24],[24,200,.91,10],[26,252,.87,0],[28,297,.90,0],
 [30,328,.89,0],[33,334,.91,0],[35,329,.93,0],[37,331,.98,12],
 [39,321,.95,40],[40,292,.85,79],[41,246,.79,113],[42,211,.90,144],
 [43,199,.96,171],[44,195,1.,180],[47,202,1.,180],[52,205,.97,180],
 [57,190,.9,180],[62,169,.95,180],[68,162,.97,180]]

const COUNTER_PUMP=[
 [0,102,32.],[4,72,29.],[7,34,27.],[9,28,26.],[10,34,25.],[11,53,25.],
 [13,94,28.],[15,126,29.],[17,129,30.],[19,114,29.],[21,96,29.],
 [24,60,29.],[26,41,28.],[29,23,27.],[31,34,28.],[32,51,29.],
 [34,85,27.],[35,108,27.],[36,133,27.],[37,150,29.],[38,165,32.],
 [40,176,34.],[42,175,35.],[45,165,34.],[48,155,32.],[51,141,30.],
 [55,127,29.],[59,115,28.],[64,106,31.],[68,102,32.]]
const PULSE_IN=[
[0,0.],[8,0.],[10,1.],[12,9.],[14,33.],[16,70.],[18,107.],[20,128.],[22,132.],[23,132.]]
const PULSE_OUT=[
[23,0.],[25,4.],[26,16.],[28,56.],[30,109.],[32,160.],[33,183.],[34,201.],[35,204.]]
const PULSE_BACK=[
[35,0.],[36,0.],[37,.021],[38,.081],[39,.19],[40,.34],[41,.52],[42,.72],[43,.90],[44,.98],[45,1.],[68,1.]]
const FOOT_A=[
 [0,67,141,0],[7,67,141,0],[11,65,141,0],[12,58,138,.16],[14,51,133,.40],
 [16,43,127,.55],[18,48,128,.43],[20,59,130,.33],[22,68,141,0],
 [24,67,141,0],[26,62,136,.14],[28,70,124,.25],[30,74,123,.34],
 [32,57,131,.06],[34,51,137,0],[35,55,141,0],[37,55,141,0],
 [38,51,136,.20],[40,46,124,.36],[42,49,127,.38],[44,47,134,.20],
 [46,54,137,.09],[47,55,141,0],[55,55,141,0],[61,55,141,0],[62,59,136,.14],[63,64,137,.11],
 [64,67,141,0],[68,67,141,0]]
const FOOT_B=[
 [0,111,141,0],[6,111,141,0],[8,118,136,.02],[10,127,127,-.03],
 [12,132,119,.07],[14,145,124,-.09],[16,150,131,-.13],[18,146,141,0],
 [20,142,141,0],[24,142,141,0],[25,134,136,-.12],[28,126,130,.05],
 [30,120,118,.22],[32,108,118,.19],[34,109,133,.10],[35,116,141,0],
 [36,116,141,0],[38,122,131,.11],[40,138,128,.05],[42,154,133,-.09],
 [44,151,135,-.10],[46,148,141,0],[54,148,141,0],[57,131,133,.17],[60,110,141,0],[68,110,141,0]]
const A_FOOT=[[0,11],[22,24],[35,37],[47,61],[64,68]]
const B_FOOT=[[0,6],[18,24],[35,36],[46,54],[60,68]]

static func begin(p) -> void:
    p.veer_start=p.x
    p.veer_near=p.x
    p.veer_turn=p.x
    p.veer_pins={}
    p.veer_air=0.
    p.veer_phase=-1
    p.veer_compact=false
    p.veer_ground_speed=0.
    p.veer_last={}

static func travel(p,t:float) -> void:
    var f=float(p.facing)
    var mode="approach" if t<LINGER else "out" if t<TURN else "return"
    var anchor=p.veer_start
    var want=p.x
    if mode=="approach":
        want=anchor+f*float(p.curve(PULSE_IN,t)[1])
    elif mode=="out":
        if p.veer_phase<1:
            p.veer_near=p.x
            var behind=BOUND.allowance(Vector2(p.x,616.),-f,p.lane_solids,p.lane_actor)
            p.veer_compact=behind.room<21.
        anchor=p.veer_near
        want=anchor if p.veer_compact else anchor-f*AWAY*smoothstep(23.,35.,t)
    else:
        if p.veer_phase<2:p.veer_turn=p.x
        anchor=p.veer_turn
        want=lerpf(p.veer_turn,p.veer_near,smoothstep(37.,47.,t)) if t<=END else p.x
    p.veer_phase=0 if mode=="approach" else 1 if mode=="out" else 2
    var attempted=want-p.x
    var direction=f if absf(attempted)<.0001 else signf(attempted)
    var cap=BOUND.allowance(Vector2(p.x,616.),direction,p.lane_solids,p.lane_actor)
    var advance=direction*minf(absf(attempted),cap.room)
    var stop=cap.kind if absf(advance)+.001<absf(attempted) else ""
    if mode=="approach" and (want-p.x)*f<0.:advance=0.
    if mode=="out" and (want-p.x)*f>0.:advance=0.
    if mode=="return" and (want-p.x)*f<0.:advance=0.
    p.x+=advance
    p.travel_proof={"path":mode,"wanted":snappedf(attempted,.002),"used":snappedf(advance,.002),"blocked":stop,
        "front_limit":snappedf(cap.boundary,.002),"wall_x":snappedf(cap.obstacle_x,.002),
        "start":p.veer_start,"near":p.veer_near,"turn":p.veer_turn,"frame":int(t),
        "planned":snappedf(want,.002),"in_place":p.veer_compact}
    p.veer_ground_speed=advance

static func place(p,k:String,t:float) -> Array:
    var near=k=="A"
    var a=p.curve(FOOT_A if near else FOOT_B,t)
    var schedule=A_FOOT if near else B_FOOT
    var planted=-1
    for i in schedule.size():
        if t>=schedule[i][0] and t<=schedule[i][1]:planted=i
    var target=p.vec(a,1)
    if p.veer_compact and near and t>=23. and t<=43.:
        planted=1
    if p.veer_compact and t>=23. and t<=43. and not near:
        target=Vector2(120.,maxf(130.,target.y))
    if p.travel_proof.blocked in ["solid","ledge"]:
        var b=float(p.travel_proof.wall_x)
        var s=signf(b-p.x)
        var world=p.x+p.facing*(target.x-90.)
        if s*(world-b)>-11.:target.x=90.+p.facing*(b-11.*s-p.x)
    # Hold an actual support in world coordinates. At takeoff blend from
    # its prior pin; a constrained root therefore cannot drag the sole,
    # nor can a blocked return put both feet at its planned world target.
    var foot=p.veer_pins.get(k,{"id":-1,"x":p.x+p.facing*(target.x-90.),"launched":-999.})
    if planted>=0:
        if foot.id!=planted:
            foot.x=p.x+float(p.facing)*(target.x-90.)
            foot.id=planted
        target=Vector2(90.+float(p.facing)*(foot.x-p.x),141.)
        p.veer_pins[k]=foot
        return [target,0.,true]
    if foot.id>=0:
        foot.id=-1
        foot.launched=t
    if t-foot.launched<2.25:
        var present=90.+float(p.facing)*(foot.x-p.x)
        target.x=lerpf(present,target.x,smoothstep(0.,2.25,t-foot.launched))
    # During takeoff the old planted print influences direction, not
    # actual leg length. Limit only the floating target on its hip ellipse.
    var hip=Vector2((86. if near else 99.)+p.hips.x,78.+p.hips.y)
    var rise=clampf(target.y-hip.y,-61.,61.)
    var span=sqrt(65.2*65.2-rise*rise)
    target.x=hip.x+clampf(target.x-hip.x,-span,span)
    p.veer_pins[k]=foot
    return [target,a[3],false]

static func pose(p,t:float) -> void:
    p.ready_pose()
    travel(p,t)
    var a=p.curve(H,t)
    var q=p.curve(CLAV,t)
    var w=p.curve(W,t)
    p.body(a)
    p.main=p.vec(a,7)
    p.alt=p.vec(a,9)
    var offhand=p.curve(COUNTER_PUMP,t)
    p.travel_proof["off_hand_arc"]=[offhand[1],offhand[2],smoothstep(0.,5.,t)*(1.-smoothstep(62.,68.,t))]
    p.width=a[11]
    p.collar=p.vec(q,1);p.torque=q[3]*PI/180.;p.impulse=q[4]
    p.useA=1.
    p.useB=lerpf(.84,1.,smoothstep(1.,8.,t)*(1.-smoothstep(54.,68.,t)))
    p.angle=w[1];p.project=w[2];p.edge=w[3]
    var stop:String=p.travel_proof.blocked
    if not stop.is_empty():
        p.impulse*=.83
        p.hips.x-=1.7*minf(1.,absf(p.travel_proof.wanted-p.travel_proof.used)*.15)
        p.hips.y+=2.2*smoothstep(0.,8.,absf(p.travel_proof.wanted-p.travel_proof.used))
    var relative_out=absf(p.x-p.veer_near)
    var b_ack=absf(p.veer_turn-p.veer_near)
    var arc=0.
    if t>=12. and t<18.:
        arc=4.4*sin(PI*clampf((t-12.)/6.,0.,1.))*clampf(absf(p.x-p.veer_start)/23.,0.,1.)
    if t>=25. and t<35.:
        arc=11.*sin(PI*clampf((t-25.)/10.,0.,1.))*clampf(relative_out/27.,0.,1.)
    if t>=38. and t<46.:
        arc=9.2*sin(PI*clampf((t-38.)/8.,0.,1.))*clampf(b_ack/50.,0.,1.)
    p.y=-arc
    p.drop=(p.y-p.veer_air)*60.;p.veer_air=p.y
    var la=place(p,"A",t)
    var lb=place(p,"B",t)
    p.rear=la[0];p.rear_roll=la[1]
    p.front=lb[0];p.front_roll=lb[1]
    p.near_contact=("A" if la[2] else "")+("B" if lb[2] else "")
    p.grounded=arc<.01 and not p.near_contact.is_empty()
    p.load=lerpf(.62,1.,smoothstep(0.,7.,t)*(1.-smoothstep(62.,68.,t)))
    p.ground_role="fold" if t<10. else "approach" if t<23. else "release" if t<33. else "suspend" if t<36. else "return" if t<44. else "brake"
    var support_floor=p.hips.y
    for id in ["A","B"]:
        var planted=id in p.near_contact
        if not planted:continue
        var v:Vector2=p.rear if id=="A" else p.front
        var hip=86. if id=="A" else 99.
        var dx=v.x-hip-p.hips.x
        support_floor=maxf(support_floor,v.y-78.-sqrt(maxf(24.,65.6*65.6-dx*dx))+.7)
    p.hips.y=support_floor
    p.swing=4 if t>=18. and t<=22. else 5 if t>=41. and t<=49. else 0
    if int(t) in [11,26,37]:p.sound_ids.append("finish" if int(t)==37 else "swing_a" if int(t)==11 else "swing_b")
    if int(t) in [18,22,35,46,60]:p.sound_ids.append("step1" if int(t)%2 else "step2")

