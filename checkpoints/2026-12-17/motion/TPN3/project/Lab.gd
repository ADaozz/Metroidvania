extends Node2D
## The Ninth Knell · independent hybrid rig study
## Fixed camera. --test builds detailed native logic traces only.
## --take=study / duel / mirror records the same controller via post-draw.
class Traveler extends Node2D:
    var dead=false
    var duet={"fx_on":false}
    var hp=100
    var attacked=-1
    var impact_heading=0
    func receive(damage,dir,where):
        hp-=damage
        attacked=get_parent().drive.at
        impact_heading=dir
        return true

const STAGE=preload("res://Nave.gd")
const ATMOS=preload("res://Atmos.gd")
const TRAVEL=preload("res://TravelBounds.gd")
const STEP=1./60.
var art
var nave
var hero=Traveler.new()
var puppet=preload("res://Puppet.gd").new()
var drive=preload("res://Motion.gd").new()
var dbg=preload("res://Instrument.gd").new()
var actor_proxy=Node2D.new()
var foe
var shadow
var film=""
var mode=0
var run_test=false
var grip_probe=false
var floor_probe=false
var hat_probe=false
var hat_requested:Array[int]=[]
var run_probe=false
var contact_umbra={}
var recoil=0.
var streaming=false
var written=0
var limit=0
var started=false
var window
var desired=[]
var messages=[]
var profile={}
var staged=false
var running=true
var still=0
var stopped=false
var plan={}
var cue=""
var event_list=[]
var recent=[]
var sound_files={}
var sounds=[]
var sound_index=0
var key_buffer=[]
var cached=false
var primary_start=268.
var input_sources={}
var cadence=[]
var contact_log=[]
var blocked=false
var last_hit={}
var last_press=""
var quick_step=false
var snapshot_interval=0
var debug_sequence=false
var requested_last=0
var closing=false
var booth
var vignette
var pause_ticks=0
var frozen_shot={}
var queued_order=""
var impact_cursor=0
var exchange={}
var preceding_blade=PackedVector2Array()
var frame_blade=PackedVector2Array()
var preceding_foe=Rect2()
var prior_reprise=0
var travel_contact={}
var proof_node=false
var proof_shift=0.
var qa_finish_gap=166.

func _ready():
    for flag in OS.get_cmdline_user_args():
        if flag=="--test":run_test=true
        elif flag=="--node-proof":proof_node=true
        elif flag=="--proof-h-clear":proof_shift=130.
        elif flag.begins_with("--qa-finish-gap="):qa_finish_gap=clampf(float(flag.trim_prefix("--qa-finish-gap=")),85.,250.)
        elif flag.begins_with("--take="):film=flag.trim_prefix("--take=")
        elif flag.begins_with("--mode="):mode=int(flag.trim_prefix("--mode="))
        elif flag.begins_with("--capture="):
            for item in flag.trim_prefix("--capture=").split(","):desired.append(int(item))
        elif flag.begins_with("--limit="):requested_last=int(flag.trim_prefix("--limit="))
        elif flag=="--mix-views":debug_sequence=true
        elif flag=="--probe":grip_probe=true
        elif flag=="--plant":floor_probe=true
        elif flag=="--hat-probe":hat_probe=true
        elif flag.begins_with("--hat-at="):
            for n in flag.trim_prefix("--hat-at=").split(","):hat_requested.append(int(n))
        elif flag=="--run-probe":run_probe=true
    if run_test and film.is_empty():film="study"
    art=preload("res://Art.gd").new()
    nave=STAGE.new()
    nave.name="OriginalB01"
    add_child(nave)
    nave.build(art,true)
    nave.set_process(false)
    # Preserve the original Web illumination. Suppress all particle emitters.
    for n in nave.find_children("*","CPUParticles2D",true,false):
        n.emitting=false
        n.visible=false
    for n in nave.find_children("*","GPUParticles2D",true,false):
        n.emitting=false
        n.visible=false
    hero.name="Hunter"
    add_child(hero)
    actor_proxy.name="Facing"
    hero.add_child(actor_proxy)
    puppet.name="C01Binding"
    actor_proxy.add_child(puppet)
    puppet.position=Vector2(-90,-160)
    puppet.setup(art)
    add_child(drive)
    drive.setup()
    drive.lane_solids=nave.supports
    add_child(dbg)
    dbg.setup(puppet,drive)
    shadow=ATMOS.contact(self,art,126.,.8)
    shadow.position=Vector2(drive.x,616.)
    for side in ["A","B"]:
        contact_umbra[side]=ATMOS.contact(self,art,32.,0.)
    for i in 12:
        var node=AudioStreamPlayer.new()
        add_child(node)
        node.volume_db=-11.
        sounds.append(node)
    # This is not a postprocessing pass. Isolation only hides the aisle.
    hero.position=Vector2(drive.x,616.)
    configure()
    if proof_shift!=0.:
        assert((proof_node or run_test) and film in ["iaiRoute","finishRoute"])
        drive.x+=proof_shift
    hero.position.x=drive.x
    drive.clean()
    puppet.pose(drive,0.)
    switch(mode)
    if run_test:
        _logic.call_deferred()
        return
    if not film.is_empty() and OS.has_feature("web"):
        window=JavaScriptBridge.get_interface("window")
    if proof_node and window:
        set_process(false)
        set_physics_process(false)
        node_proof_replay.call_deferred()
    else:_show.call_deferred()

func configure():
    limit=532
    match film:
        "clash","return","empty":
            drive.x=454.
            limit=204 if film=="clash" else 281 if film=="return" else 105
        "duel":
            drive.x=274.
            limit=239
        "mirror":
            drive.x=690.
            limit=214
        "parry":
            drive.x=534.
            limit=127
        "late":
            drive.x=534.
            limit=91
        "slice":
            drive.x=483.
            limit=171
        "skin":
            drive.x=268.
            limit=145
        "walk":
            limit=284
        "runStudy":
            drive.x=342.
            limit=256
        "runRef":
            drive.x=342.
            limit=150
        "runRefBoth":
            drive.x=342.
            limit=304
        "airLaneR","airLaneL":
            drive.x=950. if film=="airLaneR" else 330.
            drive.facing=1 if film=="airLaneR" else -1
            limit=91
        "airStudy","airRolling","airRollingRepeat":
            drive.x=342.
            limit=145 if film=="airStudy" else 208
        "runEdge":
            drive.x=1016.
            limit=121
        "thrustRoute","thrustEmpty","finishRoute","restoreFinishLeft":
            drive.x=820. if film=="restoreFinishLeft" else 460.
            if film=="restoreFinishLeft":drive.facing=-1
            limit=215 if film in ["finishRoute","restoreFinishLeft"] else 151
        "iaiRoute","restoreIaiLeft","iaiEarly","iaiEmpty":
            drive.x=806. if film=="restoreIaiLeft" else 474.
            if film=="restoreIaiLeft":drive.facing=-1
            limit=153
        "supportVeer","supportVeerLeft","supportVeerFar","supportVeerEdge","restoreWeaveSecond":
            drive.x=800. if film=="supportVeerLeft" else 1070. if film=="supportVeerEdge" else 480.
            if film=="supportVeerLeft":drive.facing=-1
            limit=215
        "groundFollow","groundFollowLeft","groundFollowEmpty":
            drive.x=800. if film=="groundFollowLeft" else 480.
            if film=="groundFollowLeft":drive.facing=-1
            limit=98
        "offsetLive","offsetMistimed":
            drive.x=480.
            limit=210
        "legJump":
            drive.x=462.
            limit=97
        "pushStep","pushStepFar","pushStepEdge","pushStepLeft":
            drive.x=1070. if film=="pushStepEdge" else 800. if film=="pushStepLeft" else 480.
            if film=="pushStepLeft":drive.facing=-1
            limit=99
        "p2Sky","p2SkyMiss":
            drive.x=470.
            limit=137
        "p2Travel","p2TravelMiss":
            drive.x=526.
            limit=130
        "p2Follow","p2FollowMiss","p2FollowLeft","p2FollowEdge","p2FollowFar":
            drive.x=1070. if film=="p2FollowEdge" else 782. if film=="p2FollowLeft" else 498.
            if film=="p2FollowLeft":drive.facing=-1
            limit=125
        "repriseHit":
            drive.x=448.
            limit=154
        "repriseRepeat":
            drive.x=448.
            limit=228
        "repriseMid":
            drive.x=448.
            limit=154
        "repriseLeft":
            drive.x=827.
            limit=164
        "repriseMiss":
            drive.x=577.
            limit=131
        "repriseEdge":
            drive.x=1049.
            limit=131
        "repriseEdgeLeft":
            drive.x=231.
            limit=152
        "user":
            limit=0
    if requested_last>0:limit=min(limit,requested_last)
    if film!="" and film!="user":print("LAB_TAKE ",film," 60Hz N=",limit," mode=",mode)

func route(i):
    var side=0
    var key=""
    match film:
        "clash":
            if i==2:call_keeper(211.)
            if i==5:key="three"
            if i==142:key="stow"
        "return":
            if i==11:call_keeper()
            if i==16:key="rebut"
            if i==65:key="three"
            if i==215:key="stow"
        "empty":
            if i==8:key="rebut"
        "duel":
            if i==5 or i==74:key="draw"
            if i==41 or i==199:key="stow"
            if i==109:key="three"
        "mirror":
            if i==9:side=-1
            if i==38:key="draw"
            if i==78:key="three"
            if i==168:key="stow"
        "parry","late":
            if i==11:call_keeper()
            if i==(16 if film=="parry" else 34):key="rebut"
            if film=="parry" and i==74:key="three"
        "slice":
            if i==5:key="three"
            if i==126:key="stow"
            if i==9:call_keeper(158.,true)
        "repriseHit","repriseRepeat","repriseMid":
            if i==11:key="reprise"
            if i==32:call_keeper(230. if film=="repriseMid" else 190.)
            if i==111 and film=="repriseRepeat":key="reprise"
            if i==123 and film!="repriseRepeat":key="stow"
        "repriseLeft":
            if i==3:side=-1
            if i==30:key="reprise"
            if i==46:call_keeper(190.)
            if i==134:key="stow"
        "repriseMiss","repriseEdge":
            if i==6:key="reprise"
            if i==109:key="stow"
        "repriseEdgeLeft":
            if i==3:side=-1
            if i==22:key="reprise"
            if i==131:key="stow"
        "runStudy":
            if i>=10 and i<=97:side=1
            if i>=120 and i<=213:side=-1
        "runRef":
            if i>=10 and i<=131:side=1
        "runRefBoth":
            if i>=10 and i<=131:side=1
            if i>=152 and i<=285:side=-1
        "airStudy":
            if i in [6,78]:key="air"
        "airLaneR","airLaneL":
            if i<66:side=1 if film=="airLaneR" else -1
            if i in [29,41]:key="air"
        "airRolling","airRollingRepeat":
            if i>=10 and i<53:side=1
            if i==30:key="air"
            if i>=103 and i<174:side=-1
            if i==132:key="air"
            if film=="airRollingRepeat" and i in [44,149]:key="air"
        "thrustRoute","thrustEmpty","finishRoute","restoreFinishLeft":
            if i==5 and film!="thrustEmpty":call_keeper(qa_finish_gap if (run_test or proof_node) and film in ["finishRoute","restoreFinishLeft"] else 166.,true)
            if i==6:key="draw"
            if i==44:key="spirit_thrust"
            if i==105:key="skyfall_study"
            if i==141 and film in ["finishRoute","restoreFinishLeft"]:key="release_burst"
        "iaiRoute","restoreIaiLeft","iaiEarly","iaiEmpty":
            if i==5 and film!="iaiEmpty":call_keeper(171.,true)
            if i==6:key="draw"
            if i==44:key="iai_stow"
            if i==52 and film=="iaiEarly":key="iai_draw"
            if i==79 and film!="iaiEarly":key="iai_draw"
        "supportVeer","supportVeerLeft","supportVeerFar","supportVeerEdge","restoreWeaveSecond":
            if i==65 and film=="restoreWeaveSecond":call_keeper(127.,true)
            if i==4 and film not in ["supportVeerEdge","restoreWeaveSecond"]:call_keeper(280. if film=="supportVeerFar" else 166.,true)
            if i==6:key="draw"
            if i==44:key="support_veer"
        "groundFollow","groundFollowLeft","groundFollowEmpty":
            if i==5 and film!="groundFollowEmpty":call_keeper(170.,true)
            if i==6:key="draw"
            if i==44:key="ground_follow"
        "offsetLive","offsetMistimed":
            if i==5:call_keeper(202.,false)
            if i==6:key="draw"
            if is_instance_valid(foe) and drive.carrying and foe.state=="wind":
                var when=foe.wind-(12 if film=="offsetLive" else 27)
                if foe.time==when:key="offset_push"
        "legJump":
            if i==10:key="leg_launch_study"
        "pushStep","pushStepFar","pushStepEdge","pushStepLeft":
            if i==4 and film!="pushStepEdge":call_keeper(279. if film=="pushStepFar" else 165.,true)
            if i==6:key="draw"
            if i==42:key="offset_push"
        "p2Sky","p2SkyMiss":
            if i==3 and film=="p2Sky":call_keeper(145.,true)
            if i==6:key="draw"
            if i==45:key="air"
            if i==72:key="skyfall_study"
        "p2Travel","p2TravelMiss":
            if i==10:key="exit_return_study"
            if i==5 and film=="p2Travel":call_keeper(179.,true)
        "p2Follow","p2FollowMiss","p2FollowLeft","p2FollowEdge","p2FollowFar":
            if i==10:key="follow_study"
            if i==5 and film in ["p2Follow","p2FollowLeft","p2FollowFar"]:call_keeper(253. if film=="p2FollowFar" else 179.,true)
        "runEdge":
            if i>=9 and i<=60:side=1
            if i>=76 and i<=91:side=-1
        "skin":
            if i==4:key="three"
            if i==118:key="stow"
        _:
            if i>=30 and i<=107:side=1
            if i>=129 and i<=168:side=-1
            if i==191:side=1
            if i>=211 and i<=217:side=1
            if i==218:key="air"
            if i==289:key="draw"
            if i==327:key="three"
            if i==417:key="stow"
            if i==458:call_keeper()
            if i==463:key="rebut"
    return [side,key]

func call_keeper(gap=137.,hold=false):
    if is_instance_valid(foe):
        remove_child(foe)
        foe.queue_free()
    foe=preload("res://Verger.gd").new()
    foe.name="V31gKeeper"
    add_child(foe)
    foe.setup(self,art,Vector2(drive.x+gap*drive.facing,615.))
    foe.orientation=-drive.facing
    foe.rig.scale.x=-foe.orientation
    foe.set_meta("exercise",hold)
    last_hit.clear()
    hero.hp=100
    hero.attacked=-1

func sound(id,where=null):
    if not sound_files.has(id):
        var file="res://sound/"+id+".wav"
        if not ResourceLoader.exists(file):return
        sound_files[id]=load(file)
    var voice=sounds[sound_index%sounds.size()]
    voice.stream=sound_files[id]
    voice.pitch_scale=1.
    voice.volume_db=-11. if id in ["report","parry","draw","finish","rebuttal"] else -15.
    if not run_test:voice.play()
    sound_index+=1
    event_list.append({"id":id,"level":voice.volume_db,"rate":1.})

func intercept_push(target,charge_base:Vector2,impact:Vector2) -> bool:
    # This gets called only from the existing strike's verified torso
    # overlap, not from an enemy wind-up timer. Intercept the represented
    # charge line; no undocumented exact enemy weapon mesh is invented.
    if drive.state!="offset_push" or drive.swing!=10 or frame_blade.size()!=2 or last_hit.has(10):return false
    var point=Geometry2D.segment_intersects_segment(charge_base,impact,frame_blade[0],frame_blade[1])
    if point==null:return false
    last_hit[10]=drive.at
    var before=[target.state,target.hp,target.nerve]
    target.stun(33,true)
    contact_log.append([drive.at,10,point.x,point.y])
    exchange={"before":before,"after":[target.state,target.hp,target.nerve],"arc":10,
        "stop":0,"kind":"actual_charge_line_intercept","from":[charge_base.x,charge_base.y],"to":[impact.x,impact.y]}
    sound("parry")
    return true

func near_miss(impact):
    pass
func vanquished(target,kind):
    pass

func switch(n):
    mode=n
    dbg.set_mode(n)
    nave.visible=n!=3
    shadow.visible=n!=3
    for shade in contact_umbra.values():shade.visible=n!=3
    if is_instance_valid(foe):foe.visible=n!=3

func resolve_stroke():
    var h=puppet.blade
    var idx=drive.at
    var fired=drive.state=="rebut" and drive.age_at_step==19
    if fired:drive.parry_phase="ordinary" if is_instance_valid(foe) and foe.hp>0 else "miss"
    if not is_instance_valid(foe) or foe.hp<=0:return
    if mode==3:foe.visible=false
    if not foe.get_meta("exercise") or foe.state not in ["vigil","pace"]:
        foe.advance(STEP)
    if drive.state in ["reprise","follow_study","exit_return_study","skyfall_study","offset_push","iai_draw","iai_cut","spirit_thrust","release_burst","support_veer","ground_follow"]:
        resolve_reprise()
    elif h.armed and drive.swing>0:
        var target=puppet.to_local(foe.heart())
        if not last_hit.has(drive.swing) and h.swept_ring(target,27.):
            last_hit[drive.swing]=idx
            var before=[foe.state,foe.hp,foe.nerve]
            foe.wound([0,12,16,31][drive.swing],[0,12,16,38][drive.swing],drive.facing,"cut")
            pause_ticks=[0,2,3,5][drive.swing]
            impact_cursor=drive.swing
            exchange={"before":before,"after":[foe.state,foe.hp,foe.nerve],"arc":drive.swing,"stop":pause_ticks}
            foe.register_contact(drive.swing,drive.facing)
            contact_log.append([idx,drive.swing,target.x,target.y])
            sound("cut")
    elif drive.state!="three":last_hit.clear()
    if fired:
        var i=foe.is_counterable()
        var chamber=puppet.to_local(foe.heart())
        var line=h.emitter-h.gunhand
        var focus=Geometry2D.get_closest_point_to_segment(chamber,h.gunhand,h.emitter+line.normalized()*290.)
        var hits=focus.distance_to(chamber)<=45.
        if not hits:
            drive.parry_phase="miss"
        elif i:
            foe.stun(77,true)
            drive.deflect_frame=idx
            drive.parry_phase="counter"
            sound("rebuttal")
            sound("parry")
        elif foe.state in ["wind","strike"]:
            drive.parry_phase="mistimed"
            sound("mistimed")
        else:
            drive.parry_phase="ordinary"
            foe.wound(4,5,drive.facing,"report")
    var dt=drive.at-drive.deflect_frame
    if drive.deflect_frame>=0 and dt<9 and dt>=0:
        var push=[0.,2.2,5.7,6.8,4.2,2.4,.8,-.6,0.][dt]
        foe.rig.rotation=drive.facing*push*.009

func resolve_reprise():
    var k=drive.swing
    if not puppet.blade.armed or k<4 or k>20:return
    if last_hit.has(k):return
    var current_target:Rect2=foe.hurtbox()
    var old=preceding_blade if prior_reprise==k and preceding_blade.size()==2 else frame_blade
    var old_foe=preceding_foe if prior_reprise==k and preceding_foe.size.x>0. else current_target
    var entry=TRAVEL.current_sweep(old,frame_blade,old_foe,current_target,nave.supports,5.5)
    if not entry.verified:return
    var inside:Vector2=entry.point
    var n_mask:Dictionary={}
    var n_pose:Dictionary={}
    if drive.state=="release_burst" and k in [13,14,15]:
        n_mask=foe.visible_contact(frame_blade[0],frame_blade[1])
        if n_mask.is_empty():return
        inside=n_mask.point
        n_pose={"art":foe.body.get_meta("art"),"frame":foe.body.frame,"body_position":foe.body.position,
            "rotation":foe.rig.rotation,"rig_position":foe.rig.position}
    travel_contact={"point":[inside.x,inside.y],"sweep_t":entry.subframe,"steps":entry.checks,"occluded":entry.occluded,
        "a":[frame_blade[0].x,frame_blade[0].y],"b":[frame_blade[1].x,frame_blade[1].y],
        "previous_a":[old[0].x,old[0].y],"previous_b":[old[1].x,old[1].y],
        "rect":[current_target.position.x,current_target.position.y,current_target.size.x,current_target.size.y],
        "actor_distance":absf(foe.position.x-drive.x),"arc":k,"frame":drive.at}
    last_hit[k]=drive.at
    if k==12 and drive.state=="spirit_thrust":drive.thrust_connected=true
    if k==9 and drive.state=="skyfall_study":drive.sky_contact_confirmed=true
    var before=[foe.state,foe.hp,foe.nerve]
    foe.wound(11 if k in [19,20] else 17 if k in [6,18] else 13 if k==4 else 26,15 if k in [19,20] else 19 if k in [6,18] else 14 if k==4 else 44,drive.facing,"cut")
    pause_ticks=0 if k==9 and drive.y<-.01 else 2 if k!=5 else 3
    impact_cursor=k
    exchange={"before":before,"after":[foe.state,foe.hp,foe.nerve],"arc":k,"stop":pause_ticks}
    foe.register_contact(2 if k==6 else 1 if k==4 else 3,drive.facing)
    if not n_pose.is_empty():
        var now=foe.visible_contact(frame_blade[0],frame_blade[1])
        if now.is_empty():
            art.bind(foe.body,n_pose.art,Vector2(.5,1),int(n_pose.frame))
            foe.body.position=n_pose.body_position
            foe.rig.rotation=n_pose.rotation
            foe.rig.position=n_pose.rig_position
            now=foe.visible_contact(frame_blade[0],frame_blade[1])
        assert(not now.is_empty())
        travel_contact["visible_gate"]=n_mask
        travel_contact["display_contact"]=now
    contact_log.append([drive.at,k,inside.x,inside.y])
    sound("cut")

func simulate(side,key):
    travel_contact={}
    event_list=[]
    contact_log=[]
    exchange={}
    if pause_ticks>0 and not frozen_shot.is_empty():
        if key!="":queued_order=key
        pause_ticks-=1
        var hold=frozen_shot.duplicate(true)
        hold.frame=drive.at
        hold.events=[]
        hold.input=[side,key]
        hold.contacts=[]
        hold.exchange={}
        if hold.has("reprise_contact"):hold.erase("reprise_contact")
        hold.stop=impact_cursor
        dbg.sync()
        drive.end_tick()
        return hold
    if queued_order!="":
        if key=="":key=queued_order
        queued_order=""
    drive.lane_actor=foe.global_position if is_instance_valid(foe) and foe.hp>0 else Vector2.INF
    drive.tick(side,key)
    # Injury is initiated only by the live Verger collider. Keep the feet
    # locked. During a swing the ribs resist most of the interruption.
    var elapsed=drive.at-hero.attacked
    recoil=0.
    if hero.attacked>=0 and elapsed>0 and elapsed<12:
        var severity=.48 if drive.swing>0 else 1.
        if drive.lock>.0 or drive.pistol>.10:severity*=.38
        var hit=[0.,.68,1.,.92,.70,.46,.23,.04,-.07,-.08,-.04,-.01][elapsed]
        recoil=severity*hit*float(hero.impact_heading*drive.facing)
        drive.pitch+=.11*recoil
        drive.look+=.106*recoil
        drive.torque+=.09*recoil
        drive.impulse+=recoil
        drive.hips+=Vector2(recoil*1.2,absf(recoil)*2.1)
        drive.collar.x+=recoil*.7
        drive.main.x+=recoil*5.
        drive.alt.x+=recoil*4.
    hero.position=Vector2(drive.x,616.+drive.y)
    actor_proxy.scale.x=drive.facing
    puppet.pose(drive,STEP)
    if drive.state in ["leg_launch_study","spirit_lift"] and drive.age_at_step<=8:
        var center:Array=puppet.supports.body
        if drive.leg_launch.has("com_y"):
            drive.leg_launch.com_delta_y=float(center[1])-float(drive.leg_launch.com_y)
        drive.leg_launch.com_y=center[1]
    var height=clampf(-drive.y/134.,0.,1.)
    shadow.position=Vector2(drive.x+drive.hips.x*drive.facing*.79,615.8)
    shadow.scale=Vector2(107.+42.*height,15.+4.*height)/256.
    shadow.self_modulate.a=.63-.44*height
    # Contact follows the actual solved sole, separately from the soft
    # body shadow. A lifted foot loses its local darkening immediately.
    for k in ["A","B"]:
        var f=puppet.supports.feet[k]
        var gap=clampf(f.floor_gap/8.,0.,1.)
        var spot=contact_umbra[k]
        spot.position=Vector2((f.heel[0]+f.toe[0])*.5,615.8)
        spot.scale=Vector2(33.+14.*gap,6.+6.*gap)/256.
        spot.self_modulate.a=.67*(1.-gap)*(1.-gap)
    nave._process(STEP)
    for id in drive.sound_ids:sound(id)
    if drive.state in ["reprise","follow_study","exit_return_study","skyfall_study","offset_push","iai_draw","iai_cut","spirit_thrust","release_burst","support_veer","ground_follow"]:
        if drive.age_at_step==0:
            # Buffered repeats may go straight from the old reprise into a
            # new one with no idle sample. Latches belong to the invocation.
            last_hit.erase(13)
            last_hit.erase(14)
            last_hit.erase(15)
            last_hit.erase(16)
            last_hit.erase(17)
            last_hit.erase(12)
            last_hit.erase(11)
            last_hit.erase(10)
            last_hit.erase(9)
            last_hit.erase(8)
            last_hit.erase(7)
            last_hit.erase(6)
            last_hit.erase(4)
            last_hit.erase(5)
            prior_reprise=0
        frame_blade=PackedVector2Array([puppet.to_global(puppet.blade.guard),puppet.to_global(puppet.blade.tip)])
    resolve_stroke()
    if drive.state in ["reprise","follow_study","exit_return_study","skyfall_study","offset_push","iai_draw","iai_cut","spirit_thrust","release_burst","support_veer","ground_follow"]:
        preceding_blade=frame_blade
        preceding_foe=foe.hurtbox() if is_instance_valid(foe) else Rect2()
        prior_reprise=drive.swing
    else:
        prior_reprise=0
    if debug_sequence:
        var i=drive.at
        var target=1
        if i<30 or (i>=131 and i<=143) or (i>=365 and i<377):target=5
        elif (i>=50 and i<126) or (i>=181 and i<284) or (i>=341 and i<365) or (i>=380 and i<413):target=4
        elif (i>=285 and i<318) or (i>=416 and i<433) or (i>=462 and i<505):target=2
        elif (i>=318 and i<324) or (i>=433 and i<448):target=3
        if film=="runStudy":target=5 if i<10 else 1 if i<38 else 4
        if film.begins_with("reprise"):
            target=2 if drive.state in ["draw","stow"] else 6 if drive.state=="reprise" and drive.age_at_step<51 else 4
        if target!=mode:switch(target)
    dbg.sync()
    var report=drive.record()
    report.merge(puppet.record())
    report.events=event_list.duplicate()
    report.contacts=contact_log.duplicate()
    report.input=[side,key]
    report.debug=mode
    report.stop=0
    report.injury=recoil
    report.exchange=exchange.duplicate(true)
    if drive.at==0:report.mesh=puppet.snap_map
    report.enemy={}
    if is_instance_valid(foe):
        report.enemy={"state":foe.state,"age":foe.time,"hp":foe.hp,"window":foe.is_counterable(),"frame":foe.body.frame,"target_hp":hero.hp,"target_x":foe.position.x}
    if drive.state in ["three","reprise","follow_study","exit_return_study","skyfall_study","offset_push","iai_draw","iai_cut","spirit_thrust","release_burst","support_veer","ground_follow"]:report["attack"]=drive.swing
    if drive.state in ["reprise","follow_study","exit_return_study","skyfall_study","offset_push","iai_draw","iai_cut","spirit_thrust","release_burst","support_veer","ground_follow"]:
        report["strike_geometry"]=[[frame_blade[0].x,frame_blade[0].y],[frame_blade[1].x,frame_blade[1].y]]
        if not travel_contact.is_empty():report["reprise_contact"]=travel_contact.duplicate(true)
    if pause_ticks>0:frozen_shot=report.duplicate(true)
    drive.end_tick()
    return report

func _logic():
    var file=FileAccess.open("user://"+film+".jsonl",FileAccess.WRITE)
    var count=0
    var shots=0
    for i in limit:
        var c=route(i)
        var s=simulate(c[0],c[1])
        file.store_line(JSON.stringify(s,"",false,true))
        if s.weapon.held:count+=1
        if s.weapon.held_pistol:shots+=1
    file.close()
    print("LAB_NATIVE_LOGIC_ONLY N=",limit," held=",count," gun=",shots," trace=",ProjectSettings.globalize_path("user://"+film+".jsonl"))
    get_tree().quit()

func node_proof_replay():
    # Actual unmodified fixture and scene; only the observer is different.
    await RenderingServer.frame_post_draw
    print("KNELL_NODE_ENGINE_READY ",get_viewport().size)
    window.KNELL_CODEC_START()
    while int(window.KNELL_CODEC_STATE())==0:
        await get_tree().process_frame
    if int(window.KNELL_CODEC_STATE())<0:
        print("KNELL_NODE_CODEC_FAILED")
        return
    var frames=[]
    while drive.at<limit:
        await get_tree().physics_frame
        var step=drive.at
        var k=route(step)
        var q=simulate(k[0],k[1])
        if not desired.has(step):continue
        await RenderingServer.frame_post_draw
        var v=get_viewport()
        var center=v.get_canvas_transform().affine_inverse()*(v.get_visible_rect().size*.5)
        var row={"frame":step,"phase":q.phase,"tick":q.tick,"input":q.input,"root":q.root,
            "support":q.contact,"camera":[center.x,center.y],"attack":q.get("attack",0),
            "exchange":q.exchange,"contact_geometry":q.get("reprise_contact",{}),"enemy_state":q.enemy,"fx":bool(hero.duet.fx_on),"palm":q.bones.PalmA,"weapon":q.weapon,
            "observation_shift_px":proof_shift,"bones":q.bones,"soles":q.soles,"foot_ik":q.support,"facing":drive.facing,"rig":[puppet.global_position.x,puppet.global_position.y]}
        window.KNELL_DRAWN("f%04d"%step,JSON.stringify(row,"",false,true))
        while bool(window.KNELL_CODEC_BUSY()):
            await get_tree().process_frame
        frames.append(step)
    window.KNELL_COMPLETE(JSON.stringify({"frames":frames,"sample_stride":1,"take":film,"observation_shift_px":proof_shift}))
func _show():
    await RenderingServer.frame_post_draw
    print("LAB_READY graphics=",DisplayServer.get_name()," size=",get_viewport().size," version=",Engine.get_version_info().string)
    started=true

func _input(event):
    if not event is InputEventKey or not event.pressed or event.echo:return
    match event.keycode:
        KEY_F1:switch(0 if mode==1 else 1)
        KEY_F2:switch(0 if mode==2 else 2)
        KEY_F3:switch(0 if mode==3 else 3)
        KEY_F4:switch(0)
        KEY_F5:switch(0 if mode==4 else 4)
        KEY_F6:switch(0 if mode==5 else 5)
        KEY_F7:switch(0 if mode==6 else 6)
        KEY_TAB:call_keeper()
        KEY_SPACE:key_buffer.append("air")
        KEY_J:key_buffer.append("three")
        KEY_U:key_buffer.append("reprise")
        KEY_I:key_buffer.append("follow_study")
        KEY_O:key_buffer.append("exit_return_study")
        KEY_P:key_buffer.append("skyfall_study")
        KEY_R:key_buffer.append("offset_push")
        KEY_B:key_buffer.append("leg_launch_study")
        KEY_H:key_buffer.append("iai_stow")
        KEY_Y:key_buffer.append("iai_draw")
        KEY_T:key_buffer.append("spirit_thrust")
        KEY_N:key_buffer.append("release_burst")
        KEY_M:key_buffer.append("support_veer")
        KEY_G:key_buffer.append("ground_follow")
        KEY_K:key_buffer.append("rebut")
        KEY_L,KEY_E:key_buffer.append("swap")
        KEY_Q:key_buffer.append("pivot")

func _physics_process(dt):
    if not started or (not film.is_empty() and film!="user"):return
    var dir=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    var k="" if key_buffer.is_empty() else key_buffer.pop_front()
    var r=simulate(dir,k)
    if (k!="" or drive.age_at_step in [0,6,13,19]) and film=="user":print("LAB_ENTRY ",drive.at," ",drive.state," ",drive.age_at_step," ",drive.carrying," ",mode," ",roundi(drive.x)," ",drive.parry_phase)

func _process(dt):
    if not started or run_test or film.is_empty() or film=="user" or streaming or closing:return
    if window and not window.rig_start:return
    if window and window.rig_outstanding>=4:return
    if drive.at>=limit:
        closing=true
        if window:window.rig_finished=true
        print("LAB_DONE ",limit," sample_count=",written)
        return
    if not desired.is_empty():
        for step_index in 20:
            if drive.at>=limit or desired.has(drive.at):break
            var next=route(drive.at)
            simulate(next[0],next[1])
        if drive.at>=limit:return
    streaming=true
    var i=drive.at
    var pair=route(i)
    var results=simulate(pair[0],pair[1])
    await RenderingServer.frame_post_draw
    if desired.is_empty() or desired.has(i):
        var frame=get_viewport().get_texture().get_image()
        var png=frame.save_png_to_buffer()
        if grip_probe and (results.weapon.held or results.weapon.held_pistol):
            results["probe"]=await hand_evidence(results.weapon.held_pistol)
        if floor_probe:
            results["plant_probe"]=await soles_evidence()
        if hat_probe and (hat_requested.is_empty() or hat_requested.has(i)):
            results["hat_probe"]=await hat_evidence()
        if run_probe:
            results["run_probe"]=await run_evidence()
        var report=JSON.stringify(results,"",false,true)
        if window:window.rig_tx(i,Marshalls.raw_to_base64(png),report)
        else:
            frame.save_png("user://%04d.png"%i)
        written+=1
    streaming=false

# A probe is a second, opt-in diagnostic render of exactly this tick. Physics
# and animation stay frozen. The delivered clean movie never includes these
# passes. No material, transform, visibility order, shader or texel is edited.
func hand_evidence(second:bool):
    var actor=puppet.blade
    var front=actor.hand_b if second else actor.hand_a
    var prop=actor.pistol if second else actor.blade
    var back=actor.back_b if second else actor.back_a
    var cuffs=[puppet.skin.SeamB,puppet.skin.SleeveB] if second else [puppet.skin.SeamA,puppet.skin.SleeveA]
    var center=Vector2i((actor.sockets.PalmB if second else actor.sockets.PalmA).global_position.round())
    var region=Rect2i(center-Vector2i(32,32),Vector2i(64,64))
    return await isolated_layers(center,region,[[front,prop,back],[front],[prop],[back],cuffs])

func run_evidence():
    var c=Vector2i(roundi(drive.x),roundi(hero.position.y)-90)
    var region=Rect2i(c-Vector2i(120,98),Vector2i(240,196))
    var near=[puppet.skin.SleeveA,puppet.skin.SeamA,puppet.skin.GloveA]
    var far=[puppet.skin.SleeveB,puppet.skin.SeamB,puppet.skin.GloveB]
    return await isolated_layers(c,region,[puppet.skin.values(),near,far])

func hat_evidence():
    var head=Vector2i(puppet.to_global(puppet.actual_head).round())
    var region=Rect2i(head-Vector2i(64,52),Vector2i(128,108))
    var head_layers=[]
    for k in ["Hat","Face","Quarter","Front","FrontReverse"]:
        if puppet.skin.has(k) and puppet.skin[k].visible:head_layers.append(puppet.skin[k])
    return await isolated_layers(head,region,[head_layers,[puppet.blade.blade]])

func soles_evidence():
    var p=Vector2i(roundi(drive.x),roundi(hero.position.y))
    var region=Rect2i(p-Vector2i(100,52),Vector2i(200,68))
    var units=[]
    for k in ["A","B"]:
        var active=[]
        for field in ["Stocking","StockingQuarter","StockingFront"]:
            var n=puppet.skin[field+k]
            if n.visible:active.append(n)
        units.append(active)
    return await isolated_layers(p,region,units)

func isolated_layers(center,region,groups):
    var actor=puppet.blade
    var stash={}
    var elements=[nave,shadow,dbg,actor.hand_a,actor.hand_b,actor.back_a,actor.back_b,
        actor.blade,actor.scabbard,actor.stored,actor.ring,actor.pistol,actor.gun_at_hip,actor.pocket]
    if is_instance_valid(foe):elements.append(foe)
    elements.append_array(puppet.skin.values())
    elements.append_array(contact_umbra.values())
    for part in elements:
        stash[part]=part.visible
        part.visible=false
    var before=get_viewport().transparent_bg
    get_viewport().transparent_bg=true
    var layers=[]
    for group in groups:
        for target in group:target.visible=stash[target]
        await RenderingServer.frame_post_draw
        var sample=get_viewport().get_texture().get_image().get_region(region)
        layers.append(Marshalls.raw_to_base64(sample.save_png_to_buffer()))
        for target in group:target.visible=false
    for element in stash:element.visible=stash[element]
    get_viewport().transparent_bg=before
    return {"center":[center.x,center.y],"layers":layers}


