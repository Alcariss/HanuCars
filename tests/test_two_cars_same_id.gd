extends RefCounted


func test_two_cars_same_id_independent(t: T) -> void:
	var root := Node3D.new()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var a := RcCar.new()
	var b := RcCar.new()
	root.add_child(a)
	root.add_child(b)
	t.tree.root.add_child(root)
	a.setup("car9")
	b.setup("car9")
	a.global_position = Vector3(-20, 1.0, 0)
	b.global_position = Vector3(20, 1.0, 0)
	t.ok(a.model_root() != b.model_root(), "each car has its own model instance")
	a.set_input(1.0, 0.0, false)
	for i in 120:
		await t.tree.physics_frame
	t.ok(a.speed() > 1.0, "car A drives")
	t.ok(absf(b.speed()) < 0.2, "car B untouched: %f" % b.speed())
	root.queue_free()
	await t.tree.process_frame
