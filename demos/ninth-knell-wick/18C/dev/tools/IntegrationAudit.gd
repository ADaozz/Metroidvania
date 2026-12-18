extends SceneTree
func _initialize():call_deferred("check")
func check():
    for name in ["integration","gatecheck","gatechecklowroute"]:
        var g=load("res://Knell.tscn").instantiate()
        root.add_child(g)
        g.set_physics_process(false)
        g.audit=true
        g.effects=false
        g.demo.script0="raw"+name+"quiethud"
        var guards=[]
        var block_steps=[]
        var gate_cross=[]
        var high=false
        var first_relay=false
        var armored_run=0
        var active_stage=0
        var tick0=0
        for t in 1830:
            var x=g.hero.position.x
            var a=g.demo.steer()
            if a[2]!="":g.enqueue(a[2])
            g.advance(a[0],a[1])
            if g.d.carrying and g.d.state=="run":armored_run+=1
            if g.stage==0 and a[0]>0 and is_equal_approx(g.hero.position.x,1210.) and g.keeper[0].hp>0:block_steps.append(t+1)
            if g.stage>0 and (x<1210. and g.hero.position.x>=1210. or x>1210. and g.hero.position.x<=1210.):gate_cross.append([t+1,x,g.hero.position.x])
            if g.stage>=1 and g.nave.posts[0].position.y<-500. and g.nave.relay[0][1].modulate.a>.49:first_relay=true
            if g.nave.picked and g.nave.upper_glass.modulate.a>.49:high=true
        for q in g.tally:
            if q[1]=="sword_block":guards.append(q[0])
        assert(g.won and g.d.source_strike and g.nave.chapel_on and first_relay and armored_run>0)
        assert(high==(name!="gatechecklowroute"))
        if name=="integration":assert(not guards.is_empty())
        else:assert(not block_steps.is_empty())
        if name=="gatechecklowroute":assert(gate_cross.size()>=3)
        print("AUDIT08 ", JSON.stringify({"name":name,"won":g.won,"guard":guards,"armored_run_steps":armored_run,
            "closed_steps":block_steps,"same_gate_cross":gate_cross,"upper_receiver":high,"tally":g.tally.filter(func(q):return q[1].begins_with("death") or q[1]=="chime")}))
        g.free()
    quit()
