extends RefCounted
## Opt-in study. Root moves at a true slower rate and supports alternate
## with overlapping ground contact. A planted shoe is an x world anchor.
const FULL=48.
const STANCE=.65
const SPEED=1.80
static func step(p,i:int)->Vector2:
    var c0=.57 if i==0 else .07
    var c=c0+p.walk_distance/FULL
    var v=fposmod(c,1.)
    var foot0:Vector2=p.walk_feet_v[i]
    var center=85. if i==0 else 101.
    var rise=0.
    var x=foot0.x-p.walk_distance
    if c<1.:
        var a=smoothstep(STANCE,1.,c)
        x=lerpf(foot0.x,center+15.+(1.-c0)*FULL,a)-p.walk_distance
        if c>STANCE:rise=7.2*pow(sin(PI*(c-STANCE)/(1.-STANCE)),1.25)
    else:
        x=center+15.-v*FULL+FULL*smoothstep(STANCE,1.,v)
        if v>STANCE:rise=7.2*pow(sin(PI*(v-STANCE)/(1.-STANCE)),1.25)
    return Vector2(x,141.-rise)
static func update(p):
    if not p.former_walk:
        p.former_walk=true
        p.walk_distance=0.
        if p.age<2:p.walk_feet_v=[p.previous.get("rear",p.A),p.previous.get("front",p.B)]
        else:p.walk_feet_v=[p.A,p.B]
    p.ready_pose()
    var speed=lerpf(.6,SPEED,smoothstep(0.,8.,float(p.age)))
    var limit=1075. if p.facing>0 else 205.
    var dx=minf(speed,maxf(0.,float(p.facing)*(limit-p.x)))
    p.x+=dx*p.facing
    p.walk_distance+=dx
    p.rear=step(p,0)
    p.front=step(p,1)
    var c=p.walk_distance/FULL
    p.near_contact=("A" if p.rear.y>140.99 else "")+("B" if p.front.y>140.99 else "")
    p.hips=Vector2(1.+1.5*sin(c*TAU),2.7*(1.-cos(c*TAU*2.))*.5)
    p.tilt=-.05*sin(c*TAU)
    p.pitch=(5.+sin(c*TAU)*1.4)*PI/180.
    p.look=(-1.7-sin(c*TAU)*.4)*PI/180.
    p.load=1.
    p.alt=Vector2(113.+7.5*sin(c*TAU),87.+1.9*cos(c*TAU))
    p.useB=.78
    p.run_trace={"walk":true,"phase":c*34.,"offset":dx,"a":p.rear.x,"b":p.front.x}
static func stop(p,t:float):
    p.ready_pose()
    var width=6.2
    var dt=clampf((t+1.)/8.,0.,1.)
    var s=width*(1.-pow(1.-dt,2.))
    p.x=p.base_x+p.facing*s
    p.rear=Vector2(p.previous.rear.x-s,lerpf(p.previous.rear.y,141.,smoothstep(0.,5.,t)))
    p.front=Vector2(p.previous.front.x-s,lerpf(p.previous.front.y,141.,smoothstep(0.,5.,t)))
    p.near_contact=("A" if p.rear.y>140.99 else "")+("B" if p.front.y>140.99 else "")
    p.hips=Vector2(lerpf(2.,1.,dt),lerpf(2.,3.,dt))
    p.load=1.
    p.run_trace={"walk":true,"phase":p.walk_distance/FULL*34.,"brake":true}
    p.stable_walk_feet=[p.rear,p.front]
    p.hold_walk_rest=true
