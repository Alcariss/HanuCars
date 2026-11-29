extends RefCounted

const SQUARE: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, 40), Vector3(-40, 0, 40), Vector3(-40, 0, 0)]

var _started := false
var _recovered: Array = []
var _finished: Array = []
var _over := false


func _setup(t: T, n_cars: int = 1, laps: int = 1) -> Dictionary:
	Engine.time_scale = 6.0
	_started = false
	_recovered.clear()
	_finished.clear()
	_over = false
	var world := Node3D.new()
	var track := TrackBuilder.build(SQUARE, 8.0)
	world.add_child(track)
	var cars: Array[RcCar] = []
	for i in n_cars:
		var c := RcCar.new()
		world.add_child(c)
		c.setup("car9")
		cars.append(c)
	var race := RaceController.new()
	race.track = track
	race.countdown_seconds = 0.4
	race.offtrack_seconds = 0.5
	race.flip_recover_seconds = 0.5
	race.laps = laps
	world.add_child(race)
	t.tree.root.add_child(world)
	race.race_started.connect(func(): _started = true)
	race.car_recovered.connect(func(p, why): _recovered.append([p, why]))
	race.player_finished.connect(func(p, place, total): _finished.append([p, place, total]))
	race.race_over.connect(func(): _over = true)
	return {"world": world, "track": track, "cars": cars, "race": race}


func _teardown(t: T, ctx: Dictionary) -> void:
	Engine.time_scale = 1.0
	(ctx["world"] as Node).queue_free()
	await t.tree.process_frame


func _wait(t: T, seconds: float) -> void:
	await t.tree.create_timer(seconds).timeout     # game time (scaled)


func _lap(ctx: Dictionary, car: RcCar) -> void:
	var track: TrackRoot = ctx["track"]
	for i in range(1, SQUARE.size()):
		track.checkpoint_passed.emit(i, car)
	track.checkpoint_passed.emit(0, car)


func test_cars_locked_during_countdown(t: T) -> void:
	var ctx := _setup(t, 2)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	for c in cars:
		t.ok(c.locked, "car locked at start")
		c.set_input(1.0, 0.0, false)
	await _wait(t, 0.2)
	for c in cars:
		t.ok(absf(c.speed()) < 0.3, "car did not move during the countdown: %f" % c.speed())
	t.ok(not _started, "race not started yet")
	await _teardown(t, ctx)


func test_race_started_after_countdown(t: T) -> void:
	var ctx := _setup(t, 1)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.8)
	t.ok(_started, "race_started emitted")
	t.ok(not cars[0].locked, "car unlocked after countdown")
	await _teardown(t, ctx)


func test_out_of_bounds_car_is_reset_to_last_checkpoint(t: T) -> void:
	var ctx := _setup(t, 1)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.6)
	ctx["track"].checkpoint_passed.emit(1, cars[0])
	cars[0].global_position = Vector3(300, 1.0, 300)       # far off the road, no floor: falls
	await _wait(t, 1.5)
	t.ok(_recovered.any(func(r): return r[0] == 0 and r[1] == "offtrack"), "recovery reported: %s" % str(_recovered))
	var cp1: Vector3 = TrackBuilder.nearest_checkpoint_transform(ctx["track"], 1).origin
	t.ok(cars[0].global_position.distance_to(cp1) < 4.0, "car is back at checkpoint 1: %s" % str(cars[0].global_position))
	await _teardown(t, ctx)


func test_flipped_car_is_recovered(t: T) -> void:
	var ctx := _setup(t, 1)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.6)
	cars[0].flipped.emit()
	await _wait(t, 1.0)
	t.ok(_recovered.any(func(r): return r[0] == 0 and r[1] == "flipped"), "flip recovery reported: %s" % str(_recovered))
	t.ok(cars[0].is_upright(), "upright after recovery")
	await _teardown(t, ctx)


func test_places_assigned_in_finish_order(t: T) -> void:
	var ctx := _setup(t, 2)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.6)
	_lap(ctx, cars[1])
	await _wait(t, 0.1)
	_lap(ctx, cars[0])
	t.eq(_finished.size(), 2, "both finished")
	t.eq(_finished[0][0], 1, "player 1 finished first")
	t.eq(_finished[0][1], 1, "place 1")
	t.eq(_finished[1][0], 0, "player 0 second")
	t.eq(_finished[1][1], 2, "place 2")
	t.ok(_finished[1][2] > _finished[0][2], "second finisher took longer")
	await _teardown(t, ctx)


func test_race_over_when_all_finish(t: T) -> void:
	var ctx := _setup(t, 2)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.6)
	_lap(ctx, cars[0])
	t.ok(not _over, "race not over after one finisher")
	_lap(ctx, cars[1])
	t.ok(_over, "race_over after the last finisher")
	await _teardown(t, ctx)


func test_checkpoints_before_the_start_do_not_count(t: T) -> void:
	var ctx := _setup(t, 1)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	_lap(ctx, cars[0])                 # during the countdown
	await _wait(t, 0.1)
	t.eq(_finished.size(), 0, "no finish during the countdown")
	await _teardown(t, ctx)
