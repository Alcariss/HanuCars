class_name LapTracker
extends RefCounted
## Counts laps from checkpoint passes. Checkpoint 0 is the finish line; a lap needs
## checkpoints 1..n-1 in order and then 0. Times are seconds since race start.

var checkpoint_count: int
var laps: int
var current_lap := 1
var finished := false
var lap_times: Array[float] = []

var _next := 1
var _lap_start := 0.0


func _init(checkpoint_count_: int, laps_: int) -> void:
	checkpoint_count = checkpoint_count_
	laps = laps_


func pass_checkpoint(index: int, time: float) -> void:
	if finished or index != _next % checkpoint_count:
		return
	if index != 0:
		_next += 1
		return
	lap_times.append(time - _lap_start)
	_lap_start = time
	_next = 1
	if lap_times.size() >= laps:
		finished = true
	else:
		current_lap += 1


func best_lap() -> float:
	if lap_times.is_empty():
		return -1.0
	return lap_times.min()


## Checkpoints passed in order so far, counting the finish line at the end of each lap.
func checkpoints_passed() -> int:
	return lap_times.size() * checkpoint_count + _next - 1
