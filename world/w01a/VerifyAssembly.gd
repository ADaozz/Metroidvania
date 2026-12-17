extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var preview=load("res://world/w01a/ArchitecturePreview.tscn").instantiate()
    root.add_child(preview)
    var tested=0
    var total=0
    var repeated=0
    for i in range(3):
        preview.build_example(i)
        var p:Dictionary=preview.assembly.proof()
        assert(p.violations.is_empty(),str(p.violations))
        assert(p.visible_returns.size()==1 and p.connected_bearings.size()==1)
        for wall:Dictionary in p.wall_passes:
            assert(wall.false_fills==0 and wall.mismatch<=.1)
            total+=wall.opening_samples
            repeated+=wall.shared_uv_checks
        for opt:String in ["albedo","depth","geometry","beauty"]:
            preview.view=opt
            preview.apply_view()
        tested+=1
    print("W01a standalone architecture: ",tested," room contours, ",total,
      " aperture samples, ",repeated," matching UV vertices (headless; no rendered frame).")
    root.remove_child(preview)
    preview.free()
    quit(0)
