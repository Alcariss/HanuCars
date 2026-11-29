class_name TrackBuilder
extends RefCounted
## Builds a closed-loop track (road, curbs, invisible walls, checkpoints) from waypoints.
## Checkpoint i sits at waypoint i; checkpoint 0 is the finish line.

const ROAD_THICK := 0.5
const WALL_H := 3.0
const CURB_H := 0.35

static var last_error := ""


static func build(waypoints: Array[Vector3], width: float) -> TrackRoot:
	if waypoints.size() < 3:
		last_error = "a track needs at least 3 waypoints, got %d" % waypoints.size()
		return null
	last_error = ""
	var root := TrackRoot.new()
	root.waypoints = waypoints.duplicate()
	root.width = width
	var n := waypoints.size()
	var road_mat := _mat(Color(0.32, 0.30, 0.34))
	var curb_mat := _mat(Color(0.85, 0.2, 0.2))
	for i in n:
		var a := waypoints[i]
		var b := waypoints[(i + 1) % n]
		root.segments.append([a, b])
		var dir := (b - a).normalized()
		var length := a.distance_to(b)
		var basis := Basis.looking_at(-dir, Vector3.UP)
		var mid := (a + b) * 0.5
		# road
		_box(root, Transform3D(basis, mid - Vector3.UP * ROAD_THICK * 0.5),
				Vector3(width, ROAD_THICK, length + width * 0.6), road_mat, true)
		# checkpoint at waypoint i, oriented along the outgoing segment
		_checkpoint(root, i, a, basis, width)
	_walls(root, curb_mat)
	_weapon_spots(root)
	root.checkpoint_count = n
	return root


## Curbs and invisible walls follow the road edge as mitred polylines, so at a corner they meet
## exactly instead of poking into the neighbouring segment.
static func _walls(root: TrackRoot, curb_mat: Material) -> void:
	var wp := root.waypoints
	var n := wp.size()
	var off := root.width * 0.5 + 0.25
	var edges: Array = [[], []]
	for i in n:
		var prev_dir := (wp[i] - wp[(i - 1 + n) % n]).normalized()
		var next_dir := (wp[(i + 1) % n] - wp[i]).normalized()
		var n_prev := prev_dir.cross(Vector3.UP).normalized()
		var n_next := next_dir.cross(Vector3.UP).normalized()
		var miter := (n_prev + n_next).normalized()
		var d := off / maxf(miter.dot(n_next), 0.35)
		edges[0].append(wp[i] + miter * d)
		edges[1].append(wp[i] - miter * d)
	for edge in edges:
		for i in n:
			var a: Vector3 = edge[i]
			var b: Vector3 = edge[(i + 1) % n]
			var dir := (b - a).normalized()
			var length := a.distance_to(b) + 0.05
			var basis := Basis.looking_at(-dir, Vector3.UP)
			var mid := (a + b) * 0.5
			root.walls.append([a, b])
			_box(root, Transform3D(basis, mid + Vector3.UP * CURB_H * 0.5), Vector3(0.5, CURB_H, length), curb_mat, false)
			_box(root, Transform3D(basis, mid + Vector3.UP * WALL_H * 0.5), Vector3(0.5, WALL_H, length), null, true)


## Three boxes side by side across the road at the middle of every segment.
static func _weapon_spots(root: TrackRoot) -> void:
	for seg in root.segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var dir := (b - a).normalized()
		var right := dir.cross(Vector3.UP).normalized()
		var mid := (a + b) * 0.5
		for k in [-1.0, 0.0, 1.0]:
			root.weapon_spots.append(mid + right * k * root.width * 0.28)


static func checkpoint_count(root: TrackRoot) -> int:
	return root.checkpoint_count


static func nearest_checkpoint_transform(root: TrackRoot, index: int) -> Transform3D:
	var seg: Array = root.segments[index % root.segments.size()]
	var dir: Vector3 = ((seg[1] as Vector3) - (seg[0] as Vector3)).normalized()
	return Transform3D(Basis.looking_at(-dir, Vector3.UP), (seg[0] as Vector3) + Vector3.UP * 1.0)


static func start_transforms(root: TrackRoot, count: int) -> Array[Transform3D]:
	var n := root.segments.size()
	var prev: Array = root.segments[n - 1]
	var finish: Vector3 = prev[1]
	var dir: Vector3 = (finish - (prev[0] as Vector3)).normalized()
	var basis := Basis.looking_at(-dir, Vector3.UP)
	var right := dir.cross(Vector3.UP).normalized()
	var out: Array[Transform3D] = []
	for k in count:
		var row := k / 2
		var col := -1.0 if k % 2 == 0 else 1.0
		var pos := finish - dir * (4.0 + 4.0 * row) + right * col * root.width * 0.22 + Vector3.UP * 1.0
		out.append(Transform3D(basis, pos))
	return out


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


static func _box(root: Node3D, t: Transform3D, size: Vector3, mat: Material, solid: bool) -> void:
	if mat != null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = mat
		mi.mesh = bm
		mi.transform = t
		root.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.transform = t
		root.add_child(body)


static func _checkpoint(root: TrackRoot, index: int, pos: Vector3, basis: Basis, width: float) -> void:
	var area := Area3D.new()
	area.set_meta("index", index)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + 2.0, 3.0, 1.5)
	cs.shape = shape
	area.add_child(cs)
	area.transform = Transform3D(basis, pos + Vector3.UP * 1.5)
	root.add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is RcCar:
			root.checkpoint_passed.emit(index, body))
