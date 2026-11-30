class_name VictoryScore
extends VBoxContainer
## Victory-screen score breakdown: a borderless table of the run's points, then
## the level's previous best. Layout and labels are authored in the scene; this
## script only fills in the numbers.

@onready var _top_speed: Label = $Table/TopSpeedValue
@onready var _smash: Label = $Table/SmashValue
@onready var _time_bonus: Label = $Table/TimeValue
@onready var _total: Label = $Table/TotalValue
@onready var _previous_best: Label = $PreviousBest


## Shows [param score]. [param previous_best] is the level's best before this
## run, or -1 when the level had no score yet.
func show_score(score: RunScore, previous_best: int) -> void:
	_top_speed.text = str(score.top_speed_points)
	_smash.text = str(score.smash_points)
	_time_bonus.text = str(score.time_bonus)
	_total.text = str(score.total)
	var best := str(previous_best) if previous_best >= 0 else "—"
	_previous_best.text = "Previous best: %s" % best
