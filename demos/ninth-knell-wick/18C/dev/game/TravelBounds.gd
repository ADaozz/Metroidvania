extends RefCounted
## Motion diagnostics / spatial constraints for a flat lane. Units are Godot
## world pixels. This module knows no animation names, time curves or attack
## design, and does not change the room geometry. The director may opt in.
const BODY_RADIUS=20.
const BODY_TOP=126.
const TOE_MARGIN=15.
const WALK_RANGE=Vector2(205.,1075.)
const NODE_GAP=67.
const EPS=.0001

static func allowance(origin:Vector2,direction:float,supports:Array,existing_actor=Vector2.INF) -> Dictionary:
    # Work in an axis increasing in the requested direction. The collider
    # limits usable room rather than applying an after-the-fact teleport.
    var face=1. if direction>=0. else -1.
    var start=face*origin.x
    var boundary=WALK_RANGE.y if face>0. else -WALK_RANGE.x
    var cause="lane"
    var obstacle_x=boundary*face
    var anchored=false
    var ground_limit=-INF
    for record:Dictionary in supports:
        var shape:Rect2=record.rect
        if absf(shape.position.y-origin.y)<=1. and origin.x>=shape.position.x-EPS and origin.x<=shape.end.x+EPS:
            var edge=shape.end.x if face>0. else shape.position.x
            ground_limit=maxf(ground_limit,edge*face-TOE_MARGIN)
            anchored=true
        if record.one_way or shape.position.y>=origin.y-2. or shape.end.y<=origin.y-BODY_TOP:
            continue
        var near=shape.position.x if face>0. else shape.end.x
        var far=shape.end.x if face>0. else shape.position.x
        if far*face<=start-BODY_RADIUS:continue
        var contact=near*face-BODY_RADIUS
        if contact<boundary:
            boundary=contact
            obstacle_x=near
            cause="solid"
    if anchored and ground_limit<boundary:
        boundary=ground_limit
        obstacle_x=(ground_limit+TOE_MARGIN)*face
        cause="ledge"
    if existing_actor.is_finite() and absf(existing_actor.y-origin.y)<94.:
        var other=existing_actor.x*face
        if other>start+EPS and other-NODE_GAP<boundary:
            boundary=other-NODE_GAP
            obstacle_x=existing_actor.x
            cause="body"
    return {"room":maxf(0.,boundary-start),"boundary":face*boundary,"kind":cause,"obstacle_x":obstacle_x}

static func segment_box_interval(a:Vector2,b:Vector2,r:Rect2) -> Vector2:
    # Slab test. The return interval is dimensionless on the segment from a
    # to b. An empty interval is represented by negative coordinates.
    var dv=b-a
    var t0=0.
    var t1=1.
    for axis in 2:
        if absf(dv[axis])<=EPS:
            if a[axis]<r.position[axis] or a[axis]>r.end[axis]:return Vector2(-1.,-1.)
            continue
        var c=(r.position[axis]-a[axis])/dv[axis]
        var d=(r.end[axis]-a[axis])/dv[axis]
        t0=maxf(t0,minf(c,d))
        t1=minf(t1,maxf(c,d))
        if t0>t1:return Vector2(-1.,-1.)
    return Vector2(t0,t1)

static func remove_occlusion(a:Vector2,b:Vector2,room:Array) -> Vector2:
    # Shorten the ray in *collision space* at the first solid obstacle.
    # Visible attachment and geometry remain independently verifiable.
    var end=1.
    for e:Dictionary in room:
        if e.one_way:continue
        var through=segment_box_interval(a,b,e.rect)
        if through.x>=0.:end=minf(through.x,end)
    return a.lerp(b,end)

static func capsule_point(a:Vector2,b:Vector2,rect:Rect2,margin:float) -> Vector2:
    # Actual rounded capsule vs torso. A square corner of the expanded
    # target is rejected instead of counting a near miss as a contact.
    var radial=segment_box_interval(a,b,rect)
    if radial.x>=0.:return a.lerp(b,radial.x)
    var best=Vector2.INF
    var distance=margin
    var c=rect.position
    var d=Vector2(rect.end.x,c.y)
    var e=rect.end
    var f=Vector2(c.x,e.y)
    var contour=[c,d,e,f,c]
    for n in 4:
        var q=Geometry2D.get_closest_points_between_segments(a,b,contour[n],contour[n+1])
        var span=q[0].distance_to(q[1])
        if span<=distance:
            best=q[0]
            distance=span
    return best

static func current_sweep(previous:PackedVector2Array,actual:PackedVector2Array,previous_target:Rect2,target:Rect2,solids:Array,radius=6.) -> Dictionary:
    assert(previous.size()==2 and actual.size()==2)
    var h=maxf(previous[0].distance_to(actual[0]),previous[1].distance_to(actual[1]))
    h+=previous_target.get_center().distance_to(target.get_center())
    var steps=maxi(1,ceili(h/2.75))
    for k in range(0,steps+1):
        var t=float(k)/float(steps)
        var a=previous[0].lerp(actual[0],t)
        var b=previous[1].lerp(actual[1],t)
        var shown=remove_occlusion(a,b,solids)
        if shown.distance_squared_to(a)<EPS*EPS:continue
        var rect=Rect2(previous_target.position.lerp(target.position,t),previous_target.size.lerp(target.size,t))
        var pt=capsule_point(a,shown,rect,radius)
        if pt.is_finite():return {"verified":true,"subframe":t,"point":pt,"occluded":shown!=b,"checks":steps+1}
    return {"verified":false,"checks":steps+1}

