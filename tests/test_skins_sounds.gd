extends RefCounted
## Ball skins and 8-bit sounds.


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
		list[i].global_position = Vector3(i * 10.0, 1.0, 50.0)
	return {"root": root, "cars": list}


func _frames(t: T, n: int) -> void:
	for i in n:
		await t.tree.physics_frame


func _cleanup(t: T, w: Dictionary) -> void:
	Engine.time_scale = 1.0
	(w["root"] as Node).queue_free()
	await t.tree.process_frame


func _sum(tex: Texture2D) -> int:
	var img := tex.get_image()
	var n := 0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			n += int(c.r * 255) * 3 + int(c.g * 255) * 5 + int(c.b * 255) * 7
	return n


func test_basketball_and_bowling_ball_skins_differ_and_are_cached(t: T) -> void:
	var a := BallSkins.texture("basketball")
	var b := BallSkins.texture("bowling")
	t.ok(a != null and b != null, "both skins exist")
	t.ok(a == BallSkins.texture("basketball"), "cached")
	t.ok(_sum(a) != _sum(b), "they look different")
	var img := a.get_image()
	var c := img.get_pixel(img.get_width() / 8, img.get_height() / 4)
	t.ok(c.r > 0.6 and c.g > 0.25 and c.g < 0.6 and c.b < 0.3, "basketball is orange: %s" % str(c))
	var img2 := b.get_image()
	var d := img2.get_pixel(img2.get_width() * 5 / 8, img2.get_height() * 3 / 4)
	t.ok(d.b > d.r and d.v < 0.6, "bowling ball is dark blue: %s" % str(d))


func test_rolling_balls_wear_a_skin(t: T) -> void:
	var room := PlayroomTrack.new()
	t.tree.root.add_child(room)
	var kinds := {}
	for ob in room.obstacles:
		var mi := ob.get_node("Visual") as MeshInstance3D
		var tex := ((mi.mesh as SphereMesh).material as StandardMaterial3D).albedo_texture
		t.ok(tex != null, "ball has a texture")
		kinds[ob.skin] = true
	t.eq(kinds.size(), 2, "both a basketball and a bowling ball roll around")
	room.queue_free()
	await t.tree.process_frame


func test_chip_sounds_are_short_8bit_streams(t: T) -> void:
	for name in ["engine", "explosion", "rocket"]:
		var s := ChipSound.stream(name)
		t.ok(s != null, "%s stream exists" % name)
		if s == null:
			continue
		t.eq(s.format, AudioStreamWAV.FORMAT_8_BITS, "%s is 8-bit" % name)
		t.ok(s.data.size() > 1000 and s.data.size() < 60000, "%s is short: %d bytes" % [name, s.data.size()])
		var lo := 255
		var hi := 0
		for v in s.data:
			lo = mini(lo, v)
			hi = maxi(hi, v)
		t.ok(hi - lo > 60, "%s is not silent" % name)
		t.eq(s.loop_mode == AudioStreamWAV.LOOP_FORWARD, name != "explosion", "%s loops only if it is a continuous sound" % name)
	t.ok(ChipSound.stream("engine") == ChipSound.stream("engine"), "streams are cached")


func test_engine_pitch_follows_speed(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	var engine := car.get_node_or_null("EngineSound") as AudioStreamPlayer3D
	t.ok(engine != null, "car has an EngineSound")
	if engine != null:
		await _frames(t, 40)
		await t.tree.process_frame
		var idle := engine.pitch_scale
		t.ok(engine.playing, "engine is running")
		car.linear_velocity = car.forward() * 12.0
		car.linear_velocity = car.forward() * 12.0
		for i in 40:
			await t.tree.process_frame
		t.ok(engine.pitch_scale > idle * 1.6, "revs rise with speed: %f -> %f" % [idle, engine.pitch_scale])
	await _cleanup(t, w)


func test_blast_makes_an_explosion_sound(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 20)
	Explosion.spawn(w["root"], car.global_position)
	var player: AudioStreamPlayer3D = null
	for c in (w["root"] as Node).get_children():
		if c is Explosion:
			player = c.get_node_or_null("Boom") as AudioStreamPlayer3D
	t.ok(player != null and player.playing, "the explosion plays a sound")
	await _cleanup(t, w)


func test_flying_rocket_hisses(t: T) -> void:
	var w := _world(t, 1)
	var car: RcCar = w["cars"][0]
	await _frames(t, 20)
	var r := Rocket.new()
	(w["root"] as Node).add_child(r)
	r.launch(car)
	var player := r.get_node_or_null("Whoosh") as AudioStreamPlayer3D
	t.ok(player != null and player.playing, "the rocket has a looping sound while it flies")
	await _cleanup(t, w)
