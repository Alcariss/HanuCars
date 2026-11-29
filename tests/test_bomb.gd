extends RefCounted
## Bomb weapon: flat floor, cars moved by direct velocity; observed through car state and the scene tree.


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


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func _bombs(w: Dictionary) -> Array:
	var out := []
	for c in (w["root"] as Node).get_children():
		if c is Bomb and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _drop(car: RcCar) -> void:
	car.give_weapon(BombWeapon.new())
	car.use_weapon()


## Lays a bomb with a car at z=50 and returns it.
func _laid_bomb(t: T, w: Dictionary) -> Bomb:
	var me: RcCar = w["cars"][0]
	me.global_position = Vector3(0, 1, 50)
	await _frames(t, 30)
	_drop(me)
	return _bombs(w)[0]


func test_dropped_bomb_stays_on_the_track_where_it_was_laid(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var me: RcCar = w["cars"][0]
	var bomb := await _laid_bomb(t, w)
	var laid := bomb.global_position
	t.ok(laid.z < me.global_position.z - 1.0, "laid behind the car: %f vs %f" % [laid.z, me.global_position.z])
	await _frames(t, 120)
	t.ok(bomb.global_position.distance_to(laid) < 0.01, "bomb did not move")
	t.eq(_bombs(w).size(), 1, "owner standing next to it did not set it off")
	await _cleanup(t, w)


func test_rival_hitting_the_bomb_fast_is_thrown_and_the_bomb_is_gone(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var rival: RcCar = w["cars"][1]
	var bomb := await _laid_bomb(t, w)
	# comes in slightly left of the bomb so the blast has a sideways component too
	rival.global_position = Vector3(-0.6, 1, bomb.global_position.z - 2.4)
	await _frames(t, 20)    # settle on the floor first
	rival.linear_velocity = Vector3(0, 0, 12.0)    # above 8 m/s
	var peak_up := 0.0
	var peak_side := 0.0
	for i in 60:
		await t.tree.physics_frame
		peak_up = maxf(peak_up, rival.linear_velocity.y)
		peak_side = maxf(peak_side, absf(rival.linear_velocity.x))
	t.ok(peak_up > 1.5, "rival was thrown up: %f" % peak_up)
	t.ok(peak_side > 1.0, "and sideways: %f" % peak_side)
	t.eq(_bombs(w).size(), 0, "bomb vanished after the blast")
	await _cleanup(t, w)


func test_rival_off_to_the_side_does_not_set_the_bomb_off(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var rival: RcCar = w["cars"][1]
	var bomb := await _laid_bomb(t, w)
	rival.global_position = bomb.global_position + Vector3(Bomb.HIT_RADIUS + 3.0, 0.5, 0)
	await _frames(t, 60)
	t.eq(_bombs(w).size(), 1, "bomb still armed")
	t.ok(rival.linear_velocity.length() < 1.0, "rival untouched: %f" % rival.linear_velocity.length())
	await _cleanup(t, w)


func test_owner_driving_over_its_own_bomb_is_not_hit(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var me: RcCar = w["cars"][0]
	var bomb := await _laid_bomb(t, w)
	me.global_position = bomb.global_position + Vector3(0, 1, 2.4)
	me.linear_velocity = Vector3(0, 0, -12.0)
	await _frames(t, 8)     # let the teleport settle before measuring
	var peak_up := 0.0
	for i in 60:
		await t.tree.physics_frame
		peak_up = maxf(peak_up, me.linear_velocity.y)
	t.ok(peak_up < 2.0, "owner not thrown: %f" % peak_up)
	t.eq(_bombs(w).size(), 1, "bomb still lies there")
	await _cleanup(t, w)


func test_boxes_can_hand_out_bombs(t: T) -> void:
	var ids := {}
	for i in 300:
		ids[WeaponBox.roll_weapon().id] = true
	t.ok(ids.has("bomb"), "bomb is in the box pool")
	t.ok(ids.has("rocket") and ids.has("turbo"), "others still are too")


func test_shielded_car_survives_a_bomb_and_loses_the_shield(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var victim: RcCar = w["cars"][1]
	var bomb := await _laid_bomb(t, w)
	victim.global_position = Vector3(0, 1, bomb.global_position.z - 2.4)
	await _frames(t, 20)
	victim.activate_shield(30.0)
	victim.linear_velocity = Vector3(0, 0, 12.0)
	var peak_up := 0.0
	for i in 60:
		await t.tree.physics_frame
		peak_up = maxf(peak_up, victim.linear_velocity.y)
	t.eq(_bombs(w).size(), 0, "bomb is gone")
	t.ok(not victim.is_shielded(), "the shield absorbed the bomb and vanished")
	t.ok(peak_up < 2.0, "shielded car was not thrown: %f" % peak_up)
	await _cleanup(t, w)
