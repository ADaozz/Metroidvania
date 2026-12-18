extends Node2D
## N02 -> N03 route study. No combat profile changes.
const WEST=4258.
const VALVE=4725.
const GATE=4920.
const EAST=5290.
const DOWN=556.
const SERVICE=[4550.,4825.,456.]
var visited=false
var warm=false
var passage=0.
var gallery
var steel:Node2D
var entry_steel:Node2D
var heat_lamps=[]
var heated_lines=[]
var valve_handle:Node2D
var linkage:Node2D
var outside_stop:Node2D
var transmission:Line2D
var reject_age=0
var warm_plate:Node2D
var lens0:Node2D
var lens1:Node2D
var lights=[]
var return_seen=false
var warm_return_armed=false
var seat=preload("res://ShadowSeat.gd").new()

func point_layer(id:String,z:int):
    var n=Node2D.new()
    n.name=id
    n.z_index=z
    add_child(n)
    return n

func make(g):
    gallery=g
    var rear=point_layer("病廊背墙与服务凹口",-40)
    for x in [4468.,4730.,4985.,5240.,5483.,5726.,5969.]:
        g.set_piece("arch_wall",rear,x,DOWN,Vector2(1.07,1.60),Color("786d81"),0)
        g.set_piece("arch_niche",rear,x,DOWN-35.,Vector2(.83,1.05),Color("66576f"),2)
        g.set_piece("arch_vault",rear,x,DOWN+83.,Vector2(.90,1.15),Color("756579"),2)
    for x in [4444.,4668.,4900.,5230.]:g.post(rear,x,DOWN,251.,.42,Color("8e7682"))
    # Put the old straight skyline seam INSIDE the right masonry
    # jamb. The remaining sky aperture has a stone crown, curved
    # spring and a deep returned reveal, not a screen-space wipe.
    var throat=point_layer("钟侧至病廊的实体门洞及返壁",-36)
    g.masonry_plane(throat,[Vector2(4060,-160),Vector2(4440,-160),Vector2(4440,556),
        Vector2(4278,556),Vector2(4278,416),Vector2(4269,365),Vector2(4250,325),
        Vector2(4220,291),Vector2(4189,274),Vector2(4158,285),Vector2(4118,321),
        Vector2(4085,375),Vector2(4060,426)],Color("6b6270"),1)
    g.masonry_plane(throat,[Vector2(4278,556),Vector2(4308,541),Vector2(4308,401),
        Vector2(4299,356),Vector2(4280,319),Vector2(4250,284),Vector2(4220,273),
        Vector2(4189,274),Vector2(4220,291),Vector2(4250,325),Vector2(4269,365),
        Vector2(4278,416)],Color("504b57"),2)
    # Independent rake and stepped skewback courses. The pier below the
    # spring stays intact; only the masonry that corbels over it recedes.
    var face=PackedVector2Array([Vector2(4050,-160),Vector2(4074,-160),
        Vector2(4074,363),Vector2(4060,424),Vector2(4060,556),Vector2(4029,556),
        Vector2(4029,459),Vector2(4037,405),Vector2(4018,331),Vector2(4018,263),
        Vector2(4025,260),Vector2(4025,204),Vector2(4033,201),Vector2(4033,146),
        Vector2(4042,143),Vector2(4042,86),Vector2(4050,83)])
    g.masonry_plane(throat,Array(face),Color("706773"),2)
    var edge=PackedVector2Array([Vector2(4034,-160),Vector2(4034,83),
        Vector2(4024,88),Vector2(4024,144),Vector2(4014,149),Vector2(4014,202),
        Vector2(4005,207),Vector2(4005,260),Vector2(3998,265),Vector2(3998,333),
        Vector2(4017,405),Vector2(4008,466),Vector2(4008,542),Vector2(4029,556),
        Vector2(4029,459),Vector2(4037,405),Vector2(4018,331),Vector2(4018,263),
        Vector2(4025,260),Vector2(4025,204),Vector2(4033,201),Vector2(4033,146),
        Vector2(4042,143),Vector2(4042,86),Vector2(4050,83),Vector2(4050,-160)])
    var reveal=g.masonry_plane(throat,Array(edge),Color("79717b"),3)
    reveal.texture=preload("res://textures/b01_arch_wall/albedo.png")
    var reveal_uv=PackedVector2Array()
    for v in reveal.polygon:
        reveal_uv.append(Vector2(v.x*2.24-v.y*.30,v.y*.88+38.))
    reveal.uv=reveal_uv
    # Soft bounce from open sky on the returned jamb only; preserve old lights.
    var reflected=PackedColorArray()
    for v in reveal.polygon:
        var factor=lerpf(.79,1.0,smoothstep(0.,22.,face[0].x-v.x))
        reflected.append(Color(factor,factor*.98,factor*.95))
    reveal.vertex_colors=reflected
    g.set_piece("arch_capital",throat,4021.,365.,Vector2(.29,.38),Color("7c727c"),4,Vector2(.5,0.))
    g.post(throat,4048.,556.,404.,.36,Color("7a6f7a"))
    g.set_piece("arch_base",throat,4050.,556.,Vector2(.43,.32),Color("807079"),4)
    g.post(throat,4313.,556.,360.,.35,Color("7c707d"))
    g.set_piece("arch_base",throat,4301.,556.,Vector2(.46,.33),Color("7c6a73"),4)
    g.set_piece("sill",throat,4295.,548.,Vector2(.32,.38),Color("79717e"),4)
    var east_return=point_layer("病廊尽头实体回墙",-41)
    # The wall is connected to the bay floor and continues out of frame.
    # A narrow recessed return, then a solid terminal pier, gives the
    # walkable end physical meaning without relying on an invisible stop.
    for x in [5470.,5710.,5950.]:
        g.set_piece("arch_wall",east_return,x,DOWN+7.,Vector2(1.23,1.90),Color("484655"))
    for x in [6048.,6624.]:
        g.set_piece("terr_floor",east_return,x,DOWN+3.,1.,Color("746675"),0,Vector2(.5,0.))
        g.set_piece("terr_paving",east_return,x,DOWN-13.,1.,Color("b2a9b9"),1,Vector2(.5,0.))
    seat.verdict.stair.cut_deck(east_return,true)
    var service=point_layer("靠簧支撑的检修窄廊",1)
    # Draw a floor with real widths matching the landing surface, plus
    # stone supports underneath rather than a floating gameplay block.
    var deck=g.set_piece("terr_gallery",service,(SERVICE[0]+SERVICE[1])*.5,SERVICE[2],
        Vector2((SERVICE[1]-SERVICE[0])/416.,.30),Color("8c7184"),0,Vector2(.5,0.))
    deck.set_meta("walk_y",SERVICE[2])
    for x in [4550.,4690.,4825.]:
        g.set_piece("arch_shaft",service,x,DOWN,Vector2(.21,.45),Color("817080"),0)
    g.iron(service,Vector2(SERVICE[0],SERVICE[2]+3.),Vector2(SERVICE[1],SERVICE[2]+3.),5.)
    var pipe=point_layer("从钟墙进暖架的一根管",3)
    var pts=[Vector2(4128,476),Vector2(4258,476),Vector2(4310,407),Vector2(4544,407),Vector2(4597,380),Vector2(4745,380),Vector2(4810,406),Vector2(4980,406),Vector2(5050,480),Vector2(5180,480)]
    for j in pts.size()-1:
        g.iron(pipe,pts[j],pts[j+1],12.)
        var copper=Line2D.new()
        copper.points=PackedVector2Array([pts[j],pts[j+1]])
        copper.width=5.
        copper.default_color=Color("62504c")
        heated_lines.append(copper)
        pipe.add_child(copper)
    for point in [pts[1],pts[3],pts[5],pts[7],pts[9]]:
        g.set_piece("arch_base",pipe,point.x,point.y+15.,Vector2(.13,.13),Color("86736e"),0)
    var beds=point_layer("架下两处保温工作位",1)
    for x in [5060.,5184.]:
        g.set_piece("terr_ledge",beds,x,512.,Vector2(.29,.34),Color("9f877b"))
        for o in [-38.,38.]:g.set_piece("arch_shaft",beds,x+o,549.,Vector2(.11,.23),Color("8f7880"))
        g.set_piece("arch_screen",beds,x,511.,Vector2(.29,.24),Color("80686c"),1)
        g.set_piece("terr_paving",beds,x,505.,Vector2(.14,.25),Color("b7a497"),3)
        g.iron(beds,Vector2(x,480.),Vector2(x,511.),7.)
    g.set_piece("arch_screen",rear,GATE,DOWN,Vector2(.55,.90),Color("453945"),3)
    entry_steel=point_layer("钟侧架门",8)
    for offset in [-22.,-7.,7.,22.]:
        g.iron(entry_steel,Vector2(4470.+offset,379.),Vector2(4470.+offset,DOWN),8.)
    g.iron(entry_steel,Vector2(4444.,385.),Vector2(4496.,385.),9.)
    g.iron(entry_steel,Vector2(4444.,550.),Vector2(4496.,550.),9.)
    var entry_box=point_layer("钟侧架门上提进入固定门楣",10)
    g.set_piece("arch_wall",entry_box,4470.,345.,Vector2(.19,.27),Color("55505c"))
    g.set_piece("arch_capital",entry_box,4470.,355.,Vector2(.52,.31),Color("6a5764"))
    for x in [4448.,4492.]:g.iron(entry_box,Vector2(x,340.),Vector2(x,552.),4.)
    steel=point_layer("物理服务门",9)
    for offset in [-27.,-16.,0.,16.,27.]:
        g.iron(steel,Vector2(GATE+offset,348.),Vector2(GATE+offset,DOWN),9.)
    g.iron(steel,Vector2(GATE-30.,350.),Vector2(GATE+30.,350.),10.)
    g.iron(steel,Vector2(GATE-30.,552.),Vector2(GATE+30.,552.),10.)
    for x in [GATE-43.,GATE+43.]:
        g.set_piece("arch_shaft",service,x,DOWN,Vector2(.25,1.55),Color("786976"))
    var gate_box=point_layer("铁栅上提的箱座和导轨",10)
    g.set_piece("arch_frame_01",gate_box,GATE,354.,Vector2(.44,.58),Color("55505c"))
    g.set_piece("arch_wall",gate_box,GATE,316.,Vector2(.34,.83),Color("4e4955"))
    g.set_piece("arch_capital",gate_box,GATE,355.,Vector2(.55,.30),Color("6a5764"))
    for x in [GATE-29.,GATE+29.]:
        g.iron(gate_box,Vector2(x,320.),Vector2(x,553.),5.)
    var fittings=point_layer("阀架和接收灯",11)
    var valve_at=Vector2(VALVE,392.)
    g.iron(fittings,valve_at+Vector2(0.,-12.),valve_at+Vector2(0.,26.),12.)
    g.iron(fittings,Vector2(VALVE+12,408),Vector2(VALVE+12,471),5.)
    linkage=Node2D.new()
    linkage.position=Vector2(VALVE+12,482)
    fittings.add_child(linkage)
    g.iron(linkage,Vector2(0,-22),Vector2(0,17),7.)
    g.iron(linkage,Vector2(0,17),Vector2(20,12),6.)
    g.set_piece("arch_base",linkage,22.,18.,.065,Color("b3a38a"),2)
    var read_x:=VALVE+96.
    # Two anchored eyes, an exposed stop bracket and a pin. All move
    # from the same rejected lever scalar, not a guessed HUD cue.
    g.iron(fittings,Vector2(VALVE+12,477),Vector2(read_x,477),5.)
    g.iron(fittings,Vector2(read_x,471),Vector2(read_x,503),10.)
    g.set_piece("arch_base",fittings,read_x,521.,Vector2(.12,.13),Color("927769"),2)
    transmission=Line2D.new()
    transmission.width=3.
    transmission.default_color=Color("a1826c")
    fittings.add_child(transmission)
    outside_stop=Node2D.new()
    outside_stop.position=Vector2(read_x,493.)
    fittings.add_child(outside_stop)
    g.iron(outside_stop,Vector2(-9,-8),Vector2(9,8),5.)
    g.iron(outside_stop,Vector2(-7,7),Vector2(11,7),4.)
    g.set_piece("arch_base",outside_stop,9.,13.,.078,Color("c0a67f"),2)

    g.set_piece("arch_ring",fittings,VALVE,410.,Vector2(.16,.17),Color("a37758"))
    valve_handle=Node2D.new()
    valve_handle.position=valve_at
    fittings.add_child(valve_handle)
    g.iron(valve_handle,Vector2.ZERO,Vector2(25.,-15.),7.)
    g.set_piece("arch_base",valve_handle,26.,-7.,.08,Color("d9ad73"),1)
    warm_plate=g.set_piece("terr_ledge",fittings,5100.,512.,Vector2(.21,.08),Color("83695e"),1)
    for pos in [Vector2(WEST,472),Vector2(VALVE,417),Vector2(5100,486)]:
        g.set_piece("lantern",fittings,pos.x,pos.y,.34,Color("b49b8c"),0)
        var dot=g.shine(fittings,pos+Vector2(0,-16),Color("eeb66e"),37.,.0)
        lights.append(dot)
        heat_lamps.append(g.lamp(pos+Vector2(0,-19),122.,Color("eeb66e"),0.,2|8|16|32,58.))
    lens0=lights[0]
    lens1=lights[2]
    add_child(seat)
    seat.make(g)
    visible=false

func accept(world):
    if world.stage!=3 or world.fatal or absf(world.hero.position.y-world.ground)>7.:return
    var p:Vector2=world.hero.position
    if visited and seat.verdict.stair.active:
        seat.verdict.stair.press(world,seat)
        return
    if visited and seat.press(world,self):return
    if not visited:
        if absf(p.x-WEST)>46.:return
        visited=true
        world.event("ward_entry",p)
    elif not warm and absf(p.x-VALVE)<28. and absf(p.y-SERVICE[2])<10.:
        warm=true
        world.sfx("locket",.82,-5.)
        world.event("ward_bypass",p)
    elif not warm and absf(p.x-VALVE)<28. and p.y>SERVICE[2]+55. and reject_age==0:
        # Accessible linkage moves against its mechanical stop; it
        # cannot rotate the high valve or change the service gate.
        reject_age=17
        world.sfx("locket",.60,-9.)
        world.event("ward_linkage_rejected",p)

func step(world):
    var p:Vector2=world.hero.position
    visible=world.stage==3
    seat.tick(world,self)
    passage=move_toward(passage,1. if warm else 0.,.042)
    steel.position.y=-246.*smoothstep(0.,1.,passage)
    entry_steel.position.y=move_toward(entry_steel.position.y,-215. if visited else 0.,12.)
    valve_handle.rotation=passage*.91
    var press:=0.
    if reject_age>0:
        var u:=1.-float(reject_age)/17.
        press=sin(PI*minf(u*2.1,1.))-.28*maxf(0.,sin(PI*(u-.48)/.52))
        reject_age-=1
    linkage.position.y=482.+6.5*press-3.0*passage
    linkage.rotation=.18*press+.08*passage
    outside_stop.position.y=493.+14.*press-3.*passage
    outside_stop.rotation=.49*press+.06*passage
    transmission.points=PackedVector2Array([Vector2(VALVE+12,linkage.position.y-5.),
        Vector2(VALVE+57,478.+5.*press),Vector2(VALVE+96,outside_stop.position.y-7.)])
    warm_plate.self_modulate=Color("83695e").lerp(Color("c09a73"),passage)
    for line in heated_lines:line.default_color=Color("62504c").lerp(Color("b58458"),passage*.77)
    for i in lights.size():
        var wanted=.10 if not warm else [.48,.28,.80][i]
        if i==0 and not visited:wanted=.28+.07*sin(world.ticks*.07)
        lights[i].modulate.a=move_toward(lights[i].modulate.a,wanted,.038)
        heat_lamps[i].energy=lights[i].modulate.a*.67 if visible else 0.
    if warm and p.x>WEST+55.:warm_return_armed=true
    if warm_return_armed and not return_seen and absf(p.x-WEST)<27. and absf(p.y-DOWN)<3.:
        return_seen=true
        world.event("ward_return",p)

func bound(prev:float)->float:
    if not visited:return 4440.
    if passage<.94 and prev<GATE:return GATE-30.
    return seat.END if seat.travel>=.94 else EAST

func ledges(old:Array)->Array:
    return old if not visited else old+[SERVICE]
