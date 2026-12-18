extends RefCounted
## Same game entry; no writes to enemy HP, camera, player position or ward state.
var state=0
var bumped=0
var negative_checked=false
var walked_through=false
var finished=false
var east_bump=0
func input(g, seat_mode:bool=false, press_mode:bool=false, skip_copy:bool=false, custody_mode:int=0):
    var x:float=g.hero.position.x
    var y:float=g.hero.position.y
    match state:
        0:
            if x<4247.:return [1,false,""]
            state=1;return [0,false,"service"]
        1:
            if x<4889.9:return [1,false,""]
            bumped+=1
            if bumped<16:return [1,false,""]
            state=2
            return [-1,false,""]
        2:
            if x>4734.:return [-1,false,""]
            state=3;return [0,false,"service"]
        3:
            assert(not g.ward.warm)
            negative_checked=true
            if x>4465.:return [-1,false,""]
            state=4;return [1,false,""]
        4:
            if g.d.facing<0 or not g.d.is_free() or x<4494.:return [1,false,""]
            state=5;return [1,false,"jump"]
        5:
            if x<4708.:return [1,false,""]
            if absf(y-g.ward.SERVICE[2])>9.:return [0,false,""]
            state=6;return [0,false,"service"]
        6:
            if not g.ward.warm:return [0,false,""]
            if x>4948.:walked_through=true
            if x<5289.9:return [1,false,""]
            east_bump+=1
            if east_bump<12:return [1,false,""]
            if seat_mode:
                state=8;return [0,false,"service"]
            state=7;return [-1,false,""]
        7:
            if x>g.ward.WEST+22:return [-1,false,""]
            finished=g.ward.return_seen
            return [0,false,""]
        8:
            if x<5620.:return [1,false,""]
            state=9;return [0,false,"service"]
        9:
            if g.ward.seat.shutter<.99:return [0,false,""]
            if custody_mode==2:
                state=12
                return [1,false,""]
            if press_mode:
                if skip_copy:
                    state=10
                    return [1,false,""]
                if x<5745.:return [1,false,""]
                state=10;return [0,false,"service"]
            if x<5839.9:return [1,false,""]
            state=7;return [-1,false,""]
        10:
            if x<6118.:return [1,false,""]
            state=11;return [0,false,"service"]
        11:
            if not g.ward.seat.verdict.observed:return [0,false,""]
            if custody_mode==1:
                state=12
                return [1,false,""]
            if x<6479.9:return [1,false,""]
            state=7;return [-1,false,""]
        12:
            var j=g.ward.seat.verdict.custody
            var target:float=j.FAR if custody_mode==2 else j.NEAR
            if x<target-6.:return [1,false,""]
            state=13
            return [0,false,"service"]
        13:
            var j=g.ward.seat.verdict.custody
            if j.lift<1.:return [0,false,""]
            # Keep the player near the real trolley as it passes down the old passage.
            if j.docked:
                state=14
                return [-1,false,""]
            return [-1 if x>j.freight_x+116. else 0,false,""]
        14:
            var j=g.ward.seat.verdict.custody
            if not j.return_seen:return [-1,false,""]
            state=7
            return [-1,false,""]
    return [0,false,""]
