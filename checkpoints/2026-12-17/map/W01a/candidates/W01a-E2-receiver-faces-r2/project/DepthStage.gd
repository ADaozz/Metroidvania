extends Node
const KIT=preload("res://ComponentKit.gd")
const WHITE2=preload("res://White2D.gd")
const RAIL2=preload("res://Rail2D.gd")
const LEAD2=preload("res://Lead2D.gd")
const ASH2=preload("res://AshDrain2D.gd")
const WARD2=preload("res://Ward2D.gd")
const GATE3=preload("res://ChapelGate2D.gd")
const NAVE2=preload("res://Nave2D.gd")
const CHOIR_RECEIVERS=preload("res://ChoirReceivers2D.gd")
const WEST2=preload("res://RailReturn2D.gd")
const U=64.
const FC=20.
const SIZE=Vector2(1280.,720.)
const STYLES=["A","B","C","D","E"]
const AMBIENT={
"blue-grey":Color(.68,.73,.81),"warm":Color(.73,.64,.59),"coal":Color(.58,.59,.66),
"silk":Color(.74,.72,.76),"cold":Color(.65,.71,.75),"damp":Color(.61,.67,.67)
}
var k=KIT.new()
var styles="E"
var structures
var root
var camera
var env
var weather_dome:ProceduralSkyMaterial
var featured_pools=[]
var world
var stage
var stage2
var protagonist:Node2D
var film:SubViewport
var film_root
var film_mod:CanvasModulate
var plate:Sprite3D
var prox
var blob
var floor_cast:Sprite2D
var active_detail_contacts=false
var feet_value={}
var fixture_lights=[]
var showing=[]
var animated={}
var bearing_tweens:Dictionary={}
var draw_list=[]
var footprint=Vector2(0,0)
var screen_pos=Vector2(640.,360.)
var actor_facing=1
var camera_pos=Vector2(640,360)
var snap=true
var overcast=0.0
var radiant=true
var with_normals=true
var with_locals=true
var stage_phase=0.
var actual_result=""
var wall_plan
var steady_days=0
var pan_counter=0
var reverb_area
var compare=false
var has_forward_plus=false
var budgets={}
var lab_probe
var proof_notes=[]
var darkfield:CanvasModulate
var ambience_cur=Color.WHITE
var actor_light
var actor_lamps=[]
var spatial_blockers=[]
var fp_args={}
var light_bake=false
var white2
var receivers
func _ready():
    k.prepare()
    if OS.has_feature("web"):
        # Compatibility/software proof budget. Do not apply to the desktop Forward+ profile.
        get_viewport().positional_shadow_atlas_size=768
        get_viewport().set_positional_shadow_atlas_quadrant_subdiv(0,Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
        get_viewport().set_positional_shadow_atlas_quadrant_subdiv(1,Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
        get_viewport().set_positional_shadow_atlas_quadrant_subdiv(2,Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
        get_viewport().set_positional_shadow_atlas_quadrant_subdiv(3,Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
    has_forward_plus=RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
    for a in OS.get_cmdline_user_args():
        var kv=str(a).split("=")
        fp_args[kv[0]]=kv[1] if kv.size()>1 else true
    film=null
func place(px:Vector2,z:float=0.)->Vector3:
    return Vector3(px.x/U,-px.y/U,z)
func init(hero:Node2D):
    protagonist=hero
    add_child(hero)
func clear_room():
    for track in bearing_tweens.values():
        if is_instance_valid(track) and track.is_valid():track.kill()
    bearing_tweens.clear()
    white2=null;receivers=null
    if protagonist.get_parent()!=self:protagonist.reparent(self,false)
    if root!=null:
        remove_child(root)
        root.queue_free()
    root=null;world=null;stage=null;stage2=null;plate=null;prox=null;film=null;film_root=null;actor_light=null;camera=null;env=null;lab_probe=null
    floor_cast=null;active_detail_contacts=false
    fixture_lights.clear();showing.clear();animated.clear();actor_lamps.clear();spatial_blockers.clear();k.used_pieces=0;k.solid_count=0;k.plane_count=0
    draw_list.clear();darkfield=null;blob=null;weather_dome=null;featured_pools.clear()
func build(new_struct,profile:String,wx:float=0.,proof=false,idx:String="",portals:Array=[]):
    var q=Time.get_ticks_usec()
    clear_room()
    structures=new_struct
    styles=profile if profile in STYLES else "A"
    compare=proof
    root=Node.new();add_child(root)
    stage2=Node2D.new();root.add_child(stage2)
    stage2.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    var key=str(structures.context[2])
    ambience_cur=AMBIENT[key]
    if styles=="A":
        var cv=CanvasModulate.new();stage2.add_child(cv);darkfield=cv;cv.color=ambience_cur
        protagonist.reparent(stage2,false)
        protagonist.z_index=4
    else:
        setup_spatial()
        setup_actor()
    var style_gate:bool=styles=="A" and idx in ["G01","G02","P01","P02","W01","W02","H01","H02","A01","G03","N01","N02","A02","H03","P03","M03","L01","L02","L03"]
    if style_gate:
        if idx in ["P01","P02"]:white2=RAIL2.new()
        elif idx in ["W01","W02"]:white2=LEAD2.new()
        elif idx=="A01":white2=ASH2.new()
        elif idx in ["H01","H02","H03","L01","L02","L03"]:white2=WARD2.new()
        elif idx in ["P03","M03"]:white2=WEST2.new()
        elif idx in ["G03","N01","A02"]:white2=GATE3.new()
        elif idx=="N02":white2=NAVE2.new()
        else:white2=WHITE2.new()
        white2.build(stage2,idx,structures,portals,radial())
        if white2.has_method("bearings"):
            animated.merge(white2.bearings())
        active_detail_contacts=idx in ["W02","A01","N02","H02","P02","G02","A02","G03","N01","H03","P03","M03","L01","L02","L03"]
        if active_detail_contacts:
            floor_cast=white2.contact_stamp(Vector2.ZERO,88.,10.,.0,1)
            floor_cast.name="C01 directional penumbra, grounded"
            floor_cast.hide()
    draw_list=[] if style_gate else structures.things
    for row in draw_list:
        var el
        if styles=="A":
            el=k.canvas_piece(stage2,row)
        else:
            el=k.spatial_piece(stage,row,styles)
            if row.shape in ["column","buttress","wall"] and row.z>=-3.3 and styles in ["C","D","E"]:
                proxy_block(row)
        showing.append(el)
        if row.has("dynamic"):animated[row.dynamic]={"node":el,"base":row,"offset":0.}
    if not style_gate:
        for spec in structures.lights:fixture(spec)
    if styles=="A" and idx=="N05":
        receivers=CHOIR_RECEIVERS.new()
        receivers.build(stage2,idx,structures,portals,radial())
        for alias in animated:
            var key0=str(alias)
            if key0.begins_with("weight_") or key0.begins_with("line_"):
                # Keep the legacy pose as a diagnostic, never a duplicate actor.
                animated[alias].node.hide()
    plant_contact()
    if proof and not style_gate:
        add_probe()
    set_weather(wx,true)
    set_normals(with_normals)
    set_locals(with_locals)
    set_phase(stage_phase,actual_result,true)
    snap=true
    budgets={"renderer":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"profile":styles,"instances":k.used_pieces,"forms":k.solid_count,"planes":k.plane_count,"shared_meshes":k.mesh_cache.size(),"visible_lights":fixture_lights.size(),"build_usec":Time.get_ticks_usec()-q,"forward_only":has_forward_plus,"display_server":DisplayServer.get_name(),"gi_requested":fp_args.get("--sdfgi",false),"mode_foot_ratio":U}
func setup_spatial():
    stage=Node3D.new();root.add_child(stage)
    if k.mesh_cache.size()>720:
        var ids=k.mesh_cache.keys()
        for idx in range(0,ids.size()-440):k.mesh_cache.erase(ids[idx])
    camera=Camera3D.new();stage.add_child(camera)
    camera.keep_aspect=Camera3D.KEEP_HEIGHT
    camera.projection=Camera3D.PROJECTION_ORTHOGONAL if fp_args.has("--ortho") else Camera3D.PROJECTION_PERSPECTIVE
    camera.size=720./U
    camera.fov=2.*rad_to_deg(atan(720./U/(2.*FC)))
    camera.near=.2;camera.far=80.
    camera.current=true
    world=WorldEnvironment.new();stage.add_child(world)
    env=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("374556") if structures.layout in ["train","yard","garden","steps","height"] else Color("1c2534")
    if structures.layout=="train":
        # Physical overcast dome is only the sky illumination backdrop, not
        # a generated illustration or a blue overlay across art and C01.
        var air=Sky.new()
        air.radiance_size=Sky.RADIANCE_SIZE_32
        weather_dome=ProceduralSkyMaterial.new()
        weather_dome.sky_top_color=Color("2d3b4d")
        weather_dome.sky_horizon_color=Color("526575")
        weather_dome.ground_horizon_color=Color("465563")
        weather_dome.ground_bottom_color=Color("2c353b")
        weather_dome.sky_curve=.21
        weather_dome.ground_curve=.38
        weather_dome.sun_angle_max=.0
        weather_dome.use_debanding=false
        air.sky_material=weather_dome
        env.sky=air
        env.background_mode=Environment.BG_SKY
        env.ambient_light_sky_contribution=.0
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=ambience_cur
    env.ambient_light_energy=.79
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    env.fog_enabled=true
    env.fog_light_color=env.background_color
    env.fog_density=.009 if structures.layout in ["train","yard","garden","steps","height"] else .0028
    if has_forward_plus and fp_args.has("--sdfgi"):
        env.sdfgi_enabled=true
    if has_forward_plus and fp_args.has("--volumetric"):
        env.volumetric_fog_enabled=true
        env.volumetric_fog_density=.008
        env.volumetric_fog_albedo=Color(.77,.84,.90)
        env.volumetric_fog_length=24.
        if structures.layout in ["crypt","root","railcrypt"]:
            var p=FogVolume.new();stage.add_child(p);p.size=Vector3(14.,5.8,4.5);p.position=place(Vector2(structures.span*.62,530),-1.6)
            var FM=FogMaterial.new();FM.density=.037;FM.albedo=Color(.77,.81,.90);p.material=FM
    world.environment=env
    var sky=DirectionalLight3D.new();stage.add_child(sky);sky.name="Broad cool bounce"
    sky.transform.basis=Basis.from_euler(Vector3(-.52,-1.03,0.))
    sky.light_color=Color("bdcadd")
    sky.light_energy=.61 if structures.layout in ["train","yard","garden","steps","height"] else .32
    sky.shadow_enabled=false
    if weather_dome!=null:sky.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
    sky.light_cull_mask=3
    if has_forward_plus and fp_args.has("--probe"):
        var wet=ReflectionProbe.new();stage.add_child(wet)
        wet.position=place(Vector2(structures.span*.61,426),-1.)
        wet.size=Vector3(18.,8.,5.)
        wet.update_mode=ReflectionProbe.UPDATE_ONCE
        wet.intensity=.27
    if has_forward_plus and fp_args.has("--compositor"):
        # A proven empty compositor slot, not a made-up effect. Attach only one useful effect after profiling.
        world.compositor=Compositor.new()
func setup_actor():
    # Small transparent render target, never an entire scene-card. Face, outfit, weights and posed bones are untouched.
    film=SubViewport.new();root.add_child(film)
    film.size=Vector2i(336,320)
    film.disable_3d=true
    film.transparent_bg=true
    film.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    film.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
    film_root=Node2D.new();film.add_child(film_root)
    film_mod=CanvasModulate.new();film_root.add_child(film_mod);film_mod.color=ambience_cur
    protagonist.reparent(film_root,false)
    protagonist.position=Vector2(168.,240.)
    protagonist.z_index=2
    plate=Sprite3D.new();stage.add_child(plate)
    plate.texture=film.get_texture()
    plate.pixel_size=1./U
    plate.centered=true
    plate.offset=Vector2(0.,80.)
    plate.transparent=true
    plate.no_depth_test=false
    plate.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
    plate.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
    plate.alpha_scissor_threshold=.31
    plate.shaded=false
    plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Actual depth contact projection. The proxy casts but does not substitute for any art.
    if styles in ["C","D","E"]:
        prox=MeshInstance3D.new();stage.add_child(prox)
        var p=CapsuleMesh.new();p.height=1.87;p.radius=.23
        prox.mesh=p;prox.visible=true
        prox.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
        prox.layers=1
    var aura=Node2D.new()
    film_root.add_child(aura)

    for i in range(3):
        var local=PointLight2D.new();aura.add_child(local)
        local.texture=radial()
        local.height=34.
        local.texture_scale=1.04
        local.range_item_cull_mask=3
        local.energy=.0
        actor_lamps.append(local)
    actor_light=actor_lamps[0]
func plant_contact():
    # Coordinates are determined from a real floor query, not a frozen drop
    # shadow attached to skin or a fake painted aura. Main spot still casts
    # the true directional silhouette when it reaches the player.
    if styles=="A":
        var s=Sprite2D.new();stage2.add_child(s)
        s.texture=radial();s.z_index=1
        var shade0=CanvasItemMaterial.new()
        shade0.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
        s.material=shade0
        s.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
        s.modulate=Color(.048,.050,.063,.0)
        blob=s
    else:
        var m=MeshInstance3D.new();stage.add_child(m)
        var g=PlaneMesh.new()
        g.size=Vector2(1.16,.48);m.mesh=g
        var skin=StandardMaterial3D.new()
        skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        skin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        skin.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
        skin.albedo_texture=radial()
        skin.albedo_color=Color(.048,.050,.063,.0)
        m.material_override=skin
        m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        blob=m

func register_contact(foot:Vector2,floor_hit:Dictionary,speed:float,grounded:bool):
    if not is_instance_valid(blob):return
    blob.visible=not floor_hit.is_empty()
    if floor_hit.is_empty():
        if is_instance_valid(floor_cast):floor_cast.hide()
        feet_value={"found":false}
        return
    var at:Vector2=floor_hit.position
    var normal:Vector2=floor_hit.normal
    var gap=maxf(0.,at.y-foot.y)
    var f=exp(-gap/37.)
    var alpha=lerpf(.38,.62,f)*f
    var speed_scale=1.+clampf(speed/320.,0.,1.)*.20
    var roll=Vector2(-normal.y,normal.x).angle()
    if blob is Sprite2D:
        blob.position=at+normal*1.1;blob.rotation=roll
        blob.scale=Vector2((67.+gap*.17)*speed_scale,11.+gap*.08)/256.
        blob.modulate.a=alpha
        if active_detail_contacts and is_instance_valid(floor_cast):
            var practical:Dictionary=white2.practical_on_floor(at)
            floor_cast.visible=not practical.is_empty() and grounded
            if floor_cast.visible:
                var d:Vector2=at-practical.position
                var throw_x=clampf(d.x/maxf(32.,d.y)*47.,-58.,58.)
                var strength=clampf(float(practical.weight)*.78,.045,.34)*f
                if white2.room=="W02":
                    white2.point_on_contact(floor_cast,at+Vector2(throw_x*.61,6.4),51.+absf(throw_x),17.+absf(throw_x)*.065,strength)
                else:
                    white2.point_on_contact(floor_cast,at+Vector2(throw_x*.61,3.3),46.+absf(throw_x),8.+absf(throw_x)*.035,strength)
                floor_cast.rotation=roll
            blob.scale.y*=1.17
            blob.modulate.a=minf(.81,alpha*1.23)
    else:
        # Center in the play-depth volume and very slightly above the
        # independently tested terrain surface to prevent Z fighting.
        blob.position=place(at+normal*1.8,-.26)
        blob.rotation.z=-roll
        blob.scale=Vector3(speed_scale+gap*.0023,1.,1.+gap*.006)
        blob.material_override.albedo_color=Color(.048,.050,.063,alpha)
    feet_value={"found":true,"at":[at.x,at.y],"gap":gap,"strength":alpha,"grounded":grounded}
    if active_detail_contacts and is_instance_valid(floor_cast):
        feet_value["practical_throw"]={"on":floor_cast.visible,"at":[floor_cast.position.x,floor_cast.position.y],"alpha":floor_cast.modulate.a}
func radial()->Texture2D:
    if k.cache.has("falloff"):return k.cache["falloff"]
    var g=Gradient.new()
    g.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.39),Color(1,1,1,0)])
    g.offsets=PackedFloat32Array([0.,.47,1.])
    var v=GradientTexture2D.new();v.gradient=g;v.fill=GradientTexture2D.FILL_RADIAL;v.fill_from=Vector2(.5,.5);v.fill_to=Vector2(1.,.5);v.width=256;v.height=256
    k.cache["falloff"]=v
    return v
func fixture(spec:Dictionary):
    var center=Vector2(spec.x,spec.y)
    if styles=="A":
        var l=PointLight2D.new();stage2.add_child(l);l.texture=radial();l.texture_scale=float(spec.r)/256.
        l.position=center;l.height=41. if spec.role!="window" else 92.
        l.color=spec.color;l.range_item_cull_mask=3 if spec.role=="window" else 1|2
        l.shadow_enabled=spec.role!="window"
        l.shadow_item_cull_mask=4
        l.shadow_filter=Light2D.SHADOW_FILTER_PCF5
        l.shadow_color=Color(.15,.19,.23,.5)
        fixture_lights.append([l,spec])
    else:
        # One real cone shadow for the key fixture, rather than twice six point
        # shadow faces in every bay. Backdrop still follows ambient/other lights.
        var focused:bool=spec.has("aim")
        var key:bool=spec.name=="witness candle" or spec.name=="left work lamp" or bool(spec.get("real_shadow",false))
        var reach=float(spec.r)/U
        var l:Light3D
        if key or focused:
            var beam=SpotLight3D.new()
            l=beam
            stage.add_child(l)
            l.position=place(center,spec.z+.71)
            var aim:Vector3=spec.get("aim",Vector3(center.x+36.,center.y+117.,float(spec.z)-1.48))
            l.look_at(place(Vector2(aim.x,aim.y),aim.z),Vector3.UP)
            beam.spot_range=reach*1.15
            beam.spot_angle=float(spec.get("cone",49.))
            beam.spot_attenuation=float(spec.get("optical_attenuation",.84))
            beam.spot_angle_attenuation=.78 if focused else 1.
        else:
            var omni=OmniLight3D.new()
            l=omni
            stage.add_child(l)
            l.position=place(center,spec.z+.56)
            omni.omni_range=reach;omni.omni_attenuation=1.15
        l.light_color=spec.color
        l.light_cull_mask=1 if spec.role!="window" else 3
        l.shadow_enabled=key and styles!="B"
        l.shadow_bias=.08
        l.light_specular=.27
        fixture_lights.append([l,spec])
    if spec.role not in ["window","probe"]:
        var art_name=k.prop_texture("lamp")
        if art_name!=null:
            var lantern={"shape":"fixture","r":Rect2(center-Vector2(19.,37.),Vector2(39.,67.)),"z":spec.z,"thick":.21,"mat":"iron","group":1,"color":Color.WHITE,"shade":true}
            if styles=="A":k.canvas_piece(stage2,lantern)
            else:k.spatial_piece(stage,lantern,styles)
            return
        var mm={"shape":"beam","r":Rect2(center-Vector2(6.,9.),Vector2(12.,20.)),"z":spec.z,"thick":.16,"mat":"glass","group":1,"color":Color(.81,.63,.40),"shade":false}
        var mount=mm.duplicate()
        mount.r=Rect2(center-Vector2(12.,14.),Vector2(24.,28.));mount.mat="iron";mount.color=Color(.73,.65,.57);mount.z=float(spec.z)-.12;mount.shade=true
        for q in [mount,mm]:
            if styles=="A":k.canvas_piece(stage2,q)
            else:k.spatial_piece(stage,q,styles)
func add_probe():
    var bench={"id":"moving probe","x":grain_x(),"y":395.,"z":.8,"r":272.,"color":Color("ffe2b5"),"energy":.36,"name":"QC inspection","role":"probe"}
    fixture(bench)
    lab_probe=fixture_lights.back()
    lab_probe[0].visible=false
func grain_x()->float:return structures.span*.62
func use_probe(index:int):
    if lab_probe==null:return
    var p=Vector2(grain_x()+float(index)*96.,420.+float(index)*29.)
    var l=lab_probe[0];var v=lab_probe[1]
    l.visible=index!=6
    v.x=p.x;v.y=p.y
    if l is PointLight2D:l.position=p
    else:l.position=place(p,.8)
    refresh_levels()
func set_normals(v:bool):
    with_normals=v;k.normal_toggle(v)
    if white2!=null:white2.normals(v)
    if receivers!=null:receivers.normals(v)
func set_locals(v:bool):
    with_locals=v
    refresh_levels()
func set_weather(w:float,now:bool=false):
    overcast=clampf(w,0.,1.)
    if env!=null:
        if weather_dome!=null:
            weather_dome.sky_top_color=Color("2e3e4d").lerp(Color("212739"),overcast*.84)
            weather_dome.sky_horizon_color=Color("4e6578").lerp(Color("343e50"),overcast*.70)
            weather_dome.ground_horizon_color=weather_dome.sky_horizon_color
        var outdoors=structures.layout in ["train","yard","garden","steps","height"]
        var tint=Color("708294") if outdoors else ambience_cur*Color(.82,.90,1.)
        env.ambient_light_color=ambience_cur.lerp(tint,overcast*.72)
        env.ambient_light_energy=lerpf(.77,.53,overcast)
        env.background_color=env.background_color if not now else (Color("3c4d5f") if outdoors else Color("27303b")).lerp(Color("161b30"),overcast)
        env.fog_density=lerpf(.006 if outdoors else .0025,.010 if outdoors else .004,overcast)
        env.fog_light_color=env.background_color
    if is_instance_valid(darkfield):darkfield.color=ambience_cur.lerp(Color("687990"),overcast*.55)
    if is_instance_valid(film_mod):film_mod.color=ambience_cur.lerp(Color("7a869f"),overcast*.55)
    refresh_levels()
func set_phase(pc:float,result:String,first:bool=false):
    stage_phase=pc
    actual_result=result
    if receivers!=null:receivers.sync_outcome(result)
    if result=="E3" and animated.has("honor") and not first:
        var n=animated["honor"].node
        var t=create_tween()
        if n is Node2D:t.tween_property(n,"position:y",n.position.y+122.,.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        else:t.tween_property(n,"position:y",n.position.y-122./U,.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    refresh_levels()
func refresh_levels():
    if white2!=null:white2.local(with_locals,overcast)
    if receivers!=null:receivers.local(with_locals,overcast)
    for p in fixture_lights:
        var spec=p[1]
        var lamp=p[0]
        var weight=lerpf(1.,.52,overcast) if spec.role=="window" else 1.
        if spec.role=="works":
            weight=1. if actual_result.is_empty() or actual_result=="E1" else .66 if actual_result=="E2" else .08
        if style_visible_first(spec):weight*=1.-.15*stage_phase
        var settle:float=(.78 if styles!="A" else 1.12)
        if spec.has("aim"):settle=1.
        var e=float(spec.energy)*weight*settle if with_locals else .0
        if lamp is PointLight2D:lamp.energy=e
        else:lamp.light_energy=e
func style_visible_first(s:Dictionary)->bool:
    return s.role=="lamp" and not actual_result.is_empty()
func update_bearing_canvas_seed(at:Vector2, node:Node2D)->void:
    if not is_instance_valid(node):return
    if not node.has_meta("depth"):
        # A special authored assembly owns its projection; don't project twice.
        node.position=at
        return
    node.set_meta("at",at)
    var depth:float=float(node.get_meta("depth"))
    var camera_offset:float=camera_pos.x-640.
    node.position=at-Vector2(camera_offset*(FC/(FC-depth))-camera_offset,0.)
func restore_bearing_allocations(slots:PackedInt32Array)->void:
    # Pure visual rehydration from authoritative, already-validated ledger.
    # No grant, extra transfer, puzzle action or teleport when a room rebuilds.
    for i in range(slots.size()):move_weight(i,slots[i],true)
    if receivers!=null:
        receivers.bind_slots(slots)
        receivers.local(with_locals,overcast)
    follow_transfer_cables()
func move_weight(id:int,loc:int,immediate:bool=false):
    var name0="weight_"+str(id)
    if not animated.has(name0):return
    var q=animated[name0]
    var source:Vector2=q.base.r.position
    var target=source+Vector2(-93.*float(loc==1)+95.*float(loc==2),-61. if loc!=0 else 0.)
    var node=q.node
    var old=bearing_tweens.get(name0)
    if is_instance_valid(old) and old.is_valid():old.kill()
    bearing_tweens.erase(name0)
    if immediate:
        if node is Node2D:update_bearing_canvas_seed(target,node)
        else:node.position=place(target,q.base.z)
        return
    var tend=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    bearing_tweens[name0]=tend
    if node is Node2D:
        var start:Vector2=node.get_meta("at",node.position)
        tend.tween_method(update_bearing_canvas_seed.bind(node),start,target,.49)
    else:
        tend.tween_property(node,"position",place(target,q.base.z),.49)
func cut_wire(id:int):
    if not animated.has("line_"+str(id)):return
    var q=animated["line_"+str(id)]
    q.node.set_meta("severed",true)
    var tend=create_tween()
    if q.node is Node2D:tend.tween_property(q.node,"scale:y",.12,.21)
    else:tend.tween_property(q.node,"scale:y",.12,.21)
func view_world(foot:Vector2,vel:Vector2,side:int,dt:float,fixed=false):
    footprint=foot
    actor_facing=side
    protagonist.scale.x=float(side)
    var cap=structures.span-640.
    var dest=Vector2(clampf(foot.x+vel.x*.17,minf(640.,cap),maxf(640.,cap)),361.)
    if structures.span<1280.:dest.x=structures.span/2.
    if fixed:dest=Vector2(720.,365.)
    camera_pos=dest if snap else camera_pos.lerp(dest,1.-exp(-dt*7.5))
    snap=false
    if styles=="A":
        for n in showing:
            var depth=float(n.get_meta("depth"))
            var seed:Vector2=n.get_meta("at")
            n.position=seed-Vector2((camera_pos.x-640.)*(FC/(FC-depth))- (camera_pos.x-640.),0.)
            if n.get_meta("occluder",false):n.modulate.a=.45 if absf(foot.x-seed.x)<64. else 1.
        stage2.position=SIZE*.5-camera_pos
        if white2!=null:white2.view(camera_pos,foot)
        if receivers!=null:receivers.view(camera_pos,foot)
        protagonist.position=foot
    else:
        camera.position=place(camera_pos,FC)
        plate.position=place(foot,.04)
        if is_instance_valid(prox):prox.position=place(foot-Vector2(0.,71.),-.15)
        if is_instance_valid(actor_light):
            projected_character_lights(foot,dt)
func proxy_block(row:Dictionary):
    var b=StaticBody3D.new()
    b.collision_layer=128;b.collision_mask=0
    b.position=place(row.r.get_center(),row.z-float(row.thick)*.49)
    var c=CollisionShape3D.new()
    var shape=BoxShape3D.new()
    shape.size=Vector3(row.r.size.x/U*.83,row.r.size.y/U,maxf(.1,float(row.thick)*.83))
    c.shape=shape;b.add_child(c)
    stage.add_child(b);spatial_blockers.append(b)
func projected_character_lights(foot:Vector2,dt:float):
    var ls=[]
    var current=stage.get_world_3d().direct_space_state
    var to=place(foot-Vector2(0.,66.),.065)
    featured_pools.clear()
    for tt in fixture_lights:
        var q=tt[1]
        if not tt[0].visible:continue
        var d=Vector2(q.x,q.y)-foot
        var dl=Vector2(d.x,d.y+56.)
        var base=Vector3(dl.x,dl.y,float(q.z)*49.).length()
        var strength=pow(maxf(0.,1.-base/float(q.r)),1.45)*float(q.energy)
        var cone_fit=1.
        var dist_fit=1.
        if q.has("aim"):
            var aim:Vector3=q.aim
            var origin=place(Vector2(q.x,q.y),float(q.z)+.71)
            var world_target=place(Vector2(aim.x,aim.y),aim.z)
            var ray=to-origin
            var degrees=float(q.get("cone",49.))
            cone_fit=smoothstep(cos(deg_to_rad(degrees)),cos(deg_to_rad(degrees*.53)),ray.normalized().dot((world_target-origin).normalized()))
            dist_fit=pow(clampf(1.-ray.length()/maxf(.1,float(q.r)*1.15/U),0.,1.),.88)
            strength=minf(1.10,float(q.energy)*dist_fit*cone_fit*float(q.get("subject_gain",.65)))
        if q.role=="window":strength*=.54*lerpf(1.,.52,overcast)
        if q.role=="works" and actual_result=="E3":strength*=.04
        if strength>.017 and current!=null and not spatial_blockers.is_empty():
            var segment=PhysicsRayQueryParameters3D.create(place(Vector2(q.x,q.y),float(q.z)+.65),to,128)
            if not current.intersect_ray(segment).is_empty():strength*=.09
        if q.has("aim"):
            featured_pools.append({"name":q.name,"cone":cone_fit,"distance":dist_fit,"current_character_strength":strength if with_locals else 0.0,"calibrated_range":q.r})
        ls.append([strength,dl,q.color,q.has("aim")])
    ls.sort_custom(func(a,b):return a[0]>b[0])
    for i in range(actor_lamps.size()):
        var l=actor_lamps[i]
        if i<ls.size() and with_locals:
            var sd=Vector2(ls[i][1])
            l.position=Vector2(168.,197.)+sd.limit_length(107.)
            l.color=ls[i][2]
            var linked:bool=ls[i][3]
            l.energy=ls[i][0]*(.82 if linked else (.57 if i==0 else .36))
            l.height=45. if linked else 34.
        else:l.energy=0.
func state_metrics()->Dictionary:
    var a=budgets.duplicate()
    a["draws"]=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
    a["primitives"]=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
    a["texture_bytes"]=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
    a["video_bytes"]=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
    a["objects"]=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
    a["foot_contact_probe"]=feet_value
    a["actual_local_lights_enabled"]=with_locals
    a["actual_normals_enabled"]=with_normals
    if white2!=null:
        a["white2d"]=white2.proof
        a["gallery_fixture_energy"]=white2.fixtures.map(func(e):return e[0].energy)
        a["gallery_technical_probe_energy"]=white2.tester.energy
        a["gallery_technical_probe_at"]=[white2.tester.position.x,white2.tester.position.y]
        a["gallery_technical_probe_parameters"]={"same_light_node":true,"height":white2.tester.height,
            "radius":white2.tester.texture_scale*128.,"color":[white2.tester.color.r,white2.tester.color.g,white2.tester.color.b],
            "mask":white2.tester.range_item_cull_mask}
    if receivers!=null:a["actual_N05_receivers_2d"] = receivers.proof
    a["named_light_projection"]=featured_pools.duplicate(true)
    a["active_2d_actor_lamp_energy"]=actor_lamps.map(func(x):return x.energy)
    return a

func ambient_action(room_name:String,age:int,now_r:bool):
    if white2!=null and white2.has_method("story"):white2.story(age,now_r)
    if room_name=="P01" and animated.has("coffin"):
        var a=animated["coffin"].node
        if a.has_meta("art"):
            var node=a.get_meta("art")
            var s=k.prop_texture("coffin-handed" if age>=24 and age<178 and not now_r else "coffin")
            if s!=null and node.texture!=s:node.texture=s
        var model=animated["coffin"].base
        var target=model.r.position+Vector2(clampf(float(age-148)*2.8,0.,420.),0.)
        if now_r:target=model.r.position+Vector2(48.,0.)
        if a is Node2D:a.set_meta("at",target)
        else:a.position=place(target,model.z)
    follow_transfer_cables()
    if animated.has("rotor"):
        var item=animated["rotor"]
        var model=item.base
        var w=minf(1.,absf(sin(float(age)*.02)))*.06
        if item.node is Node2D:item.node.rotation=w
        else:item.node.rotation.z=-w
func bind_gate_skins(gates:Array):
    for g in gates:
        var key="goods_leaf_"+str(g.link.b)
        if not animated.has(key) or not is_instance_valid(g.node):continue
        var slot=animated[key]
        var base:Dictionary=slot.base
        var travel=float(base.get("travel",0.))
        var open_fraction=1. if bool(g.node.unlocked) else .0
        if bool(g.node.unlocked) and is_instance_valid(g.node.animator) and g.node.animator.is_playing() and str(g.node.animator.current_animation)=="open":
            # Sync-to-physics bodies expose a deferred transform. Use the
            # authoritative native value-track curve until collision updates.
            var motion:Animation=g.node.animator.get_animation("open")
            for k in range(motion.get_track_count()):
                if motion.track_get_type(k)==Animation.TYPE_VALUE and str(motion.track_get_path(k))=="RisingLeaf:position":
                    var pose:Vector2=motion.value_track_interpolate(k,g.node.animator.current_animation_position)
                    open_fraction=clampf(-pose.y/124.,.0,1.)
        var pos:Vector2=base.r.position+Vector2(travel*open_fraction,0.)
        if slot.node is Node2D:slot.node.set_meta("at",pos)
        else:slot.node.position=place(pos,float(base.z))

func bind_lift(q):
    if not animated.has("rise_sill") or not is_instance_valid(q):return
    var node=animated.rise_sill.node
    var at:Vector2=q.position-Vector2(52.,10.)
    if node is Node2D:node.set_meta("at",at)
    else:node.position=place(at,animated.rise_sill.base.z)

func follow_transfer_cables():
    for i in range(4):
        var wire_name="line_"+str(i)
        var weight_name="weight_"+str(i)
        if not animated.has(wire_name) or not animated.has(weight_name):continue
        var wire=animated[wire_name]
        var load_item=animated[weight_name]
        if wire.node.get_meta("severed",false):continue
        var start:Vector2=wire.base.r.position+Vector2(wire.base.r.size.x*.5,0.)
        var end=Vector2.ZERO
        if load_item.node is Node2D:
            # Chain starts and weight endpoints must be in the same world plane.
            # Global parallax position is not persistent or valid here.
            var bearing_world:Vector2=load_item.node.get_meta("at",load_item.node.position)
            end=bearing_world+Vector2(load_item.base.r.size.x*.5,0.)
        else:
            var local:Vector3=load_item.node.position
            end=Vector2(local.x*U,-local.y*U)+Vector2(load_item.base.r.size.x*.5,0.)
        var delta=end-start
        var scale_v=maxf(.031,delta.length()/maxf(1.,wire.base.r.size.y))
        var angular=atan2(delta.x,delta.y)
        if wire.node is Node2D:
            wire.node.rotation=-angular
            wire.node.scale.y=scale_v
        else:
            wire.node.rotation.z=angular
            wire.node.scale.y=scale_v

