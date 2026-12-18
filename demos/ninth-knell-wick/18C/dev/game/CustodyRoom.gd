extends Node2D
const END:=7160.
const NEAR:=6745.
const FAR:=7035.
const HOLD:=6900.
const DOCK:=5506.
var entered:=false
var route:=0
var lift:=0.
var freight_x:=HOLD
var cargo_received:=false
var docked:=false
var return_seen:=false
var pallet:Node2D
var sitter=preload("res://CustodyResponse.gd").new()
var line:Line2D
var near_arm:Node2D
var far_arm:Node2D
var slot:Node2D
var dock_lamp:Sprite2D
var dock_cast:PointLight2D
var transfer_strip:Line2D

func layer(order:int)->Node2D:
    var n=Node2D.new()
    n.z_index=order
    add_child(n)
    return n

func track_height(x:float)->float:
    return lerpf(352.,287.,smoothstep(5630.,5770.,x))

func make(g):
    var back=layer(-38)
    for x in [6600.,6838.,7076.,7314.,7552.,7790.,8028.]:
        g.set_piece("arch_wall",back,x,556.,Vector2(.91,1.76),Color("6d6471"))
    var floor0=layer(-24)
    for x in [7776.,8352.]:
        g.set_piece("terr_floor",floor0,x,559.,1.,Color("968898"),0,Vector2(.5,0.))
        g.set_piece("terr_paving",floor0,x,543.,1.,Color("e3ced4"),1,Vector2(.5,0.))
        g.set_piece("arch_vault",floor0,x,651.,Vector2(2.,1.68),Color("645665"),-1,Vector2(.5,0.))
    var structure=layer(0)
    g.set_piece("arch_vault",structure,6532.,452.,Vector2(.74,.95),Color("857582"),-1)
    for x in [6480.,6590.,6670.,6872.,6980.,7139.]:
        g.post(structure,x,556.,354.,.42,Color("8d7c83"))
        g.set_piece("arch_base",structure,x,555.,Vector2(.35,.38),Color("9b877f"),2)
    var end_wall=layer(2)
    g.masonry_plane(end_wall,[Vector2(7190,-100),Vector2(8050,-100),Vector2(8050,740),Vector2(7190,740)],Color("675b63"),0)
    g.masonry_plane(end_wall,[Vector2(7190,-100),Vector2(7254,-100),Vector2(7254,528),Vector2(7190,555)],Color("8b7c77"),1)
    for x in [7243.,7440.,7690.]:
        g.set_piece("arch_niche",end_wall,x,545.,Vector2(.62,1.05),Color("7f7074"),0)
    g.set_piece("arch_base",end_wall,7200.,555.,Vector2(.49,.49),Color("9b8a81"),2)
    var bridge=layer(4)
    var rail=PackedVector2Array()
    for x in [5490.,5630.,5690.,5750.,5810.,6000.,6260.,6490.,6750.,6900.,7000.]:
        rail.append(Vector2(x,track_height(x)))
    for i in rail.size()-1:g.iron(bridge,rail[i],rail[i+1],11.)
    for x in [5506.,5680.,5870.,6072.,6260.,6490.,6690.,6872.,6980.]:
        var y=track_height(x)
        g.iron(bridge,Vector2(x,y-40),Vector2(x,y+8),8.)
        g.set_piece("arch_base",bridge,x,y+11.,.10,Color("aa9581"),1)
    var branch=PackedVector2Array([Vector2(5180,480),Vector2(5220,480),Vector2(5280,471),
        Vector2(5471,471),Vector2(5506,494)])
    for i in branch.size()-1:g.iron(bridge,branch[i],branch[i+1],8.)
    transfer_strip=Line2D.new()
    transfer_strip.points=branch
    transfer_strip.width=2.5
    bridge.add_child(transfer_strip)
    g.set_piece("lantern",bridge,5540.,478.,.34,Color("b89b80"),2)
    dock_lamp=g.shine(bridge,Vector2(5539.,455.),Color("edbe88"),64.,.16)
    dock_cast=g.lamp(Vector2(5538.,454.),90.,Color("edbe88"),0.,2|8|16|32,52.)
    g.set_piece("terr_ledge",bridge,5506.,549.,Vector2(.30,.25),Color("b9a58e"),2)
    slot=layer(5)
    g.set_piece("arch_niche",slot,6594.,488.,Vector2(.24,.39),Color("827368"))
    g.iron(slot,Vector2(6490,458),Vector2(6594,453),9.)
    g.iron(slot,Vector2(6594,454),Vector2(6670,417),4.)
    for pair in [[NEAR,false],[FAR,true]]:
        var x:float=pair[0]
        var n=Node2D.new()
        n.position=Vector2(x+17.,407.)
        slot.add_child(n)
        g.iron(slot,Vector2(x,359),Vector2(x,548),7.)
        g.iron(slot,Vector2(x,411),n.position,8.)
        g.iron(n,Vector2.ZERO,Vector2(20.,-24.),8.)
        g.set_piece("arch_base",n,20.,-12.,.10,Color("bd9b79"),2)
        if pair[1]:far_arm=n
        else:near_arm=n
    pallet=layer(6)
    g.set_piece("terr_ledge",pallet,0.,4.,Vector2(.51,.22),Color("c3ab90"),1)
    g.iron(pallet,Vector2(-46,-9),Vector2(46,-9),9.)
    for x in [-46.,46.]:
        g.set_piece("arch_base",pallet,x,-3.,.11,Color("b49a80"),2)
        g.set_piece("arch_ring",pallet,x*.68,7.,.067,Color("877c74"),2)
    g.iron(pallet,Vector2(-46,-3),Vector2(-46,-71),6.)
    g.iron(pallet,Vector2(46,-3),Vector2(46,-71),6.)
    g.iron(pallet,Vector2(-46,-71),Vector2(0,-112),5.)
    g.iron(pallet,Vector2(46,-71),Vector2(0,-112),5.)
    sitter.position=Vector2(-35,-92)
    sitter.setup()
    pallet.add_child(sitter)
    line=Line2D.new()
    line.width=4.0
    line.default_color=Color("a29283")
    bridge.add_child(line)
    reset_visit()

func press(world)->bool:
    var p:Vector2=world.hero.position
    if route!=0 or absf(p.y-556.)>7.:return false
    if absf(p.x-NEAR)<33.:route=1
    elif absf(p.x-FAR)<31.:route=2
    else:return false
    world.sfx("locket",.71,-5.)
    world.event("custody_touch_main" if route==1 else "custody_touch_bearing",p)
    return true

func step(world,seat,verdict):
    visible=verdict.visible
    var p:Vector2=world.hero.position
    if p.x>6540. and not entered:
        entered=true
        world.event("custody_enter",p)
    if verdict.cycle>=168 and not cargo_received:
        cargo_received=true
        world.event("custody_receipt_seen",Vector2(6594.,455.))
    if route>0:
        var old=lift
        lift=move_toward(lift,1.,1./80.)
        if old<1. and lift==1.:
            world.event("custody_on_aux_rail",Vector2(freight_x,530.))
        if lift==1.:
            if p.x<=freight_x+180. and p.x>=freight_x-335.:
                freight_x=move_toward(freight_x,DOCK,3.5)
        if not docked and freight_x==DOCK:
            docked=true
            world.event("custody_at_warm_dock",Vector2(DOCK,530.))
    var top=track_height(freight_x)
    pallet.position=Vector2(freight_x,lerpf(455.,550.,smoothstep(0.,1.,lift)))
    line.points=PackedVector2Array([Vector2(freight_x,top),pallet.position-Vector2(0,111)])
    near_arm.rotation=.58*lift if route==1 else 0.
    far_arm.rotation=-.53*lift if route==2 else 0.
    sitter.respond(world.ticks,p.x-freight_x,lift>=1.,docked and seat.get_parent().warm,route==0)
    dock_lamp.modulate.a=move_toward(dock_lamp.modulate.a,.84 if docked and seat.get_parent().warm else .14,.041)
    dock_cast.energy=dock_lamp.modulate.a*.56 if visible else 0.
    transfer_strip.default_color=Color("b58458") if docked and seat.get_parent().warm else Color("62504c")
    if docked and not return_seen and absf(p.x-DOCK)<72.:
        return_seen=true
        world.event("custody_warm_revisit",p)

func reset_visit():
    entered=false
    route=0
    if sitter.ink!=null:sitter.reset_visit()
    lift=0.
    freight_x=HOLD
    cargo_received=false
    docked=false
    return_seen=false
