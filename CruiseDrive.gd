extends RefCounted
## Only run/walk. No attack, evasive, jump, or scripted traversal override.
const LO=205.
const HI=1075.
const FLOOR=616.
const BODY_R=20.
const BODY_H=126.
const TOE_MARGIN=14.
const EPS=.001
static func room(origin:float,face:float,solids:Array)->float:
    # Ground room based on the stage's actual colliders, not on art tiles.
    # One-way platforms above the player do not become horizontal walls.
    var start=origin*face
    var last=HI if face>0. else -LO
    var floor_edge=-INF
    for record:Dictionary in solids:
        var r:Rect2=record.get("rect",Rect2())
        if absf(r.position.y-FLOOR)<=1. and origin>=r.position.x-EPS and origin<=r.end.x+EPS:
            floor_edge=maxf(floor_edge,(r.end.x if face>0. else -r.position.x)-TOE_MARGIN)
        if record.get("one_way",false) or r.position.y>=FLOOR-1. or r.end.y<=FLOOR-BODY_H:
            continue
        var near=r.position.x if face>0. else -r.end.x
        var far=r.end.x if face>0. else -r.position.x
        if far<start-BODY_R+EPS:continue
        last=minf(last,near-BODY_R)
    if floor_edge>-INF:last=minf(last,floor_edge)
    return maxf(0.,last-start)
static func advance(p,profile:Resource)->Dictionary:
    var walk=bool(p.cruise_walking)
    var lim:float=profile.walk_px_s if walk else profile.run_px_s
    # The requests are time-based and independent of the gait. The pose
    # only hears the actually consumed displacement after obstruction.
    var want=move_toward(float(p.cruise_v),lim,profile.approach_px_s2/60.)
    var available=room(p.x,p.facing,p.lane_solids)
    var real=minf(want/60.,available)
    p.x+=real*p.facing
    p.cruise_v=real*60.
    return {"actual":real,"wish_px_s":want,"target":lim,"walk":walk,
        "sway":profile.run_hip_sway,"scale":profile.walk_stride_metric if walk else profile.run_stride_metric,
        "hit":real+EPS<want/60.}
