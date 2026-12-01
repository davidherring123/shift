class_name RunScore
extends RefCounted
## Points earned by one finished run, split into its parts. Each part is its
## measurement times [constant SCALE], rounded, so tenths still count.

## Points per m/s of speed and per second under par.
const SCALE := 10.0

## Ten points per m/s of the ball's top speed.
var top_speed_points := 0
## Ten points per m/s of each victim's hit speed, summed.
var smash_points := 0
## Ten points per second finished under the level's par time.
var time_bonus := 0
## Sum of all parts.
var total := 0


static func calculate(
	top_speed: float, hit_speeds_total: float, elapsed: float, par_time: float
) -> RunScore:
	var score := RunScore.new()
	score.top_speed_points = roundi(top_speed * SCALE)
	score.smash_points = roundi(hit_speeds_total * SCALE)
	score.time_bonus = roundi(maxf(0.0, par_time - elapsed) * SCALE)
	score.total = score.top_speed_points + score.smash_points + score.time_bonus
	return score
