extends RefCounted
## The playroom track (jumps, shortcut, moving obstacles), observed in a headless physics world
## through public car state and RaceController signals.

const FRAME_CAP := 120 * 90

var _laps: Array = []
var _finished: Array = []
var _recovered: Array = []
var _over := false


func _room(t: T) -> PlayroomTrack:
	var room := PlayroomTrack.new()
	t.tree.root.add_child(room)
	return room


func _end(t: T, node: Node) -> void:
	Engine.time_scale = 1.0
	node.queue_free()
	await t.tree.process_frame


func test_layout_has_jumps_a_shortcut_and_obstacles(t: T) -> void:
	var pts := PlayroomTrack.waypoints()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var c := pts[(i + 2) % pts.size()]
		t.ok(a.distance_to(b) > 15.0 and a.distance_to(b) < 60.0, "segment %d length %f" % [i, a.distance_to(b)])
		t.ok(rad_to_deg((b - a).angle_to(c - b)) < 60.0, "corner %d" % i)
	var room := _room(t)
	t.ok(room.track.ramps.size() >= 3, "at least three jumps: %d" % room.track.ramps.size())
	t.eq(room.track.branches.size(), 1, "one shortcut")
	t.ok(room.obstacles.size() >= 3, "at least three moving obstacles: %d" % room.obstacles.size())
	var branch: Dictionary = room.track.branches[0]
	var main_len := 0.0
	for i in range(int(branch["from"]), int(branch["to"])):
		main_len += pts[i].distance_to(pts[i + 1])
	var cut_len := 0.0
	var bp: Array = branch["points"]
	for i in range(bp.size() - 1):
		cut_len += (bp[i] as Vector3).distance_to(bp[i + 1])
	t.ok(cut_len < main_len * 0.8, "shortcut %f m is clearly shorter than %f m" % [cut_len, main_len])
	await _end(t, room)


func test_car_at_speed_over_each_ramp_lifts_off_and_lands_safely(t: T) -> void:
	var room := _room(t)
	var car := RcCar.new()
	room.add_child(car)
	car.setup("car9")
	Engine.time_scale = 4.0
	for ramp in room.track.ramps:
		var dir: Vector3 = ramp["dir"]
		var start: Vector3 = ramp["start"]
		var basis := Basis.looking_at(-dir, Vector3.UP)
		car.reset_to(Transform3D(basis, start - dir * 8.0 + Vector3.UP * 0.5))
		await t.tree.physics_frame
		await t.tree.physics_frame
		car.linear_velocity = dir * 10.5
		var max_y := -INF
		var min_y := INF
		var air_frames := 0
		var landed_after := -1
		var settled_speed := -1.0
		var settled_y := INF
		for f in 200:
			car.set_input(1.0, 0.0, false)
			await t.tree.physics_frame
			var y := car.global_position.y
			max_y = maxf(max_y, y)
			min_y = minf(min_y, y)
			if not car.grounded:
				air_frames += 1
			elif air_frames > 0 and landed_after < 0:
				landed_after = f
			if landed_after >= 0 and f == landed_after + 20:
				settled_speed = car.speed()
				settled_y = y
		t.ok(max_y > 1.2, "ramp at %s: car rose above the road, max y %f" % [str(start), max_y])
		t.ok(air_frames >= 10, "ramp at %s: airborne %d frames" % [str(start), air_frames])
		t.ok(landed_after >= 0, "ramp at %s: touched down again" % str(start))
		t.ok(min_y > -0.3, "ramp at %s: never sank into the road, min y %f" % [str(start), min_y])
		t.ok(settled_y < 1.0, "ramp at %s: settled on the road, y %f" % [str(start), settled_y])
		t.ok(settled_speed > 6.0, "ramp at %s: still rolling 20 frames after landing, %f m/s" % [str(start), settled_speed])
		t.ok(car.is_upright(), "ramp at %s: on its wheels" % str(start))
	await _end(t, room)


func test_autopilot_completes_a_lap_over_the_jumps(t: T) -> void:
	var hits: Array[int] = []
	var room := _room(t)
	var track := room.track
	track.checkpoint_passed.connect(func(i, _b): hits.append(i))
	var car := RcCar.new()
	room.add_child(car)
	car.setup("car9")
	car.reset_to(TrackBuilder.start_transforms(track, 1)[0])
	var pts := track.waypoints
	var target := 0
	var frames := 0
	var air_frames := 0
	Engine.time_scale = 6.0
	while frames < FRAME_CAP and not (hits.size() >= pts.size() and hits.back() == 0):
		await t.tree.physics_frame
		frames += 1
		if not car.grounded:
			air_frames += 1
		var p := car.global_position
		if Vector2(p.x, p.z).distance_to(Vector2(pts[target].x, pts[target].z)) < 14.0:
			target = (target + 1) % pts.size()
		var to := pts[target] - p
		var diff := wrapf(atan2(to.x, to.z) - car.heading, -PI, PI)
		car.set_input(0.6, clampf(-diff * 2.5, -1.0, 1.0), false)
	var expected: Array[int] = []
	for i in range(1, pts.size()):
		expected.append(i)
	expected.append(0)
	var first := hits.find(1)
	t.ok(first >= 0, "reached checkpoint 1")
	t.eq(hits.slice(first, first + pts.size()), expected, "checkpoints in order after %d frames; hits=%s" % [frames, str(hits)])
	t.ok(air_frames > 20, "the lap included jumps (%d airborne frames)" % air_frames)
	await _end(t, room)


## One computer car, forced onto the shortcut. Returns {lap_credited, visited_shortcut}.
func _shortcut_lap(t: T, remove_shortcut_checkpoints: bool, frames_allowed: int) -> Dictionary:
	_laps.clear()
	Engine.time_scale = 6.0
	var room := _room(t)
	var track := room.track
	var branch: Dictionary = track.branches[0]
	var visit_point: Vector3 = (branch["points"] as Array)[(branch["cp_at"] as Array)[0]]
	if remove_shortcut_checkpoints:
		for child in track.get_children():
			if child is Area3D and child.has_meta("branch"):
				child.queue_free()
		await t.tree.process_frame
	var car := RcCar.new()
	room.add_child(car)
	car.setup("car9")
	var race := RaceController.new()
	race.track = track
	race.countdown_seconds = 0.4
	race.laps = 1
	race.ai_players = [0]
	race.ai_shortcut_players = [0]
	room.add_child(race)
	race.lap_completed.connect(func(p, _time): _laps.append(p))
	race.start([car] as Array[RcCar])
	var visited := false
	var frames := 0
	while frames < frames_allowed and _laps.is_empty():
		await t.tree.physics_frame
		frames += 1
		if Vector2(car.global_position.x, car.global_position.z).distance_to(Vector2(visit_point.x, visit_point.z)) < 5.0:
			visited = true
	await _end(t, room)
	return {"credited": not _laps.is_empty(), "visited": visited, "frames": frames}


func test_shortcut_gives_the_lap_only_with_its_checkpoints(t: T) -> void:
	var good := await _shortcut_lap(t, false, FRAME_CAP)
	t.ok(good["visited"], "the car drove the shortcut")
	t.ok(good["credited"], "lap credited when the shortcut checkpoints are passed (%d frames)" % good["frames"])
	var skipped := await _shortcut_lap(t, true, int(good["frames"]) * 3)
	t.ok(skipped["visited"], "the car still drove the shortcut (positive control)")
	t.ok(not skipped["credited"], "no lap when the checkpoints on the cut are skipped")


func test_moving_obstacle_throws_a_car_that_hits_it(t: T) -> void:
	var world := Node3D.new()
	t.tree.root.add_child(world)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 1, 200)
	cs.shape = shape
	floor_body.add_child(cs)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)
	var car := RcCar.new()
	world.add_child(car)
	car.setup("car9")
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	var ob := MovingObstacle.new()
	world.add_child(ob)
	ob.setup(Vector3(-12, 1.0, 0), Vector3.RIGHT, 12.0, 4.0, 0.0)
	var control_peak := 0.0
	await t.tree.physics_frame
	await t.tree.physics_frame
	var rest_pos := car.global_position
	var peak := 0.0
	var farthest := 0.0
	for f in 240:
		await t.tree.physics_frame
		peak = maxf(peak, Vector2(car.linear_velocity.x, car.linear_velocity.z).length())
		farthest = maxf(farthest, car.global_position.distance_to(rest_pos))
	t.ok(peak > 4.0, "the car was thrown at %f m/s" % peak)
	t.ok(farthest > 1.5, "and was carried %f m away" % farthest)
	# control: without the obstacle the same car stays put
	ob.queue_free()
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	for f in 120:
		await t.tree.physics_frame
		control_peak = maxf(control_peak, Vector2(car.linear_velocity.x, car.linear_velocity.z).length())
	t.ok(control_peak < 0.5, "control: a car alone stays still (%f m/s)" % control_peak)
	await _end(t, world)


func test_all_computer_cars_finish_a_lap_on_the_playroom_track(t: T) -> void:
	_finished.clear()
	_recovered.clear()
	_over = false
	Engine.time_scale = 6.0
	var room := _room(t)
	var cars: Array[RcCar] = []
	var ids: Array[int] = []
	for i in 6:
		var c := RcCar.new()
		room.add_child(c)
		c.setup(CarCatalog.IDS[(i * 3) % CarCatalog.IDS.size()])
		cars.append(c)
		ids.append(i)
	var race := RaceController.new()
	race.track = room.track
	race.countdown_seconds = 0.4
	race.laps = 1
	race.ai_players = ids
	race.ai_shortcut_players = [1, 3, 5]
	room.add_child(race)
	race.player_finished.connect(func(p, place, _total): _finished.append([p, place]))
	race.car_recovered.connect(func(p, why): _recovered.append([p, why]))
	race.race_over.connect(func(): _over = true)
	race.start(cars)
	var guard := 0
	while not _over and guard < FRAME_CAP:
		await t.tree.physics_frame
		guard += 1
	t.ok(_over, "race_over after %d frames; finished=%s recovered=%s" % [guard, str(_finished), str(_recovered)])
	t.eq(_finished.size(), 6, "all six computer cars finished: %s" % str(_finished))
	await _end(t, room)


func test_recovery_on_the_shortcut_respawns_on_the_shortcut(t: T) -> void:
	Engine.time_scale = 6.0
	_recovered.clear()
	var room := PlayroomTrack.new()
	t.tree.root.add_child(room)
	var track := room.track
	var car := RcCar.new()
	room.add_child(car)
	car.setup("car9")
	var race := RaceController.new()
	race.track = track
	race.countdown_seconds = 0.4
	race.offtrack_seconds = 0.5
	room.add_child(race)
	race.car_recovered.connect(func(p, why): _recovered.append([p, why]))
	race.start([car] as Array[RcCar])
	await t.tree.create_timer(0.6).timeout
	var branch: Dictionary = track.branches[0]
	var on_branch: Vector3 = (branch["points"] as Array)[(branch["cp_at"] as Array)[0]]
	var main_cp: Vector3 = (track.segments[int(branch["from"]) + 1] as Array)[0]
	t.ok(on_branch.distance_to(main_cp) > 15.0, "control: the main-road checkpoint is far from the shortcut: %f m" % on_branch.distance_to(main_cp))
	for i in range(1, int(branch["from"]) + 2):
		track.checkpoint_passed.emit(i, car)           # in order up to the first shortcut checkpoint
	car.global_position = Vector3(on_branch.x, -10.0, on_branch.z)     # fell off the shortcut
	await t.tree.create_timer(1.0).timeout
	t.ok(_recovered.any(func(r): return r[1] == "offtrack"), "recovered: %s" % str(_recovered))
	var here := Vector2(car.global_position.x, car.global_position.z)
	t.ok(here.distance_to(Vector2(on_branch.x, on_branch.z)) < 6.0, "put back on the shortcut, not the main road: %s" % str(car.global_position))
	Engine.time_scale = 1.0
	room.queue_free()
	await t.tree.process_frame
