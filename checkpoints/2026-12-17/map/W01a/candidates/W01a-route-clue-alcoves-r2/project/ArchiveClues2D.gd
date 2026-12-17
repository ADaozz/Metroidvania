extends "res://ChapelGate2D.gd"
## Local architectural evidence. Existing approved-layout positions and
## original registered material atoms, not a new gameplay permission.
var actual_mark={}
var clue:Sprite2D
var leaf:Sprite2D
var closed=Vector2.ZERO
var opened=Vector2.ZERO
var hinge=0.
var read_visual=false
var tween:Tween
var objects=[]
var exits=[]
var clue_kind=""
func tex(id:String,depth:String)->Dictionary:
    if not id.begins_with("ward-"):
        return super.tex(id,depth)
    var k=id+"_"+depth
    if cache.has(k):return cache[k]
    # Ward masters are direct PNG in R6, not Godot import-resource aliases.
    var cv:=CanvasTexture.new()
    var albedo=file_tex(id)
    var normal=file_tex(id+"-"+depth,true)
    assert(albedo.get_size()==normal.get_size())
    cv.diffuse_texture=albedo
    cv.normal_texture=normal if enabled else null
    cv.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    cv.specular_color=Color.BLACK
    cache[k]={"texture":cv,"normal":normal}
    return cache[k]
func configure_trace(m:Dictionary)->void:
    assert(str(m.kind)=="trace")
    actual_mark=m
func build(parent:Node2D,id:String,r,portals:Array,rad:Texture2D)->void:
    assert(actual_mark.flag==id and actual_mark.at.is_finite())
    super.build(parent,id,r,portals,rad)
    proof["real_F_mark"]=[actual_mark.at.x,actual_mark.at.y]
    proof["readable_kind"]=clue_kind
    proof["registered_component_instances"]=objects
    proof["real_exit_profiles"]=exits
    proof["no_new_collision_or_grants"]=true
    proof["visual_acceptance"]=false
func part(id:String,band:String,rect:Rect2,tint:Color)->Sprite2D:
    objects.append([id,band,rect.position.x,rect.position.y,rect.size.x,rect.size.y])
    return place(id,band,rect,tint)
func register_clue(rect:Rect2,s:Sprite2D,shift:Vector2,angle:float)->void:
    clue=part("rail-book","structure",rect,Color(.74,.71,.61))
    clue.name="Actual note bound to the existing local mark"
    clue.visible=false
    leaf=s;leaf.z_index+=1
    closed=leaf.position;opened=closed+shift;hinge=angle
func fixture_post(x:float,f:float,energy:float)->void:
    part("rail-post","structure",Rect2(x-14.,f-155.,31.,155.),Color(.66,.70,.68))
    scene_lantern(Vector2(x-35.,f-196.),42.,69.,energy,"Work light mounted on reading structure",true)
    attach_block(Rect2(x-9.,f-119.,18.,119.))
    contact_stamp(Vector2(x,f+2.),47.,15.,.65)
func put_exits(portals:Array,r)->void:
    for g in portals:
        var x:float=g.at.x
        var y:float=g.at.y
        exits.append([g.link.id,g.link.b,x,y,g.high])
        open_chapel_gate(g,room=="OT1")
        if g.high:
            tread_run(x-52.,x+52.,y-.2,"path",Color(.76,.77,.70),107.,17.)
            part("choir-pier","structure",Rect2(x-29.,y+13.,58.,r.floor-y-10.),Color(.65,.72,.70))
            var ax=x-71. if x>r.span*.5 else x+45.
            var ay=(r.floor+y)*.5
            tread_run(ax-23.,ax+42.,ay-.2,"path",Color(.75,.75,.70),68.,15.)
            part("ward-court-bracket","structure",Rect2(ax-23.,ay+8.,65.,r.floor-ay-4.),Color(.64,.67,.61))
func compose(id:String,r,portals:Array)->void:
    var f:float=r.floor
    var w:float=r.span
    var x:float=actual_mark.at.x
    match id:
        "OW1":
            clue_kind="reverse leadwork strip behind supported glass"
            back_air(Color("283236"),Color("394445"))
            brick(-159.,w+162.,-145.,f+12.,"wall",Color(.67,.68,.64))
            plaster_bay(x-233.,x+224.,f-286.,f+5.,Color(.66,.69,.66))
            part("lead-sash","wall",Rect2(x+59.,f-315.,196.,138.),Color(.65,.74,.73))
            wooden_header(x-262.,x+306.,f-359.,178.,26.,Color(.68,.65,.59),4.)
            part("lead-rack","structure",Rect2(x-235.,f-176.,189.,176.),Color(.74,.76,.66))
            var seat=Rect2(x-78.,f-150.,172.,150.)
            part("lead-rose","structure",seat,Color(.76,.76,.65))
            var lat=part("door-latch","structure",Rect2(x-19.,f-101.,43.,28.),Color(.68,.62,.49))
            register_clue(Rect2(x-30.,f-80.,64.,15.),lat,Vector2(31.,-4.),.24)
            furniture_feet(seat,PackedFloat32Array([.11,.87]),PackedFloat32Array([.99,.99]))
            scene_lantern(Vector2(x+103.,f-200.),36.,68.,.76,"Glass repair light above rear strip",true)
            sky_catch(Vector2(x+174.,f-220.),192.,.18,4|8,"Indirect overcast behind window rack")
        "OE1":
            clue_kind="folded return ticket on burial recess shelf"
            back_air(Color("212b2f"),Color("364248"))
            stone_mass(-168.,w+170.,-155.,f+4.,"wall",Color(.63,.67,.68))
            stone_mass(x-260.,x-135.,f-370.,f+8.,"structure",Color(.66,.72,.72))
            stone_mass(x+142.,x+276.,f-370.,f+8.,"structure",Color(.63,.68,.67))
            wooden_header(x-176.,x+185.,f-327.,175.,25.,Color(.59,.60,.60),5.)
            part("choir-screen","wall",Rect2(x-103.,f-273.,210.,153.),Color(.55,.63,.63))
            var bier=Rect2(x-107.,f-110.,181.,103.)
            part("choir-bier","structure",bier,Color(.72,.76,.72))
            part("rail-curb","path",Rect2(x-119.,f-12.,204.,21.),Color(.72,.73,.69))
            var tray=part("door-latch","structure",Rect2(x-26.,f-92.,57.,22.),Color(.76,.73,.65))
            register_clue(Rect2(x-21.,f-86.,51.,12.),tray,Vector2(32.,-2.),.07)
            furniture_feet(bier,PackedFloat32Array([.085,.9]),PackedFloat32Array([1.02,1.02]))
            fixture_post(x+110.,f,.68)
        "OT1":
            clue_kind="unfitted tower bearing and its joinery record"
            back_air(Color("2b3339"),Color("465661"))
            part("ridge","deep",Rect2(-187.,f-285.,w+395.,259.),Color(.60,.70,.76))
            for pair in [[.27,.85],[.52,.62],[.76,.78]]:
                var m:float=float(pair[1])
                part("spire","mid",Rect2(w*float(pair[0]),f-185.-220.*m,168.*m,226.*m),Color(.61,.68,.71))
            stone_mass(-166.,x-226.,-152.,f+15.,"wall",Color(.63,.68,.68))
            stone_mass(x+207.,w+163.,-148.,f+15.,"wall",Color(.63,.68,.69))
            stone_mass(x-237.,x+213.,f-122.,f+8.,"wall",Color(.62,.67,.65))
            part("choir-beam","structure",Rect2(x-185.,f-264.,252.,94.),Color(.71,.75,.72))
            part("ward-court-bracket","structure",Rect2(x-179.,f-257.,112.,189.),Color(.69,.73,.70))
            part("ward-shelf","structure",Rect2(x-99.,f-109.,197.,47.),Color(.74,.73,.65))
            var hinge_plate=part("door-latch","structure",Rect2(x-8.,f-118.,55.,37.),Color(.65,.64,.55))
            register_clue(Rect2(x-42.,f-106.,76.,18.),hinge_plate,Vector2(33.,-3.),.25)
            fixture_post(x+118.,f,.69)
        "OK1":
            clue_kind="four stoneworker bearing marks, distinguish two per seat"
            back_air(Color("242b2d"),Color("344044"))
            stone_mass(-169.,w+171.,-151.,f+7.,"wall",Color(.59,.66,.67))
            stone_mass(x-229.,x+221.,f-290.,f-13.,"structure",Color(.63,.70,.68))
            part("choir-pier","structure",Rect2(x-244.,f-301.,64.,301.),Color(.72,.75,.71))
            part("choir-pier","structure",Rect2(x+183.,f-301.,64.,301.),Color(.70,.75,.72))
            for side in [-1.,1.]:
                var o=x+side*111.
                part("lead-hoist","structure",Rect2(o-63.,f-229.,126.,66.),Color(.68,.70,.64))
                for dx in [-22.,20.]:
                    part("door-latch","structure",Rect2(o+dx-14.,f-157.,28.,19.),Color(.71,.71,.62))
            part("ward-shelf","structure",Rect2(x-71.,f-107.,144.,41.),Color(.71,.70,.63))
            var hold=part("door-latch","structure",Rect2(x-30.,f-112.,60.,38.),Color(.65,.60,.50))
            register_clue(Rect2(x-38.,f-103.,76.,18.),hold,Vector2(35.,-1.),.09)
            fixture_post(x+132.,f,.76)
    put_exits(portals,r)
    rail_floor(r,true)
    contact_stamp(Vector2(x,f+3.),109.,16.,.42)
func sync_trace_reading(value:bool,snap_state:bool)->void:
    if not is_instance_valid(clue) or not is_instance_valid(leaf):return
    if value==read_visual and not snap_state:return
    read_visual=value
    clue.visible=value
    if is_instance_valid(tween) and tween.is_valid():tween.kill()
    var dest=opened if value else closed
    var angle=hinge if value else .0
    if snap_state:
        leaf.position=dest;leaf.rotation=angle
    else:
        tween=p.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        tween.tween_property(leaf,"position",dest,.33)
        tween.tween_property(leaf,"rotation",angle,.33)
func view(center:Vector2,foot:Vector2)->void:
    super.view(center,foot)
    if is_instance_valid(clue) and is_instance_valid(leaf):
        proof["clue_sprite_actual_visible"]=clue.visible
        proof["cover_current"]=[leaf.position.x,leaf.position.y]
        proof["cover_open_target"]=[opened.x,opened.y]

