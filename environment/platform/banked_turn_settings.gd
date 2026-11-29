@tool
class_name BankedTurnSettings
extends Resource
## Shape of a `BankedTurn`. Lengths are in meters and angles in degrees.

## Tightest horizontal radius of the centerline, reached where the bank is full.
@export_range(2.0, 100.0, 0.1, "suffix:m") var radius: float = 14.0:
	set(value):
		radius = maxf(value, 2.0)
		emit_changed()

## How far the heading turns from entry to exit.
@export_range(1.0, 270.0, 0.1, "suffix:°") var sweep_degrees: float = 120.0:
	set(value):
		sweep_degrees = clampf(value, 1.0, 270.0)
		emit_changed()

## Turn toward local +X (right) instead of -X (left).
@export var turn_right: bool = true:
	set(value):
		turn_right = value
		emit_changed()

## Match `entry_width` to the slope feeding the turn and `exit_width` to the one leaving it.
@export_range(0.1, 100.0, 0.1, "suffix:m") var entry_width: float = 6.0:
	set(value):
		entry_width = maxf(value, 0.1)
		emit_changed()

@export_range(0.1, 100.0, 0.1, "suffix:m") var exit_width: float = 6.0:
	set(value):
		exit_width = maxf(value, 0.1)
		emit_changed()

## Downhill pitch at each end; match the adjoining slopes' `incline_degrees`.
@export_range(0.0, 60.0, 0.1, "suffix:°") var entry_incline: float = 15.0:
	set(value):
		entry_incline = clampf(value, 0.0, 60.0)
		emit_changed()

@export_range(0.0, 60.0, 0.1, "suffix:°") var exit_incline: float = 15.0:
	set(value):
		exit_incline = clampf(value, 0.0, 60.0)
		emit_changed()

## Downhill pitch where the turn is tightest. The pitch eases to it from the
## entry incline and back out to the exit incline over the same stretch as the
## bank, so a gentler bend keeps the boulder from gaining speed mid-turn.
@export_range(0.0, 60.0, 0.1, "suffix:°") var bend_incline: float = 15.0:
	set(value):
		bend_incline = clampf(value, 0.0, 60.0)
		emit_changed()

## Steepest bank, reached at the outside edge where the turn is tightest. The
## cross-section curves up to it from level at the inside edge. Both ends stay level.
@export_range(0.0, 80.0, 0.1, "suffix:°") var bank_degrees: float = 30.0:
	set(value):
		bank_degrees = clampf(value, 0.0, 80.0)
		emit_changed()

## Fraction of the turn spent rolling the bank in, and again rolling it out. The
## curve tightens and relaxes over the same stretch.
@export_range(0.01, 0.5, 0.01) var bank_ease: float = 0.3:
	set(value):
		bank_ease = clampf(value, 0.01, 0.5)
		emit_changed()

@export_range(0.1, 10.0, 0.1, "suffix:m") var thickness: float = 1.0:
	set(value):
		thickness = maxf(value, 0.1)
		emit_changed()

## Straight pieces along the arc; more makes the curve and bank smoother.
@export_range(4, 256, 1) var segments: int = 48:
	set(value):
		segments = clampi(value, 4, 256)
		emit_changed()
