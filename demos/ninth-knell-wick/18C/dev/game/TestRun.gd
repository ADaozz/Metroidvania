extends Node
## Triggered only by explicit QA marker in the ignition page/CLI args.
## Injects movement + button edges only. No teleport, damage, healing, invulnerability or phase overrides.
var game
var js
var evidence={}
var saved=0
var script0=""
var headless=false
var evt=0
var last_mode=""
var cleared=false
var backtrack=0
var checked_gate=false
var stair_tape=0
var stair_bump=0
var ward_tape=preload("res://WardTape.gd").new()

func prepare(g):
    game=g
    if OS.has_feature("web"):
        js=JavaScriptBridge.get_interface("window")
        if js.wickReplay!=null:script0=str(js.wickReplay)
    elif OS.get_cmdline_user_args().size()>0 and OS.get_cmdline_user_args()[0].begins_with("qa:"):
        script0=OS.get_cmdline_user_args()[0].trim_prefix("qa:")
        headless=true
    if script0!="":
        g.audit=true
        g.d.phase6_hand="hands06" in script0
        g.d.phase6_offhand="hands06b" in script0
        g.strict_barrel_p5="strictk" in script0
        g.d.phase5_guard=g.strict_barrel_p5
        g.nave.set_chapel("outdoors" not in script0)
        g.d.diagnostic_original_carry="oldcarry" in script0
        g.d.source_strike="legacy" not in script0
        g.d.phase3_pilot="fkp09" in script0
        g.d.phase4_pilot="lowcarry09" in script0 or "phase4carry" in script0
        g.inset="rig" in script0
        g.effects=not ("raw" in script0)
        call_deferred("run")

func steer():
    var p=game.hero.position
    var f=game.keeper[mini(game.stage,2)]
    var dx=f.position.x-p.x
    var look=game.d.facing
    var action=game.d.state
    var t=game.ticks
    var axis=1
    var hold=false
    var btn=""
    if "kroute" in script0:
        if t==1:return [0,false,"swap"]
        if t>=28 and t<100:return [1,false,""]

        var keys1=script0.split(":")[0].split("_")
        if keys1.size()>5 and t>=int(keys1[4]) and t<int(keys1[5]):return [1,false,""]
        if keys1.size()>3 and t==int(keys1[3]):return [0,false,"guard"]
        if t==int(keys1[1]):return [0,false,"counter"]
        if t>=int(keys1[2]) and t<int(keys1[2])+61:return [0,true,""]
        return [0,false,""]
    if "kprobe" in script0:
        if t==1:return [0,false,"swap"]
        var v0=script0.split(":")[0].split("_")
        if "kgap" in script0 and t>=28 and t<int(v0[2]):return [1,false,""]
        if "kleft" in script0:
            if t==106:return [0,false,"dash"]
            if t==131:return [-1,false,""]
            if t>=28 and t<106:return [1,false,""]
        elif t>=28 and t<100 and "kgap" not in script0 and "kfar" not in script0:return [1,false,""]
        var keys0=script0.split(":")[0].split("_")
        if keys0.size()>1 and t==int(keys0[1]):return [0,false,"counter"]
        return [0,false,""]
    if "chapelwalk" in script0:
        if t<33:return [0,false,""]
        if t<146:return [1,false,"jump" if t==95 else ""]
        if t<235:return [-1,false,""]
        return [0,false,""]
    if "integration" in script0 and t<=234:
        if t==1:return [0,false,"swap"]
        if t==131:return [0,false,"guard"]
        if t>=28 and t<100:return [1,false,""]
        if t>=173 and t<=234:return [0,true,""]
        return [0,false,""]
    if "still" in script0:return [0,false,""]
    if "guardleft" in script0:
        if t==1:return [0,false,"swap"]
        if t==106:return [0,false,"dash"]
        if t==131:return [-1,false,""]
        if t==215:return [0,false,"guard"]
        if t>=28 and t<106:return [1,false,""]
        if t>=258 and t<341:return [0,true,""]
        return [0,false,""]
    if "guard" in script0:
        if t==1:return [0,false,"swap"]
        if t==131:return [0,false,"guard"]
        if t>=28 and t<100:return [1,false,""]
        if t>=173 and t<235:return [0,true,""]
        if t>=238 and t<272:return [-1,false,""]
        if t>=290 and t<343:return [0,true,""]
        return [0,false,""]
    if "carrylinks" in script0:
        if t==1:return [0,false,"swap"]
        if t>=53 and t<105:return [1,false,"jump" if t==59 else ""]
        if t>=135 and t<211:return [-1,false,"jump" if t==160 else ""]
        return [0,false,""]
    if "lowcarry09" in script0:
        g_walk(t)
        if t==1:return [0,false,"swap"]
        if t>=64 and t<105:return [1,false,""]
        if t>=146 and t<187:return [-1,false,""]
        if t>=226 and t<283:return [1,false,""]
        if t>=321 and t<388:return [-1,false,""]
        return [0,false,""]
    if "armedrun" in script0:
        if t==1:return [0,false,"swap"]
        if t>=35 and t<87:return [1,false,""]
        if t>=103 and t<182:return [-1,false,""]
        return [0,false,""]
    if "moves" in script0:
        return [0 if t<12 or t>326 else (1 if t<96 or t>=217 else -1),false,"jump" if t==33 or t==242 else ""]
    if game.won and "stairjourney" in script0 and game.ward.seat.verdict.custody.docked:
        var stair=game.ward.seat.verdict.stair
        var x:float=game.hero.position.x
        match stair_tape:
            0:
                if x<stair.MOUTH-6.:return [1,false,""]
                stair_tape=1
                return [0,false,"service"]
            1:
                if not stair.active:return [0,false,""]
                if x<stair.SILL-19.-.5:return [1,false,""]
                stair_bump+=1
                if stair_bump<23:return [1,false,""]
                stair_tape=2
                return [0,false,"service"]
            2:
                if x<stair.END-.5:return [1,false,""]
                stair_bump+=1
                if stair_bump<43:return [1,false,""]
                if "k02journey" in script0:
                    stair_tape=5
                    return [0,false,"service"]
                stair_tape=3
            3:
                if stair.active:return [-1,false,""]
                stair_tape=4
            5:
                if x>stair.SIDE_NEAR+5.:return [-1,false,""]
                stair_tape=6
                return [0,false,"service"]
            6:
                if stair.leg==1:return [1,false,""]
                if not stair.far_bank:return [0,false,""]
                stair_tape=7
                return [-1,false,""]
            7:
                if x>stair.BACK_CLAMP+.4:return [-1,false,""]
                stair_bump+=1
                if stair_bump<61:return [-1,false,""]
                stair_tape=8
                return [0,false,"service"]
            8:
                if x>stair.END-88.:return [-1,false,""]
                stair_tape=9
                return [1,false,""]
            9:
                if x<stair.END+154.:return [1,false,""]
                stair_tape=10
                return [-1,false,""]
            10:
                if stair.active:return [-1,false,""]
                stair_tape=11
        return [0,false,""]
    if game.won and "wardjourney" in script0:return ward_tape.input(game, "seatjourney" in script0, "pressjourney" in script0, "pressplain" in script0, (2 if "custodyfar" in script0 else 1 if "custodynear" in script0 else 0))
    if t<24 or game.won or game.fatal:return [0,false,""]
    if game.stage==0 and "gatecheck" in script0 and not checked_gate:
        if t==89:return [1,false,"jump"]
        if t==149:return [1,false,"dash"]
        if t<215:return [1,false,""]
        checked_gate=true
    if game.stage==1 and "lowroute" in script0:
        if (backtrack>0 and backtrack<118) or (backtrack==0 and p.x>1300.):
            backtrack+=1
            return [-1 if backtrack<=59 else 1,false,""]
    if game.stage==1 and "lowroute" not in script0:
        if (p.x>1084. and p.x<1165. or p.x>1455. and p.x<1528.) and game.d.is_free():btn="jump"
    if f.phase!="vigil" and f.phase!="death":
        axis=signf(dx)
        if absf(dx)<130. and axis==look:
            axis=0
            hold=true
        if f.phase=="tell" and game.stage==0 and f.intent!="drop" and "rush" not in script0:
            hold=false
            axis=0
            if f.age==f.ready_t-17:btn="counter"
        if f.phase=="tell" and f.intent=="drop" and f.age>=f.ready_t-18 and game.d.is_free():btn="jump";hold=false
        if f.phase=="rise" and f.age==6:btn="jump";hold=false
        if action=="snap":hold=false
        if action=="cut" and game.d.combo<2:hold=true
    return [axis,hold,btn]

func g_walk(t:int):
    game.d.walk_pilot=t<226

func run():
    var selection=script0.split(":")
    var steps=int(selection[1]) if selection.size()>=2 else 1800
    var stride=int(selection[2]) if selection.size()>=3 else 1
    var begin=int(selection[3]) if selection.size()>3 else 0
    var keys=[]
    if not headless: await RenderingServer.frame_post_draw
    if selection.size()>4:keys=Array(selection[4].split(","))
    # Same input tape, physically absent opponent for a diagnostic only.
    # Never use this vignette as evidence of adversarial contact.
    if "empty" in script0:
        for keeper0 in game.keeper:keeper0.visible=false
    var t0=Time.get_ticks_msec()
    var maxerr=0.
    var count_grips=0
    var times=[]
    var failures=0
    for t in steps:
        var cmd=steer()
        # This evidence-only tape delivers the player to the lamp by ordinary controls.
        # Real key actions take over before any save is created.
        if "returnhandoff" in script0 and game.won:
            if game.hero.position.x>=4210. and game.d.state in ["idle","rest"] and absf(game.hero.position.y-game.G)<1.:
                game.audit=false
                evidence.clear()
                print("WICK:REAL_KEYS ",game.hero.position," altar=",game.nave.picked," carried=",game.carried_fire)
                return
            cmd=[1 if game.hero.position.x<4210. else 0,false,""]
        if "custodykeys" in script0 and game.demo.ward_tape.state>=12:
            if game.hero.position.x>=6720. and game.d.state in ["idle","rest"]:
                game.audit=false
                print("WICK:J03_REAL_KEYS ",game.hero.position)
                return
            cmd=[1 if game.hero.position.x<6720. else 0,false,""]
        if cmd[2]!="":game.enqueue(cmd[2])
        var start=Time.get_ticks_usec()
        game.advance(cmd[0],cmd[1])
        times.append(Time.get_ticks_usec()-start)
        var s=game.puppet.blade.trace
        var gr=s.get("contact_A",{})
        if not gr.is_empty():
            maxerr=maxf(maxerr,gr.global_error)
            count_grips+=1
            if not gr.front or not gr.rear or not gr.rgba:failures+=1
        var f=game.keeper[mini(2,game.stage)]
        var d=game.d
        var info={"tick":t+1,"p":game.puppet.v(game.hero.position),"view":game.view,"hp":game.soul,"act":d.state,"age":d.age_at_step,"facing":d.facing,"combo":d.combo,"edge":game.puppet.v(game.previous_edge[-1]),"events":game.tally.slice(evt),"controls":cmd,"foe":[f.index,f.phase,f.age,roundi(f.position.x),f.hp],"hand":gr.get("global_error",0.),"contact":d.near_contact,"input":game.recorded.slice(saved)}
        if "kprobe" in script0 or "kroute" in script0:
            var binding=game.puppet.blade
            var start0=game.puppet.to_global(binding.emitter)
            var dir0=(game.puppet.to_global(binding.emitter+binding.muzzle_basis)-start0).normalized()
            var bb=f.box()
            info["k09"]={"muzzle":game.puppet.v(start0),"dir":game.puppet.v(dir0),"foebox":[game.puppet.v(bb.position),game.puppet.v(bb.end)],"spin":d.pistol,"support":d.near_contact,"stasis":game.stasis,"ray":game.shot09 if d.firing else {}}
        info["donor_tick"]=d.donor_tick
        if "wardjourney" in script0:info["ward"]=[ward_tape.state,game.ward.visited,game.ward.warm,game.ward.passage,game.ward.return_seen,game.ward.steel.position.y,game.ward.reject_age,game.ward.linkage.position.y,ward_tape.east_bump,game.ward.outside_stop.position.y]
        if "pressjourney" in script0:
            var v=game.ward.seat.verdict
            info["verdict"]=[v.entered,v.opened,v.cycle,v.observed,v.returned,v.token.position.x,game.refuge.mask(game),v.crown.visible,v.clamp_weight.visible,v.old_stamp.position.y,v.new_stamp.position.y]
        if "custody" in script0:
            var c=game.ward.seat.verdict.custody
            info["custody"]=[c.entered,c.cargo_received,c.route,c.lift,c.freight_x,c.docked,c.return_seen,game.refuge.mask(game),c.sitter.attend,c.sitter.warmth,c.sitter.answer,c.sitter.breath]
        if "stairjourney" in script0:
            var j=game.ward.seat.verdict.stair
            info["stair"]=[j.active,j.cleared,j.shift,j.reached,j.came_back,stair_tape,stair_bump,j.leg,j.far_bank,j.latch_open,j.latch_value,j.short_cross]
        evt=game.tally.size()
        saved=game.recorded.size()
        if headless:
            if d.donor_tick>=0. and "bladeprobe" in script0:
                var guard0=game.puppet.to_global(game.puppet.blade.guard)
                var tip0=game.puppet.to_global(game.puppet.blade.tip)
                var box=f.box()
                print("AXIS ",t+1," ",d.combo," ",d.age_at_step," ",d.facing," ",guard0," ",tip0," ",box)
            if ("kprobe" in script0 or "kroute" in script0) and t>100:
                print("K5 ", JSON.stringify(info))
            if last_mode!=d.state or t%60==0:
                print("QA ",t," ",info.p," ",d.state," ",d.age_at_step," hp ",game.soul," ",info.foe)
                last_mode=d.state
        elif t>=begin and (t%stride==0 or str(t) in keys):
            game.camera.force_update_scroll()
            await RenderingServer.frame_post_draw
            var basis=game.puppet.get_global_transform_with_canvas()
            var bones={}
            for name in ["Pelvis","Chest","Face","ThighA","KneeA","HeelA","ToeA","ThighB","KneeB","HeelB","ToeB","ShoulderA","ForearmA","WristA","PalmA","ShoulderB","ForearmB","WristB","PalmB"]:
                bones[name]=game.puppet.v(basis*game.puppet.solved[name].origin)
            info["view_bones"]=bones
            info["view_blade"]=[game.puppet.v(basis*game.puppet.blade.guard),game.puppet.v(basis*game.puppet.blade.gauge),game.puppet.v(basis*game.puppet.blade.hook),game.puppet.v(basis*game.puppet.blade.tip)]
            info["view_sole"]=[game.puppet.v(basis*game.puppet.contact.A[0]),game.puppet.v(basis*game.puppet.contact.A[1]),game.puppet.v(basis*game.puppet.contact.B[0]),game.puppet.v(basis*game.puppet.contact.B[1])]
            info["grasp"]=gr
            info["graspB"]=game.puppet.blade.trace.get("contact_B",{})
            info["cloth06"]=game.puppet.cloth_metrics
            for nm in ["Hair1","Hair4","Mantle1","Mantle4","Train1","Train3","CuffA","CuffB"]:
                bones[nm]=game.puppet.v(basis*game.puppet.solved[nm].origin)
            if d.phase4_pilot:
                info["carry09"]=game.puppet.arm_report.A
                info["gait09"]=d.run_trace
                info["actual_speed"]=d.speed
            if d.phase3_pilot and d.state=="cut":info["arm_phase3"]=game.puppet.arm_report
            info["guard_contact_local"]=d.guard_contact
            if "png" in script0 or str(t) in keys:
                var img=get_viewport().get_texture().get_image()
                js.wickSnap(t,Marshalls.raw_to_base64(img.save_png_to_buffer()),JSON.stringify(info))
            else: js.wickCanvas(t,JSON.stringify(info))
        if t%60==0:await get_tree().process_frame
    times.sort()
    print("WICK:RESULT ",JSON.stringify({"won":game.won,"chime":game.nave.picked,"hp":game.soul,"n":steps,"elapsed_ms":Time.get_ticks_msec()-t0,"cpu_step_us_p50":times[steps/2],"cpu_step_us_p95":times[int(steps*.95)],"max_grip_err":maxerr,"grasp_samples":count_grips,"occ_flags":failures}))
    var heard=game.recorded.filter(func(c):return c[1]=="report")
    var shown=game.tally.filter(func(c):return c[1]=="shot")
    var shot_ticks=shown.map(func(c):return c[0])
    var heard_ticks=heard.map(func(c):return c[0])
    if shot_ticks!=heard_ticks:push_error("Shot cue mismatch")
    print("WICK:SHOTCHECK visual=",shot_ticks," audio=",heard_ticks)
    if not headless:js.wickSnap(-1,"",JSON.stringify({"events":game.tally,"sound":game.recorded}))
    print("WICK:DONE")
    if headless:
        await get_tree().process_frame
        get_tree().quit()

