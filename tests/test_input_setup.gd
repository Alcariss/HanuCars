extends RefCounted
## Player index is 0-based in code; actions are named p1_* (index 0) and p2_* (index 1).


func _release_all() -> void:
	for p in ["p1", "p2"]:
		for a in ["throttle", "brake", "left", "right", "handbrake", "reset"]:
			Input.action_release("%s_%s" % [p, a])


func test_axes_keyboard_p1(t: T) -> void:
	InputSetup.install()
	_release_all()
	Input.action_press("p1_throttle")
	Input.action_press("p1_right")
	var a := InputSetup.axes(0)
	t.eq(a["throttle"], 1.0, "throttle")
	t.eq(a["steer"], 1.0, "steer right is positive")
	t.eq(a["handbrake"], false, "handbrake not pressed")
	_release_all()


func test_brake_and_left_are_negative(t: T) -> void:
	InputSetup.install()
	_release_all()
	Input.action_press("p1_brake")
	Input.action_press("p1_left")
	var a := InputSetup.axes(0)
	t.eq(a["throttle"], -1.0, "brake is negative throttle")
	t.eq(a["steer"], -1.0, "left is negative steer")
	_release_all()


func test_p2_falls_back_to_keyboard_without_gamepad(t: T) -> void:
	InputSetup.install()
	_release_all()
	t.eq(InputSetup.p2_uses_gamepad(), not Input.get_connected_joypads().is_empty(), "reports the actual pad state")
	Input.action_press("p2_throttle")
	Input.action_press("p2_handbrake")
	var a := InputSetup.axes(1)
	t.eq(a["throttle"], 1.0, "p2 keyboard throttle works without a pad")
	t.eq(a["handbrake"], true, "p2 keyboard handbrake")
	_release_all()


func test_install_is_idempotent(t: T) -> void:
	InputSetup.install()
	var n := InputMap.action_get_events("p1_throttle").size()
	InputSetup.install()
	t.eq(InputMap.action_get_events("p1_throttle").size(), n, "no duplicated bindings after a second install")


func test_players_do_not_share_inputs(t: T) -> void:
	InputSetup.install()
	_release_all()
	Input.action_press("p1_throttle")
	t.eq(InputSetup.axes(1)["throttle"], 0.0, "p2 unaffected by p1 keys")
	_release_all()


func _has_pad_binding(action: String) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadMotion or e is InputEventJoypadButton:
			return true
	return false


func test_gamepad_drives_the_human_who_exists(t: T) -> void:
	for a in InputSetup.ACTIONS:
		InputSetup.install(1)
		t.ok(_has_pad_binding("p1_" + a), "solo: the pad is bound to p1_%s" % a)
		t.ok(not _has_pad_binding("p2_" + a), "solo: p2_%s stays keyboard only" % a)
		InputSetup.install(2)
		t.ok(_has_pad_binding("p2_" + a), "two players: the pad is bound to p2_%s" % a)
		t.ok(not _has_pad_binding("p1_" + a), "two players: p1_%s stays keyboard only" % a)
	InputSetup.install(1)
