extends Node2D
var game
var object_font:Font
var show_map=false
var hide_proof=false
func _ready():
    if ResourceLoader.exists("res://Votive.otf"):object_font=load("res://Votive.otf")
    else:object_font=ThemeDB.fallback_font
    # Explicit bundled fallback is used on Web, where host fonts aren't
    # available. It is only the missing source glyphs, no romanization.
    var bytes:=FileAccess.get_file_as_bytes("res://Votive-Supplement.otf")
    if not bytes.is_empty():
        var extra:=FontFile.new()
        extra.data=bytes
        var assembly:=FontVariation.new()
        assembly.base_font=object_font
        assembly.fallbacks=[extra,ThemeDB.fallback_font]
        object_font=assembly
func last(s:Vector2,t:String,k:int,co:Color=Color("eddfc4")):
    draw_string(object_font,s,t,HORIZONTAL_ALIGNMENT_LEFT,-1,k,co)
func linecut(initial:Vector2,s:String,sz:int,wide:float,sp=26.,shade=Color("eddfc4")):
    var line=""
    var n=0
    for ch in s:
        if object_font.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>wide:
            last(initial+Vector2(0.,n*sp),line,sz,shade)
            line="";n+=1
        line+=ch
    if not line.is_empty():last(initial+Vector2(0.,n*sp),line,sz,shade)
func plate(r:Rect2,color:Color=Color(.036,.040,.060,.86)):
    draw_rect(r,color,true)
    draw_line(r.position,r.position+Vector2(r.size.x,0.),Color(.45,.41,.34,.72),1.0)
func _draw():
    if game==null or not is_instance_valid(game.active) or hide_proof:return
    if show_map:display_map();return
    var d=game.ledger
    var z=d.current
    var title=str(d.sites.nodes[z].n)
    plate(Rect2(24,24,330,67))
    last(Vector2(36,43),"维汶 · "+str(d.spec.nodes[d.zone()].n),14,Color("bdb8a0"))
    last(Vector2(36,75),title,24,Color("eee6d6"))
    plate(Rect2(776,24,479,44),Color(.036,.040,.060,.74))
    var hint="A/D  走动    空格  爬跃    F  检视/通路    Tab  城图"
    if d.have("a"):hint+="   Q"
    if d.have("b"):hint+="   E"
    if d.have("c"):hint+="   C"
    last(Vector2(791,51),hint,14,Color("ded7c9"))
    if d.have("r"):
        last(Vector2(36,110),"露丝已获救。",14,Color("e6c3a0"))
    if game.note_until>game.time and not game.last_note.is_empty():
        # Preserve Chinese source text and let actual measured glyph widths
        # drive the bar height. A short one-line clue is below the player's
        # feet, not a whole black card covering the physical moving sill.
        var blob_rows=1
        var measure=""
        for ch in game.last_note:
            if object_font.get_string_size(measure+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>744.:
                measure="";blob_rows+=1
            measure+=ch
        var hh=47.+31.*float(blob_rows-1)
        var floor_panel=698.-hh
        plate(Rect2(250,floor_panel,780,hh))
        linecut(Vector2(270,floor_panel+31.),game.last_note,21,744.,31.)
    elif not game.near_event.is_empty():
        plate(Rect2(338,648,606,44))
        last(Vector2(354,677),game.near_event,18,Color("efdfc1"))
    if z=="F02" or z=="N05":
        var msg="旧座 "+str(d.counts[0])+"  西炉 "+str(d.counts[1])+"  东岩 "+str(d.counts[2])
        plate(Rect2(26,609,258,38))
        last(Vector2(38,635),msg,17)
        var clue:String=d.optional_support_hint(z)
        if not clue.is_empty():last(Vector2(38,660),clue,13,Color("c3bfad"))
    if z=="X02" and not d.have("x"):
        var a=game.root_hazard_phase
        var co=Color("c6af81") if a>=.55 and a<.82 else Color("876f68")
        plate(Rect2(815,88,240,34))
        last(Vector2(828,111),"压负 "+str(game.root_health)+"  · "+("松隙" if a>=.55 and a<.82 else "架势"),16,co)
func pt(d,k:String)->Vector2:
    var n=d.spec.nodes[k]
    return Vector2(110.+(n.x+6.7)*72.,410.-n.z*61.-n.y*12.5)
func display_map():
    var d=game.ledger
    plate(Rect2(31,28,1215,658),Color(.035,.044,.054,.94))
    last(Vector2(57,73),"维汶城 · 眼下知道的路",31,Color("ebe4d2"))
    last(Vector2(1020,72),"Tab  收起",18)
    var track=d.zone()
    for i in range(5):
        var y=128.+i*104.
        draw_dashed_line(Vector2(63.,y),Vector2(976.,y),Color(.48,.47,.37,.30),1.0,6.)
    for e in d.spec.edges:
        var known=visited_zone(d,e.a) and visited_zone(d,e.b)
        var condition=d.witnessed_map_edge_open(e)
        var col=Color("83acb3") if condition and known else Color(.47,.46,.38,.33)
        if e.id in d.spec.short and not condition:col=Color(.48,.55,.52,.20)
        if d.completed!="" and e.id in d.spec.aftermath[d.completed].closed:col=Color("80554e")
        draw_line(pt(d,e.a),pt(d,e.b),col,2.1,true)
    for k in d.spec.nodes:
        var p=pt(d,k)
        var col=Color("bd9d6c") if k==track else Color("8daba8") if visited_zone(d,k) else Color(.46,.49,.50,.46)
        draw_circle(p,5.6 if k==track else 3.7,col)
        if k==track or visited_zone(d,k) or k in ["N","T","P","U","F","L"]:
            var shift=Vector2(12.,9.) if k not in ["U","OT","L","K","N","P","E","H","A"] else Vector2(-42.,-11. if k not in ["N","H","E"]else 31.)
            last(p+shift,str(d.spec.nodes[k].n),14,Color("efdbb4") if k==track else Color("bcbdaf"))
    plate(Rect2(976,132,245,465),Color(.074,.084,.090,.93))
    last(Vector2(991,166),"此刻的目的",20)
    var goal="循黑车入城，去白堂找到仍活着的露丝。"
    if d.have("r"):goal="回看墓床的编号，跟承重进根下。"
    if d.have("x"):goal="回白堂，用实际承点与退路决定如何收束。"
    if d.completed!="":goal="你已改变的一侧不只是灯光；回访街坊看谁能去哪。"
    linecut(Vector2(991,210),goal,17,209.,25.)
    var m=283.
    for j in [["a","断契 · 张紧的副重"],["b","踏契 · 完整承力线"],["c","承契 · 能接荷的节点"],["r","露丝获救"],["w","西车站撤离路"],["e","东温室撤离路"]]:
        var co=Color("aebea7") if d.have(j[0]) else Color("728081")
        last(Vector2(991,m),("●  " if d.have(j[0]) else "·  ")+j[1],16,co)
        m+=31.
    var read_note:String=d.optional_support_hint(d.current)
    if not read_note.is_empty():linecut(Vector2(991,515),read_note,14,209.,22.,Color("c6b58e"))
    last(Vector2(64,654),"深色街区为已到访，浅线不等于当前可通；中殿初见、翻案和选择都在同一结构。",17,Color("c3bfad"))
func visited_zone(d,z:String)->bool:
    for key in d.seen:
        if d.zone(key)==z:return true
    return false

