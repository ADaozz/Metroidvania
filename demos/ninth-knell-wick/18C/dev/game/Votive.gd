extends Node2D
const TYPE=preload("res://Votive.otf")
const GOLD=Color("e9c38a")
const IVORY=Color("fff2d4")
const INK=Color("170f20")
const SHELL=Color("8d6d58")
const TEAL=Color("85e1d8")
var world
var touch=false
var btns=[[Vector2(83,630),"left","←"],[Vector2(211,630),"right","→"],[Vector2(948,633),"dash","冲"],[Vector2(1042,550),"counter","反"],[Vector2(1144,638),"slash","斩"],[Vector2(1220,532),"jump","跃"]]

func _ready():
    touch=DisplayServer.is_touchscreen_available()

func button(pos):
    if world.ending>72:return "restart"
    for entry in btns:
        if entry[0].distance_to(pos)<62.:return entry[1]
    return ""

func txt(s,at,size=16,c=IVORY,center=false):
    if center:at.x-=TYPE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
    draw_string_outline(TYPE,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,.75*c.a))
    draw_string(TYPE,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func rhomb(p,l,c):
    draw_colored_polygon(PackedVector2Array([p+Vector2(0,-l),p+Vector2(l*.65,0),p+Vector2(0,l),p+Vector2(-l*.65,0)]),c)

func sigil(p,r):
    for side in [-1.,1.]:
        var end=p+Vector2(r*side,0)
        draw_line(p+Vector2(side*8.,0),end,Color(GOLD,.59),1.3)
        rhomb(end,2.5,GOLD)
        rhomb(p+Vector2(side*13.,0),3.,GOLD)
    rhomb(p,7.,GOLD)
    rhomb(p,4.,INK)

func status():
    var o=Vector2(61,56)
    for r in [30.,25.]:
        draw_arc(o,r,0.,TAU,64,SHELL,2.,true)
    draw_circle(o,26.,INK)
    for i in 12:
        var unit=Vector2.from_angle(TAU*i/12.)
        draw_line(o+unit*24.,o+unit*(33. if i%3==0 else 27.),GOLD,1.,true)
    rhomb(o,18.,GOLD)
    rhomb(o,14.,Color("451329"))
    rhomb(o,8.,Color("f2856a"))
    for i in 7:
        var x=94.+i*25.
        var q=PackedVector2Array([Vector2(x+5,42),Vector2(x+29,42),Vector2(x+23,54),Vector2(x-1,54)])
        draw_colored_polygon(q,Color("af3552") if i<world.soul else INK)
        draw_line(q[0],q[1],GOLD,1.5)
        if i<world.soul:draw_line(q[0]+Vector2(1,2),q[1]+Vector2(-2,2),Color("ec8e73"),2.)
        draw_line(q[2],q[3],SHELL,1.5)
        draw_line(q[3],q[0],INK,1.)
    for i in 2:
        var y=62.+i*6.
        var size0=119. if i==0 else 83.
        var u=1.-(world.cd/71. if i==0 else world.dash_cd/40.)
        draw_line(Vector2(95,y),Vector2(95+size0,y),INK,5.)
        draw_line(Vector2(95,y),Vector2(95+size0*u,y),TEAL if i==0 else GOLD,2.)
    for i in 3:
        var p=Vector2(228+i*16,66)
        rhomb(p,7.,INK)
        rhomb(p,5.,GOLD if world.stage>i else SHELL)
        if world.stage<=i:rhomb(p,3.1,INK)

func skeleton():
    var root_on_screen=world.hero.get_global_transform_with_canvas().origin
    var box=Rect2(996. if root_on_screen.x<640. else 25.,102,259,211)
    draw_rect(box,Color(.03,.033,.073,.91))
    draw_rect(box,Color(GOLD,.61),false,1.)
    var sk=world.puppet
    var p=world.d
    var center=box.get_center()+Vector2(-13.*p.facing,16)
    var map=func(q):return center+(q-Vector2(90,80))*Vector2(p.facing,1.)*.69
    var base=map.call(Vector2(90,160))
    draw_line(base-Vector2(96,0),base+Vector2(96,0),Color(SHELL,.7))
    for bone in sk.JOINTS:
        var k=bone[0]
        var parent=bone[1]
        if parent=="" or k.begins_with("Cuff") or k.begins_with("Knee"):continue
        var v=map.call(sk.solved[k].origin)
        var u=map.call(sk.solved[parent].origin)
        var tone=Color("e69577") if k.ends_with("A") else TEAL if k.ends_with("B") else Color("a58aad") if k[-1].is_valid_int() else IVORY
        draw_line(u,v,tone,1.7,true)
        draw_circle(v,2.,tone)
    var skull=map.call(sk.solved.Face.origin)
    draw_circle(skull,7.6,Color(IVORY,.19))
    draw_arc(skull,7.6,0,TAU,24,IVORY,1.3,true)
    if sk.blade.pistol.visible:
        draw_line(map.call(sk.blade.gunhand),map.call(sk.blade.emitter),GOLD,3.,true)
    if sk.blade.armed:draw_line(map.call(sk.blade.gauge),map.call(sk.blade.tip),GOLD,2.,true)
    draw_line(map.call(sk.blade.mouth),map.call(sk.blade.case_end),SHELL,1.7)
    txt("C01   /   "+p.state.to_upper(),box.position+Vector2(11,18),12,GOLD)
    txt("F%04d"%world.ticks,box.end-Vector2(53,11),12,IVORY)

func _draw():
    if not world:return
    var old=world.ticks
    status()
    if world.inset:skeleton()
    if world.toll>0:
        txt("回 响",Vector2(44,119),16,GOLD)
        draw_line(Vector2(95,113),Vector2(95+157.*minf(1.,world.toll/85.),113),GOLD,2.,true)
    if old<114:
        var a=1.-smoothstep(63.,114.,old)
        txt("白  堂    ·    残  火  长  廊",Vector2(640,91),25,Color(IVORY,a),true)
        txt("T H E    N I N T H    K N E L L",Vector2(640,115),13,Color(GOLD,a),true)
    if "quiethud" not in world.demo.script0 and not world.quiet_hud:
        if world.stage==0 and not touch:
            txt("A/D 移动    CTRL 慢走    Q 收放兵器    SPACE 跳跃    J 连斩    I 格挡    K 火器反击    L 冲步    R 重开",Vector2(640,674),17,IVORY,true)
        elif world.stage==1 and world.hero.position.x<2065 and not world.nave.picked:
            txt("高处有余火，地面可通行",Vector2(640,655),17,IVORY,true)
        elif world.stage==1 and not touch:
            txt("红光    跳跃躲开          暖光    K 反击",Vector2(640,655),17,IVORY,true)
    if world.stage==2 and world.keeper[2].phase!="vigil":
        var f=world.keeper[2]
        var y=634 if not touch else 110
        txt("守 钟 者     /     "+("终 祭" if f.enraged else "送 葬"),Vector2(640,y),19,GOLD,true)
        var bar=Vector2(367,y+20)
        draw_line(bar,bar+Vector2(546,0),INK,11)
        draw_line(bar,bar+Vector2(546.*f.delayed/f.maxhp,0),GOLD,7)
        draw_line(bar,bar+Vector2(546.*f.hp/f.maxhp,0),Color("a93853"),6)
        for q in [0.,.5,1.]:rhomb(bar+Vector2(546.*q,0),7.,GOLD)
    if touch:
        for b in btns:
            draw_circle(b[0],38.,Color(INK,.58))
            draw_arc(b[0],38.,0.,TAU,40,Color(GOLD,.76),1.5,true)
            txt(b[2],b[0]+Vector2(0,9),25,IVORY,true)
    if world.stage==3 and not world.ward.warm:
        var x0:float=world.ward.VALVE if world.ward.visited else world.ward.WEST
        if absf(world.hero.position.x-x0)<46.:
            txt("E",Vector2(640,620),17,GOLD,true)
    if not world.audit and not world.quiet_hud and not touch:
        if world.refuge.near(world):
            txt("V  记灯" if world.refuge.glow==0 else "灯已记",Vector2(640,601),17,GOLD,true)
            if world.refuge.failed:txt("未记灯",Vector2(640,577),16,IVORY,true)
        if world.refuge.stored>=0 and not world.fatal and world.stage==0 and world.hero.position.x<=385.:
            txt("C  回钟    R  重开",Vector2(640,625),17,GOLD,true)
    var entering_ward=world.won and world.hero.position.x>=4105.
    if (world.ending>45 and not world.ward.visited and not entering_ward) or world.pause0:
        draw_rect(Rect2(0,0,1280,720),Color(INK,.31))
        sigil(Vector2(640,237),135)
        txt("第 九 声 钟" if world.won else "余 火 已 熄" if world.fatal else "P A U S E",Vector2(640,305),45,IVORY,true)
        txt("REKINDLED" if world.won else "THE VIGIL ENDS" if world.fatal else "ESC    继续",Vector2(640,342),20,GOLD,true)
        if not world.pause0:txt("R    重来" if not touch else "点按重来",Vector2(640,392),17,IVORY,true)
        if world.fatal and world.refuge.stored>=0 and not touch:txt("C  回钟",Vector2(640,425),17,GOLD,true)

