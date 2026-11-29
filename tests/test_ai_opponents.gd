extends RefCounted
## Computer-driven cars, observed through RaceController signals in a headless physics world.

var _finished: Array = []
var _recovered: Array = []
var _over := false


func _race(t: T, n_cars: int, laps: int) -> Dictionary:
	Engine.time_scale = 6.0
	_finished.clear()
	_recovered.clear()
	_over = false
	var room := LivingRoomTrack.new()
	t.tree.root.add_child(room)
	var cars: Array[RcCar] = []
	var ids: Array[int] = []
	for i in n_cars:
		var c := RcCar.new()
		room.add_child(c)
		c.setup(CarCatalog.IDS[i % CarCatalog.IDS.size()])
		cars.append(c)
		ids.append(i)
	var race := RaceController.new()
	race.track = room.track
	race.countdown_seconds = 0.4
	race.laps = laps
	race.ai_players = ids
	room.add_child(race)
	race.player_finished.connect(func(p, place, _total): _finished.append([p, place]))
	race.car_recovered.connect(func(p, why): _recovered.append([p, why]))
	race.race_over.connect(func(): _over = true)
	return {"room": room, "cars": cars, "race": race}


func _teardown(t: T, ctx: Dictionary) -> void:
	Engine.time_scale = 1.0
	(ctx["room"] as Node).queue_free()
	await t.tree.process_frame


func test_four_computer_cars_finish_a_race_without_humans(t: T) -> void:
	var ctx := _race(t, 4, 1)
	ctx["race"].start(ctx["cars"])
	var guard := 0
	while not _over and guard < 120 * 90:
		await t.tree.physics_frame
		guard += 1
	t.ok(_over, "race_over was announced (after %d frames)" % guard)
	t.eq(_finished.size(), 4, "all four cars finished: %s" % str(_finished))
	await _teardown(t, ctx)


func test_computer_car_that_gets_stuck_returns_to_the_road_and_finishes(t: T) -> void:
	var ctx := _race(t, 1, 1)
	var race: RaceController = ctx["race"]
	race.stuck_seconds = 1.0
	var track: TrackRoot = (ctx["room"] as LivingRoomTrack).track
	var start := TrackBuilder.start_transforms(track, 1)[0]
	var ahead := start.basis.z                      # basis.z is the driving direction on the grid
	var wall := StaticBody3D.new()                  # a barrier across the whole road, in front of the grid slot
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(track.width + 6.0, 4.0, 0.6)
	shape.shape = box
	wall.add_child(shape)
	wall.transform = Transform3D(start.basis, start.origin + ahead * 2.5 + Vector3.UP)
	ctx["room"].add_child(wall)
	race.start(ctx["cars"])
	var guard := 0
	while not _over and guard < 120 * 90:
		await t.tree.physics_frame
		guard += 1
	t.ok(_recovered.has([0, "stuck"]), "the blocked car was put back on the road: %s" % str(_recovered))
	t.ok(_over, "and then finished the race (after %d frames)" % guard)
	await _teardown(t, ctx)
