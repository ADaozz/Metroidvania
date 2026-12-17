extends Node
const LD=preload("res://WorldLedger.gd")
const LIT=preload("res://DepthStage.gd")
const ROOM=preload("res://GameRoom.tscn")
const MO=preload("res://Motion.gd")
const PU=preload("res://Puppet.gd")
const AR=preload("res://Art.gd")
const UI=preload("res://Notice.gd")
const AU=preload("res://PlaceSound.gd")
var ledger=LD.new()
var stage=LIT.new()
var active
var collision_layer=Node2D.new()
var c=CharacterBody2D.new()
var d=MO.new()
var holder=Node2D.new()
var skin=PU.new()
var ui=UI.new()
var mix=AU.new()
var weather=0.
var mode="A"
var pending=""
var time=0
var frame=0
var load_index=0
var near_event=""
var last_note=""
var note_until=0
var state="ordinary"
var fixed=false
var web
var qa=false
var qa_mute=false
var user_settings={}
var stream={}
var inputs={}
var new_path=[]
var last_shelter=Vector2.ZERO
var in_transition=false
var aim_R=0
var root_health=3
var root_hazard_phase=0
var rail_power=0
var rail_to=Vector2.ZERO
var air_last=0.
var jump_memory=0
var previous=Vector2.INF
var a_running=false
var trial_cmd=""
var right_sign=1
var step_lamp=0.
var source=""
var trace=[]
var event_cues=[]
var route_proof={}
var route_report=[]
var nav_layer=CanvasLayer.new()
var narr_shown={}
var inside_cache={}
var arrived=0
func _ready():
    for a in OS.get_cmdline_user_args():
        var kv=str(a).split("=")
        user_settings[kv[0]]=kv[1] if kv.size()>1 else true
    mode=str(user_settings.get("--mode","A"))
    weather=float(user_settings.get("--weather","0"))
    add_child(stage)
    holder.name="LockedC01Visual"
    stage.init(holder)
    holder.add_child(skin);skin.position=Vector2(-90,-160)
    skin.setup(AR.new())
    add_child(d);d.setup()
    d.x=640.;d.base_x=640.
    skin.pose(d,0.)
    add_child(collision_layer)
    c.name="PlayableHunter";c.collision_layer=1;c.collision_mask=2|4|16
    c.floor_snap_length=7.
    c.floor_max_angle=deg_to_rad(48.)
    c.up_direction=Vector2.UP
    c.platform_floor_layers=2
    var capsule=CapsuleShape2D.new();capsule.height=128.;capsule.radius=17.
    var collision=CollisionShape2D.new();collision.position=Vector2(0.,-64.);collision.shape=capsule
    c.add_child(collision);collision_layer.add_child(c)
    add_child(mix)
    nav_layer.layer=15;add_child(nav_layer);nav_layer.add_child(ui)
    ui.game=self
    if OS.has_feature("web"):
        web=JavaScriptBridge.get_interface("window")
        if web.KNELL_CONFIG!=null:
            var settings=JSON.parse_string(str(web.KNELL_CONFIG))
            qa=true
            state=str(settings.get("mode","bench"))
            user_settings.merge(settings,true)
            if state=="route":mode=str(settings.get("scene_style","A"))
            elif state=="bench" and not settings.get("modes",[]).is_empty():mode=str(settings.modes[0])
    elif user_settings.has("--bench"):
        qa=true;state="bench"
    elif user_settings.has("--smoke"):
        qa=true;state="logic"
    fixed=qa and state=="bench"
    begin_room(str(user_settings.get("room","N02" if fixed else "P01")),"","")
    if not qa:announce("两指卡在黑棺边。她还活着。路引上盖着你的猎印。",220)
    else:
        qa_mute=true
        if state=="bench":
            bench_replay.call_deferred()
        elif state=="logic":
            small_native_probe.call_deferred()
        elif state=="route":
            input_audit.call_deferred()
    print("VIVENNE_READY ",Engine.get_version_info().string," renderer ",RenderingServer.get_current_rendering_method(),"  room ",ledger.current)
func begin_room(id:String,prev:String,key:String):
    if ledger.current!=id:ledger.enter(id)
    if is_instance_valid(active):
        collision_layer.remove_child(active);active.queue_free()
    active=ROOM.instantiate()
    collision_layer.add_child(active)
    var blueprint=active.begin(ledger)
    if not fixed and not user_settings.has("--weather"):
        # Chapter twilight is tied to what has happened, never a deadline that
        # punishes exploration. It affects the physical outside light intensity.
        weather=.13+(.25 if ledger.have("r") else 0.)+(.26 if ledger.have("x") else 0.)
    stage.build(blueprint,mode,weather,fixed,id,active.portal_choices)
    if stage.white2!=null and stage.white2.has_method("sync_registered_ability"):
        stage.white2.sync_registered_ability(ledger.have("a"))
    stage.set_phase(ledger.phase,ledger.completed,true)
    mix.bind(stage.stage,stage.stage2)
    mix.timbre(blueprint.layout,weather,ledger.completed)
    c.position=active.entry_near(prev,key)
    c.velocity=Vector2.ZERO;c.reset_physics_interpolation()
    arrived=time
    last_shelter=c.position
    previous=c.position
    d.state="idle";d.speed=0.;d.y=0.;d.air_speed=0.;d.end_tick()
    rail_power=0;jump_memory=0;in_transition=false
    skin.pose(d,0.)
    hold(1./60.)
    ui.queue_redraw()
    # Warm the immediate adjacent PackedScene once; our primitive/material resources
    # are shared. Never synchronously block awaiting a background-loaded unrelated district.
    if OS.has_feature("web"):
        var key0="res://GameRoom.tscn"
        if not inside_cache.has(key0):inside_cache[key0]=ResourceLoader.has_cached(key0)
    else:
        var num=0
        for l in ledger.available_rooms():
            var z=ledger.zone(l.b)
            var t="res://districts/"+z+".tres"
            if not inside_cache.has(t) and ResourceLoader.exists(t):
                inside_cache[t]=ResourceLoader.load_threaded_request(t,"Resource",false)
                num+=1
                if num>1:break
func announce(s:String,for_frames:int=132):
    last_note=s;note_until=time+for_frames
    print("VIVENNE_BEAT ",ledger.current," ",time," ",s)
func _input(e:InputEvent):
    if not e is InputEventKey or not e.pressed or e.echo or qa:return
    if e.keycode==KEY_TAB:ui.show_map=not ui.show_map;return
    if e.keycode==KEY_ESCAPE:ui.show_map=false;return
    if ui.show_map:return
    if e.keycode==KEY_F:pending="use"
    if e.keycode==KEY_Q:pending="cut"
    if e.keycode==KEY_E:pending="tread"
    if e.keycode==KEY_C:pending="carry"
    if e.keycode==KEY_V:pending="cycle"
    if e.keycode==KEY_SPACE:pending="jump"
    if e.keycode==KEY_R:pending="attack"
func _physics_process(dt:float):
    if qa or not is_instance_valid(active):return
    var q=0 if ui.show_map else int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    tick(q,"" if ui.show_map else pending,dt)
    pending=""
func tick(axis:int,action:String,dt:float):
    time+=1;ledger.elapsed=time
    if action=="jump":jump_memory=9
    if action=="cycle":
        load_index=(load_index+1)%4
        announce("载束 "+str(load_index+1),45)
    if action in ["use","tread","cut","carry"]:interact(action)
    if not is_instance_valid(active):return
    var old=c.position
    if rail_power>0:
        c.position=c.position.lerp(rail_to,.15)
        rail_power-=1
        if rail_power==0:
            c.position=rail_to
            announce(ledger.MILE.b)
        d.state="air";d.grounded=false
        d.y=-29.
    else:
        var air_cmd=""
        if jump_memory>0:
            jump_memory-=1
            if c.is_on_floor():
                air_cmd="air";jump_memory=0
                route_report.append([time,ledger.current,"jump",c.position.x,c.position.y])
        if action=="attack":
            air_cmd="three" if d.armed else "draw"
            root_hit()
        if d.state in ["idle","rest","run"]:
            d.base_x+=640.-d.x;d.x=640.
        var x=float(d.x);var yy=float(d.y)
        d.tick(axis,air_cmd)
        c.velocity.x=(float(d.x)-x)/dt
        if d.state=="air" and d.age_at_step<45:
            c.velocity.y=(float(d.y)-yy)/dt
        elif not c.is_on_floor():
            c.velocity.y=minf(1050.,c.velocity.y+2380.*dt)
        else:
            c.velocity.y=75.
        if c.test_move(c.transform,Vector2(0.,2.)) and air_cmd=="air":
            c.velocity.y=minf(-476.,c.velocity.y)
        c.move_and_slide()
        d.grounded=c.is_on_floor()
        if c.is_on_floor() and c.velocity.y>=0. and d.state=="air" and d.age_at_step>=16 and d.age_at_step<48:
            d.age=48;d.air_speed=0.;d.y=0.
        if c.position.y>1040. or c.position.x< -58. or c.position.x>active.b.span+65.:
            ledger.reset_possession_at_rest()
            mix.cue("fall",c.position,.0,time,not qa_mute)
            c.position=last_shelter;c.velocity=Vector2.ZERO
            c.reset_physics_interpolation()
        d.end_tick()
    if ledger.current=="X02":root_defense()
    if axis!=0:right_sign=1 if d.facing>0 else -1
    skin.pose(d,dt)
    step_lamp+=absf(c.position.x-old.x)
    if step_lamp>102. and c.is_on_floor():
        mix.cue("step",c.position,.0,time,not qa_mute)
        step_lamp=0.
    hold(dt)
    ui.queue_redraw()
func hold(dt:float):
    stage.ambient_action(ledger.current,time-arrived,ledger.have("r"))
    stage.bind_lift(active.load_rail)
    stage.bind_gate_skins(active.portal_choices)
    stage.view_world(c.position,c.velocity,right_sign,dt,fixed)
    var space=c.get_world_2d().direct_space_state
    if space!=null:
        var rq=PhysicsRayQueryParameters2D.create(c.position-Vector2(0.,5.),c.position+Vector2(0.,139.),2,[c.get_rid()])
        stage.register_contact(c.position,space.intersect_ray(rq),absf(c.velocity.x),c.is_on_floor())
    var item=active.item(c.position,"use")
    near_event=""
    if not item.is_empty():
        if item.kind=="door":
            var to=item.item.link.b
            near_event="F  "+str(ledger.sites.nodes[to].n) if ledger.allowed(item.item.link) else "受阻 · "+str(ledger.sites.nodes[to].n)
        elif item.kind=="work":
            if ledger.current=="A02" and item.item.flag=="a" and ledger.have("a") and is_instance_valid(active.load_rail):
                var deck_stopped:bool=absf(active.load_rail.position.y-(active.b.floor-88.))<.8
                near_event="踏板停稳；沿近侧跳上。" if deck_stopped else "先等踏板停稳。"
            else:
                near_event=({"a":"Q  断开绷线","b":"E  跟过承力棺绳","c":"C  移空载","x":"R  阻断缄仪者"}).get(item.item.flag,"F  检视 / 操作")
        elif item.kind=="ash_intake":near_event="F  检视排灰口"
        elif item.kind=="choice":near_event="F  "+str(ledger.spec.ends[int(str(item.item.flag).right(1))-1].n)
        else:near_event="F  察看"
    elif ledger.current=="F02":near_event="V 选载束    C  转负"
func interact(how:String):
    var item=active.item(c.position,how)
    if item.is_empty():return
    if item.kind=="door" and how=="use":
        var g=item.item.link
        if not item.item.node.may_cross() or not ledger.allowed(g):
            announce(ledger.unavailable(g))
            mix.cue("wrong",item.item.at,0.,time,not qa_mute)
            return
        if ledger.transit(g):
            var before=c.position
            begin_room(g.b,g.a,g.id)
            mix.cue("enter",c.position,0.,time,not qa_mute)
            if g.id in ledger.spec.short:announce("走过此前从另一面打开的检修路。",90)
            route_report.append([time,g.a,g.b,g.id,before.x,before.y,c.position.x,c.position.y])
        return
    if item.kind=="look" and how=="use":
        announce("不是死者的手。黑车去白堂北面的检证处。",196)
        mix.cue("lead",item.item.at,-.2,time,not qa_mute)
        return
    if item.kind=="ash_intake" and how=="use":
        if stage.white2!=null and stage.white2.has_method("inspect_ash_intake"):
            var first_inspection:bool=not bool(stage.white2.diagnostic_toggled)
            stage.white2.inspect_ash_intake(first_inspection)
            route_report.append([time,ledger.current,"ash_intake_inspection",first_inspection])
            announce("炉下仍暖。灰道通往返炉井。",132)
            mix.cue("lead",item.item.at,-.17,time,not qa_mute)
        return
    if item.kind=="registry_trace" and how=="use":
        announce("露丝：已收讫。墨还没干，签的是你的猎印。",186)
        mix.cue("lead",item.item.at,-.1,time,not qa_mute)
        route_report.append([time,ledger.current,"registry_clue","named_dead_list"])
        return
    if item.kind=="trace" and how=="use":
        var clue=str(ledger.spec.nodes[ledger.zone()].p)
        announce(clue,184)
        mix.cue("relieve",c.position,.0,time,not qa_mute)
        return
    if item.kind=="choice" and how=="use":
        var k=str(item.item.flag)
        if ledger.finish(k):
            stage.set_phase(1.,k)
            if k=="E3":active.collapse_support()
            mix.timbre(active.b.layout,weather,k)
            mix.cue("stop",c.position,.0,time,not qa_mute)
            var aftermath=ledger.spec.aftermath[k]
            announce(str(aftermath.impact[0])+"  "+str(aftermath.impact[2]),255)
            for gate in active.portal_choices:gate.node.seek_open(ledger.allowed(gate.link),true)
        else:
            announce("先亲眼确认援助、旧岩与退路。"+"  "+str(Array(ledger.counts)),123)
        return
    if item.kind=="load" and how=="carry":
        var to=int(item.item.flag)
        if ledger.transfer(load_index,to):
            stage.move_weight(load_index,to)
            active.run_lift()
            announce("现载：原座 %d / 西炉 %d / 东岩 %d"%Array(ledger.counts),115)
            mix.cue("load",c.position,-.2,time,not qa_mute)
        else:
            announce("承点未准备、这条已在此或超过两束。退回原座。")
        return
    if item.kind=="work":
        var k=str(item.item.flag)
        var cause=how
        if k=="c" and how=="carry":cause="load"
        if k=="x":return
        if k not in ["a","b","c"] and how!="use":return
        if ledger.act(k,cause):
            if k=="a":
                stage.cut_wire(0);active.run_lift()
            if k=="b":
                rail_power=36
                rail_to=Vector2(active.b.span*.51-164.,active.b.floor-22.)
            if k=="c":
                stage.move_weight(0,1)
                active.run_lift()
            if k=="r":
                stage.set_phase(ledger.phase,"")
            announce(ledger.MILE[k])
            mix.cue("cut" if k=="a" else "grant",c.position,-.2,time,not qa_mute)
            for gate in active.portal_choices:gate.node.seek_open(ledger.allowed(gate.link),true)
        elif (how=="cut" or how=="carry") and ledger.have(k):
            if k=="a":stage.cut_wire(1)
            if k=="c":stage.move_weight(load_index,2)
func root_hit():
    if ledger.current!="X02" or ledger.have("x"):return
    var center=Vector2(active.b.span*.661,active.b.floor)
    if c.position.distance_to(center)>146.:
        return
    if aim_R>0 and time-aim_R<23:return
    aim_R=time
    if root_hazard_phase>=.55 and root_hazard_phase<.82:
        root_health-=1
        mix.cue("guard",center,.0,time,not qa_mute)
        if root_health<=0 and ledger.act("x","break-pressure"):
            stage.cut_wire(0);stage.cut_wire(1)
            stage.set_phase(ledger.phase,"")
            mix.cue("base",center,.0,time,not qa_mute)
            announce(ledger.MILE.x,174)
            for item in active.portal_choices:item.node.seek_open(ledger.allowed(item.link),true)
    else:
        mix.cue("wrong",center,.0,time,not qa_mute)
func root_defense():
    root_hazard_phase=fmod(float(time),125.)/125.
    if ledger.have("x"):return
    var center=Vector2(active.b.span*.57,active.b.floor)
    if (time%125==105) and c.position.distance_to(center)<91.:
        c.velocity.x=-float(right_sign)*241.
        mix.cue("guard",center,.0,time,not qa_mute)
func small_native_probe():
    await get_tree().physics_frame
    var checks=[]
    for k in ["A","B","C","D","E"]:
        mode=k;begin_room("N02","","")
        await get_tree().physics_frame
        c.position=Vector2(369.,active.b.floor-4.)
        for i in range(68):
            await get_tree().physics_frame
            tick(1,"jump" if i==19 else "",1./60.)
        var v=stage.budgets.duplicate()
        v.merge({"foot":[snappedf(c.position.x,.1),snappedf(c.position.y,.1)],"grounded":c.is_on_floor()})
        checks.append(v)
    print("VIVENNE_SMOKE ",JSON.stringify(checks))
    get_tree().quit()
func capture(token:String,extra={}):
    var t=Time.get_ticks_usec()
    await RenderingServer.frame_post_draw
    var spent=Time.get_ticks_usec()-t
    var judge=stage.state_metrics()
    judge.merge({"mode":mode,"foot":[c.position.x,c.position.y],"weather":weather,"room":ledger.current,"frame":time,"wall_to_post_draw_us":spent,"camera":[stage.camera_pos.x,stage.camera_pos.y],"time_is_capture_wait":true})
    if ledger.current=="A02" and is_instance_valid(active.load_rail):
        var actual_rail=active.load_rail
        var ray=PhysicsRayQueryParameters2D.create(c.position-Vector2(0.,7.),c.position+Vector2(0.,42.),2,[c.get_rid()])
        var actual_hit=c.get_world_2d().direct_space_state.intersect_ray(ray)
        judge["A02_pose_held_by_real_rising_body"]=c.is_on_floor() and not actual_hit.is_empty() and actual_hit.get("rid",RID())==actual_rail.get_rid()
        judge["A02_real_rising_body_top_y"]=actual_rail.position.y-10.
    judge.merge(extra)
    if web!=null and user_settings.get("canvas_codec",false):
        web.KNELL_DRAWN(token,JSON.stringify(judge))
        while web.KNELL_CODEC_BUSY():await get_tree().process_frame
    elif web!=null and user_settings.get("compositor_frames",false):
        # Freeze the same logical step while the browser captures its already
        # composited full canvas. Avoid Synchronous RGBA/PNG/GDScript base64
        # readback and transport through Emscripten for this diagnostic.
        web.KNELL_COMPOSITOR(token,JSON.stringify(judge))
        while not web.KNELL_FREE():await get_tree().process_frame
    elif web!=null:
        var img=get_viewport().get_texture().get_image()
        var f=img.save_png_to_buffer() if token.ends_with(".png") else img.save_jpg_to_buffer(.92)
        web.KNELL_FRAME(token,Marshalls.raw_to_base64(f),JSON.stringify(judge))
        while not web.KNELL_FREE():await get_tree().process_frame
    else:
        print("VIVENNE_CAPTURE ",token," ",JSON.stringify(judge))
    return judge
func bench_replay():
    await RenderingServer.frame_post_draw
    var done=[]
    var cold=true
    for k in user_settings.get("modes",["A","B","C","D","E"]):
        weather=0.
        fixed=true
        if (not cold) or mode!=k or ledger.current!="N02":
            mode=k
            begin_room("N02","","")
        cold=false
        c.position=Vector2(562.,active.b.floor-4.)
        for i in range(3):
            await get_tree().physics_frame
            tick(0,"",1./60.)
        for how in user_settings.get("probes",["base","normal-off","probe-left","probe-right","no-locals","night","pan","weight"]):
            stage.set_normals(how!="normal-off")
            stage.set_locals(how!="no-locals")
            stage.use_probe((-1 if how=="probe-left" else 1) if how.begins_with("probe") else 6)
            weather=1. if how=="night" else 0.
            stage.set_weather(weather,true)
            if how=="pan":
                fixed=false
                c.position=Vector2(844.,active.b.floor-60.)
                c.velocity.x=312.
                stage.snap=true
            if how=="weight":stage.set_phase(1.,"E3")
            ui.hide_proof=true
            hold(1./60.)
            await RenderingServer.frame_post_draw
            done.append(await capture(mode+"-"+how+".png",{"probe":how,"fixed":fixed}))
    if web!=null:web.KNELL_COMPLETE(JSON.stringify({"runs":done,"software":RenderingServer.get_current_rendering_method()}))
    else:get_tree().quit()
func input_audit():
    await RenderingServer.frame_post_draw
    if web!=null and user_settings.get("canvas_codec",false):
        web.KNELL_CODEC_START()
        while int(web.KNELL_CODEC_STATE())==0:await get_tree().process_frame
        if int(web.KNELL_CODEC_STATE())<0:
            print("VIVENNE_CODEC_ERROR could not prepare")
            return
    # This optional diagnostic pauses only raster work BETWEEN requested
    # samples. It does not advance, bypass, or relocate the gameplay state.
    # A screenshot only represents its own real post-draw usage, never a clip.
    var checkpoints_only=web!=null and bool(user_settings.get("raster_samples_only",false))
    var initial_preroll=web!=null and bool(user_settings.get("preroll_before_first_frame",false)) and not checkpoints_only
    var chosen_ranges:Array=user_settings.get("active_segment_ranges",[]) if web!=null else []
    var chosen_index=0
    var timing:bool=web!=null and bool(user_settings.get("trace_qa_timing",false))
    var t_start=Time.get_ticks_usec()
    var block_wait_us=0
    var block_logic_us=0
    var delta_floor=10.
    var delta_ceiling=0.
    var physics_check_delta=0.
    if timing:
        print("VIVENNE_QA_BOOT ",JSON.stringify({"engine_args":OS.get_cmdline_args(),"extra_args":OS.get_cmdline_user_args(),"fixed_input_step_seconds":1./60.,"native_physics_tps":Engine.physics_ticks_per_second}))
        web.KNELL_QA_TIME("origin",0,str(ledger.current),0,0,0,false,0.,0.,0.)
    var prior_loop=RenderingServer.render_loop_enabled
    if checkpoints_only or initial_preroll or not chosen_ranges.is_empty():RenderingServer.render_loop_enabled=false
    # Ordered physical key edges from test director, never toggles flags or teleports.
    for it in user_settings.get("inputs",[]):
        var n=int(it[2])
        for j in range(n):
            if not chosen_ranges.is_empty():
                var upcoming=time+1
                while chosen_index<chosen_ranges.size() and upcoming>int(chosen_ranges[chosen_index][1]):chosen_index+=1
                var reveal_draw=chosen_index<chosen_ranges.size() and upcoming>=int(chosen_ranges[chosen_index][0])
                if not checkpoints_only and reveal_draw!=RenderingServer.render_loop_enabled:RenderingServer.render_loop_enabled=reveal_draw
            var waiting=Time.get_ticks_usec() if timing else 0
            await get_tree().physics_frame
            var logic_start=Time.get_ticks_usec() if timing else 0
            tick(int(it[0]),str(it[1]) if j==0 else "",1./60.)
            if timing:
                block_wait_us+=logic_start-waiting
                block_logic_us+=Time.get_ticks_usec()-logic_start
                var process_sample=get_process_delta_time()
                delta_floor=minf(delta_floor,process_sample)
                delta_ceiling=maxf(delta_ceiling,process_sample)
                physics_check_delta=get_physics_process_delta_time()
                if time%60==0:
                    web.KNELL_QA_TIME("each-exact-60",time,str(ledger.current),Time.get_ticks_usec()-t_start,
                        block_wait_us,block_logic_us,RenderingServer.render_loop_enabled,delta_floor,delta_ceiling,physics_check_delta)
                    block_wait_us=0;block_logic_us=0;delta_floor=10.;delta_ceiling=0.
        if it.size()>3:
            var single_actual_draw=false
            if checkpoints_only or initial_preroll:
                RenderingServer.render_loop_enabled=true
                initial_preroll=false
                # Opt-in pure 2D: capture() below still waits for a real
                # fresh post_draw; it need not wait twice for one Canvas.
                # Original behaviour remains for 3D/SubViewport experiments.
                single_actual_draw=mode=="A" and stage.white2!=null and bool(user_settings.get("single_verified_canvas_pass",false))
                if not single_actual_draw:await RenderingServer.frame_post_draw
            var purpose={"render_only_at_requested_checkpoints":checkpoints_only,"single_canvas_wait_still_awaits_post_draw":single_actual_draw}
            if not chosen_ranges.is_empty():
                purpose["segment_no"]=chosen_index+1
                purpose["capture_range"]=chosen_ranges[chosen_index]
                purpose["physics_runs_through_all_unrecorded_intervals"]=true
            var cap_start=Time.get_ticks_usec() if timing else 0
            await capture(str(it[3]),purpose)
            if timing:web.KNELL_QA_TIME("whole-frame-call",time,str(ledger.current),Time.get_ticks_usec()-t_start,
                Time.get_ticks_usec()-cap_start,0,RenderingServer.render_loop_enabled,0.,0.,0.)
            if it.size()>4 and str(it[4])=="paired-no-local":
                # Capture both states from the exact camera and physics
                # frame; turn off actual engine lamps and matching body light.
                var keep=stage.with_locals
                stage.set_locals(false)
                if stage.actor_light!=null:stage.projected_character_lights(c.position,0.)
                var compare_name=str(it[3]).replace("-on.png","-off.png")
                await capture(compare_name,{"fixed_physics_ab":true})
                stage.set_locals(keep)
                if stage.actor_light!=null:stage.projected_character_lights(c.position,0.)
            elif it.size()>4 and str(it[4])=="w02-one-desk-practical-off" and ledger.current=="W02":
                var focus=stage.white2
                assert(focus!=null and focus.has_method("toggle_focus_practical"))
                focus.toggle_focus_practical(false)
                await capture(str(it[3]).replace(".png","-desk-only-off.png"),{"fixed_physics_ab":true,
                    "unaffected_sky_and_second_fixtures":true,"controlled_shadow_family":"real worktable lantern and its original rebound"})
                focus.toggle_focus_practical(true)
            elif it.size()>4 and str(it[4])=="w02-symmetric-probe" and stage.white2!=null and ledger.current=="W02":
                # Exact same physical state and same light node. Only X
                # changes by equal +/- displacement from the registered
                # clamp/lower sash world axis. Never alter gameplay state.
                var gal=stage.white2
                var registered_center:Array=gal.proof.get("clamp_material_center",[])
                assert(registered_center.size()==2,"calibrate on the actual authored clamp window stand")
                var hub_x:float=registered_center[0]
                var hub_y:float=registered_center[1]
                var axis_offset=112.
                var optical_center=Vector2(hub_x,hub_y)
                var w4={"fixed_physics_ab":true,"same_source_center":[hub_x,hub_y],"lateral_distance":axis_offset}
                gal.probe(optical_center-Vector2(axis_offset,0.),.74)
                await capture(str(it[3]).replace(".png","-even-left.png"),w4)
                gal.probe(optical_center+Vector2(axis_offset,0.),.74)
                await capture(str(it[3]).replace(".png","-even-right.png"),w4)
                stage.set_normals(false)
                await capture(str(it[3]).replace(".png","-even-right-flat.png"),w4)
                stage.set_normals(true)
                gal.probe(Vector2.ZERO,.0)
            elif it.size()>4 and str(it[4])=="n02-same-rose-probe" and ledger.current=="N02" and stage.white2!=null:
                var scene2=stage.white2
                var ref:Array=scene2.proof.get("N02_distinct_native_round_aperture",[])
                assert(ref.size()==4,"N02 probe must register to mounted real rose O")
                var mount=Vector2(ref[0],ref[1])
                var shift=Vector2(112.,0.)
                var known={"fixed_physics_ab":true,"N02_mounted_rose_probe_center":[mount.x,mount.y],"equal_abs_side_step":112.,"active_layer":"near arch/mid stone rose/far beyond"}
                scene2.probe(mount-shift,.66)
                await capture(str(it[3]).replace(".png","-registered-left.png"),known)
                scene2.probe(mount+shift,.66)
                await capture(str(it[3]).replace(".png","-registered-right.png"),known)
                stage.set_normals(false)
                await capture(str(it[3]).replace(".png","-same-right-flattened.png"),known)
                stage.set_normals(true)
                scene2.probe(Vector2.ZERO,.0)
            elif it.size()>4 and str(it[4])=="new-layer-probe" and stage.white2!=null:
                # Physics and camera remain untouched; same side-moving
                # PointLight2D reaches the same near/mid/far masks.
                var gallery=stage.white2
                var base=c.position
                gallery.probe(base+Vector2(-116.,-108.),.74)
                await capture(str(it[3]).replace(".png","-side-left.png"),{"fixed_physics_ab":true})
                gallery.probe(base+Vector2(85.,-145.),.74)
                await capture(str(it[3]).replace(".png","-side-right.png"),{"fixed_physics_ab":true})
                stage.set_normals(false)
                await capture(str(it[3]).replace(".png","-side-right-flat.png"),{"fixed_physics_ab":true})
                stage.set_normals(true)
                gallery.probe(Vector2.ZERO,.0)
            if checkpoints_only:RenderingServer.render_loop_enabled=false
    if checkpoints_only or not chosen_ranges.is_empty():RenderingServer.render_loop_enabled=prior_loop
    if web!=null:web.KNELL_COMPLETE(JSON.stringify({"route":ledger.data(),"steps":route_report,"sound":mix.ledger}))

