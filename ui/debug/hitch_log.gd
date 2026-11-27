class_name HitchLog
extends RefCounted
## Logs long frames during play on Web and in debug builds, with the most recent
## game event the shell noted. In the web build a first-use shader compile can
## freeze a frame for seconds; the browser console then shows what triggered it,
## for example "[hitch] frame took 4100ms, starting 0.0s after victim died".

## Frames at least this long, in milliseconds, are logged.
const HITCH_MSEC := 250

var _enabled := OS.is_debug_build() or OS.has_feature("web")
var _last_frame_usec := 0
var _event := "level start"
var _event_usec := 0


## Records [param event] as the latest thing that happened, for later hitches.
func note(event: String) -> void:
	_event = event
	_event_usec = Time.get_ticks_usec()


## Call once per frame while playing. If the time since the previous call
## reached [constant HITCH_MSEC], prints and returns a hitch line; otherwise
## returns an empty string.
func frame() -> String:
	var now := Time.get_ticks_usec()
	var line := ""
	if _last_frame_usec > 0:
		var elapsed_msec := (now - _last_frame_usec) / 1000
		if elapsed_msec >= HITCH_MSEC:
			var since_event := maxf(0.0, (_last_frame_usec - _event_usec) / 1_000_000.0)
			line = "[hitch] frame took %dms, starting %.1fs after %s" % [
				elapsed_msec,
				since_event,
				_event,
			]
	_last_frame_usec = now
	if _enabled and not line.is_empty():
		# Hitch profiling is read from the browser console.
		# gdstyle:ignore=quality/no-debug-print
		print(line)
	return line


## Forgets the previous frame, so time spent outside play isn't logged.
func reset() -> void:
	_last_frame_usec = 0
