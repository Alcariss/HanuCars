extends RefCounted

var _p1 := ""
var _p2 := ""


func test_defaults_are_first_two_cars(t: T) -> void:
	var cs := CarSelect.new()
	t.eq(cs.selection_for(0), CarCatalog.IDS[0], "player 1 default")
	t.eq(cs.selection_for(1), CarCatalog.IDS[1], "player 2 default")
	cs.free()


func test_same_car_allowed_for_both(t: T) -> void:
	var cs := CarSelect.new()
	cs.move(1, -1)                      # player 2 goes back to the first car
	t.eq(cs.selection_for(0), cs.selection_for(1), "both on the same car")
	cs.free()


func test_navigation_wraps_around(t: T) -> void:
	var cs := CarSelect.new()
	cs.move(0, -1)
	t.eq(cs.selection_for(0), CarCatalog.IDS[CarCatalog.IDS.size() - 1], "wraps backwards to the last car")
	cs.move(0, 1)
	t.eq(cs.selection_for(0), CarCatalog.IDS[0], "wraps forwards to the first car")
	cs.free()


func test_moves_are_independent_per_player(t: T) -> void:
	var cs := CarSelect.new()
	cs.move(0, 1)
	t.eq(cs.selection_for(0), CarCatalog.IDS[1], "player 1 moved")
	t.eq(cs.selection_for(1), CarCatalog.IDS[1], "player 2 default unchanged")
	cs.free()


func test_confirm_emits_both_ids(t: T) -> void:
	var cs := CarSelect.new()
	cs.auto_start = false
	_p1 = ""
	_p2 = ""
	cs.confirmed.connect(func(a, b): _p1 = a; _p2 = b)
	cs.move(0, 2)
	cs.confirm()
	t.eq(_p1, CarCatalog.IDS[2], "player 1 id")
	t.eq(_p2, CarCatalog.IDS[1], "player 2 id")
	cs.free()


func test_confirm_sets_the_cars_main_will_use(t: T) -> void:
	var cs := CarSelect.new()
	cs.auto_start = false
	cs.move(1, 3)
	cs.confirm()
	t.eq(Main.selected_ids[0], CarCatalog.IDS[0], "main uses player 1 pick")
	t.eq(Main.selected_ids[1], CarCatalog.IDS[4], "main uses player 2 pick")
	cs.free()


func test_car_select_scene_builds_and_shows_both_picks(t: T) -> void:
	var cs: CarSelect = load("res://scenes/car_select.tscn").instantiate()
	cs.auto_start = false
	t.tree.root.add_child(cs)
	await t.tree.process_frame
	t.eq(cs.find_children("*", "Label", true, false).filter(func(l): return l.text == CarCatalog.IDS[0]).size(), 1, "player 1 name label")
	t.eq(cs.find_children("*", "Label", true, false).filter(func(l): return l.text == CarCatalog.IDS[1]).size(), 1, "player 2 name label")
	cs.move(0, 1)
	await t.tree.process_frame
	t.eq(cs.find_children("*", "Label", true, false).filter(func(l): return l.text == CarCatalog.IDS[1]).size(), 2, "both players on car index 1 after P1 moves")
	cs.queue_free()
	await t.tree.process_frame


func test_gamepad_stick_held_moves_once(t: T) -> void:
	var cs := CarSelect.new()
	cs.auto_start = false
	cs.set_player_count(2)            # in a two-player race the pad is P2's
	var push := InputEventJoypadMotion.new()
	push.axis = JOY_AXIS_LEFT_X
	push.axis_value = 1.0
	for i in 6:
		cs._unhandled_input(push)         # one held push produces many motion events
	t.eq(cs.selection_for(1), CarCatalog.IDS[2], "held stick moved player 2 exactly one car")
	var release := InputEventJoypadMotion.new()
	release.axis = JOY_AXIS_LEFT_X
	release.axis_value = 0.0
	cs._unhandled_input(release)
	cs._unhandled_input(push)
	t.eq(cs.selection_for(1), CarCatalog.IDS[3], "a second push after releasing moves again")
	cs.free()


func test_gamepad_stick_picks_the_car_of_the_only_player_when_solo(t: T) -> void:
	var cs := CarSelect.new()
	cs.auto_start = false
	cs.set_player_count(1)
	var push := InputEventJoypadMotion.new()
	push.axis = JOY_AXIS_LEFT_X
	push.axis_value = 1.0
	var p2_before := cs.selection_for(1)
	cs._unhandled_input(push)
	t.eq(cs.selection_for(0), CarCatalog.IDS[1], "the pad moved player 1")
	t.eq(cs.selection_for(1), p2_before, "player 2 untouched")
	cs.free()


func test_menu_offers_one_or_two_players(t: T) -> void:
	var cs := CarSelect.new()
	cs.auto_start = false
	cs.set_player_count(1)
	cs.confirm()
	t.eq(Main.player_count, 1, "one player chosen")
	cs.set_player_count(2)
	cs.confirm()
	t.eq(Main.player_count, 2, "two players chosen")
	cs.set_player_count(7)
	t.eq(cs.player_count, 2, "out-of-range counts are ignored")
	cs.toggle_player_count()
	t.eq(cs.player_count, 1, "toggle switches 2 -> 1")
	cs.toggle_player_count()
	t.eq(cs.player_count, 2, "toggle switches 1 -> 2")
	cs.free()


func test_preselect_picks_player_one_car_by_id_and_ignores_unknown_ids(t: T) -> void:
	var cs := CarSelect.new()
	cs.preselect("car6")
	t.eq(cs.selection_for(0), "car6", "player 1 starts on the car chosen on the intro page")
	t.eq(cs.selection_for(1), CarCatalog.IDS[1], "player 2 untouched")
	cs.preselect("nonsense")
	t.eq(cs.selection_for(0), "car6", "an unknown id changes nothing")
	cs.free()
