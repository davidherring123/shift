class_name HighScores
extends RefCounted
## Best run totals per level for this session only. Nothing is saved to disk.

static var _best: Dictionary[String, int] = {}


## Returns the best total for the level, or -1 when it has no score yet.
static func get_best(level_id: String) -> int:
	return _best.get(level_id, -1)


## Stores the total if it beats the level's current best.
static func record(level_id: String, total: int) -> void:
	_best[level_id] = maxi(total, get_best(level_id))


## Forgets every recorded score.
static func clear() -> void:
	_best.clear()
