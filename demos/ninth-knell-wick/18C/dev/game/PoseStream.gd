extends RefCounted
var manifest:Dictionary
var data:PackedByteArray
var variant_idx=0
var clip_idx=0
var g:Array
var state:Array
var offsets:PackedInt32Array
var bones:Array
var ids:Dictionary
var weapon=Transform3D.IDENTITY
var grip_local=Transform3D.IDENTITY
var frame=0
var weapon_marker:Dictionary

func _init():
    manifest=JSON.parse_string(FileAccess.get_file_as_string("res://rig/manifest.json"))
    data=FileAccess.get_file_as_bytes("res://rig/poses.u8")
    var source=manifest.variants[0]
    g.resize(source.names.size())
    state.resize(source.names.size())
    bones=source.names
    for i in bones.size():ids[bones[i]]=i
    var r=manifest.grip.local_4x4_row_major
    grip_local=Transform3D(Basis(Vector3(r[0][0],r[1][0],r[2][0]),Vector3(r[0][1],r[1][1],r[2][1]),Vector3(r[0][2],r[1][2],r[2][2])),
        Vector3(r[0][3],r[1][3],r[2][3]))
    weapon_marker=manifest.grip.markers_m
    assert(not data.is_empty() and absf(grip_local.basis.determinant()-1.)<.0001)
    select(0,0)

func select(variant:int,clip:int):
    variant_idx=variant
    clip_idx=clip
    seek(0)

func variant():
    return manifest.variants[variant_idx]

func clip():
    return variant().animations[clip_idx]

func vec(a)->Vector3:
    return Vector3(a[0],a[1],a[2])

func seek(at:int):
    var c=clip()
    frame=clampi(at,0,c.sample_s.size()-1)
    var base=int(c.base_byte)+frame*bones.size()*40
    assert(base>=0 and base+bones.size()*40<=data.size())
    for i in bones.size():
        var o=base+i*40
        var p=Vector3(data.decode_float(o),data.decode_float(o+4),data.decode_float(o+8))
        var q=Quaternion(data.decode_float(o+12),data.decode_float(o+16),data.decode_float(o+20),data.decode_float(o+24)).normalized()
        var s=Vector3(data.decode_float(o+28),data.decode_float(o+32),data.decode_float(o+36))
        state[i]=Transform3D(Basis(q).scaled_local(s),p)
        g[i]=null
    for i in bones.size():world_of(i)
    weapon=g[ids.hand_r]*grip_local

func world_of(i:int)->Transform3D:
    if g[i]!=null:return g[i]
    var parent=int(variant().parents[i])
    var x:Transform3D=state[i]
    if parent>=0:x=world_of(parent)*x
    g[i]=x
    return x

func pos(id:String)->Vector3:
    return world_of(ids[id]).origin

func marker(id:String)->Vector3:
    return weapon*vec(weapon_marker[id])


# Sample original local TRS between the exported 60 Hz FK keys.
# Blend per local node before recursively rebuilding world space.
func seek_fraction(at:float):
    var x=clampf(at,0.,float(clip().sample_s.size()-1))
    var start=floori(x)
    var u=x-float(start)
    seek(start)
    if u<.00001:return
    var local0=state.duplicate()
    seek(start+1)
    for i in bones.size():
        state[i]=Transform3D(local0[i]).interpolate_with(Transform3D(state[i]),u)
        g[i]=null
    for i in bones.size():world_of(i)
    weapon=g[ids.hand_r]*grip_local
