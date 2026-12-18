extends Node2D
## Fixed step controls are shared by the live game, QA keyboard input and fixed-frame replay.
const G = 556.
const WARD07=preload("res://WarmWard.gd")
const HIGH = preload("res://Gallery.gd").HIGH
const Hit = preload("res://TravelBounds.gd")
const KEYS={KEY_J:"slash",KEY_K:"counter",KEY_I:"guard",KEY_L:"dash",KEY_SHIFT:"dash",KEY_SPACE:"jump",KEY_W:"jump",KEY_UP:"jump",KEY_Q:"swap"}
var art=preload("res://Art.gd").new()
var nave=preload("res://Gallery.gd").new()
var d=preload("res://Blade.gd").new()
var puppet=preload("res://Puppet.gd").new()
var hero=Node2D.new()
var interface0=preload("res://Votive.gd").new()
var trail=preload("res://Sparks.gd").new()
var keeper = []
var effects=true
var inset=false
var ground=G
var stage=0
var iv=0
var soul=7
var ticks=0
var stasis=0
var light=0
var view=0.
var ahead=0.
var latch=""
var expires=0
var cd=0
var dash_cd=0
var camera=Camera2D.new()
var flame
var under
var previous_edge=PackedVector2Array()
var projectiles=[]
var ending=0
var won=false
var recorded=[]
var tally=[]
var follow=0.
var pause0=false
var alarm=0
var landing=0.
var drop_t=0.
var gamepad={}
var music
var sound_bank={}
var audit=false
var quiet_hud=false
var segments=[]
var volume=0.
var risk=0
var strobe=Vector2.ZERO
var trauma=0
var downs=0
var demo=preload("res://TestRun.gd").new()
var frame_info={}
var fatal=false
var level_intro=0
var booster=0
var toll=0
var carried_fire=false
var finish_delay=0
var web_observe07
var ward=WARD07.new()
var refuge=preload("res://ReturnLamp.gd").new()

func _ready():
    refuge.load_slot()
    add_child(nave)
    nave.make(art)
    add_child(ward)
    ward.make(nave)
    nave.set_chapel(true)
    add_child(d)
    d.setup()
    d.source_strike=true
    # Wick-09 everyday player profile. QA may intentionally override
    # these only when an explicit fixed-frame evidence tape is present.
    d.phase3_pilot=true
    d.phase4_pilot=true
    d.phase5_guard=true
    d.phase6_hand=true
    d.phase6_offhand=true
    strict_barrel_p5=true
    add_child(hero)
    hero.z_index=12
    hero.position=Vector2(350,G)
    under=shadow(self,126.)
    under.position=hero.position
    hero.add_child(puppet)
    puppet.position=Vector2(-90,-160)
    puppet.setup(art)
    d.tick(0,"")
    puppet.pose(d,1./60.)
    for i in 3:
        var f=preload("res://Cantor.gd").new()
        add_child(f)
        f.make(self,i,[895.,2595.,4070.][i])
        keeper.append(f)
    add_child(trail)
    trail.world=self
    trail.z_index=49
    flame=art.lamp(self,Vector2.ZERO,215.,Color("fdb960"),0.,77.,10)
    add_child(camera)
    camera.position=Vector2(640,360)
    camera.process_callback=Camera2D.CAMERA2D_PROCESS_PHYSICS
    camera.make_current()
    var hud=CanvasLayer.new()
    hud.layer=7
    add_child(hud)
    hud.add_child(interface0)
    interface0.world=self
    nave.advance(0.,0.,0)
    music=AudioStreamPlayer.new()
    music.stream=preload("res://sound/lesser_litany.wav")
    music.volume_db=-12.
    add_child(music)
    if DisplayServer.get_name()!="headless":music.play()
    for id in ["step1","step2","cut","finish","break","warning","falling","report","draw","unsling","locket","parry","mistimed","rebuttal","answer","swing_a","swing_b","jump","land"]:
        sound_bank[id]=load("res://sound/"+id+".wav")
    add_child(demo)
    if OS.has_feature("web"):
        var w=JavaScriptBridge.get_interface("window")
        if w.wickLiveReceipt!=null:web_observe07=w
    print("WICK:READY")
    demo.prepare(self)
    if not audit and get_tree().has_meta("return_after_fall"):
        get_tree().remove_meta("return_after_fall")
        refuge.resume(self)

func _exit_tree():
    music.stop()

func shadow(parent,size):
    var v=Sprite2D.new()
    parent.add_child(v)
    v.texture=art.falloff
    v.material=ShaderMaterial.new()
    v.material.shader=preload("res://shaders/shadow.gdshader")
    v.scale=Vector2(size,19.)/256.
    v.modulate=Color(.024,.011,.019,.93)
    v.z_index=-11
    return v

func sfx(id,pitch=1.,db=-3.):
    if id in ["step1","step2"]:db=-11.
    if not sound_bank.has(id):return
    if audit:recorded.append([ticks,id,pitch,db])
    if DisplayServer.get_name()=="headless" or audit:return
    var player=AudioStreamPlayer.new()
    player.stream=sound_bank[id]
    player.volume_db=db
    player.pitch_scale=pitch
    add_child(player)
    player.finished.connect(player.queue_free)
    player.play()

func event(id,pos):
    var tick_record=[ticks,id,roundi(pos.x),roundi(pos.y),stage,soul,d.state,d.age_at_step]
    if audit:tally.append(tick_record)
    print("WICK:EVENT ",tick_record)

func _input(e):
    if audit:return
    if e is InputEventKey and e.pressed and not e.echo:
        var key=e.keycode
        if key==KEY_V:
            if not pause0:refuge.tend(self)
            return
        if key==KEY_C:
            if fatal and refuge.stored>=0 and not pause0:
                get_tree().set_meta("return_after_fall",true)
                get_tree().reload_current_scene()
            else:refuge.resume(self)
            return
        if key==KEY_E:enqueue("service");return
        if key==KEY_F2:inset=not inset;interface0.queue_redraw()
        if key==KEY_F3:effects=not effects;trail.wipe()
        if key==KEY_F4:art.normals(not art.normal_enabled)
        if key==KEY_F10:nave.set_chapel(not nave.chapel_on)
        if key==KEY_F9:d.source_strike=not d.source_strike
        if key==KEY_F7:quiet_hud=not quiet_hud;interface0.queue_redraw()
        if key==KEY_F6:nave.glow_on=not nave.glow_on
        if key==KEY_R: get_tree().reload_current_scene();return
        if key==KEY_ESCAPE or key==KEY_P:
            pause0=not pause0
            music.stream_paused=pause0
            interface0.queue_redraw()
        if KEYS.has(key):enqueue(KEYS[key])
    if e is InputEventScreenTouch:
        if e.pressed:
            var action=interface0.button(e.position)
            if action in ["left","right","slash"]:gamepad[e.index]=action
            if action=="restart":get_tree().reload_current_scene()
            elif action!="":enqueue(action)
        else:gamepad.erase(e.index)
    if e is InputEventScreenDrag and gamepad.has(e.index) and gamepad[e.index] in ["left","right"]:
        gamepad[e.index]="left" if e.position.x<152 else "right"

func enqueue(action):
    if pause0 or action in ["left","right"]:return
    if action=="service":ward.accept(self);return
    latch=action
    expires=12 if action!="swap" else 9

func _physics_process(_dt):
    if audit or pause0:return
    var ax=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or "right" in gamepad.values())-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or "left" in gamepad.values())
    d.walk_pilot=Input.is_key_pressed(KEY_CTRL)
    var hold=Input.is_key_pressed(KEY_J) or "slash" in gamepad.values()
    advance(ax,hold)
    if web_observe07!=null:
        web_observe07.wickLiveReceipt(JSON.stringify({"step":ticks,"x":hero.position.x,"y":hero.position.y,
            "axis":ax,"walk":d.walk_pilot,"mode":d.state,"carry":d.carrying,"face":d.facing,"phase3":d.phase3_pilot,
            "phase4":d.phase4_pilot,"phase5":strict_barrel_p5,"phase6":d.phase6_hand and d.phase6_offhand,"stage":stage,"hp":soul,"fatal":fatal,"fire":nave.picked,
            "ward":ward.visited,"warm":ward.warm,"door":ward.seat.unlocked,
            "seat":ward.seat.entered,"screen":ward.seat.witnessed,"slot":refuge.stored,
            "lift":ward.seat.verdict.custody.lift,"carry_x":ward.seat.verdict.custody.freight_x,
            "dock":ward.seat.verdict.custody.docked,"respond":ward.seat.verdict.custody.sitter.attend,
            "recovering":ward.seat.verdict.custody.sitter.warmth}))

func on_clear(index):
    stage=index+1
    event("death_"+str(index),keeper[index].position)
    level_intro=108
    if stage==3:
        ending=1
        won=true
        projectiles.clear()
        sfx("answer",.73,0.)

func wave(point,direction,large):
    projectiles.append([point,direction*(7.1 if large else 5.2),0])
    impact(point,3,Color("ff8053"))
    sfx("finish",.63,0.)

func meets_guard(foe)->bool:
    if iv>0 or not d.sword_guard_active() or foe.orient*d.facing>=0.:return false
    var forearm:PackedVector2Array=foe.guardable_shape()
    if forearm.size()!=2:return false
    var guard0=puppet.to_global(puppet.blade.guard)
    var edge0=puppet.to_global(puppet.blade.tip)
    var points=Geometry2D.get_closest_points_between_segments(guard0,edge0,forearm[0],forearm[1])
    if points.size()!=2 or points[0].distance_to(points[1])>7.0:return false
    d.absorb_guard()
    event("sword_block",points[0].lerp(points[1],.5))
    sfx("parry",.82,-4.)
    return true

func hit_hero(side):
    if iv>0 or fatal or won:return
    iv=62
    soul=maxi(soul-1,0)
    event("hurt",hero.position)
    sfx("mistimed",.88,-1.)
    if d.state!="air":
        if d.state in ["stow","draw","unlock"]:d.carrying=d.armed
        d.start_move("flinch")
    impact(hero.position+Vector2(0,-87.),2,Color("ff5557"))
    stasis=5
    if soul==0:
        ending=1
        fatal=true
        sfx("falling",.48,-6.)

func impact(pos,force,tint):
    strobe=pos
    trauma=force+3
    flame.position=pos
    flame.color=tint
    flame.energy=1.28+force*.37 if effects else 0.
    if effects:trail.spray(pos,force,tint)
    light=7

var shot09={}
var strict_barrel_p5=false

func resolve_hits():
    var edge=PackedVector2Array([puppet.to_global(puppet.blade.guard),puppet.to_global(puppet.blade.tip)])
    if previous_edge.is_empty():previous_edge=edge
    if effects and d.swing>0:trail.streak(edge,d.action_id,d.swing)
    if d.firing:
        cd=71
        var muzzle=puppet.to_global(puppet.blade.emitter)
        var end=muzzle+Vector2(d.facing*461.,sin(deg_to_rad(d.gun))*461.)
        if strict_barrel_p5:
            var axis0=(puppet.to_global(puppet.blade.emitter+puppet.blade.muzzle_basis)-muzzle).normalized()
            end=muzzle+axis0*461.
        shot09={"muzzle":[muzzle.x,muzzle.y],"end":[end.x,end.y],"candidate":[]}
        if effects:trail.shot(muzzle,end)
        event("shot",muzzle)
        impact(muzzle,1,Color("ffcc7f"))
        for f in keeper:
            if f.hp<=0 or f.phase=="vigil":continue
            var check=Hit.segment_box_interval(muzzle,end,f.box())
            if strict_barrel_p5:
                var b0=f.box()
                shot09.candidate.append({"i":f.index,"phase":f.phase,"age":f.age,"hp":f.hp,"box":[b0.position.x,b0.position.y,b0.end.x,b0.end.y],"interval":[check.x,check.y]})
                if check.x<0.:continue
            elif check.x<0. and f.box().grow(14.).has_point(muzzle)==false:
                var palm=puppet.to_global(puppet.blade.gunhand)
                check=Hit.segment_box_interval(palm,end,f.box())
                if check.x<0.:continue
            var counter=f.can_break()
            var c=muzzle.lerp(end,maxf(0.,check.x))
            f.wound(21 if counter else 7,5.5 if counter else 1.,d.facing,counter)
            if counter:
                if strict_barrel_p5:d.snap_absorb=d.age_at_step
                else:d.deflect_frame=d.at
                stasis=7
                toll=85
                carried_fire=true
                sfx("parry",1.,-1.)
                event("intercept",c)
                impact(c,4,Color("ffdc9d"))
                cd=16
            else: event("bullet",c)
            break
    if d.swing>0:
        for f in keeper:
            if f.hp==0 or f.last_hit==d.action_id or f.phase=="vigil":continue
            var query=Hit.current_sweep(previous_edge,edge,f.old_box,f.box(),[],4.6)
            if query.verified and d.source_strike and d.donor_tick>=0.:
                # Swept old blade can cross the foe while the actual drawn
                # blade is already behind our hat. A current forward blade
                # segment must also reach the contact box in source mode.
                var axis_now=edge[1]-edge[0]
                var front_visible=axis_now.x*d.facing>=22.
                var contact=Hit.segment_box_interval(edge[0].lerp(edge[1],.22),edge[1],f.box())
                if not front_visible or contact.x<0.:continue
                query.point=edge[0].lerp(edge[1],.22+.78*maxf(contact.x,0.))
            if query.verified:
                var exposed=f.phase=="broken"
                var grade=mini(d.swing,3)
                var value=([0,22,21,41][grade]+booster)*(2 if exposed else 1)
                f.last_hit=d.action_id
                event("blade_"+str(grade),query.point)
                f.wound(value,[0.,4.1,4.7,8.9][grade],d.facing)
                sfx("cut",[1.,1.06,1.23,.79][grade],-1.)
                stasis=([0,2,2,3] if d.source_strike and d.donor_tick>=0. else [0,3,3,6])[grade]
                if exposed:stasis+=2
                impact(query.point,grade+int(exposed),Color("ffac60") if grade<3 else Color("fff0b2"))
    previous_edge=edge

func move_step(ax,hold):
    var cmd=latch
    if cmd=="counter" and cd>0 or cmd=="dash" and dash_cd>0:cmd=""
    if cmd=="" and hold:cmd="slash"
    var p=hero.position
    var from=hero.position
    var barrier=[1210.,2980.,4440.,4440.][stage]
    if stage==3:barrier=ward.bound(p.x)
    var door=3050. if stage==2 and keeper[2].phase!="vigil" else 100.
    var stair=ward.seat.verdict.stair
    var stair_lane:bool=stage==3 and stair.active
    if stair_lane:
        var limits:Vector2=stair.bounds()
        door=limits.x
        barrier=limits.y
    var room=barrier-p.x if d.facing>0 else p.x-door
    for f in keeper:
        var gap=(f.position.x-p.x)*d.facing
        if f.hp>0 and gap>=0 and absf(p.y-G)<64. and cmd!="dash":
            room=minf(room,maxf(0.,gap-f.safe_space()))
    if ax!=0 and ax!=d.facing and cmd in ["slash","dash","counter","guard"] and d.is_free():cmd=""
    if cmd=="jump" and drop_t>3.1:cmd=""
    var change=d.play(ax,cmd,room)
    if change[1]:
        if cmd=="dash":dash_cd=40
        latch=""
        expires=0
    if expires>0:
        expires-=1
        if expires<=0:latch=""
    p.x=clampf(p.x+change[0],door,barrier)
    for f in keeper:
        if f.hp<=0 or d.state=="drift" or absf(p.y-G)>85.:continue
        var stop=f.safe_space()
        if (from.x-f.position.x)*(p.x-f.position.x)<=0. or absf(p.x-f.position.x)<stop:
            p.x=clampf(f.position.x+(stop if from.x>f.position.x else -stop),door,barrier)
    if d.state=="air":
        p.y=ground+d.y
        if d.age_at_step>23 and d.age_at_step<49:
            for l in ward.ledges(HIGH):
                if p.x>=l[0] and p.x<=l[1] and from.y<l[2] and p.y>=l[2]:
                    p.y=l[2]
                    ground=p.y
                    d.y=0.
                    d.age=48
                    drop_t=0.
    elif not stair_lane:
        var sup=G
        for l in ward.ledges(HIGH):
            if p.x>=l[0] and p.x<=l[1] and from.y<=l[2]+1.:sup=minf(sup,l[2])
        if ground<sup:
            drop_t+=.79
            ground=minf(ground+drop_t,sup)
            if ground==sup:
                sfx("land")
                drop_t=0.
        p.y=ground+d.y
    if stair_lane:
        ground=stair.ground_at(p.x,ground)
        p.y=ground+d.y
        drop_t=0.
        stair.walk(self,p)
    if not nave.picked and absf(p.x-1822.)<69. and p.y<=356.:
        nave.picked=true
        event("chime",p)
        booster=5
        toll=120
        carried_fire=true
        soul=mini(7,soul+2)
        sfx("answer",1.,-1.)
    hero.position=p
    hero.scale.x=d.facing
    puppet.pose(d,1./60.)
    hero.modulate=Color(1.,.48,.47) if iv>=55 else Color.WHITE
    under.position=Vector2(p.x,ground)
    under.modulate.a=.89-.52*smoothstep(0.,115.,ground-p.y)
    if d.state=="drift" and d.age_at_step>=3 and d.age_at_step<18:iv=maxi(iv,3)
    for id in d.sound_ids:sfx(id)

func advance(ax,hold):
    if pause0:return
    ticks+=1
    if ending>0:ending+=1
    if toll>0:toll-=1
    if stasis>0:
        stasis-=1
        return
    if level_intro>0:level_intro-=1
    if light>0:
        light-=1
        flame.energy*=.64
    if iv>0:iv-=1
    if cd>0:cd-=1
    if dash_cd>0:dash_cd-=1
    if not fatal:
        for f in keeper:
            if f.visible and (toll==0 or f.hp<=0 or ticks%2==0 or f.phase=="vigil"):f.step(hero.position)
            else:f.old_box=f.box()
        move_step(ax,hold)
        resolve_hits()
        for f in keeper:
            if f.blow(hero.position.x,hero.position.y) and not meets_guard(f):hit_hero(f.orient)
        for q in projectiles.duplicate():
            q[0].x+=q[1]
            q[2]+=1
            if q[2]>=89 or absf(q[0].x-hero.position.x)<25. and hero.position.y>G-47.:
                if q[2]<89:hit_hero(signf(q[1]))
                projectiles.erase(q)
    else:
        hero.modulate.a=1.-smoothstep(5.,54.,ending)
    follow=lerpf(follow,ax*84.,.046)
    ward.step(self)
    refuge.step(self)
    var target=clampf(hero.position.x-550.+follow,0.,(6610. if ward.seat.unlocked else 4800.) if ward.visited else 3370.)
    view=lerpf(view,target,.093)
    camera.position.x=640.+view
    var desired_y:=360.+(clampf(hero.position.y-535.,0.,252. if ward.seat.verdict.stair.leg==1 else 180.) if ward.seat.verdict.stair.active else 0.)
    camera.position.y=lerpf(camera.position.y,desired_y,.11)
    nave.advance(view,ticks/60.,stage)
    # Existing screen-space vignette follows both axes; keep its shader/gains.
    nave.tints.position.y=camera.position.y-360.
    nave.toll(toll,stage)
    trail.act()
    interface0.queue_redraw()

