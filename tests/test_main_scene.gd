extends RefCounted

var _started := false


func test_main_scene_runs_a_two_player_race_start(t: T) -> void:
	Engine.time_scale = 6.0
	_started = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.race_countdown = 0.4
	t.tree.root.add_child(main)
	main.race.race_started.connect(func(): _started = true)
	await t.tree.create_timer(1.0).timeout
	t.eq(main.cars.size(), 2, "two cars")
	t.ok(_started, "the race started")
	t.eq(main.split_screen.viewport_count(), 2, "two viewports")
	t.eq(main.huds.size(), 2, "one HUD per player")
	t.ok(main.huds[0].get_parent() == main.split_screen.viewport_of(0), "HUD 1 lives inside viewport 1")
	t.eq(main.huds[1].lap_text, "LAP 1/%d" % GameConfig.LAPS, "HUD 2 shows lap 1")
	main.queue_free()
	Engine.time_scale = 1.0
	await t.tree.process_frame


var _menu_requests := 0


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code            # real key events carry both; ui_cancel matches on keycode
	e.physical_keycode = code
	e.pressed = true
	return e


func test_menu_is_reachable_with_escape_and_after_the_finish(t: T) -> void:
	Engine.time_scale = 6.0
	_menu_requests = 0
	var main: Main = load("res://scenes/main.tscn").instantiate()
	main.auto_menu = false
	main.race_countdown = 0.2
	t.tree.root.add_child(main)
	main.menu_requested.connect(func(): _menu_requests += 1)
	await t.tree.create_timer(0.6).timeout
	main._unhandled_input(_key(KEY_SPACE))                    # P1 handbrake while racing must NOT leave the race
	t.eq(_menu_requests, 0, "handbrake during the race does not open the menu")
	main._unhandled_input(_key(KEY_ESCAPE))
	t.eq(_menu_requests, 1, "Esc opens the menu at any time")
	main.race.race_over.emit()
	main._unhandled_input(_key(KEY_SPACE))
	t.eq(_menu_requests, 2, "after the race, confirm returns to the menu")
	main.queue_free()
	Engine.time_scale = 1.0
	await t.tree.process_frame
