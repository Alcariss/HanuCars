extends RefCounted
## Blasts shoot bricks off the cars; the bricks stay on the track as solid obstacles.


func _world(t: T, cars: int, id := "car9") -> Dictionary:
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
		list[i].setup(id)
		list[i].global_position = Vector3(i * 6.0, 1.0, 50.0)
	return {"root": root, "cars": list}


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func _debris(w: Dictionary) -> Array:
	var out := []
	for c in (w["root"] as Node).get_children():
		if c is BrickDebris:
			out.append(c)
	return out


func test_every_car_model_is_made_of_several_bricks(t: T) -> void:
	for id in CarCatalog.IDS:
		var model := CarCatalog.instantiate(id)
		var n := 0
		for c in model.get_children():
			if c.name.begins_with("brick_"):
				n += 1
		t.ok(n >= 3, "%s has %d brick nodes" % [id, n])
		model.free()


func test_a_blast_shoots_bricks_off_and_they_stay_as_solid_debris(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	var before := car.bricks_left()
	t.ok(before >= 3, "car9 has bricks to lose: %d" % before)
	car.knock_back(car.global_position + Vector3(0, 0, -1))
	t.eq(car.bricks_left(), before - RcCar.BRICKS_PER_BLAST, "the blast took its share of bricks")
	t.eq(_debris(w).size(), RcCar.BRICKS_PER_BLAST, "as many loose bricks lie in the world")
	await _frames(t, 600)
	t.eq(_debris(w).size(), RcCar.BRICKS_PER_BLAST, "they are still there ten seconds later")
	for d in _debris(w):
		t.ok((d as BrickDebris).global_position.y > -0.5 and (d as BrickDebris).global_position.y < 3.0, "debris rests on the floor: %f" % (d as BrickDebris).global_position.y)
		t.ok((d as BrickDebris).get_node_or_null("Shape") is CollisionShape3D, "and has a collision shape")
	await _cleanup(t, w)


func test_blast_takes_the_highest_bricks_first(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	var top_before := car.highest_brick_y()
	car.knock_back(car.global_position + Vector3(0, 0, -1))
	t.ok(car.highest_brick_y() < top_before - 0.01, "the roof went first: %f -> %f" % [top_before, car.highest_brick_y()])
	await _cleanup(t, w)


func test_shield_protects_the_bricks(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	var before := car.bricks_left()
	car.activate_shield(5.0)
	car.knock_back(car.global_position + Vector3(0, 0, -1))
	t.eq(car.bricks_left(), before, "no bricks lost behind the shield")
	t.eq(_debris(w).size(), 0, "no debris")
	await _cleanup(t, w)


func test_the_core_of_the_car_is_never_shot_off(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	for i in 12:
		car.knock_back(car.global_position + Vector3(0, 0, -1))
		await _frames(t, 5)
	t.eq(car.bricks_left(), 0, "everything that can come off came off")
	t.ok(car.model_root().get_child_count() > 0 and car.model_root().get_child(0).get_child_count() >= 5, "chassis and four wheels remain on the car")
	await _cleanup(t, w)


func test_rolling_ball_does_not_strip_bricks(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	var before := car.bricks_left()
	var ob := MovingObstacle.new()
	(w["root"] as Node).add_child(ob)
	ob.setup(car.global_position + Vector3(0, 0.2, 0), Vector3.RIGHT, 0.01, 4.0, 0.0)
	await _frames(t, 30)
	t.eq(car.bricks_left(), before, "the ball only bumps the car")
	await _cleanup(t, w)


func _drive_progress(t: T, car: RcCar, from: Vector3, frames: int) -> Dictionary:
	car.reset_to(Transform3D(Basis.IDENTITY, from))
	await _frames(t, 30)
	var start := car.global_position
	car.set_input(1.0, 0.0, false)
	await _frames(t, frames)
	car.set_input(0.0, 0.0, false)
	return {"forward": car.global_position.z - start.z, "side": absf(car.global_position.x - start.x)}


func test_a_car_cannot_drive_straight_through_debris(t: T) -> void:
	seed(7)
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var victim: RcCar = w["cars"][0]
	var driver: RcCar = w["cars"][1]
	await _frames(t, 40)
	victim.knock_back(victim.global_position + Vector3(0, 0, -1))
	await _frames(t, 400)
	victim.global_position = Vector3(-50, 5, 50)     # out of the way
	var d: BrickDebris = _debris(w)[0]
	var at := d.global_position
	var free = await _drive_progress(t, driver, Vector3(at.x + 12.0, 0.6, at.z - 8.0), 150)
	var blocked = await _drive_progress(t, driver, Vector3(at.x, 0.6, at.z - 8.0), 150)
	t.ok(free["forward"] > 6.0, "control: a clear lane is driven freely (%f m)" % free["forward"])
	t.ok(blocked["forward"] < free["forward"] - 2.0 or blocked["side"] > 0.8, "debris held up or deflected the car: %f m ahead vs %f free, %f sideways" % [blocked["forward"], free["forward"], blocked["side"]])
	await _cleanup(t, w)


func test_every_weapon_has_its_own_icon(t: T) -> void:
	var seen := {}
	for id in WeaponBox.pool():
		var tex := WeaponIcons.texture(id)
		t.ok(tex != null, "%s has an icon" % id)
		if tex == null:
			continue
		var img := tex.get_image()
		var opaque := 0
		var sum := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.5:
					opaque += 1
					sum += int(c.r * 255) * 3 + int(c.g * 255) * 5 + int(c.b * 255) * 7
		t.ok(opaque > 400, "%s icon is actually drawn: %d opaque pixels" % [id, opaque])
		t.ok(not seen.has(sum), "%s looks different from the others" % id)
		seen[sum] = true
	t.ok(WeaponIcons.texture("turbo") == WeaponIcons.texture("turbo"), "icons are cached")


func test_box_shows_the_icon_of_the_weapon_it_hands_out(t: T) -> void:
	var w := _world(t, 1)
	var box := WeaponBox.new()
	(w["root"] as Node).add_child(box)
	box.global_position = Vector3(40, 0.6, 50)
	var icon := box.get_node_or_null("Icon") as Sprite3D
	t.ok(icon != null, "box has an Icon sprite")
	t.ok(box.contents != null, "box already knows what is inside")
	if icon != null and box.contents != null:
		t.ok(icon.texture == WeaponIcons.texture(box.contents.id), "the icon is the one of '%s'" % box.contents.id)
		t.ok(icon.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "it always faces the camera")
		var promised := box.contents.id
		var car: RcCar = w["cars"][0]
		car.global_position = box.global_position + Vector3(0, 0.2, 0)
		await _frames(t, 20)
		t.ok(car.held_weapon != null and car.held_weapon.id == promised, "the car got exactly what the icon showed")
		t.ok(not icon.visible, "no icon on the empty box")
	await _cleanup(t, w)


func test_every_piece_of_debris_is_an_obstacle_not_a_speed_bump(t: T) -> void:
	seed(11)
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	for i in 4:
		car.knock_back(car.global_position + Vector3(0, 0, -1))
	for d in _debris(w):
		var sz: Vector3 = ((d as BrickDebris).get_node("Shape") as CollisionShape3D).shape.size
		t.ok(sz.y >= BrickDebris.MIN_HEIGHT - 0.001, "collision box %f m tall is higher than a rolling car can climb" % sz.y)
	await _cleanup(t, w)


func test_turbo_leaves_a_line_of_fire_behind_the_car(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	var fire := car.get_node_or_null("BoostFire") as CPUParticles3D
	t.ok(fire != null, "car has a BoostFire emitter")
	if fire != null:
		t.ok(not fire.emitting, "cold without turbo")
		t.ok(not fire.local_coords, "particles stay where they were emitted: a line, not a halo")
		car.give_weapon(TurboWeapon.new())
		car.use_weapon()
		await _frames(t, 5)
		t.ok(fire.emitting, "burning while the turbo runs")
		await _frames(t, 600)
		t.ok(not fire.emitting, "out when the turbo is over")
	await _cleanup(t, w)
