extends Node2D
## Standalone profile test. This is deliberately not the 61-room play scene.
const KIT = preload("res://world/w01a/ArchitecturalAssembly2D.gd")
const MEDIA = "res://world/w01a/materials/"
const DATA = "res://world/w01a/sample-profiles.json"
const LAYERS = {
    "deep": [-12, 1., 8, "far"], "wall": [-8, 1., 4, "mid"],
    "structure": [-3, 1., 1, "near"], "path": [-1, 1., 1, "near"]
}
var nodes: Dictionary={}
var sprites: Array=[]
var panes: Array=[]
var cache: Dictionary={}
var profiles: Array=[]
var layer: Node2D
var base_color: CanvasModulate
var info: Label
var stage_bg: ColorRect
var daylight: PointLight2D
var assembly
var enabled := true
var light_on := true
var active := 0
var view: String = "beauty"

func _ready() -> void:
    profiles=JSON.parse_string(FileAccess.get_file_as_string(DATA)).profiles
    stage_bg=ColorRect.new()
    stage_bg.size=Vector2(1280.,720.)
    stage_bg.color=Color("21282c")
    add_child(stage_bg)
    stage_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
    info=Label.new()
    info.position=Vector2(43.,38.)
    info.z_index=16
    info.add_theme_font_size_override("font_size",18)
    add_child(info)
    build_example(0)

func texture_file(file: String) -> Texture2D:
    if FileAccess.file_exists(file):
        var body:=Image.new()
        if body.load_png_from_buffer(FileAccess.get_file_as_bytes(file))==OK:
            return ImageTexture.create_from_image(body)
    return load(file) as Texture2D

func tex(id: String, depth: String) -> Dictionary:
    var k:=id+"_"+depth
    if cache.has(k):return cache[k]
    var d:=texture_file(MEDIA+id+".png")
    var n:=texture_file(MEDIA+id+"-"+depth+".png")
    assert(d!=null and n!=null and d.get_size()==n.get_size())
    var c:=CanvasTexture.new()
    c.diffuse_texture=d
    c.normal_texture=n if enabled else null
    c.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
    c.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    c.specular_color=Color(.05,.05,.044)
    cache[k]={"texture":c,"normal":n}
    return cache[k]

func attach_block(rect: Rect2) -> void:
    var block:=LightOccluder2D.new()
    var poly:=OccluderPolygon2D.new()
    poly.polygon=KIT.rectangle(rect)
    block.occluder=poly
    block.occluder_light_mask=16
    nodes["structure"].add_child(block)

func xy(pair: Array) -> Vector2:
    return Vector2(float(pair[0]),float(pair[1]))

func build_example(which: int) -> void:
    if is_instance_valid(layer):
        remove_child(layer)
        layer.free()
    active=which
    nodes.clear();sprites.clear();panes.clear()
    layer=Node2D.new()
    add_child(layer)
    base_color=CanvasModulate.new()
    layer.add_child(base_color)
    for k in LAYERS:
        var l:=Node2D.new()
        l.z_index=LAYERS[k][0]
        layer.add_child(l)
        nodes[k]=l
    var sample:Dictionary=profiles[which]
    var ring:=PackedVector2Array()
    for pair:Array in sample.front_ring:ring.append(xy(pair))
    var frame:=KIT.bounds_of(ring)
    var wall:=frame.grow_individual(120.,65.,142.,98.)
    var ratio:=minf(975./wall.size.x,491./wall.size.y)
    layer.scale=Vector2.ONE*ratio
    layer.position=Vector2(640.,361.)-wall.get_center()*ratio
    var x:Vector2=xy(sample.axis)
    assembly=KIT.new().bind(self)
    var field=KIT.profile(sample.room,sample.kind,ring,x,Vector2(x.x,frame.end.y),
        sample.thickness,sample.recess,10.,sample.rear_floor,sample.facing,
        "Visible true aperture in this reusable sample","different receiving stone plane",sample.kind!="rose")
    assembly.continuous("Grounded rear receiving solid",wall.grow(43.),"deep",sample.returned_material,
        Vector2(4.,11.),Vector2(236.,153.),Color(.60,.66,.68),[],-4,"rear",8)
    assembly.continuous("Shared UV wall with real void",wall,"structure",sample.facing,Vector2(0.,59.),
        Vector2(226.,139.),Color(.94,.91,.82),[field],0,"face")
    assembly.opening_returns(field,"structure",sample.facing,Vector2(0.,59.),Vector2(226.,139.),
        Color(.89,.95,.86),Color(.72,.77,.71),-1)
    var apron:=KIT.rectangle(Rect2(wall.position.x,wall.end.y,wall.size.x,30.))
    assembly.planes("Connected stone support plane","path",sample.facing,apron,Vector2(0.,59.),
        Vector2(226.,139.),Color(.78,.82,.76),"threshold")
    assembly.true_support("Facing reaches connected support",Vector2(x.x,wall.end.y),Vector2(x.x,wall.end.y))
    assembly.component("Registered section",frame.size,frame.position,"opening cut with continuous surfaces",
        "structure","shared projection / actual returns","support and rear aperture",sample.facing)
    var gradient:=Gradient.new()
    gradient.colors=PackedColorArray([Color(1.,1.,1.,1.),Color(1.,1.,1.,.0)])
    var radial:=GradientTexture2D.new()
    radial.gradient=gradient
    radial.width=256;radial.height=256
    radial.fill=GradientTexture2D.FILL_RADIAL
    radial.fill_from=Vector2(.5,.5);radial.fill_to=Vector2(1.,.5)
    daylight=PointLight2D.new()
    daylight.texture=radial
    daylight.texture_scale=maxf(1.,frame.size.x/126.)
    daylight.position=Vector2(frame.end.x+30.,x.y-33.)
    daylight.height=69.
    daylight.color=Color("f8d5b0")
    daylight.energy=.83
    daylight.shadow_enabled=true
    daylight.shadow_item_cull_mask=16
    daylight.range_item_cull_mask=1|4|8
    layer.add_child(daylight)
    apply_view()

func apply_view() -> void:
    assembly.evidence_mode(view)
    daylight.visible=view=="beauty" and light_on
    base_color.color=Color("bdc5c6") if view=="beauty" else Color.WHITE
    for val in cache.values():
        val.texture.normal_texture=val.normal if enabled else null
    info.text=profiles[active].sample_title+"  //  "+view
    info.text+="\n1-3 section | F1 lit | F2 albedo | F3 untextured | F4 depth | N normal | L light"
    info.text+="\nIsolated assembly sample; not the full gameplay scene."

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:return
    match event.keycode:
        KEY_1,KEY_2,KEY_3:build_example(event.keycode-KEY_1)
        KEY_F1:view="beauty";apply_view()
        KEY_F2:view="albedo";apply_view()
        KEY_F3:view="geometry";apply_view()
        KEY_F4:view="depth";apply_view()
        KEY_N:enabled=not enabled;apply_view()
        KEY_L:light_on=not light_on;apply_view()
