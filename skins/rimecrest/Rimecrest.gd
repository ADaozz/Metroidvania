extends RefCounted
## 绯雪棘冠 · C01 wardrobe layer. Never edits the rig, animation or equipment.
const PREFIX = "res://skins/rimecrest/"
const LAYOUT_SHA = "cee1868f1725c3493f35e398a90b69327fa760b9e87fa1d4fa94dad13d843e45"
const MAPS = ["albedo","normal","mask","weather"]
var host
var original: Dictionary
var jackets: Dictionary
var side = 0
var wanted = false
var binding_sha = ""
var audit_swaps = false

# Canonical, ordered rest hierarchy and all submitted UV/vertices/triangles/weights.
# Dynamic world transforms are compared separately in the A/B trace.
func fingerprint() -> String:
    var packed: Array = []
    for j in host.JOINTS:
        var b = host.bones[j[0]]
        packed.append([j[0],j[1],b.rest,b.get_length(),b.get_bone_angle()])
    for k in host.dossier:
        var n = host.skin[k]
        packed.append([k,n.polygon,n.uv,n.polygons,n.skeleton])
        for i in n.get_bone_count():
            packed.append([n.get_bone_path(i), n.get_bone_weights(i)])
    var h = HashingContext.new()
    h.start(HashingContext.HASH_SHA256)
    h.update(var_to_bytes(packed))
    return h.finish().hex_encode()

func _load_maps(tag: String) -> Dictionary:
    var maps: Dictionary = {}
    for k in MAPS:
        var asset = load(PREFIX + tag + "_" + k + ".png")
        if not (asset is Texture2D) or asset.get_size() != host.maps[k].get_size():
            push_error("RIMECREST invalid map: " + tag + "/" + k)
            return {}
        maps[k] = asset
    var atlas = CanvasTexture.new()
    atlas.diffuse_texture = maps.albedo
    atlas.normal_texture = maps.normal
    atlas.specular_color = Color.BLACK
    atlas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    # The eyelids are completely occluded by the original reference's solid visor.
    var ink = maps.albedo.get_image()
    if ink.is_compressed():
        ink.decompress()
    # Identical pixels, separate resource identity: preserve the underlying
    # blink phase when putting on/removing the opaque visor mid-blink.
    var blink = CanvasTexture.new()
    blink.diffuse_texture = maps.albedo
    blink.normal_texture = maps.normal
    blink.specular_color = Color.BLACK
    blink.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    return {"maps":maps,"gaze":atlas,"closed":blink,"ink":ink}

func _cache_coverage(suit: Dictionary) -> void:
    # F6 visualises mesh faces selected by the actual texture silhouette.
    # Only that subset changes: reuse C01's immutable vertex/weight objects.
    # Build the two alpha-dependent lists on load, never while turning.
    var links: Dictionary = {}
    var manifest: Dictionary = {}
    var ink: Image = suit.ink
    for name in host.dossier:
        var part = host.skin[name]
        var data: Dictionary = original.links[name].duplicate(false)
        var summary: Dictionary = original.manifest[name].duplicate(false)
        var uv = host.dossier[name].uv
        var origin = Vector2(uv[0],uv[1])
        var vertices: PackedVector2Array = part.polygon
        var covered: Array = []
        for tri in part.polygons:
            var center = (vertices[tri[0]] + vertices[tri[1]] + vertices[tri[2]])/3.0
            if ink.get_pixelv(Vector2i(center+origin)).a >= 0.5:
                covered.append(tri)
        data.faces = covered
        summary.visible = covered.size()
        links[name] = data
        manifest[name] = summary
    suit["links"] = links
    suit["manifest"] = manifest

func attach(puppet, direction: int = 1) -> bool:
    if host != null or FileAccess.get_sha256("res://parts/skin.json") != LAYOUT_SHA:
        push_error("RIMECREST: layout mismatch or already attached; not rebinding.")
        return false
    host = puppet
    if host.rig.get_bone_count() != 45 or host.skin.size() != 28 or host.weight_check.vertices != 9902 or host.weight_check.blended != 4910 or host.weight_check.triangles != 17838:
        push_error("RIMECREST: C01 mesh contract changed. Original skin retained.")
        host = null
        return false
    binding_sha = fingerprint()
    # The opt-in offline QA harness additionally checks the full hierarchy
    # at every change, outside the interactive input path.
    audit_swaps = false
    for flag in OS.get_cmdline_user_args():
        if flag == "--test" or (flag.begins_with("--take=") and flag != "--take=user"):
            audit_swaps = true
    original = {"maps":host.maps,"gaze":host.gaze_normal,"closed":host.eyelids,"ink":host.colorkey,
                "links":host.mesh_links,"manifest":host.snap_map}
    jackets = {1:_load_maps("east"),-1:_load_maps("west")}
    if jackets[1].is_empty() or jackets[-1].is_empty():
        host = null
        return false
    _cache_coverage(jackets[1])
    _cache_coverage(jackets[-1])
    print("RIMECREST_BASE sha256=",binding_sha," bones=",host.rig.get_bone_count()," pieces=",host.skin.size()," ",host.weight_check)
    set_worn(true,direction)
    return true

func set_worn(on: bool, direction: int = 1) -> void:
    wanted = on
    follow(direction)

func follow(direction: int) -> void:
    if host == null:
        return
    var next: int = (1 if direction >= 0 else -1) if wanted else 0
    if next == side:
        return
    var suit: Dictionary = original if next == 0 else jackets[next]
    var shut = host.skin.Face.texture == host.eyelids and host.eyelids != host.gaze_normal
    host.maps = suit.maps
    host.gaze_normal = suit.gaze
    host.eyelids = suit.closed
    host.colorkey = suit.ink
    host.deformation.set_shader_parameter("dyes",suit.maps.mask)
    host.deformation.set_shader_parameter("weather",suit.maps.weather)
    for part in host.dossier:
        var n = host.skin[part]
        n.texture = suit.closed if part == "Face" and shut else suit.gaze
    host.mesh_links = suit.links
    host.snap_map = suit.manifest
    side = next
    if not audit_swaps:
        print("RIMECREST_ACTIVE side=",side)
        return
    var after = fingerprint()
    if after != binding_sha:
        push_error("RIMECREST: driver geometry changed")
    print("RIMECREST_SWAP side=",side," sha256=",after," same_bind=",after==binding_sha)

func detach() -> void:
    if host != null:
        set_worn(false)
        host = null
        jackets.clear()
        original.clear()

