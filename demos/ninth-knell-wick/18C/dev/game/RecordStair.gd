extends Node2D
## J02 side aisle -> existing scaffold / late seal -> K02 underside.
const MOUTH:=5986.
const SILL:=6231.
const END:=6534.
const TOP:=556.
const BOTTOM:=699.
const BOLT:=6196.
const SIDE_NEAR:=6373.
const SIDE_FAR:=6784.
const FAR_STOP:=6894.
const BACK_CLAMP:=6560.
const SIDE_FLOOR:=817.
# Actual upper aperture x5958..6064; keep the east edge behind the
# solid outer jamb unused. West bypass is the visible slab lip and first tread.
const MOUTH_USE:=Vector2(5968.,6022.)
const WEST_TREAD_USE:=Vector2(6347.,6396.)
var entering_slope:=false
var mouth_ready:=false
var entry_runout:=SIDE_NEAR-15.
var leg:=0  # 0 main track, 1 active lowered service bypass
var side_from_far:=false
var side_committed:=false
var far_bank:=false
var latch_open:=false
var latch_value:=0.
var latch_reject:=0
var far_seen:=false
var short_cross:=0
var latch_iron:Node2D
var latch_pin:Node2D
var bypass_shell:Node2D
var far_floor:Node2D
var active:=false
var cleared:=false
var reached:=false
var came_back:=false
var shift:=0.
var gate:Node2D
var topway:Node2D
var lower:Node2D
var floor_face:Node2D
var foundation:Node2D
var guide:Light2D
var cut=ShaderMaterial.new()

func group(tag:String,z:int)->Node2D:
    var n=Node2D.new()
    n.name=tag
    n.z_index=z
    add_child(n)
    return n

func level(x:float)->float:
    if leg==1:
        var d:=minf(x-SIDE_NEAR,SIDE_FAR-x)
        return lerpf(BOTTOM,SIDE_FLOOR,clampf(d/147.,0.,1.))
    return lerpf(TOP,BOTTOM,clampf((x-MOUTH)/(SILL-MOUTH),0.,1.))

func cut_deck(root, allow_mouth:bool):
    if cut.shader==null:
        cut.shader=preload("res://shaders/stair_cut.gdshader")
    for z in root.get_children():
        if z is Sprite2D:
            if not allow_mouth:
                var side_cut=cut.duplicate()
                side_cut.set_shader_parameter("cut_mouth",false)
                z.material=side_cut
            else:z.material=cut

func make(g):
    topway=group("J02砖砌侧阶入口",7)
    for x in [MOUTH-43.,MOUTH+43.]:
        g.set_piece("arch_shaft",topway,x,TOP,Vector2(.21,.61),Color("77707e"),1)
        g.set_piece("arch_base",topway,x,TOP,.17,Color("a3938b"),1)
    g.set_piece("arch_vault",topway,MOUTH,TOP-97.,Vector2(.52,.47),Color("92909c"),1)
    var shaft=group("阶口常在的侧壁及竖井", -8)
    g.masonry_plane(shaft,[Vector2(5958.,550.),Vector2(6065.,550.),Vector2(6065.,820.),Vector2(5958.,820.)],Color("5d5362"),0)
    g.masonry_plane(shaft,[Vector2(5958.,552.),Vector2(5971.,564.),Vector2(5971.,791.),Vector2(5958.,812.)],Color("928393"),1)
    g.masonry_plane(shaft,[Vector2(6065.,551.),Vector2(6050.,568.),Vector2(6050.,803.),Vector2(6065.,819.)],Color("736372"),1)
    var slotwall=group("阶口后退的结构面及主路后桥",1)
    g.masonry_plane(slotwall,[Vector2(5958.,TOP-41.),Vector2(6065.,TOP-41.),Vector2(6065.,TOP+26.),Vector2(5958.,TOP+26.)],Color("4c4955"),0)
    g.masonry_plane(slotwall,[Vector2(5960.,TOP-15.),Vector2(6065.,TOP-15.),Vector2(6065.,TOP-5.),Vector2(5960.,TOP-5.)],Color("877a84"),1)
    # Roof and both thick faces of the opening, matching the actual stair angle.
    g.masonry_plane(topway,[Vector2(5958.,TOP-3.),Vector2(5981.,TOP-3.),Vector2(5996.,TOP+11.),Vector2(5958.,TOP+15.)],Color("b0a0a6"),1)
    g.masonry_plane(topway,[Vector2(6064.,TOP-4.),Vector2(6086.,TOP-4.),Vector2(6086.,TOP+29.),Vector2(6071.,TOP+37.),Vector2(6064.,TOP+15.)],Color("938592"),1)
    for i in 4:
        var t:=Vector2(MOUTH+9.+i*13.,TOP+4.+i*7.)
        g.masonry_plane(slotwall,[t,t+Vector2(17.,0.),t+Vector2(17.,7.),t+Vector2(0.,7.)],Color("9b8b94"),2)
    g.set_piece("sill",topway,MOUTH,TOP-2.,Vector2(.34,.19),Color("958d9b"),1)
    g.iron(topway,Vector2(MOUTH-18,TOP-24),Vector2(MOUTH+29,TOP-2),7.)
    g.set_piece("lantern",topway,MOUTH-49.,TOP-59.,.26,Color("a79177"),2)
    g.shine(topway,Vector2(MOUTH-47,TOP-67),Color("ebbf90"),45.,.25)
    foundation=group("连续地下基础和两道砖拱",-15)
    g.masonry_plane(foundation,[Vector2(4950.,699.),Vector2(7720.,699.),Vector2(7720.,1020.),Vector2(4950.,1020.)],Color("635a66"),0)
    # Wall under the upper deck has its own top/bottom and a continuous local UV.
    g.masonry_plane(foundation,[Vector2(5840.,579.),Vector2(6620.,579.),Vector2(6620.,755.),Vector2(5840.,755.)],Color("696473"),0)
    lower=group("J04脚手斜阶与K02账阶底座",-6)
    floor_face=group("穿过脚手的实体踏面与承重板",3)
    guide=g.lamp(Vector2(6302.,632.),147.,Color("d5b69d"),0.,2|8|16|32,40.)
    g.masonry_plane(lower,[Vector2(5990.,598.),Vector2(6260.,593.),Vector2(6505.,593.),Vector2(6505.,BOTTOM),Vector2(6176.,BOTTOM+18.)],Color("595462"),0)
    g.masonry_plane(lower,[Vector2(6260.,593.),Vector2(6505.,593.),Vector2(6481.,570.),Vector2(6260.,570.)],Color("797180"),1)
    for i in 9:
        var x:=MOUTH+float(i)*((SILL-MOUTH)/9.)
        var nx:=MOUTH+float(i+1)*((SILL-MOUTH)/9.)
        var y:=level(x)
        var ny:=level(nx)
        g.masonry_plane(floor_face,[Vector2(x,y),Vector2(nx,ny),Vector2(nx,ny+19.),Vector2(x,y+19.)],Color("96909b"),0)
        g.iron(floor_face,Vector2(x,y+1.),Vector2(nx,ny+1.),3.)
        g.masonry_plane(floor_face,[Vector2(x,y+3.),Vector2(nx,ny+3.),Vector2(nx,ny+18.),Vector2(x,y+18.)],Color("746471"),1)
        g.iron(lower,Vector2(x,y-29.),Vector2(nx,ny-29.),5.)
        if i in [1,5,8]:
            g.iron(lower,Vector2(x,y-42.),Vector2(x,y+21.),7.)
            g.masonry_plane(lower,[Vector2(x-7.,y+15.),Vector2(x+8.,y+15.),Vector2(x+8.,748.),Vector2(x-7.,748.)],Color("94868b"),2)
            g.set_piece("arch_base",lower,x,749.,.12,Color("9e8e92"),3)
    g.masonry_plane(floor_face,[Vector2(SILL,BOTTOM),Vector2(END+15.,BOTTOM),Vector2(END+15.,772),Vector2(SILL,772)],Color("9a8d95"),0)
    g.set_piece("terr_paving",floor_face,(SILL+END)*.5,BOTTOM,Vector2(.55,.54),Color("ac9ca0"),1,Vector2(.5,0.))
    g.iron(floor_face,Vector2(SILL,BOTTOM+2.),Vector2(END,BOTTOM+2.),3.)
    for x in [SILL+20.,END-21.]:
        g.set_piece("arch_shaft",lower,x,BOTTOM,Vector2(.34,.51),Color("847780"),3)
        g.set_piece("arch_base",lower,x,BOTTOM,.22,Color("988984"),4)
    g.set_piece("arch_niche",lower,6460.,BOTTOM-21.,Vector2(.43,.50),Color("857782"),1)
    g.set_piece("terr_ledge",lower,6454.,BOTTOM-44.,Vector2(.27,.24),Color("988683"),4)
    # Same ring-and-fork outline as the upper desk, here physically fixed
    # to the stair base rather than taken as another key.
    var fixed_mark=group("与判桌同形的固定墓号",4)
    fixed_mark.position=Vector2(6439.,BOTTOM-69.)
    g.masonry_plane(fixed_mark,[Vector2(-24.,-17.),Vector2(24.,-17.),Vector2(25.,24.),Vector2(-25.,24.)],Color("bdb09c"),-1)
    g.set_piece("arch_ring",fixed_mark,0.,11.,.067,Color("ceb198"),0)
    g.iron(fixed_mark,Vector2(-10,1),Vector2.ZERO,3.)
    g.iron(fixed_mark,Vector2.ZERO,Vector2(10,1),3.)
    g.iron(fixed_mark,Vector2.ZERO,Vector2(0,10),3.)
    g.set_piece("lantern",lower,6487.,BOTTOM-66.,.30,Color("a78b7e"),3)
    g.shine(fixed_mark,Vector2(-5.,-3.),Color("deb997"),42.,.34)
    var side=group("K02有基础的实端墙",8)
    # Account stair cul-de-sac: front face begins at the hit line, with
    # an inside return into the bay. It is not an unmarked invisible limit.
    # A true stone opening onto K02. Lintel and plinth stay fixed on both
    # landings; the movable grille is the obstruction, not a fake rock door.
    g.masonry_plane(side,[Vector2(END-12.,557.),Vector2(END+51.,557.),Vector2(END+51.,584.),Vector2(END-12.,584.)],Color("8d7e8a"),1)
    g.masonry_plane(side,[Vector2(END-13.,699.),Vector2(END+51.,699.),Vector2(END+51.,724.),Vector2(END-13.,724.)],Color("8d808d"),1)
    g.set_piece("arch_shaft",side,END+19.,595.,Vector2(.30,.31),Color("827481"),2)
    g.set_piece("arch_base",side,END+19.,600.,.16,Color("847681"),2)
    latch_iron=group("账阶单向栓护栅",9)
    for y in [588.,613.,638.,663.,688.]:
        g.iron(latch_iron,Vector2(END+5,y),Vector2(END+24,y-7.),9.)
    g.iron(latch_iron,Vector2(END+4.,584.),Vector2(END+4.,698.),8.)
    g.iron(latch_iron,Vector2(END+24.,579.),Vector2(END+24.,691.),8.)
    # Lock the grille by its heel in a service recess under the deck lip.
    # Keep the whole socket below shoe height; the west shows a capped
    # housing, the east has the one pull ring and the actual withdrawal gap.
    var receiver=group("门柱盲槽与东面可维护的抽栓槽",11)
    receiver.position=Vector2(END+18.,718.)
    g.masonry_plane(receiver,[Vector2(-30,-17),Vector2(20,-17),Vector2(23,14),Vector2(-30,14)],Color("a895a0"),1)
    g.masonry_plane(receiver,[Vector2(-27,-14),Vector2(-8,-11),Vector2(-8,10),Vector2(-27,12)],Color("756574"),3)
    g.iron(receiver,Vector2(-8,-13),Vector2(-8,12),5.)
    var pocket=Polygon2D.new()
    pocket.polygon=PackedVector2Array([Vector2(-8,-7),Vector2(19,-7),Vector2(19,7),Vector2(-8,7)])
    pocket.color=Color("211c2b")
    pocket.z_index=4
    receiver.add_child(pocket)
    g.iron(receiver,Vector2(-7,-9),Vector2(18,-9),3.)
    g.iron(receiver,Vector2(-7,9),Vector2(18,9),3.)
    g.iron(receiver,Vector2(22,9),Vector2(93,9),5.)
    g.iron(receiver,Vector2(22,-9),Vector2(93,-9),5.)
    for x in [33.,65.,91.]:
        g.set_piece("arch_base",receiver,x,12.,.061,Color("a99892"),2)
    # The anchor rises from the socket to the moving lower grille shoe.
    g.iron(latch_iron,Vector2(END+15.,683.),Vector2(END+15.,709.),8.)
    latch_pin=group("K02东面拔出的整根实栓",12)
    latch_pin.position=Vector2(END+25.,718.)
    var tongue=Polygon2D.new()
    tongue.polygon=PackedVector2Array([Vector2(-11,-5),Vector2(19,-5),Vector2(19,5),Vector2(-11,5)])
    tongue.color=Color("9d8183")
    latch_pin.add_child(tongue)
    g.iron(latch_pin,Vector2(17,0),Vector2(77,0),7.)
    g.set_piece("arch_ring",latch_pin,78.,1.,.085,Color("cdb698"),3)
    g.shine(receiver,Vector2(37.,-4.),Color("c7a283"),27.,.22)
    bypass_shell=group("下层检修道及两端踏线",5)
    far_floor=group("账阶东接面与限端墙脚",5)
    for face in [
        [Vector2(SIDE_NEAR,699.),Vector2(SIDE_NEAR+147.,SIDE_FLOOR)],
        [Vector2(SIDE_NEAR+147.,SIDE_FLOOR),Vector2(SIDE_FAR-147.,SIDE_FLOOR)],
        [Vector2(SIDE_FAR-147.,SIDE_FLOOR),Vector2(SIDE_FAR,699.)]]:
        var v:Vector2=face[0]
        var w:Vector2=face[1]
        g.masonry_plane(bypass_shell,[v,w,w+Vector2(0,18),v+Vector2(0,18)],Color("a48f9d"),2)
        g.iron(bypass_shell,v+Vector2(0,2),w+Vector2(0,2),4.)
        g.iron(bypass_shell,v-Vector2(0,29),w-Vector2(0,29),5.)
    # The standing structure never toggles with traversal. Existing y699
    # walkway stays above; the two recessed mouths lead under its abutment.
    g.masonry_plane(bypass_shell,[Vector2(SIDE_NEAR,712.),Vector2(6656.,713.),Vector2(SIDE_FAR+31,697.),Vector2(SIDE_FAR+31,888.),Vector2(SIDE_NEAR,888.)],Color("5e545f"),-2)
    g.masonry_plane(bypass_shell,[Vector2(6394.,857.),Vector2(6761.,857.),Vector2(6761.,890.),Vector2(6394.,890.)],Color("887987"),-1)
    for xx:float in [6428.,6489.,6590.,6692.,6750.]:
        var dep:=minf(xx-SIDE_NEAR,SIDE_FAR-xx)
        var yy:=lerpf(BOTTOM,SIDE_FLOOR,clampf(dep/147.,0.,1.))
        g.masonry_plane(bypass_shell,[Vector2(xx-8.,yy+13.),Vector2(xx+8.,yy+13.),Vector2(xx+10.,857.),Vector2(xx-10.,857.)],Color("776a79"),-1)
        g.set_piece("arch_base",bypass_shell,xx,859.,.142,Color("a29190"),0)
    for pair in [[SIDE_NEAR,1.],[SIDE_FAR,-1.]]:
        var x:float=pair[0]
        var v:float=pair[1]
        var u=Vector2(x,BOTTOM)
        g.masonry_plane(bypass_shell,[u+Vector2(-21.*v,0),u+Vector2(8.*v,0),u+Vector2(34.*v,27),u+Vector2(8.*v,29)],Color("a49aa6"),2)
        g.masonry_plane(bypass_shell,[u+Vector2(9.*v,-28),u+Vector2(31.*v,-13),u+Vector2(49.*v,16),u+Vector2(33.*v,16)],Color("776777"),1)
        g.set_piece("arch_base",bypass_shell,x-18.*v,BOTTOM+10.,.16,Color("988994"),3)
    g.masonry_plane(far_floor,[Vector2(END,699.),Vector2(FAR_STOP,699.),Vector2(FAR_STOP,727.),Vector2(END,727.)],Color("a0929f"),0)
    g.masonry_plane(far_floor,[Vector2(END+30,584.),Vector2(FAR_STOP,584.),Vector2(FAR_STOP,699.),Vector2(END+30,699.)],Color("5d5262"),-2)
    g.masonry_plane(far_floor,[Vector2(FAR_STOP,558.),Vector2(FAR_STOP+60,558.),Vector2(FAR_STOP+60,780.),Vector2(FAR_STOP,780.)],Color("857683"),2)
    g.set_piece("arch_shaft",far_floor,FAR_STOP+8,699.,Vector2(.29,.45),Color("9e8c96"),3)
    g.set_piece("sill",far_floor,SIDE_FAR,695.,Vector2(.25,.54),Color("ac9ba3"),1)
    for pt:Vector2 in [Vector2(SIDE_NEAR+16.,690.),Vector2(SIDE_FAR,685.)]:
        g.set_piece("lantern",far_floor,pt.x,pt.y-10.,.25,Color("988687"),3)
        g.shine(far_floor,pt,Color("d9b39c"),39.,.24)
    gate=group("夹在原脚手中的可移废封",7)
    for y in [-79.,-59.,-39.,-21.]:
        g.iron(gate,Vector2(SILL-5,level(SILL)+y),Vector2(SILL+14,level(SILL)+y-11.),12.)
    g.iron(gate,Vector2(SILL-8,level(SILL)-93.),Vector2(SILL-8,level(SILL)),7.)
    g.iron(gate,Vector2(SILL+15,level(SILL)-95.),Vector2(SILL+15,level(SILL)),7.)
    g.iron(gate,Vector2(BOLT-4,level(BOLT)-43.),Vector2(SILL+14,level(SILL)-61.),8.)
    g.set_piece("arch_ring",gate,BOLT,level(BOLT)-42.,.12,Color("b39883"),4)
    reset_visit()

func press(world,seat)->bool:
    var p:Vector2=world.hero.position
    if not active:
        if not seat.entered or not on_deck(world,p,TOP) or not within(p.x,MOUTH_USE):return false
        active=true
        entering_slope=p.x>MOUTH+7.
        mouth_ready=p.x>=MOUTH+5.
        world.event("archive_stair_enter",p)
        return true
    if leg==0 and not mouth_ready and within(p.x,MOUTH_USE) and on_deck(world,p,TOP):
        active=false
        entering_slope=false
        world.event("archive_stair_entry_cancel",p)
        return true
    if leg==1 and not side_committed and absf(p.y-BOTTOM)<7.:
        leg=0
        world.event("archive_bypass_entry_cancel",p)
        return true
    if cleared and leg==0 and absf(p.y-BOTTOM)<7.:
        if not far_bank and shift>=.95 and on_deck(world,p,BOTTOM) and within(p.x,WEST_TREAD_USE):
            # Do not clamp an accepted west shoulder position into the lane.
            # The extra bound is only a receding entry contact on the flat lip.
            entry_runout=minf(p.x,SIDE_NEAR-15.)
            leg=1
            side_committed=false
            side_from_far=false
            world.event("archive_bypass_near_enter",p)
            return true
        if far_bank and absf(p.x-SIDE_FAR)<15.:
            entry_runout=SIDE_NEAR-15.
            leg=1
            side_committed=false
            side_from_far=true
            world.event("archive_bypass_far_enter",p)
            return true
        if not latch_open and far_bank and p.x>=BACK_CLAMP and p.x<END+100.:
            latch_open=true
            world.sfx("locket",.68,-6.)
            world.event("archive_k02_pull_inner_pin",p)
            return true
        if not latch_open and not far_bank and p.x>END-36. and p.x<=END and latch_reject==0:
            latch_reject=18
            world.event("archive_k02_outer_stop",p)
            return true
    if not cleared and absf(p.x-BOLT)<26. and absf(p.y-level(p.x))<7.:
        cleared=true
        world.sfx("locket",.74,-6.)
        world.event("archive_seal_shift",p)
        return true
    return false

func within(x:float,span:Vector2)->bool:
    return x>=span.x and x<=span.y

func on_deck(world,p:Vector2,y:float)->bool:
    return absf(world.ground-y)<1. and world.d.state!="air" and absf(p.y-y)<=7.

func ground_at(x:float,previous:float)->float:
    var actual=level(x)
    if not entering_slope:return actual
    var eased=move_toward(previous,actual,4.5)
    if absf(eased-actual)<.01:entering_slope=false
    return eased

func bounds()->Vector2:
    if leg==1:return Vector2(entry_runout,SIDE_FAR+15.)
    if shift<.95:return Vector2(MOUTH-18.,SILL-19.)
    if latch_value>=.95:return Vector2(MOUTH-18.,FAR_STOP)
    return Vector2(BACK_CLAMP,FAR_STOP) if far_bank else Vector2(MOUTH-18.,END)

func walk(world,p:Vector2):
    if leg==1:
        if p.x>=SIDE_NEAR-15.:entry_runout=SIDE_NEAR-15.
        side_committed=side_committed or absf(p.x-(SIDE_FAR if side_from_far else SIDE_NEAR))>24.
        var looking_far:bool=world.d.facing>0
        var at_end:bool=looking_far and p.x>=SIDE_FAR or not looking_far and p.x<=SIDE_NEAR
        if side_committed and at_end and absf(p.y-BOTTOM)<7.:
            leg=0
            far_bank=looking_far
            if looking_far and not side_from_far:
                far_seen=true
                world.event("archive_k02_bypass_arrive",p)
            elif not looking_far and side_from_far:
                world.event("archive_bypass_return_near",p)
        return
    if latch_value>=.95:
        if far_bank and p.x<END-3.:
            far_bank=false
            short_cross+=1
            world.event("archive_shortcut_west_cross",p)
        elif not far_bank and p.x>BACK_CLAMP+3.:
            far_bank=true
            short_cross+=1
            world.event("archive_shortcut_east_cross",p)
    if p.x>=6438. and not reached:
        reached=true
        world.event("archive_base_reached",p)
    if p.x>=MOUTH+5. or p.x<world.hero.position.x-.05 and p.x<=MOUTH-17.:
        mouth_ready=true
    if mouth_ready and p.x<=MOUTH-10. and p.x<world.hero.position.x-.05 and world.d.facing<0 and absf(p.y-TOP)<7.:
        active=false
        if reached and not came_back:
            came_back=true
            world.event("archive_return_desk",p)

func step():
    shift=move_toward(shift,1. if cleared else 0.,.045)
    gate.position.y=-88.*smoothstep(0.,1.,shift)
    latch_value=move_toward(latch_value,1. if latch_open else 0.,.047)
    latch_reject=maxi(0,latch_reject-1)
    latch_iron.visible=active
    latch_pin.visible=active
    latch_iron.position.y=-109.*smoothstep(.54,.93,latch_value)
    latch_pin.position.x=END+25.+34.*smoothstep(0.,.30,latch_value)
    bypass_shell.visible=active
    far_floor.visible=active

    lower.visible=active
    cut.set_shader_parameter("cross_section",active)
    floor_face.visible=active
    foundation.visible=active
    guide.energy=0.53 if active else 0.
    gate.visible=active
    get_node("与判桌同形的固定墓号").visible=active
    get_node("K02有基础的实端墙").visible=active
    topway.visible=not active

func reset_visit():
    active=false
    cleared=false
    reached=false
    came_back=false
    shift=0.
    entering_slope=false
    mouth_ready=false
    entry_runout=SIDE_NEAR-15.
    leg=0
    side_from_far=false
    side_committed=false
    far_bank=false
    latch_open=false
    latch_value=0.
    latch_reject=0
    far_seen=false
    short_cross=0
    step()
