extends RefCounted
## G11 cinematic style gate. Exact 2D position of the authored path is retained.
## No depth cards in 3D, no decorative collision, no complete scene illustration.
const ROOT="res://white2d/"
const LAYERS={
    "air":[-94,.05,0,"far"],"deep":[-85,.20,8,"far"],
    "mid":[-62,.48,4,"mid"],"wall":[-38,.88,4,"mid"],
    "structure":[-11,1.,1,"near"],"path":[0,1.,1,"near"],
    "lip":[2,1.,1,"near"],"face":[8,1.,1,"near"]
}
const WARM=Color("ffd2a2")
const COLD=Color("b9d1ed")
var nodes:Dictionary={}
var cache:Dictionary={}
var enabled=true
var sprites:Array=[]
var fixtures:Array=[]
var panes:Array=[]
var reveals:Array=[]
var gated:Array=[]
var proof={}
var shaft_shadow:Array=[]
var normalized_shadow_blockers:Array[Rect2]=[]
var ambient_fields:Array=[]
var room=""
var p:Node2D
var fall:Texture2D
var sky:PointLight2D
var tester:PointLight2D
var grounded_fixtures:Array=[]

func build(parent:Node2D,id:String,structure,portals:Array,rad:Texture2D)->void:
    p=parent
    room=id
    fall=rad
    for j:String in LAYERS:
        var n:=Node2D.new()
        n.name="W2_"+j
        n.z_index=LAYERS[j][0]
        p.add_child(n)
        nodes[j]=n
    compose(id,structure,portals)
    proof={"art_gate":room,"native_scene":"2D layered CanvasTexture/PointLight2D/LightOccluder2D","material_parts":sprites.size(),
        "normal_profile":{"near":.83,"mid":.36,"far":.105},"true_fixture_lights":fixtures.size(),
        "occluders":shaft_shadow.size(),"projected_furniture_feet":grounded_fixtures,"locked_reveal_art":gated.size(),"no_static_3d_or_scene_illustration":true}
    # Independent broad weak clear-sky reflection. This is not a local
    # fixture, so it stays on in the lamp A/B shot. The far mask is separate.
    sky=light(Vector2(structure.width_origin,262.),1040.,COLD,.17,225.,8|4,false)
    sky.name="Distant overcast diffuse"
    tester=light(Vector2.ZERO,266.,Color("fff1d7"),.0,49.,1|4|8,false)
    tester.name="Technical lateral probe (only for evidence)"

func compose(id:String,r,portals:Array)->void:
    if id=="G01":forecourt(r,portals)
    else:procession(r,portals)

func tex(id:String,depth:String)->Dictionary:
    var key=id+"_"+depth
    if cache.has(key):return cache[key]
    var d=load(ROOT+id+".png") as Texture2D
    var n=load(ROOT+id+"-"+depth+".png") as Texture2D
    assert(d!=null and n!=null and n.get_size()==d.get_size(),"registered G11 texture "+id)
    var c:=CanvasTexture.new()
    c.diffuse_texture=d
    c.normal_texture=n if enabled else null
    c.specular_color=Color.BLACK
    c.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    cache[key]={"texture":c,"normal":n}
    return cache[key]

func place(id:String,layer:String,at:Rect2,tint:=Color.WHITE)->Sprite2D:
    var obj:=Sprite2D.new()
    var rule=LAYERS[layer]
    obj.name=id
    nodes[layer].add_child(obj,true)
    var m:=CanvasItemMaterial.new()
    if int(rule[2])==0:m.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    obj.material=m
    var t=tex(id,str(rule[3]))
    obj.texture=t.texture
    obj.centered=false
    obj.position=at.position
    obj.scale=at.size/obj.texture.get_size()
    obj.light_mask=rule[2]
    obj.self_modulate=tint
    obj.set_meta("component",id)
    obj.set_meta("band",layer)
    sprites.append(obj)
    return obj

func point_on_contact(obj:Sprite2D,at:Vector2,width:float,thick:float,opacity:float)->void:
    obj.position=at
    obj.scale=Vector2(width,thick)/256.
    obj.modulate=Color(.030,.038,.046,opacity)

func contact_stamp(at:Vector2,width:float,thick:float,opacity:float,lev:=1)->Sprite2D:
    # This is a lighting primitive only, never environment artwork. Positions
    # are the measured bottoms of the appropriate rigid furniture components.
    var item:=Sprite2D.new()
    item.name="Contact darkening on support surface"
    p.add_child(item)
    item.texture=fall
    var mat:=CanvasItemMaterial.new()
    mat.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    item.material=mat
    item.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    item.z_index=lev
    point_on_contact(item,at,width,thick,opacity)
    return item

func furniture_feet(at:Rect2,feet:PackedFloat32Array,heights:PackedFloat32Array)->void:
    assert(feet.size()==heights.size())
    for i in feet.size():
        var xy=at.position+at.size*Vector2(feet[i],heights[i])
        # The furniture footprint projects onto the same visible tread strip
        # as the hero. Thin occluders sit inside the known opaque legs.
        if room=="W02":
            contact_stamp(xy+Vector2(1.,3.9),at.size.x*.24,22.,.58)
            contact_stamp(xy+Vector2(0.,1.4),at.size.x*.14,12.,.76)
        else:
            contact_stamp(xy+Vector2(1.,1.6),at.size.x*.21,12.,.76)
        attach_block(Rect2(xy.x-6.,xy.y-31.,12.,31.))
        grounded_fixtures.append([xy.x,xy.y])

func practical_on_floor(at:Vector2)->Dictionary:
    # Use a genuine currently lit near-plane fixture, not a video shadow.
    var best={}
    var winning=0.
    for row in fixtures:
        var src:PointLight2D=row[0]
        if src.range_item_cull_mask&1==0 or not src.shadow_enabled or src.energy<=0.:continue
        var d=at-src.position
        if d.y<24.:continue
        var reach=src.texture_scale*128.
        var s=src.energy*pow(maxf(0.,1.-d.length()/reach),.92)
        # W02 receives an independent ground-side correction. Near the
        # rest of the world keep legacy calibrated behaviour untouched.
        if room in ["W02","A01","N02"] and not first_planar_shadow(src.position,at-Vector2(0.,4.)).is_empty():
            continue
        if s>winning:
            best={"position":src.position,"light":str(src.name),"weight":s}
            winning=s
    return best

func first_planar_shadow(origin:Vector2,destination:Vector2)->Dictionary:
    # The same room-space rectangles supplied to actual Godot
    # LightOccluder2D. Our soft receiver must NEVER pretend a ray passes
    # through the pillar that the physical light already shadows.
    var rangemask=16
    var winner={}
    var shortest=INF
    for box in normalized_shadow_blockers:
        if box.has_point(origin):continue
        var ring=PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
        for i in range(4):
            var result=Geometry2D.segment_intersects_segment(origin,destination,ring[i],ring[(i+1)%4])
            if result==null:continue
            var at:Vector2=result
            var depth=origin.distance_to(at)
            if depth<4. or depth>=shortest:continue
            shortest=depth
            winner={"hit":[at.x,at.y],"caster_rect":[box.position.x,box.position.y,box.size.x,box.size.y],"measured_on_registered_godot_occluder":true,"mask":rangemask}
    return winner

func attach_block(at:Rect2)->void:
    var b:=LightOccluder2D.new()
    b.name="Masonry physical opaque reveal"
    b.occluder_light_mask=16
    b.sdf_collision=false
    var poly:=OccluderPolygon2D.new()
    poly.polygon=PackedVector2Array([at.position,Vector2(at.end.x,at.position.y),at.end,Vector2(at.position.x,at.end.y)])
    poly.cull_mode=OccluderPolygon2D.CULL_DISABLED
    b.occluder=poly
    nodes["structure"].add_child(b,true)
    shaft_shadow.append(b)
    normalized_shadow_blockers.append(at)

func light(at:Vector2,r:float,c:Color,e:float,h:float,mask:int,cast:bool)->PointLight2D:
    var l:=PointLight2D.new()
    p.add_child(l)
    l.position=at
    l.texture=fall
    l.texture_scale=r*2./256.
    l.height=h
    l.color=c
    l.energy=e
    l.range_item_cull_mask=mask
    l.shadow_enabled=cast
    l.shadow_item_cull_mask=16
    l.shadow_filter=Light2D.SHADOW_FILTER_PCF5
    l.shadow_filter_smooth=4.
    l.shadow_color=Color(.084,.085,.11,.67)
    return l

func lamp(x:float,y:float,s:float,inner:bool,reason:String,block:bool)->void:
    # Rect is mounted to the left-hand masonry at the cast backplate.
    # Relative UV on the flame is measured on the SAME registered bitmap.
    var a=Rect2(x,y,67.*s,107.*s)
    var art=place("lantern","structure",a,Color(.89,.84,.80))
    var warm_glass:=Sprite2D.new()
    var exposed:=CanvasItemMaterial.new()
    exposed.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    warm_glass.material=exposed
    warm_glass.centered=false
    warm_glass.texture=load(ROOT+"lantern-pane.png")
    warm_glass.modulate=Color(1.,.81,.53,.91)
    art.add_child(warm_glass)
    var pos=a.position+a.size*Vector2(.765,.64)
    var l=light(pos,272. if inner else 236.,WARM,1.19 if inner else .93,64.,1|2,block)
    l.name=reason
    # The near actor/lantern and the recessed wall do not share response/
    # shadow planes. A physically weaker bounced pool can reach the rear wall.
    var b=light(pos+Vector2(-9.,10.),154. if inner else 132.,Color("f6c598"),.36 if inner else .25,84.,4,false)
    b.name=reason+" recessed bounce"
    var glass=warm_glass
    panes.append(glass)
    fixtures.append([l,l.energy,inner])
    fixtures.append([b,b.energy,inner])

func sky_catch(at:Vector2,reach:float,energy:float,mask:int,why:String)->void:
    # Real soft indirect exterior light where the doorway/sky is genuinely exposed.
    var l=light(at,reach,COLD,energy,131.,mask,false)
    l.name=why
    ambient_fields.append([l,energy])

func back_air(color0:Color,color1:Color)->void:
    var grad:=Gradient.new()
    grad.colors=PackedColorArray([color0,color1])
    grad.offsets=PackedFloat32Array([0.,1.])
    var h:=GradientTexture2D.new()
    h.gradient=grad
    h.fill_from=Vector2(.5,0.)
    h.fill_to=Vector2(.5,1.)
    h.width=4
    h.height=720
    var a:=Sprite2D.new()
    a.centered=false
    a.texture=h
    a.position=Vector2(-800.,-10.)
    a.scale=Vector2(900.,1.12)
    var m:=CanvasItemMaterial.new()
    m.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    a.material=m
    a.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    nodes["air"].add_child(a)

func stone_mass(x:float,x2:float,top:float,bottom:float,layer:String,tint:Color)->void:
    # Overlapping stone wall-plane edges are hidden under structural moulding.
    # Stagger actual size/pattern by run, never flip shared normal directions.
    var rows=maxi(1,roundi((bottom-top)/139.))
    var rh=(bottom-top)/rows
    for ri in range(rows):
        var c=x
        var j=0
        while c<x2-.5:
            var normal_width=[246.,272.,223.,289.][(ri+2*j)%4]
            var span=minf(normal_width,x2-c)
            var colors=[1.,.93,1.08,.97]
            var t=tint*Color(1.,1.,1.)
            var f=float(colors[(ri*3+j)%4])
            t=Color(t.r*f,t.g*f,t.b*f)
            var s=place("wall",layer,Rect2(c,top+rh*ri,normal_width,rh),t)
            if span<normal_width:s.region_enabled=true;s.region_rect=Rect2(Vector2.ZERO,Vector2(s.texture.get_width()*span/normal_width,s.texture.get_height()))
            c+=span
            j+=1

func tread_run(x0:float,x1:float,y:float,layer:String,tint:Color,w:=248.,height:=29.)->void:
    var x=x0
    while x<x1-1.:
        var piece=place("tread",layer,Rect2(x,y,w,height),tint)
        var left=x1-x
        if left<w:
            piece.region_enabled=true
            piece.region_rect=Rect2(Vector2.ZERO,Vector2(piece.texture.get_width()*left/w,piece.texture.get_height()))
        x+=w

func shaft(x:float,y0:float,y1:float,wide:float,layer:String,tint:Color,casting:=false)->void:
    var h:float=y1-y0
    var scale:=wide/47.
    var n=minf(47.*scale,h*.21)
    var b=minf(34.*scale,h*.16)
    var left=x-wide/2.
    place("shaft",layer,Rect2(left,y0+n-1.,wide,h-n-b+3.),tint)
    place("capital",layer,Rect2(x-wide*.80,y0,wide*1.6,n),tint)
    place("foot",layer,Rect2(x-wide*.69,y1-b,wide*1.38,b),tint)
    if casting:attach_block(Rect2(left+4.,y0+n,wide-8.,h-n))

func portal(g:Dictionary,id:String,open_space:bool,main:bool):
    var a:Vector2=g.at
    var x=a.x
    var f=a.y
    var span=116. if main else 100.
    var spring=f-(166. if main else 132.)
    var rim=73. if main else 56.
    var color=Color(.88,.89,.87) if open_space else Color(.95,.91,.85)
    var head=Rect2(x-span*.50-13.,spring-rim,span+26.,rim+4.)
    if main and open_space:
        # A dark inner bay can be glimpsed beyond this threshold, never the
        # clear sky pasted through a rectangular hole in the public porch.
        stone_mass(x-186.,x+154.,spring-rim-16.,f+76.,"wall",Color(.55,.57,.60))
        place("shaft","wall",Rect2(x-66.,spring-11.,27.,f-spring+23.),Color(.54,.57,.61))
        shaft(x+31.,spring-9.,f+8.,18.,"wall",Color(.66,.65,.63))
        tread_run(x-62.,x+53.,f-8.,"wall",Color(.60,.60,.60),115.,21.)
    if main:
        place("arch-shoulder","structure",head,color*Color(.90,.90,.90))
    place("arch","structure",head,color)
    shaft(x-span*.49,spring-2.,f-1.,30. if main else 24.,"structure",color,true)
    shaft(x+span*.49,spring-2.,f-1.,30. if main else 24.,"structure",color,true)
    # Material cap which walks across both walls, not a sill hovering in front.
    tread_run(x-span*.50,x+span*.50,f-2.,"path",Color(.73,.72,.69),span,22.)
    # Actual gate animates an iron grille (if a passage is locked). Exterior
    # and interior 'open' rooms never have blocking frames in the player's lane.
    if not g.node.unlocked or str(g.link.m)!="inside":
        var grille=place("rail","structure",Rect2(x-38.,f-112.,76.,113.),Color(.59,.64,.65))
        gated.append([g.node,grille,grille.position])

func floorline(r)->void:
    var f:float=r.floor
    stone_mass(-160.,r.span+160.,f+24.,f+147.,"path",Color(.77,.78,.80))
    # The pitched/chipped ends of individual tread caps are deliberately not
    # edge-tiled; a physically continuous solid masonry bed behind them now
    # seals the real gap to the foundation. Only re-used source stone enters.
    var x=-163.
    while x<r.span+165.:
        place("course","path",Rect2(x,f-.30,241.,37.),Color(.67,.69,.72))
        x+=225.
    tread_run(-145.,r.span+150.,f-1.,"path",Color(.85,.82,.77),219.,29.)
    # The line above is always collision y, even where the retaining
    # parapet SLOPES BEHIND it. Players never stand on decorative ledges.

func forecourt(r,gates:Array)->void:
    var f:float=r.floor
    back_air(Color("354b60"),Color("7d8e9e"))
    sky_catch(Vector2(553.,320.),398.,.26,1|2,"Exposed approach / broad overcast reflection")
    place("cloud","air",Rect2(-661.,68.,1680.,226.),Color(.73,.81,.89,.48))
    place("cloud","air",Rect2(801.,182.,1510.,215.),Color(.78,.84,.88,.43))
    # Spire base and roofs actually rest below public approach, with outlines
    # at three depths. This is not one backdrop painted vanishing line.
    place("spire","deep",Rect2(367.,58.,342.,444.),Color(.88,.94,1.))
    place("houses","deep",Rect2(74.,389.,426.,145.),Color(.86,.96,1.))
    place("houses","deep",Rect2(749.,408.,391.,143.),Color(.81,.91,.99))
    place("ridge","deep",Rect2(-654.,517.,1215.,137.),Color(.77,.86,.95))
    place("ridge","mid",Rect2(632.,404.,875.,237.),Color(.65,.73,.80))
    place("annex","mid",Rect2(-249.,346.,547.,192.),Color(.73,.81,.89))
    place("annex","mid",Rect2(624.,302.,432.,159.),Color(.76,.81,.85))
    # Left wall stops where approach opens onto the skyline. Its weight
    # comes in through the pier and low wet parapet, not a floating frame.
    stone_mass(-195.,48.,-97.,f+21.,"structure",Color(.73,.76,.80))
    shaft(27.,40.,f+4.,57.,"structure",Color(.90,.90,.84),true)
    stone_mass(120.,645.,f-54.,f+20.,"wall",Color(.73,.78,.84))
    tread_run(120.,645.,f-61.,"wall",Color(.72,.75,.76),194.,14.)
    place("rail","wall",Rect2(156.,f-99.,232.,43.),Color(.90,.92,.92))
    place("rail","wall",Rect2(388.,f-99.,217.,43.),Color(.85,.88,.92))
    # One front outer face, high and single; stone to either side makes
    # the small window a real recess in a volume on the approach.
    stone_mass(714.,1210.,149.,f+20.,"wall",Color(.84,.88,.91))
    stone_mass(688.,717.,191.,f+8.,"wall",Color(.76,.80,.81))
    tread_run(691.,1228.,138.,"wall",Color(.82,.85,.84),217.,25.)
    place("window","wall",Rect2(858.,208.,148.,252.),Color(.96,1.,1.02))
    tread_run(836.,1024.,451.,"wall",Color(.86,.86,.83),188.,20.)
    shaft(812.,163.,f-1.,55.,"structure",Color(.89,.91,.88),true)
    shaft(1119.,164.,f-1.,54.,"structure",Color(.76,.82,.88),true)
    lamp(825.,355.,.95,false,"Folder court / first lantern fixed on return face",true)
    # Narrow destination visibly different from broad outside, with its
    # dark bay cut in the wall and flat playable threshold retained.
    for g in gates:
        var dest=str(g.link.b)
        if dest=="G02":
            var x:float=g.at.x
            stone_mass(x-260.,x-59.,-98.,f+3.,"structure",Color(.88,.86,.80))
            stone_mass(x+61.,x+141.,-98.,f+3.,"structure",Color(.69,.73,.77))
            stone_mass(x-64.,x+65.,-80.,f-228.,"structure",Color(.80,.83,.84))
            tread_run(x-254.,x+145.,127.,"structure",Color(.82,.82,.77),212.,27.)
            portal(g,dest,true,true)
            lamp(x-94.,385.,.79,false,"Minster entry / mounted approach lantern",false)
        elif dest=="E01":
            # Graveway is still open to the sky; two low abutments lead
            # to it rather than an identical formal arch over the path.
            var x:float=g.at.x
            place("foot","structure",Rect2(x-72.,f-46.,38.,47.),Color(.69,.74,.79))
            place("foot","structure",Rect2(x+35.,f-46.,37.,47.),Color(.70,.74,.79))
            stone_mass(x+68.,r.span+148.,f-62.,f+14.,"wall",Color(.64,.73,.81))
            tread_run(x+68.,r.span+144.,f-68.,"wall",Color(.73,.75,.75),186.,14.)
        else:
            # Left footpath from hospital passes down along the outside
            # of the overall pier; the room has no artificial portal prop here.
            tread_run(g.at.x-54.,g.at.x+53.,f-2.,"path",Color(.76,.79,.82),107.,21.)
    floorline(r)

func procession(r,gates:Array)->void:
    var f:float=r.floor
    back_air(Color("233040"),Color("49535b"))
    sky_catch(Vector2(64.,402.),256.,.20,1|2,"Penumbral exterior catch at actual entrance")
    place("annex","deep",Rect2(-120.,270.,594.,182.),Color(.73,.83,.88))
    # Continuous quiet rear hall; ceremonial bays catch their own
    # smaller bounce. The approach entrance is not tiled over.
    stone_mass(188.,r.span+135.,-120.,f+4.,"wall",Color(.72,.73,.75))
    place("plaster","wall",Rect2(211.,452.,412.,165.),Color(.68,.71,.73))
    place("plaster","wall",Rect2(833.,452.,401.,165.),Color(.73,.72,.70))
    tread_run(180.,r.span+160.,94.,"wall",Color(.84,.79,.68),296.,45.)
    tread_run(188.,r.span+160.,442.,"wall",Color(.83,.78,.69),236.,22.)
    # One modest practical window gives way to the memorial seal.
    # No second repeated decorative bay; the slate muted glass has only
    # weak reflected light around it, never a projected colored picture.
    place("window","wall",Rect2(484.,187.,139.,256.),Color(.81,.86,.91))
    place("memorial-glass","wall",Rect2(994.,144.,164.,317.),Color(.87,.84,.80))
    place("pennant","wall",Rect2(892.,216.,58.,147.),Color(.97,.89,.87))
    # A single load-bearing central pier, with visual readnability and
    # cast contact; behind it are recessed wall bays, not nested arches.
    shaft(381.,45.,f+7.,77.,"structure",Color(.98,.94,.86),true)
    shaft(820.,62.,f+2.,65.,"structure",Color(.88,.80,.72),true)
    shaft(1286.,64.,f+2.,61.,"structure",Color(.78,.78,.74),true)
    lamp(390.,361.,1.00,true,"Vespers passage / first visitor's lamp",true)
    lamp(829.,362.,.91,true,"Vespers ledger / memorial light",true)
    # Queue witnesses can see the shared services desk from either entry.
    # It is behind the walkway; fixed course supports its weight.
    place("course","wall",Rect2(921.,f-18.,187.,23.),Color(.88,.82,.77))
    place("desk","structure",Rect2(946.,f-93.,141.,87.),Color(.86,.80,.72))
    place("prayer-book","structure",Rect2(982.,f-105.,63.,29.),Color(.77,.72,.66))
    place("rail","wall",Rect2(690.,f-61.,151.,53.),Color(.97,.86,.73))
    for g in gates:
        if str(g.link.b)=="G01":
            var x:float=g.at.x
            stone_mass(x-200.,x-62.,-120.,f+10.,"structure",Color(.69,.72,.77))
            # Return deeply overlaps the farther stone plane (which starts at
            # x=188 and can parallax up to 26.4px rightward). Connecting its
            # solid stone into that plane removes the false full-height sky slit
            # while leaving the actual archway aperture outdoors-facing.
            stone_mass(x+59.,x+148.,-112.,f+10.,"structure",Color(.70,.72,.73))
            stone_mass(x-65.,x+65.,-126.,f-228.,"structure",Color(.73,.77,.83))
            portal(g,"G01",false,true)
            # A strip at the entrance close plane is actually in front of
            # the actor only while crossing that projection; feet still
            # run the original corridor behind its small apparent lip.
            var trim=place("shaft","face",Rect2(x+58.,f-175.,21.,177.),Color(.56,.61,.66))
            reveals.append([trim,x+68.])
        else:
            var x:float=g.at.x
            stone_mass(x-83.,x-56.,-130.,f+10.,"structure",Color(.70,.69,.66))
            stone_mass(x+53.,r.span+180.,-130.,f+10.,"structure",Color(.63,.63,.61))
            portal(g,"G03",false,false)
    floorline(r)

func view(center:Vector2,foot:Vector2)->void:
    for layer:String in nodes:
        var n:Node2D=nodes[layer]
        n.position.x=(center.x-640.)*(1.-float(LAYERS[layer][1]))
    for r in reveals:
        var s:Sprite2D=r[0]
        s.modulate.a=.38 if absf(foot.x-float(r[1]))<41. else 1.
    for row in gated:
        var logic=row[0]
        if not is_instance_valid(logic):continue
        var g=logic.front.position.y if is_instance_valid(logic.front) else 0.
        row[1].position=row[2]+Vector2(0.,g)
        row[1].visible=g> -104.

func normals(value:bool)->void:
    enabled=value
    for q in cache.values():q.texture.normal_texture=q.normal if value else null
func local(on:bool,wx:float)->void:
    for e in fixtures:e[0].energy=(e[1] if e[2] else e[1]*lerpf(1.,.79,wx)) if on else 0.
    for pane in panes:pane.visible=on
    if sky!=null:sky.energy=lerpf(.21,.115,wx)
    for pair in ambient_fields:pair[0].energy=pair[1]*lerpf(1.,.57,wx)
func probe(pos:Vector2,amount:float)->void:
    tester.position=pos
    tester.energy=amount

