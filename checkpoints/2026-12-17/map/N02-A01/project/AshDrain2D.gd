extends "res://Lead2D.gd"
## A01 repairs the existing real downward footfall geometry. Illustrated
## machinery is atomized (ImgGen end ring and original registration); an
## inspection leaf follows a real physical input but opens no phantom gate.
const ASH_ROOT="a01-ash-mouth"
var ash_hood:Sprite2D
var service_leaf:Sprite2D
var inspector_depth_lamp:PointLight2D
var diagnostic_toggled=false
var born_floor=650.
var ash_maintenance_x=614.
var real_lower_section:Array=[]
var source_recess:Array=[]
var climbed_steps:Array=[]
var ash_inspection_floor_note:Array=[]
var actual_cast_joinery:Array=[]
func tex(id:String,depth:String)->Dictionary:
    if id!=ASH_ROOT:return super.tex(id,depth)
    var key=id+"_"+depth
    if cache.has(key):return cache[key]
    var mat:=CanvasTexture.new()
    mat.diffuse_texture=file_tex(id)
    var nm:=file_tex(id+"-"+depth,true)
    assert(nm.get_size()==mat.diffuse_texture.get_size())
    mat.normal_texture=nm if enabled else null
    mat.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    mat.specular_color=Color(.29,.27,.20) if depth=="near" else Color(.14,.14,.11)
    mat.specular_shininess=.57
    cache[key]={"texture":mat,"normal":nm,"exact_pair":true}
    return cache[key]
func compose(id:String,r,portals:Array)->void:
    born_floor=r.floor
    ash_maintenance_x=r.span*.476
    var f:float=r.floor
    var w:float=r.span
    back_air(Color("23282b"),Color("33383a"))
    # The flue sits against cool rear stones, under visible support from W
    # above. Its shape cuts away a real architectural hole, not a wall card.
    stone_mass(-214.,w+218.,-145.,f+76.,"deep",Color(.52,.61,.61))
    var recess_start=w*.32
    var recess_end=w*.694
    soot(-180.,recess_start-22.,-118.,f+16.,"wall",Color(.61,.65,.62))
    soot(recess_end+27.,w+173.,-118.,f+16.,"wall",Color(.60,.65,.63))
    soot(recess_start-36.,recess_end+46.,-114.,f-392.,"wall",Color(.57,.61,.60))
    soot(recess_start+27.,recess_end-22.,f-377.,f+4.,"mid",Color(.50,.58,.57))
    # Existing nearby circuits remain separate from the distant vent and
    # reflected sky. A narrow rear seam lets in diffuse grey air, not sun.
    place("lead-sash","mid",Rect2(recess_start+37.,f-339.,239.,100.),Color(.49,.59,.59))
    sky_catch(Vector2(recess_start+149.,f-307.),219.,.21,4|8,"Cooled distant ash-air behind partition")
    var west:PackedVector2Array=PackedVector2Array([Vector2(recess_start-21.,f-408.),Vector2(recess_start+48.,f-356.),Vector2(recess_start+48.,f-97.),Vector2(recess_start-21.,f+6.)])
    var east:PackedVector2Array=PackedVector2Array([Vector2(recess_end-38.,f-358.),Vector2(recess_end+24.,f-400.),Vector2(recess_end+24.,f+5.),Vector2(recess_end-38.,f-100.)])
    source_recess=[Array(west),Array(east)]
    route_plane("lead-course","structure",west,Color(.70,.75,.65))
    route_plane("lead-course","structure",east,Color(.60,.68,.63))
    wooden_header(recess_start-56.,recess_end+49.,f-417.,271.,36.,Color(.75,.77,.69),4.)
    support(recess_start-22.,f-414.,f+5.,40.,"structure",Color(.74,.75,.67),true)
    support(recess_end+24.,f-417.,f+5.,44.,"structure",Color(.67,.73,.67),true)
    # The black channel can be discovered below the glassworks: an overhead
    # angled cast feeder has an actual spring seated on the room-side pier,
    # finishing in the mounting head. The former random arch under a window
    # is not reused.
    var x=ash_maintenance_x
    var face=PackedVector2Array([Vector2(x+146.,f-308.),Vector2(x+175.,f-283.),Vector2(x+52.,f-198.),Vector2(x+17.,f-206.)])
    var cheek=PackedVector2Array([Vector2(x+175.,f-283.),Vector2(x+175.,f-263.),Vector2(x+52.,f-176.),Vector2(x+52.,f-198.)])
    route_plane("lead-course","wall",face,Color(.72,.74,.63))
    route_plane("lead-course","structure",cheek,Color(.58,.63,.56))
    place("rail-truss","structure",Rect2(x+70.,f-314.,149.,102.),Color(.70,.71,.64))
    place("rail-post","structure",Rect2(x+194.,f-327.,27.,324.),Color(.68,.73,.65))
    attach_block(Rect2(x+193.,f-313.,24.,308.))
    place("rail-curb","structure",Rect2(x+5.,f-206.,66.,17.),Color(.73,.75,.67))
    var throat=PackedVector2Array([Vector2(x+8.,f-194.),Vector2(x+70.,f-193.),Vector2(x+47.,f-167.),Vector2(x+13.,f-168.)])
    route_plane("lead-course","structure",throat,Color(.71,.71,.60))
    place("rail-curb","structure",Rect2(x-4.,f-178.,68.,15.),Color(.76,.79,.68))
    place("lead-chain","wall",Rect2(x-66.,f-232.,17.,81.),Color(.68,.69,.57))
    actual_cast_joinery=[Array(face),Array(cheek),Array(throat)]
    var receiver=Rect2(ash_maintenance_x-108.,f-113.,218.,100.)
    soot(receiver.position.x-12.,receiver.end.x+18.,f-164.,f-10.,"wall",Color(.48,.55,.54))
    # Floor-mounted flanges are presentation behind the character lane.
    # The registered masonry side ramps/trigger/collider remain untouched.
    for xx:float in [x-102.,x+100.]:
        place("rail-post","structure",Rect2(xx-12.,f-137.,25.,119.),Color(.77,.76,.64))
        place("rail-curb","structure",Rect2(xx-17.,f-24.,36.,17.),Color(.73,.77,.66))
        attach_block(Rect2(xx-8.,f-121.,16.,113.))
        contact_stamp(Vector2(xx,f-4.),51.,17.,.62)
        actual_cast_joinery.append([xx,f-137.,f-18.,f-7.])
    # Can look through the louver into separated middle/far ash sleeves.
    # Unmoving surrounding head stays fixed; the small lower grille only
    # shifts for the real inspection command. It is not path collision.
    service_leaf=place("rail","wall",Rect2(ash_maintenance_x-71.,f-102.,145.,73.),Color(.66,.69,.60))
    ash_hood=place(ASH_ROOT,"structure",Rect2(ash_maintenance_x-116.,f-177.,232.,93.),Color(.86,.83,.72))
    tread_run(receiver.position.x-7.,receiver.end.x+10.,f-32.,"structure",Color(.72,.76,.66),128.,22.)
    tread_run(receiver.position.x-19.,receiver.end.x+24.,f-10.,"path",Color(.71,.74,.65),130.,22.)
    contact_stamp(Vector2(ash_maintenance_x,f+3.),234.,29.,.42)
    mount_lamp("rail-lamp",recess_start-4.,f-167.,42.,80.,true,"Low warm maintenance lamp integrated in A01 ash pier",true,.96)
    inspector_depth_lamp=light(Vector2(ash_maintenance_x+6.,f-119.),146.,Color("c8aa79"),.16,79.,1|2|4,true)
    inspector_depth_lamp.name="Very small ash head service opening reflection"
    var upstairs:Dictionary={}
    for g in portals:
        if str(g.link.b)=="W02":upstairs=g
        else:ash_access(g)
    if not upstairs.is_empty():
        aligned_return_steps(upstairs,f)
    rail_floor(r,true)
    # Read the feet against the physical floor rather than a homogeneous
    # texture plane continuing underneath the step section.
    tread_run(-150.,w+165.,f-5.,"path",Color(.72,.74,.67),203.,20.)
    ash_inspection_floor_note=[ash_maintenance_x,f]
    real_lower_section=[recess_start,recess_end,f-417.,f]
func aligned_return_steps(g:Dictionary,bottom:float)->void:
    var x:float=g.at.x
    var y:float=g.at.y
    var next_x=x+45.-23.
    var next_y=y+.50*(bottom-y)
    # Both drawn step edges coincide exactly with the real collision body:
    # x-52 y:104×17; x+45-23 mid:65×18. Their side returns are visible
    # beneath, clear that the destination is downstairs and return is up.
    var back_l=PackedVector2Array([Vector2(x-81.,y-168.),Vector2(x-52.,y-141.),Vector2(x-52.,y),Vector2(x-81.,y+2.)])
    var back_r=PackedVector2Array([Vector2(x+55.,y-146.),Vector2(x+82.,y-165.),Vector2(x+82.,y+1.),Vector2(x+55.,y)])
    route_plane("lead-course","structure",back_l,Color(.65,.71,.62))
    route_plane("lead-course","structure",back_r,Color(.61,.69,.62))
    wooden_header(x-79.,x+88.,y-176.,177.,28.,Color(.71,.73,.68),2.)
    soot(x-52.,x+53.,y+7.,bottom+8.,"structure",Color(.72,.73,.65))
    soot(next_x,next_x+65.,next_y+5.,bottom+6.,"structure",Color(.67,.71,.61))
    tread_run(x-52.,x+52.,y-.2,"path",Color(.79,.79,.69),104.,17.)
    tread_run(next_x,next_x+65.,next_y-.3,"path",Color(.75,.79,.68),65.,18.)
    mount_lamp("rail-lamp",x+65.,y-137.,38.,76.,true,"Warm interval arriving from tall workshop above",true,.69)
    climbed_steps=[Vector2(x-52.,y),Vector2(next_x,next_y),Vector2(next_x+65.,bottom)]
func ash_access(g:Dictionary)->void:
    var x:float=g.at.x
    var y:float=g.at.y
    var a=Rect2(x-70.,y-145.,136.,145.)
    soot(x-63.,x+58.,y-144.,y+8.,"wall",Color(.46,.52,.50))
    wooden_header(x-85.,x+88.,y-168.,189.,29.,Color(.72,.72,.65),2.)
    route_plane("lead-course","structure",PackedVector2Array([Vector2(a.position.x-12.,a.position.y),Vector2(a.position.x+20.,a.position.y+24.),Vector2(a.position.x+20.,y-19.),Vector2(a.position.x-12.,y+3.)]),Color(.63,.68,.60))
    route_plane("lead-course","structure",PackedVector2Array([Vector2(a.end.x-12.,a.position.y+25.),Vector2(a.end.x+20.,a.position.y-4.),Vector2(a.end.x+20.,y+3.),Vector2(a.end.x-12.,y-26.)]),Color(.60,.65,.60))
    support(x+77.,y-203.,y+5.,24.,"structure",Color(.68,.73,.68),true)
    mount_lamp("rail-lamp",x-64.,y-138.,33.,70.,true,"Cutting practice approach cue beyond lower ash receiving recess",true,.76)
func inspect_ash_intake(state:bool)->void:
    if state==diagnostic_toggled:return
    diagnostic_toggled=state
    if not is_instance_valid(service_leaf) or not is_instance_valid(inspector_depth_lamp):return
    var tween=p.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    tween.tween_property(service_leaf,"position:y",born_floor-(128. if state else 102.),.35)
    tween.parallel().tween_property(inspector_depth_lamp,"energy",.52 if state else .16,.43)
func story(age:int,known:bool):
    super.story(age,known)
    proof["A01_lower_recess_bounds"]=real_lower_section
    proof["A01_recess_sidewall_face"]=source_recess
    proof["A01_exact_authored_descending_edges"]=climbed_steps
    proof["A01_actual_ash_inspection_position"]=ash_inspection_floor_note
    proof["A01_physical_ash_grille_retracted"]=diagnostic_toggled
    proof["A01_registered_actual_cleanout_art"]=is_instance_valid(ash_hood)
    proof["A01_cast_joinery_collar_and_base_geometry"]=actual_cast_joinery
    if is_instance_valid(inspector_depth_lamp):proof["A01_inspection_source_declared"]=inspector_depth_lamp.energy

