extends RefCounted
## Runtime checks consume the unchanged approved graph. A link is a physical pair
## of named endpoints; stages and actual permissions are not inferred from room art.
const A={
 "A02":["a"],"B02":["b"],"F01":["c"],"J03":["r"],"J04":["k"],
 "K02":["k"],"K03":["m"],"U03":["l"],"P03":["w"],"M03":["w"],
 "L03":["e"],"X02":["x"],"V02":["v"],"S02":["s"]
}
const MILE={
 "a":"绷线断开，副重下沉，返炉踏板抬起。白堂副重门也用这根线。",
 "b":"第三脚才有受力。踏绳后检查对面脚台：屋背和守绳坡由这套铆索相接。",
 "c":"荷束到承点后，空端回轻。受力槽各只能容两束，未准备就会弹回。",
 "r":"露丝仍活着。双面判词用了你自己的猎印。",
 "k":"书记旧闩已移开；账阶和同穴墓床接成可以反走的一条路。",
 "m":"抬起墓坡侧埋门，从葬路可直接返同穴。",
 "l":"高处放下旧窗检修梯；西街窗框能回来。",
 "w":"旧轨旁的西撤路现在通往车站。空担架可以走。",
 "e":"温室后苑通公所，人可以沿南坡撤离。",
 "x":"缄仪者停下加压。石基只保旧堂，后来添建的唱诗层不在原基上。",
 "v":"工匠已准备两道炉承；不以牺牲换取炉火。",
 "s":"东岩旧梁承载两束；新裂隙不应继续挂额外之重。"
}
const OPTIONAL_TRACE={
    "OW1":"旧名字还留在窗背。压条后写着护莼的手法：正面受力，先站稳。",
    "OE1":"票背写着撤离者的名字和同意。避开东坡巡队，沿低路到没有教徽的温室。",
    "OT1":"未悬的钟舌压着工案。运窗缆和旧塔背要分开看：旧堂与后来添的唱诗层不是一座。",
    "OK1":"旧梁只有四个承口。西炉可接两道，东岩可接两道。第三道刻痕标着松裂，不是空座。",
}
const MAP_KEYS=["P","H","W","A","V","G","N","J","U","T","E","B","L","M","K","F","S","X","OW","OE","OT","OK"]
var spec:Dictionary
var sites:Dictionary
var current:String="P01"
var flags:Dictionary={}
var adjacency:Dictionary={}
var edges:Dictionary={}
var completed=""
var slots=PackedInt32Array([0,0,0,0])
var counts=PackedInt32Array([4,0,0])
var end_log:Array=[]
var visits:Array=[]
var seen={}
var first_entry=""
var heard_ruth=false
var options_vis={}
var optional_read={}
var failure=0
var epoch=0
var logs:Array=[]
var phase=0.
var safe=""
var elapsed=0
func _init():
    spec=JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
    sites=JSON.parse_string(FileAccess.get_file_as_string("res://rooms.json"))
    for id in sites.nodes:adjacency[id]=[]
    for rule in spec.edges:edges[rule.id]=rule
    for e in sites.cross_zone:
        var a=sites.cross_zone[e][0];var b=sites.cross_zone[e][1]
        add(a,b,e,"across");add(b,a,e,"across")
    for it in sites.internal_links:
        var s="inside_"+it[0]+"_"+it[1]
        add(it[0],it[1],s,"inside");add(it[1],it[0],s,"inside")
    enter("P01")
func add(a:String,b:String,key:String,m:String):
    adjacency[a].append({"a":a,"b":b,"id":key,"m":m})
func have(f:String)->bool:return flags.get(f,false)
func set_flag(f:String):
    flags[f]=true
    logs.append(["event",elapsed,current,f])
    epoch+=1
    phase=float(have("r"))*.33+float(have("x"))*.56
func permitted_evaluate(s:String)->bool:
    var stream=s.replace("("," ( ").replace(")"," ) ").split(" ",false)
    var pos=[0]
    var answer=parse_or(stream,pos)
    return bool(answer) and pos[0]==stream.size()
func parse_or(q:PackedStringArray,p:Array)->bool:
    var r=parse_and(q,p)
    while p[0]<q.size() and q[p[0]]=="or":
        p[0]+=1
        var z=parse_and(q,p);r=r or z
    return r
func parse_and(q:PackedStringArray,p:Array)->bool:
    var r=parse_root(q,p)
    while p[0]<q.size() and q[p[0]]=="and":
        p[0]+=1
        var z=parse_root(q,p);r=r and z
    return r
func parse_root(q:PackedStringArray,p:Array)->bool:
    if p[0]>=q.size():return false
    var k=q[p[0]];p[0]+=1
    if k=="(":
        var a=parse_or(q,p)
        if p[0]>=q.size() or q[p[0]]!=")":return false
        p[0]+=1
        return a
    if k=="true":return true
    if k=="expert":return false # Not tacitly admitting yet-unverified technique.
    return have(k)
func zone(r:String="")->String:return str(sites.nodes[current if r.is_empty() else r].zone)
func available_rooms(r:String="")->Array:return adjacency.get(current if r.is_empty() else r,[])
func allowed(link:Dictionary)->bool:
    if completed!="":
        var d=spec.aftermath[completed]
        if link.id in d.closed or zone(link.b) in d.inactive:return false
        if zone(link.b)=="N" and completed=="E3" and link.b not in ["N01","N02","N05"]:return false
        if not link.m=="inside" and link.id in d.public:return true
    if link.m=="inside":return true
    return permitted_evaluate(str(edges[link.id]["if"]))
func unavailable(link:Dictionary)->String:
    var id:String=link.id
    if completed!="" and not allowed(link):return "这条支撑线不再运转。地面仍有回路。"
    if id in ["g_n","a_m"]:return "副挂还在受力；去返炉井看同样的偏铰。"
    if id in ["b_u","g_m"]:return "对面有脚台；先在东坡学怎样踏过承力棺绳。"
    if id in spec.short:return "检修操作端在另一侧。"
    if id in ["a_v","f_v","f_s"]:return "空脚座有两个承口。到汇廊先试转空载。"
    if id in ["f_x"]:return "这不是钥匙孔；跨根拱需要能过活线或转开负束。"
    if id in ["k_f"]:return "需先会读一条有负重的线。"
    return "从另一端或能找到开法。"
func act(flag:String,cause:String)->bool:
    if completed!="" or have(flag) or flag not in A.get(current,[]):return false
    for w in spec.actions:
        if w.flag==flag and w.at==zone() and permitted_evaluate(str(w["if"])):
            if flag=="a" and cause!="cut":return false
            if flag=="b" and cause!="tread":return false
            if flag=="c" and cause!="load":return false
            if flag=="x" and cause!="break-pressure":return false
            set_flag(flag)
            return true
    return false
func enter(target:String):
    current=target
    if zone() in spec.rest:safe=target
    if zone() in ["N","J"] and first_entry.is_empty():
        first_entry=current
        logs.append(["first-entry",elapsed,current])
    if target=="P01" and visits.is_empty():heard_ruth=true
    visits.append([elapsed,current]);seen[target]=true
    if target in ["OW1","OE1","OT1","OK1"]:options_vis[target]=true
    epoch+=1
func optional_trace_here(room:String)->String:
    if current!=room or not OPTIONAL_TRACE.has(room):return ""
    if not optional_read.has(room):
        optional_read[room]=elapsed
        logs.append(["read_optional_trace",elapsed,room])
    return OPTIONAL_TRACE[room]
func optional_support_hint(present:String)->String:
    # Information comes from real reading, not the visit ping. Hints add no
    # new abilities, money, unlocked gate, combat change, or map spoilers.
    if optional_read.has("OK1") and present in ["F02","N05"]:return "口供记载：两座各承两道。"
    if optional_read.has("OE1") and present in ["E01","E02","E03","E04","L01","L02","L03"]:return "返程票：沿低坡到温室，避开东坡巡队。"
    if optional_read.has("OT1") and present in ["U01","U02","U03","T01","T02","W03"]:return "工案：运窗缆和旧塔背要分开看。"
    return ""
func witnessed_map_edge_open(e:Dictionary)->bool:
    if completed!="":
        var d=spec.aftermath[completed]
        if e.id in d.closed or e.a in d.inactive or e.b in d.inactive:return false
        if e.id in d.public:return true
    return permitted_evaluate(str(e["if"]))
func transit(gate:Dictionary)->bool:
    if gate.a!=current or not allowed(gate):return false
    enter(gate.b)
    return true
func transfer(i:int,to:int)->bool:
    if current not in ["F01","F02","V02","S02","N05"] or not have("c") or completed!="" or i<0 or i>3 or to<0 or to>2:return false
    if to==slots[i]:return false
    if (to==1 and not have("v")) or (to==2 and not have("s")):return false
    if to!=0 and counts[to]>=2:return false
    counts[slots[i]]-=1
    counts[to]+=1
    slots[i]=to
    logs.append(["load",elapsed,current,i,to,Array(counts)])
    epoch+=1
    assert(counts[0]+counts[1]+counts[2]==4)
    return true
func ending_allowed(k:String)->bool:
    if current!="N05" or completed!="":return false
    for rule in spec.ends:
        if rule.id==k:
            return permitted_evaluate(str(rule["if"])) and (k!="E2" or (counts[0]==0 and counts[1]==2 and counts[2]==2))
    return false
func finish(k:String)->bool:
    if not ending_allowed(k):return false
    completed=k
    end_log.append([elapsed,k,Array(counts),spec.aftermath[k]])
    epoch+=1
    return true
func reset_possession_at_rest():
    failure+=1
    logs.append(["fall",elapsed,current,safe])
func data()->Dictionary:
    return {"approved_nodes":spec.nodes.size(),"approved_edges":spec.edges.size(),"authored_rooms":sites.nodes.size(),"current":current,"stage":phase,"flags":flags.keys(),"new_ends":completed,"loads":Array(counts),"first_entry":first_entry,"ended":end_log,"seen":visits,"records":logs,"fall_count":failure,"optional_rooms_visited":options_vis.keys(),"optional_traces_read":optional_read.duplicate(true),"last_shelter":safe}

