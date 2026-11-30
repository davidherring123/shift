class_name RunStats
extends Control
## Bottom-left HUD readout of the ball's speed and the elapsed level time.
##
## The shell binds the ball, starts the clock when play begins, and stops and
## hides the readout when victory starts. The clock advances in [method _process],
## so it holds still while the tree is paused. [member elapsed] and
## [member top_speed] stay readable after [method stop].

var elapsed := 0.0
var running := false
## Highest ball speed seen since [method start], in m/s.
var top_speed := 0.0
var _ball: RigidBody3D

@onready var _speed: Label = $Rows/Speed
@onready var _time: Label = $Rows/Time


func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	_refresh()


## Binds the ball whose speed is shown and restarts the clock from zero.
func start(ball: RigidBody3D) -> void:
	_ball = ball
	elapsed = 0.0
	top_speed = 0.0
	running = true
	_refresh()
	show()


## Freezes the clock and hides the readout.
func stop() -> void:
	running = false
	_ball = null
	hide()


func _refresh() -> void:
	var speed := _ball.linear_velocity.length() if is_instance_valid(_ball) else 0.0
	top_speed = maxf(top_speed, speed)
	_speed.text = "%.1f m/s" % speed
	_time.text = format_time(elapsed)


## Formats seconds as minutes:seconds.hundredths, like 1:05.42.
static func format_time(seconds: float) -> String:
	var hundredths := int(seconds * 100.0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
