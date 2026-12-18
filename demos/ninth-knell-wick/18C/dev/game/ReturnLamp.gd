extends RefCounted
## A post-bell refuge. Persist only completed, irreversible milestones.
## Never save a position, battle state, damage, animation or temporary effects.
const PATH:="user://wick12-return-v1.json"
const LANDING:=4247.
const FIRE:=1
const WARD:=2
const WARM:=4
const DOOR:=8
const SEAT:=16
const WITNESS:=32
var stored:=-1
var armed:=false
var delay_until:=0
var glow:=0
var failed:=false

func valid(m:int)->bool:
    if m<0 or m>63:return false
    if (m&WITNESS)!=0 and (m&SEAT)==0:return false
    if (m&SEAT)!=0 and (m&DOOR)==0:return false
    if (m&DOOR)!=0 and (m&WARM)==0:return false
    if (m&WARM)!=0 and (m&WARD)==0:return false
    return true

func decode(s:String)->int:
    var a=JSON.parse_string(s)
    if not a is Array or a.size()!=2:return -1
    if not (a[0] is int or a[0] is float) or a[0]!=1:return -1
    if not (a[1] is int or a[1] is float):return -1
    if a[1]<0. or a[1]>63. or floorf(a[1])!=a[1]:return -1
    var m=int(a[1])
    return m if valid(m) else -1

func load_slot():
    var f=FileAccess.open(PATH,FileAccess.READ)
    stored=-1
    if f!=null and f.get_length()<=64:stored=decode(f.get_as_text())

func mask(g)->int:
    var m=0
    if g.nave.picked:m|=FIRE
    if g.ward.visited:m|=WARD
    if g.ward.warm:m|=WARM
    if g.ward.seat.unlocked:m|=DOOR
    if g.ward.seat.entered:m|=SEAT
    if g.ward.seat.witnessed:m|=WITNESS
    return m

func write_accept(m:int)->bool:
    if not valid(m):return false
    # Until atomic replacement succeeds, retain the older valid slot.
    var f=FileAccess.open(PATH+".tmp",FileAccess.WRITE)
    if f==null:return false
    f.store_string(JSON.stringify([1,m]))
    f.flush()
    var ok=f.get_error()==OK
    f.close()
    if not ok:return false
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH+".tmp"),ProjectSettings.globalize_path(PATH))!=OK:return false
    stored=m
    return true

func near(g)->bool:
    return g.won and not g.fatal and absf(g.hero.position.x-LANDING)<=32. and         absf(g.hero.position.y-g.G)<=6. and g.d.state!="air"

func tend(g):
    if not near(g):return
    failed=not write_accept(mask(g))
    if failed:return
    armed=true
    glow=40
    g.sfx("locket",.78,-6.)
    g.event("return_lamp_lit",g.hero.position)

func step(g):
    if glow>0:glow-=1
    if not armed or not g.won or g.audit or g.ticks<delay_until:return
    var m=mask(g)
    if m==stored:return
    failed=not write_accept(m)
    if failed:delay_until=g.ticks+60
    else:g.event("return_lamp_updated",g.hero.position)

func resume(g):
    if not valid(stored) or g.pause0 or g.stage!=0 or g.hero.position.x>385.:return
    var m=stored
    # Safe original pavement on the bell side, before every ward barrier.
    # Completed bosses are gone, not spawned with altered health in gameplay.
    for f in g.keeper:
        f.hp=0
        f.phase="death"
        f.age=144
        f.visible=false
    g.stage=3
    g.won=true
    g.fatal=false
    g.ending=1
    g.soul=7
    g.projectiles.clear()
    g.carried_fire=(m&FIRE)!=0
    g.nave.picked=g.carried_fire
    # Restore the original reward only if actually earned; no timed toll is persisted.
    g.booster=5 if g.carried_fire else 0
    g.toll=0
    g.ward.visited=(m&WARD)!=0
    g.ward.warm=(m&WARM)!=0
    g.ward.passage=1. if g.ward.warm else 0.
    g.ward.return_seen=false
    g.ward.warm_return_armed=false
    g.ward.entry_steel.position.y=-215. if g.ward.visited else 0.
    var seat=g.ward.seat
    seat.unlocked=(m&DOOR)!=0
    seat.entered=(m&SEAT)!=0
    seat.witnessed=(m&WITNESS)!=0
    seat.returned=false
    seat.return_from_east=false
    seat.travel=1. if seat.unlocked else 0.
    seat.shutter=1. if seat.witnessed else 0.
    seat.verdict.reset_visit()
    g.ground=g.G
    g.hero.position=Vector2(LANDING,g.G)
    g.under.position=g.hero.position
    g.drop_t=0.
    g.latch=""
    g.expires=0
    g.stasis=0
    g.iv=0
    g.cd=0
    g.dash_cd=0
    g.follow=0.
    g.d.tick(0,"")
    g.hero.scale.x=g.d.facing
    g.puppet.pose(g.d,1./60.)
    g.hero.modulate=Color.WHITE
    g.view=LANDING-550.
    g.camera.position.x=640.+g.view
    g.ward.step(g)
    g.nave.advance(g.view,g.ticks/60.,3)
    armed=true
    glow=40
    failed=false
    g.event("return_lamp_resumed",g.hero.position)
