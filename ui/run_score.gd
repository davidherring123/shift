class_name RunScore
extends RefCounted
## Points earned by one finished run, split into its parts.

## One point per m/s of the ball's top speed, rounded.
var top_speed_points := 0
## One point per m/s of each victim's hit speed, rounded from the summed speeds.
var smash_points := 0
## One point per whole second finished under the level's par time.
var time_bonus := 0
## Sum of all parts.
var total := 0


static func calculate(
	top_speed: float, hit_speeds_total: float, elapsed: float, par_time: float
) -> RunScore:
	var score := RunScore.new()
	score.top_speed_points = roundi(top_speed)
	score.smash_points = roundi(hit_speeds_total)
	score.time_bonus = floori(maxf(0.0, par_time - elapsed))
	score.total = score.top_speed_points + score.smash_points + score.time_bonus
	return score
