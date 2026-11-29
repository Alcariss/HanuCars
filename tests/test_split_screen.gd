extends RefCounted


func test_layout_halves_even_width(t: T) -> void:
	var r := SplitScreen.layout(Vector2i(1280, 720))
	t.eq(r[0], Rect2(0, 0, 640, 720), "left half")
	t.eq(r[1], Rect2(640, 0, 640, 720), "right half")


func test_layout_odd_width_covers_whole_window(t: T) -> void:
	var r := SplitScreen.layout(Vector2i(1281, 720))
	t.eq(r[0].size.x + r[1].size.x, 1281.0, "widths add up to the window")
	t.eq(r[0].size.x, 641.0, "left is one pixel wider")
	t.eq(r[1].position.x, r[0].end.x, "right starts where left ends")


func test_layout_rectangles_do_not_overlap(t: T) -> void:
	for w in [800, 1001, 1280, 1366, 1920, 2559]:
		var r := SplitScreen.layout(Vector2i(w, 600))
		t.ok(not r[0].intersects(r[1]), "no overlap at width %d" % w)


func test_layout_survives_tiny_windows(t: T) -> void:
	var r := SplitScreen.layout(Vector2i(1, 1))
	t.ok(r[0].size.x >= 1.0 and r[0].size.y >= 1.0, "left stays non-empty")
	t.ok(r[1].size.x >= 0.0, "right is not negative")


func test_add_player_creates_one_viewport_per_player(t: T) -> void:
	var ss := SplitScreen.new()
	t.tree.root.add_child(ss)
	var car := RcCar.new()
	t.tree.root.add_child(car)
	ss.add_player(0, car)
	ss.add_player(1, car)
	t.eq(ss.viewport_count(), 2, "two viewports")
	t.ok(ss.camera(0) != ss.camera(1), "separate cameras")
	ss.queue_free()
	car.queue_free()
	await t.tree.process_frame


func test_single_player_layout_fills_the_window(t: T) -> void:
	var r := SplitScreen.layout(Vector2i(1281, 720), 1)
	t.eq(r[0], Rect2(0, 0, 1281, 720), "one viewport takes the whole window")


func test_single_viewport_is_resized_to_the_whole_split_screen(t: T) -> void:
	var ss := SplitScreen.new()
	t.tree.root.add_child(ss)
	ss.size = Vector2(800, 600)
	var car := RcCar.new()
	t.tree.root.add_child(car)
	ss.add_player(0, car)
	var container := ss.viewport_of(0).get_parent() as Control
	t.eq(container.size, Vector2(800, 600), "container covers the screen")
	t.eq(container.position, Vector2.ZERO, "from the top-left corner")
	ss.queue_free()
	car.queue_free()
	await t.tree.process_frame
