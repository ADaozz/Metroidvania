extends SceneTree
func _initialize():call_deferred("check")
func check():
    var cls=preload("res://ReturnLamp.gd")
    var s=cls.new()
    for text in ["", "{}", "[]", "[1,0,2]", "[1,-1]", "[1,64]", "[0,0]", "[1,1.5]", "[1,\"2\"]", "[1,4]", "[1,8]", "[1,16]", "[1,32]", "[1,33]", "[1,60]"]:
        assert(s.decode(text)==-1,text)
    assert(s.decode("[1,0]")==0)
    assert(s.decode("[1,62]")==62)
    assert(s.decode("[1,63]")==63)
    for m in [0,2,6,14,30,62]:
        assert(s.write_accept(m))
        var fresh=cls.new()
        fresh.load_slot()
        assert(fresh.stored==m)
    assert(not s.write_accept(33))
    var fresh=cls.new()
    fresh.load_slot()
    assert(fresh.stored==62)
    print("RETURN CONTRACT 15 invalid, 6 exact persisted states, impossible-state write preserved valid slot")
    quit(0)
