extends Node2D
const F=preload("res://BearingGate.tscn")
const GRIT=preload("res://Structure.gd")
const CIVIC=preload("res://CivicTransport.gd")
const HAVEN=preload("res://RefugeCommons.gd")
const REGIONS=preload("res://RegionFrontage.gd")
var w
var b
var portal_choices:Array=[]
var colliders:Array=[]
var marks:Array=[]
var reserved:Array=[]
var walkways=[]
var props={"P01":[["scout",.31],["railhead",.61]],"H02":[["shelter",.54]],"N02":[["nave",.35]],"J03":[["rescue",.54]],"X02":[["warden",.58]]}
var lever
var load_rail
var moving_sills=[]
var winch
var drive
var attached=false
var gate_style="framed"
var tip
func begin(p):
    w=p
    b=GRIT.new().structure_set(w.current,w.zone(),w.completed,w.spec.nodes[w.zone()])
    for r in b.coll:solid(r)
    for polygon in b.slopes:
        var structure=AnimatableBody2D.new();structure.collision_layer=2;structure.collision_mask=0
        structure.sync_to_physics=true
        var hull=CollisionPolygon2D.new();hull.polygon=polygon
        structure.add_child(hull);add_child(structure);colliders.append(structure);moving_sills.append(structure)
    var z0=Rect2(-50.,-900.,40.,1800.)
    var z1=Rect2(b.span+10.,-900.,40.,1800.)
    solid(z0,16);solid(z1,16)
    assembly()
    return b
func solid(r:Rect2,layer:int=2,one_way:bool=false) -> StaticBody2D:
    var body=StaticBody2D.new();body.collision_layer=layer;body.collision_mask=0;body.position=r.get_center()
    var sh=CollisionShape2D.new();var g=RectangleShape2D.new();g.size=r.size;sh.shape=g
    sh.one_way_collision=one_way
    body.add_child(sh);add_child(body);colliders.append(body)
    return body
func node_pos(data)->Vector3:
    var key=str(data)
    var z=w.spec.nodes[w.zone(key)]
    var local_h=0.15*float(key.right(1)) if key.right(1).is_valid_int() else 0.
    return Vector3(z.x,z.y,z.z+local_h)
func shape_gate(t:String,pos:Vector2,high:bool,closed:bool,target:String):
    var x=pos.x;var y=pos.y
    var mat= "iron" if t=="rail" else "bedrock" if t=="root" else "oak" if t=="shed" else b.context[1]

    if w.current=="N02":
        nave_access(pos,target)
    elif w.current=="P01":
        CIVIC.platform_gate(b,pos,target)
    elif w.current=="P02":
        CIVIC.registry_gate(b,pos,target)
    elif w.current=="H01":
        HAVEN.yard_portal(b,pos,target)
    elif w.current=="H02":
        HAVEN.ward_portal(b,pos,target)
    elif w.current=="H03":
        REGIONS.airing_gate(b,pos,target)
    elif w.current=="G01":
        REGIONS.minster_gate(b,pos,target)
    elif w.current=="W01":
        REGIONS.lead_gate(b,pos,target)
    elif t=="rail":
        b.part("canopy",x-40.,y-129.,83.,29.,-.98,.45,mat)
        b.part("column",x-42.,y-123.,15.,123.,-.89,.39,mat)
        b.part("column",x+28.,y-123.,14.,125.,-.89,.39,mat)
        b.light(x+41.,y-85.,.3,182.,Color("ffcfaa"),.49,"freight signal","marker")
    elif t=="root":
        b.part("ridge",x-40.,y-118.,38.,118.,-.84,.71,mat)
        b.part("ridge",x+18.,y-112.,34.,115.,-.82,.68,mat)
    elif t=="shed":
        b.part("column",x-44.,y-105.,19.,105.,-.96,.37,mat)
        b.part("brace",x-44.,y-123.,90.,26.,-.84,.39,mat)
        b.part("column",x+33.,y-106.,18.,106.,-.91,.37,mat)
    else:
        b.arch(x-52.,y-141.,104.,145.,-.96,mat,15.)
    if high:
        var rr=Rect2(x-52.,y,104.,17.)
        b.part("ledge",rr.position.x,rr.position.y,rr.size.x,rr.size.y,0.,1.35,mat)
        b.part("buttress",x-30.,y+16.,49.,b.floor-y-14.,-.39,.91,mat)
        solid(rr,2,true)
        var ax=x-71. if x>b.span*.5 else x+45.
        var ay=y+(b.floor-y)*.50
        solid(Rect2(ax-23.,ay,65.,18.),2,true)
        b.part("ledge",ax-23.,ay,65.,18.,-.2,1.2,mat)
    if closed:
        for i in range(4): b.part("wire",x-27.+i*17.,y-94.,3.5,87.,-.18,.06,"iron",{"dynamic":"shutter_"+str(x)+"_"+str(i)})
        b.part("beam",x-30.,y-62.,60.,9.,-.2,.15,"iron")
func assembly():
    var me=w.current
    var gm=w.zone()
    var q=w.available_rooms()
    var own=node_pos(me)
    var far_left=0;var far_right=0
    var mode=str(b.layout)
    gate_style="rail" if mode in ["train","railcrypt"] else "root" if mode in ["root","garden"] else "shed" if mode in ["shelter","glasshouse","foundry","machine"] else "framed"
    var all_known={"P01": [.31,.61],"H02":[.56],"N05":[.28,.51,.74],"X02":[.66],"J03":[.56],"F02":[.50],"A02":[.54],"B02":[.635],"V02":[.54],"S02":[.54]}
    for a in w.A.get(me,[]):reserved.append(Vector2(b.span*float(all_known.get(me,[.53])[0]),b.floor))
    if me=="N05":
        for i in range(3):marks.append({"at":Vector2(b.span*[.28,.51,.74][i],b.floor),"flag":["E1","E2","E3"][i],"kind":"choice"})
    if me=="F02":
        for i in range(3):marks.append({"at":Vector2(b.span*[.50,.34,.66][i],b.floor-(93. if i==0 else 0.)),"flag":str(i),"kind":"load"})
    if me=="P01":
        marks.append({"at":Vector2(b.span*.33,b.floor),"flag":"prologue","kind":"look"})
    if me=="A01":
        marks.append({"at":Vector2(b.span*.476,b.floor),"flag":"ash_intake","kind":"ash_intake"})
    if me=="P02":
        marks.append({"at":Vector2(674.,b.floor),"flag":"named_dead_list","kind":"registry_trace"})
    if me in ["OW1","OE1","OT1","OK1"]:
        marks.append({"at":Vector2(b.span*.58,b.floor),"flag":me,"kind":"trace"})
    for a in w.A.get(me,[]):marks.append({"at":reserved[0],"flag":a,"kind":"work"})
    for a in q:
        var other=node_pos(a.b)
        var dx=other.x-own.x
        if absf(dx)<.1:dx=signf(float(str(a.b).right(1))-float(str(a.a).right(1))) if a.m=="inside" else signf(other.y-own.y)
        if me=="B02" and a.b=="B01":dx=1.
        if me=="B01" and a.b=="B02":dx=-1.
        if absf(dx)<.1:dx=-1. if far_left<=far_right else 1.
        var salt=far_left if dx<0. else far_right
        var mx:float=(82.+212.*salt) if dx<0. else (b.span-82.-212.*salt)
        if dx<0:far_left+=1
        else:far_right+=1
        var high:bool=other.z>own.z+.50 and (a.m=="across" or gm in ["U","T","J","F"])
        var above=96. if high else 0.
        mx=clampf(mx,72.,b.span-72.)
        var loc=Vector2(mx,b.floor-above)
        # The K/F/B cut exposes gaps, so keep floor device feet on verified supporting runs.
        if me in b.SPLIT and mx>b.span*.505 and mx<b.span*.51+129.:
            loc.x=b.span*.51+156. if dx>0. else b.span*.505-50.
        var good=w.allowed(a)
        shape_gate(gate_style,loc,high,not good,str(a.b))
        var obj=F.instantiate();obj.position=loc;obj.configure(gate_style,salt==0,a)
        add_child(obj);obj.seek_open(good)
        portal_choices.append({ "link":a,"at":loc,"node":obj,"axis":int(signf(dx)),"high":high })
    if me in ["F01","A02","A03","V02","N05","F02"]:
        engine_tracks()
func engine_tracks():
    var m=AnimatableBody2D.new();add_child(m)
    var shape=CollisionShape2D.new();var rr=RectangleShape2D.new()
    rr.size=Vector2(102.,20.)
    shape.shape=rr
    shape.one_way_collision=true
    m.add_child(shape)
    # The learned cut persists in the actual saved physics body, not merely
    # a moved chain sprite. Recreating A02 cannot silently lower the landing.
    # This does not add or change any automatic player carrying rule.
    var height=b.floor-88. if w.current=="A02" and w.have("a") else b.floor+83.
    m.position=Vector2(b.span*.54,height)
    m.collision_layer=2;m.collision_mask=0
    m.sync_to_physics=true
    load_rail=m
    b.part("ledge",m.position.x-51.,m.position.y-10.,102.,20.,0.,1.4,"iron",{"dynamic":"rise_sill"})
func run_lift():
    if not is_instance_valid(load_rail):return
    var t=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    t.tween_property(load_rail,"position:y",b.floor-88.,.68)
func entry_near(last:String,key:String)->Vector2:
    for a in portal_choices:
        if a.link.b==last and a.link.id==key:
            return a.at-Vector2(float(a.axis)*49.,4.)
    return Vector2(b.span*.19,b.floor-6.)
func item(p:Vector2,mode:String)->Dictionary:
    var choices=[]
    if mode=="use":
        for u in portal_choices:
            var dist=absf(u.at.x-p.x)+1.5*absf(u.at.y-p.y)
            if dist<100.:choices.append([dist,{"kind":"door","item":u}])
    for u in marks:
        var dist=absf(u.at.x-p.x)+1.5*absf(u.at.y-p.y)
        if dist<94. and (u.kind!="load" or mode=="carry"):
            choices.append([dist+(-8. if u.kind!="door" else 0.),{"kind":u.kind,"item":u}])
    choices.sort_custom(func(a,c):return a[0]<c[0])
    return {} if choices.is_empty() else choices[0][1]

func nave_access(loc:Vector2,target:String):
    var x=loc.x;var y=loc.y
    match target:
        "N01":
            # The west entry is the left side aisle; reveal a continuous
            # stone threshold into the adjoining interval, not a small arch prop.
            b.part("canopy",x-119.,y-263.,154.,78.,-2.27,1.18,"ashlar",{"color":Color(.65,.65,.69)})
            b.part("column",x-23.,y-191.,33.,190.,-2.05,.93,"ashlar",{"color":Color(.55,.58,.65)})
            b.part("ledge",x-118.,y-5.,178.,14.,-.2,1.24,"slate")
        "N03":
            # The north wing aligns to the rear choir-gallery platform.
            b.part("column",x-59.,y-178.,44.,178.,-1.6,1.17,"ashlar",{"color":Color(.72,.70,.66)})
            b.part("wall",x+56.,y-293.,71.,297.,-1.60,1.02,"ashlar",{"color":Color(.54,.54,.58)})
            b.part("beam",x-75.,y-185.,187.,37.,-1.58,1.08,"ashlar",{"color":Color(.68,.66,.64)})
            b.part("balcony",x-102.,y-210.,221.,21.,-1.14,.73,"oak")
        "N04":
            # Corridor is below the ritual floor. Its curb and handrail are
            # structural left-right anchors, with a short hood instead of another nested arch.
            b.part("ledge",x-37.,y-26.,87.,23.,-.72,1.28,"ashlar",{"color":Color(.59,.61,.68)})
            b.part("rake",x-64.,y-85.,31.,85.,-.57,.55,"ashlar",{"color":Color(.66,.68,.74)})
            b.part("balcony",x-75.,y-67.,x*.041,24.,-.19,.17,"iron",{"color":Color(.53,.49,.45)})
        "N05":
            b.part("beam",x-75.,y-54.,129.,10.,-.81,.43,"oak")
            b.part("column",x+45.,y-64.,17.,67.,-.59,.48,"ashlar",{"color":Color(.74,.71,.68)})
            b.part("ledge",x-60.,y-14.,117.,15.,-.61,.61,"slate")

func collapse_support():
    for body in moving_sills:
        var t=create_tween()
        t.tween_property(body,"position:y",122.,.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        t.tween_callback(func():body.set_deferred("collision_layer",0))

