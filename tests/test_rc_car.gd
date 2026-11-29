extends RefCounted
## Physics tests: a flat floor, one car, a few hundred physics frames.

var _flipped := false


func _world(t: T, floor_tilt_deg: float = 0.0) -> Array:
	var root := Node3D.new()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.rotation.z = deg_to_rad(floor_tilt_deg)
	root.add_child(floor_body)
	var car := RcCar.new()
	root.add_child(car)
	t.tree.root.add_child(root)
	car.setup("car9")
	return [root, car]


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, root: Node) -> void:
	root.queue_free()
	await t.tree.process_frame


func test_accelerates_forward(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	car.global_position = Vector3(0, 1.0, 0)
	await _frames(t, 30)
	car.set_input(1.0, 0.0, false)
	await _frames(t, 60)
	t.ok(car.speed() > 1.0, "speed after 60 frames with throttle: %f" % car.speed())
	await _cleanup(t, w[0])


func test_speed_capped(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	car.global_position = Vector3(0, 1.0, 0)
	car.set_input(1.0, 0.0, false)
	await _frames(t, 600)
	t.ok(car.speed() <= DriveModel.MAX_SPEED * 1.05, "speed %f within cap" % car.speed())
	t.ok(car.speed() > DriveModel.MAX_SPEED * 0.5, "car actually got going: %f" % car.speed())
	await _cleanup(t, w[0])


func test_input_clamped(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	car.set_input(5.0, -9.0, false)
	t.eq(car.input_throttle, 1.0, "throttle clamp")
	t.eq(car.input_steer, -1.0, "steer clamp")
	await _cleanup(t, w[0])


func test_reset_clears_velocity(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	car.global_position = Vector3(0, 1.0, 0)
	car.set_input(1.0, 0.0, false)
	await _frames(t, 60)
	t.ok(car.linear_velocity.length() > 0.5, "moving before reset")
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(5, 1.0, 5)))
	await _frames(t, 1)
	t.ok(car.linear_velocity.length() < 0.5, "velocity cleared: %f" % car.linear_velocity.length())
	t.near(car.global_position.x, 5.0, 0.3, "reset x")
	t.near(car.global_position.z, 5.0, 0.3, "reset z")
	await _cleanup(t, w[0])


func test_flip_detected_emits_signal(t: T) -> void:
	_flipped = false
	var w := _world(t, 80.0)    # a nearly vertical wall
	var car: RcCar = w[1]
	car.flipped.connect(func(): _flipped = true)
	var n := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(80.0))
	car.global_position = n * (RcCar.RADIUS + 0.05)
	await _frames(t, 240)
	t.ok(_flipped, "flipped signal after resting on a wall")
	await _cleanup(t, w[0])


func test_upright_on_flat_floor(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	_flipped = false
	car.flipped.connect(func(): _flipped = true)
	car.global_position = Vector3(0, 1.0, 0)
	await _frames(t, 240)
	t.ok(car.is_upright(), "upright on flat floor")
	t.ok(not _flipped, "no flip signal on flat floor")
	await _cleanup(t, w[0])


func test_no_input_while_locked(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	car.global_position = Vector3(0, 1.0, 0)
	await _frames(t, 30)
	car.lock()
	car.set_input(1.0, 0.0, false)
	await _frames(t, 90)
	t.ok(absf(car.speed()) < 0.3, "locked car does not move: %f" % car.speed())
	car.unlock()
	await _frames(t, 90)
	t.ok(car.speed() > 1.0, "unlocked car drives: %f" % car.speed())
	await _cleanup(t, w[0])


func test_wheels_spin_and_front_wheels_steer(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	car.global_position = Vector3(0, 1.0, 0)
	var rest_front: Basis = car.wheel_basis("wheel_FL_tyre")
	var rest_rear: Basis = car.wheel_basis("wheel_RL_tyre")
	car.set_input(1.0, 1.0, false)
	await _frames(t, 90)
	await t.tree.process_frame
	t.ok(not car.wheel_basis("wheel_RL_tyre").is_equal_approx(rest_rear), "rear wheel spun")
	t.ok(not car.wheel_basis("wheel_FL_tyre").is_equal_approx(rest_front), "front wheel changed")
	await _cleanup(t, w[0])


func test_every_catalog_car_drives(t: T) -> void:
	for id in CarCatalog.IDS:
		var w := _world(t)
		var car: RcCar = w[1]
		car.setup(id)
		car.global_position = Vector3(0, 1.0, 0)
		await _frames(t, 20)
		car.set_input(1.0, 0.0, false)
		await _frames(t, 90)
		t.ok(car.speed() > 1.0, "%s drives: speed %f" % [id, car.speed()])
		await _cleanup(t, w[0])


func test_wall_contact_does_not_tilt_the_car(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 10, 1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 5, 8)
	w[0].add_child(wall)
	car.global_position = Vector3(0, 1.0, 0)      # forward is +Z, straight at the wall
	car.set_input(1.0, 0.0, false)
	var min_normal_y := 1.0
	for i in 400:
		await t.tree.physics_frame
		if i > 150 and car.grounded:
			min_normal_y = minf(min_normal_y, car.ground_normal.y)
	t.ok(min_normal_y >= 0.9, "ground normal stays level while pushing into a wall: %f" % min_normal_y)
	await t.tree.process_frame
	t.ok(car.model_root().global_transform.basis.y.y >= 0.9, "model stays upright against the wall: %f" % car.model_root().global_transform.basis.y.y)
	await _cleanup(t, w[0])
