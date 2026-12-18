extends Node2D
## A reversible inspection of the same token before and after an extra clasp.
## No progression flag, grant, teleports, or save changes.
const READ:=5753.
const PRESS:=6130.
const END:=7160.
var stair=preload("res://RecordStair.gd").new()
var custody=preload("res://CustodyRoom.gd").new()
const STAMP_X:=6072.
const CLASP_X:=6252.
const INK_T:=29
const CLASP_T:=88
var opened:=false
var cycle:=0
var progress:=0.
var observed:=false
var entered:=false
var returned:=false
var token:Node2D
var source_mark:Node2D
var crown:Node2D
var clamp_weight:Node2D
var old_stamp:Node2D
var new_stamp:Node2D
var handle:Node2D
var gate_glow:Sprite2D

func layer(order:int)->Node2D:
    var n=Node2D.new()
    n.z_index=order
    add_child(n)
    return n

func mark(g,root,at:Vector2,tone:Color):
    var n=Node2D.new()
    root.add_child(n)
    n.position=at
    g.set_piece("arch_ring",n,0.,11.,.067,tone,0)
    g.iron(n,Vector2(-10,1),Vector2.ZERO,3.)
    g.iron(n,Vector2.ZERO,Vector2(10,1),3.)
    g.iron(n,Vector2.ZERO,Vector2(0,10),3.)
    return n

func make(g):
    var back=layer(-38)
    for x in [5980.,6225.,6470.,6720.,6960.,7200.,7440.]:
        g.set_piece("arch_wall",back,x,556.,Vector2(.91,1.75),Color("6b6372"))
    var lane=layer(-24)
    for x in [6624.,7200.]:
        g.set_piece("terr_floor",lane,x,559.,1.,Color("968898"),0,Vector2(.5,0.))
        g.set_piece("terr_paving",lane,x,543.,1.,Color("e3ced4"),1,Vector2(.5,0.))
        g.set_piece("arch_vault",lane,x,651.,Vector2(2.,1.68),Color("645665"),-1,Vector2(.5,0.))
    stair.cut_deck(lane,true)
    var structure=layer(0)
    for x in [5870.,6072.,6260.]:
        g.post(structure,x,556.,334.,.48,Color("847583"))
        g.set_piece("arch_base",structure,x,556.,Vector2(.37,.39),Color("9b8490"),2)
    # Shared arch spring at J01/J02; no cap across the walking opening.
    g.set_piece("arch_vault",structure,5870.,474.,Vector2(.72,.92),Color("7c6f81"),-1)
    g.set_piece("sill",structure,5870.,547.,Vector2(.46,.17),Color("9f8d84"),1)
    var far=layer(3)
    # The former sample cap becomes the planned cargo transfer wall edge.
    # Passage below the arch is genuinely open as soon as the old ward opens.
    g.post(far,6513.,556,301.,.30,Color("8e7c83"))
    g.set_piece("arch_base",far,6513.,555.,Vector2(.28,.33),Color("96877e"),2)
    var mount=layer(5)
    # The bracketed receipt rail is above the footway and goes through a narrow
    # cargo aperture, not a walkable door or a newly minted shortcut.
    var rail=[Vector2(5752,432),Vector2(5865,423),Vector2(5950,413),Vector2(6100,413),Vector2(6310,413),Vector2(6436,429),Vector2(6528,458)]
    for j in rail.size()-1:
        g.iron(mount,rail[j],rail[j+1],13.)
        var strap=Line2D.new()
        strap.points=PackedVector2Array([rail[j],rail[j+1]])
        strap.width=3.
        strap.default_color=Color("8a7161")
        mount.add_child(strap)
    for p in [rail[1],rail[2],rail[4],rail[5]]:
        g.iron(mount,p+Vector2(0,-54),p+Vector2(0,16),5.)
        g.set_piece("arch_base",mount,p.x,p.y+18.,.095,Color("a18b79"),1)
    g.set_piece("arch_niche",far,6513.,501.,Vector2(.21,.37),Color("5b4a54"),2)
    g.iron(mount,Vector2(6503,431),Vector2(6503,472),9.)
    gate_glow=g.shine(mount,Vector2(6497,461),Color("eeb980"),43.,.07)
    # The copy stays on its small reading rest by the folio, not over the rail.
    # Same geometry, same actual size, same ink as the mark transferred to the plate.
    g.iron(mount,Vector2(5755.,480.),Vector2(5785.,466.),4.)
    var copy_sheet=Polygon2D.new()
    copy_sheet.polygon=PackedVector2Array([Vector2(5781,445),Vector2(5809,449),
        Vector2(5809,477),Vector2(5781,474)])
    copy_sheet.color=Color("c29a69")
    mount.add_child(copy_sheet)
    source_mark=mark(g,copy_sheet,Vector2(5795,449),Color("4f342c"))
    source_mark.z_index=3
    source_mark.visible=false
    var table=layer(5)
    # A single tabletop with connected bearings, offset into the rear aisle.
    g.masonry_plane(table,[Vector2(6162,478),Vector2(6250,478),Vector2(6270,466),Vector2(6181,466)],Color("b29a82"),1)
    g.masonry_plane(table,[Vector2(6162,478),Vector2(6250,478),Vector2(6250,497),Vector2(6162,497)],Color("9c8172"),1)
    g.masonry_plane(table,[Vector2(6250,478),Vector2(6270,466),Vector2(6270,485),Vector2(6250,497)],Color("87736a"),1)
    g.masonry_plane(table,[Vector2(6178,496),Vector2(6239,496),Vector2(6239,555),Vector2(6178,555)],Color("716068"),0)
    for x in [6182.,6237.]:
        g.set_piece("arch_base",table,x,555.,Vector2(.17,.55),Color("ad968a"),2)
    g.set_piece("lantern",table,6334.,478.,.33,Color("bb9780"),2)
    g.shine(table,Vector2(6338,446),Color("ffe1b2"),79.,.29)
    # Both brackets bolt back to different existing piers. The left flat
    # platen transfers ink; the right fork works in the lower plate edge.
    old_stamp=Node2D.new()
    new_stamp=Node2D.new()
    for pair in [[old_stamp,STAMP_X],[new_stamp,CLASP_X]]:
        var n:Node2D=pair[0]
        var x:float=pair[1]
        table.add_child(n)
        n.position=Vector2(x,392.)
        g.iron(table,Vector2(x-32,352),Vector2(x+22,352),11.)
        g.iron(table,Vector2(x+22,352),Vector2(x+22,384),9.)
        g.iron(table,Vector2(x+22,384),Vector2(x+2,384),9.)
        g.iron(n,Vector2(0,-31),Vector2(0,3),8.)
        g.set_piece("arch_base",table,x+22.,362.,.115,Color("a49185"),1)
    var platen=Polygon2D.new()
    platen.polygon=PackedVector2Array([Vector2(-13,1),Vector2(13,1),Vector2(15,8),
        Vector2(12,12),Vector2(-12,12),Vector2(-15,8)])
    platen.color=Color("ad8a69")
    old_stamp.add_child(platen)
    var jaws=Polygon2D.new()
    jaws.polygon=PackedVector2Array([Vector2(-15,0),Vector2(15,0),Vector2(19,20),
        Vector2(11,24),Vector2(9,9),Vector2(-9,9),Vector2(-11,24),Vector2(-19,20)])
    jaws.color=Color("9b705c")
    new_stamp.add_child(jaws)
    handle=Node2D.new()
    table.add_child(handle)
    handle.position=Vector2(PRESS,489)
    g.iron(handle,Vector2.ZERO,Vector2(-22,-25),8.)
    g.set_piece("arch_base",handle,-22.,-19.,.078,Color("bca073"),1)
    token=Node2D.new()
    token.z_index=1
    mount.add_child(token)
    g.iron(token,Vector2(0,-10),Vector2(0,27),6.)
    var plate=Polygon2D.new()
    plate.polygon=PackedVector2Array([Vector2(-14,12),Vector2(13,12),Vector2(16,17),Vector2(16,34),
        Vector2(12,39),Vector2(-13,39),Vector2(-16,35),Vector2(-16,17)])
    plate.color=Color("c29a69")
    token.add_child(plate)
    crown=mark(g,token,Vector2(0,20),Color("4f342c"))
    crown.z_index=3
    crown.visible=false
    clamp_weight=Node2D.new()
    token.add_child(clamp_weight)
    g.iron(clamp_weight,Vector2(-16,31),Vector2(15,31),6.)
    g.iron(clamp_weight,Vector2(15,18),Vector2(15,34),6.)
    for line in clamp_weight.get_children():line.modulate=Color("e6a170")
    clamp_weight.z_index=5
    clamp_weight.visible=false
    add_child(custody)
    custody.make(g)
    add_child(stair)
    stair.make(g)

func press(world,seat)->bool:
    var p:Vector2=world.hero.position
    if stair.press(world,seat):return true
    if absf(p.y-556.)>7.:return false
    if absf(p.x-READ)<35. and seat.witnessed and not opened:
        opened=true
        world.sfx("locket",.86,-7.)
        world.event("verdict_read_copy",p)
        return true
    if absf(p.x-PRESS)<31. and seat.entered and cycle==0:
        cycle=1
        world.sfx("locket",.68,-5.)
        world.event("verdict_compare",p)
        return true
    return custody.press(world)

func step(world,seat):
    visible=seat.visible
    var p:Vector2=world.hero.position
    if seat.entered and p.x>=5900. and not entered:
        entered=true
        world.event("verdict_enter",p)
    if cycle>0:
        cycle=mini(cycle+1,170)
        progress=clampf(float(cycle-1)/145.,0.,1.)
    var x:=6042.
    if cycle<18:x=lerpf(6042.,STAMP_X,smoothstep(0.,18.,cycle))
    elif cycle<=40:x=STAMP_X
    elif cycle<76:x=lerpf(STAMP_X,CLASP_X,smoothstep(40.,76.,cycle))
    elif cycle<=102:x=CLASP_X
    else:x=lerpf(CLASP_X,6490.,smoothstep(102.,146.,cycle))
    # Keep the same rigid carrier and both marks as it crosses into the receiver.
    if cycle>=146:x=lerpf(6490.,6594.,smoothstep(146.,168.,cycle))
    token.position=Vector2(x,413.+44.*smoothstep(6310.,6490.,x)-4.*smoothstep(6490.,6594.,x))
    var a:=smoothstep(18.,27.,cycle)*(1.-smoothstep(31.,40.,cycle))
    var b:=smoothstep(76.,85.,cycle)*(1.-smoothstep(91.,102.,cycle))
    old_stamp.position.y=384.+33.*a
    new_stamp.position.y=382.+35.*b
    crown.visible=cycle>=INK_T
    clamp_weight.visible=cycle>=CLASP_T
    handle.rotation=.39*sin(progress*PI)
    source_mark.visible=opened
    gate_glow.modulate.a=.10+.45*smoothstep(.89,1.,progress)
    if not observed and cycle>=146:
        observed=true
        world.event("verdict_plate_sent",p)
    custody.step(world,seat,self)
    stair.step()
    if observed and entered and not returned and p.x<5800. and p.x>5610.:
        returned=true
        world.event("verdict_return_to_copy",p)

func reset_visit():
    opened=false
    cycle=0
    progress=0.
    observed=false
    entered=false
    returned=false
    custody.reset_visit()
    stair.reset_visit()
