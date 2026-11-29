class_name PlayroomScenery
extends RefCounted
## Dresses the playroom: wood floor, rug, striped walls with a window and a bookshelf, road markings,
## alphabet blocks and a toy train circling on rails. Everything is built from primitives and
## MultiMeshes (few draw calls); only the walls and the alphabet blocks are solid.

const FLOOR := Vector2(400, 300)
const WALL_H := 50.0
const CUBE := 6.0
const CUBE_SPOTS := [
	Vector2(-130, -60), Vector2(130, 70), Vector2(-140, 80), Vector2(140, -90),
	Vector2(60, -112), Vector2(-70, -122), Vector2(112, -10),
]
const LETTERS := ["A", "B", "C", "D", "E", "H", "L", "O", "V"]
const CUBE_COLORS := [Color(0.85, 0.25, 0.25), Color(0.25, 0.55, 0.85), Color(0.95, 0.75, 0.15), Color(0.3, 0.7, 0.35)]


static func dress(room: PlayroomTrack) -> Node3D:
	var root := Node3D.new()
	root.name = "Scenery"
	room.add_child(root)
	if room.floor_material != null:
		room.floor_material.albedo_texture = SceneryTextures.wood()
		room.floor_material.albedo_color = Color.WHITE
		room.floor_material.uv1_scale = Vector3(14, 10, 1)
	_walls(root)
	_rug(root)
	_centre_line(root, room.track)
	_finish_line(root, room.track)
	_cubes(root)
	_rails(root)
	var train := ToyTrain.new()
	train.name = "Train"
	root.add_child(train)
	return root


static func _mat(c: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.roughness = 0.85
	return m


static func _box(parent: Node, at: Vector3, size: Vector3, mat: Material, solid: bool, name := "") -> Node3D:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	holder.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		holder.add_child(cs)
	if name != "":
		holder.name = name
	holder.position = at
	parent.add_child(holder)
	return holder


static func _multi(parent: Node, name: String, mesh: Mesh, xforms: Array, colors: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if not colors.is_empty():
			mm.set_instance_color(i, colors[i])
	var inst := MultiMeshInstance3D.new()
	inst.name = name
	inst.multimesh = mm
	parent.add_child(inst)
	return inst


static func _walls(root: Node3D) -> void:
	var walls := Node3D.new()
	walls.name = "Walls"
	root.add_child(walls)
	var paper := _mat(Color.WHITE, SceneryTextures.wallpaper())
	paper.uv1_scale = Vector3(10, 3, 1)
	var hx := FLOOR.x * 0.5
	var hz := FLOOR.y * 0.5
	var y := WALL_H * 0.5 - 0.3
	_box(walls, Vector3(0, y, -hz), Vector3(FLOOR.x, WALL_H, 2), paper, true)
	_box(walls, Vector3(0, y, hz), Vector3(FLOOR.x, WALL_H, 2), paper, true)
	_box(walls, Vector3(-hx, y, 0), Vector3(2, WALL_H, FLOOR.y), paper, true)
	_box(walls, Vector3(hx, y, 0), Vector3(2, WALL_H, FLOOR.y), paper, true)
	var skirt := _mat(Color(0.95, 0.95, 0.92))
	_box(walls, Vector3(0, 1.5, -hz + 1.5), Vector3(FLOOR.x, 3, 1.2), skirt, false)
	_box(walls, Vector3(0, 1.5, hz - 1.5), Vector3(FLOOR.x, 3, 1.2), skirt, false)
	_box(walls, Vector3(-hx + 1.5, 1.5, 0), Vector3(1.2, 3, FLOOR.y), skirt, false)
	_box(walls, Vector3(hx - 1.5, 1.5, 0), Vector3(1.2, 3, FLOOR.y), skirt, false)
	# window in the back wall: bright pane, white frame and cross
	var glow := _mat(Color(0.85, 0.95, 1.0))
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(walls, Vector3(-40, 28, -hz + 1.2), Vector3(40, 28, 0.4), glow, false, "Window")
	var frame := _mat(Color.WHITE)
	_box(walls, Vector3(-40, 28, -hz + 1.0), Vector3(2, 30, 0.6), frame, false)
	_box(walls, Vector3(-40, 28, -hz + 1.0), Vector3(42, 2, 0.6), frame, false)
	_box(walls, Vector3(-40, 42.5, -hz + 1.0), Vector3(44, 2, 0.6), frame, false)
	_box(walls, Vector3(-40, 13.5, -hz + 1.0), Vector3(44, 2, 0.6), frame, false)
	_bookshelf(walls, Vector3(60, 0, hz - 6))


static func _bookshelf(parent: Node3D, at: Vector3) -> void:
	var wood := _mat(Color(0.55, 0.35, 0.2))
	var shelf := Node3D.new()
	shelf.name = "Bookshelf"
	shelf.position = at
	parent.add_child(shelf)
	_box(shelf, Vector3(-30, 17, 0), Vector3(2, 34, 8), wood, false)
	_box(shelf, Vector3(30, 17, 0), Vector3(2, 34, 8), wood, false)
	var xforms := []
	var colors := []
	var palette := [Color(0.85, 0.2, 0.2), Color(0.2, 0.5, 0.8), Color(0.95, 0.8, 0.2), Color(0.3, 0.7, 0.4), Color(0.7, 0.35, 0.75)]
	for row in 3:
		_box(shelf, Vector3(0, 1.0 + row * 11.0, 0), Vector3(60, 1.2, 8), wood, false)
		var x := -28.0
		var i := 0
		while x < 27.0:
			var w := 1.6 + float((i * 5 + row * 3) % 4) * 0.5
			var h := 7.0 + float((i * 3 + row) % 4) * 0.8
			xforms.append(Transform3D(Basis.from_scale(Vector3(w, h, 5.5)), Vector3(x + w * 0.5, 1.6 + row * 11.0 + h * 0.5, 0)))
			colors.append(palette[(i + row) % palette.size()])
			x += w + 0.15
			i += 1
	var bm := BoxMesh.new()
	var bmat := _mat(Color.WHITE)
	bmat.vertex_color_use_as_albedo = true
	bm.material = bmat
	_multi(shelf, "Books", bm, xforms, colors)


static func _rug(root: Node3D) -> void:
	var rug := _box(root, Vector3(0, -0.27, 5), Vector3(190, 0.05, 150), _mat(Color.WHITE, SceneryTextures.rug()), false, "Rug")
	(rug.get_child(0) as MeshInstance3D).mesh.material.uv1_scale = Vector3(1, 1, 1)


static func _centre_line(root: Node3D, track: TrackRoot) -> void:
	var xforms := []
	for seg in track.segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var dir := (b - a).normalized()
		var basis := Basis.looking_at(dir, Vector3.UP)
		var length := a.distance_to(b)
		var d := 9.0
		while d < length - 9.0:
			var p := a + dir * d
			var near_ramp := false
			for r in track.ramps:
				if p.distance_to(r["start"]) < 12.0:
					near_ramp = true
			if not near_ramp:
				xforms.append(Transform3D(basis, p + Vector3(0, 0.03, 0)))
			d += 6.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.35, 0.02, 2.6)
	bm.material = _mat(Color(0.97, 0.9, 0.35))
	_multi(root, "CentreLine", bm, xforms)


static func _finish_line(root: Node3D, track: TrackRoot) -> void:
	var a: Vector3 = track.segments[0][0]
	var b: Vector3 = track.segments[0][1]
	var basis := Basis.looking_at((b - a).normalized(), Vector3.UP)
	var mat := _mat(Color.WHITE, SceneryTextures.finish())
	var line := _box(root, a + Vector3(0, 0.04, 0), Vector3(track.width, 0.02, 2.0), mat, false, "FinishLine")
	line.basis = basis


static func _cubes(root: Node3D) -> void:
	var cubes := Node3D.new()
	cubes.name = "Cubes"
	root.add_child(cubes)
	var n := 0
	for spot in CUBE_SPOTS:
		for off in [Vector3(-3.2, 0, 0), Vector3(3.2, 0, 0.5), Vector3(0, CUBE, 0.2)]:
			var color: Color = CUBE_COLORS[n % CUBE_COLORS.size()]
			var tex := SceneryTextures.letter_cube(LETTERS[n % LETTERS.size()], color)
			var at: Vector3 = Vector3(spot.x, CUBE * 0.5 - 0.3, spot.y) + off
			var cube := _box(cubes, at, Vector3.ONE * CUBE, _mat(Color.WHITE, tex), true)
			cube.rotation.y = 0.35 * float(n % 5) - 0.6
			n += 1


static func _rails(root: Node3D) -> void:
	var rx := 160.0
	var rz := 125.0
	var steps := 150
	var sleepers := []
	var left := []
	var right := []
	for i in steps:
		var a := TAU * float(i) / steps
		var p := Vector3(rx * cos(a), -0.2, rz * sin(a))
		var q := Vector3(rx * cos(a + TAU / steps), -0.2, rz * sin(a + TAU / steps))
		var basis := Basis.looking_at((q - p).normalized(), Vector3.UP)
		sleepers.append(Transform3D(basis, p))
		var side := basis.x
		left.append(Transform3D(basis, p + side * 1.1 + Vector3(0, 0.25, 0)))
		right.append(Transform3D(basis, p - side * 1.1 + Vector3(0, 0.25, 0)))
	var sm := BoxMesh.new()
	sm.size = Vector3(3.6, 0.25, 0.9)
	sm.material = _mat(Color(0.5, 0.32, 0.18))
	_multi(root, "Sleepers", sm, sleepers)
	var rm := BoxMesh.new()
	rm.size = Vector3(0.3, 0.3, 3.4)
	rm.material = _mat(Color(0.7, 0.7, 0.74))
	_multi(root, "Rails", rm, left + right)
