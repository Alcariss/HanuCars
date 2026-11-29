extends RefCounted
## Weapon boxes and the first weapon (turbo): flat floor, one or two cars, boxes placed on the way.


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
		list[i].global_position = Vector3(i * 20.0, 1.0, 0.0)
	return {"root": root, "cars": list}


func _box_at(world: Dictionary, z: float, respawn: float = 0.5) -> WeaponBox:
	var b := WeaponBox.new()
	b.respawn_seconds = respawn
	(world["root"] as Node3D).add_child(b)
	b.global_position = Vector3(0, 0.6, z)
	return b


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func _drive_until_speed(t: T, car: RcCar, speed: float, max_frames: int = 900) -> void:
	car.set_input(1.0, 0.0, false)
	var n := 0
	while car.speed() < speed and n < max_frames:
		await t.tree.physics_frame
		n += 1


func test_driving_over_a_box_gives_a_weapon_and_the_box_respawns(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	var box := _box_at(w, 12.0, 0.5)
	await _frames(t, 20)
	t.ok(box.is_active(), "box is there before the car arrives")
	t.ok(car.held_weapon == null, "car starts empty-handed")
	car.set_input(1.0, 0.0, false)
	var n := 0
	while car.held_weapon == null and n < 600:
		await t.tree.physics_frame
		n += 1
	t.ok(car.held_weapon != null, "car got a weapon from the box")
	t.ok(car.held_weapon != null and car.held_weapon.id in ["turbo", "rocket", "shield", "bomb"], "box hands out a known weapon")
	t.ok(not box.is_active(), "picked box disappears")
	var respawn_frames := 0
	while not box.is_active() and respawn_frames < 600:
		await t.tree.physics_frame
		respawn_frames += 1
	t.ok(box.is_active(), "box comes back after its delay")
	t.ok(respawn_frames > 5, "not instantly: %d frames" % respawn_frames)
	await _cleanup(t, w)


func test_a_car_holding_a_weapon_does_not_take_another(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	var held := TurboWeapon.new()
	t.ok(car.give_weapon(held), "empty hands accept a weapon")
	var box := _box_at(w, 12.0, 0.5)
	car.set_input(1.0, 0.0, false)
	await _frames(t, 240)
	t.ok(car.global_position.z > 14.0, "car actually drove over the box: z=%f" % car.global_position.z)
	t.ok(car.held_weapon == held, "held weapon was not overwritten")
	t.ok(box.is_active(), "an unused box stays on the track")
	t.ok(not car.give_weapon(TurboWeapon.new()), "give_weapon refuses while holding one")
	await _cleanup(t, w)


func test_turbo_lifts_the_speed_cap_for_a_limited_time(t: T) -> void:
	Engine.time_scale = 4.0
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	await _drive_until_speed(t, car, DriveModel.MAX_SPEED * 0.97)
	await _frames(t, 30)
	t.ok(car.speed() <= DriveModel.MAX_SPEED * 1.05, "cruising at the normal cap: %f" % car.speed())
	car.give_weapon(TurboWeapon.new())
	car.use_weapon()
	var peak := 0.0
	for k in 60:
		await _frames(t, 1)
		peak = maxf(peak, car.speed())
	t.ok(peak > DriveModel.MAX_SPEED * 1.15, "turbo exceeds the normal cap: peak %f" % peak)
	await _frames(t, int(TurboWeapon.DURATION * 60.0) + 240)
	t.ok(car.speed() <= DriveModel.MAX_SPEED * 1.05, "back under the normal cap after the turbo: %f" % car.speed())
	t.ok(car.speed() > DriveModel.MAX_SPEED * 0.8, "still driving: %f" % car.speed())
	await _cleanup(t, w)


func test_using_a_weapon_empties_the_hand_and_tells_listeners(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	var seen: Array = []
	car.weapon_changed.connect(func(weapon: Weapon) -> void: seen.append(weapon))
	t.ok(car.give_weapon(TurboWeapon.new()), "given")
	car.use_weapon()
	t.ok(car.held_weapon == null, "hand is empty after use")
	t.eq(seen.size(), 2, "one signal for pickup, one for use")
	t.ok(seen.size() == 2 and seen[0] != null and seen[1] == null, "pickup then empty")
	car.use_weapon()
	t.eq(seen.size(), 2, "using an empty hand does nothing")
	await _cleanup(t, w)


func test_hud_shows_the_held_weapon_and_clears_it_after_use(t: T) -> void:
	var w := _world(t)
	var car: RcCar = w["cars"][0]
	var hud := Hud.new()
	(w["root"] as Node).add_child(hud)
	hud.bind_weapon(car)
	t.eq(hud.weapon_text, "", "nothing held, nothing shown")
	car.give_weapon(TurboWeapon.new())
	t.eq(hud.weapon_text, "TURBO", "held weapon is named")
	car.use_weapon()
	t.eq(hud.weapon_text, "", "cleared after use")
	await _cleanup(t, w)


func test_each_player_has_a_weapon_button(t: T) -> void:
	InputSetup.install()
	for p in ["p1_weapon", "p2_weapon"]:
		t.ok(InputMap.has_action(p), "%s exists" % p)
		t.ok(not InputMap.action_get_events(p).is_empty(), "%s is bound" % p)
	t.ok(InputMap.action_get_events("p1_weapon")[0].physical_keycode != InputMap.action_get_events("p2_weapon")[0].physical_keycode, "different keys")


func test_one_button_uses_only_its_own_players_weapon(t: T) -> void:
	Engine.time_scale = 6.0
	var main: Main = load("res://scenes/main.tscn").instantiate()
	main.race_countdown = 0.2
	t.tree.root.add_child(main)
	await t.tree.create_timer(0.4).timeout
	main.cars[0].give_weapon(TurboWeapon.new())
	main.cars[1].give_weapon(TurboWeapon.new())
	Input.action_press("p1_weapon")
	await _frames(t, 3)
	Input.action_release("p1_weapon")
	t.ok(main.cars[0].held_weapon == null, "player 1 used the weapon")
	t.ok(main.cars[1].held_weapon != null, "player 2 still holds theirs")
	Input.action_press("p2_weapon")
	await _frames(t, 3)
	Input.action_release("p2_weapon")
	t.ok(main.cars[1].held_weapon == null, "player 2 used theirs")
	main.queue_free()
	Engine.time_scale = 1.0
	await t.tree.process_frame


func test_boxes_are_placed_from_track_data(t: T) -> void:
	var track := TrackBuilder.build(LivingRoomTrack.waypoints(), LivingRoomTrack.ROAD_WIDTH)
	t.ok(track.weapon_spots.size() >= 4, "track data lists box spots: %d" % track.weapon_spots.size())
	for p in track.weapon_spots:
		var best := INF
		for seg in track.segments:
			var q := Geometry3D.get_closest_point_to_segment(p, seg[0], seg[1])
			best = minf(best, Vector2(p.x, p.z).distance_to(Vector2(q.x, q.z)))
		t.ok(best < track.width * 0.5, "spot %s lies on the road" % str(p))
	WeaponBox.spawn_all(track)
	var count := 0
	for c in track.get_children():
		if c is WeaponBox:
			count += 1
	t.eq(count, track.weapon_spots.size(), "one box per spot")
	track.queue_free()
	await t.tree.process_frame
