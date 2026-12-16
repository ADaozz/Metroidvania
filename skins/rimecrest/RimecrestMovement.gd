extends "res://MovementStage.gd"
## Optional C01 outfit for the movement starter. The main scene stays stock.
var wardrobe = preload("res://skins/rimecrest/Rimecrest.gd").new()

func _ready():
    super()
    wardrobe.attach(puppet, drive.facing)

func _input(event):
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
        wardrobe.set_worn(not wardrobe.wanted, drive.facing)
        return
    super(event)

func step(dir: int, order: String):
    super(dir, order)
    wardrobe.follow(drive.facing)
