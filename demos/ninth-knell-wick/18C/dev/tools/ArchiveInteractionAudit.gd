extends SceneTree
# Isolated positions for boundary testing only, not real-route evidence.
func _initialize():call_deferred("check")
func check():
    var g=load("res://Knell.tscn").instantiate()
    root.add_child(g)
    g.set_physics_process(false)
    var seat=g.ward.seat
    var a=seat.verdict.stair
    seat.entered=true
    for entry in [[6010.,556.,556.,"rest",true],[6023.,556.,556.,"rest",false],[5967.,556.,556.,"rest",false],[5986.,556.,542.,"rest",false],[5986.,556.,556.,"air",false]]:
        a.reset_visit()
        g.hero.position=Vector2(entry[0],entry[1])
        g.ground=entry[2]
        g.d.state=entry[3]
        assert(a.press(g,seat)==entry[4],str(entry))
    a.reset_visit()
    g.hero.position=Vector2(6010.,556.)
    g.ground=556.
    g.d.state="rest"
    assert(not a.active) # proximity alone is not an input
    assert(a.press(g,seat) and a.entering_slope)
    var py:=556.
    for _i in 12:
        var ny:float=a.ground_at(6010.,py)
        assert(absf(ny-py)<=4.5)
        py=ny
    assert(not a.entering_slope and is_equal_approx(py,a.level(6010.)))
    a.reset_visit()
    g.hero.position=Vector2(5974.,556.)
    g.ground=556.
    g.d.state="rest"
    g.d.facing=-1
    assert(a.press(g,seat))
    a.walk(g,g.hero.position)
    a.walk(g,Vector2(5973.,556.))
    assert(a.active and not a.mouth_ready)
    assert(a.press(g,seat) and not a.active)
    for entry in [[6353.,699.,699.,"rest",true],[6346.,699.,699.,"rest",false],[6397.,699.,699.,"rest",false],[6373.,699.,690.,"rest",false],[6373.,699.,699.,"air",false],[6534.,699.,699.,"rest",true]]:
        a.reset_visit()
        a.active=true
        a.cleared=true
        a.shift=1.
        g.hero.position=Vector2(entry[0],entry[1])
        g.ground=entry[2]
        g.d.state=entry[3]
        assert(a.press(g,seat)==entry[4],str(entry))
        if entry[0]==6353.:assert(a.leg==1 and a.bounds().x==6353. and a.level(6353.)==699.)
        if entry[0]==6534.:assert(a.leg==0 and not a.latch_open and a.latch_reject>0)
    print("ARCHIVE GROUND BANDS: 12 checks including both measured stop misses, exact one-pixel-out cases, wrong level, airborne, no-auto, slope settle and west gate rejection.")
    g.free()
    quit(0)
