extends RefCounted
## On-screen touch controls for phones: layouts, landscape/portrait handling, real touches driving the input actions.


func _make(t: T, layout: String, size: Vector2i) -> TouchControls:
	var tc := TouchControls.new()
	tc.forced = true
	tc.layout = layout
	tc.screen_size = Vector2(size)
	t.tree.root.add_child(tc)
	return tc


func _actions(tc: TouchControls) -> Array:
	var out := []
	for b in tc.buttons():
		out.append(b.action)
	return out


func _touch(t: T, pos: Vector2, index: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = down
	Input.parse_input_event(e)
	await t.tree.process_frame


func test_race_layout_offers_every_driving_action(t: T) -> void:
	var tc := _make(t, "race", Vector2i(1280, 720))
	var acts := _actions(tc)
	for a in ["p1_left", "p1_right", "p1_throttle", "p1_brake", "p1_handbrake", "p1_weapon", "p1_reset"]:
		t.ok(a in acts, "race layout has %s" % a)
	tc.queue_free()
	await t.tree.process_frame


func test_menu_layout_offers_navigation_and_start(t: T) -> void:
	var tc := _make(t, "menu", Vector2i(1280, 720))
	var acts := _actions(tc)
	for a in ["p1_left", "p1_right", "p1_throttle", "p1_handbrake"]:
		t.ok(a in acts, "menu layout has %s" % a)
	t.ok(not ("p1_weapon" in acts), "menu has no weapon button")
	tc.queue_free()
	await t.tree.process_frame


func test_buttons_fit_on_small_landscape_screens_without_overlap(t: T) -> void:
	for size in [Vector2i(1280, 720), Vector2i(800, 360), Vector2i(640, 300)]:
		var tc := _make(t, "race", size)
		var rects: Array[Rect2] = []
		for b in tc.buttons():
			var r := tc.button_rect(b)
			t.ok(Rect2(Vector2.ZERO, Vector2(size)).encloses(r), "%s inside %s" % [b.action, str(size)])
			t.ok(r.size.x >= 40.0, "%s big enough for a thumb at %s: %f" % [b.action, str(size), r.size.x])
			for o in rects:
				t.ok(not o.intersects(r), "%s overlaps another button at %s" % [b.action, str(size)])
			rects.append(r)
		tc.queue_free()
		await t.tree.process_frame


func test_real_touches_press_and_release_actions_multitouch(t: T) -> void:
	var tc := _make(t, "race", Vector2i(1280, 720))
	var gas := tc.button_for("p1_throttle")
	var right := tc.button_for("p1_right")
	var gp := tc.button_rect(gas).get_center()
	var rp := tc.button_rect(right).get_center()
	await _touch(t, gp, 0, true)
	await _touch(t, rp, 1, true)
	t.ok(Input.is_action_pressed("p1_throttle"), "gas held")
	t.ok(Input.is_action_pressed("p1_right"), "right held together with gas")
	t.ok(not Input.is_action_pressed("p1_left"), "left not pressed")
	await _touch(t, gp, 0, false)
	t.ok(not Input.is_action_pressed("p1_throttle"), "gas released")
	t.ok(Input.is_action_pressed("p1_right"), "right still held")
	await _touch(t, rp, 1, false)
	t.ok(not Input.is_action_pressed("p1_right"), "right released")
	tc.queue_free()
	await t.tree.process_frame


func test_hidden_without_touchscreen_and_portrait_asks_to_rotate(t: T) -> void:
	var tc := TouchControls.new()
	tc.layout = "race"
	tc.screen_size = Vector2(1280, 720)
	t.tree.root.add_child(tc)
	t.ok(not tc.active(), "not active without touchscreen (headless, not forced)")
	t.ok(not tc.visible, "hidden")
	tc.queue_free()
	await t.tree.process_frame
	var p := _make(t, "race", Vector2i(720, 1280))
	t.ok(p.rotate_notice_visible(), "portrait shows the rotate-your-phone notice")
	p.screen_size = Vector2(1280, 720)
	p.refresh()
	t.ok(not p.rotate_notice_visible(), "landscape hides it")
	p.queue_free()
	await t.tree.process_frame
