extends RefCounted
## Car-vs-car and car-vs-wall collisions in a headless physics world, observed through public car state.

const IMPACT_SPEED := 12.0
const CONTACT_DIST := 0.9   # sphere diameter is 0.8


func _world(t: T, ids: Array, wall_z: float = INF) -> Array:
	var root := Node3D.new()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	if wall_z != INF:
		var wall := StaticBody3D.new()
		var ws := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = Vector3(40, 4, 1)
		ws.shape = wb
		wall.add_child(ws)
		wall.position = Vector3(0, 2, wall_z + 0.5)
		root.add_child(wall)
	var cars: Array = []
	for id in ids:
		var c := RcCar.new()
		root.add_child(c)
		cars.append(c)
	t.tree.root.add_child(root)
	for i in ids.size():
		cars[i].setup(ids[i])
	return [root, cars]


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, root: Node) -> void:
	root.queue_free()
	await t.tree.process_frame


## Attacker (car 0) drives at IMPACT_SPEED into a stationary target (car 1) 2.5 m ahead.
## Times are seconds after contact.
func _ram(t: T, attacker_id: String, target_id: String) -> Dictionary:
	var w := _world(t, [attacker_id, target_id])
	var a: RcCar = w[1][0]
	var b: RcCar = w[1][1]
	a.global_position = Vector3(0, 0.5, 0)
	b.global_position = Vector3(0, 0.5, 2.5)
	await _frames(t, 20)
	a.linear_velocity = Vector3(0, 0, IMPACT_SPEED)
	var pre := 0.0
	for f in 120:
		await _frames(t, 1)
		if b.global_position.distance_to(a.global_position) <= CONTACT_DIST:
			break
		pre = a.speed()
	var r := {"pre": pre, "target_peak": 0.0, "attacker_after": 0.0, "gap_early": 0.0,
		"gap_late": 0.0, "min_speed_a": INF, "min_speed_b": INF}
	for f in 60:   # 1.0 s at 60 Hz
		await _frames(t, 1)
		var sec := (f + 1) / 60.0
		r["target_peak"] = maxf(r["target_peak"], b.speed())
		var gap := b.global_position.distance_to(a.global_position)
		if f == 17:
			r["gap_early"] = gap
			r["attacker_after"] = a.speed()
		if f == 59:
			r["gap_late"] = gap
		if sec >= 0.2 and sec <= 0.7:
			r["min_speed_a"] = minf(r["min_speed_a"], a.linear_velocity.length())
			r["min_speed_b"] = minf(r["min_speed_b"], b.linear_velocity.length())
	await _cleanup(t, w[0])
	return r


func test_ram_shares_momentum(t: T) -> void:
	var r := await _ram(t, "car9", "car9")
	t.ok(r["pre"] > 10.0, "attacker reaches impact fast: %f" % r["pre"])
	t.ok(r["target_peak"] >= 0.5 * r["pre"], "target peak %f >= half of %f" % [r["target_peak"], r["pre"]])
	t.ok(r["attacker_after"] >= 0.25 * r["pre"], "attacker keeps %f >= quarter of %f" % [r["attacker_after"], r["pre"]])


func test_heavy_throws_light_further_than_reverse(t: T) -> void:
	var heavy_hits_light := await _ram(t, "car4", "car2")
	var light_hits_heavy := await _ram(t, "car2", "car4")
	t.ok(heavy_hits_light["target_peak"] > light_hits_heavy["target_peak"] + 1.0,
		"light thrown %f vs heavy thrown %f" % [heavy_hits_light["target_peak"], light_hits_heavy["target_peak"]])


func test_cars_separate_and_do_not_stall(t: T) -> void:
	var r := await _ram(t, "car9", "car9")
	t.ok(r["gap_late"] > r["gap_early"] + 0.5, "gap grows: %f -> %f" % [r["gap_early"], r["gap_late"]])
	t.ok(r["gap_late"] > CONTACT_DIST + 1.0, "cars end up apart: %f" % r["gap_late"])
	t.ok(r["min_speed_a"] > 1.0, "attacker keeps moving 0.2-0.7 s after impact: %f" % r["min_speed_a"])
	t.ok(r["min_speed_b"] > 1.0, "target keeps moving 0.2-0.7 s after impact: %f" % r["min_speed_b"])


func test_wall_bounces_and_car_reaccelerates(t: T) -> void:
	var w := _world(t, ["car9"], 8.0)
	var car: RcCar = w[1][0]
	car.global_position = Vector3(0, 0.5, 0)
	await _frames(t, 20)
	car.linear_velocity = Vector3(0, 0, IMPACT_SPEED)
	var min_speed := INF
	for f in 90:
		await _frames(t, 1)
		min_speed = minf(min_speed, car.speed())
		if car.speed() < -1.0:
			break   # bounced; stop while still rolling away from the wall
	t.ok(min_speed < -1.0, "bounced back off the wall, min forward speed %f" % min_speed)
	car.set_input(1.0, 0.0, false)
	var before := car.speed()
	await _frames(t, 8)   # short: the car must not reach the wall again
	t.ok(car.speed() > before + 1.0, "re-accelerates after the bounce: %f -> %f" % [before, car.speed()])
	await _cleanup(t, w[0])
