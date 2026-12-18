extends RefCounted
## Runtime binding. Only registered ImgGen-derived sprites enter the world.
var rows: Dictionary = {}
var cache: Dictionary = {}
var normal_enabled := true
var specular_enabled := true
var active: Dictionary = {}
var first_bind: Dictionary = {}
var falloff: GradientTexture2D

func _init() -> void:
    var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
    for group: String in ["assets","actors","kit"]:
        for item: Dictionary in index.get(group,[]):
            rows[item.id] = item
    var ramp := Gradient.new()
    ramp.offsets = PackedFloat32Array([0.0,0.18,0.55,0.83,1.0])
    ramp.colors = PackedColorArray([Color.WHITE,Color(0.92,0.92,0.92),Color(0.36,0.36,0.36),Color(0.06,0.06,0.06),Color.BLACK])
    falloff = GradientTexture2D.new()
    falloff.gradient = ramp
    falloff.fill = GradientTexture2D.FILL_RADIAL
    falloff.fill_from = Vector2(0.5,0.5)
    falloff.fill_to = Vector2(1.0,0.5)
    falloff.width = 256
    falloff.height = 256

func bundle(id: String) -> Dictionary:
    if cache.has(id):
        return cache[id]
    var data: Dictionary = rows[id]
    var t := CanvasTexture.new()
    var maps: Dictionary = {}
    for k: String in data.textures:
        var path: String = "res://" + str(data.textures[k])
        var tex := load(path) as Texture2D
        if not tex or tex.get_size()!=Vector2(data.pixel_size[0],data.pixel_size[1]):
            push_error("KNELL_MISSING "+path)
            continue
        maps[k] = tex
    t.diffuse_texture = maps.albedo
    if normal_enabled and maps.has("normal"):
        t.normal_texture = maps.normal
    if maps.has("specular"):
        t.specular_texture = maps.specular
        t.specular_shininess = float(data.lobe.shininess)
        t.specular_color = Color.WHITE if specular_enabled else Color.BLACK
    else:
        t.specular_color = Color.BLACK
    var frames: Dictionary = data.get("frames",{})
    var size: Array = frames.get("cell",data.pixel_size)
    t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var entry := {"canvas":t,"maps":maps,"dims":Vector2(size[0],size[1]),"cols":int(frames.get("columns",1)),"rows":int(frames.get("rows",1))}
    cache[id] = entry
    return entry

func normals(enabled: bool) -> void:
    normal_enabled = enabled
    for item: Dictionary in cache.values():
        if item.maps.has("normal"):
            item.canvas.normal_texture = item.maps.normal if enabled else null

func specular(on: bool) -> void:
    specular_enabled = on
    for item: Dictionary in cache.values():
        if item.maps.has("specular"):
            item.canvas.specular_color = Color.WHITE if on else Color.BLACK

func bind(obj: Sprite2D, id: String, anchor := Vector2(0.5,1), frame_index := 0) -> void:
    var item := bundle(id)
    if obj.texture != item.canvas:
        obj.texture = item.canvas
        obj.centered = false
        obj.hframes = item.cols
        obj.vframes = item.rows
        obj.offset = -(item.dims*anchor).round()
        obj.set_meta("art",id)
        obj.light_mask = int(rows[id].space.receive)
        if not first_bind.has(id) and obj.is_inside_tree():
            first_bind[id] = true
            var extra: String = " normal="+str(item.maps.normal.resource_path) if item.maps.has("normal") else ""
            if item.maps.has("specular"):
                extra+=" specular="+str(item.maps.specular.resource_path)+" power="+str(item.canvas.specular_shininess)
            extra+=" mask="+str(obj.light_mask)
            print("ART_BIND ",obj.get_path()," id=",id," albedo=",item.maps.albedo.resource_path,extra)
    obj.offset=-(item.dims*anchor).round()
    if obj.frame!=frame_index:
        obj.frame = frame_index

func sprite(parent: Node, id: String, at: Vector2, tint := Color.WHITE,
            anchor := Vector2(0.5,1), z := 0, frame_index := 0) -> Sprite2D:
    var obj := Sprite2D.new()
    obj.name = id
    parent.add_child(obj,true)
    obj.position = at
    obj.self_modulate = tint
    obj.z_index = z
    obj.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    bind(obj,id,anchor,frame_index)
    return obj

func glow(parent: Sprite2D, alpha: float) -> Sprite2D:
    var obj := Sprite2D.new()
    parent.add_child(obj)
    var fx := CanvasItemMaterial.new()
    fx.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    fx.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    obj.material = fx
    obj.texture = bundle(parent.get_meta("art")).maps.emissive
    obj.offset = parent.offset
    obj.centered = false
    obj.modulate.a = alpha
    return obj

func lamp(parent: Node, at: Vector2, radius: float, color: Color, energy: float, height := 64.0, mask := 3) -> PointLight2D:
    var lamp_node := PointLight2D.new()
    parent.add_child(lamp_node)
    lamp_node.position = at
    lamp_node.texture = falloff
    lamp_node.texture_scale = radius/128
    lamp_node.color = color
    lamp_node.energy = energy
    lamp_node.height = height
    lamp_node.range_item_cull_mask = mask
    return lamp_node

func blocker(sprite_node: Sprite2D, mask := 1, target: Node2D=null) -> LightOccluder2D:
    # Shape is the measured source envelope in its own local coordinate frame.
    # Cropped stone shafts use their visible rectangle, never the uncut sheet.
    var item: Dictionary = rows[sprite_node.get_meta("art")]
    if not item.has("blocker"):return null
    var points := PackedVector2Array()
    if sprite_node.region_enabled:
        var r := sprite_node.get_rect()
        points = PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
    else:
        for pair:Array in item.blocker:
            points.append(Vector2(pair[0],pair[1])+sprite_node.offset)
    var source := OccluderPolygon2D.new()
    source.cull_mode=OccluderPolygon2D.CULL_DISABLED
    source.polygon=points
    var block := LightOccluder2D.new()
    block.occluder=source
    block.occluder_light_mask=mask
    block.sdf_collision=false
    if target==null:
        sprite_node.add_child(block)
    else:
        target.add_child(block)
        block.transform=sprite_node.transform
    return block
