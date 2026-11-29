extends RefCounted
## Drift: high speed + handbrake + steering makes the car slide; grip returns gradually.
## Headless physics world, observed through public car state (velocity, heading).

const FAST := 10.0
const SLIDE_MIN := 2.0       # m/s sideways after 0.3 s of handbrake turn
const AFTER_RELEASE_MIN := 0.3   # m/s sideways still left 0.5 s after release
const STRAIGHT_MAX := 0.8    # m/s sideways counted as "not sliding"


func _world(t: T) -> Array:
	var root := Node3D.new()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(600, 1, 600)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var car := RcCar.new()
	root.add_child(car)
	t.tree.root.add_child(root)
	car.setup("car9")
	car.global_position = Vector3(0, 0.5, 0)
	return [root, car]


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, root: Node) -> void:
	root.queue_free()
	await t.tree.process_frame


func _side(car: RcCar) -> float:
	var f := car.forward()
	return absf(car.linear_velocity.dot(Vector3(f.z, 0.0, -f.x)))


## Settled car launched at `speed` along its heading.
func _launch(t: T, car: RcCar, speed: float) -> void:
	await _frames(t, 20)
	car.linear_velocity = car.forward() * speed


func test_handbrake_turn_at_speed_slides(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	await _launch(t, car, FAST)
	car.set_input(1.0, 1.0, true)
	await _frames(t, 18)   # 0.3 s
	t.ok(_side(car) > SLIDE_MIN, "sideways speed %f > %f" % [_side(car), SLIDE_MIN])
	await _cleanup(t, w[0])


func test_slide_outlasts_handbrake_and_fades_gradually(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	await _launch(t, car, FAST)
	car.set_input(1.0, 1.0, true)
	await _frames(t, 18)
	car.set_input(1.0, 0.0, false)   # release the handbrake, straighten the wheel
	await _frames(t, 3)
	var early := _side(car)
	await _frames(t, 27)             # 0.5 s after release
	var late := _side(car)
	t.ok(late > AFTER_RELEASE_MIN, "still sliding 0.5 s after release: %f > %f" % [late, AFTER_RELEASE_MIN])
	t.ok(late < early, "grip returns: %f -> %f" % [early, late])
	await _cleanup(t, w[0])


func test_handbrake_makes_the_difference_at_speed(t: T) -> void:
	var grip := _world(t)
	var gcar: RcCar = grip[1]
	await _launch(t, gcar, FAST)
	gcar.set_input(1.0, 1.0, false)
	var slide := _world(t)
	var scar: RcCar = slide[1]
	scar.global_position = Vector3(100, 0.5, 0)
	await _launch(t, scar, FAST)
	scar.set_input(1.0, 1.0, true)
	await _frames(t, 18)
	t.ok(_side(gcar) < 0.5 * _side(scar), "plain corner sideways %f vs handbrake %f" % [_side(gcar), _side(scar)])
	await _cleanup(t, grip[0])
	await _cleanup(t, slide[0])


func test_no_slide_when_slow_even_with_handbrake(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w[1]
	await _launch(t, car, 3.0)
	car.set_input(0.0, 1.0, true)
	await _frames(t, 18)
	t.ok(_side(car) < STRAIGHT_MAX, "sideways speed %f < %f" % [_side(car), STRAIGHT_MAX])
	await _cleanup(t, w[0])


## Direction of travel (yaw of the velocity) after a handbrake entry followed by steering `steer` for 0.5 s.
func _travel_yaw_after(t: T, steer: float) -> float:
	var w := _world(t)
	var car: RcCar = w[1]
	await _launch(t, car, FAST)
	car.set_input(1.0, 1.0, true)
	await _frames(t, 12)
	car.set_input(1.0, steer, true)
	await _frames(t, 30)
	var v := car.linear_velocity
	await _cleanup(t, w[0])
	return atan2(v.x, v.z)


func test_steering_changes_direction_during_slide(t: T) -> void:
	var right := await _travel_yaw_after(t, 1.0)
	var left := await _travel_yaw_after(t, -1.0)
	var diff := absf(angle_difference(right, left))
	t.ok(diff > 0.3, "direction of travel differs by %f rad between steering right and left" % diff)
