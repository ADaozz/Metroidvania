extends Node2D
## The blade ribbon consists of actual sampled guard/tip pairs. No baked sword arc.
var world
var flecks=[]
var arcs=[]
var shots=[]
var rand0=RandomNumberGenerator.new()
var haze=[]

func _ready():
    rand0.seed=9631
    for i in 97:
        haze.append([rand0.randf_range(-66,1370),rand0.randf_range(-62,612),rand0.randf_range(.55,1.46),rand0.randf_range(0,100)])
    var mat=CanvasItemMaterial.new()
    mat.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material=mat

func wipe():
    flecks.clear()
    arcs.clear()
    shots.clear()

func spray(point,strength,tint):
    for i in range(10+6*strength):
        var phi=rand0.randf()*TAU
        var s=rand0.randf_range(1.9,8.)*(.74+.20*strength)
        var vel=Vector2(cos(phi)*1.4,sin(phi)*.82)*s
        vel.y-=1.1
        var len0=rand0.randi_range(10,24)
        flecks.append([point,vel,Color("fff4cc") if i%3==0 else tint,len0,len0,rand0.randf_range(.8,2.2)])

func streak(edge,id,kind):
    arcs.append([edge[0],edge[1],id,kind,6])

func shot(a,b):
    shots.append([a,b,5])

func act():
    for f in flecks:
        f[0]+=f[1]
        f[1]*=.938
        f[1].y+=.26
        f[3]-=1
    for p in shots:p[2]-=1
    for a in arcs:a[4]-=1
    flecks=flecks.filter(func(f):return f[3]>0)
    shots=shots.filter(func(p):return p[2]>0)
    arcs=arcs.filter(func(a):return a[4]>0)
    queue_redraw()

func _draw():
    if not world:return
    var t=world.ticks/60.
    for i in haze:
        var pt=Vector2(fposmod(i[0]+t*34.*i[2]-world.view*.83+8.*cos(i[3]+t*1.2),1360.)-40.+world.view,fposmod(i[1]+t*21.*i[2],648.)-20.)
        var w=.53+.42*cos(t*2.+i[3])
        draw_line(pt,pt+Vector2(i[2]*1.7,-i[2]),Color(Color("ffdb96") if i[3]<38. else Color("ebf9ff"),w*.75),i[2]+.6)
    for p in world.projectiles:
        var pt=p[0]
        var sign0=signf(p[1])
        for i in 5:
            var q=pt-Vector2(sign0*i*10.,0.)
            var peak=q+Vector2(-8.*sign0,-(48.-i*7.)*(.78+.21*sin(7.*i+t*29.)))
            draw_colored_polygon(PackedVector2Array([q+Vector2(6,0),peak,q-Vector2(11,0)]),Color(1.,.25,.14,.84-i*.10))
            draw_line(q,peak,Color("ffcf96"),1.8,true)
    if not world.effects:return
    for i in range(1,arcs.size()):
        var a=arcs[i-1]
        var b=arcs[i]
        if a[2]!=b[2]:continue
        var hue=Color("9ef1f4") if b[3]==1 else Color("ca9ff7") if b[3]==2 else Color("ffe9aa")
        var top=b[4]/5.
        for j in range(4):
            var lo=.12+j*.20
            var hi=lo+.20
            var p1=a[0].lerp(a[1],lo)
            var p2=a[0].lerp(a[1],hi)
            var p3=b[0].lerp(b[1],hi)
            var p4=b[0].lerp(b[1],lo)
            var col=Color(hue,top*(.07+.072*j))
            draw_colored_polygon(PackedVector2Array([p1,p2,p3]),col)
            draw_colored_polygon(PackedVector2Array([p3,p4,p1]),col)
        draw_line(a[1],b[1],Color(hue,top*.57),3.,true)
        draw_line(a[1],b[1],Color(Color.WHITE,top*.86),1.25,true)
    for s in shots:
        draw_line(s[0],s[1],Color(1.,.76,.43,s[2]*.15),1.7,true)
    for f in flecks:
        draw_line(f[0],f[0]-f[1]*1.62,Color(f[2],float(f[3])/f[4]),f[5],true)

