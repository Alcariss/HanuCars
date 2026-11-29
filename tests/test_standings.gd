extends RefCounted
## Live race order, observed through RaceController.place_of() while checkpoints are reported.

const SQUARE: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, 40), Vector3(-40, 0, 40), Vector3(-40, 0, 0)]


func _setup(t: T, n_cars: int, laps: int) -> Dictionary:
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
	race.countdown_seconds = 0.1
	race.laps = laps
	world.add_child(race)
	t.tree.root.add_child(world)
	race.start(cars)
	await t.tree.create_timer(0.3).timeout        # countdown over, cars unlocked
	for c in cars:
		c.lock()                                  # keep them where we put them
	return {"world": world, "track": track, "cars": cars, "race": race}


func _pass(ctx: Dictionary, car: int, indices: Array) -> void:
	for i in indices:
		(ctx["track"] as TrackRoot).checkpoint_passed.emit(i, ctx["cars"][car])


func _place(ctx: Dictionary, car: int, pos: Vector3) -> void:
	ctx["cars"][car].global_position = pos


func test_car_that_leads_by_a_lap_is_first(t: T) -> void:
	var ctx := await _setup(t, 3, 3)
	var race: RaceController = ctx["race"]
	_pass(ctx, 2, [1, 2, 3, 0])                     # car 2 completed a lap
	_pass(ctx, 1, [1, 2, 3])                        # car 1 is one checkpoint short of a lap
	t.eq(race.place_of(2), 1, "car one lap up is first")
	t.eq(race.place_of(1), 2, "next is the one with more checkpoints")
	t.eq(race.place_of(0), 3, "car that has not passed anything is last")
	(ctx["world"] as Node).queue_free()
	await t.tree.process_frame


func test_position_along_the_segment_breaks_a_checkpoint_tie(t: T) -> void:
	var ctx := await _setup(t, 2, 3)
	var race: RaceController = ctx["race"]
	_pass(ctx, 0, [1])
	_pass(ctx, 1, [1])
	_place(ctx, 0, Vector3(-5, 1, 40))              # on segment 1 -> 2 (waypoint 1 at z=40, heading -X)
	_place(ctx, 1, Vector3(-30, 1, 40))
	t.eq(race.place_of(1), 1, "further along the same segment leads")
	t.eq(race.place_of(0), 2, "the one behind is second")
	_place(ctx, 0, Vector3(-35, 1, 40))
	t.eq(race.place_of(0), 1, "order follows as positions change")
	(ctx["world"] as Node).queue_free()
	await t.tree.process_frame


func test_finished_cars_rank_by_finishing_order_above_the_rest(t: T) -> void:
	var ctx := await _setup(t, 3, 1)
	var race: RaceController = ctx["race"]
	_pass(ctx, 1, [1, 2])
	_pass(ctx, 2, [1, 2, 3, 0])                     # car 2 finishes (one lap race)
	t.eq(race.place_of(2), 1, "the finisher is first")
	t.eq(race.place_of(1), 2, "then the one furthest on the road")
	t.eq(race.place_of(0), 3, "then the rest")
	(ctx["world"] as Node).queue_free()
	await t.tree.process_frame


func test_hud_shows_live_place_out_of_the_field(t: T) -> void:
	var ctx := await _setup(t, 3, 3)
	var hud := Hud.new()
	ctx["world"].add_child(hud)
	hud.bind(ctx["race"], 0)
	_pass(ctx, 1, [1])
	_pass(ctx, 2, [1])
	await t.tree.process_frame
	await t.tree.process_frame
	t.eq(hud.place_text, "3/3", "last of three")
	_pass(ctx, 0, [1, 2])
	await t.tree.process_frame
	await t.tree.process_frame
	t.eq(hud.place_text, "1/3", "leading after passing more checkpoints")
	(ctx["world"] as Node).queue_free()
	await t.tree.process_frame
