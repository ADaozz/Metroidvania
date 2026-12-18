extends RefCounted
## Low carry uses the same rigid donor socket; old gameplay authority
## stays in Motion/RunCycle. No added weapon position or firing state.
const SOURCE=preload("res://PoseStream.gd")
var stream
var frame0:Basis
var local_stem:Vector3
var local_grip:Vector3
var blend=0.
var n=0.
var previous_mode=""
var latest_axis=Vector3(-.9,.36,-.24).normalized()
var entry_axis=latest_axis
var link_ticks=0.
func axis_from_pose(p)->Vector3:
    var base=Vector2.from_angle(deg_to_rad(p.angle)+PI)*clampf(p.project,.03,1.)
    return Vector3(base.x,base.y,-sqrt(maxf(0.,1.-base.length_squared())))
func near_arc(a:Vector3,b:Vector3,w:float)->Vector3:
    # A physical near-side yaw exchanges endpoint directions. Passing
    # through depth, not through a long downwards screen-space arc,
    # keeps the same rigid object from touching the tiles on recovery.
    var az=lerp_angle(atan2(a.z,a.x),atan2(b.z,b.x),w)
    var dy=lerpf(a.y,b.y,w)
    var r=sqrt(maxf(.001,1.-dy*dy))
    return Vector3(cos(az)*r,dy,sin(az)*r)
const SOURCE_SCALE=82.
func screen(v:Vector3)->Vector3:
    return Vector3(v.z,-v.y,v.x)
func frame(axis:Vector3,normal:Vector3)->Basis:
    var n0=(normal-axis*axis.dot(normal)).normalized()
    return Basis(axis,n0,axis.cross(n0))
func ready():
    stream=SOURCE.new()
    stream.select(0,5)
    stream.seek(21)
    var along=screen(stream.marker("BladeTip")-stream.marker("Guard")).normalized()
    var sided=screen(stream.marker("BladeNormal")-stream.marker("BladeMiddle")).normalized()
    frame0=frame(along,sided)
    var wrist=stream.pos("hand_r")
    local_stem=screen(stream.pos("middle_01_r")-wrist).normalized()
    local_grip=screen(stream.marker("GripCenter")-wrist)
func axis(a:float,d:float)->Vector3:
    var d0=deg_to_rad(a)
    var flat=sqrt(1.-d*d)
    return Vector3(cos(d0)*flat,sin(d0)*flat,d)
func wanted(p)->bool:
    if not p.armed or p.lock>=.01 or p.pistol>=.10:return false
    if p.state=="draw":return p.age_at_step>=20
    if p.state=="air" and p.get("air_cut")>=0:return false
    return p.carrying and p.state in ["rest","run","brake","pivot","air"]
func apply(rig,p)->Vector2:
    if stream==null:ready()
    var current_source_axis=axis_from_pose(p)
    if previous_mode!=p.state:
        entry_axis=latest_axis
        link_ticks=0.
        if p.state in ["guard","cut"] and previous_mode in ["rest","run","brake"]:link_ticks=6.
        if p.state=="rest" and previous_mode in ["guard","cut"]:link_ticks=9.
        previous_mode=p.state
    var mot=clampf(absf(p.speed)/312.,0.,1.) if p.state in ["run","brake","air"] else 0.
    var phase=float(p.run_trace.get("phase",n/9.))*TAU/34.
    n+=1.
    var activity=move_toward(float(rig.carry_response),mot,.070)
    rig.carry_response=activity
    var speed_gain=.16 if wanted(p) else (.21 if p.state in ["guard","cut"] else .16)
    blend=move_toward(blend,1. if wanted(p) else 0.,speed_gain)
    var stage_t=float(p.age_at_step)
    var active_link=link_ticks>0. and stage_t<link_ticks
    if blend<=0. and not active_link:
        latest_axis=current_source_axis
        return rig.grip_points.A
    if not p.armed or p.pistol>=.10 or p.lock>=.01:
        blend=0.
        latest_axis=current_source_axis
        return rig.grip_points.A
    var u_len:float=rig.rest.ShoulderA.distance_to(rig.rest.ForearmA)
    var l_len:float=rig.rest.ForearmA.distance_to(rig.rest.WristA)
    var base:Vector2=rig.solved.ClavicleA.origin
    var pendulum=sin(phase-.56)
    var t=float(p.age_at_step)
    var pivot=smoothstep(0.,8.,t)*(1.-smoothstep(8.,16.,t)) if p.state=="pivot" else 0.
    var lift=0.
    var land=0.
    if p.state=="air":
        lift=smoothstep(1.,13.,t)*(1.-smoothstep(33.,47.,t))
        land=smoothstep(46.,50.,t)*(1.-smoothstep(50.,58.,t))
    var compression=smoothstep(0.,3.,t)*(1.-smoothstep(3.5,13.,t)) if p.state=="brake" else 0.
    var u=axis(97.-activity*11.+activity*2.5*pendulum+4.*pivot-9.*lift-3.*compression,-.15-.11*pivot)
    var l=axis(75.-activity*13.+activity*3.8*pendulum+10.*pivot-14.*lift+12.*land-5.*compression,-.19-.21*pivot)
    var blade_axis=axis(155.+16.*activity+activity*3.2*pendulum+1.25*sin(n*.072)-5.*lift-4.*land-6.*compression,-.18-.11*activity)
    if pivot>.0001:
        # Dark-side transit: lower the blade as it physically rolls in
        # depth. Hip/foot handoff changes facing at tick 8; at exactly
        # that step the trajectory is nearly vertical, not a mirror cut.
        blade_axis.y=lerpf(blade_axis.y,.58,pivot)
        blade_axis.x*=cos(pivot*PI*.5)
        blade_axis.z=-sqrt(maxf(.001,1.-blade_axis.y*blade_axis.y-blade_axis.x*blade_axis.x))
        blade_axis=blade_axis.normalized()
        u.x*=1.-.75*pivot
        l.x*=1.-.86*pivot
        u=u.normalized()
        l=l.normalized()
    if p.state=="draw":
        # The old draw rose into a high ready pose. Keep the existing
        # exact guided extraction and only reroute after the mouth clears.
        p.angle=lerpf(-4.,-27.,smoothstep(20.,30.,t))
    var planned=near_arc(current_source_axis,blade_axis,blend) if blend<.999 else blade_axis
    if active_link:
        var link_target=blade_axis if p.state=="rest" else current_source_axis
        planned=near_arc(entry_axis,link_target,smoothstep(0.,link_ticks,stage_t))
        # Avoid aiming the drawn blade exactly into the viewing plane
        # at the center of the required yaw. Give the complete wrist
        # frame a small trailing/down path rather than scaling the blade.
        # Exits at identical endpoints and leaves active hits untouched.
        var pulse=smoothstep(.16,.45,stage_t/link_ticks)*(1.-smoothstep(.63,.90,stage_t/link_ticks))
        var dy=planned.y+(.34 if p.state=="rest" else .37)*pulse
        dy=clampf(dy,-.92,.68)
        var rim=sqrt(maxf(.001,1.-dy*dy))
        var hz=Vector2(planned.x,planned.z).normalized()*rim
        planned=Vector3(hz.x,dy,hz.y)
    # The newest actual solved grip is only a safety margin; tilt the
    # entire palm frame together, never clip an independently drawn blade.
    if p.state!="air" and planned.y>.0:
        var gmax=rig.grip_points.A.y
        if blend>.1:gmax=maxf(gmax,rig.solved.ClavicleA.origin.y+37.)
        var ymax=clampf((153.-gmax)/111.,.23,.82)
        if planned.y>ymax:
            var r=sqrt(1.-ymax*ymax)
            var flat=Vector2(planned.x,planned.z).normalized()*r
            planned=Vector3(flat.x,ymax,flat.y)
    latest_axis=planned
    var to_hand=frame(planned,Vector3(0.,.08,-1.))*frame0.transposed()
    var hand=to_hand*local_stem
    var grip=to_hand*local_grip*SOURCE_SCALE
    var old_elbow:Vector2=rig.solved.ForearmA.origin
    var old_wrist:Vector2=rig.solved.WristA.origin
    var old_tip:Vector2=rig.grip_points.A
    var e0=base+Vector2(u.x,u.y)*u_len
    var w0=e0+Vector2(l.x,l.y)*l_len
    if p.state=="pivot":
        # The artwork socket exchanges side at tick 8. A held object
        # cannot inherit that profile flip: carry the real palm across
        # the front in the same world direction as the hips transfer.
        # Compute in screen-facing space, return to local profile only
        # after positioning. Both limb lengths still bound the solve.
        var side=float(p.last_face*p.facing)
        var cross=smoothstep(3.,13.,t)
        var guide_weight=smoothstep(.5,5.5,t)*(1.-smoothstep(10.5,15.5,t))
        var hip:Vector2=rig.solved.Pelvis.origin
        var grip_view=Vector2(grip.x,grip.y)
        var exterior=hip+Vector2(lerpf(-16.,16.,cross)*side,4.7-4.*pivot)
        var request=w0.lerp(exterior-grip_view,guide_weight)
        var upper_visible=Vector2(u.x,u.y).length()*u_len
        var lower_visible=Vector2(l.x,l.y).length()*l_len
        var d=base.distance_to(request)
        w0=base+base.direction_to(request)*clampf(d,absf(upper_visible-lower_visible)+.3,upper_visible+lower_visible-.4)
        var ahead:Vector2=rig.inverse(base,w0,upper_visible,lower_visible,-1.)
        var behind:Vector2=rig.inverse(base,w0,upper_visible,lower_visible,1.)
        # Keep the natural elbow below the clavicle during the front
        # view. The chosen pole stays continuous for this small sweep.
        e0=ahead if ahead.y>=behind.y else behind
    var e=old_elbow.lerp(e0,blend)
    var w=old_wrist.lerp(w0,blend)
    var tip=old_tip.lerp(w0+Vector2(grip.x,grip.y),blend)
    rig.point("ShoulderA",base,e,rig.rest.ForearmA)
    rig.point("ForearmA",e,w,rig.rest.WristA)
    rig.point("WristA",w,tip,rig.rest.PalmA)
    rig.crease("CuffA",e,"ShoulderA","ForearmA")
    var old_roll:float=rig.solved.PalmA.get_rotation()
    var hand_yaw=Vector2(hand.x,hand.y).angle()-(rig.rest.PalmA-rig.rest.WristA).angle()
    rig.axis("PalmA",tip,lerp_angle(old_roll,hand_yaw,blend))
    rig.grip_points.A=tip
    var shaft=Vector2(planned.x,planned.y)
    p.angle=rad_to_deg(shaft.angle()+PI)
    p.project=shaft.length()
    var blade_n=to_hand*screen(stream.marker("BladeNormal")-stream.marker("BladeMiddle")).normalized()
    p.edge=lerpf(p.edge,rad_to_deg(acos(clampf(blade_n.z,-1.,1.))),blend)
    rig.arm_report.A={"carry_w":blend,"speed":p.speed,"shoulder":rig.v(base),"elbow":rig.v(e),"wrist":rig.v(w),"grip":rig.v(tip),
        "source_lengths":[u_len,l_len],"projected_lengths":[base.distance_to(e),e.distance_to(w)],"palm_depth":hand.z,"tip_depth":planned.z,"active_link":active_link,"turn_depth":pivot,"air_lift":lift,"land_damp":land,"brake_absorb":compression,"intent":"carried low; no world anchor"}
    return tip
