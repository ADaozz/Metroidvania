extends Node2D
## All documented coordinates are Godot world pixels. Sprites and player
## collision are built independently and can be replaced without recooking.
const Atmos = preload("res://Atmos.gd")
const UNIT := 64
const FLOOR_Y := 616
const LAYERS := ["BG_Far","BG_Mid","BG_Wall","Play_Terrain","Play_Prop","FG_Occluder"]
const Z := [-60,-40,-25,-8,-3,18]
const TOP_LEFT := Vector2(0,0)
const TOP := Vector2(0.5,0)
const BOTTOM := Vector2(0.5,1)
const WALL := Color(.505,.534,.573)
const COL := Color(.61,.64,.68)
const FAR := Color(.675,.746,.803)
const GOLD := Color(1.0,0.61,0.30)
var art
var layers: Dictionary = {}
var supports: Array[Dictionary] = []
var light_sources: Array[PointLight2D] = []
var glow_parts: Array[CanvasItem] = []
var candle_glows: Array[Sprite2D] = []
var flame_lamp: PointLight2D
var stone_cache: SubViewport
var bell: Sprite2D
var bell_excursion := 0.0
var incense: Sprite2D
var effects := true
var lights_on := true
var casts_on := true
var air_on:=true
var glass_on:=true
var play_key:=true
var scattering:Array[CanvasItem]=[]
var spill_sources:Array[PointLight2D]=[]
var local_keys:Array[PointLight2D]=[]
var rear_lamps: Array[PointLight2D] = []
var emitters: Array[Dictionary] = []
var projections: Array[Dictionary] = []
var recess_casts:Array[Sprite2D]=[]
var projected:Array[CanvasItem]=[]
var decoder=preload("res://LanternPlan.gd").new()
var attached: Array[Sprite2D] = []
var anchors: Array[Dictionary] = []
var lamp_body:Sprite2D
var lamp_center:=Vector2(1154,353)
var seconds := 0.0
var span := 1792.0
var far: Node2D
var mid: Node2D
var fore: Node2D
var close_set:Array[Sprite2D]=[]
var near_lens:ShaderMaterial
var wall: Node2D
var ground: Node2D
var prop: Node2D

func build(lib, with_gallery := false) -> void:
    art = lib
    decoder.setup(art)
    for idx in LAYERS.size():
        var group := Node2D.new()
        group.name = LAYERS[idx]
        group.z_index = Z[idx]
        add_child(group)
        layers[group.name] = group
    far = get_node("BG_Far")
    mid = get_node("BG_Mid")
    wall = get_node("BG_Wall")
    ground = get_node("Play_Terrain")
    prop = get_node("Play_Prop")
    fore = get_node("FG_Occluder")
    var sky: Sprite2D = art.sprite(far,"b01_city",Vector2(-182,-42),FAR,TOP_LEFT)
    sky.light_mask = 4
    sky.material = Atmos.unlit()
    # A ruined second aisle moves slower than the arcade. No baked floor,
    # window, platform, pillar or character is present in the sky texture.
    var gallery: Sprite2D = art.sprite(mid,"b01_arch_rail",Vector2(-189,637),Color(.48,.55,.62,.49),TOP_LEFT)
    gallery.position.y -= 96
    gallery.light_mask = 4
    var west_ruin: Sprite2D = art.sprite(mid,"b01_collapse",Vector2(-10,692),Color(.48,.57,.64,.61),BOTTOM,1)
    west_ruin.light_mask = 4
    var east_ruin: Sprite2D = art.sprite(mid,"b01_collapse",Vector2(1420,639),Color(.6,.66,.70,.62),BOTTOM,1)
    east_ruin.flip_h = true
    east_ruin.light_mask = 4
    # The wall ends before the broken choir. Only complete ashlar courses
    # continue beyond the arch; one bay gets a recessed reliquary.
    for i in range(4):
        var blocks: Sprite2D = art.sprite(wall,"b01_arch_wall",Vector2(425+320*i,FLOOR_Y),WALL,Vector2(0,1))
        if i==1:blocks.position.y+=36
        if i==2:blocks.position.y+=73
        if i==3:
            blocks.region_enabled = true
            blocks.region_rect = Rect2(0,0,153,768)
    art.sprite(wall,"b01_jamb",Vector2(1537,612),Color(.78,.79,.80),BOTTOM,1)
    var split: Sprite2D = art.sprite(wall,"b01_cracks",Vector2(515,-47),Color(.76,.79,.85,.72),TOP_LEFT,1)
    split.flip_h = true
    art.sprite(wall,"b01_cracks",Vector2(1056,300),Color(.65,.67,.71,.55),TOP_LEFT,1)
    for i in 3:
        var foot: Sprite2D = art.sprite(wall,"b01_stylobate",Vector2(405+384*i,620),Color(.59,.62,.66),Vector2(0,1),1)
        if i%2==1:foot.flip_h = true
    art.sprite(wall,"b01_niche_panel",Vector2(1366,641),Color(.78,.80,.84),BOTTOM,1)
    art.sprite(wall,"b01_arch_niche",Vector2(1366,641),Color(.80,.82,.83),BOTTOM,1)
    art.sprite(wall,"b01_arch_ring",Vector2(244,326),COL,BOTTOM,2)
    _column(45,324)
    _column(443,324)
    _column(735,-38)
    _column(1202,-74)
    _column(1520,305)
    _column(1812,305)
    art.sprite(wall,"b01_broken_arc",Vector2(1491,310),Color(.77,.79,.81),Vector2(0,1),2)
    # Stone reveal, glass, transmission, and sill keep their own draw and
    # illumination masks. One transform only, applied to both mates.
    var panel:Sprite2D=art.sprite(wall,"b01_arch_glass_01",Vector2(974,444),Color(.79,.77,.73),BOTTOM,2)
    var casing:Sprite2D=art.sprite(wall,"b01_arch_frame_01",Vector2(974,444),Color(.60,.64,.70),BOTTOM,2)
    panel.scale=Vector2(1.34375,1.28125)
    casing.scale=panel.scale
    _lit(art.glow(panel,.265))
    var ledge:Sprite2D=art.sprite(wall,"b01_sill",Vector2(974,435),Color(.64,.65,.67),TOP,3)
    ledge.scale.x=1.255
    art.sprite(wall,"b01_tendrils",Vector2(1170,-22),Color(.71,.78,.81),TOP_LEFT,8)
    art.sprite(wall,"b01_tendrils",Vector2(1420,326),Color(.76,.81,.83),TOP_LEFT,8)
    # Lower coping is independent of the walk plane. Collision stays at the
    # visible middle of the 32px wet slab, never on the hanging foundation.
    # Each half-pier meets the following half-pier under the arch spring.
    # The recessed return behind it is not the collider or walking floor.
    for idx in range(-1,4):
        var recess:Sprite2D=art.sprite(wall,"b01_terr_floor",Vector2(idx*576,FLOOR_Y+14),Color(.225,.254,.316),TOP_LEFT,8)
        recess.light_mask=4
        recess.material=Atmos.unlit()
        art.sprite(ground,"b01_terr_paving",Vector2(idx*576,FLOOR_Y-16),Color(.83,.85,.88),TOP_LEFT,1)
    for idx in range(0,8):
        var vault:Sprite2D=art.sprite(wall,"b01_arch_vault",Vector2(idx*288-130,FLOOR_Y+13),Color(.50,.52,.56),TOP_LEFT,11)
        vault.flip_h=idx%3==1
    _support(Rect2(-88,FLOOR_Y,span+192,162),false)
    if with_gallery:
        _shelf("b01_terr_ledge",Vector2(31,427),160)
        _shelf("b01_terr_gallery",Vector2(381,266),416)
        _shelf("b01_terr_ledge",Vector2(1188,439),160)
        _shelf("b01_terr_gallery",Vector2(1458,306),416)
        _corbel(735,354)
        _corbel(45,506)
        _corbel(1202,518)
    _support(Rect2(-25,-450,64,1150),false)
    _support(Rect2(span-51,-450,64,1150),false)
    # A sky patch, a luminous pane only (bit 64), and a separate weak,
    # angularly integrated source on the receivers. No sunny projector.
    _source(Vector2(235,221),585,Color(.675,.819,1),.67,.92)
    _source(Vector2(974,239),346,Color(1,.81,.64),.285,1.65,true)
    _source(Vector2(927,385),457,Color(1.,.92,.91),.163,1.49,false,true)
    _source(lamp_center,387,Color(1,.65,.33),.78,.15)
    _source(Vector2(1589,314),467,Color(.62,.79,1),.59,.84)
    flame_lamp = _source(Vector2(516,481),228,GOLD,.515,.18)
    _source(Vector2(1505,481),222,GOLD,.56,.18)
    # Foreground fragments overlap only the very edges of reachable space.
    near_lens=ShaderMaterial.new()
    near_lens.shader=preload("res://shaders/near.gdshader")
    _near("b01_jamb",Vector2(-33,705),BOTTOM,1.24,false,Color(.22,.24,.30))
    _near("b01_broken_arc",Vector2(-74,212),Vector2(0,1),1.29,false,Color(.23,.246,.28))
    _near("b01_arch_base",Vector2(-39,731),BOTTOM,1.59,false,Color(.24,.25,.29))
    _near("b01_arch_screen",Vector2(-266,656),TOP_LEFT,1.29,false,Color(.30,.31,.39))
    _near("b01_arch_newel",Vector2(-5,808),BOTTOM,1.11,false,Color(.265,.28,.36))
    _near("b01_arch_screen",Vector2(1446,670),TOP_LEFT,1.28,true,Color(.29,.30,.39))
    _near("b01_arch_newel",Vector2(1892,818),BOTTOM,1.12,false,Color(.28,.29,.35))
    _near("b01_jamb",Vector2(1931,706),BOTTOM,1.24,true,Color(.22,.24,.30))
    _near("b01_collapse",Vector2(2080,820),BOTTOM,1.40,true,Color(.29,.32,.39))
    _near("b01_broken_arc",Vector2(1626,195),Vector2(0,1),1.22,true,Color(.21,.23,.29))
    _near("b01_ivy",Vector2(1772,-80),TOP_LEFT,1.41,false,Color(.37,.33,.34))
    _dresser()
    _depth_contacts()
    for branch in [mid,fore]:
        for node in branch.get_children():
            if node is Sprite2D and not node.material:
                node.light_mask=256 if branch==fore else 4
                node.material=Atmos.unlit()
    for rack in [wall,ground]:
        for joint in rack.get_children():
            if joint is Sprite2D and joint.has_meta("art") and joint.get_meta("art")!="b01_sill":
                _screen(joint)
    for item in attached:_screen(item,wall)
    _cache_stone()
    print("NAVE_LAYERS ",layers.keys()," collision_bodies=",supports.size())

func _near(id:String,p:Vector2,pivot:Vector2,zoom:float,flip:bool,tint:Color)->void:
    var s:Sprite2D=art.sprite(fore,id,p,tint,pivot)
    s.scale=Vector2.ONE*zoom
    s.flip_h=flip
    s.light_mask=256
    s.material=near_lens
    close_set.append(s)

func _lit(node:CanvasItem) -> void:
    projected.append(node)
    glow_parts.append(node)

func _depth_contacts() -> void:
    # Build only from objects that stand proud of the wall. Their own
    # diffuse coverage is the projected mask; no painted shadow in albedo.
    # A cold sky, plus the pendant on the right. The glass does not
    # produce a hard shadow at this exposure.
    var key:=Vector2(235,221)
    for branch:Node2D in [wall,ground]:
        for s in branch.get_children():
            if not s is Sprite2D:continue
            var id:String=s.get_meta("art","")
            if id not in ["b01_arch_shaft","b01_arch_capital","b01_arch_base","b01_sill","b01_arch_frame_01","b01_terr_gallery","b01_terr_ledge","b01_arch_ring","b01_jamb","b01_banner"]:continue
            var plate:=Sprite2D.new()
            plate.texture=s.texture
            plate.centered=s.centered
            plate.region_enabled=s.region_enabled
            plate.region_rect=s.region_rect
            plate.offset=s.offset
            plate.flip_h=s.flip_h
            plate.scale=s.scale
            var shelf:bool=id.begins_with("b01_terr")
            var deep:bool=id in ["b01_arch_ring","b01_arch_shaft","b01_arch_capital"]
            var k:Vector2=s.position+Vector2(160.,22.) if shelf else Vector2(s.position)
            var incident:Vector2=lamp_center if k.x>709. else key
            var delta:Vector2=((k-incident).normalized()*Vector2(1.,.62)+Vector2(0,.9))
            var reach:=21. if shelf else (11. if deep else 6.)
            plate.position=(s.position+delta*reach).round()
            plate.z_index=1
            var mat:=ShaderMaterial.new()
            mat.shader=preload("res://shaders/recess.gdshader")
            mat.set_shader_parameter("strength",.47 if shelf else .38 if deep else .30)
            mat.set_shader_parameter("penumbra",4. if shelf else 2.5)
            plate.material=mat
            plate.name="Occupancy"
            wall.add_child(plate)
            recess_casts.append(plate)

func _source(at:Vector2,radius:float,color:Color,power:float,depth:float,rear_only:=false,project_glass:=false) -> PointLight2D:
    var live:PointLight2D
    # Static illumination of the facing stone, then the arcade/terrain
    # subpass. One matching live source is shared by the actors and props.
    var planes := [[1.65,64]] if rear_only else [[1.34,1]]
    if not rear_only:
        if project_glass:
            planes.append([.05,8])
            planes.append([.78,16])
        else:planes.append([.50,24])
        planes.append([.11,162])
        emitters.append({"at":at,"radius":radius,"gain":power,"depth":depth,"diffuse":project_glass})
    for plane:Array in planes:
        var distance:=absf(float(plane[0])-depth)*UNIT
        var mask:int=plane[1]
        if distance>=radius:continue
        var reach:=sqrt(radius*radius-distance*distance)
        var energy:=power*pow(1.-distance/radius,1.37)
        # The floor at the foot of the pendant must see the downward lobe
        # as an upward-facing surface. A receiver-specific extra depth
        # component approximates the slab's sloped plane, not an overlay.
        var h:=clampf(59.+distance,48.,178.)
        if at==lamp_center and mask==24:h=137.
        if project_glass and mask==16:energy*=.84
        var host:=prop if mask==162 else wall
        var light:PointLight2D=art.lamp(host,at,reach,color,energy,h,mask)
        if at==Vector2(235,221):
            var daylight:Texture2D=decoder.skylight(at,reach)
            if daylight:
                light.texture=daylight
                light.texture_scale=reach*2./daylight.get_width()
                light.name="WestSky"
        if not rear_only and not project_glass and color.b<color.r:local_keys.append(light)
        if project_glass:
            spill_sources.append(light)
            var lens:Texture2D=decoder.cookie(at,reach,plane[0])
            if lens:
                light.texture=lens
                light.texture_scale=reach/(.5*lens.get_width())
                light.height=145. if mask==162 else 269. if mask==8 else 191.
                light.name="WindowReceiver"
        light_sources.append(light)
        if mask==162:
            live=light
        elif mask==1:
            light.shadow_enabled=true
            light.shadow_filter=Light2D.SHADOW_FILTER_PCF5
            light.shadow_color=Color(0.,0.,0.,.65)
            light.shadow_item_cull_mask=1<<rear_lamps.size()
            rear_lamps.append(light)
    return live

func _screen(joint:Sprite2D,host:Node2D=null)->void:
    # Depth-aware cull: a point in front of a pier can project onto the
    # pier's screen footprint, but it is not embedded in perfectly opaque
    # matter. Never let that overlap turn a 2D blocker into a 360° screen.
    var bits:=0
    var box:=joint.transform*joint.get_rect()
    for i in rear_lamps.size():
        if not box.grow(3.).has_point(rear_lamps[i].position):bits|=1<<i
    if bits:art.blocker(joint,bits,host)

func _contact(host:Node2D,x:int,y:int,size:float,strength:float,z:int) -> void:
    var contact:=Atmos.contact(host,art,size,strength)
    contact.position=Vector2(x,y)
    contact.z_index=z

func _corbel(x:int,y:int) -> void:
    var seat:Sprite2D=art.sprite(wall,"b01_arch_base",Vector2(x,y),COL,TOP,5)
    seat.region_enabled=true
    seat.region_rect=Rect2(17,4,94,26)
    seat.offset=Vector2(-47,0)
    _contact(wall,x,y+1,83,.65,7)

func cast_actor(actor:CharacterBody2D,sources:Array) -> void:
    var pairs:Array=[]
    for sprite:Sprite2D in sources:
        var projection:=Sprite2D.new()
        projection.name="ProjectedSilhouette"
        prop.add_child(projection)
        projection.z_index=-1
        projection.material=Atmos.unlit()
        projection.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
        pairs.append([sprite,projection])
    projections.append({"node":actor,"pairs":pairs})

func _shadows() -> void:
    for record:Dictionary in projections:
        if not is_instance_valid(record.node):
            for pair:Array in record.pairs:
                if is_instance_valid(pair[1]):pair[1].queue_free()
            record.pairs=[]
            continue
        var actor:CharacterBody2D=record.node
        var feet:=actor.global_position
        var surface:=float(FLOOR_Y)
        var l_edge:=-1000.
        var r_edge:=span+1000.
        for buttress:Dictionary in supports:
            var rect:Rect2=buttress.rect
            if buttress.one_way and feet.x>=rect.position.x and feet.x<=rect.end.x and rect.position.y>=feet.y-2. and rect.position.y<surface:
                surface=rect.position.y
                l_edge=rect.position.x
                r_edge=rect.end.x
        var rise:=maxf(0.,surface-feet.y)
        var slope:=0.
        var strength:=0.
        for entry:Dictionary in emitters:
            if entry.diffuse:continue
            var at:Vector2=entry.at
            if not play_key and (at==lamp_center or at.y>472.):continue
            if at.y+14>surface:continue
            var v:=feet-Vector2(0,62)-at
            var weight:=float(entry.gain)*maxf(0.,1.-v.length()/float(entry.radius))
            if weight>strength:
                strength=weight
                slope=clampf((feet.x-at.x)/(surface-at.y)*.75,-.77,.77)
        var edge_gap:=minf(feet.x-l_edge,r_edge-feet.x)
        var gain:=(.285+.63*strength)*clampf(1.-rise/178.,0.,1.)*clampf(edge_gap/64.,0.,1.)
        var projection:=Transform2D(Vector2(1.,0.),Vector2(-slope,.091),Vector2(feet.x+slope*rise, surface+3.))
        for pair:Array in record.pairs:
            var sprite:Sprite2D=pair[0]
            var stencil:Sprite2D=pair[1]
            stencil.visible=casts_on and effects and lights_on and gain>.02 and sprite.is_visible_in_tree()
            if not stencil.visible:continue
            stencil.texture=sprite.texture
            stencil.hframes=sprite.hframes
            stencil.vframes=sprite.vframes
            stencil.frame=sprite.frame
            stencil.centered=sprite.centered
            stencil.flip_h=sprite.flip_h
            stencil.offset=sprite.offset
            stencil.self_modulate=Color(.045,.021,.078,gain*sprite.modulate.a*actor.modulate.a)
            var local:=sprite.global_transform
            local.origin-=feet
            stencil.global_transform=projection*local

func switch_lights(value:bool) -> void:
    lights_on=value
    sync_lights()

func sync_lights()->void:
    # Changing a source never changes the albedo or another plane's light.
    for light in light_sources:
        light.visible=lights_on and effects and (glass_on or light not in spill_sources) and (play_key or light not in local_keys)
    for node in glow_parts:node.visible=effects
    for node in projected:node.visible=lights_on and effects
    for node in scattering:node.visible=lights_on and effects and air_on
    for node in recess_casts:node.visible=lights_on and effects and casts_on
    refresh()

func switch_casts(value:bool) -> void:
    casts_on=value
    for light in rear_lamps:light.shadow_enabled=casts_on
    for node in recess_casts:node.visible=lights_on and effects and casts_on
    refresh()

func _dresser() -> void:
    art.sprite(wall,"b01_banner",Vector2(447,-14),Color(.83,.79,.75),TOP,7)
    art.sprite(wall,"b01_ivy",Vector2(309,-92),Color(.67,.66,.65),TOP_LEFT,8)
    var mourner:Sprite2D=art.sprite(prop,"b01_statue",Vector2(1392,616),Color(.73,.75,.78),BOTTOM,-1)
    attached.append(mourner)
    _contact(prop,1392,616,249,.85,-2)
    bell = art.sprite(prop,"b01_bell",Vector2(596,305),Color(.94,.94,.92),TOP,-4)
    # Iron body hangs in the middle aisle; none of its screen-height cues
    # are used as substitutes for its physical distance to the walk plane.
    for y in range(0,240,20):
        var link:Sprite2D=art.sprite(prop,"b01_lantern",Vector2(lamp_center.x,y),Color(.63,.65,.69),TOP,-1)
        link.region_enabled=true
        link.region_rect=Rect2(0,1,64,20)
    lamp_body=art.sprite(prop,"b01_lantern",Vector2(lamp_center.x,240),Color(.85,.82,.80),TOP)
    _lit(art.glow(lamp_body,.29))
    _lit(Atmos.pool(prop,art,lamp_center,Vector2(123,135),Color(.96,.52,.20,.24),1))
    _candles(516,616)
    _candles(1505,616)
    art.sprite(prop,"b01_scatter",Vector2(-132,620),Color(.85,.88,.90),BOTTOM)
    var tangle: Sprite2D = art.sprite(prop,"b01_scatter",Vector2(1648,620),Color(.8,.81,.83),BOTTOM)
    tangle.flip_h = true
    var spread:Texture2D=decoder.transmission()
    if spread:
        var air:=Sprite2D.new()
        # Transparent SubViewport + additive alpha=1 would hide the city.
        # Keep scattered radiance between the midground and cached masonry.
        add_child(air)
        air.name="AirUnderWestArch"
        air.position=Vector2(288,316)
        air.texture=spread
        air.z_index=-31
        air.scale=Vector2(512,632)/spread.get_size()
        var mat:=ShaderMaterial.new()
        mat.shader=preload("res://shaders/rays.gdshader")
        air.material=mat
        air.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
        scattering.append(air)
    # No secondary image of the window: wet stone catches real point lights
    # in the registered specular and roughness channels.
    _lit(Atmos.pool(ground,art,Vector2(516,621),Vector2(169,21),Color(.85,.4,.16,.36),2))
    scattering.append(Atmos.pool(mid,art,Vector2(271,449),Vector2(588,348),Color(.48,.58,.68,.10),2))
    incense=Atmos.pool(prop,art,Vector2(812,571),Vector2(1106,163),Color(.345,.38,.46,.10),-3)
    scattering.append(incense)
    var amber:=Atmos.dust(prop,art,Rect2(445,376,213,190),13)
    amber.color=Color(.97,.67,.35,.38)
    scattering.append(amber)
    var motes:=Atmos.dust(prop,art,Rect2(142,116,244,411),21)
    motes.color=Color(.71,.82,.94,.40)
    scattering.append(motes)

func _candles(x:int,y:int)->void:
    var c: Sprite2D = art.sprite(prop,"b01_candles",Vector2(x,y),Color(.81,.78,.75),BOTTOM)
    _lit(art.glow(c,.29))
    _contact(prop,x,y,92,.78,-2)
    var halo := Atmos.pool(prop,art,Vector2(x,y-140),Vector2(142,146),Color(1,.42,.12,.29),1)
    _lit(halo)
    candle_glows.append(halo)
    for p:Array in art.rows["b01_candles"].sockets.flames:
        var lit := Atmos.pool(prop,art,Vector2(x-32+p[0],y-147+p[1]),Vector2(9,19),Color(1,.73,.36,.95),2)
        _lit(lit)
        candle_glows.append(lit)

func _cache_stone() -> void:
    # Cache static masonry and walk surfaces with their actual light response.
    # Sprites for the cast, candle flicker, woodwork, parallax and atmosphere
    # stay live. Re-render this pass on toggles and architecture changes.
    if DisplayServer.get_name().to_lower()=="headless":return
    stone_cache = SubViewport.new()
    stone_cache.name = "StaticLightPass"
    stone_cache.size = Vector2i(roundi(span),720)
    stone_cache.disable_3d = true
    stone_cache.transparent_bg = true
    stone_cache.world_2d = World2D.new()
    stone_cache.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
    add_child(stone_cache)
    remove_child(wall)
    stone_cache.add_child(wall)
    for child in ground.get_children():
        if child.get_meta("art","") in ["b01_terr_paving","b01_terr_floor","b01_terr_gallery","b01_terr_ledge"]:
            child.reparent(wall,false)
            child.z_index += 15
    var plate := Sprite2D.new()
    plate.name = "MasonryComposite"
    plate.material = Atmos.unlit()
    plate.centered = false
    plate.z_index = Z[2]
    plate.texture = stone_cache.get_texture()
    add_child(plate)
    refresh()

func refresh() -> void:
    if is_instance_valid(stone_cache):
        stone_cache.render_target_update_mode = SubViewport.UPDATE_ONCE

func _column(x: int, spring_y: int) -> void:
    var bottom := 615
    var shaft_bottom := bottom-73
    while shaft_bottom>spring_y+117:
        var length := mini(192,shaft_bottom-spring_y-117)
        var pillar: Sprite2D = art.sprite(wall,"b01_arch_shaft",Vector2(x,shaft_bottom),COL,BOTTOM,3)
        if length<192:
            pillar.region_enabled=true
            pillar.region_rect=Rect2(0,192-length,64,length)
            pillar.offset.y=-length
        shaft_bottom -= length
    var cap: Sprite2D = art.sprite(wall,"b01_arch_capital",Vector2(x,spring_y),COL,TOP,4)
    if x==443 or x==1520 or x==1812:
        # Leave the seating roll and downward flutes, not a second lintel.
        cap.region_enabled=true
        cap.region_rect=Rect2(0,31,128,97)
        cap.offset.y=31
    art.sprite(wall,"b01_arch_base",Vector2(x,bottom),COL,BOTTOM,5)
    _contact(wall,x,bottom,150,.72,16)

func _shelf(id: String, pos: Vector2, width: int) -> void:
    art.sprite(ground,id,pos,Color.WHITE,TOP_LEFT)
    _support(Rect2(pos,Vector2(width,14)),true)
    var bolts: Array = [62,354] if width>170 else [14]
    for x: int in bolts:
        anchors.append({"left":pos.x,"top":pos.y,"seat":pos.x+x,"type":id})
        _contact(wall,pos.x+x,pos.y+35,160,.48,10)

func _support(area: Rect2, pass_from_below: bool) -> void:
    var body := StaticBody2D.new()
    body.name = "OneWay" if pass_from_below else "Solid"
    body.position = area.get_center()
    body.collision_layer = 1
    body.collision_mask = 0
    add_child(body,true)
    var shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = area.size
    shape.shape = rect
    shape.one_way_collision = pass_from_below
    shape.one_way_collision_margin = 4.0
    body.add_child(shape)
    supports.append({"rect":area,"one_way":pass_from_below})

func set_camera(left: float) -> void:
    far.position.x = roundf(left*.86)
    mid.position.x = roundf(left*.56)
    fore.position.x = -roundf(left*.24)

func set_effects(on: bool) -> void:
    effects = on
    for s in close_set:s.material=near_lens if effects else Atmos.unlit()
    sync_lights()

func _process(delta: float) -> void:
    seconds += delta
    if bell:
        bell.rotation = sin(seconds*2.62)*(.012+bell_excursion)
        bell_excursion = move_toward(bell_excursion,0.,delta*.14)
    _shadows()
    if effects and flame_lamp:
        flame_lamp.energy = .48+.032*sin(seconds*5.1)+.017*sin(seconds*13.7)
        incense.position.x = 812+sin(seconds*.25)*60
        for i in candle_glows.size():
            var pulse := 1.+.12*sin(seconds*9.8+i*1.7)+.067*cos(seconds*17.4+i*.72)
            candle_glows[i].modulate = Color(pulse,pulse,pulse,1.)
