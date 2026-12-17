extends "res://ChapelGate2D.gd"
## N02 production art: exact authored profile and door locations, no
## navigation rewrite. Atomic real albedo/normal assets on layered Canvas.
var nave_profile=[]
var nave_stations=[]
var rose_mount=[]
var render_returns=[]
func tex(id:String,depth:String)->Dictionary:
    if id not in ["n02-rib","n02-rose"]:return super.tex(id,depth)
    var key=id+"_"+depth
    if cache.has(key):return cache[key]
    var cv:=CanvasTexture.new()
    cv.diffuse_texture=file_tex(id)
    var normals=file_tex(id+"-"+depth,true)
    assert(normals.get_size()==cv.diffuse_texture.get_size())
    cv.normal_texture=normals if enabled else null
    cv.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    cv.specular_color=Color(.07,.08,.067) if id=="n02-rib" else Color(.15,.13,.11)
    cv.specular_shininess=.57 if id=="n02-rib" else .78
    cache[key]={"texture":cv,"normal":normals,"exact_pair":true}
    return cache[key]
func niche_planes(id:String,band:String,points:PackedVector2Array,tint:Color)->Polygon2D:
    var info=LAYERS[band]
    var draw:=Polygon2D.new()
    draw.name="Projected coursed surface on native "+band
    nodes[band].add_child(draw)
    draw.polygon=points
    draw.texture=tex(id,str(info[3])).texture
    draw.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
    draw.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    draw.light_mask=info[2]
    draw.color=tint
    var n=PackedVector2Array()
    for q in points:
        n.append((q/Vector2(242.,133.))*draw.texture.get_size())
    draw.uv=n
    sprites.append(draw)
    return draw
func mount_arched_rose(r):
    var f:float=r.floor
    var x:float=r.span*.552
    var y=f-395.
    var rad=132.
    var bed=rad+14.
    var size=2.*bed
    # Only the front ARCH ring has near normals: broken remaining glass is
    # separated from what is genuinely *behind* it. The round cut is occluded
    # at the exact masonry cobbles. A missing shard cannot show a white box.
    stone_mass(-170.,x-bed+9.,-174.,f+15.,"wall",Color(.65,.67,.65))
    stone_mass(x+bed-6.,r.span+177.,-176.,f+14.,"wall",Color(.61,.65,.64))
    stone_mass(x-bed-8.,x+bed+10.,-174.,y-bed+4.,"wall",Color(.65,.67,.65))
    stone_mass(x-bed-8.,x+bed+10.,y+bed-6.,f+15.,"wall",Color(.64,.68,.65))
    var hub=Vector2(x,y)
    for q in range(4):
        var u=PI+float(q)*PI*.5
        var cc=hub+Vector2(-bed if q in [0,3] else bed,-bed if q<2 else bed)
        var axis0=hub+Vector2.from_angle(u)*bed
        var axis1=hub+Vector2.from_angle(u+PI*.5)*bed
        var path=PackedVector2Array([cc,axis0])
        for d in range(16):
            var angle=u+PI*.5*float(d)/15.
            path.append(hub+Vector2.from_angle(angle)*(rad-1.))
        path.append(axis1)
        niche_planes("wall","wall",path,Color(.62,.66,.64))
    # Inside aperture the horizontal exterior clerestory is far from both
    # masonry and lead. Deliberate colour temperature belongs to local
    # reflected diffuse, not a direct coloured spot projected on floor.
    place("annex","deep",Rect2(x-194.,y-74.,411.,231.),Color(.40,.49,.52))
    place("n02-rose","wall",Rect2(x-bed+3.,y-bed+3.,size-6.,size-6.),Color(.74,.78,.75))
    sky_catch(Vector2(x+36.,y+41.),195.,.29,4|8,"High cold diffuse behind damaged rose")
    sky_catch(Vector2(x+11.,y+178.),250.,.17,1|2,"Very weak indirect light below leaded cavity")
    rose_mount=[x,y,rad,bed]
func bind_real_dais(r):
    for g in r.slopes:
        if g.size()!=6:continue
        niche_planes("rail-brick","structure",g,Color(.73,.79,.71))
        for i in range(3):
            var a:Vector2=g[i]
            var b:Vector2=g[i+1]
            var trim=place("rail-curb","path",Rect2(a,Vector2(b.distance_to(a),15.)),Color(.80,.82,.74))
            trim.rotation=(b-a).angle()
        for point in g:nave_profile.append([point.x,point.y])
        var d:Vector2=(g[1]+g[2])*.5
        var x=d.x
        var y=d.y
        # The edited choir platform is a true raised body. Side benches go
        # behind it and don't visually change the topology or collision.
        place("choir-screen","wall",Rect2(x-104.,y-110.,205.,107.),Color(.72,.72,.62))
        mount_lamp("rail-lamp",x+89.,y-110.,34.,66.,true,"Low vigil lamp fastened beside raised dais",true,.81)
func nave_gate(g:Dictionary):
    var x:float=g.at.x
    var y:float=g.at.y
    var which=str(g.link.b)
    nave_stations.append([which,x,y,str(g.link.id),bool(g.node.unlocked)])
    match which:
        "N01":
            # Clear on-screen first step. Both little coffin threshold
            # cheek pieces are behind C01, never a foreground rectangle.
            var poly=PackedVector2Array([Vector2(x+33.,y-166.),Vector2(x+62.,y-186.),Vector2(x+62.,y+5.),Vector2(x+33.,y-23.)])
            route_plane("wall","structure",poly,Color(.63,.73,.68))
            wooden_header(x-65.,x+75.,y-179.,158.,29.,Color(.76,.79,.72),3.)
            mount_lamp("rail-lamp",x+87.,y-172.,39.,75.,true,"West side approach vigil light anchored to return",true,.83)
        "N05":
            # Main choir processing is an upper function, not a falsely
            # raised trigger: its physical threshold inherited y=614.
            place("choir-screen","wall",Rect2(x-83.,y-169.,162.,158.),Color(.70,.71,.58))
            tread_run(x-71.,x+69.,y-12.,"structure",Color(.70,.77,.69),144.,14.)
            mount_lamp("rail-lamp",x+72.,y-179.,32.,61.,true,"Choir passage held between wood screens",true,.72)
        "N04":
            var end_l=PackedVector2Array([Vector2(x-66.,y-117.),Vector2(x-29.,y-82.),Vector2(x-29.,y-17.),Vector2(x-66.,y+0.)])
            var end_r=PackedVector2Array([Vector2(x+30.,y-83.),Vector2(x+69.,y-121.),Vector2(x+69.,y+2.),Vector2(x+30.,y-19.)])
            route_plane("wall","structure",end_l,Color(.65,.70,.69))
            route_plane("wall","structure",end_r,Color(.61,.69,.68))
            wooden_header(x-83.,x+81.,y-126.,163.,26.,Color(.70,.72,.66),2.)
            tread_run(x-27.,x+28.,y-31.,"wall",Color(.45,.51,.51),61.,10.)
            tread_run(x-40.,x+39.,y-17.,"wall",Color(.52,.59,.58),86.,14.)
            sky_catch(Vector2(x+3.,y-78.),114.,.19,1|4,"Cool stone under the secondary back-altar stair")
        "N03":
            # This ward route becomes habitable rather than like a crypt:
            # an individual screen, quieter warm lamp and deeper stone return.
            open_chapel_gate(g,false)
            place("choir-screen","wall",Rect2(x-55.,y-144.,106.,136.),Color(.65,.67,.58))
            scene_lantern(Vector2(x-52.,y-164.),37.,68.,.83,"Low signal pointing toward the north ward",true)
        _:
            open_chapel_gate(g,false)
func compose(id:String,r,portals:Array)->void:
    var f:float=r.floor
    var w:float=r.span
    # Quiet air only behind the masonry; never a screen across whole room.
    back_air(Color("222a2d"),Color("3d4648"))
    stone_mass(-192.,w+191.,392.,f+18.,"deep",Color(.53,.61,.61))
    mount_arched_rose(r)
    stone_mass(-187.,w+193.,f-99.,f+12.,"wall",Color(.65,.68,.64))
    tread_run(-178.,w+181.,f-104.,"wall",Color(.70,.74,.67),228.,17.)
    var l=w*.262
    var rr=w*.805
    var spring=f-214.
    # Actual outer stone peak at y30, centreline last bay. The colossal
    # weight rests on two photographed masonry piers rather than a floating
    # toothed border. No glowing outlines; the character stays on main face.
    var rib=Rect2(l,spring-375.,rr-l,375.)
    place("n02-rib","structure",rib,Color(.82,.83,.75))
    shaft(l+35.,spring-12.,f,53.,"structure",Color(.81,.81,.74),true)
    shaft(rr-38.,spring-12.,f,50.,"structure",Color(.76,.79,.74),true)
    place("choir-pier","structure",Rect2(l+12.,spring-5.,49.,79.),Color(.71,.75,.68))
    place("choir-pier","structure",Rect2(rr-61.,spring-7.,50.,80.),Color(.69,.74,.68))
    contact_stamp(Vector2(l+35.,f+2.),88.,21.,.59)
    contact_stamp(Vector2(rr-38.,f+2.),80.,20.,.62)
    scene_lantern(Vector2(l+21.,f-176.),43.,78.,.97,"Nave wall oil light mounting on lower side of large vault pier",true)
    bind_real_dais(r)
    for g in portals:nave_gate(g)
    rail_floor(r,true)
    tread_run(-170.,w+178.,f-8.,"path",Color(.71,.75,.69),211.,22.)
func story(age:int,known:bool):
    super.story(age,known)
    proof["N02_real_choir_collision_profile_visual"]=nave_profile
    proof["N02_west_east_story_doors_exact"]=nave_stations
    proof["N02_distinct_native_round_aperture"]=rose_mount
    proof["N02_direct_sun_coloured_projection"]=false

