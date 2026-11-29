extends RefCounted
## Checkpoint 0 is the finish line; a lap needs 1..n-1 in order and then 0.


func _pass_all(lt: LapTracker, start_time: float, lap_len: float) -> void:
	var n := lt.checkpoint_count
	for i in range(1, n):
		lt.pass_checkpoint(i, start_time + lap_len * float(i) / float(n))
	lt.pass_checkpoint(0, start_time + lap_len)


func test_full_lap_counts(t: T) -> void:
	var lt := LapTracker.new(4, 3)
	t.eq(lt.current_lap, 1, "starts on lap 1")
	_pass_all(lt, 0.0, 20.0)
	t.eq(lt.current_lap, 2, "lap 2 after a full lap")
	t.eq(lt.lap_times.size(), 1, "one lap time")


func test_skipping_checkpoint_does_not_count(t: T) -> void:
	var lt := LapTracker.new(4, 3)
	lt.pass_checkpoint(1, 5.0)
	lt.pass_checkpoint(3, 10.0)
	lt.pass_checkpoint(0, 15.0)
	t.eq(lt.current_lap, 1, "lap not counted when checkpoint 2 skipped")
	t.eq(lt.lap_times.size(), 0, "no lap time")


func test_reverse_order_does_not_count(t: T) -> void:
	var lt := LapTracker.new(4, 3)
	for i in [3, 2, 1, 0]:
		lt.pass_checkpoint(i, 1.0)
	t.eq(lt.current_lap, 1, "driving backwards gives no lap")


func test_start_line_before_any_progress_ignored(t: T) -> void:
	var lt := LapTracker.new(4, 3)
	lt.pass_checkpoint(0, 0.5)
	t.eq(lt.current_lap, 1, "crossing the line at the start is not a lap")
	t.eq(lt.lap_times.size(), 0, "no lap time at start")


func test_repeated_checkpoint_ignored(t: T) -> void:
	var lt := LapTracker.new(4, 3)
	lt.pass_checkpoint(1, 1.0)
	lt.pass_checkpoint(1, 1.1)
	lt.pass_checkpoint(2, 2.0)
	lt.pass_checkpoint(3, 3.0)
	lt.pass_checkpoint(0, 4.0)
	t.eq(lt.current_lap, 2, "duplicate pass did not break the order")


func test_race_finishes_after_laps(t: T) -> void:
	var lt := LapTracker.new(4, 3)
	for lap in 3:
		_pass_all(lt, 20.0 * lap, 20.0)
	t.ok(lt.finished, "finished after 3 laps")
	t.eq(lt.current_lap, 3, "lap counter stays at last lap")
	t.eq(lt.lap_times.size(), 3, "three lap times")


func test_lap_times_recorded(t: T) -> void:
	var lt := LapTracker.new(3, 2)
	_pass_all(lt, 0.0, 20.0)
	_pass_all(lt, 20.0, 15.0)
	t.near(lt.lap_times[0], 20.0, 0.0001, "lap 1 time")
	t.near(lt.lap_times[1], 15.0, 0.0001, "lap 2 time")


func test_best_lap(t: T) -> void:
	var lt := LapTracker.new(3, 3)
	_pass_all(lt, 0.0, 20.0)
	_pass_all(lt, 20.0, 12.5)
	t.near(lt.best_lap(), 12.5, 0.0001, "best lap")
	t.near(LapTracker.new(3, 3).best_lap(), -1.0, 0.0001, "no lap yet -> -1")


func test_passing_after_finish_is_ignored(t: T) -> void:
	var lt := LapTracker.new(3, 1)
	_pass_all(lt, 0.0, 10.0)
	t.ok(lt.finished, "finished")
	var times := lt.lap_times.size()
	_pass_all(lt, 10.0, 10.0)
	t.eq(lt.lap_times.size(), times, "no extra laps after finish")
