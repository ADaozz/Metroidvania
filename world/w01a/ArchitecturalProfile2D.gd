@tool
extends Resource
## One authored opening, independent of surface art. Local x/y of a shared
## wall plane; depth is a real measured section, not a normal texture scale.
@export var key:StringName
@export var kind:StringName="door"
@export var ring:PackedVector2Array
@export var bearing:Vector2
@export_range(1.,240.) var thickness:=44.
@export_range(0.,420.) var beyond:=108.
@export_range(0.,42.) var lining:=12.
@export var axis:Vector2
@export var rear_floor:=0.
@export var material:StringName="wall"
@export_multiline var function_note:String
@export var adjoining_plane:StringName
@export var solid_jambs:=true

func perimeter_spec()->Dictionary:
    return {"id":str(key),"kind":str(kind),"ring":Array(ring),"axis":axis,"bearing":bearing,"thickness":thickness,
        "clear_beyond":beyond,"lining":lining,"rear_floor":rear_floor,"material":str(material),
        "physical_purpose":function_note,"receiving_plane":str(adjoining_plane),"solid_jambs":solid_jambs}
