extends Node2D
## Equipment is independent. The blade, pistol and palm-cover share actual
## Marker2D nodes below the C01 hand bones. The open sheath never swaps with a
## hand prop. The only clipped pixels are admitted through the measured lip.
const GRIP=Vector2(116,14)
const THROAT=Vector2(101,14)
const GUARD=Vector2(103,14)
const EDGE=Vector2(5,10)
const POMMEL=Vector2(151,13)
const W02=Vector2(9,17)
const MUZZLE=Vector2(61,7)
var owner_rig
var art
var sockets={}
var blade:Sprite2D
var blade_far:Sprite2D
var stored:Sprite2D
var scabbard:Sprite2D
var hand_a:Sprite2D
var hand_b:Sprite2D
var pistol:Sprite2D
var gun_at_hip:Sprite2D
var pocket:Sprite2D
var patches={}
var wraps={}
var ring:Sprite2D
var back_a:Sprite2D
var back_b:Sprite2D
var patch_alpha={}
var under={}
var wrist_A
var wrist_B
var last_phase=""
var previous_knuckles=0.
var last_wristB=0.
var ink_weapon={}
var skin_test={}
var seen_sleeve={}
var actual_wrap=Vector2.ZERO
var art_wrap_active=false
var art_off_active=false
var off_wrap=0.
var centerline=Vector2.ZERO
var ribs=PackedVector2Array()
var outward=Vector2.ZERO
var mouth=Vector2.ZERO
var seat=Vector2.ZERO
var wrist=Vector2.ZERO
var last_edge=Vector2.ZERO
var last_guard=Vector2.ZERO
var guard=Vector2.ZERO
var tip=Vector2.ZERO
var case_end=Vector2.ZERO
var hook=Vector2.ZERO
var signed_depth=1.
var guide_angle=0.
var issued=0.
var reveal=0.
var guide_gap=0.
var tip_view=1.
var on=false
var armed=false
var source_gate=0.
var throat_y=14.
var guided_rotation=0.
var visible_edge=Vector2(4.5,9.5)
var guide_actual=0.
var ring_start=0.
var gun_axis=0.
var draw_at=Vector2.ZERO
var gunhand=Vector2.ZERO
var muzzle_basis=Vector2.RIGHT
var emitter=Vector2.ZERO
var active=0
var check_edge=[]
var tethered=false
var gauge=Vector2.ZERO
var switch=0
var trace={}
var fixture
var carried_by="back"

func setup(master,lib):
    owner_rig=master
    art=lib
    for k in ["PalmA","PalmB","Scabbard","Holster"]:
        var hook_node=Marker2D.new()
        hook_node.name=k+"Socket"
        owner_rig.bones[k].add_child(hook_node)
        sockets[k]=hook_node
    for k in ["closed","sweep","palm","open","hook","ridge"]:
        patches[k]=load("res://parts/hand_"+k+".png")
        wraps[k]=load("res://parts/fingers_"+k+".png")
        patch_alpha[k]=wraps[k].get_image()
        if patch_alpha[k].is_compressed():patch_alpha[k].decompress()
    for k in ["closed","ridge","sweep"]:
        var name0="w01_"+k
        wraps[name0]=load("res://parts/fingers_"+name0+".png")
        patches[name0]=patches[k]
        patch_alpha[name0]=wraps[name0].get_image()
        if patch_alpha[name0].is_compressed():patch_alpha[name0].decompress()
    # Coordinates use the original atlas grip center, not a guessed bounding box.
    scabbard=item("w01_open",sockets.Scabbard,Vector2(94,16),-4)
    ring=item("w01_shoulder_ring",sockets.Scabbard,Vector2(4,8),17)
    stored=item("w01_sheathed",sockets.Scabbard,Vector2(94,16),-3)
    stored.material.set_shader_parameter("gate_u",101./160.)
    blade=item("w01_drawn",sockets.PalmA,GRIP,18)
    pocket=item("w02_case",sockets.Holster,Vector2(10,4),6)
    gun_at_hip=item("w02_canticle",sockets.Holster,W02,5)
    gun_at_hip.self_modulate=Color(.78,.76,.73)
    gun_at_hip.rotation_degrees=98.
    gun_at_hip.scale=Vector2(.74,.74)
    gun_at_hip.position=-Vector2(9,-5).rotated(gun_at_hip.rotation)
    gun_at_hip.region_enabled=true
    gun_at_hip.region_rect=Rect2(0,0,26,26)
    pistol=item("w02_canticle",sockets.PalmB,W02,17)
    pocket.self_modulate=Color(.82,.80,.78)
    back_a=patch(sockets.PalmA,17)
    back_b=patch(sockets.PalmB,16)
    blade_far=item("w01_drawn",sockets.PalmA,GRIP,18)
    blade_far.hide()
    hand_a=patch(sockets.PalmA,20)
    hand_b=patch(sockets.PalmB,19)
    var raw:Image=lib.bundle("w01_drawn").maps.albedo.get_image()
    ink_weapon.A=raw
    ink_weapon.B=lib.bundle("w02_canticle").maps.albedo.get_image()
    if ink_weapon.B.is_compressed():ink_weapon.B.decompress()
    if raw.is_compressed():raw.decompress()
    for i in 160:
        var a=32
        var b=-1
        for j in 32:
            if raw.get_pixel(i,j).a>.5:
                a=mini(a,j); b=maxi(b,j)
        ribs.append(Vector2(14.,.1) if a>b else Vector2(.5*(a+b+1),.5*(b-a+1)))
    blade.material.set_shader_parameter("profile",ribs)
    blade.material.set_shader_parameter("roll_active",true)
    blade_far.material.set_shader_parameter("profile",ribs)
    blade_far.material.set_shader_parameter("roll_active",true)

func item(which,parent,grip,z):
    var pack=art.bundle(which)
    var obj=art.sprite(parent,which,Vector2.ZERO,Color.WHITE,Vector2.ZERO,z)
    obj.offset=-grip
    obj.light_mask=2
    var shade=ShaderMaterial.new()
    shade.shader=preload("res://shaders/fabric.gdshader")
    shade.set_shader_parameter("dyes",pack.maps.mask)
    shade.set_shader_parameter("weather",pack.maps.get("weather",pack.maps.mask))
    shade.set_shader_parameter("has_volume",pack.maps.has("weather"))
    shade.set_shader_parameter("kind",6)
    obj.material=shade
    return obj

func patch(slot,z):
    var obj=Sprite2D.new()
    slot.add_child(obj)
    obj.centered=false
    obj.z_index=z
    obj.light_mask=2
    obj.self_modulate=Color(.96,.94,.99)
    obj.name="Overlapping fingers"
    obj.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    return obj

func traverse(p):
    var rack=owner_rig.solved.Scabbard
    guide_angle=rack.get_rotation()
    outward=Vector2.from_angle(guide_angle)
    mouth=rack*Vector2(7,-2)
    case_end=rack*Vector2(-90,-6)
    seat=rack*Vector2(22,-2)
    # Orthographic view along the enchanted prop. The plane swings toward
    # the lens while the long flat rests inside the sleeve. The projected
    # amount emerging is exactly the registered distance from hand to lip.
    var span=15.+96.5*p.slide
    var reach=15.+p.slide*31.
    reveal=p.slide
    source_gate=maxf(0.,GRIP.x-span)
    # The first actual opaque tip texel is (4,9); treating y=14 as the
    # point made a four-pixel miss despite a perfect dummy-axis readout.
    # Read the profile beneath the mouth. Restore the guide centre for
    # the guard section, whose hanging metalwork is not part of the blade.
    var column=clampi(floori(source_gate),4,101)
    var value=lerpf(ribs[column].x,ribs[column+1].x,fposmod(source_gate,1.))
    if column==4:value=visible_edge.y
    throat_y=lerpf(14.,value,1.-smoothstep(88.,97.,source_gate))
    var offset=throat_y-GRIP.y
    var length_in_view=sqrt(maxf(.01,reach*reach-offset*offset))
    tip_view=length_in_view/span
    guided_rotation=guide_angle+atan2(offset,length_in_view)
    return mouth+outward*reach

func pull(p,normal:Vector2):
    var fixture_xf=owner_rig.solved.Holster
    draw_at=fixture_xf*gun_at_hip.position
    gun_axis=fixture_xf.get_rotation()+gun_at_hip.rotation
    return normal.lerp(draw_at,p.holster_lock)

func centroid(family:String):
    return Vector2(10.5,6.) if family.ends_with("ridge") else Vector2(11.,6.)
func glove(obj:Sprite2D,family:String,pitch:float):
    var back=back_a if obj==hand_a else back_b
    back.visible=obj.visible
    back.texture=patches[family]
    obj.texture=wraps[family]
    var center=centroid(family)
    obj.offset=-center
    obj.scale=Vector2(.995,.995)
    obj.set_meta("family",family)
    obj.rotation=pitch
    obj.self_modulate=Color(.96,.94,.99)
    if family.begins_with("w01_"):
        obj.scale=Vector2(1.11,1.10)
        obj.self_modulate=Color(1.14,1.08,1.01)
    back.transform=obj.transform
    back.scale=Vector2(.995,.995)
    back.offset=obj.offset

func commit(p,a:Vector2,b:Vector2):
    var previous=armed
    wrist=a
    gunhand=b
    armed=p.armed
    on=p.pistol>0.
    tethered=p.lock>.999
    active=p.swing
    var pre=owner_rig.solved.PalmA
    stored.visible=not armed
    blade.visible=armed
    scabbard.visible=true
    hand_a.visible=armed or p.take>.24
    owner_rig.skin.GloveA.visible=not hand_a.visible
    hand_b.visible=p.pistol>.12
    owner_rig.skin.GloveB.visible=not hand_b.visible
    var entered=p.pistol>=.995
    gun_at_hip.visible=not entered
    pistol.visible=entered
    owner_rig.skin.SleeveB.z_index=15 if p.pistol>.12 else 5
    var ang=deg_to_rad(p.angle)
    var projection:float=p.project
    if p.lock>0.:
        ang=lerp_angle(ang,guided_rotation,p.lock)
        projection=lerpf(projection,tip_view,p.lock)
    blade.rotation=ang-pre.get_rotation()
    blade.scale=Vector2(projection,1.)
    # The upper brass loop covers the master seam at rest. It always
    # rides the Scabbard bone, and disappears behind an active forearm.
    ring.z_index=17 if maxf(p.useA,p.useB)<.095 else 7
    ring.visible=absf(p.turnLean)<.75
    stored.z_index=18 if p.take>.77 else -3
    blade.z_index=18
    signed_depth=cos(deg_to_rad(p.edge))
    blade.material.set_shader_parameter("rail_cos",signed_depth)
    blade.material.set_shader_parameter("roll_hand",1.)
    var gate=source_gate/160. if p.lock>.999 else 0.
    blade.material.set_shader_parameter("gate_u",gate)
    var depth_on=p.phase3_pilot and p.state=="cut" and p.donor_tick>=0. and armed
    blade_far.visible=depth_on
    hand_a.z_index=22 if depth_on else 20
    back_a.z_index=21 if depth_on else 17
    blade.material.set_shader_parameter("item_depth_pass",1 if depth_on else 0)
    if depth_on:
        var solved_blade=owner_rig.pilot_fk.cache.blade
        var marks=solved_blade.rotated_markers
        var z=Vector3(marks.GripCenter[2],marks.BladeTip[2],solved_blade.head_plane)
        if solved_blade.fitted:z=Vector3(solved_blade.depth_override[0],solved_blade.depth_override[1],z.z)
        blade.z_index=20
        blade_far.transform=blade.transform
        for pair in [["rail_cos",signed_depth],["roll_hand",1.],["gate_u",gate],["item_depth_pass",-1],["item_depth",z]]:
            blade_far.material.set_shader_parameter(pair[0],pair[1])
        blade.material.set_shader_parameter("item_depth",z)
    # Hands are separate near-side cutouts. Their ridge and thumb rotate
    # with the wrist; the shaft remains behind the tips and visible at
    # both ends. This is not a texture pasted on the end of the forearm.
    var family="closed"
    if not armed:family="open" if p.take<.78 else "hook"
    elif absf(signed_depth)<.51:family="sweep"
    elif signed_depth<0.:family="ridge"
    # The glove angle comes from the final solved palm-to-cuff link, not
    # from a second incompatible cosmetic wrist controller.
    var knuckles=(a-owner_rig.solved.WristA.origin).angle()
    previous_knuckles=knuckles
    last_phase=p.state if hand_a.visible else ""
    # Wrist remains connected to the cuff, but the opposing finger plane
    # follows the handle roll a little so the bare grip cannot read as
    # simply emerging end-on from the forearm.
    var gripping=knuckles
    if armed and p.lock<.15:
        var cross=ang+PI*.5
        if absf(angle_difference(knuckles,cross))>PI*.5:cross-=PI
        gripping+=clampf(angle_difference(knuckles,cross),-.23,.23)*.72
    if armed and family in ["closed","ridge","sweep"]:family="w01_"+family
    glove(hand_a,family,gripping-pre.get_rotation())
    var wrap_pilot:bool=p.get("phase6_hand")==true and armed and p.lock<.15
    art_wrap_active=wrap_pilot
    if wrap_pilot:
        # Keep the palm socket, same underlying wrist and grip registration.
        # The overlay interpolates three aligned drawings rather than swapping
        # whole hands by state or spinning a generic bright fist.
        var hand_z:=0.
        if depth_on:
            hand_z=float(owner_rig.pilot_fk.cache.A.adjusted3[2].z)
        elif owner_rig.arm_report.A.has("palm_depth"):
            hand_z=float(owner_rig.arm_report.A.palm_depth)
        var side0:=smoothstep(.16,.78,absf(hand_z))
        var cover0:=smoothstep(-.72,.66,signed_depth)
        # The left-facing view is not a duplicate of the near-facing
        # dressing. Its forward forearm lies under the far sleeve;
        # expose the wrap according to the actual signed palm turn.
        if p.facing<0 and p.get("phase6_offhand")==true:
            cover0=clampf(cover0+.18*hand_z,0.,1.)
        actual_wrap=Vector2(side0,cover0)
        var mat=hand_a.material
        if not mat is ShaderMaterial:
            mat=ShaderMaterial.new()
            mat.shader=preload("res://parts/RegisteredWrap06.gdshader")
            hand_a.material=mat
        mat.set_shader_parameter("ridge",wraps.w01_ridge)
        mat.set_shader_parameter("sweep",wraps.w01_sweep)
        mat.set_shader_parameter("closed0",wraps.w01_closed)
        mat.set_shader_parameter("side_amount",side0)
        mat.set_shader_parameter("back_amount",cover0)
        mat.set_shader_parameter("active_wrap",true)
        hand_a.self_modulate=Color(1.035,1.015,1.005)
    elif hand_a.material is ShaderMaterial:
        hand_a.material.set_shader_parameter("active_wrap",false)
    var pistol_angle=lerp_angle(deg_to_rad(p.gun),gun_axis,p.holster_lock)
    var g=owner_rig.solved.PalmB.get_rotation()
    pistol.rotation=pistol_angle-g
    var down=clampf(p.holster_lock,0.,1.)
    pistol.scale=Vector2.ONE*lerpf(1.,.74,down)
    pistol.region_enabled=down>.02
    pistol.region_rect=Rect2(0,0,roundf(62.-36.*down),26)
    var turn=(b-owner_rig.solved.WristB.origin).angle()
    last_wristB=turn
    glove(hand_b,"palm" if entered else "hook",turn-g)
    art_off_active=entered and p.get("phase6_offhand")==true
    if art_off_active:
        # W02 uses its own forefinger/thumb artwork. The overlap follows
        # the actual grip axis vs wrist, never a second prop/socket.
        var crossing=absf(sin(turn-pistol_angle))
        off_wrap=.19+.25*smoothstep(.28,.9,crossing)
        var m=hand_b.material
        if not m is ShaderMaterial:
            m=ShaderMaterial.new()
            m.shader=preload("res://parts/RegisteredWrap06.gdshader")
            hand_b.material=m
        m.set_shader_parameter("ridge",wraps.palm)
        m.set_shader_parameter("sweep",wraps.hook)
        m.set_shader_parameter("closed0",wraps.palm)
        m.set_shader_parameter("side_amount",off_wrap)
        m.set_shader_parameter("back_amount",0.)
        m.set_shader_parameter("active_wrap",true)
        hand_b.self_modulate=Color(.965,.948,.959)
    elif hand_b.material is ShaderMaterial:
        hand_b.material.set_shader_parameter("active_wrap",false)
    # Record the transformed geometry, not proxy targets.
    var transform_a=pre*blade.transform
    var transform_b=owner_rig.solved.PalmB*pistol.transform
    var transform_s=owner_rig.solved.Scabbard
    hook=transform_a*(blade.offset+POMMEL)
    gauge=transform_a*(blade.offset+GRIP)
    emitter=transform_b*(pistol.offset+MUZZLE)
    muzzle_basis=transform_b.x.normalized()
    issued=transform_a.x.length()
    last_edge=tip
    last_guard=guard
    var guided_y=throat_y if tethered else GRIP.y+(visible_edge.y-GRIP.y)*signed_depth
    tip=transform_a*(blade.offset+Vector2(maxf(gate*160.,visible_edge.x),guided_y))
    guard=transform_a*(blade.offset+GUARD)
    if not previous:last_edge=tip;last_guard=guard
    var lip=transform_a*(blade.offset+Vector2(gate*160.,throat_y))
    guide_gap=mouth.distance_to(lip) if armed and tethered else 0.
    guide_actual=mouth.distance_to(transform_a*(blade.offset+visible_edge)) if armed and tethered and p.slide>=.99999 else -1.
    carried_by="glove" if armed else "back"
    var datum=transform_b*(W02+pistol.offset)
    trace={"phase":p.state,"held":armed,"seat":v(seat),"main":v(a),"alt":v(b),"mount":v(transform_s.origin),
        "mouth":v(mouth),"sheath_end":v(case_end),"grip":v(gauge if armed else seat),
        "guard":v(guard if armed else transform_s*Vector2(9,-2)),
        "tip":v(tip if armed else case_end),"hook":v(hook if armed else transform_s*Vector2(57,-3)),
        "tip_to_case":snappedf(guide_actual,.0001),"throat_sampling":[gate*160.,throat_y],"sleeve_distance":snappedf(guide_gap,.0001),"grip_distance":snappedf(a.distance_to(gauge),.0001) if armed else -1.,
        "grip_gun":snappedf(b.distance_to(datum),.0001) if entered else -1.,
        "held_pistol":entered,"muzzle":v(emitter),"projection":issued,
        "finger":family if hand_a.visible else "master","finger_angle":knuckles,"tip_view":signed_depth,
        "cut_angle":ang,"slide":p.slide,"guided":tethered,"swing":active,"blade_fx":false,"weapon_parent":str(blade.get_parent().get_path())}

func alpha_at(src,u):
    var px=Vector2i(u.floor())
    if px.x<0 or px.y<0 or px.x>=src.get_width() or px.y>=src.get_height():return false
    return src.get_pixelv(px).a>.49

func art_ink(u:Vector2)->bool:
    var ij=Vector2i(u.floor())
    if not Rect2i(0,0,15,12).has_point(ij):return false
    var a:float=patch_alpha.w01_ridge.get_pixelv(ij).a
    var b:float=patch_alpha.w01_sweep.get_pixelv(ij).a
    var c:float=patch_alpha.w01_closed.get_pixelv(ij).a
    return lerpf(lerpf(a,c,actual_wrap.y),b,actual_wrap.x)>.60

func off_ink(u:Vector2)->bool:
    var ij=Vector2i(u.floor())
    if not Rect2i(0,0,15,12).has_point(ij):return false
    return lerpf(patch_alpha.palm.get_pixelv(ij).a,patch_alpha.hook.get_pixelv(ij).a,off_wrap)>.60

func painted_contact(k:String,hand,prop,seat0,axis_local):
    # Probe two ACTUAL RGBA images in their independently transformed object
    # spaces. This test does more than compare two declared marker origins.
    var sample_art=(k=="A" and art_wrap_active)
    var sample_off=(k=="B" and art_off_active)
    var finger_src=patch_alpha[hand.get_meta("family")]
    var prop_src=ink_weapon[k]
    var seen=0
    var outer0=0
    var outer1=0
    var center=0
    var offsets=[]
    for i in range(-11,17):
        var u=seat0+axis_local*i
        var z=prop.to_global(prop.offset+u)
        var texel=hand.to_local(z)-hand.offset
        var covered=art_ink(texel) if sample_art else off_ink(texel) if sample_off else alpha_at(finger_src,texel)
        var raw_ok=alpha_at(prop_src,u)
        if covered and raw_ok:
            seen+=1
            offsets.append(i)
            if abs(i)<=1:center+=1
        elif raw_ok:
            if i<0:outer0+=1
            elif i>0:outer1+=1
    var grip_world=prop.to_global(prop.offset+seat0)
    var back=back_a if k=="A" else back_b
    var actual=owner_rig.bones["Palm"+k].global_position
    var gauntlet=hand.to_local(grip_world)-hand.offset
    var wrist0=owner_rig.bones["Wrist"+k].global_position
    var cuff0=hand.to_global(hand.offset+Vector2(5.5,6.))
    return {"samples":seen,"center":center,"shaft_out":[outer0,outer1],
        "front":hand.z_index>prop.z_index and hand.visible and prop.visible,
        "rear":back.visible and back.z_index<prop.z_index,
        "wrap_uv_error":snappedf((hand.to_global(hand.offset+gauntlet)-back.to_global(back.offset+gauntlet)).length(),.0001),
        "rgba":(art_ink(gauntlet) if sample_art else off_ink(gauntlet) if sample_off else alpha_at(finger_src,gauntlet)) and alpha_at(prop_src,seat0),
        "art_wrap":v(actual_wrap) if sample_art else [off_wrap] if sample_off else [],
        "hand_uv":v(gauntlet),"cuff_error":snappedf(cuff0.distance_to(wrist0),.001),
        "wrist":v(wrist0),"shaft":v(grip_world),"knuckles":v(actual),
        "global_error":snappedf(actual.distance_to(grip_world),.00001)}

func measure(p):
    trace["contact_A"]=painted_contact("A",hand_a,blade,GRIP,Vector2.RIGHT) if armed else {}
    trace["contact_B"]=painted_contact("B",hand_b,pistol,W02,Vector2(.34,-.94)) if pistol.visible else {}
    trace["finger_B"]=last_wristB
    trace["case_world"]=v(scabbard.to_global(scabbard.offset+Vector2(4,10)))
    trace["lip_world"]=v(scabbard.to_global(scabbard.offset+THROAT))
    trace["primary_world"]=v(sockets.PalmA.global_position)
    trace["off_world"]=v(sockets.PalmB.global_position)
    trace["projection_sign"]=signf(blade.transform.determinant())
    trace["pregrip"]=snappedf(wrist.distance_to(seat),.001) if p.lock>.99 and p.slide<.001 else -1.
    trace["holster_error"]=snappedf(gunhand.distance_to(draw_at),.001) if p.holster_lock>.99 else -1.

func v(x):return owner_rig.v(x)
func record():return trace.duplicate(true)

func swept_ring(pos:Vector2,r:float):
    if not armed or active<=0:return false
    # Swept blade capsule against the existing trial target; no stale,
    # generic melee box. Sub-sample the actual previous/current edges.
    for j in 9:
        var u=j/8.
        var d=Geometry2D.get_closest_point_to_segment(pos,last_guard.lerp(guard,u),last_edge.lerp(tip,u))
        if pos.distance_to(d)<=r:return true
    return false

