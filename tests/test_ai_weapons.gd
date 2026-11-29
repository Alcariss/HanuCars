extends RefCounted
## Computer cars and weapons: the position-weighted box roll, the per-weapon use rules (pure logic)
## and whole races with computer cars only (headless physics, observed through car state and signals).

var _finished: Array = []
var _over := false
var _used: Array = []          # player index of every weapon use seen
var _got: Array = []           # player index of every pickup seen


func _race(t: T, n_cars: int, laps: int) -> Dictionary:
	Engine.time_scale = 6.0
	_finished.clear()
	_used.clear()
	_got.clear()
	_over = false
	var room := LivingRoomTrack.new()
	t.tree.root.add_child(room)
	var cars: Array[RcCar] = []
	var ids: Array[int] = []
	for i in n_cars:
		var c := RcCar.new()
		room.add_child(c)
		c.setup(CarCatalog.IDS[i % CarCatalog.IDS.size()])
		c.weapon_changed.connect(func(w: Weapon) -> void:
			if w == null:
				_used.append(i)
			else:
				_got.append(i))
		cars.append(c)
		ids.append(i)
	var race := RaceController.new()
	race.track = room.track
	race.countdown_seconds = 0.4
	race.laps = laps
	race.ai_players = ids
	room.add_child(race)
	race.player_finished.connect(func(p, place, _total): _finished.append([p, place]))
	race.race_over.connect(func(): _over = true)
	return {"room": room, "cars": cars, "race": race}


func _teardown(t: T, ctx: Dictionary) -> void:
	Engine.time_scale = 1.0
	(ctx["room"] as Node).queue_free()
	await t.tree.process_frame


func _run_until_over(t: T, ctx: Dictionary) -> int:
	ctx["race"].start(ctx["cars"])
	var guard := 0
	while not _over and guard < 120 * 90:
		await t.tree.physics_frame
		guard += 1
	return guard


# --- position-weighted roll (data, not branches) ---

func _share(weights: Dictionary, id: String) -> float:
	var total := 0.0
	for k in weights:
		total += weights[k]
	return weights[id] / total


func test_trailing_cars_get_strong_weapons_more_often_than_leaders(t: T) -> void:
	var leader := WeaponBox.weights_for(0.0)
	var last := WeaponBox.weights_for(1.0)
	t.ok(_share(last, "rocket") > _share(leader, "rocket"), "last place is more likely to get a rocket")
	t.ok(_share(last, "shield") < _share(leader, "shield"), "leader is more likely to get a shield")
	for id in leader:
		t.ok(leader[id] > 0.0 and last[id] > 0.0, "%s can still drop for everyone" % id)


func test_every_weapon_in_the_pool_has_weights_and_a_matching_id(t: T) -> void:
	var w := WeaponBox.weights_for(0.5)
	for id in ["turbo", "rocket", "shield", "bomb"]:
		t.ok(w.has(id), "%s is weighted" % id)
	for id in w:
		t.eq(WeaponBox.make_weapon(id).id, id, "factory builds %s" % id)


func test_roll_follows_the_weights(t: T) -> void:
	# sweeping the dice over 0..1 reproduces the weights: rockets are rolled more often for last place
	var rockets_last := 0
	var rockets_lead := 0
	for i in 200:
		var dice := (i + 0.5) / 200.0
		if WeaponBox.pick_id(1.0, dice) == "rocket":
			rockets_last += 1
		if WeaponBox.pick_id(0.0, dice) == "rocket":
			rockets_lead += 1
	t.ok(rockets_last > rockets_lead, "rocket rolled %d times for last vs %d for leader" % [rockets_last, rockets_lead])


func test_race_tells_each_car_how_far_back_it_is(t: T) -> void:
	var ctx := _race(t, 3, 1)
	var race: RaceController = ctx["race"]
	race.start(ctx["cars"])
	for i in 60:
		await t.tree.physics_frame
	var cars: Array[RcCar] = ctx["cars"]
	var seen: Array[float] = []
	for c in cars:
		seen.append(c.place_fraction)
	t.ok(seen.min() == 0.0 and seen.max() == 1.0, "leader 0.0, last 1.0: %s" % str(seen))
	for i in cars.size():
		t.eq(cars[i].place_fraction, (race.place_of(i) - 1) / 2.0, "car %d matches its live place" % i)
	await _teardown(t, ctx)


# --- per-weapon rules (pure) ---

func _s(ahead := INF, behind := INF, straight := false, armed_behind := false) -> Dictionary:
	return {"ahead": ahead, "behind": behind, "straight": straight, "armed_behind": armed_behind}


func test_turbo_is_used_on_a_straight_with_space_ahead(t: T) -> void:
	t.ok(AiWeaponRules.wants_to_use("turbo", _s(INF, INF, true)), "straight and clear")
	t.ok(not AiWeaponRules.wants_to_use("turbo", _s(INF, INF, false)), "not in a bend")
	t.ok(not AiWeaponRules.wants_to_use("turbo", _s(6.0, INF, true)), "not right behind another car")


func test_rocket_is_used_when_a_car_is_ahead_within_range(t: T) -> void:
	t.ok(AiWeaponRules.wants_to_use("rocket", _s(25.0)), "target in range")
	t.ok(not AiWeaponRules.wants_to_use("rocket", _s(INF)), "nobody ahead")
	t.ok(not AiWeaponRules.wants_to_use("rocket", _s(Rocket.MAX_RANGE + 20.0)), "too far")


func test_shield_is_used_when_someone_is_close_behind_or_armed_behind(t: T) -> void:
	t.ok(AiWeaponRules.wants_to_use("shield", _s(INF, 6.0)), "opponent close behind")
	t.ok(AiWeaponRules.wants_to_use("shield", _s(INF, 30.0, false, true)), "armed opponent behind")
	t.ok(not AiWeaponRules.wants_to_use("shield", _s(INF, 30.0)), "harmless distance")
	t.ok(not AiWeaponRules.wants_to_use("shield", _s()), "alone")


func test_bomb_is_used_when_a_car_is_close_behind(t: T) -> void:
	t.ok(AiWeaponRules.wants_to_use("bomb", _s(INF, 8.0)), "opponent close behind")
	t.ok(not AiWeaponRules.wants_to_use("bomb", _s(INF, 40.0)), "opponent far behind")
	t.ok(not AiWeaponRules.wants_to_use("bomb", _s(10.0, INF)), "only cars ahead")


func test_unknown_weapon_is_never_used_by_the_rules(t: T) -> void:
	t.ok(not AiWeaponRules.wants_to_use("nonsense", _s(10.0, 3.0, true, true)), "no rule, no use")


func test_situation_reads_nearest_cars_in_front_and_behind(t: T) -> void:
	var root := Node3D.new()
	t.tree.root.add_child(root)
	var cars: Array[RcCar] = []
	for z in [0.0, 12.0, -7.0, 40.0]:
		var c := RcCar.new()
		root.add_child(c)
		c.global_position = Vector3(0, 0, z)    # heading 0 = facing +z
		cars.append(c)
	var s := AiWeaponRules.situation(cars[0], cars, false)
	t.near(s["ahead"], 12.0, 0.01, "nearest ahead")
	t.near(s["behind"], 7.0, 0.01, "nearest behind")
	cars[2].give_weapon(RocketWeapon.new())
	t.ok(AiWeaponRules.situation(cars[0], cars, false)["armed_behind"], "rocket held behind is seen")
	root.queue_free()
	await t.tree.process_frame


# --- whole races ---

func test_a_computer_car_picks_up_and_uses_a_weapon_within_one_lap(t: T) -> void:
	var ctx := _race(t, 4, 1)
	var guard := await _run_until_over(t, ctx)
	t.ok(_over, "race finished (after %d frames)" % guard)
	t.ok(_got.size() > 0, "someone picked up a weapon")
	t.ok(_used.size() > 0, "and used one: got %s, used %s" % [str(_got), str(_used)])
	await _teardown(t, ctx)


func test_computer_car_without_a_weapon_uses_nothing_even_when_last(t: T) -> void:
	var ctx := _race(t, 1, 1)
	var room: LivingRoomTrack = ctx["room"]
	for c in room.track.get_children():
		if c is WeaponBox:
			c.free()                             # no pickups: nobody can ever hold anything
	var cars: Array[RcCar] = ctx["cars"]
	var enemy := RcCar.new()                     # a rival parked just ahead of the grid slot
	room.add_child(enemy)
	ctx["race"].start(cars)
	enemy.global_position = cars[0].global_position + cars[0].forward() * 20.0 + Vector3.UP
	enemy.lock()
	var rockets := 0
	for i in 240:
		await t.tree.physics_frame
		for c in room.get_children():
			if c is Rocket:
				rockets += 1
	t.eq(rockets, 0, "no rocket without a weapon")
	t.eq(_used.size(), 0, "no weapon use")
	t.ok(cars[0].held_weapon == null and not cars[0].is_shielded(), "hand empty, no shield")
	await _teardown(t, ctx)


func test_armed_race_without_humans_still_ends_with_every_car_finished(t: T) -> void:
	var ctx := _race(t, 4, 2)
	var guard := await _run_until_over(t, ctx)
	t.ok(_over, "race_over announced (after %d frames)" % guard)
	t.eq(_finished.size(), 4, "all four finished: %s" % str(_finished))
	t.ok(_used.size() > 0, "and weapons were really in play")
	await _teardown(t, ctx)
