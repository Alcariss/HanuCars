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
	main.queue_free()
	Engine.time_scale = 1.0
	await t.tree.process_frame
