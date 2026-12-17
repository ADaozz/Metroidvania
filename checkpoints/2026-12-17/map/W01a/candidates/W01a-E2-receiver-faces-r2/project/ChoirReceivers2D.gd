extends "res://ChapelGate2D.gd"
## Two distinguishable load receivers made from existing smaller source atoms.
## Art only. It is driven by real Ledger assignments; cannot transfer weight,
## set an ending, change a gate or stand in for reportable rendered evidence.
var shafts:Dictionary={}
var receiver_mounts:Dictionary={}
var bodies:Array=[]
var cords:Array=[]
var original:Array=[]
var receiver_lamps:Array=[]
var current_slots=PackedInt32Array()
var state_end=""
var base_floor=0.
var base_span=0.
var where_weight:Array=[]
var last_owned_materials:Array=[]
const RECEIVERS=[[],[.294,.347],[.646,.699]]
const SET_TINT=[Color(.70,.70,.64),Color(.82,.75,.64),Color(.65,.73,.74)]
func build(parent:Node2D,id:String,r,portals:Array,rad:Texture2D)->void:
    super.build(parent,id,r,portals,rad)
    proof["explicit_slots_fed_from_ledger_only"]=true
    proof["real_path_unchanged_slot_overlay"]=true
    proof["target_room_art_verified"]=false
func commissioned(id:String,band:String,box:Rect2,shade:Color)->Sprite2D:
    last_owned_materials.append([id,band,box.position.x,box.position.y,box.size.x,box.size.y])
    return place(id,band,box,shade)
func compose(id:String,r,portals:Array)->void:
    assert(id=="N05")
    base_floor=r.floor;base_span=r.span
    for i in range(4):
        var row=r.things.filter(func(piece):return piece.get("dynamic","")=="weight_"+str(i))
        assert(row.size()==1)
        original.append(row[0].r)
    var hub=r.span*.49
    # Mechanical tie between old ritual seat and the two reused building
    # frames. Load-bearing visuals sit in front of the old fallback originals.
    var tie=Rect2(r.span*.193,base_floor-432.,r.span*.616,83.)
    commissioned("choir-beam","structure",tie,Color(.79,.76,.68))
    var role_pairs=[
        [1,r.span*.21,r.span*.39,Color("fed9a7"),Color(.80,.74,.65),"Public western iron frame"],
        [2,r.span*.61,r.span*.80,Color("c6deeb"),Color(.68,.75,.76),"Old bedrock eastern seat"]
    ]
    for row in role_pairs:
        var key:int=row[0]
        var lt:float=row[1]
        var rt:float=row[2]
        var cast:Color=row[4]
        var top=base_floor-339.
        receiver_mounts[key]=[lt,rt,top]
        var up=Rect2(lt-24.,base_floor-392.,55.,392.)
        var down=Rect2(rt-28.,base_floor-369.,58.,369.)
        if key==1:
            commissioned("rail-post","structure",up,cast)
            commissioned("rail-post","structure",down,cast*Color(.97,.97,.95))
        else:
            commissioned("choir-pier","structure",up,cast)
            commissioned("choir-pier","structure",down,cast)
        commissioned("lead-hoist","structure",Rect2(lt-16.,top-35.,rt-lt+30.,86.),cast)
        for u in [lt+7.,rt+1.]:
            attach_block(Rect2(u-9.,base_floor-189.,18.,189.))
            contact_stamp(Vector2(u,base_floor+3.),60.,18.,.62)
        shafts[key]=[]
        for ratio in RECEIVERS[key]:
            var x=r.span*ratio
            var lock=commissioned("door-latch","structure",Rect2(x-20.,top-11.,40.,27.),cast)
            lock.name="Mechanical seat "+str(key)+" arm "+str(shafts[key].size())
            shafts[key].append(lock)
        var lamp_x=rt+19. if key==1 else lt-26.
        var head=Vector2(lamp_x,base_floor-212.)
        var lumens=.61 if key==1 else .53
        scene_lantern(head-Vector2(26.,0.),34.,63.,lumens,str(row[5])+" nearby player-plane lamp",true)
        var inherited=fixtures[-2][0] as PointLight2D
        inherited.color=row[3]
        receiver_lamps.append([key,inherited,lumens])
    for i in range(4):
        var at:Rect2=original[i]
        var tail=commissioned("door-latch","wall",Rect2(at.get_center().x-12.,base_floor-260.,24.,17.),Color(.59,.64,.63))
        tail.name="Original load channel "+str(i)+" empty when disengaged"

func mounted_weight(i:int,seat:int,rank:int)->void:
    var source:Rect2=original[i]
    var x=source.get_center().x
    var foot=source.position
    var origin=Vector2(x,base_floor-254.)
    if seat!=0:
        x=base_span*float(RECEIVERS[seat][rank])
        foot=Vector2(x-source.size.x*.5,base_floor-240.)
        origin=Vector2(x,float(receiver_mounts[seat][2])+4.)
    var body=place("choir-weight","structure",Rect2(foot,source.size),SET_TINT[seat])
    body.name="Actual bundle "+str(i+1)+" held by seat "+str(seat)
    var hook=Vector2(x,foot.y+6.)
    var line=material_rope(origin,hook,4.,SET_TINT[seat])
    line.name="Independent receiver cable for bundle "+str(i+1)
    bodies.append(body);cords.append(line)
    where_weight.append({"bundle":i,"seat":seat,"socket":rank,"hang_world":[foot.x,foot.y],"wire_start":[origin.x,origin.y],"wire_end":[hook.x,hook.y],"body_pixel_x":body.position.x,"body_pixel_y":body.position.y})
func bind_slots(real:PackedInt32Array)->void:
    if real.size()!=4:return
    for i in range(4):
        if int(real[i])<0 or int(real[i])>2:return
    var counts=[real.count(0),real.count(1),real.count(2)]
    if counts[1]>2 or counts[2]>2:return
    if real==current_slots:return
    current_slots=real.duplicate()
    for old in bodies+cords:
        sprites.erase(old)
        old.queue_free()
    bodies.clear();cords.clear();where_weight.clear()
    var next=[0,0,0]
    for i in range(4):
        var dock:int=real[i]
        mounted_weight(i,dock,next[dock])
        next[dock]+=1
    for seat in [1,2]:
        for ix in range(2):
            var latch=shafts[seat][ix]
            latch.self_modulate=SET_TINT[seat] if ix<counts[seat] else Color(.52,.55,.51)
    proof["slots_visual_bound"]=Array(real)
    proof["actual_fit_by_bearing_receivers"]=where_weight.duplicate(true)
    proof["center_seats_visibly_clear"]=counts[0]==0
    proof["two_receivers_occupancy"]=counts
    proof["receiver_mount_coordinates"]=receiver_mounts.duplicate(true)
    proof["registered_local_parts"]=last_owned_materials
func sync_outcome(ending:String)->void:
    state_end=ending
    proof["real_ending_shown"]=state_end
func local(on:bool,wx:float)->void:
    super.local(on,wx)
    for item in receiver_lamps:
        var gain:float=1.
        if state_end=="E2" and current_slots.size()==4 and current_slots.count(item[0])==2:gain=1.17
        elif state_end=="E3":gain=.54
        item[1].energy=item[2]*gain if on else 0.
    proof["physical_rack_lamp_energies"]=receiver_lamps.map(func(x):return [x[0],x[1].energy])

