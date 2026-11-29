extends RefCounted
## The playroom scenery: painted textures, a dressed room, props that stay off the road, a moving toy train.

const MAX_MESH_NODES := 220    # draw-call budget for an Intel UHD 620 with two split-screen views


func _room(t: T) -> PlayroomTrack:
	var room := PlayroomTrack.new()
	t.tree.root.add_child(room)
	return room


func _end(t: T, node: Node) -> void:
	node.queue_free()
	await t.tree.process_frame


func _variance(tex: Texture2D) -> float:
	var img := tex.get_image()
	var lo := 1.0
	var hi := 0.0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var l := img.get_pixel(x, y).get_luminance()
			lo = minf(lo, l)
			hi = maxf(hi, l)
	return hi - lo


func _count(node: Node, cls: String) -> int:
	var n := 1 if node.is_class(cls) else 0
	for c in node.get_children():
		n += _count(c, cls)
	return n


func _road_distance(room: PlayroomTrack, p: Vector3) -> float:
	var best := INF
	for seg in room.track.segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var ab := b - a
		var s := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, (a + ab * s).distance_to(p))
	return best


func test_textures_are_painted_not_flat(t: T) -> void:
	var textures := {"wood": SceneryTextures.wood(), "rug": SceneryTextures.rug(),
			"wallpaper": SceneryTextures.wallpaper(), "finish": SceneryTextures.finish()}
	for name in textures:
		var tex: Texture2D = textures[name]
		t.ok(tex != null, "%s texture exists" % name)
		if tex != null:
			t.ok(_variance(tex) > 0.15, "%s has contrast: %f" % [name, _variance(tex)])
	var a := SceneryTextures.letter_cube("A", Color(0.9, 0.3, 0.3))
	var b := SceneryTextures.letter_cube("B", Color(0.9, 0.3, 0.3))
	t.ok(a != null and b != null and a.get_image().get_data() != b.get_image().get_data(), "letters differ")
	t.ok(_variance(a) > 0.3, "letter stands out from the cube colour")


func test_room_is_dressed(t: T) -> void:
	var room := _room(t)
	var scenery := room.get_node_or_null("Scenery")
	t.ok(scenery != null, "Scenery node")
	if scenery != null:
		t.ok(room.floor_material.albedo_texture != null, "floor is textured")
		t.ok(scenery.get_node_or_null("Walls") != null, "walls")
		t.ok(scenery.get_node_or_null("Rug") != null, "rug")
		t.ok(scenery.get_node_or_null("CentreLine") is MultiMeshInstance3D, "dashed centre line")
		t.ok(scenery.get_node_or_null("FinishLine") != null, "finish line")
		t.ok(scenery.get_node_or_null("Train") is ToyTrain, "toy train")
		var meshes := _count(room, "MeshInstance3D") + _count(room, "MultiMeshInstance3D")
		t.ok(meshes <= MAX_MESH_NODES, "mesh nodes within budget: %d" % meshes)
	await _end(t, room)


func test_solid_props_stay_off_the_road(t: T) -> void:
	var room := _room(t)
	var cubes := room.get_node_or_null("Scenery/Cubes")
	t.ok(cubes != null and cubes.get_child_count() >= 15, "at least fifteen letter cubes")
	if cubes != null:
		for c in cubes.get_children():
			var d := _road_distance(room, (c as Node3D).global_position)
			t.ok(d > room.track.width * 0.5 + 6.0, "cube at %s is %f m from the road" % [str((c as Node3D).global_position), d])
	await _end(t, room)


func test_train_runs_round_the_room(t: T) -> void:
	var room := _room(t)
	var train := room.get_node_or_null("Scenery/Train") as ToyTrain
	t.ok(train != null, "train")
	if train != null:
		var p0 := train.engine_position()
		for i in 60:
			await t.tree.process_frame
		t.ok(train.engine_position().distance_to(p0) > 1.0, "engine moved")
		t.ok(train.engine_position().y < 3.0, "stays on the rails")
	await _end(t, room)
