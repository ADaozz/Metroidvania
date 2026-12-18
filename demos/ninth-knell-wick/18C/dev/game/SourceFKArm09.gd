extends RefCounted
const SOURCE=preload("res://PoseStream.gd")
var stream
var fit:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rig/phase3-options.json"))
var previous_frame=-1
var cache:Dictionary={}
var yaw_table:PackedFloat32Array
var roll_table:PackedFloat32Array
const YAW_LIMIT=.82
const MARKS=["GripCenter","Guard","BladeBase","BladeMiddle","BladeTip","CuttingEdge","BladeNormal","Pommel","SecondaryGrip"]
# Minimize changing the shared shoulder-space yaw, explicitly allowing true
# foreshortening. A continuous offline solve gives seek-invariant results.
func prepare():
    stream=SOURCE.new()
    var cost:PackedFloat32Array
    var parents:Array=[]
    for tick in 181:
        stream.seek(tick)
        var shaft=(stream.marker("BladeTip")-stream.marker("Guard")).normalized()
        var upper=(stream.pos("lowerarm_r")-stream.pos("upperarm_r")).normalized()
        # Shoulder axial freedom only on the third swing phase. The arm
        # itself supplies the axis. The second swing keeps its bank solve.
        var freedom=smoothstep(72.,82.,float(tick))*(1.-smoothstep(94.,104.,float(tick)))
        var scores:PackedFloat32Array
        var path:PackedInt32Array
        for j in 33:
            var yaw=float(j-16)*YAW_LIMIT/16.
            for r in 13:
                var roll=float(r-6)*.1
                var visible=p(moved(shaft,yaw,upper,roll)).length()
                var loss=.31*yaw*yaw+.24*roll*roll+28.*pow(maxf(0.,.66-visible),2.)
                if absf(roll)>.61*freedom+.001:loss+=1000.
                var best=0.
                var choice=j*13+r
                if tick>0:
                    best=INF
                    for pj in range(maxi(0,j-2),mini(j+3,33)):
                        for pr in range(maxi(0,r-1),mini(r+2,13)):
                            var dq=float(j-pj)*YAW_LIMIT/16.
                            var dr=float(r-pr)*.1
                            var prev=pj*13+pr
                            var fee:float=cost[prev]+dq*dq*34.+dr*dr*20.
                            if fee<best:
                                best=fee
                                choice=prev
                scores.append(best+loss)
                path.append(choice)
        cost=scores
        parents.append(path)
    var ix=0
    for i in cost.size():
        if cost[i]<cost[ix]:ix=i
    yaw_table.resize(181)
    roll_table.resize(181)
    for tick in range(180,-1,-1):
        yaw_table[tick]=(floorf(float(ix)/13.)-16.)*YAW_LIMIT/16.
        roll_table[tick]=float(ix%13-6)*.1
        ix=parents[tick][ix]
func moved(v:Vector3,yaw:float,axis:Vector3,roll:float)->Vector3:
    return v.rotated(axis,roll).rotated(Vector3.UP,yaw)
func coords(v:Vector3)->Array:
    var flat=p(v)
    return [flat.x,flat.y,depth(v)]
# Slight fixed bank from source side; used for every joint and every
# actual mounted marker, not a per-strike corrective knife angle.
const BANK=.26
func p(v:Vector3)->Vector2:
    return Vector2(v.z*cos(BANK)-v.x*sin(BANK),-v.y)
func depth(v:Vector3)->float:
    return v.x*cos(BANK)+v.z*sin(BANK)
func fitted(f:float)->Array:
    var ts=fit.phase
    if f<ts[0] or f>ts[-1]:return [0.,0.,0.,0.,0.,0.,0.,0.]
    for i in range(1,ts.size()):
        if f<=ts[i]:
            var t=(f-ts[i-1])/(ts[i]-ts[i-1])
            var z=[]
            for k in 8:z.append(lerpf(fit.params[i-1][k],fit.params[i][k],t))
            return z
    return [0.,0.,0.,0.,0.,0.,0.,0.]
func v3(v:Vector3)->Vector3:
    var q=p(v)
    return Vector3(q.x,q.y,depth(v))
func quat(v:Vector3)->Quaternion:
    var l=v.length()
    return Quaternion.IDENTITY if l<.000001 else Quaternion(v/l,l)
const CadenceIn=[85.,87.544,89.984,92.,93.505,94.767,96.]
const CadenceOut=[85.,88.50,90.80,91.90,92.90,94.,96.]
func cadence(f:float)->float:
    for i in range(1,CadenceIn.size()):
        if f>=CadenceIn[i-1] and f<CadenceIn[i]:
            return lerpf(CadenceOut[i-1],CadenceOut[i],(f-CadenceIn[i-1])/(CadenceIn[i]-CadenceIn[i-1]))
    return f
# Restrained C01 interpretation of source F72–96. Values are whole
# C01 limb directions (azimuth / bounded view-depth) and the anatomical
# palm frame at the natural saddle of its fixed katana grip. The hard
# socket, grip center, guard, tip, cross-section and fingers all rotate
# with that frame. No independently keyframed blade transform.
const CLEAVE=[
 [67.6, 53.,-.29,39.,-.30, -24.,-.18, .0, 0.],
 [69.,  54.,-.28,37.,-.31, -24.,-.18, .0, .19],
 [70.57,63.,-.30,50.,-.32, -29.,-.18, .04,.74],
 [72.52,79.,-.31,79.,-.41, -42.,-.18, .09,.86],
 [74.7, 97.,-.40,117.,-.52,-67.,-.17, .13,.90],
 [77.,119.,-.40,155.,-.47,-100.,-.13, .18, .96],
 [81.,146.,-.21,194.,-.36,-125.,-.15, .19, 1.],
 [85.,156.,-.12,211.,-.30,-139.,-.19, .23, 1.],
 [88.5,148.,-.17,217.,-.33,-143.,-.28, .22, 1.],
 [90.8,77.,-.22,236.,-.40,-110.,-.28, .23, 1.],
 [91.9, 79.,-.36,314.,-.53, -66.,-.23, .16, 1.],
 [92.9, 20.,-.38,  1.,-.16, -38.,-.10, .08, 1.],
 [94.,  27.,-.22, 22.,-.30,  -5.,-.12, .04, .90],
 [96.,  63.,-.26, 62.,-.25,   3.,-.18, .0, .35],
 [97.,  75.,-.26, 68.,-.25,   6.,-.18, .0, 0.]
]
func cleave_key(f:float)->Array:
    if f<CLEAVE[0][0] or f>CLEAVE[-1][0]:return []
    for i in range(1,CLEAVE.size()):
        if f<=CLEAVE[i][0]:
            var a=CLEAVE[i-1]
            var b=CLEAVE[i]
            var q=(f-float(a[0]))/(float(b[0])-float(a[0]))
            var z=[]
            for j in range(1,a.size()):z.append(lerpf(a[j],b[j],q))
            return z
    return []
func anatomical_axis(t:float,d:float)->Vector3:
    var a=deg_to_rad(t)
    var s=sqrt(1.-d*d)
    return Vector3(cos(a)*s,sin(a)*s,d)
func palm_frame(axis:Vector3,normal:Vector3)->Basis:
    var n=(normal-axis*axis.dot(normal)).normalized()
    return Basis(axis,n,axis.cross(n))
func cleave_correct(f:float, old_upper:Vector3, old_forearm:Vector3, old_shaft:Vector3, old_normal:Vector3, palm_stem:Vector3)->Dictionary:
    var k=cleave_key(f)
    if k.is_empty() or k[7]<.00001:return {}
    var w:float=k[7]
    var upper=old_upper.slerp(anatomical_axis(k[0],k[1]),w)
    var forearm=old_forearm.slerp(anatomical_axis(k[2],k[3]),w)
    var live_palm=palm_frame(old_shaft,old_normal)
    # Roll is defined relative to the chosen exterior grip plane.
    var forward=anatomical_axis(k[4],k[5])
    var n=Vector3(0.,0.,-1.).rotated(forward,float(k[6]))
    var authored_palm=palm_frame(forward,n)
    var palm_quat=live_palm.get_rotation_quaternion().slerp(authored_palm.get_rotation_quaternion(),w)
    var result=Basis(palm_quat)*live_palm.transposed()
    # Anatomical pronation: the palm turns on the same shaft to avoid
    # folding the C01 wrist backward. Grip, fixed socket and actual
    # edge/normal are all affected; shaft direction itself is conserved.
    var shaft=result*old_shaft
    var stem=result*palm_stem
    var limb_n=forearm-shaft*shaft.dot(forearm)
    var palm_n=stem-shaft*shaft.dot(stem)
    if minf(limb_n.length_squared(),palm_n.length_squared())>.04:
        var correction=palm_n.signed_angle_to(limb_n,shaft)
        correction=clampf(correction,-.91,.91)*w*.75
        result=Basis(shaft,correction)*result
    return {"upper":upper,"forearm":forearm,"palm_transport":result,"weight":w}
# Short 2D readability allowance for the *recovery* between cut 2 and
# cut 3. Keep the original side of the camera and retained foreshortening.
# The same mounted palm is carried to the new forearm endpoint; its small
# transport also moves the fingers, grip, guard, rigid steel and edge normal.
const RETURN=[
 [52.,   -.65, .20,-.32, .05, .00, .00],
 [57.23, -.68, .32,-.34, .18, .02, .21],
 [60.94, -.59, .56, .25, .47, .14, .74],
 [63.83, -.40, .58, .63, .36, .34,1.00],
 [65.0,  -.23, .55, .65, .29, .38, .83],
 [66.33, -.14, .49, .60, .28, .24, .40],
 [67.62,  .10, .34, .56, .27, .00, .00]
]
func return_key(f:float)->Array:
    if f<RETURN[0][0] or f>=RETURN[-1][0]:return []
    for i in range(1,RETURN.size()):
        var a=RETURN[i-1]
        var b=RETURN[i]
        if f<=b[0]:
            var z=[]
            var t=(f-float(a[0]))/(float(b[0])-float(a[0]))
            for k in range(1,a.size()):z.append(lerpf(a[k],b[k],t))
            return z
    return []
func projected_preserve_side(x:float,y:float,reference:Vector3)->Vector3:
    return Vector3(x,y,signf(reference.z)*sqrt(maxf(0.,1.-x*x-y*y))).normalized()
func look(f:float):
    if stream==null:prepare()
    var tick=roundi(f)
    if f==float(cache.get("sample",-1.)):return
    var source_phase=cadence(f)
    if f>=85. and f<=96.:stream.seek_fraction(source_phase)
    else:stream.seek(tick)
    previous_frame=tick
    cache.clear()
    cache["sample"]=f
    cache["measured_phase"]=source_phase
    var yaw=yaw_table[clampi(tick,0,180)]
    var roll=roll_table[clampi(tick,0,180)]
    var pivot=stream.pos("upperarm_r")
    var upper_axis=(stream.pos("lowerarm_r")-pivot).normalized()
    cache["yaw"]=yaw
    cache["roll"]=roll
    var params=fitted(f)
    var q1=quat(Vector3(params[0],params[1],params[2]))
    var q2=quat(Vector3(params[3],params[4],params[5]))
    var bent=params.any(func(v):return absf(v)>.00001)
    var left_sample=stream.marker("BladeTip")-stream.marker("Guard")
    var normal_sample=stream.marker("BladeNormal")-stream.marker("BladeMiddle")
    var modified_shaft=v3(moved(left_sample,yaw,upper_axis,roll).normalized())
    var modified_normal=v3(moved(normal_sample,yaw,upper_axis,roll).normalized())
    var donor_e=v3(moved(stream.pos("lowerarm_r")-pivot,yaw,upper_axis,roll).normalized())
    var donor_w=v3(moved(stream.pos("hand_r")-stream.pos("lowerarm_r"),yaw,upper_axis,roll).normalized())
    var stem=v3(moved(stream.pos("middle_01_r")-stream.pos("hand_r"),yaw,upper_axis,roll).normalized())
    var adaptation=cleave_correct(source_phase,donor_e,donor_w,modified_shaft,modified_normal,stem)
    var transport=Basis.IDENTITY if adaptation.is_empty() else Basis(adaptation.palm_transport)
    var rec=return_key(f)
    if not rec.is_empty():transport=Basis(Vector3(0.,0.,1.),float(rec[4])*float(rec[5]))*transport
    cache["return_window"]=not rec.is_empty()
    cache["cleave"]=not adaptation.is_empty()
    for k in ["A","B"]:
        var s="r" if k=="A" else "l"
        var shoulder=stream.pos("upperarm_"+s)
        var elbow=stream.pos("lowerarm_"+s)
        var wrist=stream.pos("hand_"+s)
        var arm_yaw=yaw if k=="A" else 0.
        var ar=roll if k=="A" else 0.
        var reach1=moved(elbow-shoulder,arm_yaw,upper_axis,ar)
        var reach2=moved(wrist-elbow,arm_yaw,upper_axis,ar)
        var spread=moved(stream.pos("middle_01_"+s)-wrist,arm_yaw,upper_axis,ar)
        var joint1=v3(reach1.normalized())
        var joint2=v3(reach2.normalized())
        var hand=v3(spread.normalized())
        if k=="A":
            joint1=q1*joint1
            joint2=q2*joint2
            hand=q2*hand
            if not adaptation.is_empty():
                joint1=adaptation.upper
                joint2=adaptation.forearm
                hand=transport*hand
            elif not rec.is_empty():
                joint1=joint1.slerp(projected_preserve_side(rec[0],rec[1],joint1),rec[5])
                joint2=joint2.slerp(projected_preserve_side(rec[2],rec[3],joint2),rec[5])
                hand=transport*hand
        cache[k]={"u":Vector2(joint1.x,joint1.y),"l":Vector2(joint2.x,joint2.y),"u_depth":joint1.z,"l_depth":joint2.z,"h":Vector2(hand.x,hand.y),
            "adjusted3":[joint1,joint2,hand],"shoulder_glide":Vector2(params[6],params[7]) if k=="A" else Vector2.ZERO,
            "source_joints":[coords(shoulder),coords(elbow),coords(wrist)],
            "posed_joints":[coords(shoulder),coords(shoulder+reach1),coords(shoulder+reach1+reach2)]}
    var g=stream.marker("GripCenter")
    var guard0=stream.marker("Guard")
    var tip=stream.marker("BladeTip")
    var fore=moved(tip-guard0,yaw,upper_axis,roll)
    var taper=moved(stream.marker("BladeNormal")-stream.marker("BladeMiddle"),yaw,upper_axis,roll)
    var shoulder=stream.pos("upperarm_r")
    var source_markers={}
    var rotated_markers={}
    for k in MARKS:
        var q=stream.marker(k)
        source_markers[k]=coords(q)
        rotated_markers[k]=coords(shoulder+moved(q-shoulder,yaw,upper_axis,roll))
    var shaft=transport*(q2*v3(fore.normalized()))
    var grip=transport*(q2*v3(moved(g-stream.pos("hand_r"),yaw,upper_axis,roll)))
    var plane=transport*(q2*v3(taper.normalized()))
    var wr_z=depth(shoulder)+(Vector3(cache.A.adjusted3[0]).z*21.84033+Vector3(cache.A.adjusted3[1]).z*16.12452)/90.
    cache["blade"]={"fitted":bent or not adaptation.is_empty() or not rec.is_empty(),"params":params,"depth_override":[wr_z+grip.z,wr_z+grip.z+shaft.z*fore.length()],"direction":Vector2(shaft.x,shaft.y),"real_tip_depth":depth(tip),"real_grip_depth":depth(g),
       "grip":Vector2(grip.x,grip.y), "normal_depth":plane.z,
       "source_markers":source_markers,"rotated_markers":rotated_markers,"head_plane":depth(stream.pos("Head"))-.07,"full_m":fore.length(), "grip_point_3d":g}
