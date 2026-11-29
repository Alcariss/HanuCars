extends RefCounted
## Results after the race: pure result list, controller hand-off, the table screen and back-to-back races.

const SQUARE: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, 40), Vector3(-40, 0, 40), Vector3(-40, 0, 0)]


func test_results_list_is_ordered_with_times_and_fastest_lap(t: T) -> void:
	var order: Array[int] = [2, 0, 1]
	var totals: Array[float] = [70.0, -1.0, 65.5]
	var bests: Array[float] = [30.0, -1.0, 28.25]
	var rows := RaceResults.build(order, totals, bests)
	t.eq(rows.size(), 3, "one row per car")
	t.eq(rows[0]["car"], 2, "first row is the winner")
	t.eq(rows[0]["place"], 1, "places count from 1")
	t.eq(rows[0]["total"], 65.5, "total time")
	t.eq(rows[0]["best_lap"], 28.25, "best lap")
	t.eq(rows[1]["car"], 0, "second row")
	t.eq(rows[2]["car"], 1, "last row")
	t.eq(rows[2]["total"], -1.0, "a car that did not finish has no total")
	t.eq(rows[0]["fastest"], true, "the overall fastest lap is flagged")
	t.eq(rows[1]["fastest"], false, "others are not")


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
	await t.tree.create_timer(0.3).timeout
	for c in cars:
		c.lock()
	return {"world": world, "track": track, "cars": cars, "race": race}


func _lap(ctx: Dictionary, car: int) -> void:
	for i in [1, 2, 3, 0]:
		(ctx["track"] as TrackRoot).checkpoint_passed.emit(i, ctx["cars"][car])


func test_controller_hands_over_results_in_finishing_order(t: T) -> void:
	var ctx := await _setup(t, 3, 2)
	var race: RaceController = ctx["race"]
	_lap(ctx, 1)
	_lap(ctx, 2)
	await t.tree.create_timer(0.2).timeout
	_lap(ctx, 2)                                    # car 2 finishes first
	_lap(ctx, 1)                                    # then car 1
	_lap(ctx, 0)
	await t.tree.create_timer(0.1).timeout
	_lap(ctx, 0)                                    # car 0 last -> race over
	var rows := race.results()
	t.eq(rows.size(), 3, "all cars listed")
	t.eq(rows[0]["car"], 2, "winner first")
	t.eq(rows[1]["car"], 1, "second")
	t.eq(rows[2]["car"], 0, "third")
	for p in 3:
		t.ok(rows[p]["total"] > 0.0, "finished car %d has a total time" % p)
		t.ok(rows[p]["best_lap"] > 0.0, "finished car %d has a best lap" % p)
		t.ok(rows[p]["best_lap"] <= rows[p]["total"], "best lap does not exceed the total")
	t.ok(rows[0]["total"] <= rows[1]["total"] and rows[1]["total"] <= rows[2]["total"], "totals grow with the place")
	(ctx["world"] as Node).queue_free()
	await t.tree.process_frame


func test_table_shows_a_row_per_car_in_order(t: T) -> void:
	var order: Array[int] = [1, 0]
	var totals: Array[float] = [90.0, 80.0]
	var bests: Array[float] = [31.0, 29.0]
	var table := ResultsTable.new()
	t.tree.root.add_child(table)
	table.show_results(RaceResults.build(order, totals, bests), ["P1", "CPU 2"])
	var rows := table.row_texts()
	t.eq(rows.size(), 2, "two rows")
	t.ok(rows[0].contains("CPU 2") and rows[0].contains("1:20.00") and rows[0].contains("0:29.00"), "winner row: " + rows[0])
	t.ok(rows[1].contains("P1") and rows[1].contains("1:30.00"), "second row: " + rows[1])
	table.queue_free()
	await t.tree.process_frame


func _count(root: Node, type_name: String) -> int:
	var n := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.get_script() != null and node.get_script().get_global_name() == type_name:
			n += 1
		stack.append_array(node.get_children())
	return n


func _leftovers(t: T) -> int:
	return _count(t.tree.root, "RcCar") + _count(t.tree.root, "WeaponBox") + _count(t.tree.root, "Rocket")


func _start_main(t: T) -> Main:
	Main.player_count = 1
	var main: Main = load("res://scenes/main.tscn").instantiate()
	main.auto_menu = false
	main.race_countdown = 0.1
	t.tree.root.add_child(main)
	return main


func _finish_all(main: Main) -> void:
	var track := main.room.track
	for car in main.cars:
		for lap in main.race.laps:
			for cp in range(1, TrackBuilder.checkpoint_count(track)):
				track.checkpoint_passed.emit(cp, car)
			track.checkpoint_passed.emit(0, car)


func test_finished_race_shows_the_table_and_a_rematch_leaves_nothing_behind(t: T) -> void:
	Engine.time_scale = 6.0
	t.eq(_leftovers(t), 0, "clean world before")
	var main := _start_main(t)
	await t.tree.create_timer(0.4).timeout
	var cars := main.cars.size()
	var boxes := _count(main, "WeaponBox")
	t.ok(boxes > 0, "the track has weapon boxes")
	main.humans[0].give_weapon(RocketWeapon.new())
	main.humans[0].use_weapon()
	await t.tree.physics_frame
	t.eq(_count(main, "Rocket"), 1, "a rocket is in flight when the race ends")
	_finish_all(main)
	await t.tree.process_frame
	t.ok(main.results_table != null, "race over shows the results table")
	if main.results_table != null:
		t.eq(main.results_table.row_texts().size(), cars, "a row for every car")
	var requests := []
	main.rematch_requested.connect(func(): requests.append(1))
	main.request_rematch()
	t.eq(requests.size(), 1, "the table offers another race")
	main.queue_free()
	await t.tree.process_frame
	await t.tree.process_frame
	t.eq(_leftovers(t), 0, "nothing survives the first race")
	var second := _start_main(t)
	await t.tree.create_timer(0.4).timeout
	t.eq(_count(t.tree.root, "RcCar"), cars, "second race has exactly one grid of cars")
	t.eq(_count(t.tree.root, "WeaponBox"), boxes, "and one set of boxes")
	t.eq(_count(t.tree.root, "Rocket"), 0, "and no projectiles")
	t.eq(second.results_table, null, "the old table is gone")
	second.queue_free()
	Engine.time_scale = 1.0
	await t.tree.process_frame
