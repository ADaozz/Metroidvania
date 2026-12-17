extends CharacterBody2D
## The keeper advances to force a choice: catch the second chime, step
## through the downward blow, or break his resolve with a charged attack.
const Atmos = preload("res://Atmos.gd")
var scene
var art
var rig: Node2D
var body: Sprite2D
var tell: Sprite2D
var dust: Sprite2D
var enemy := "verger"
var state := "vigil"
var time := 0
var hp := 102
var ceiling := 102
var nerve := 0
var guard := 58
var rebuild := 0
var orientation := -1
var hurt_flash := 0
var travelled := 0.0
var committed := false
var dry := false
var alerted := false
var cycle := 0
var strike := 0
var wind := 33
var birth := 0.0
var resolved := false
var stun_duration := 0
var low_fall := false
var low_recoil := 0
var last_bell := false
var inbound:Dictionary={}
var kneeling_recovery:=false
var impact_seq:int=-1
var force:int=0
var sense:int=1
var contact_shape: CollisionShape2D

func setup(parent, lib, at: Vector2) -> void:
    scene=parent
    art=lib
    position=at
    birth=at.x
    z_index=3
    collision_layer=4
    collision_mask=1
    floor_snap_length=6.
    contact_shape=CollisionShape2D.new()
    var bounds:=CapsuleShape2D.new()
    bounds.radius=22
    bounds.height=133
    contact_shape.shape=bounds
    contact_shape.position=Vector2(0,-66)
    add_child(contact_shape)
    dust=Atmos.contact(self,art,164,.77)
    rig=Node2D.new()
    add_child(rig)
    body=art.sprite(rig,enemy,Vector2.ZERO)
    body.light_mask=2
    var patina:=ShaderMaterial.new()
    patina.shader=preload("res://shaders/cinder.gdshader")
    body.material=patina
    tell=art.sprite(rig,"fx_tell",Vector2(-13,-139),Color.WHITE,Vector2(.5,.5),2)
    tell.material=Atmos.unlit()
    tell.visible=false

func _step(next:String) -> void:
    time=0
    if state==next:return
    state=next
    print("CANTICLE_KEEPER ",next," x=",roundi(position.x)," hp=",hp," nerve=",nerve)
    if state=="wind":
        dry=false
        cycle+=1
        strike=cycle%2
        wind=33 if strike==1 else 45
        scene.sound("warning",position)
    elif state=="fall":
        tell.visible=false
    elif state=="strike":
        scene.sound("falling",position)

var body_pixels:Dictionary={}
func visible_contact(a:Vector2,b:Vector2)->Dictionary:
    var id:String=body.get_meta("art","")
    if id.is_empty():return {}
    if not body_pixels.has(id):
        var im:Image=art.bundle(id).maps.albedo.get_image()
        if im.is_compressed():im.decompress()
        body_pixels[id]=im
    var img:Image=body_pixels[id]
    var size:Vector2=art.bundle(id).dims
    var grid=Vector2(body.frame%body.hframes,body.frame/body.hframes)
    var base=Vector2(floorf(grid.x),floorf(grid.y))*size
    var length=a.distance_to(b)
    var points=maxi(3,ceili(length*1.5))
    var run=0
    for i in range(points,-1,-1):
        var pos=a.lerp(b,float(i)/float(points))
        var local=body.to_local(pos)-body.offset
        if 0.<=local.x and local.x<size.x and 0.<=local.y and local.y<size.y and img.get_pixelv(Vector2i(base+local)).a>.76:
            run+=1
            if run>=3:return {"point":pos,"opaque_run":run,"atlas":id,"frame":body.frame,"uv":local}
        else:run=0
    return {}
func heart() -> Vector2:
    return global_position+Vector2(orientation*18,-88 if state!="broken" else -55)

func hurtbox() -> Rect2:
    if state=="broken":return Rect2(global_position+Vector2(orientation*18-49,-103),Vector2(98,105))
    if state=="strike":return Rect2(global_position+Vector2(orientation*25-53,-125),Vector2(106,126))
    return Rect2(global_position+Vector2(orientation*8-39,-153),Vector2(78,154))

func is_counterable() -> bool:
    return (state=="wind" and time>=wind-13) or (state=="strike" and time<=2)

func stun(frames:int,deflection:bool=false) -> void:
    nerve=guard
    stun_duration=frames
    velocity.x=0
    low_recoil=0
    _step("broken")
    art.bind(body,"verger_verse",Vector2(.5,1),5)
    body.position.y=0
    body.self_modulate=Color.WHITE
    tell.hide()
    if not deflection:scene.sound("break",position)

func wound(amount:int,weight:int,from_dir:int,kind:String) -> void:
    if hp<=0:return
    var exposed:=state=="rest"
    hp=maxi(0,hp-amount-(5 if exposed else 0))
    hurt_flash=6
    alerted=true
    rebuild=103
    nerve+=weight
    if hp==0:
        velocity.x=from_dir*(248 if kind=="absolve" else 155)
        low_fall=state=="broken" and time>=10
        _step("fall")
        # Contact was already resolved against the incoming frame. Expose
        # the compressed recoil *during* shared hit-stop, not after it.
        art.bind(body,"verger_coda" if low_fall else "verger_verse",Vector2(.5,1),0 if low_fall else 5)
        body.position.y=0.
        scene.vanquished(self,kind)
    elif state=="broken":
        # A non-lethal chase should not snap a kneeling target back to
        # its standing recoil. Only a short low flinch can play here.
        nerve=guard
        low_recoil=8
        time=mini(time,stun_duration-14)
        art.bind(body,"verger_coda",Vector2(.5,1),0)
        velocity.x=from_dir*41
    elif nerve>=guard:
        stun(84)
    elif state!="wind" and state!="strike":
        velocity.x=from_dir*164
        _step("reel")
    else:
        velocity.x=from_dir*52

func register_contact(tier:int,dir:int) -> void:
    # Render the *recipient's* current reaction at the contact itself.
    # Preserve committed attacks; a hit is not a free interruption.
    impact_seq=0
    force=tier
    sense=dir
    # A collapse had zeroed the last attack's horizontal recoil. A committed
    # swing still trades; only a confirmed break / reel carries this weight.
    if tier==3 and state in ["broken","reel"]:
        velocity.x=dir*347.
    if state=="reel":
        art.bind(body,"verger_verse",Vector2(.5,1),5)
        body.position.y=0.
    react()

func react() -> void:
    if impact_seq<0:return
    var values=[.45,1.,.86,.61,.23,-.11,-.16,-.10,-.04,0.]
    var impulse:float=values[impact_seq]*[0.,.036,.051,.068][force]
    rig.rotation=sense*impulse
    rig.position.y=-.42*absf(impulse)*57.
    impact_seq+=1
    if impact_seq>=values.size():impact_seq=-1

func advance(delta:float) -> void:
    if scene.still>0 or resolved or not scene.running:return
    react()
    var hero=scene.hero
    var dx:float=hero.global_position.x-global_position.x
    var height:float=absf(hero.global_position.y-global_position.y)
    var distance:=absf(dx)
    time+=1
    hurt_flash=maxi(hurt_flash-1,0)
    rebuild=maxi(0,rebuild-1)
    if rebuild<=0 and nerve>0 and state!="broken":nerve-=1
    if distance<424 and height<178 and not hero.dead:alerted=true
    velocity.y=minf(1230,velocity.y+2380*delta)
    velocity.x=move_toward(velocity.x,0,delta*856)
    var frame:=0
    var sheet:=enemy
    var marker:=false
    var yellow:=false
    var seek:bool=not hero.dead and height<185
    match state:
        "vigil","pace":
            if distance>5 and seek:
                orientation=1 if dx>0 else -1
            if alerted and seek:
                if distance<168 and height<101:
                    _step("wind")
                    sheet="verger_verse"
                    frame=0
                elif distance>65:
                    if state!="pace":_step("pace")
                    velocity.x=orientation*(95.0 if distance>245 else 71.0)
                    frame=[1,2,3,2][floori(travelled/23)%4]
                else:frame=0
            elif state=="pace":_step("vigil")
        "wind":
            sheet="verger_verse"
            frame=0 if time<6 else 1 if time<wind-18 else 2 if time<wind-10 else 3
            marker=time>3
            # A visible second chime invites input five ticks before contact
            # can interrupt this attack. The late active frames still punish.
            yellow=time>=wind-18
            if time==wind-18:scene.sound("answer",position)
            if time>=wind-4:
                sheet="verger_cadence"
                frame=0 if time<wind-1 else 1
            if time>=wind:
                kneeling_recovery=false
                _step("strike")
        "strike":
            sheet="verger_cadence"
            # #2 transfers the censer to the wrong hand in the candidate
            # master. Do not use it. #1 -> #3 keeps the same wrist visible.
            frame=3 if time<5 else 4 if time<9 else 5
            var dash:float=1. if strike==1 else 1.20
            var velocity_profile:=[0.,388.,476.,505.,445.,363.,275.,214.,161.,107.,62.,27.,0.]
            velocity.x=orientation*float(velocity_profile[mini(time,12)])*dash
            if time>=12:_step("rest")
        "rest":
            if time<14:
                sheet="verger_cadence"
                if kneeling_recovery:
                    frame=6 if time<6 else 7
                else:
                    frame=5 if time<3 else 6 if time<8 else 7
            elif time<23:
                sheet="verger_verse"
                frame=0
            else:frame=0
            if time>=36:_step("vigil")
        "reel":
            sheet="verger_verse"
            frame=5
            if time>=11:_step("vigil")
        "broken":
            sheet="verger_verse"
            frame=5 if time<4 else 6 if time<12 or time>=stun_duration-12 else 7
            if low_recoil>0:
                sheet="verger_coda"
                frame=0 if low_recoil>6 else 2 if low_recoil>3 else 3
                low_recoil-=1
            marker=true
            yellow=true
            if time>=stun_duration:
                nerve=0
                kneeling_recovery=true
                _step("rest")
        "fall":
            # Weight first, then silence: shoulders rebound, spent fingers
            # release, the bell lands, and only then does the stole settle.
            var age:=time if low_fall else time-6
            if age<0:
                sheet="verger_verse"
                frame=5 if age< -3 else 6
            else:
                sheet="verger_coda"
                frame=0 if age<=1 else 2 if age<=3 else 1 if age<=7 else 2 if age<=10 else 3 if age<=13 else 4 if age<=17 else 5 if age<=21 else 6 if age<=26 else 7
                if age>=18 and not last_bell:
                    scene.sound("land",position)
                    last_bell=true
                dust.scale.x=lerpf(dust.scale.x,.72,.13)
            if age>39:modulate.a=clampf(1.-(age-39.)/30.,0.,1.)
            if age>69:
                hide()
                resolved=true
                set_physics_process(false)
    var old_x:=position.x
    var intended=position.x+velocity.x*delta
    # Resolve the shared ground lane before drawing. Do not displace a
    # planted player boot, do not push a falling enemy, and leave room to
    # jump over a shoulder. Backstep is free; forward pressure cannot put
    # the two torso centres inside each other on the same plane.
    var previous_distance=old_x-hero.position.x
    if hp>0 and height<94. and absf(previous_distance)>0.01:
        var heading=signf(previous_distance)
        var d=(intended-hero.position.x)*heading
        if d<67.:
            var resolve=minf(67.,absf(previous_distance)+5.7)
            intended=hero.position.x+heading*resolve
            if velocity.x*heading<0.:velocity.x=0.
    position.x=intended
    velocity.y=0.
    travelled+=absf(position.x-old_x)
    rig.scale.x=-orientation
    art.bind(body,sheet,Vector2(.5,1),frame)
    body.self_modulate=Color(1.03,.91,.85) if hurt_flash>0 else (Color(1.02,.89,.67) if state=="wind" and yellow else Color(.89,.89,.91))
    body.position.y=roundf(sin(time*.079)) if state=="vigil" else 0.
    if not hero.duet.fx_on:body.self_modulate=Color(.89,.89,.91)
    tell.visible=marker and hero.duet.fx_on
    if marker:
        tell.position=Vector2(-20,-113) if state=="broken" else Vector2(14,-158)
        tell.self_modulate=Color(.68,.94,1.) if state=="broken" else (Color(1.,.94,.68) if yellow else Color(1.,.38,.21,.96))
        var scale_mark:=.74 if state=="broken" else (1.04 if yellow else .95)
        tell.scale=Vector2.ONE*scale_mark
    if state=="strike" and time>=1 and time<=9 and not dry:
        var across:float=(hero.global_position.x-global_position.x)*orientation
        var above:float=global_position.y-hero.global_position.y
        if across> -23 and across<128 and above<115 and above> -58:
            var overlap:=_charge_contact(hero)
            if overlap.is_empty():return
            inbound=overlap
            dry=true
            var impact:=Vector2(overlap.world[0],overlap.world[1])
            var cancelled:bool=scene.intercept_push(self,body.global_position+Vector2(0,-83),impact)
            var suffered:bool=false
            if not cancelled:suffered=hero.receive(26 if strike==1 else 32,orientation,impact)
            inbound["damage"]=suffered
            if cancelled:inbound["offset"]=true
            print("CANTICLE_CHARGE ",JSON.stringify(inbound))
            if not suffered:scene.near_miss(impact)

func _charge_contact(player) -> Dictionary:
    # Only the existing v31g keeper and its timing are used. In the fixed
    # test aisle, contact gets the torso centers, not an atlas of the hero.
    var pos:Vector2=body.global_position+Vector2(orientation*88,-83)
    var entry=player.to_local(pos)
    if absf(entry.x)>37. or absf(entry.y+83)>46.:return {}
    return {"world":[pos.x,pos.y],"target":"C01 torso"}
