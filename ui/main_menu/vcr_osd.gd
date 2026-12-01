extends Control
## VCR on-screen display over the menu backdrop: PLAY, SLP, and a tape counter
## counting up from when the TV switched on. Layout is authored in vcr_osd.tscn.

var _elapsed := 0.0

@onready var _counter: Label = $Counter


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed += delta
	_update_counter()


## Shows the display and resets the counter to 0:00:00.
func restart() -> void:
	_elapsed = 0.0
	_update_counter()
	show()


func _update_counter() -> void:
	var seconds := int(_elapsed)
	_counter.text = "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
