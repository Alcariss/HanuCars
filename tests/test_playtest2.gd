extends RefCounted
## Playtest 2 findings: visible blast, visible shield bubble, balls that keep hitting, RC-like drive numbers.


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
		list[i].global_position = Vector3(i * 20.0, 1.0, 50.0)
	return {"root": root, "cars": list}


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func _count(root: Node, cls: String) -> int:
	var n := 0
	for c in root.get_children():
		if c.get_class() == cls or (c.get_script() != null and c.get_script().get_global_name() == cls):
			n += 1
	return n


func test_bomb_blast_leaves_a_visible_explosion(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var me: RcCar = w["cars"][0]
	var rival: RcCar = w["cars"][1]
	await _frames(t, 30)
	me.give_weapon(BombWeapon.new())
	me.use_weapon()
	var bomb: Node3D
	for c in (w["root"] as Node).get_children():
		if c is Bomb:
			bomb = c
	t.eq(_count(w["root"], "Explosion"), 0, "no explosion before anything is hit")
	rival.global_position = bomb.global_position + Vector3(0, 0.5, 0.5)
	await _frames(t, 10)
	t.eq(_count(w["root"], "Explosion"), 1, "one explosion where the bomb went off")
	await _cleanup(t, w)


func test_rocket_hit_leaves_a_visible_explosion(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 2)
	var me: RcCar = w["cars"][0]
	var rival: RcCar = w["cars"][1]
	await _frames(t, 30)
	rival.global_position = me.global_position + Vector3(0, 0, 12)
	await _frames(t, 10)
	me.give_weapon(RocketWeapon.new())
	me.use_weapon()
	var seen := 0
	for i in 90:
		await t.tree.physics_frame
		seen = maxi(seen, _count(w["root"], "Explosion"))
	t.eq(seen, 1, "rocket hit shows an explosion")
	await _cleanup(t, w)


func test_shield_shows_a_bubble_only_while_it_is_up(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	var bubble := car.get_node_or_null("ShieldBubble") as Node3D
	t.ok(bubble != null, "car has a ShieldBubble node")
	if bubble != null:
		t.ok(not bubble.visible, "hidden without a shield")
		car.activate_shield(3.0)
		t.ok(bubble.visible, "visible while shielded")
		car.apply_hit(Vector3(0, 0, 5))
		t.ok(not bubble.visible, "hidden again once the shield popped")
	await _cleanup(t, w)


func test_ball_keeps_hitting_a_car_that_stands_in_its_way(t: T) -> void:
	# A shield absorbs one hit; the ball must not then pass through the car as if it were not there.
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	car.global_position = Vector3(0, 1.0, 50.0)
	await _frames(t, 30)
	var ob := MovingObstacle.new()
	(w["root"] as Node).add_child(ob)
	ob.setup(Vector3(-8, 1.2, 50.0), Vector3.RIGHT, 8.0, 4.0, 0.0)
	car.activate_shield(30.0)
	var start := car.global_position
	var farthest := 0.0
	var peak_speed := 0.0
	for i in 480:
		await t.tree.physics_frame
		farthest = maxf(farthest, car.global_position.distance_to(start))
		peak_speed = maxf(peak_speed, car.linear_velocity.length())
	t.ok(car.is_shielded() == false, "the first touch popped the shield")
	t.ok(peak_speed > 3.0, "and the ball still pushed the car afterwards: peak %f m/s" % peak_speed)
	await _cleanup(t, w)


func test_rc_car_accelerates_hard(t: T) -> void:
	# integrate the pure engine rule: an RC car gets to 10 m/s inside a second and a half
	var v := 0.0
	var time := 0.0
	while v < 10.0 and time < 5.0:
		v += DriveModel.engine_force(1.0, v) * (1.0 / 120.0)
		time += 1.0 / 120.0
	t.ok(time < 1.5, "0 to 10 m/s in %f s" % time)


func test_rc_car_still_steers_sharply_at_speed(t: T) -> void:
	var full := absf(DriveModel.steer_angle(1.0, 0.0))
	var fast := absf(DriveModel.steer_angle(1.0, DriveModel.MAX_SPEED))
	t.ok(fast >= 0.5 * full, "steering at top speed keeps at least half the lock: %f of %f" % [fast, full])


func test_car_leans_into_a_turn(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	car.linear_velocity = car.forward() * 10.0
	car.set_input(1.0, 1.0, false)
	var roll := 0.0
	for i in 60:
		await t.tree.process_frame
		var up := car.model_root().global_transform.basis.y
		roll = maxf(roll, absf(up.dot(car.forward().cross(Vector3.UP))))
	t.ok(roll > 0.03, "body rolled while cornering at speed: %f" % roll)
	await _cleanup(t, w)


func test_blast_throws_a_car_well_into_the_air(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 40)
	var floor_y := car.global_position.y
	car.knock_back(car.global_position + Vector3(0, 0, -1))
	var peak := 0.0
	for i in 150:
		await t.tree.physics_frame
		peak = maxf(peak, car.global_position.y - floor_y)
	t.ok(peak > 1.5, "blast launched the car %f m up" % peak)
	await _cleanup(t, w)


func test_reset_puts_the_car_on_the_road_facing_along_it(t: T) -> void:
	var room := LivingRoomTrack.new()
	t.tree.root.add_child(room)
	var track := room.track
	var seg: Array = track.segments[3]
	var a: Vector3 = seg[0]
	var b: Vector3 = seg[1]
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP)
	var mid := a.lerp(b, 0.5)
	var spot := TrackBuilder.nearest_road_transform(track, mid + side * 2.5 + Vector3.UP * 3.0)
	var d := spot.origin - mid
	d.y = 0.0
	t.ok(d.length() < 0.5, "put back on the centre line, %f m off" % d.length())
	t.ok(spot.basis.z.dot(along) > 0.99, "facing the way the road runs")
	t.ok(spot.origin.y > mid.y, "dropped from slightly above the road")
	room.queue_free()
	await t.tree.process_frame


func test_rocket_has_a_body_nose_fins_and_a_flame(t: T) -> void:
	var r := Rocket.new()
	t.tree.root.add_child(r)
	for n in ["Body", "Nose", "Flame", "Trail"]:
		t.ok(r.find_child(n, true, false) != null, "rocket has a %s" % n)
	var fins := 0
	for c in r.find_children("Fin*", "MeshInstance3D", true, false):
		fins += 1
	t.ok(fins >= 3, "at least three fins: %d" % fins)
	r.queue_free()
	await t.tree.process_frame


func test_rocket_flame_sits_behind_the_nose(t: T) -> void:
	var r := Rocket.new()
	t.tree.root.add_child(r)
	var nose := r.find_child("Nose", true, false) as Node3D
	var flame := r.find_child("Flame", true, false) as Node3D
	t.ok(flame.position.z > nose.position.z + 0.3, "flame at +z (tail), nose at -z (heading): %f vs %f" % [flame.position.z, nose.position.z])
	r.queue_free()
	await t.tree.process_frame


func test_bomb_is_a_ball_with_a_burning_fuse(t: T) -> void:
	var b := Bomb.new()
	t.tree.root.add_child(b)
	for n in ["Ball", "Fuse", "Spark"]:
		t.ok(b.find_child(n, true, false) != null, "bomb has a %s" % n)
	var ball := b.find_child("Ball", true, false) as MeshInstance3D
	t.ok(ball.mesh is SphereMesh, "ball is a sphere")
	var spark := b.find_child("Spark", true, false) as Node3D
	t.ok(spark.position.y > (ball.mesh as SphereMesh).radius, "spark sits above the ball: %f" % spark.position.y)
	b.queue_free()
	await t.tree.process_frame
