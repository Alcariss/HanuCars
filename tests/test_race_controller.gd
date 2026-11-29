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


func _add_floor(ctx: Dictionary) -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(-20, -0.5, 20)
	(ctx["world"] as Node).add_child(floor_body)


func test_a_finished_car_comes_to_a_stop_at_the_line(t: T) -> void:
	var ctx := _setup(t, 2)
	_add_floor(ctx)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.5)
	cars[0].set_input(1.0, 0.0, false)
	await _wait(t, 0.8)
	var v_at_finish := cars[0].linear_velocity.length()
	t.ok(v_at_finish > 6.0, "control: the car was moving when it finished: %f" % v_at_finish)
	_lap(ctx, cars[0])
	t.ok(cars[0].locked, "finished car is locked")
	await _wait(t, 1.0)
	var v := Vector2(cars[0].linear_velocity.x, cars[0].linear_velocity.z).length()
	t.ok(v < 0.5, "finished car stopped within a second: %f m/s (was %f)" % [v, v_at_finish])
	await _teardown(t, ctx)


func test_solo_race_ends_when_the_human_finishes_and_ranks_the_rest_by_progress(t: T) -> void:
	var ctx := _setup(t, 3)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.ai_players = [1, 2]
	race.start(cars)
	await _wait(t, 0.6)
	ctx["track"].checkpoint_passed.emit(1, cars[1])       # computer car 1 is ahead of car 2
	_lap(ctx, cars[0])
	t.ok(_over, "race_over once the only human has finished, computer cars still running")
	var res := race.results()
	t.eq(res.size(), 3, "everybody is in the table")
	t.eq(res[0]["car"], 0, "the finisher leads")
	t.eq(res[1]["car"], 1, "then the computer car that got further")
	t.eq(res[2]["car"], 2, "then the other one")
	await _teardown(t, ctx)


func test_two_players_race_waits_for_both_humans_not_the_computer(t: T) -> void:
	var ctx := _setup(t, 3)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.ai_players = [2]
	race.start(cars)
	await _wait(t, 0.6)
	_lap(ctx, cars[0])
	t.ok(not _over, "not over while the second human is still driving")
	_lap(ctx, cars[1])
	t.ok(_over, "over when both humans are in")
	await _teardown(t, ctx)


func test_a_race_of_computer_cars_only_ends_when_all_have_finished(t: T) -> void:
	var ctx := _setup(t, 2)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.ai_players = [0, 1]
	race.start(cars)
	await _wait(t, 0.6)
	_lap(ctx, cars[0])
	t.ok(not _over, "not over after one of two computer cars")
	_lap(ctx, cars[1])
	t.ok(_over, "over when the last one finishes")
	await _teardown(t, ctx)


func test_an_out_of_order_checkpoint_does_not_move_the_recovery_point(t: T) -> void:
	var ctx := _setup(t, 1)
	var race: RaceController = ctx["race"]
	var cars: Array[RcCar] = ctx["cars"]
	race.start(cars)
	await _wait(t, 0.6)
	ctx["track"].checkpoint_passed.emit(1, cars[0])
	ctx["track"].checkpoint_passed.emit(2, cars[0])
	ctx["track"].checkpoint_passed.emit(1, cars[0])       # knocked back across an earlier checkpoint: rejected by the tracker
	cars[0].global_position = Vector3(300, 1.0, 300)
	await _wait(t, 1.5)
	t.ok(_recovered.any(func(r): return r[0] == 0 and r[1] == "offtrack"), "recovered: %s" % str(_recovered))
	var cp2: Vector3 = TrackBuilder.nearest_checkpoint_transform(ctx["track"], 2).origin
	t.ok(cars[0].global_position.distance_to(cp2) < 4.0, "back at checkpoint 2, the furthest one passed in order: %s" % str(cars[0].global_position))
	await _teardown(t, ctx)
