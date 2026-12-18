extends Node2D
## Cantors have an interruptible toll and a non-parryable shockwave.
## Their bell-hand is the contact origin. Wind-up locks facing: crossing
## behind the shoulder is an intended answer, never an auto-tracked hit.
var world
var art
var index
var size0
var orig
var spr
var aura
var stain
var hp
var maxhp
var hardness
var stagger=0
var age=0
var phase="vigil"
var intent="catch"
var orient=-1
var enraged=false
var beat=0
var left=0.
var right=0.
var drift=0.
var recovery=0
var last_hit=-1
var already=false
var ready_t=0
var old_box
var alert=0.
var danger=Vector2.ZERO
var glow
var split=false
var flash=0
var delayed=0.
var fire_slow=false
var cancel_ticks=0
var skin_tag=""
var skin_i=0
var hit_from=-1

func make(game,i,start):
    world=game
    art=game.art
    index=i
    position=Vector2(start,556.)
    orig=start
    size0=[1.06,1.18,1.78][i]
    orient=-1
    maxhp=[80,115,308][i]
    hp=maxhp
    delayed=float(hp)
    hardness=[1,2,3][i]
    left=[140.,1925.,3120.][i]
    right=[1260.,3080.,4400.][i]
    z_index=-6
    stain=world.shadow(self,151.*size0)
    spr=art.sprite(self,"verger",Vector2.ZERO)
    spr.scale=Vector2.ONE*size0
    var ink=ShaderMaterial.new()
    ink.shader=preload("res://shaders/cantor.gdshader")
    ink.set_shader_parameter("rank",float(index))
    spr.material=ink
    glow=world.nave.shine(self,Vector2.ZERO,Color(1.,.44,.2),82.,0.)
    aura=art.lamp(self,Vector2.ZERO,145.,Color(1.,.46,.19),0.,75.,2|8)
    old_box=box()
    paint()

func entering(action):
    phase=action
    age=0
    if action=="tell":
        orient=signf(world.hero.position.x-position.x) if absf(world.hero.position.x-position.x)>1. else orient
        intent= ["catch","drop","catch","rush"][beat%4] if index==2 else ("drop" if index==1 and beat%2==0 else "catch")
        if enraged and beat%3==1:intent="rush"
        beat+=1
        ready_t=(39 if intent=="catch" else 43 if intent=="drop" else 30)-(5 if enraged else 0)
        world.sfx("warning",.89 if intent=="drop" else 1.17,-6)
        already=false
        stagger=0
    elif action=="lunge":
        world.sfx("swing_b",.76,-2)
    elif action=="death":
        world.sfx("falling",.83 if index==2 else 1.04,-2)
        world.on_clear(index)
    elif action=="broken":
        stagger=0
        world.sfx("break",.96,-2)

func safe_space():return 49.*size0+24.

func box():
    var height=128.
    if phase in ["lunge","recover"]:height=102.
    elif phase=="broken":height=83.
    elif phase=="tell":height=140.
    var anchor=position+Vector2(orient*size0*(29. if phase=="lunge" else 5.),0.)
    return Rect2(anchor-Vector2(37.,height)*size0,Vector2(74.,height-6.)*size0)

func can_break():
    return phase=="tell" and intent!="drop" and age>=ready_t-14 and age<=ready_t

func wound(amount,power,sense,deflect=false):
    if hp<=0:return
    hp=maxi(hp-amount,0)
    flash=7
    hit_from=sense
    drift=power*sense/size0
    if hp<=0:
        entering("death")
        return
    if deflect:
        entering("broken")
        recovery=68
    elif phase not in ["broken","rise"]:
        stagger+=1
        if stagger>=hardness and (phase!="lunge" or index==0):
            entering("hurt")
            recovery=13 if power<6 else 24
            stagger=0
        elif phase=="tell" and index<2:age=maxi(age-3,0)
    if index==2 and hp<=maxhp*.52 and not enraged:
        enraged=true
        entering("rise")
        world.sfx("rebuttal",.70,-3)

func step(target):
    old_box=box()
    delayed=move_toward(delayed,hp,.92)
    drift=move_toward(drift,0.,.67)
    position.x=clampf(position.x+drift,left,right)
    var dx=target.x-position.x
    var dist=absf(dx)
    if flash>0:flash-=1
    age+=1
    match phase:
        "vigil":
            if dist<[427.,494.,630.][index] and world.stage==index:entering("walk")
        "walk":
            if dist>46: orient=signf(dx)
            var approach=2.85 if enraged else [1.21,1.98,1.59][index]
            position.x=clampf(position.x+orient*approach,left,right)
            if dist<125.*size0+23. or index>0 and dist<320. and age>135:entering("tell")
        "tell":
            if age>=ready_t:entering("lunge")
        "lunge":
            if age<=9:
                var v=(9. if intent=="rush" else 6.4 if intent=="catch" else 3.5)*size0
                var remaining=absf(dx)-safe_space()
                if signf(dx)==orient and absf(target.y-556.)<94.:v=minf(v,maxf(0.,remaining))
                position.x=clampf(position.x+orient*v,left,right)
            if age==8 and intent=="drop":
                world.wave(position+Vector2(orient*66.*size0,-6.),orient,index==2)
            if age>=14:entering("recover")
        "recover":
            if age>=(16 if enraged else 31):entering("walk")
        "broken","hurt":
            if age>=recovery:entering("walk")
        "rise":
            if age==20:
                for side in [-1,1]:world.wave(position+Vector2(side*45.,-6.),side,true)
            if age>=44: entering("walk")
    paint()

func paint():
    var name0="verger"
    var cell=0
    var wind=0.
    var y=0.
    var lean=0.
    var push=0.
    var u=0.
    match phase:
        "vigil":
            y=1.65*sin(age*.057)
            lean=.022*sin(age*.052)
        "walk":
            cell=[0,1,2,3][int(age/(5 if enraged else 8))%4]
            y=-2.6*absf(sin(float(age)*PI/8.))
        "tell":
            u=float(age)/ready_t
            name0="verger_verse"
            cell=0 if u<.11 else 1 if u<.28 else 2 if u<.53 else 3
            lean=-.10*smoothstep(.38,.98,u)
            wind=smoothstep(.18,.75,u)
            push=-6.*wind
            if intent=="drop":y=-17.*wind
        "lunge":
            name0="verger_cadence"
            cell=0 if age<=1 else 1 if age<=3 else 2 if age<=5 else 3 if age<=8 else 4 if age<=10 else 5
            wind=1.-smoothstep(0.,10.,age)
            if intent=="drop":y=-17.*(1.-smoothstep(1.,7.,age))
            push=6.*sin(PI*age/14.)
        "recover":
            name0="verger_cadence"
            cell=5 if age<6 else 6 if age<13 else 7
        "hurt","broken":
            name0="verger_verse"
            cell=5 if age<5 else 6 if age<9 or recovery-age<7 else 7
            lean=-.087*(1.-smoothstep(0.,10.,age))
        "rise":
            name0="verger_verse"
            cell=5 if age<23 else 3
            wind=sin(age*PI/44.)
        "death":
            name0="verger_coda"
            cell=[0,2,1,2,3,4,5,6,7][mini(8,age/5)]
            modulate.a=1.-smoothstep(70.,141.,age)
            if age>141:visible=false
    skin_tag=name0
    skin_i=cell
    art.bind(spr,name0,Vector2(.5,1.),cell)
    spr.position=Vector2(orient*push,y)*size0
    spr.scale.x=-orient*size0
    spr.rotation=lean*orient
    var hue=Color("ff443b") if intent=="drop" or phase=="rise" else Color("ffb047")
    if can_break():hue=Color("ffdf93")
    spr.material.set_shader_parameter("hurt",float(flash)/7.)
    spr.material.set_shader_parameter("wrath",1. if enraged else 0.)
    danger=Vector2((73. if phase=="lunge" else 50.)*orient,(-54. if phase=="lunge" else -123.)+y)*size0
    glow.position=danger
    var visible_wind=wind if world.effects or phase=="tell" else 0.
    glow.modulate=Color(hue,visible_wind*.68)
    aura.position=danger
    aura.color=hue
    aura.energy=visible_wind*1.51
    aura.enabled=visible_wind>.02
    alert=wind
    queue_redraw()

func blow(x,y):
    if phase!="lunge" or age<3 or age>10 or already:return false
    var reach=(x-position.x)*orient
    if reach>size0*101.+15. or reach<-12.:return false
    if y<position.y-100.*size0:return false
    already=true
    return true

# Near-side contact line authored over the existing, opaque 224×192
# lunge atlas forearm; the floor wave is not a sword block.
func guardable_shape()->PackedVector2Array:
    if phase!="lunge" or intent=="drop" or skin_tag!="verger_cadence":return PackedVector2Array()
    if skin_i!=1:return PackedVector2Array()
    return PackedVector2Array([
        spr.to_global(spr.offset+Vector2(51,113)),
        spr.to_global(spr.offset+Vector2(83,104))
    ])

func _draw():
    if phase not in ["vigil","death"] and index!=2:
        var h=-178.*size0
        draw_line(Vector2(-40,h),Vector2(40,h),Color("1c1421"),5.)
        draw_line(Vector2(-39,h),Vector2(-39.+78.*delayed/maxhp,h),Color("d4af86"),3.)
        draw_line(Vector2(-39,h),Vector2(-39.+78.*float(hp)/maxhp,h),Color("bc4756"),3.)
    if phase=="tell" and alert>.21:
        var hot=Color("ffc074") if intent!="drop" else Color("ff6046")
        var r=6.+(1.-float(age)/ready_t)*28.
        if can_break():hot=Color("fff1bf")
        draw_arc(danger,r,0.,TAU,24,Color(hot,alert),1.65,true)
        draw_line(danger+Vector2(-24,0),danger+Vector2(24,0),Color(hot,alert),1.45)
        draw_line(danger+Vector2(0,-15),danger+Vector2(0,15),Color(hot,alert),1.45)

