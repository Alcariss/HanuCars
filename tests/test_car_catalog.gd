extends RefCounted


func test_all_ids_have_files(t: T) -> void:
	for id in CarCatalog.IDS:
		t.ok(ResourceLoader.exists(CarCatalog.model_path(id)), "model file for " + id)


func test_every_car_has_four_wheels(t: T) -> void:
	for id in CarCatalog.IDS:
		var car := CarCatalog.instantiate(id)
		t.ok(car != null, "instantiate " + id)
		if car == null:
			continue
		for w in CarCatalog.WHEEL_NAMES:
			t.ok(car.find_child(w + "_tyre", true, false) != null, id + " " + w + "_tyre")
			t.ok(car.find_child(w + "_hub", true, false) != null, id + " " + w + "_hub")
		car.free()


func _height(n: Node) -> float:
	var top := -INF
	var bottom := INF
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		var aabb := m.global_transform * m.get_aabb()
		top = maxf(top, aabb.end.y)
		bottom = minf(bottom, aabb.position.y)
	return top - bottom


func test_scale_applied(t: T) -> void:
	var car := CarCatalog.instantiate("car9")
	t.tree.root.add_child(car)
	t.near(_height(car), 0.109 * GameConfig.GAME_SCALE, 0.109 * GameConfig.GAME_SCALE * 0.05, "car9 height")
	car.free()


func test_missing_wheel_reports_error(t: T) -> void:
	var broken := Node3D.new()
	for w in ["wheel_FL", "wheel_FR", "wheel_RL"]:
		for part in ["_tyre", "_hub"]:
			var n := Node3D.new()
			n.name = w + part
			broken.add_child(n)
	t.ok(CarCatalog.validate(broken) == false, "validate rejects model without wheel_RR_tyre")
	t.ok(CarCatalog.last_error.contains("wheel_RR_tyre"), "error names missing node")
	broken.free()
