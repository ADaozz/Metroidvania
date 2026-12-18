extends Node2D
## Components are aligned on the arcade's spring line, not on an opaque backdrop.
const G = 556.
const HIGH = [[1190.,1554.,453.],[1640.,2004.,351.],[2100.,2464.,453.]]
const TOP = Vector2(.5,0.)
const HOT = Color(1.,.53,.22)
const ICE = Color(.55,.81,1.)
var art
var sky
var echo
var far
var close
var fog
var tints
var pendants = []
var flames = []
var flags = []
var bells = []
var shafts = []
var shrine = []
var lights = []
var bright = 0.
var pick
var picked=false
var clock=0.
var posts=[]
var relay=[]
var upper_glass
var upper_lamp
var chime_age=0
var emissive
var cover
var actor_light
var bell
var dusk
var glow_on=true
var chapel: Node2D
var chapel_on=false
var fork_glass:Sprite2D
var fork_lamp:Light2D

func layer(id, order):
    var root = Node2D.new()
    root.name=id
    add_child(root)
    root.z_index=order
    return root

func set_piece(atlas,root,x,y,size=1.,tone=Color.WHITE,z=0,pivot=Vector2(.5,1.)):
    var p = art.sprite(root,"b01_"+atlas,Vector2(x,y),tone,pivot,z)
    p.scale=size if size is Vector2 else Vector2.ONE*size
    return p

func shine(root,at,tint,size,gain=1.,ratio=1.):
    var s=Sprite2D.new()
    root.add_child(s)
    s.texture=art.falloff
    s.position=at
    s.scale=Vector2(size,size*ratio)/128.
    s.modulate=Color(tint,gain)
    var a=CanvasItemMaterial.new()
    a.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
    a.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    s.material=a
    return s

func lamp(at,radius,tint,gain,mask,h=94.):
    var s=art.lamp(self,at,radius,tint,gain,h,mask)
    lights.append(s)
    return s

func shade(source):
    var material0=ShaderMaterial.new()
    material0.shader=load("res://shaders/"+source+".gdshader")
    return material0

func panel(root,name0,z):
    var v=ColorRect.new()
    v.size=Vector2(1280,720)
    v.mouse_filter=Control.MOUSE_FILTER_IGNORE
    v.material=shade(name0)
    v.z_index=z
    root.add_child(v)
    return v

func cadence(root,x,y,size,hue,trail):
    var obj = set_piece("candles",root,x,y,size,Color(1.08,.87,.65),4)
    art.glow(obj,1.6)
    var pos=Vector2(x,y-119.*size)
    var aura=shine(root,pos,hue,142.*size,.34)
    aura.z_index=5
    var tip=shine(root,pos,hue,46.*size,1.32)
    tip.z_index=5
    var light=lamp(pos,220.*size+42.,hue,trail,2|8|16|32|128,55.)
    flames.append([light,aura,tip,x*.41,trail])

func belfry(root,x,y,k):
    var obj=set_piece("bell",root,x,y,k,Color(1.,.88,.73),1,TOP)
    bells.append(obj)
    return obj

func post(root,x,floor0,head,k,tone):
    var thick=121.*k
    set_piece("arch_base",root,x,floor0,k,tone,2)
    var shaft_h=floor0-head-thick*2.+6.*k
    var n=maxi(1,roundi(shaft_h/(190.*k)))
    var height=shaft_h/n
    for i in n:
        set_piece("arch_shaft",root,x,head+thick-3.*k+i*height,Vector2(k,(height+1.)/192.),tone,1,TOP)
    set_piece("arch_capital",root,x,head,k,tone,2,TOP)

func make(lib):
    art=lib
    var amb=CanvasModulate.new()
    add_child(amb)
    amb.color=Color(.60,.64,.80)
    sky=layer("Vesper",-170)
    var view=set_piece("city",sky,-92,-39,1.12,Color.WHITE,0,Vector2.ZERO)
    dusk=shade("sky")
    view.material=dusk
    echo=layer("TheLowerCloister",-148)
    for i in range(12):
        var x=-260.+i*253.
        if i in [3,4,7]:continue
        set_piece("arch_ring",echo,x+126.5,442,.63,Color("596076"))
        post(echo,x,592.,438.,.46,Color("60657d"))
        if i==0 or i==9:
            set_piece("statue",echo,x,428,.44,Color("808497"),3)
    far=layer("Vespers",-120)
    # Actual opening between pier and springer. No wall through the bay.
    for i in range(10):
        var left=26.+i*480.
        var tint=Color("727494") if i<6 else Color("8e6f7d")
        if i in [2,3]:
            var broken=set_piece("broken_arc",far,left if i==2 else left+480.,243.,.92,tint,1,Vector2(.06,1.))
            if i==3:broken.scale.x*=-1.
        else:
            set_piece("arch_ring",far,left+240.,250.,1.18,tint,0)
        post(far,left,550.,241.,.82,tint)
        if i in [0,1,4,5,7,8]:
            var flag=set_piece("banner",far,left,234,.92,Color.WHITE,3,TOP)
            flag.material=shade("cloth")
            flag.material.set_shader_parameter("phase",left*.42)
            flags.append(flag)
            set_piece("ivy",far,left-37.,208,.70,Color("805973"),4,TOP)
        if i in [5,7,8]:
            set_piece("arch_wall",far,left+240.,555.,Vector2(.77,.174),Color("695668"),-2)
            set_piece("sill",far,left+240.,449.,.82,Color("9b8392"),-1)
            var stained=set_piece("arch_glass_01",far,left+240,431,.94,Color("b7937b"),-2)
            art.glow(stained,.36)
            set_piece("arch_frame_01",far,left+240.,431,.94,tint,-1)
        if i in [0,1,4,8]:
            var lng=set_piece("lantern",far,left+240.,-24.,1.26,Color("a49792"),4,TOP)
            art.glow(lng,2.)
            shine(lng,Vector2(0,115),HOT,99.,.37)
            if i==1:lng.set_meta("rose_pendant_slot",left+240.)
            pendants.append(lng)
    fog=panel(self,"mist",-106)
    close=layer("Procession",-80)
    for i in range(7):
        set_piece("arch_rail",close,368.+736.*i,557,1.,Color("9e8fa3"),0)
    for x in [62.,1140.,2555.,3110.,4506.]:
        set_piece("stylobate",close,x,556.,Vector2(.68,.31),Color("6a5a67"),0)
        set_piece("sill",close,x,535.,.84,Color("8a7986"),1)
        set_piece("statue",close,x,510.,1.04,Color("af98a0"),2)
        lamp(Vector2(x-52.,260),265.,ICE,.93,32,112.)
    set_piece("collapse",close,1590.,548.,1.04,Color("696886"),-1)
    lamp(Vector2(1848.,138.),430.,Color("f6dfba"),.90,2|8,189.)
    # The three raised galleries share the spring line and spacing of their supports.
    for ledge in HIGH:
        var cx=(ledge[0]+ledge[1])*.5
        var top=ledge[2]
        set_piece("terr_gallery",self,cx,top,.875,Color("d1bac0"),-44,TOP)
        for sign0 in [-1.,1.]:
            var h=G-top-64.
            set_piece("arch_shaft",self,cx+sign0*137,top+62.,Vector2(.69,(h+2.)/192.),Color("817688"),-45,TOP)
        set_piece("tendrils",self,cx,top+18.,.91,Color("a45666"),-43,TOP)
    # Witness marks on the existing raised strip, not a new foothold.
    # Retain the lower floor and the separate, stronger altar light.
    var fork_coping=set_piece("terr_paving",self,1248.,452.,1.,Color("d4bdb5"),-42,Vector2.ZERO)
    fork_coping.region_enabled=true
    fork_coping.region_rect=Rect2(224,3,98,11)
    set_piece("arch_base",self,1353.,450.,Vector2(.15,.14),Color("998077"),-42)
    set_piece("lantern",self,1351.,433.,.235,Color("a98d76"),-42)
    fork_glass=shine(self,Vector2(1351.,418.),Color("f8c396"),34.,0.)
    fork_glass.z_index=-41
    fork_lamp=lamp(Vector2(1351.,425.),48.,Color("efbf9a"),0.,8|32,26.)
    set_piece("arch_newel",self,1822.,349.,Vector2(.41,.345),Color("66516c"),-42)
    pick=belfry(self,1822.,159.,.91)
    pick.z_index=-40
    emissive=shine(self,Vector2(1822.,265.),HOT,135.,.75)
    emissive.z_index=-38
    # Same physical shrine before/after collection: carrier takes the
    # suspended fire, the receiving aperture below holds its steady glow.
    # This fixed receiver belongs to the same stone altar, on its approach
    # shoulder rather than under the protagonist's collection silhouette.
    var receiver=Vector2(1718.,318.)
    set_piece("arch_screen",self,1751.,348.,Vector2(.44,.32),Color("746279"),-43)
    set_piece("lantern",self,receiver.x,receiver.y+11.,.34,Color("ae9481"),-41)
    upper_glass=shine(self,receiver,HOT,48.,0.)
    upper_glass.z_index=-37
    upper_lamp=lamp(Vector2(1718.,313.),143.,HOT,0.,2|8|32,67.)
    for x in [523.,1044.,2049.,2782.,3371.,4341.]:
        cadence(self,x,G-6,.81,HOT,1.21)
    var floor0=layer("Chancel",-24)
    for i in range(-1,10):
        var x=288.+576.*i
        set_piece("terr_floor",floor0,x,G+3.,1.,Color("968898"),0,TOP)
        set_piece("terr_paving",floor0,x,G-13.,1.,Color("e3ced4"),1,TOP)
        set_piece("scatter",floor0,x,G+2.,.80,Color("a98988"),2)
        set_piece("arch_vault",floor0,x,G+95.,Vector2(2.,1.68),Color("645665"),-1,TOP)
        if i%2==0:
            set_piece("tendrils",floor0,x-119.,G+25.,1.05,Color("935268"),3,TOP)
        lamp(Vector2(x-52,G-248.),432.,ICE,.77,2|8,207.)
    var sp=layer("Ringer",-102)
    bell=belfry(sp,3950.,-74.,2.66)
    shine(bell,Vector2(0.,116.),HOT,78.,.3)
    lamp(Vector2(3850.,240.),440.,HOT,.80,32,215.)
    lamp(Vector2(3960.,328.),544.,Color("ffb774"),.72,2|8,123.)
    # Near cover: tips only; no overlaid solid pillar covering the combat plane.
    cover=layer("Overhang",75)
    for x in [-70.,970.,1750.,2930.,4270.,5240.]:
        set_piece("tendrils",cover,x,-26.,1.86,Color("231932"),2,TOP)
        set_piece("ivy",cover,x+146.,-165.,1.71,Color("362239"),1,TOP)
        set_piece("arch_newel",cover,x,617.,1.8,Color("221f31"),1,TOP)
        set_piece("arch_screen",cover,x+314.,641.,1.55,Color("231c31"),0,TOP)
    # State-driven portcullises are cut stone suspended by a moving winch,
    # never an invisible collision stop. They rise as the guard falls.
    for i in range(2):
        var g=layer("Hoist"+str(i),-25)
        var xg=[1259.,3028.][i]
        g.position.x=xg
        if i==0:
            # The hero stops at x1210; the reach of the body leads to the
            # contact plane. Fixed piers stay while all iron leaves move.
            g.position.x=1230.
            for edge in [-1.,1.]:
                set_piece("arch_shaft",self,1230.+edge*56.,G,Vector2(.30,1.35),Color("6d6174"),2)
            for x in [-37.,-19.,0.,19.,37.]:
                iron(g,Vector2(x,319.),Vector2(x,G-2.),9.)
            for y in [329.,443.,521.]:
                iron(g,Vector2(-45.,y),Vector2(45.,y),10.)
            for x in [-37.,-19.,0.,19.,37.]:
                iron(g,Vector2(x-2.,G-11.),Vector2(x+1.,G-2.),5.)
            set_piece("arch_newel",g,0.,342.,Vector2(.50,.47),Color("897780"),-1)
        else:
            set_piece("arch_newel",g,0.,G,Vector2(1.,1.25),Color("908293"),1)
            set_piece("arch_shaft",g,0.,146.,Vector2(.57,1.4),Color("68566b"))
            set_piece("ivy",g,0.,295.,.52,Color("965868"),3)
        posts.append(g)
        # Fixed receiver bolted to the sill separate from the moving gate.
        # The signal stays low and cold while the chain is in tension.
        var fixture=set_piece("candles",self,xg-58.,G-8.,.44,Color(.64,.60,.65),-22)
        var receiver_at=Vector2(xg-58.,G-60.)
        var lens=shine(self,receiver_at,ICE,51.,.17)
        lens.z_index=-20
        var point=lamp(receiver_at,125.,ICE,.15,2|8|32,62.)
        relay.append([fixture,lens,point])
    tints=panel(self,"fall",96)
    build_chapel()

func disc(root:Node2D,center:Vector2,radius:float,tone:Color,order:int):
    var item=Polygon2D.new()
    root.add_child(item)
    var pts=PackedVector2Array()
    for i in 72:pts.append(Vector2.from_angle(TAU*i/72.)*radius)
    item.polygon=pts
    item.position=center
    item.color=tone
    item.z_index=order
    return item

func tracery(root:Node2D,center:Vector2,radius:float,width:float,tone:Color,order:int):
    var item=Line2D.new()
    root.add_child(item)
    var pts=PackedVector2Array()
    for i in 72:pts.append(center+Vector2.from_angle(TAU*i/72.)*radius)
    item.points=pts
    item.closed=true
    item.width=width
    item.default_color=tone
    item.z_index=order

func build_chapel():
    chapel=layer("Rose Chapel | proof bay",-137)
    # Use independent depth groups; a fixed masonry end closes the first bay
    # exactly where its scenery recedes into the existing outdoor gallery.
    var wall=Node2D.new()
    chapel.add_child(wall)
    for i in range(-1,3):
        var xx=240.+i*385.
        set_piece("arch_wall",wall,xx,551.,Vector2(1.204,1.23),Color("818080"),0)
        set_piece("sill",wall,xx,474.,Vector2(1.204,.7),Color("9b9490"),4)
    side_opening(wall)
    var west=Vector2(707.,178.)
    # Every ring occupies a different radius or y-offset, representing
    # the outer relief, occluding inner jamb, and glass set behind it.
    var masonry=disc(wall,west,174.,Color("938e8b"),1)
    masonry.texture=preload("res://textures/b01_arch_wall/albedo.png")
    disc(wall,west+Vector2(0,4),162.,Color("24242c"),2)
    var glass=disc(wall,west+Vector2(0,-4),145.,Color("838895"),3)
    glass.texture=preload("res://textures/b01_arch_glass_01/albedo.png")
    var uvs=PackedVector2Array()
    var dim=Vector2(glass.texture.get_size())
    for pt in glass.polygon:uvs.append(dim*Vector2(.5+pt.x/420.,.52+pt.y/620.))
    glass.uv=uvs
    # Glass illumination is localized inside the window jamb. Reduced
    # gain at the edge prevents spill drawn outside the wall aperture.
    var l=shine(wall,west,Color("c6d0df"),284.,.26,1.)
    l.z_index=4
    tracery(wall,west,168.,8.,Color("77716e"),7)
    tracery(wall,west+Vector2(0,2),158.,7.,Color("38343a"),7)
    tracery(wall,west+Vector2(0,-1),150.,3.,Color("696469"),7)
    for i in 12:
        var alpha=TAU*i/12.
        var c=west+Vector2.from_angle(alpha)*77.
        tracery(wall,c+Vector2(0,2),58.,6.,Color("332e37"),5)
        tracery(wall,c,58.,2.8,Color("6e6c76"),6)
    tracery(wall,west,39.,7.,Color("36313a"),7)
    tracery(wall,west+Vector2(0,-2),39.,3.,Color("747179"),8)
    tracery(wall,west,20.,3.,Color("4e4a54"),8)
    for x in [124.,425.,965.,1389.]:
        post(wall,x,528.,246.,1.02,Color("706c70"))
        set_piece("arch_base",wall,x,542.,.74,Color("8b8382"),6)
    for x in [273.,1143.]:
        var pane=set_piece("arch_glass_01",wall,x,399.,Vector2(.78,1.16),Color("929ba4"),3)
        art.glow(pane,.08)
        set_piece("arch_frame_01",wall,x,399.,Vector2(.78,1.16),Color("777477"),5)
    chapel.visible=false

func masonry_plane(root:Node2D,points:Array,tone:Color,order:int):
    var tile=Polygon2D.new()
    root.add_child(tile)
    tile.polygon=PackedVector2Array(points)
    tile.texture=preload("res://textures/b01_arch_wall/albedo.png")
    tile.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
    var map=PackedVector2Array()
    for q in points:map.append(Vector2(q.x*1.04,q.y*1.03))
    tile.uv=map
    tile.color=tone
    tile.z_index=order
    return tile

func side_opening(wall):
    # The principal face, peek through the aperture, then the jamb
    # return. The street is the existing sky/terrain beneath this wall,
    # so there is no painted vertical photo splice as the camera tracks.
    var x=1578.
    masonry_plane(wall,[Vector2(1197,-420),Vector2(x,-420),Vector2(x,101),
        Vector2(x-81,159),Vector2(x-120,226),Vector2(x-130,312),
        Vector2(x-130,551),Vector2(1197,551)],Color("818080"),0)
    masonry_plane(wall,[Vector2(x,-420),Vector2(1950,-420),Vector2(1950,551),
        Vector2(x+130,551),Vector2(x+130,312),Vector2(x+120,226),
        Vector2(x+81,159),Vector2(x,101)],Color("756f73"),0)
    masonry_plane(wall,[Vector2(x-131,250),Vector2(x-109,249),Vector2(x-101,318),
        Vector2(x-101,538),Vector2(x-130,551)],Color("514d58"),1)
    masonry_plane(wall,[Vector2(x+130,250),Vector2(x+111,252),Vector2(x+106,313),
        Vector2(x+106,538),Vector2(x+130,551)],Color("484852"),1)
    set_piece("arch_ring",wall,x,324.,Vector2(.645,.65),Color("888084"),5)
    for edge in [-1.,1.]:
        post(wall,x+edge*127.,551.,306.,.65,Color("746f77"))
    # Continuous native stone tread supports the foreground route; the
    # opening's secondary sill and rail sit behind the character.
    set_piece("sill",wall,x,548.,Vector2(1.12,.76),Color("81787b"),4)
    set_piece("arch_rail",wall,x,545.,Vector2(.47,.68),Color("676571"),2)
    var side_fill=shine(wall,Vector2(x-33.,364.),Color("c7d0da"),243.,.095,.91)
    side_fill.z_index=2

func set_chapel(on:bool):
    chapel_on=on
    chapel.visible=on
    # No global color or contrast change; retain all lights and gate /
    # collect / enemy placements. Hide the outdoor silhouettes behind this
    # former cloister aperture, not in the rest of the project.
    echo.visible=not on
    # On the indoor side that hanging light belongs at the narrower bay
    # edge; retain its mount and the original slot in the default corridor.
    for hung in pendants:
        if hung.has_meta("rose_pendant_slot"):
            hung.position.x=998. if on else float(hung.get_meta("rose_pendant_slot"))

func iron(root,a,b,width):
    var dark=Line2D.new()
    dark.points=PackedVector2Array([a,b])
    dark.width=width
    dark.default_color=Color("302638")
    root.add_child(dark)
    var bevel=Line2D.new()
    bevel.points=PackedVector2Array([a+Vector2(-1,-1),b+Vector2(-1,-1)])
    bevel.width=2.
    bevel.default_color=Color("847181")
    root.add_child(bevel)

func advance(cam,t,stage):
    clock=t
    chapel.position.x=cam*.16
    sky.position.x=cam*.901
    echo.position.x=cam*.57
    far.position.x=cam*.21
    close.position.x=cam*.061
    fog.position.x=cam
    cover.position.x=-cam*.233
    tints.position.x=cam
    var heat=smoothstep(2050.,3290.,cam)
    bright=move_toward(bright,1. if stage==3 else 0.,.009)
    for mat in [fog.material,dusk]:
        mat.set_shader_parameter("amber",heat)
        mat.set_shader_parameter("lifted",bright)
    fog.material.set_shader_parameter("pulse",t)
    fog.material.set_shader_parameter("scroll",cam*.00032)
    for s in flags:s.material.set_shader_parameter("t",t)
    for l in pendants:l.rotation=.034*sin(t*1.9+l.position.x)
    for b in bells:b.rotation=.035*sin(t*1.27+b.position.x)
    bell.rotation=(.09+bright*.16)*sin(t*1.6)
    for f in flames:
        var amount=1.+.067*sin(t*11.9+f[3])+.03*sin(f[3]*1.9+t*20.)
        f[0].energy=amount*f[4]
        f[1].modulate.a=amount*.32
        f[2].modulate.a=amount*1.15
    # The local landing light follows the first actual gate state/run-up;
    # it never creates a floor, or replaces the altar's existing response.
    fork_glass.modulate.a=move_toward(fork_glass.modulate.a,.44 if stage>0 else 0.,.020)
    fork_lamp.energy=fork_glass.modulate.a*.76
    pick.modulate.a=.33 if picked else 1.
    emissive.visible=not picked
    upper_glass.modulate.a=move_toward(upper_glass.modulate.a,.53 if picked else .0,.036)
    upper_lamp.energy=upper_glass.modulate.a
    for i in relay.size():
        var unit=relay[i]
        var open=stage>i
        var desired=Color(1.,.74,.37,.53) if open else Color(.55,.71,.85,.17)
        unit[1].modulate=unit[1].modulate.lerp(desired,.084)
        unit[2].color=Color(desired,1.)
        unit[2].energy=unit[1].modulate.a
        unit[0].self_modulate=Color(.92,.78,.63) if open else Color(.65,.62,.69)
    for l in lights:l.enabled=glow_on and absf(l.position.x-cam-640.)<1060.


func toll(remaining,stage):
    for i in posts.size():
        var post0=posts[i]
        post0.position.y=move_toward(post0.position.y,-580. if stage>i else 0.,12.)
        post0.visible=post0.position.y> -570.
    if remaining>0:
        chime_age+=1
        var u=minf(1.,remaining/30.)
        bell.rotation+=u*.145*sin(.071*chime_age)

