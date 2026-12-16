extends RefCounted
## Small in-engine light helpers. These have no role in generating artwork.
static func unlit(additive := false) -> CanvasItemMaterial:
    var fx := CanvasItemMaterial.new()
    fx.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    fx.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if additive else CanvasItemMaterial.BLEND_MODE_MIX
    return fx

static func pool(parent: Node, art, at: Vector2, size: Vector2, color: Color, z:=0) -> Sprite2D:
    var s := Sprite2D.new()
    parent.add_child(s)
    s.texture = art.falloff
    s.material = unlit(true)
    s.position = at
    s.z_index = z
    s.scale = size/256.0
    s.self_modulate = color
    return s

static func contact(parent: Node, art, width: float, strength := .66) -> Sprite2D:
    var shadow := Sprite2D.new()
    shadow.texture = art.falloff
    parent.add_child(shadow)
    shadow.z_index = -2
    var sh := ShaderMaterial.new()
    sh.shader = load("res://shaders/contact.gdshader")
    shadow.material = sh
    shadow.self_modulate = Color(.07,.03,.089,strength)
    shadow.scale = Vector2(width,19.0)/256.0
    return shadow

static func cast(parent: Node, art, at: Vector2, size: Vector2, lamp_id:String, path:String, z:=0) -> Sprite2D:
    var s := Sprite2D.new()
    s.texture = art.bundle(lamp_id).maps.emissive if path=="rays" else art.bundle(lamp_id).maps.albedo
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/"+path+".gdshader")
    s.material = mat
    s.position = at
    s.scale = size/s.texture.get_size()
    s.z_index = z
    parent.add_child(s)
    return s

static func dust(parent:Node, art, box:Rect2, count:int) -> CPUParticles2D:
    var dust_node := CPUParticles2D.new()
    parent.add_child(dust_node)
    dust_node.texture = art.falloff
    dust_node.material = unlit(true)
    dust_node.position = box.get_center()
    dust_node.amount = count
    dust_node.lifetime = 7.2
    dust_node.preprocess = 6.0
    dust_node.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    dust_node.emission_rect_extents = box.size/2
    dust_node.direction = Vector2(-.65,.48)
    dust_node.spread = 43
    dust_node.initial_velocity_min = 7.0
    dust_node.initial_velocity_max = 25.0
    dust_node.gravity = Vector2(-.2,0)
    dust_node.scale_amount_min = .008
    dust_node.scale_amount_max = .024
    dust_node.color = Color(1,.66,.37,.58)
    var col := Gradient.new()
    col.offsets = PackedFloat32Array([0,.22,.7,1])
    col.colors = PackedColorArray([Color.TRANSPARENT,Color.WHITE,Color(1,.94,.82,.82),Color.TRANSPARENT])
    dust_node.color_ramp = col
    return dust_node
