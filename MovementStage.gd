extends Node2D
## A fixed-camera movement room for the approved C01 rig. No combat encounter.
const Atmos=preload("res://Atmos.gd")
const STEP=1./60.
@export var use_cruise_by_default:bool=false
@export var optional_cruise_profile:Resource=preload("res://profiles/cruise_smooth.tres")
var toggle_pending=false
var art
var nave
var hero=Node2D.new()
var facing_root=Node2D.new()
var puppet=preload("res://Puppet.gd").new()
var drive=preload("res://Movement.gd").new()
var shadow
var contact_umbra={}
var cues={}
var voices=[]
var voice_index=0
var turn_queued=false

func _ready():
    art=preload("res://Art.gd").new()
    nave=preload("res://Nave.gd").new()
    nave.name="OriginalB01"
    add_child(nave)
    nave.build(art,true)
    nave.set_process(false)
    for cls in ["CPUParticles2D","GPUParticles2D"]:
        for item in nave.find_children("*",cls,true,false):
            item.emitting=false
            item.visible=false
    hero.name="Hunter"
    add_child(hero)
    facing_root.name="Facing"
    hero.add_child(facing_root)
    puppet.name="C01Binding"
    facing_root.add_child(puppet)
    puppet.position=Vector2(-90,-160)
    puppet.setup(art)
    add_child(drive)
    drive.setup()
    drive.cruise_enabled=use_cruise_by_default
    if optional_cruise_profile!=null and optional_cruise_profile.get_script()==drive.cruise_profile.get_script():
        drive.cruise_profile=optional_cruise_profile.duplicate()
    drive.lane_solids=nave.supports
    shadow=Atmos.contact(self,art,126.,.8)
    shadow.position=Vector2(drive.x,616.)
    for side in ["A","B"]:contact_umbra[side]=Atmos.contact(self,art,32.,0.)
    cues={"step1":preload("res://sound/step1.wav"),"step2":preload("res://sound/step2.wav")}
    for k in 3:
        var player=AudioStreamPlayer.new()
        add_child(player)
        player.volume_db=-15.
        voices.append(player)
    hero.position=Vector2(drive.x,616.)
    drive.clean()
    puppet.pose(drive,0.)

func _input(event):
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_Q:turn_queued=true
        if event.keycode==KEY_F8:toggle_pending=not toggle_pending

func _physics_process(_dt):
    var dir=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    if toggle_pending and drive.state=="idle" and dir==0:
        drive.cruise_enabled=not drive.cruise_enabled
        toggle_pending=false
        print("MOVEMENT_PROFILE ", "cruise" if drive.cruise_enabled else "reference")
    drive.cruise_walk_request=Input.is_key_pressed(KEY_SHIFT)
    var requested="pivot" if turn_queued else ""
    turn_queued=false
    step(dir,requested)

func step(dir:int, order:String):
    drive.tick(dir,order)
    hero.position=Vector2(drive.x,616.+drive.y)
    facing_root.scale.x=drive.facing
    puppet.pose(drive,STEP)
    var height=clampf(-drive.y/134.,0.,1.)
    shadow.position=Vector2(drive.x+drive.hips.x*drive.facing*.79,615.8)
    shadow.scale=Vector2(107.+42.*height,15.+4.*height)/256.
    shadow.self_modulate.a=.63-.44*height
    for k in ["A","B"]:
        var f=puppet.supports.feet[k]
        var gap=clampf(f.floor_gap/8.,0.,1.)
        var spot=contact_umbra[k]
        spot.position=Vector2((f.heel[0]+f.toe[0])*.5,615.8)
        spot.scale=Vector2(33.+14.*gap,6.+6.*gap)/256.
        spot.self_modulate.a=.67*(1.-gap)*(1.-gap)
    nave._process(STEP)
    for cue in drive.sound_ids:
        if cues.has(cue):
            var sound=voices[voice_index%voices.size()]
            sound.stream=cues[cue]
            sound.play()
            voice_index+=1
    drive.end_tick()
