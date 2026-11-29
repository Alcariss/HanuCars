extends RefCounted

const SQUARE: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, 40), Vector3(-40, 0, 40), Vector3(-40, 0, 0)]


func test_format_time(t: T) -> void:
	t.eq(Hud.format_time(0.0), "0:00.00", "zero")
	t.eq(Hud.format_time(83.456), "1:23.46", "minute and rounding")
	t.eq(Hud.format_time(-3.0), "0:00.00", "negative clamps to zero")


func test_ordinal(t: T) -> void:
	t.eq(Hud.ordinal(1), "1st", "1")
	t.eq(Hud.ordinal(2), "2nd", "2")
	t.eq(Hud.ordinal(3), "3rd", "3")
	t.eq(Hud.ordinal(4), "4th", "4")


func _rig(t: T) -> Dictionary:
	Engine.time_scale = 6.0
	var world := Node3D.new()
	var track := TrackBuilder.build(SQUARE, 8.0)
	world.add_child(track)
	var car := RcCar.new()
	world.add_child(car)
	car.setup("car9")
	var race := RaceController.new()
	race.track = track
	race.countdown_seconds = 1.0
	race.laps = 2
	world.add_child(race)
	var hud := Hud.new()
	world.add_child(hud)
	hud.bind(race, 0)
	t.tree.root.add_child(world)
	var cars: Array[RcCar] = [car]
	race.start(cars)
	return {"world": world, "track": track, "car": car, "race": race, "hud": hud}


func _lap(ctx: Dictionary) -> void:
	for i in range(1, SQUARE.size()):
		ctx["track"].checkpoint_passed.emit(i, ctx["car"])
	ctx["track"].checkpoint_passed.emit(0, ctx["car"])


func test_countdown_then_go(t: T) -> void:
	var ctx := _rig(t)
	var hud: Hud = ctx["hud"]
	await t.tree.create_timer(0.05).timeout
	t.eq(hud.center_text, "1", "countdown shows the remaining second")
	await t.tree.create_timer(1.2).timeout
	t.eq(hud.center_text, "GO!", "GO! after the countdown")
	Engine.time_scale = 1.0
	ctx["world"].queue_free()
	await t.tree.process_frame


func test_lap_text_follows_laps(t: T) -> void:
	var ctx := _rig(t)
	var hud: Hud = ctx["hud"]
	t.eq(hud.lap_text, "LAP 1/2", "initial lap")
	await t.tree.create_timer(1.3).timeout
	_lap(ctx)
	t.eq(hud.lap_text, "LAP 2/2", "second lap after a lap")
	Engine.time_scale = 1.0
	ctx["world"].queue_free()
	await t.tree.process_frame


func test_finish_shows_place(t: T) -> void:
	var ctx := _rig(t)
	var hud: Hud = ctx["hud"]
	await t.tree.create_timer(1.3).timeout
	_lap(ctx)
	_lap(ctx)
	t.eq(hud.place_text, "1st", "place after finishing")
	t.ok(hud.center_text.contains("FINISH"), "finish banner: %s" % hud.center_text)
	Engine.time_scale = 1.0
	ctx["world"].queue_free()
	await t.tree.process_frame


func test_time_text_runs_only_after_the_start(t: T) -> void:
	var ctx := _rig(t)
	var hud: Hud = ctx["hud"]
	await t.tree.create_timer(0.3).timeout
	t.eq(hud.time_text, "0:00.00", "clock holds during the countdown")
	await t.tree.create_timer(1.6).timeout
	t.ok(hud.time_text != "0:00.00", "clock runs after GO: %s" % hud.time_text)
	Engine.time_scale = 1.0
	ctx["world"].queue_free()
	await t.tree.process_frame


func test_labels_stay_inside_a_small_viewport(t: T) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 720)
	t.tree.root.add_child(vp)
	var hud := Hud.new()
	vp.add_child(hud)
	hud.lap_text = "LAP 3/3"
	hud.time_text = "12:34.56"
	hud.center_text = "FINISH! 1st"
	hud.place_text = "1st"
	await t.tree.process_frame
	await t.tree.process_frame
	var bounds := Rect2(0, 0, 640, 720)
	for r in hud.label_rects():
		t.ok(bounds.encloses(r), "label rect %s lies inside %s" % [str(r), str(bounds)])
	vp.queue_free()
	await t.tree.process_frame


func test_end_of_race_hint_appears(t: T) -> void:
	var ctx := _rig(t)
	var hud: Hud = ctx["hud"]
	t.eq(hud.hint_text, "", "no hint during the race")
	await t.tree.create_timer(1.3).timeout
	_lap(ctx)
	_lap(ctx)
	t.ok(hud.hint_text.contains("menu"), "hint mentions the menu after the race: '%s'" % hud.hint_text)
	Engine.time_scale = 1.0
	ctx["world"].queue_free()
	await t.tree.process_frame
