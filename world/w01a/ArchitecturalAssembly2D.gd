@tool
extends RefCounted
## Geometry determines holes, side returns and the floor. Albedo and normals
## are macroscopic-face agnostic. All polygons on one continuous surface
## read the same authored coordinate-to-texel map, independent of openings,
## number of components, camera, or parallax. No effect is used to hide seams.
const PROFILE=preload("res://world/w01a/ArchitecturalProfile2D.gd")
const EPS=.001
const ALIGNED_PROJECTION=Vector2(-.205,.12)
const SECTION_HUES={"rear":Color("536f86"),"face":Color("478a92"),"soffit":Color("80596c"),
    "jamb":Color("b57952"),"threshold":Color("83a06b"),"mechanics":Color("a49f6a")}
const DEPTH_HUES={"deep":Color("56718b"),"mid":Color("746c99"),
    "wall":Color("589396"),"structure":Color("c29d6b"),"path":Color("a4b470"),"lip":Color("9a6f61"),"face":Color("aa6371")}
var host_ref:WeakRef
var host:
    get:return host_ref.get_ref() if host_ref!=null else null
var registry:Array=[]
var facades:Array=[]
var ports:Array=[]
var problems:Array[String]=[]
var support_edges:Array=[]
var last_depths:Dictionary={}
var rendering_records:Array=[]
var section_records:Array=[]
var clip_base_by_plane:Dictionary={}
var retired_overlay:Array=[]
var debug_sprite_mats:Array=[]
const DIAGNOSTIC_CANVAS="""
shader_type canvas_item;
render_mode unshaded;
uniform vec4 palette : source_color;
void fragment() {
    COLOR = vec4(palette.rgb, texture(TEXTURE, UV).a);
}
"""

func bind(scope):
    host_ref=weakref(scope)
    return self

static func rectangle(r:Rect2)->PackedVector2Array:
    return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
static func oval(center:Vector2,radius:Vector2,detail:=64)->PackedVector2Array:
    var result:=PackedVector2Array()
    for i in range(detail):
        var angle:=TAU*float(i)/float(detail)
        result.append(center+Vector2.from_angle(angle)*radius)
    return result
static func pointed(mid:float,bottom:float,half_w:float,height:float,cap:float)->PackedVector2Array:
    # Two symmetric quad arcs and one joined head. Accurate dimensions
    # remain independent of the ornament loaded outside this opening.
    var y:=bottom-height
    var wing:=y+cap
    var arr:=PackedVector2Array()
    for i in range(9):
        var t:=float(i)/8.
        var u:=1.-t
        arr.append(Vector2(mid-half_w,wing)*u*u+Vector2(mid-half_w*.94,y+cap*.42)*2.*u*t+Vector2(mid,y)*t*t)
    for i in range(1,9):
        var t:=float(i)/8.
        var u:=1.-t
        arr.append(Vector2(mid,y)*u*u+Vector2(mid+half_w*.94,y+cap*.42)*2.*u*t+Vector2(mid+half_w,wing)*t*t)
    arr.append(Vector2(mid+half_w,bottom))
    arr.append(Vector2(mid-half_w,bottom))
    return arr
static func profile(k:String,kind:String,r:PackedVector2Array,a:Vector2,base:Vector2,thick:float,clear_depth:float,
        trim:float,floor_y:float,material:String,purpose:String,rear:String,cast:=true):
    var c=PROFILE.new()
    c.key=k;c.kind=kind;c.ring=r;c.axis=a;c.bearing=base;c.thickness=thick;c.beyond=clear_depth
    c.lining=trim;c.rear_floor=floor_y;c.material=material;c.function_note=purpose;c.adjoining_plane=rear;c.solid_jambs=cast
    return c

static func cross(a:Vector2,b:Vector2,c:Vector2)->float:
    return (b-a).cross(c-a)
static func polygon_area(poly:PackedVector2Array)->float:
    var value:=0.
    for i in range(poly.size()):
        value+=poly[i].cross(poly[(i+1)%poly.size()])
    return absf(value)*.5
static func edge_y(a:Vector2,b:Vector2,x:float)->float:
    return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))
static func bounds_of(poly:PackedVector2Array)->Rect2:
    var r=Rect2(poly[0],Vector2.ZERO)
    for q in poly:r=r.expand(q)
    return r
static func intervals_at(poly:PackedVector2Array,x:float,a:float,b:float)->Array:
    var edge_hits:Array=[]
    for i in range(poly.size()):
        var s:Vector2=poly[i]
        var e:Vector2=poly[(i+1)%poly.size()]
        if x<=minf(s.x,e.x) or x>=maxf(s.x,e.x):continue
        edge_hits.append([edge_y(s,e,x),edge_y(s,e,a),edge_y(s,e,b)])
    edge_hits.sort_custom(func(c,d):return c[0]<d[0])
    assert(edge_hits.size()%2==0,"continuous opening contour cannot have an unpaired crossing")
    var out:Array=[]
    for i in range(0,edge_hits.size(),2):out.append([edge_hits[i],edge_hits[i+1]])
    return out

static func wall_trays(wall:Rect2,holes:Array)->Array:
    # Registered openings can touch the structural floor/edge; interior
    # overlaps are rejected by audit_support(), not painted over later.
    var xs:Array[float]=[wall.position.x,wall.end.x]
    for h in holes:
        for v:Vector2 in h:
            if v.x>=wall.position.x-EPS and v.x<=wall.end.x+EPS:xs.append(clampf(v.x,wall.position.x,wall.end.x))
    xs.sort()
    var divided:Array[float]=[]
    for x in xs:
        if divided.is_empty() or absf(divided[-1]-x)>EPS:divided.append(x)
    var trays:Array=[]
    for ci in range(divided.size()-1):
        var a:=divided[ci]
        var b:=divided[ci+1]
        if b-a<EPS:continue
        var halves:Array=[]
        for h in holes:halves.append_array(intervals_at(h,(a+b)*.5,a,b))
        halves.sort_custom(func(m,n):return m[0][0]<n[0][0])
        var top_a:=wall.position.y
        var top_b:=wall.position.y
        for pair in halves:
            var p:=PackedVector2Array([Vector2(a,top_a),Vector2(b,top_b),Vector2(b,pair[0][2]),Vector2(a,pair[0][1])])
            if polygon_area(p)>EPS:trays.append(p)
            top_a=pair[1][1];top_b=pair[1][2]
        var q:=PackedVector2Array([Vector2(a,top_a),Vector2(b,top_b),Vector2(b,wall.end.y),Vector2(a,wall.end.y)])
        if polygon_area(q)>EPS:trays.append(q)
    return trays

static func uv_from(v:Vector2,origin:Vector2,period:Vector2,tex_size:Vector2)->Vector2:
    return (v-origin)*tex_size/period
static func unique_vertices(poly:PackedVector2Array)->PackedVector2Array:
    var out=PackedVector2Array()
    for q in poly:
        if out.is_empty() or q.distance_squared_to(out[-1])>EPS*EPS:out.append(q)
    if out.size()>2 and out[-1].distance_squared_to(out[0])<EPS*EPS:out.remove_at(out.size()-1)
    return out

func component(id:String,dimensions:Vector2,anchor:Vector2,iface:String,depth:String,normal_side:String,mate:String,material:String)->void:
    var row={"id":id,"logical_size":dimensions,"anchor":anchor,"interface":iface,"depth":depth,
        "surface_facing":normal_side,"connect_to":mate,"material":material}
    registry.append(row)
    if dimensions.x<1. or dimensions.y<1. or iface.is_empty() or depth not in host.LAYERS or mate.is_empty() or material.is_empty() or normal_side.is_empty():
        problems.append("component missing registered size, plane, facing or contact: "+id)

func true_support(name:String,part:Vector2,bearing:Vector2,allow:=2.)->void:
    var gap:=part.distance_to(bearing)
    support_edges.append({"id":name,"actual_endpoint":part,"receiving_endpoint":bearing,"gap_px":gap,"tolerance":allow})
    if gap>allow:problems.append("unsupported interface: "+name+" "+str(gap))

func mesh_surface(name:String,band:String,id:String,polys:Array,origin:Vector2,period:Vector2,tint:Color,kind:="face",shifted_z:=0,
        explicit_face_uv:Array=[])->Polygon2D:
    var node:=Polygon2D.new()
    node.name=name
    var rule=host.LAYERS[band]
    var pair:Dictionary=host.tex(id,str(rule[3]))
    node.texture=pair.texture
    node.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
    node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    node.light_mask=int(rule[2]);node.z_index=shifted_z
    node.color=Color(tint.r,tint.g,tint.b,1.)
    var vertices:=PackedVector2Array()
    var uvs:=PackedVector2Array()
    var faces:Array[PackedInt32Array]=[]
    for ii in range(polys.size()):
        var poly:PackedVector2Array=polys[ii]
        var clean:=unique_vertices(poly)
        if clean.size()<3:continue
        var start:=vertices.size()
        var triangles:=Geometry2D.triangulate_polygon(clean)
        if triangles.is_empty():
            problems.append("untriangulable surface "+name)
            continue
        vertices.append_array(clean)
        for v in clean:
            var coordinate:Vector2=v-origin
            if not explicit_face_uv.is_empty():coordinate=explicit_face_uv[ii][poly.find(v)]
            uvs.append(uv_from(coordinate,Vector2.ZERO,period,node.texture.get_size()))
        for i in range(0,triangles.size(),3):
            faces.append(PackedInt32Array([start+triangles[i],start+triangles[i+1],start+triangles[i+2]]))
    node.polygon=vertices;node.uv=uvs;node.polygons=faces
    node.antialiased=false
    node.set_meta("component",id)
    node.set_meta("band",band)
    node.set_meta("structure_kind",kind)
    host.nodes[band].add_child(node,true)
    host.sprites.append(node)
    var material:Material=node.material
    rendering_records.append({"node":node,"color":node.color,"kind":kind,"band":band,
        "texture":node.texture,"material":material})
    section_records.append({"id":name,"layer":band,"kind":kind,"n_vertices":vertices.size(),"uv_vertices":uvs.size(),
        "face_count":faces.size(),"coordinate_origin":origin,"world_period":period})
    return node

func planes(name:String,band:String,id:String,r:PackedVector2Array,orig:Vector2,period:Vector2,tint:Color,kind:="mechanics",
        local_z:=0)->Polygon2D:
    return mesh_surface(name,band,id,[r],orig,period,tint,kind,local_z)

func continuous(name:String,wall:Rect2,band:String,mat:String,phase:Vector2,course:Vector2,tint:Color,openings:Array,
        local_z:=0,role:="face",mask:=-1)->Polygon2D:
    var rings:Array=[]
    audit_openings(wall,openings)
    for o in openings:rings.append(o.ring)
    var material_facets:=wall_trays(wall,rings)
    var f:=mesh_surface(name,band,mat,material_facets,phase,course,tint,role,local_z)
    if mask>=0:f.light_mask=mask
    var f_area:=0.
    for tray in material_facets:f_area+=polygon_area(tray)
    var holes_total:=0.
    for ring in rings:holes_total+=polygon_area(ring)
    var mismatch:=absf(wall.get_area()-holes_total-f_area)
    if mismatch>.1:problems.append(name+": mesh area does not equal facades minus real apertures "+str(mismatch))
    var blocked:=0
    var samples:=0
    for ring in rings:
        var b:=bounds_of(ring)
        for i in range(1,8):
            for j in range(1,8):
                var s=b.position+b.size*Vector2(float(i)/8.,float(j)/8.)
                if not Geometry2D.is_point_in_polygon(s,ring):continue
                samples+=1
                for tray in material_facets:
                    if Geometry2D.is_point_in_polygon(s,tray):
                        blocked+=1
                        break
    if blocked!=0:problems.append(name+": some opening interior points still have front wall polygons")
    var uv_matches:=0
    var usage:Dictionary={}
    for k in range(f.polygon.size()):
        var p:Vector2=f.polygon[k]
        if usage.has(p):
            if (f.uv[k] as Vector2).distance_to(usage[p])>.00001:
                problems.append(name+": unequal texel phase at a shared vertex")
            uv_matches+=1
        else:usage[p]=f.uv[k]
    var metadata:Array=[]
    for o in openings:metadata.append(o.perimeter_spec())
    facades.append({"name":name,"wall_area":wall.get_area(),"holes_area":holes_total,"mesh_area":f_area,"mismatch":mismatch,
        "opening_samples":samples,"false_fills":blocked,"shared_uv_checks":uv_matches,"faces":material_facets.size(),
        "registered_openings":metadata})
    clip_base_by_plane[name]={"wall":wall,"holes":rings}
    return f

func audit_openings(wall:Rect2,the_openings:Array)->void:
    var ids:Dictionary={}
    for i in range(the_openings.size()):
        var o=the_openings[i]
        if ids.has(o.key) or o.ring.size()<4 or o.function_note.is_empty() or o.adjoining_plane==&"" or o.thickness<1. or o.beyond<0.:
            problems.append("missing opening volume or duplicate interface: "+str(o.key));continue
        ids[o.key]=true
        for v:Vector2 in o.ring:
            if not wall.grow(.01).has_point(v):
                problems.append("overhanging "+str(o.key)+" crossing face bounds")
                break
        for j in range(i):
            var p=the_openings[j]
            if not Geometry2D.intersect_polygons(o.ring,p.ring).is_empty():
                problems.append("intersecting wall apertures: "+str(o.key)+"/"+str(p.key))

func opening_returns(o,band:String,mat:String,phase:Vector2,period:Vector2,tint:Color,intake_tint:Color,below_z:=-1)->PackedVector2Array:
    # A single orthographic projective convention for all section planes.
    # Actual wall thickness is visible in recessed edges, lights and casts.
    var near:PackedVector2Array=o.ring
    var far_side:=PackedVector2Array()
    var bounds:=bounds_of(near)
    var inset:=minf(float(o.lining),bounds.size.x*.17)
    var squeeze:=Vector2(1.-2.*inset/bounds.size.x,1.-2.*inset/bounds.size.y)
    for q:Vector2 in near:
        var v:Vector2=o.axis+(q-o.axis)*squeeze+ALIGNED_PROJECTION*float(o.thickness)
        # A door/recess threshold is an actual lower landing, not the end
        # of a hollow picture. A round embedded rose is on its own axis.
        if o.kind!="rose" and absf(q.y-bounds.end.y)<.15:v.y=o.rear_floor
        far_side.append(v)
    if polygon_area(far_side)<5.:
        problems.append("collapsed rear opening: "+str(o.key))
    var classifications:Dictionary={"soffit":[],"jamb-left":[],"jamb-right":[],"threshold":[]}
    var side_uvs:Dictionary={"soffit":[],"jamb-left":[],"jamb-right":[],"threshold":[]}
    var perimeter_cursor:=0.
    for i in range(near.size()):
        var j=(i+1)%near.size()
        var middle:Vector2=(near[i]+near[j])*.5-o.axis
        var k:="jamb-left" if middle.x<0. else "jamb-right"
        if absf(middle.y)/bounds.size.y>absf(middle.x)/bounds.size.x:
            k="threshold" if middle.y>0. else "soffit"
        var turn:=PackedVector2Array([near[i],near[j],far_side[j],far_side[i]])
        var edge_metric:float=near[i].distance_to(near[j])
        if polygon_area(turn)>EPS:
            classifications[k].append(turn)
            # Different physical plane, different surface tangent.
            # Preserve exact same texture coordinates at joined return
            # edges along this actual stone perimeter (not screen x/y).
            var node_end:=perimeter_cursor+edge_metric
            side_uvs[k].append(PackedVector2Array([
                Vector2(perimeter_cursor,0.),Vector2(node_end,0.),
                Vector2(node_end,o.thickness),Vector2(perimeter_cursor,o.thickness)]))
        perimeter_cursor+=edge_metric
    # Paint front returns under the connected main face; all still native
    # lightable. The downstream room has its own MASK and real parallax.
    for q in classifications:
        var amount:float={"soffit":.64,"jamb-left":.79,"jamb-right":.67,"threshold":.92}[q]
        if not classifications[q].is_empty():
            mesh_surface(str(o.key)+" / "+q,band,mat,classifications[q],phase,period,tint*amount,
                "jamb" if str(q).begins_with("jamb") else q,below_z,side_uvs[q])
    ports.append({"id":str(o.key),"front":Array(near),"back":Array(far_side),"depth":o.thickness,
        "uninterrupted_view_beyond":o.beyond,"actual_floor_y":o.bearing.y,"rear_floor_y":o.rear_floor,
        "receiving_plane":str(o.adjoining_plane),"section_pose":ALIGNED_PROJECTION})
    if o.solid_jambs and o.kind!="rose":
        # Tester receives only physical jamb bodies, never an occluder
        # covering the opening. Shadow contacts stay on player-aligned plane.
        var wallbase:float=o.bearing.y
        for x in [bounds.position.x-1.,bounds.end.x-8.]:
            host.attach_block(Rect2(x,bounds.position.y+bounds.size.y*.41,9.,maxf(6.,wallbase-bounds.position.y-bounds.size.y*.41)))
    return far_side

func audit_nested_clearance(ring:PackedVector2Array,region:PackedVector2Array,margin:float,why:String)->void:
    var closest:=INF
    for q in ring:
        if not Geometry2D.is_point_in_polygon(q,region):
            problems.append("opening clipped by nearer physical structure: "+why)
            return
        for j in range(region.size()):
            var nearest:=Geometry2D.get_closest_point_to_segment(q,region[j],region[(j+1)%region.size()])
            closest=minf(closest,q.distance_to(nearest))
    support_edges.append({"id":"nested visible section / "+why,"actual_clearance":closest,"minimum_required":margin})
    if closest<margin:problems.append("inset window cannot be seen without intersecting its soffit: "+str(closest))

func depth_hue(entry:Dictionary)->Color:
    if entry.kind=="rear":return Color("526f91") if entry.band=="deep" else Color("6b7297")
    if entry.kind=="jamb":return Color("b08683")
    if entry.kind=="soffit":return Color("926b81")
    if entry.kind=="threshold":return Color("92a76f") if entry.band=="path" else Color("71947b")
    return DEPTH_HUES[entry.band]

func diagnostic(which:String)->void:
    # Museum modes are strictly an explicit evidence flag; beauty choice
    # never touches underlying textures, normals, dimming, contact shadows.
    for entry in rendering_records:
        var node:Polygon2D=entry.node
        if not is_instance_valid(node):continue
        if which=="beauty" or which=="albedo":
            node.texture=entry.texture
            node.color=entry.color
            node.material=entry.material
        elif which in ["geometry","depth"]:
            node.texture=null
            node.color=depth_hue(entry) if which=="depth" else SECTION_HUES[entry.kind]
            var inert=CanvasItemMaterial.new()
            inert.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
            node.material=inert

func evidence_mode(which:String)->void:
    diagnostic(which)
    # Additional structure artwork remains visible as its actual alpha
    # silhouette, but not as painted texels. Its declared facing/layer
    # is carried by the same view transform, not refitted to the screenshot.
    if which in ["geometry","depth"]:
        if not debug_sprite_mats.is_empty():return
        var shader:=Shader.new()
        shader.code=DIAGNOSTIC_CANVAS
        for o in host.sprites:
            if not is_instance_valid(o) or not o is Sprite2D:continue
            debug_sprite_mats.append([o,o.material])
            var flat:=ShaderMaterial.new()
            flat.shader=shader
            var group:String=str(o.get_meta("band","structure"))
            var component_id:String=str(o.get_meta("component",""))
            var section_hue:Color=Color("7d7d9e") if component_id=="n02-rose" else DEPTH_HUES[group]
            flat.set_shader_parameter("palette",section_hue if which=="depth" else SECTION_HUES["mechanics"])
            o.material=flat
        for o in host.panes:
            if not is_instance_valid(o):continue
            retired_overlay.append([o,o.visible])
            o.hide()
    else:
        for v in debug_sprite_mats:
            if is_instance_valid(v[0]):v[0].material=v[1]
        debug_sprite_mats.clear()
        for v in retired_overlay:
            if is_instance_valid(v[0]):v[0].visible=v[1]
        retired_overlay.clear()

func proof()->Dictionary:
    return {"wall_passes":facades,"visible_returns":ports,"mesh_entries":section_records,"registered_components":registry,
        "connected_bearings":support_edges,"violations":problems,
        "art_hard_gate":false,"single_projection_vector":ALIGNED_PROJECTION,
        "split_texture_space_is_cause_not_screen_space":true}
