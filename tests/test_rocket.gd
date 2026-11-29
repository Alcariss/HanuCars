extends RefCounted
## Rocket weapon: flat floor, parked cars; the rocket is observed through car state and the scene tree.


func _world(t: T, cars: int) -> Dictionary:
	var root := Node3D.new()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 800)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 300)
	root.add_child(floor_body)
	var list: Array[RcCar] = []
	for i in cars:
		var car := RcCar.new()
		root.add_child(car)
		list.append(car)
	t.tree.root.add_child(root)
	for i in cars:
		list[i].setup("car9")
		list[i].global_position = Vector3(i * 20.0, 1.0, 0.0)
	return {"root": root, "cars": list}


func _place(car: RcCar, p: Vector3) -> void:
	car.global_position = p + Vector3.UP


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func _rockets(w: Dictionary) -> int:
	var n := 0
	for c in (w["root"] as Node).get_children():
		if c is Rocket and not c.is_queued_for_deletion():
			n += 1
	return n


func _fire(owner_car: RcCar) -> void:
	owner_car.give_weapon(RocketWeapon.new())
	owner_car.use_weapon()


func _peak_speed_over(t: T, car: RcCar, frames: int) -> float:
	var peak := 0.0
	for i in frames:
		await t.tree.physics_frame
		peak = maxf(peak, car.linear_velocity.length())
	return peak


func test_rocket_fired_at_a_car_ahead_hits_and_knocks_it_back(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var me: RcCar = w["cars"][0]
	var target: RcCar = w["cars"][1]
	_place(me, Vector3(0, 0, 0))
	_place(target, Vector3(0, 0, 25))
	await _frames(t, 30)
	t.ok(target.linear_velocity.length() < 0.5, "target is parked: %f" % target.linear_velocity.length())
	_fire(me)
	var peak := await _peak_speed_over(t, target, 90)
	t.ok(peak > 5.0, "target was thrown by the explosion: peak %f" % peak)
	t.eq(_rockets(w), 0, "rocket is spent after the hit")
	await _cleanup(t, w)


func test_rocket_picks_the_nearest_car_ahead(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 3)
	var me: RcCar = w["cars"][0]
	var near_car: RcCar = w["cars"][1]
	var far_car: RcCar = w["cars"][2]
	_place(me, Vector3(0, 0, 0))
	_place(far_car, Vector3(0, 0, 50))
	_place(near_car, Vector3(3, 0, 20))
	await _frames(t, 30)
	_fire(me)
	var near_peak := await _peak_speed_over(t, near_car, 60)
	t.ok(near_peak > 5.0, "nearest car ahead was hit: %f" % near_peak)
	t.ok(far_car.linear_velocity.length() < 1.0, "farther car was not: %f" % far_car.linear_velocity.length())
	await _cleanup(t, w)


func test_without_a_target_ahead_the_rocket_expires_and_hits_nobody(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var me: RcCar = w["cars"][0]
	var behind: RcCar = w["cars"][1]
	_place(me, Vector3(0, 0, 100))
	_place(behind, Vector3(0, 0, 70))      # behind the owner: not a target
	await _frames(t, 30)
	_fire(me)
	await _frames(t, 2)
	t.eq(_rockets(w), 1, "rocket is in flight")
	var seconds := Rocket.MAX_RANGE / Rocket.SPEED
	var peak := await _peak_speed_over(t, behind, int(seconds * 60.0) + 30)
	t.eq(_rockets(w), 0, "rocket vanished after its range")
	t.ok(peak < 1.0, "car behind was not touched: %f" % peak)
	t.ok(me.linear_velocity.length() < 1.0, "owner was not touched: %f" % me.linear_velocity.length())
	await _cleanup(t, w)


func test_rocket_never_hits_its_owner(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var me: RcCar = w["cars"][0]
	_place(me, Vector3(0, 0, 0))
	await _frames(t, 30)
	var rocket := Rocket.new()
	(w["root"] as Node).add_child(rocket)
	rocket.global_position = me.global_position     # worst case: spawned inside its owner
	rocket.launch(me)
	var peak := await _peak_speed_over(t, me, 30)
	t.ok(peak < 1.0, "owner untouched: %f" % peak)
	await _cleanup(t, w)


func test_knock_back_pushes_a_car_away_from_the_blast(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	_place(car, Vector3(0, 0, 10))
	await _frames(t, 30)
	car.knock_back(Vector3(0, 0, 5))
	await _frames(t, 3)
	t.ok(car.linear_velocity.z > 3.0, "thrown away from the blast (+z): %f" % car.linear_velocity.z)
	await _cleanup(t, w)


func test_boxes_can_hand_out_rockets(t: T) -> void:
	var ids := {}
	for i in 100:
		ids[WeaponBox.roll_weapon().id] = true
	t.ok(ids.has("rocket"), "rocket is in the box pool")
	t.ok(ids.has("turbo"), "turbo still is too")


func test_shielded_car_survives_a_rocket_and_loses_the_shield(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var me: RcCar = w["cars"][0]
	var victim: RcCar = w["cars"][1]
	_place(me, Vector3(0, 0, 0))
	_place(victim, Vector3(0, 0, 40))
	await _frames(t, 30)
	victim.activate_shield(30.0)
	t.ok(victim.is_shielded(), "victim is shielded")
	_fire(me)
	var peak := await _peak_speed_over(t, victim, int(Rocket.MAX_RANGE / Rocket.SPEED * 60.0) + 30)
	t.eq(_rockets(w), 0, "rocket is gone")
	t.ok(not victim.is_shielded(), "the shield absorbed the rocket and vanished")
	t.ok(peak < 1.0, "shielded car was not knocked back: %f" % peak)
	await _cleanup(t, w)
