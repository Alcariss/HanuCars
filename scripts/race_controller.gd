class_name RaceController
extends Node
## Runs one race: grid placement, countdown, checkpoint/lap bookkeeping, finishing order,
## and recovery of cars that leave the road or flip. Set `track` (and optionally `laps`) before start().

signal countdown_tick(n: int)
signal race_started
signal lap_completed(player: int, time: float)
signal player_finished(player: int, place: int, total: float)
signal race_over
signal car_recovered(player: int, reason: String)

const KILL_Y := -5.0
const OFFTRACK_MARGIN := 3.0     # metres beyond the road edge that count as "off the road"

var track: TrackRoot
var laps := GameConfig.LAPS
var countdown_seconds := 3.0
var offtrack_seconds := 3.0
var flip_recover_seconds := 2.0
var players: Array[RcCar] = []
var ai_players: Array[int] = []       # indices into `players` driven by the computer
var ai_shortcut_players: Array[int] = []   # computer cars that take the track's shortcut (the others stay on the main road)
var stuck_seconds := 2.0              # a computer car that barely moves this long is put back on the road

var _drivers := {}                    # player index -> AiDriver
var _routes := {}                     # player index -> TrackRoot.ai_route()

var _trackers: Array[LapTracker] = []
var _last_cp: Array[int] = []
var _offtrack: Array[float] = []
var _flip_left: Array[float] = []
var _finished: Array[bool] = []
var _finish_place: Array[int] = []
var _finish_time: Array[float] = []
var _finish_count := 0
var _active := false
var _running := false
var _clock := 0.0
var _race_time := 0.0
var _last_tick := -1


func start(cars: Array[RcCar]) -> void:
	players = cars
	_trackers.clear()
	_last_cp.clear()
	_offtrack.clear()
	_flip_left.clear()
	_finished.clear()
	_finish_place.clear()
	_finish_time.clear()
	_finish_count = 0
	_running = false
	_clock = 0.0
	_race_time = 0.0
	_last_tick = -1
	_drivers.clear()
	_routes.clear()
	for i in ai_players:
		_drivers[i] = AiDriver.new()
		_routes[i] = track.ai_route(ai_shortcut_players.has(i))
	var grid := TrackBuilder.start_transforms(track, cars.size())
	if not track.checkpoint_passed.is_connected(_on_checkpoint):
		track.checkpoint_passed.connect(_on_checkpoint)
	for i in cars.size():
		_trackers.append(LapTracker.new(TrackBuilder.checkpoint_count(track), laps))
		_last_cp.append(0)
		_offtrack.append(0.0)
		_flip_left.append(-1.0)
		_finished.append(false)
		_finish_place.append(0)
		_finish_time.append(-1.0)
		cars[i].reset_to(grid[i])
		cars[i].lock()
		cars[i].flipped.connect(_on_flipped.bind(i))
	_active = true


func race_time() -> float:
	return _race_time


## Live race position of a player, 1 = leading.
func place_of(player: int) -> int:
	return _order().find(player) + 1


## Table of the race so far (see RaceResults), best car first; final once race_over has fired.
func results() -> Array[Dictionary]:
	var best: Array[float] = []
	for tracker in _trackers:
		best.append(tracker.best_lap())
	return RaceResults.build(_order(), _finish_time, best)


func _order() -> Array[int]:
	var progress: Array[float] = []
	for i in players.size():
		progress.append(Standings.progress(track, _trackers[i].checkpoints_passed(), players[i].global_position))
	return Standings.rank(progress, _finish_place)


## Tells every car how far back it is (0 = leading, 1 = last) for the weapon boxes.
func _update_place_fractions() -> void:
	var last := maxf(players.size() - 1.0, 1.0)
	for i in players.size():
		players[i].place_fraction = (place_of(i) - 1) / last


func lap_of(player: int) -> int:
	return _trackers[player].current_lap


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_clock += delta
	if not _running:
		var remaining := ceili(countdown_seconds - _clock)
		if remaining != _last_tick and remaining > 0:
			_last_tick = remaining
			countdown_tick.emit(remaining)
		if _clock >= countdown_seconds:
			_running = true
			for c in players:
				c.unlock()
			race_started.emit()
		return
	_race_time += delta
	_update_place_fractions()
	for i in players.size():
		if _finished[i]:
			continue
		_drive_ai(i, delta)
		_watch_offtrack(i, delta)
		_watch_flip(i, delta)


func _drive_ai(i: int, delta: float) -> void:
	if not _drivers.has(i):
		return
	var driver: AiDriver = _drivers[i]
	var route: Dictionary = _routes[i]
	driver.drive(players[i], route["points"], route["cp_index"][_last_cp[i]] + 1, delta, players)
	if driver.stuck_time >= stuck_seconds:
		driver.clear_stuck()
		players[i].reset_to(TrackBuilder.nearest_checkpoint_transform(track, _last_cp[i], players[i].global_position))
		car_recovered.emit(i, "stuck")


func _watch_offtrack(i: int, delta: float) -> void:
	if _is_off_road(players[i].global_position):
		_offtrack[i] += delta
		if _offtrack[i] >= offtrack_seconds:
			_offtrack[i] = 0.0
			players[i].reset_to(TrackBuilder.nearest_checkpoint_transform(track, _last_cp[i], players[i].global_position))
			car_recovered.emit(i, "offtrack")
	else:
		_offtrack[i] = 0.0


func _watch_flip(i: int, delta: float) -> void:
	if _flip_left[i] < 0.0:
		return
	_flip_left[i] -= delta
	if _flip_left[i] <= 0.0:
		_flip_left[i] = -1.0
		var car := players[i]
		car.reset_to(Transform3D(Basis(Vector3.UP, car.heading), car.global_position + Vector3.UP * 1.0))
		car_recovered.emit(i, "flipped")


func _is_off_road(p: Vector3) -> bool:
	if p.y < KILL_Y:
		return true
	var flat := Vector3(p.x, 0.0, p.z)
	var best := INF
	for seg in track.segments + track.branch_segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var q := Geometry3D.get_closest_point_to_segment(flat, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
		best = minf(best, flat.distance_to(q))
	return best > track.width * 0.5 + OFFTRACK_MARGIN


func _on_flipped(i: int) -> void:
	if _running and not _finished[i] and _flip_left[i] < 0.0:
		_flip_left[i] = flip_recover_seconds


func _on_checkpoint(index: int, body: Node3D) -> void:
	var i := players.find(body)
	if i < 0 or not _active or not _running or _finished[i]:
		return
	var tracker := _trackers[i]
	var laps_before := tracker.lap_times.size()
	var passed_before := tracker.checkpoints_passed()
	tracker.pass_checkpoint(index, _race_time)
	if tracker.checkpoints_passed() > passed_before:      # only an in-order pass moves the recovery point and the AI's aim
		_last_cp[i] = index
	if tracker.lap_times.size() > laps_before:
		lap_completed.emit(i, tracker.lap_times.back())
	if tracker.finished:
		_finished[i] = true
		_finish_count += 1
		_finish_place[i] = _finish_count
		_finish_time[i] = _race_time
		players[i].lock()
		player_finished.emit(i, _finish_count, _race_time)
		if _race_is_decided():
			_end_race()


## Over once every human car has finished (the computer cars are not waited for); a race of
## computer cars only is over when all of them have.
func _race_is_decided() -> bool:
	var waiting_for_human := false
	var any_human := false
	for i in players.size():
		if not ai_players.has(i):
			any_human = true
			waiting_for_human = waiting_for_human or not _finished[i]
	if any_human:
		return not waiting_for_human
	return _finish_count == players.size()


## Freezes the field: the cars still racing are locked, so they brake to a stop, and are ranked by progress.
func _end_race() -> void:
	_active = false
	for i in players.size():
		if not _finished[i]:
			players[i].lock()
	race_over.emit()
