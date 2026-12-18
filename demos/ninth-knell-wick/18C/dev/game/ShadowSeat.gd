extends Node2D
## Optional prototype for N03 -> J01; does not import another J01 scene.
const DOOR:=5320.
const END:=7160.
var verdict=preload("res://VerdictDesk.gd").new()
const HANDLE:=5628.
var unlocked:=false
var entered:=false
var witnessed:=false
var returned:=false
var return_from_east:=false
var travel:=0.
var shutter:=0.
var gate:Node2D
var screen:Node2D
var witness:Sprite2D
var handle:Node2D
var lamp:Sprite2D
var warm_feed:Line2D
var service_ring:Sprite2D
var paper:Node2D
func layer(z:int)->Node2D:
    var n=Node2D.new()
    n.z_index=z
    add_child(n)
    return n

func make(g):
    var wall=layer(-39)
    for x in [5424.,5690.,5920.,6155.,6390.,6625.]:
        g.set_piece("arch_wall",wall,x,559.,Vector2(.91,1.85),Color("615b6a"))
    g.set_piece("arch_niche",wall,5730.,552.,Vector2(.86,1.03),Color("918390"),2)
    g.set_piece("arch_vault",wall,5730.,550.,Vector2(.74,.89),Color("837887"),3)
    # Solid bridge between the old warm bed walk and the archive approach.
    var floor0=layer(0)
    for x in [5470.,5692.]:
        g.set_piece("terr_gallery",floor0,x,559.,Vector2(.64,.69),Color("817582"))
    for x in [5320.,5494.,5815.]:
        g.post(floor0,x,556.,272.,.42,Color("847685"))
    for x in [5330.,5500.,5811.]:
        g.set_piece("arch_base",floor0,x,557.,.30,Color("86737f"))
    # Real end of the walk: x5840 remains the actor limit, the pier starts
    # just beyond its floor clearance. Top paving keys directly into it.
    var basal=layer(-24)
    # Continue the exact Gallery grid/tone; the last original center is 5472.
    g.set_piece("terr_floor",basal,6048.,559.,1.,Color("968898"),0,Vector2(.5,0.))
    g.set_piece("terr_paving",basal,6048.,543.,1.,Color("e3ced4"),1,Vector2(.5,0.))
    g.set_piece("arch_vault",basal,6048.,651.,Vector2(2.,1.68),Color("645665"),-1,Vector2(.5,0.))
    var desk=layer(3)
    g.set_piece("terr_ledge",desk,5753.,488.,Vector2(.32,.30),Color("c4aa85"),4)
    for x in [5718.,5783.]:
        g.set_piece("arch_base",desk,x,549.,Vector2(.16,.25),Color("897974"),4)
    g.set_piece("lantern",desk,5783.,484.,.33,Color("a9907d"),5)
    lamp=g.shine(desk,Vector2(5778.,454.),Color("ecc090"),69.,.19)
    # Local tabletop prop, connected to the reader's hand, not interface text.
    var folio=Polygon2D.new()
    folio.polygon=PackedVector2Array([Vector2(5721,480),Vector2(5756,477),Vector2(5762,483),Vector2(5725,487)])
    folio.color=Color("b8a98a")
    folio.z_index=5
    desk.add_child(folio)
    paper=Node2D.new()
    paper.position=Vector2(5746,481)
    paper.z_index=6
    desk.add_child(paper)
    var sheet=Polygon2D.new()
    sheet.polygon=PackedVector2Array([Vector2.ZERO,Vector2(13,-4),Vector2(15,-1),Vector2(2,4)])
    sheet.color=Color("d8c8a4")
    paper.add_child(sheet)
    witness=Sprite2D.new()
    witness.position=Vector2(5707.,556.)
    witness.z_index=2
    witness.centered=false
    witness.offset=Vector2(-39,-102)
    witness.texture=preload("res://textures/seat_reader.png")
    witness.scale=Vector2.ONE*1.38
    witness.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    desk.add_child(witness)
    gate=layer(6)
    gate.position.x=DOOR
    screen=layer(10)
    screen.position.x=5730.
    for i in range(-24,25,12):
        g.iron(gate,Vector2(i,355.),Vector2(i,554.),7.)
    g.iron(gate,Vector2(-27.,548.),Vector2(27.,548.),10.)
    g.masonry_plane(screen,[Vector2(-40,409),Vector2(40,409),Vector2(40,529),Vector2(-40,529)],Color("776651"),-1)
    for i in range(-38,40,7):
        g.iron(screen,Vector2(i,374.),Vector2(i,526.),7.)
    g.iron(screen,Vector2(-40.,525.),Vector2(40.,525.),12.)
    var rig=layer(8)
    g.set_piece("arch_capital",rig,DOOR,355.,Vector2(.42,.47),Color("796476"))
    g.set_piece("arch_wall",rig,DOOR,354.,Vector2(.36,.92),Color("605b65"))
    for dx in [-32.,32.]:g.iron(rig,Vector2(DOOR+dx,349.),Vector2(DOOR+dx,551.),5.)
    g.set_piece("terr_ledge",rig,5730.,372.,Vector2(.35,.13),Color("91795f"))
    g.set_piece("arch_niche",rig,5730.,367.,Vector2(.40,.61),Color("695b51"),1)
    for dx in [-43.,43.]:g.iron(rig,Vector2(5730+dx,355.),Vector2(5730+dx,542.),4.)
    handle=Node2D.new()
    rig.add_child(handle)
    handle.position=Vector2(HANDLE,480)
    g.iron(rig,Vector2(HANDLE,484),Vector2(HANDLE,553),12.)
    g.iron(handle,Vector2.ZERO,Vector2(19.,-24.),9.)
    g.iron(rig,Vector2(HANDLE,389),Vector2(5690,365),5.)
    g.iron(rig,Vector2(HANDLE,389),Vector2(HANDLE,478),4.)
    var service_post=layer(8)
    # This copper branch bolts to the end of the *existing* warm pipe, then
    # rises behind the ring, away from the hand/sword and shoulder silhouette.
    var feed=PackedVector2Array([Vector2(5180,480),Vector2(5202,480),Vector2(5219,452),
        Vector2(5219,400),Vector2(5270,400),Vector2(5291,380)])
    for i in feed.size()-1:g.iron(service_post,feed[i],feed[i+1],11.)
    warm_feed=Line2D.new()
    warm_feed.points=feed
    warm_feed.width=4.
    service_post.add_child(warm_feed)
    g.set_piece("arch_base",service_post,5184.,489.,.10,Color("927c6e"),1)
    g.set_piece("arch_base",service_post,5222.,417.,.15,Color("95846f"),1)
    verdict.stair.cut_deck(basal,true)
    add_child(verdict)
    verdict.make(g)
    service_ring=g.set_piece("arch_ring",service_post,5225.,431.,.12,Color("bb9e79"),2)

func press(world,ward)->bool:
    var p:Vector2=world.hero.position
    if absf(p.y-556.)>6.:return false
    if absf(p.x-5252.)<42.:
        if ward.warm and not unlocked:
            unlocked=true
            world.sfx("locket",.8,-6.)
            world.event("seat_unlock",p)
        return true
    if absf(p.x-HANDLE)<37. and entered and not witnessed:
        witnessed=true
        world.sfx("locket",.72,-7.)
        world.event("seat_witness_shutter",p)
        return true
    return verdict.press(world,self)

func tick(world,ward):
    visible=ward.visited and world.stage==3
    var p:Vector2=world.hero.position
    travel=move_toward(travel,1. if unlocked else 0.,.042)
    shutter=move_toward(shutter,1. if witnessed else 0.,.046)
    gate.position.y=-237.*smoothstep(0.,1.,travel)
    screen.position.y=-157.*smoothstep(0.,1.,shutter)
    handle.rotation=shutter*.70
    lamp.modulate.a=lerpf(.19,.58,shutter)
    warm_feed.default_color=Color("62504c").lerp(Color("b58458"),ward.passage*.77)
    service_ring.rotation=-.46*travel
    var page_turn:=maxf(0.,sin(world.ticks*.071))*shutter
    paper.rotation=-.53*page_turn*page_turn
    witness.rotation=-.010*sin(world.ticks*.071)*shutter
    if p.x>DOOR+28. and not entered:
        entered=true
        world.event("seat_enter",p)
    verdict.step(world,self)
    if witnessed and p.x>=5200.:return_from_east=true
    if return_from_east and p.x<5200. and not returned:
        returned=true
        world.event("seat_return",p)
