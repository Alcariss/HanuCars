extends RefCounted
## Shield weapon: flat floor, one or two cars; observed through public car state (is_shielded, velocity, held weapon, HUD text).

const HIT := Vector3(0, 0, 10)   # stand-in for a bomb/rocket impulse


func _world(t: T, cars: int = 1) -> Dictionary:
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
		list[i].global_position = Vector3(0, 0.5, i * 2.5)
	return {"root": root, "cars": list}


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func test_shield_weapon_activates_the_shield(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	t.ok(not car.is_shielded(), "no shield at the start")
	car.give_weapon(ShieldWeapon.new())
	t.ok(not car.is_shielded(), "holding the weapon is not yet a shield")
	car.use_weapon()
	t.ok(car.is_shielded(), "using it raises the shield")
	await _cleanup(t, w)


func test_a_hit_on_a_shielded_car_is_absorbed_and_the_shield_pops(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	await _frames(t, 30)
	t.ok(not car.apply_hit(HIT), "an unshielded car takes the hit")
	await _frames(t, 2)
	t.ok(car.linear_velocity.z > 5.0, "unshielded car is thrown: vz=%f" % car.linear_velocity.z)
	await _frames(t, 120)
	car.linear_velocity = Vector3.ZERO
	car.activate_shield(5.0)
	var z0 := car.global_position.z
	var v0 := car.linear_velocity.length()
	t.ok(car.apply_hit(HIT), "the shield absorbs the hit")
	await _frames(t, 30)
	t.ok(car.linear_velocity.length() <= v0 + 0.5, "shielded car is not thrown: v=%f" % car.linear_velocity.length())
	t.ok(absf(car.global_position.z - z0) < 0.5, "shielded car stays put: dz=%f" % (car.global_position.z - z0))
	t.ok(not car.is_shielded(), "the shield is gone after absorbing")
	t.ok(not car.apply_hit(HIT), "a second hit lands")
	await _cleanup(t, w)


func test_the_shield_expires_after_its_time(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	var seen: Array = []
	car.shield_changed.connect(func(on: bool) -> void: seen.append(on))
	t.ok(ShieldWeapon.DURATION >= 3.0 and ShieldWeapon.DURATION <= 8.0, "a few seconds: %f" % ShieldWeapon.DURATION)
	car.activate_shield(1.0)
	await _frames(t, int(Engine.physics_ticks_per_second * 0.8))
	t.ok(car.is_shielded(), "still up before the time is over")
	await _frames(t, int(Engine.physics_ticks_per_second * 0.4))
	t.ok(not car.is_shielded(), "gone after its time")
	t.ok(not car.apply_hit(HIT), "vulnerable again")
	t.eq(seen, [true, false], "listeners told up then down")
	await _cleanup(t, w)


func test_a_shielded_car_hardly_moves_when_rammed_and_the_rammer_bounces(t: T) -> void:
	Engine.time_scale = 4.0
	var out := {}
	for shielded in [false, true]:
		var w := _world(t, 2)
		var a: RcCar = w["cars"][0]
		var b: RcCar = w["cars"][1]
		await _frames(t, 20)
		if shielded:
			b.activate_shield(30.0)
		var bz := b.global_position.z
		a.linear_velocity = Vector3(0, 0, 12.0)
		var min_a := 0.0
		for f in 90:
			await _frames(t, 1)
			min_a = minf(min_a, a.linear_velocity.z)
		out[shielded] = {"target_dz": b.global_position.z - bz, "rammer_min_vz": min_a}
		await _cleanup(t, w)
		Engine.time_scale = 4.0
	t.ok(out[false]["target_dz"] > 3.0, "control: unshielded target is shoved: %f" % out[false]["target_dz"])
	t.ok(out[true]["target_dz"] < out[false]["target_dz"] * 0.25, "shielded target barely moves: %f" % out[true]["target_dz"])
	t.ok(out[true]["rammer_min_vz"] < -1.0, "rammer is bounced back: %f" % out[true]["rammer_min_vz"])
	t.ok(out[false]["rammer_min_vz"] > out[true]["rammer_min_vz"], "bounce is stronger than against an open car")
	Engine.time_scale = 1.0


func test_hud_shows_the_shield_while_it_lasts(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	var hud := Hud.new()
	(w["root"] as Node).add_child(hud)
	hud.bind_weapon(car)
	t.eq(hud.shield_text, "", "no shield, nothing shown")
	car.activate_shield(5.0)
	t.eq(hud.shield_text, "SHIELD", "shield shown")
	car.apply_hit(HIT)
	t.eq(hud.shield_text, "", "gone with the shield")
	await _cleanup(t, w)


func test_boxes_can_hand_out_a_shield(t: T) -> void:
	var ids := {}
	for i in 200:
		ids[WeaponBox.roll_weapon().id] = true
	t.ok(ids.has("shield"), "shield is in the pool")
	t.ok(ids.has("turbo"), "turbo still is")


func test_a_car_keeps_its_weight_class_after_the_shield_ends_or_pops(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	car.setup("car4")
	var base := car.mass
	t.ok(base > 1.1, "control: car4 is heavier than the default 1.0: %f" % base)
	car.activate_shield(0.3)
	t.ok(car.mass > base * 2.0, "control: the shield makes it heavier: %f" % car.mass)
	await _frames(t, int(Engine.physics_ticks_per_second * 0.6))
	t.ok(not car.is_shielded(), "shield expired")
	t.near(car.mass, base, 0.0001, "mass back to the car's own after expiry")
	car.activate_shield(5.0)
	car.apply_hit(HIT)
	t.near(car.mass, base, 0.0001, "mass back to the car's own after the shield popped")
	await _cleanup(t, w)
