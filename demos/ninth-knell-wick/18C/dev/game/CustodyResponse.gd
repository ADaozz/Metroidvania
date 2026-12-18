extends MeshInstance2D
## Tessellated existing approved-shape sprite, not a new sequence of generated art.
var attend:=0.
var warmth:=0.
var answer:=0.
var breath:=0.
var looking:=-1.
var was_lifted:=false
var gesture:=0
var at_warm:=false
var pulse:=0
var attention_hold:=0
var greeting:=0.
var greeting_hold:=0
var ink:ShaderMaterial

func setup():
    texture=preload("res://textures/custody_sitter.png")
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    var w:=float(texture.get_width())
    var h:=float(texture.get_height())
    var points=PackedVector2Array()
    var uvs=PackedVector2Array()
    var triangles=PackedInt32Array()
    const NX=12
    const NY=16
    for y in NY+1:
        for x in NX+1:
            var uv=Vector2(float(x)/NX,float(y)/NY)
            points.append(uv*Vector2(w,h))
            uvs.append(uv)
            if x<NX and y<NY:
                var i=y*(NX+1)+x
                triangles.append_array(PackedInt32Array([i,i+1,i+NX+1,i+1,i+NX+2,i+NX+1]))
    var arrays=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=points
    arrays[Mesh.ARRAY_TEX_UV]=uvs
    arrays[Mesh.ARRAY_INDEX]=triangles
    var model=ArrayMesh.new()
    model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
    mesh=model
    ink=ShaderMaterial.new()
    ink.shader=preload("res://shaders/custody_response.gdshader")
    material=ink

func respond(t:int,distance:float,lifted:bool,heated:bool, high_idle:bool):
    var distance_abs:=absf(distance)
    if high_idle and distance_abs<306.:
        greeting_hold=26
    elif greeting_hold>0:
        greeting_hold-=1
    var greeting_goal:=1. if high_idle and greeting_hold>0 else 0.
    greeting=move_toward(greeting,greeting_goal,.075 if high_idle else .095)
    # This weight fades during descent well before the existing arm reply.
    var head_turn:=lerpf(.31,-.42,greeting)*looking*-1.
    ink.set_shader_parameter("greeting_weight", maxf(greeting,1. if high_idle else 0.))
    ink.set_shader_parameter("greeting_turn", head_turn)
    if distance_abs<191.:
        attention_hold=34
    elif attention_hold>0:
        attention_hold-=1
    attend=move_toward(attend,1. if attention_hold>0 else 0.,.065 if attention_hold>0 else .038)
    looking=move_toward(looking,signf(distance) if distance_abs>28. else looking,.056)
    if lifted and not was_lifted:
        was_lifted=true
        gesture=46
    # Reserve the warm reply until the player no longer overlaps her arm.
    if heated and not at_warm and distance < -142.:
        at_warm=true
        pulse=85
    warmth=move_toward(warmth,1. if heated else 0.,.024)
    var u:=46-gesture
    var q:=85-pulse
    answer=(smoothstep(1.,13.,float(u))*(1.-smoothstep(24.,45.,float(u)))) if gesture>0 else (smoothstep(0.,16.,float(q))*(1.-smoothstep(42.,84.,float(q)))) if pulse>0 else 0.
    gesture=maxi(0,gesture-1)
    pulse=maxi(0,pulse-1)
    breath=-sin(float(t)*lerpf(.088,.057,warmth))*lerpf(1.,1.75,warmth)
    ink.set_shader_parameter("attend",attend)
    ink.set_shader_parameter("warmth",warmth)
    ink.set_shader_parameter("answer",answer)
    ink.set_shader_parameter("breath",breath)
    ink.set_shader_parameter("direction",looking)

func reset_visit():
    attend=0.
    warmth=0.
    answer=0.
    breath=0.
    looking=-1.
    attention_hold=0
    greeting=0.
    greeting_hold=0
    was_lifted=false
    gesture=0
    at_warm=false
    pulse=0
