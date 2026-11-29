extends RefCounted

const SQUARE: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, 40), Vector3(-40, 0, 40), Vector3(-40, 0, 0)]

var _hits: Array[int] = []


func _dist_to_loop(p: Vector3, pts: Array[Vector3]) -> float:
	var best := INF
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
		best = minf(best, Vector3(p.x, 0, p.z).distance_to(q))
	return best


func test_checkpoint_count_matches_waypoints(t: T) -> void:
	var root := TrackBuilder.build(SQUARE, 8.0)
	t.ok(root != null, "built")
	t.eq(TrackBuilder.checkpoint_count(root), SQUARE.size(), "checkpoint count")
	root.free()


func test_start_transforms_are_unique_and_on_road(t: T) -> void:
	var root := TrackBuilder.build(SQUARE, 8.0)
	var starts := TrackBuilder.start_transforms(root, 4)
	t.eq(starts.size(), 4, "four grid slots")
	for i in starts.size():
		t.ok(_dist_to_loop(starts[i].origin, SQUARE) <= 4.0, "slot %d is on the road" % i)
		for j in range(i + 1, starts.size()):
			t.ok(starts[i].origin.distance_to(starts[j].origin) > 1.5, "slots %d and %d are apart" % [i, j])
	root.free()


func test_start_faces_the_finish_line(t: T) -> void:
	var root := TrackBuilder.build(SQUARE, 8.0)
	var s := TrackBuilder.start_transforms(root, 1)[0]
	var dir := (SQUARE[0] - SQUARE[SQUARE.size() - 1]).normalized()
	t.ok(s.basis.z.dot(dir) > 0.99, "car forward (+Z) follows the last segment toward the line")
	t.ok(s.origin.distance_to(SQUARE[0]) > 2.0, "grid starts behind the line")
	root.free()


func test_closed_loop_last_connects_to_first(t: T) -> void:
	var root := TrackBuilder.build(SQUARE, 8.0)
	t.eq(root.segments.size(), SQUARE.size(), "one segment per waypoint")
	t.eq(root.segments[SQUARE.size() - 1][1], SQUARE[0], "last segment ends at the first waypoint")
	root.free()


func test_rejects_fewer_than_3_waypoints(t: T) -> void:
	var two: Array[Vector3] = [Vector3.ZERO, Vector3(0, 0, 10)]
	t.ok(TrackBuilder.build(two, 8.0) == null, "null for 2 waypoints")
	t.ok(TrackBuilder.last_error.contains("3"), "error mentions the minimum")


func test_checkpoint_transform_is_above_road_facing_forward(t: T) -> void:
	var root := TrackBuilder.build(SQUARE, 8.0)
	var tr := TrackBuilder.nearest_checkpoint_transform(root, 2)
	t.near(tr.origin.x, SQUARE[2].x, 0.01, "x at waypoint 2")
	t.near(tr.origin.z, SQUARE[2].z, 0.01, "z at waypoint 2")
	t.ok(tr.origin.y > 0.2, "lifted above the road")
	t.ok(tr.basis.z.dot((SQUARE[3] - SQUARE[2]).normalized()) > 0.99, "faces the next segment")
	root.free()


func test_checkpoint_signal_fires_for_a_car_and_road_holds(t: T) -> void:
	_hits.clear()
	var root := TrackBuilder.build(SQUARE, 8.0)
	root.checkpoint_passed.connect(func(i, _b): _hits.append(i))
	t.tree.root.add_child(root)
	var car := RcCar.new()
	t.tree.root.add_child(car)
	car.setup("car9")
	car.global_position = Vector3(0, 1.0, 30) # just before waypoint 2's checkpoint line
	car.heading = PI                           # facing -Z.. toward waypoint 2 at (-40,0,40)? no: stay on road
	car.set_input(0.0, 0.0, false)
	await t.tree.create_timer(1.0).timeout
	t.ok(car.global_position.y > -0.5, "car stays on the road for one second: y=%f" % car.global_position.y)
	car.global_position = SQUARE[1] + Vector3(0, 0.6, -2)
	car.heading = 0.0
	car.set_input(1.0, 0.0, false)
	await t.tree.create_timer(1.2).timeout
	t.ok(_hits.has(1), "checkpoint 1 reported for a driving car: %s" % str(_hits))
	car.queue_free()
	root.queue_free()
	await t.tree.process_frame


func test_livingroom_waypoints_form_a_drivable_loop(t: T) -> void:
	var pts := LivingRoomTrack.waypoints()
	t.ok(pts.size() >= 12, "at least 12 waypoints")
	var total := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var c := pts[(i + 2) % pts.size()]
		var d := a.distance_to(b)
		total += d
		t.ok(d > 15.0 and d < 60.0, "segment %d length %f" % [i, d])
		var turn := rad_to_deg((b - a).angle_to(c - b))
		t.ok(turn < 60.0, "corner %d turns %f degrees" % [i, turn])
	t.ok(total > 250.0, "lap is long enough: %f m" % total)


func test_autopilot_completes_a_lap_on_the_livingroom_track(t: T) -> void:
	_hits.clear()
	var room := LivingRoomTrack.new()
	t.tree.root.add_child(room)
	var track := room.track
	track.checkpoint_passed.connect(func(i, _b): _hits.append(i))
	var car := RcCar.new()
	t.tree.root.add_child(car)
	car.setup("car9")
	var start := TrackBuilder.start_transforms(track, 1)[0]
	car.reset_to(start)
	var pts := track.waypoints
	var target := 0
	var frames := 0
	Engine.time_scale = 6.0       # simulate faster than real time
	while frames < 120 * 90 and not (_hits.size() >= pts.size() and _hits.back() == 0):
		await t.tree.physics_frame
		frames += 1
		var p := car.global_position
		if Vector2(p.x, p.z).distance_to(Vector2(pts[target].x, pts[target].z)) < 14.0:
			target = (target + 1) % pts.size()
		var to := pts[target] - p
		var diff := wrapf(atan2(to.x, to.z) - car.heading, -PI, PI)
		car.set_input(0.6, clampf(-diff * 2.5, -1.0, 1.0), false)
	Engine.time_scale = 1.0
	var expected: Array[int] = []
	for i in range(1, pts.size()):
		expected.append(i)
	expected.append(0)
	var first_lap := _hits.slice(_hits.find(1), _hits.find(1) + pts.size())
	t.eq(first_lap, expected, "checkpoints in order after %d frames; hits=%s; car at %s speed %f target %d" % [frames, str(_hits), str(car.global_position), car.speed(), target])
	car.queue_free()
	room.queue_free()
	await t.tree.process_frame


func test_walls_never_intrude_into_the_driving_corridor(t: T) -> void:
	# Sharp corners are where per-segment walls used to poke into the neighbouring segment.
	var sharp: Array[Vector3] = [Vector3(0, 0, 0), Vector3(40, 0, 0), Vector3(40, 0, 40), Vector3(0, 0, 40), Vector3(-20, 0, 20)]
	for pts in [sharp, SQUARE, LivingRoomTrack.waypoints()]:
		var root := TrackBuilder.build(pts, 8.0)
		t.ok(root.walls.size() > 0, "walls recorded")
		var worst := INF
		for w in root.walls:
			for k in 11:
				var p: Vector3 = (w[0] as Vector3).lerp(w[1], float(k) / 10.0)
				worst = minf(worst, _dist_to_loop(p, pts))
		t.ok(worst >= 4.0 - 0.01, "closest wall point is %f m from the centre line (corridor half-width 4.0)" % worst)
		root.free()
