extends Node2D
## Anatomical space is the 160px master; positive Y points down. At rest the
## skin vertex coordinates and joint handles are in original image pixels.
## Modelling Xforms include the original joint offset. Their linear parts do
## not include camera or character facing. The Skeleton2D, not a CPU skin,
## deforms all weighted surfaces on every rendered frame.
const PELVIS=Vector2(92,77)
const ROOT_N=Vector2(90,37)
const HAIR=Vector2(77,26)
const SLING=Vector2(80,43)
const RIGHT=Vector2(79,45)
const LEFT=Vector2(101,45)
const A_HAND=Vector2(71,87)
const B_HAND=Vector2(112,87)
const A_FOOT=Vector2(67,141)
const B_FOOT=Vector2(111,141)
const A_HIP=Vector2(86,78)
const B_HIP=Vector2(99,78)
const JOINTS=[
    ["Pelvis","",PELVIS,Vector2(92,65)],["Loin","Pelvis",Vector2(92,65),Vector2(91,56)],
    ["Spine","Loin",Vector2(91,56),Vector2(90,44)],["Chest","Spine",Vector2(90,44),ROOT_N],
    ["Neck","Chest",ROOT_N,Vector2(91,26)],["Face","Neck",Vector2(91,26),Vector2(93,18)],
    ["SidePanel","Spine",Vector2(96,49),Vector2(101,53)],
    ["ClavicleA","Chest",RIGHT,Vector2(74,46)],["ClavicleB","Chest",LEFT,Vector2(105,46)],
    ["ShoulderA","ClavicleA",RIGHT,Vector2(73,66)],["ForearmA","ShoulderA",Vector2(73,66),Vector2(71,82)],["WristA","ForearmA",Vector2(71,82),A_HAND],["PalmA","WristA",A_HAND,Vector2(71,92)],
    ["ShoulderB","ClavicleB",LEFT,Vector2(105,66)],["ForearmB","ShoulderB",Vector2(105,66),Vector2(110,82)],["WristB","ForearmB",Vector2(110,82),B_HAND],["PalmB","WristB",B_HAND,Vector2(114,92)],
    ["ThighA","Pelvis",A_HIP,Vector2(75,108)],["ShinA","ThighA",Vector2(75,108),A_FOOT],["HeelA","ShinA",A_FOOT,Vector2(71,157)],["ToeA","HeelA",Vector2(71,157),Vector2(74,158)],
    ["ThighB","Pelvis",B_HIP,Vector2(105,108)],["ShinB","ThighB",Vector2(105,108),B_FOOT],["HeelB","ShinB",B_FOOT,Vector2(117,157)],["ToeB","HeelB",Vector2(117,157),Vector2(124,159)],
    ["Hair1","Face",HAIR,Vector2(71,42)],["Hair2","Hair1",Vector2(71,42),Vector2(57,53)],["Hair3","Hair2",Vector2(57,53),Vector2(46,62)],["Hair4","Hair3",Vector2(46,62),Vector2(43,75)],
    ["Mantle1","Chest",SLING,Vector2(69,63)],["Mantle2","Mantle1",Vector2(69,63),Vector2(63,88)],["Mantle3","Mantle2",Vector2(63,88),Vector2(53,115)],["Mantle4","Mantle3",Vector2(53,115),Vector2(42,145)],
    ["Train1","Mantle1",Vector2(72,65),Vector2(73,88)],["Train2","Train1",Vector2(73,88),Vector2(66,111)],["Train3","Train2",Vector2(66,111),Vector2(59,132)],
    ["Clasp1","Chest",Vector2(85,42),Vector2(84,48)],["Clasp2","Clasp1",Vector2(84,48),Vector2(84,53)],
    ["Epaulette","Chest",Vector2(101,43),Vector2(106,54)],
    ["Scabbard","Chest",Vector2(74.6065,68.1713),Vector2(45,88)],
    ["Holster","Pelvis",Vector2(74,82),Vector2(78,96)],
    ["KneeA","ThighA",Vector2(75,108),Vector2(74,113)],
    ["KneeB","ThighB",Vector2(105,108),Vector2(106,113)],
    ["CuffA","ShoulderA",Vector2(73,66),Vector2(72,71)],
    ["CuffB","ShoulderB",Vector2(105,66),Vector2(107,71)]]
var rig=Skeleton2D.new()
var bones={}
var rest={}
var span={}
var solved={}
var skin={}
var initial={}
var maps={}
var dossier={}
var deformation:ShaderMaterial
var spring={}
var history={}
var scene_owner
var centres={}
var grip_points={}
var ik_drift={}
var weight_check={}
var blade
var bob=0.
var actual_head=Vector2.ZERO
var card_turn=false
var blade_parry=0
var cloth_metrics={}
var contact={}
var last_palm=Vector2.ZERO
var accent={}
var gaze=0.
var art
var projection=1.
var rig_root
var turned=false
var panel_distance=0.
var eyelids
var gaze_normal
var garment_stiffness=1.
var supports={}
var estimate=PELVIS
var spine_controls={}
var arm_report={}
var flexdata={}
var mesh_links={}
var hip_global=Vector2.ZERO
var hold_origin={}
var heel_trace={}
var physical_cuff={}
var snap_map={}
var colorkey:Image
var hand_dofs={}
var pedal={}

func setup(library):
    art=library
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    rig.name="C01"
    add_child(rig)
    for row in JOINTS:
        var joint:String=row[0]
        var parent:String=row[1]
        var bone=Bone2D.new()
        bone.name=joint
        bone.set_autocalculate_length_and_angle(false)
        bone.set_length((row[3]-row[2]).length())
        bone.set_bone_angle((row[3]-row[2]).angle())
        rest[joint]=row[2]
        span[joint]=row[3]-row[2]
        initial[joint]=parent
        bone.position=row[2]-(rest[parent] if parent!="" else Vector2.ZERO)
        bone.rest=bone.transform
        if parent=="":rig.add_child(bone)
        else:bones[parent].add_child(bone)
        bones[joint]=bone
        solved[joint]=Transform2D(0,row[2])
    _skin()
    blade=preload("res://Binding.gd").new()
    blade.name="IndependentPivots"
    add_child(blade)
    blade.setup(self,library)
    print("LAB_MESH bones=",rig.get_bone_count()," polygons=",skin.size()," total=",weight_check)

func _skin():
    for k in ["albedo","normal","mask","weather"]:
        maps[k]=load("res://parts/"+k+".png")
    deformation=ShaderMaterial.new()
    deformation.shader=load("res://shaders/fabric.gdshader")
    deformation.set_shader_parameter("dyes",maps.mask)
    deformation.set_shader_parameter("weather",maps.weather)
    deformation.set_shader_parameter("has_volume",true)
    var material_chain=CanvasTexture.new()
    material_chain.diffuse_texture=maps.albedo
    material_chain.normal_texture=maps.normal
    material_chain.specular_color=Color.BLACK
    material_chain.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    dossier=JSON.parse_string(FileAccess.get_file_as_string("res://parts/skin.json"))
    gaze_normal=material_chain
    eyelids=CanvasTexture.new()
    eyelids.diffuse_texture=load("res://parts/closed.png")
    eyelids.normal_texture=maps.normal
    eyelids.specular_color=Color.BLACK
    eyelids.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    colorkey=maps.albedo.get_image()
    if colorkey.is_compressed():colorkey.decompress()
    var vertices=0
    var facets=0
    var blends=0
    for k in dossier:
        var record=dossier[k]
        var node=Polygon2D.new()
        node.name=k
        add_child(node)
        skin[k]=node
        node.z_index=int(record.z)
        node.material=deformation
        node.light_mask=2
        node.texture=material_chain
        node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
        node.skeleton=node.get_path_to(rig)
        node.visible=record.base
        var box=record.rect
        var w=int(box[2]-box[0])
        var h=int(box[3]-box[1])
        var pitch=2 if record.mode in ['armA','armB','legA','legB','torso'] else 3
        var cols=ceilf(float(w)/pitch) as int
        var rows=ceilf(float(h)/pitch) as int
        var points=PackedVector2Array()
        var uv=PackedVector2Array()
        var polys=[]
        var joint_weights={}
        var vbase=Vector2(record.uv[0],record.uv[1])
        for j in range(rows+1):
            for i in range(cols+1):
                var pos=Vector2(box[0]+min(i*pitch,w),box[1]+min(j*pitch,h))
                var idx=points.size()
                points.append(pos)
                uv.append(pos+vbase)
                var values=influence(record.mode,pos)
                var weight_sum=0.
                for bone in values:
                    var portion:float=values[bone]
                    weight_sum+=portion
                    if portion<0.00001:continue
                    if not joint_weights.has(bone):
                        var arr=PackedFloat32Array()
                        arr.resize((rows+1)*(cols+1))
                        joint_weights[bone]=arr
                    joint_weights[bone][idx]=portion
                assert(absf(weight_sum-1.)<.0001)
                if i<cols and j<rows:
                    var t=idx+cols+1
                    if (i+j)%2==1:
                        polys.append(PackedInt32Array([idx,idx+1,t]))
                        polys.append(PackedInt32Array([idx+1,t+1,t]))
                    else:
                        polys.append(PackedInt32Array([idx,idx+1,t+1]))
                        polys.append(PackedInt32Array([idx,t+1,t]))
        node.polygon=points
        node.uv=uv
        node.polygons=polys
        for key in joint_weights:
            node.add_bone(rig.get_path_to(bones[key]),joint_weights[key])
        mesh_report(k,node,vbase,joint_weights,points,polys)
        # Diagnostic totals use positive submitted influences (as in F6),
        # never zero-weight candidates in the artist's interpolation map.
        blends+=snap_map[k].blended
        vertices+=points.size()
        facets+=polys.size()
    weight_check={"vertices":vertices,"triangles":facets,"blended":blends}

func mesh_report(key,node,vbase,weights,points,triangles):
    # Every triangle below refers to the same submitted Polygon2D vertices
    # as the game. Alpha selects covered faces for a legible wireframe, not
    # a new texture, pose, substitute sprite or hand-authored proxy cage.
    var faces=[]
    var anchors={}
    var wc=0
    var blends=[]
    var count=node.get_bone_count()
    var refs={}
    for i in count:
        var id=String(rig.get_node(node.get_bone_path(i)).name)
        refs[id]=node.get_bone_weights(i)
    for j in points.size():
        var bones_here=[]
        var s=0.
        var mq=0.
        for id in refs:
            var value=refs[id][j]
            if value<.00001:continue
            s+=value
            mq=maxf(mq,value)
            bones_here.append([id,value])
        assert(absf(s-1.)<.0002)
        if bones_here.size()>1:wc+=1
        anchors[j]=bones_here
        blends.append(clampf((1.-mq)*2.,0.,1.))
    for triangle in triangles:
        var u=points[triangle[0]]
        var v=points[triangle[1]]
        var w=points[triangle[2]]
        var center=Vector2i((u+v+w)/3.+vbase)
        if colorkey.get_pixelv(center).a<.5:continue
        faces.append(triangle)
    mesh_links[key]={"faces":faces,"points":points,"links":anchors,"hot":blends,"comb":wc,"names":refs.keys()}
    snap_map[key]={"triangles":triangles.size(),"visible":faces.size(),"vertices":points.size(),"blended":wc,"bones":refs.keys()}

func preview_mesh(key):
    var item=mesh_links[key]
    var pts=PackedVector2Array()
    var xf={}
    for id in item.names:
        # Use actual Bone2D transforms after hierarchy propagation. A render
        # inspector must not simply echo IK requests or undeformed UVs.
        var bind=Transform2D(0.,-rest[id])
        xf[id]=global_transform.affine_inverse()*bones[id].global_transform*bind
    for n in item.points.size():
        var p=Vector2.ZERO
        for pair in item.links[n]:
            p+=(xf[pair[0]]*item.points[n])*pair[1]
        pts.append(p)
    return pts

func two(a,b,w:float):
    if w<.00001:return {a:1.}
    if w>.99999:return {b:1.}
    return {a:1.-w,b:w}

func seq(names,stations,value:float):
    if value<=stations[0]:return {names[0]:1.}
    for i in range(1,stations.size()):
        if value<stations[i]:
            return two(names[i-1],names[i],smoothstep(stations[i-1],stations[i],value))
    return {names.back():1.}

func influence(kind:String,where:Vector2):
    var y=where.y
    var x=where.x
    match kind:
        "head":return {"Face":1.}
        "fur":return two("Chest","Epaulette",smoothstep(40.,56.,y))
        "torso":
            if y>43. and y<59. and x>90.:
                var f=smoothstep(90.,99.,x)*smoothstep(43.,49.,y)*(1.-smoothstep(54.,59.,y))
                return two("Spine","SidePanel",f)
            return seq(["Chest","Spine","Loin","Pelvis"],[40.,53.,65.,74.],y)
        "legA","legB":
            var k=kind[-1]
            if y<93.:return two("Pelvis","Thigh"+k,smoothstep(76.,88.,y))
            if y<122.:return seq(["Thigh"+k,"Knee"+k,"Shin"+k],[101.,108.,115.],y)
            if y<151.:return two("Shin"+k,"Heel"+k,smoothstep(134.,145.,y))
            return two("Heel"+k,"Toe"+k,smoothstep(152.,161.,y))
        "armA","armB":
            var k=kind[-1]
            if y<54.:return seq(["Chest","Clavicle"+k,"Shoulder"+k],[37.,43.,51.],y)
            if y<76.:return seq(["Shoulder"+k,"Cuff"+k,"Forearm"+k],[61.,66.,72.],y)
            return two("Forearm"+k,"Wrist"+k,smoothstep(78.,84.,y))
        "handA","handB":return {"Palm"+kind[-1]:1.}
        "mane":return seq(["Hair1","Hair2","Hair3","Hair4"],[6.,18.,34.,52.],(.8*(HAIR.x-x)+.9*(y-HAIR.y)))
        "cloth":
            var e=(y-40.)+.18*(77.-x)
            var travel=smoothstep(58.,85.,x)*smoothstep(46.,80.,y)
            var map=seq(["Mantle1","Mantle2","Mantle3","Mantle4"],[10.,30.,55.,87.],e)
            if travel<.0001:return map
            for key in map:map[key]*=1.-travel
            var edge=seq(["Train1","Train2","Train3"],[71.,94.,119.],y)
            for key in edge:map[key]=edge[key]*travel
            return map
        "jewel":return two("Clasp1","Clasp2",smoothstep(45.,51.,y))
    return {"Pelvis":1.}

func joint_transform(k:String):
    return solved[k] * Transform2D(0,-rest[k])

func at(k:String,pt:Vector2):
    return joint_transform(k)*pt

func axis(k:String,where:Vector2,angle:float,fx=1.0,fy=1.0):
    var tr=Transform2D(angle,where)
    tr.x*=fx
    tr.y*=fy
    solved[k]=tr

func around(k:String,pivot:Vector2,where:Vector2,angle:float,fx=1.0,fy=1.0):
    var tr=Transform2D(angle,where)
    tr.x*=fx
    tr.y*=fy
    tr.origin=tr*(rest[k]-pivot)
    solved[k]=tr

func point(k:String,start:Vector2,end:Vector2,restEnd:Vector2):
    # A bone adopts its measured direction. Only shorten the projection in
    # the limb direction. Its transverse pixel density is not scaled.
    var opt:Vector2=restEnd-rest[k]
    var reach:Vector2=end-start
    var m=Transform2D(reach.angle(),start)
    m.x*=clampf(reach.length()/maxf(.01,opt.length()),.50,1.09)
    solved[k]=m*Transform2D(-opt.angle(),Vector2.ZERO)

func inverse(root:Vector2,terminal:Vector2,a:float,b:float,side:float):
    var ray=terminal-root
    var r=maxf(ray.length(),.35)
    var u=ray/r
    var bound=clampf(r,absf(a-b)+.01,a+b-.0001)
    var along=clampf((a*a-b*b+bound*bound)/(2.*bound),0.,a)
    var off=sqrt(maxf(0.,a*a-along*along))
    return root+u*(along*r/bound)+Vector2(-u.y,u.x)*off*side

func crease(k,here,first,last):
    var a=solved[first].get_rotation()
    var b=solved[last].get_rotation()
    var folded=absf(angle_difference(a,b))*.5
    var compression=minf(.98,cos(folded))
    var relief=clampf((1.-compression)*.35,0.,.15)
    axis(k,here,lerp_angle(a,b,.5),1.+relief,1.-.28*relief)

func leg(k:String,ankle:Vector2,pitch:float,load_ratio:float,specified=false,air_pose:Array=[]):
    var thigh="Thigh"+k
    var shin="Shin"+k
    var heel="Heel"+k
    var toe="Toe"+k
    var hip:Vector2=at("Pelvis",rest[thigh])
    var requested=ankle
    # Lower corners of the opaque master, not the transparent rectangle.
    # A toe that rolls while the leg swings may descend through the tile.
    var wide=Vector2(7 if k=="A" else 14,19)
    var back=Vector2(-5 if k=="A" else -3,18)
    var low=maxf(wide.rotated(pitch).y,back.rotated(pitch).y)
    if not specified:ankle.y=minf(ankle.y,160.-low)
    var upper:float=(rest[shin]-rest[thigh]).length()
    var lower:float=(rest[heel]-rest[shin]).length()
    var knee:Vector2=inverse(hip,ankle,upper,lower,-1.)
    var natural=rest[shin]+(hip-rest[thigh])*.52+(ankle-rest[heel])*.48
    knee=natural.lerp(knee,load_ratio*(1.-.90*panel_distance))
    if not specified and not air_pose.is_empty():
        var old_thigh=(knee-hip).angle()
        var old_shin=(ankle-knee).angle()
        var goal_thigh=deg_to_rad(float(air_pose[0]))
        var goal_shin=deg_to_rad(float(air_pose[1]))
        var aim:float=air_pose[2]
        if air_pose.size()>=5 and aim>.0001:
            goal_shin=lerp_angle(old_shin,goal_shin,clampf(float(air_pose[4])/aim,0.,1.))
        var ceiling:float=float(air_pose[3])-low-.55
        var best=0.
        var top=aim
        # Preserve clearance without distorting either rest-length segment.
        # Test full source direction first; retreat continuously only if a
        # rotating boot would enter the same fixed game-stage floor.
        for j in range(7):
            var w=top if j==0 else (best+top)*.5
            var try_knee=hip+Vector2.from_angle(lerp_angle(old_thigh,goal_thigh,w))*upper
            var try_ankle=try_knee+Vector2.from_angle(lerp_angle(old_shin,goal_shin,w))*lower
            if try_ankle.y<=ceiling:
                best=w
                if j==0:break
            else:top=w
        if best>.0001:
            knee=hip+Vector2.from_angle(lerp_angle(old_thigh,goal_thigh,best))*upper
            ankle=knee+Vector2.from_angle(lerp_angle(old_shin,goal_shin,best))*lower
    point(thigh,hip,knee,rest[shin])
    point(shin,knee,ankle,rest[heel])
    crease("Knee"+k,knee,thigh,shin)
    axis(heel,ankle,pitch)
    axis(toe,at(heel,rest[toe]),pitch*.93)
    var tip=Vector2(72.,160.) if k=="A" else Vector2(121.,160.)
    var root=Vector2(64.,160.) if k=="A" else Vector2(110.,159.)
    if panel_distance>.29:
        var off=rest[heel].x
        tip=Vector2(off+(2. if panel_distance>=.79 else 7.),160.)
        root=Vector2(off-3.,160.)
    contact[k]=[at(toe,tip),at(heel,root)]
    pedal[k]={"requested":v(requested),"ankle":v(ankle),"length":snappedf(hip.distance_to(ankle)/(upper+lower),.0001),
        "residual":snappedf(at(shin,rest[heel]).distance_to(ankle),.001),"theta":pitch}

func arm(k:String,to:Vector2,amount:float,dir:float,bend:float,p):
    var upper="Shoulder"+k
    var lower="Forearm"+k
    var hand="Palm"+k
    var wrist="Wrist"+k
    var shoulder:Vector2=solved["Clavicle"+k].origin
    var u:float=rest[upper].distance_to(rest[lower])
    var v:float=rest[lower].distance_to(rest[hand])
    var d=shoulder.distance_to(to)
    var stretch=clampf(d/(u+v),1.,1.056)
    var target=shoulder+shoulder.direction_to(to)*minf(d,(u+v)*stretch)
    ik_drift[k]=target.distance_to(to)
    var elbow:Vector2=inverse(shoulder,target,u*stretch,v*stretch,bend)
    var bias=rest[lower]+(shoulder-rest[upper])*.53+(target-rest[hand])*.47
    elbow=bias.lerp(elbow,amount)
    # Free running arms are authored as two linked rotating segments.
    # Equipment keeps the original hand constraint, even while running.
    var free_run=p.state=="run" and p.run_trace.has("swingFK_"+k) and (
        (not p.armed and p.take<=.24) if k=="A" else p.pistol<=.12)
    if free_run:
        var key=p.run_trace["swingFK_"+k]
        var upper_angle=deg_to_rad(float(key[0])+(3.5 if k=="B" else 0.))
        var lower_angle=upper_angle-deg_to_rad(float(key[1]))
        var authored_elbow=shoulder+Vector2.from_angle(upper_angle)*u
        var authored_hand=authored_elbow+Vector2.from_angle(lower_angle)*v
        elbow=elbow.lerp(authored_elbow,p.torso_follow)
        target=target.lerp(authored_hand,p.torso_follow)
        ik_drift[k]=0.
        if k=="A":p.main=target
        else:p.alt=target
    # Perspective control of the top seam at the pivot, avoiding the
    # inward elbow squeeze that a flat side-on solution would produce.
    if panel_distance>.0:
        var front_elbow=Vector2(72. if k=="A" else 108.,67.)
        elbow=elbow.lerp(front_elbow,panel_distance*.83)
    # The gather travels around the outside of the shoulder, leaving
    # enough projected span for the same elbow pole. No side flip.
    var wrist_pos=elbow.lerp(target,rest[lower].distance_to(rest[wrist])/v)
    var palm_control=(target-elbow).angle()
    var carried=(p.armed or p.take>.24) if k=="A" else p.pistol>.12
    if carried:
        var prop=deg_to_rad(p.angle)
        if p.lock>0.:prop=lerp_angle(prop,blade.guide_angle,p.lock)
        if k=="B":
            prop=lerp_angle(deg_to_rad(p.gun),blade.gun_axis,p.holster_lock)
        var roll=.57*sin(2.*(prop-PI*.5-palm_control)) if k=="A" else .41*sin(angle_difference(palm_control,prop))
        palm_control+=roll
        if k=="A" and p.state=="three":
            # Author the crease across the cuff. A tangential bias keeps
            # the longitudinal hilt distinct from the wrist even when their
            # screen projections approach one another during a pass.
            var hand_key=p.curve([[0,13,.4],[3,-4,.56],[6,-42,.52],[10,-42,.42],[12,-9,.38],
                [14,43,.95],[17,65,1.],[21,73,.83],[25,66,.84],[27,30,.71],[29,-29,.68],
                [32,-60,.56],[37,-115,.3],[42,-240,.12],[47,-275,.17],[50,-351,.32],[52,-398,.60],
                [54,-410,.90],[56,-418,.89],[59,-403,.95],[62,-379,.70],[65,-334,.42],[70,-307,.64],[77,-322,.48],[82,-347,.40]],p.age_at_step)
            var local=(target-elbow).angle()
            var request=hand_key[1]*PI/180.
            request=local+clampf(angle_difference(local,request),-.77,.77)
            palm_control=lerp_angle(palm_control,request,hand_key[2])
        var previous=hand_dofs.get(k,palm_control)
        palm_control=previous+clampf(angle_difference(previous,palm_control),-.49,.49)
        hand_dofs[k]=palm_control
        # Register the cuff, not just the grip. A curved wrist is the
        # final link of the chain. Keep its visible width under extension.
        var close=.97*(5. if k=="A" else 5.4)
        wrist_pos=target-Vector2.from_angle(palm_control)*close
        var revised=inverse(shoulder,wrist_pos,u*stretch,rest[lower].distance_to(rest[wrist])*stretch,bend)
        var pole=.78
        elbow=elbow.lerp(revised,pole*amount)
        physical_cuff[k]=wrist_pos
    else:hand_dofs.erase(k)
    arm_report[k]={"shoulder":v(shoulder),"elbow":v(elbow),"wrist":v(wrist_pos),"desired":v(to),
        "target":v(target),"reach":d/(u+v),"anatomical":(target-elbow).angle(),"roll":palm_control}
    point(upper,shoulder,elbow,rest[lower])
    point(lower,elbow,wrist_pos,rest[wrist])
    point(wrist,wrist_pos,target,rest[hand])
    crease("Cuff"+k,elbow,upper,lower)
    var delta=(target-elbow).angle()-(rest[hand]-rest[lower]).angle()
    axis(hand,target,delta+dir)
    grip_points[k]=target
    return target

func weigh_body(p):
    # Centre of participating body masses in this 2-D projection. The
    # costume is secondary, and the equipment is not treated as body mass.
    var centre=Vector2.ZERO
    var mass=0.
    for group in [["Face","Neck",.084],["Pelvis","Loin",.215],["Spine","Chest",.297],
        ["ShoulderA","ForearmA",.028],["ShoulderB","ForearmB",.028],["ForearmA","PalmA",.022],["ForearmB","PalmB",.022],
        ["ThighA","ShinA",.097],["ThighB","ShinB",.097],["ShinA","HeelA",.043],["ShinB","HeelB",.043],
        ["HeelA","ToeA",.012],["HeelB","ToeB",.012]]:
        var a=solved[group[0]].origin
        var b=solved[group[1]].origin
        mass+=group[2]
        centre+=(a+b)*.5*group[2]
    estimate=centre/mass
    var global_c=to_global(estimate)
    var floor_y=616.
    var bounding=[]
    var current={}
    for k in ["A","B"]:
        var pr=p.run_trace.get(k,["",[]])
        var sole_mode:String=pr[0]
        var as_pivot=not pr[1].is_empty()
        var forward=to_global(contact[k][0])
        var rear=to_global(contact[k][1])
        var socket=rear if sole_mode=="heel" else forward if sole_mode=="toe" else Vector2.ZERO
        var low=socket.y+float(pr[2] if pr.size()>2 else 0.) if as_pivot else maxf(forward.y,rear.y)
        if as_pivot and absf(low-floor_y)<=.002:low=floor_y
        var gap=floor_y-low
        var pivot=p.state=="pivot"
        var placed=(k in p.near_contact or pivot) and absf(gap)<.02
        var heel_position=bones["Heel"+k].global_position
        var slip=-1.
        if placed:
            bounding.append(forward.x)
            bounding.append(rear.x)
            if not pivot:
                var swivel=socket if as_pivot else heel_position
                var slot=k+":"+sole_mode if as_pivot else k
                if not hold_origin.has(slot):hold_origin[slot]=swivel
                slip=absf(hold_origin[slot].x-swivel.x)
                for tag in [k+":heel",k+":toe",k]:
                    if tag!=slot:hold_origin.erase(tag)
        if not placed or pivot:
            for tag in [k,k+":heel",k+":toe"]:hold_origin.erase(tag)
        current[k]={"plant":placed,"heel":v(rear),"toe":v(forward),"floor_gap":snappedf(gap,.001),
            "goal":v(to_global(Vector2(p.rear if k=="A" else p.front))),"ankle":v(heel_position),"slide":snappedf(slip,.001),
            "leg":pedal[k]}
        if as_pivot:current[k]["pivot"]={"mode":sole_mode,"raw":v(socket),"target":pr[1],"error":snappedf(socket.distance_to(Vector2(pr[1][0],pr[1][1])),.001)}
    var width=[bounding.min(),bounding.max()] if not bounding.is_empty() else []
    var outside=-1. if bounding.is_empty() else maxf(0.,maxf(width[0]-global_c.x,global_c.x-width[1]))
    supports={"body":v(global_c),"stance":p.near_contact,"bounds":width,"feet":current,
        "outside":snappedf(outside,.001),"height":floor_y,"role":p.ground_role,"loaded":p.grounded}

func sync():
    for j in JOINTS:
        var id:String=j[0]
        var par:String=j[1]
        var local=solved[id] if par=="" else solved[par].affine_inverse()*solved[id]
        bones[id].transform=local

func sway(id:String,drive:float,rate:float,damp:float,cap:float,dt:float):
    var sample:Vector2=spring.get(id,Vector2.ZERO)
    var t=clampf(dt*60.,0.,1.5)
    sample.y+=((drive-sample.x)*rate-sample.y*damp)*t
    sample.x=clampf(sample.x+sample.y*t,-cap,cap)
    spring[id]=sample
    return sample.x

func hang_from(k:String,base:Vector2,angle:float,turn:float,lead:float):
    # Front-view projection: align the central rib before changing facing.
    # Opposite body headings now meet at the same pendant centre instead
    # of turning two large mirror-asymmetric silhouettes in a single frame.
    var q=base
    # While facing flips the retained cloth moves in world space. The weighty
    # velvet follows a more oblique route than the lighter loose hair.
    var trail=.18 if k.begins_with("Hair") else .31 if k.begins_with("Mantle") else .35
    var aligned=PI*.5+lead*trail-span[k].angle()
    if k in ["Hair1","Mantle1","Train1"]:q.x=lerpf(q.x,90.-lead*5.,turn)
    axis(k,q,lerp_angle(angle,aligned,turn),1.-.17*turn,1.)
    
func loose(p,dt):
    var chest:Vector2=solved.Chest.origin
    var baseWorld=to_global(chest)
    var worldDelta=baseWorld-history.get("chest",baseWorld)
    var acc=worldDelta-history.get("velocity",Vector2.ZERO)
    history.chest=baseWorld
    history.velocity=worldDelta
    var side=signf(global_transform.x.x)
    var wind=clampf(p.speed*.0033+.22*p.impulse,-1.,1.)
    var torsion=clampf(p.pitch-history.get("pitch",p.pitch),-.19,.19)
    history.pitch=p.pitch
    var surge=clampf(acc.x*side+2.4*p.impulse,-6.,6.)
    var vert=clampf(acc.y,-6.,6.)
    var fall=clampf(p.drop*.002,-1.,1.)
    var move=clampf(.65*wind+.17*fall,-1,1)
    var breath=sin(p.at*.044)
    # Each spring is integrated in local space. The first segment is bound
    # to the attachment. The angular state is transferred along each chain.
    var hair_w=sway("RootHair",move*.37+fall*.23+surge*.019+vert*.026-.70*torsion+.027*breath,.165,.39,.61,dt)
    var cloth_clearance=.45 if p.state=="run" else 1.
    # Let the velvet catch up over the first grounded braking ticks; preserve
    # spring inertia instead of widening clearance on the state-switch tick.
    if p.state=="brake":
        cloth_clearance=lerpf(.45,1.,smoothstep(0.,7.,float(p.age)))
    var hem_w=sway("Velvet",cloth_clearance*(move*.61+fall*.19+.036*surge+.019*vert-.46*torsion)+.010*breath,.077,.30,.56,dt)
    var hair_slide=p.turnLean*.25
    var windup=absf(p.turnLean)
    var lead=float(p.last_face*p.facing)
    var current_root=hair_w
    var old_w=hair_w
    for i in 4:
        var id="Hair"+str(i+1)
        var prev=initial[id]
        var delta=sway(id,old_w+wind*(.044+i*.012)+.03*sin(p.at*.041-i*.26)+torsion*.44,.19-i*.027,.38-i*.028,.78,dt)
        var angle=delta+hair_slide*(.37+.15*i)+p.pitch*(.62-.13*i)
        var base=at(prev,rest[id])
        hang_from(id,base,angle,windup,lead)
        old_w=delta
    old_w=hem_w
    for i in 4:
        var id="Mantle"+str(i+1)
        var delta=sway(id,old_w+.060*wind+.007*breath,.15-i*.025,.34-i*.02,.87,dt)
        var q=at(initial[id],rest[id])
        var angle=(.30+.29*i)*delta+p.pitch*(.76-.23*i)*cloth_clearance+hair_slide*(.31+.07*i)
        hang_from(id,q,angle,windup,lead)
        old_w=delta
    var tail_w=sway("Border",hem_w+cloth_clearance*(wind*.12+surge*.022),.10,.31,.76,dt)
    for i in 3:
        var id="Train"+str(i+1)
        var edge=sway(id,tail_w+.037*wind+.021*sin(.047*p.at-i*.33),.14-i*.027,.33-i*.033,.93,dt)
        var ang=edge*(.52+.24*i)+p.pitch*(.46-i*.10)*cloth_clearance+hair_slide*(.23+.094*i)
        hang_from(id,at(initial[id],rest[id]),ang,windup,lead)
        tail_w=edge
    var chain=sway("jewelry",surge*.09+p.pitch*.5+wind*.16+.041*breath,.28,.26,.52,dt)
    axis("Clasp1",at("Chest",rest.Clasp1),p.pitch+.55*chain)
    axis("Clasp2",at("Clasp1",rest.Clasp2),p.pitch+chain)
    var fur=sway("ermine",.028*surge+.031*vert+.12*move-.13*torsion,.19,.4,.26,dt)
    axis("Epaulette",at("Chest",rest.Epaulette),p.pitch+.6*fur)
    var panel=sway("silk",.09*vert+torsion*.06+.13*breath,.29,.52,.75,dt)
    axis("SidePanel",at("Spine",rest.SidePanel)+Vector2(0,panel),p.pitch)
    cloth_metrics={"hair":spring.Hair4.x,"hair_root":current_root,"cape":hem_w,"hem":tail_w,"jewel":chain,"panel":panel,"breath":breath,"fur":fur}

func pose(p,dt):
    var hip=PELVIS+p.hips
    var lean=p.pitch
    var phase=sin(p.at*.044)
    var spine_angle=lean*.87+p.torque*.19
    var loosen=sin(p.at*.044)*.85
    var chest_drop=Vector2(.11*loosen,-loosen)
    axis("Pelvis",hip,p.tilt)
    if p.torso_follow>0.:
        var aim=hip+(rest.Loin-rest.Pelvis).rotated(lean*.96+p.tilt*.14)
        axis("Loin",at("Pelvis",rest.Loin).lerp(aim,p.torso_follow),lean*(.48+.53*p.torso_follow)-p.torque*.20)
    else:
        axis("Loin",at("Pelvis",rest.Loin),lean*.48-p.torque*.20)
    axis("Spine",at("Loin",rest.Spine)+.38*chest_drop,spine_angle)
    axis("Chest",at("Spine",rest.Chest)+.62*chest_drop+Vector2(p.coil,0),lean,1.+p.width)
    var nudge=Vector2(1.8,-.18*(p.hips.y-10.))*p.torso_follow
    axis("Neck",at("Chest",ROOT_N)+nudge,lean*.64+p.look)
    axis("Face",at("Neck",rest.Face),lean*.55+p.look)
    if p.torso_follow>0.:
        # Keep the gaze on a narrower vertical rail during the running
        # support exchange. Share the small correction over the spine and
        # neck. Do not translate the entire player or scale the head.
        var dy=clampf((39.8-(solved.Face.origin.y+p.y))*.61,-4.25,4.25)*p.torso_follow
        for half in [["Spine",.22],["Chest",.47],["Neck",.82],["Face",1.]]:
            var t0:Transform2D=solved[half[0]]
            t0.origin.y+=dy*float(half[1])
            solved[half[0]]=t0
    var push=p.collar
    for k in ["A","B"]:
        var joint="Clavicle"+k
        var q=push if k=="A" else Vector2(-push.x*.56,-push.y*.38)
        if k=="B" and p.state=="run" and p.run_trace.has("swingFK_B") and p.pistol<=.12:
            var trail=smoothstep(109.,146.,float(p.run_trace.swingFK_B[0]))*p.torso_follow
            q+=Vector2(-5.2,-1.8)*trail
        if k=="B" and p.pistol>.10:q+=Vector2(p.pistol*3.,-2.*p.pistol)
        var center=at("Chest",rest[joint])+q
        axis(joint,center,lean+p.torque*(1. if k=="A" else -.71))
    var side=absf(p.turnLean)
    panel_distance=side
    var front=side>=.79
    var quarter=side>.195 and not front
    skin.Hat.visible=not (front or quarter)
    skin.Face.visible=skin.Hat.visible
    var fixed_face=front and p.facing<0 and skin.has("FrontReverse")
    skin.Front.visible=front and not fixed_face
    skin.Face.texture=eyelids if p.at%274 in [128,129,130,131] else gaze_normal
    # One continuous route passes behind the near rim of the hat. The
    # depth transition happens only above it; no scale, fade or asset swap.
    var high=(p.state=="three" and p.age_at_step>=31 and p.age_at_step<=45)
    skin.Hat.z_index=24 if high else 14
    skin.Face.z_index=23 if high else 13
    skin.Quarter.visible=quarter
    skin.Couture.visible=not front
    skin.PanelFront.visible=front and not fixed_face
    if skin.has("FrontReverse"):
        skin.FrontReverse.visible=fixed_face
        skin.PanelFrontReverse.visible=fixed_face
        for id in ["A","B"]:
            skin["Stocking"+id].visible=side<=.29
            skin["StockingQuarter"+id].visible=side>.29 and not front
            skin["StockingFront"+id].visible=front
        skin.SeamA.visible=p.useA>.09
        skin.SeamB.visible=p.useB>.09
        skin.SeamB.z_index=15 if p.pistol>.12 else (9 if p.state=="run" and p.torso_follow>.32 else 5)
        skin.SleeveB.visible=p.useB<=.09
        skin.SleeveA.z_index=16
        skin.SleeveA.visible=true
    skin.Clasp.visible=not front
    leg("A",p.rear,p.rear_roll,p.load,p.state=="run" and "A" in p.near_contact,p.run_trace.get("flight_fk_A",[]) if p.state=="run" else [])
    leg("B",p.front,p.front_roll,p.load,p.state=="run" and "B" in p.near_contact,p.run_trace.get("flight_fk_B",[]) if p.state=="run" else [])
    loose(p,dt)
    var sling=at("Chest",rest.Scabbard)
    var sheath_angle=p.pitch*.52+deg_to_rad(-34.)+p.bank
    # The scabbard responds to chest yaw as a rigid 3-D line projected to
    # the screen. Never shorten its vertical component at the front plane.
    var projection_vector=Vector2(cos(sheath_angle)*(1.-side),sin(sheath_angle))
    sling.x=lerpf(sling.x,90.,side)
    axis("Scabbard",sling,projection_vector.angle(),projection_vector.length(),1.-.47*side)
    var mounting=at("Pelvis",rest.Holster)
    mounting.x=lerpf(mounting.x,90.,side)
    axis("Holster",mounting,p.tilt)
    var approach:Vector2=blade.traverse(p)
    var main=p.main.lerp(approach,p.lock)
    var alt=p.alt
    if p.pistol>0.:alt=blade.pull(p,alt)
    if p.state=="reprise" and p.travel_proof.has("off_hand_arc") and p.pistol<=.12:
        var h=p.travel_proof.off_hand_arc
        var t0=Vector2.from_angle(deg_to_rad(h[0]))*float(h[1])
        alt=alt.lerp(solved.ClavicleB.origin+t0,h[2])
        p.alt=alt
    var a:Vector2=arm("A",main,p.useA,p.wrist,1.,p)
    var b:Vector2=arm("B",alt,p.useB,-.09*p.pistol,1.,p)
    blade.commit(p,a,b)
    sync()
    blade.measure(p)
    weigh_body(p)
    actual_head=at("Face",Vector2(93,30))

func v(x):return [snappedf(x.x,.001),snappedf(x.y,.001)]
func record():
    var points={}
    for id in solved:points[id]=v(solved[id].origin)
    var fk={}
    for which in ["A","B"]:
        var palm=bones["Palm"+which]
        fk[which]=snappedf(to_local(palm.global_position).distance_to(grip_points[which]),.0001)
    return {"support":supports.duplicate(true),"arm_ik":arm_report.duplicate(true),"bones":points,"fk":fk,"clamp":ik_drift.duplicate(),"secondary":cloth_metrics.duplicate(),"soles":[v(contact.A[0]),v(contact.A[1]),v(contact.B[0]),v(contact.B[1])],"weapon":blade.record()}

