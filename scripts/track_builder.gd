class_name TrackBuilder
extends RefCounted
## Builds a closed-loop track (road, curbs, invisible walls, checkpoints) from waypoints.
## Checkpoint i sits at waypoint i; checkpoint 0 is the finish line.

const ROAD_THICK := 0.5
const WALL_H := 3.0
const CURB_H := 0.35

static var last_error := ""


## `extras` (all optional):
##   "ramps":    [{seg: int, t: float}]  jump ramp on main segment `seg`, `t` (0..1) of the way along it
##   "branches": [{from: int, points: Array[Vector3], cp_at: Array[int], width: float}]
##               a shortcut road from waypoint `from` to waypoint `from + cp_at.size() + 1`. `points` is its
##               centre line including both end waypoints; checkpoint from+1+k (replacing the bypassed
##               waypoint's one) sits at points[cp_at[k]].
static func build(waypoints: Array[Vector3], width: float, extras: Dictionary = {}) -> TrackRoot:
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
	var branches: Array = extras.get("branches", [])
	for b in branches:
		_branch(root, b, road_mat)
	_walls(root, curb_mat, _junction_gaps(root))
	for b in branches:
		_branch_walls(root, b, curb_mat)
	var ramp_segments: Array[int] = []
	for r in extras.get("ramps", []):
		_ramp(root, int(r["seg"]), float(r["t"]))
		ramp_segments.append(int(r["seg"]))
	_weapon_spots(root, ramp_segments)
	root.checkpoint_count = n
	return root


## Curbs and invisible walls follow the road edge as mitred polylines, so at a corner they meet
## exactly instead of poking into the neighbouring segment.
static func _walls(root: TrackRoot, curb_mat: Material, gaps: Array) -> void:
	var n := root.waypoints.size()
	for edge in _edges(root.waypoints, root.width * 0.5 + 0.25, true):
		for i in n:
			_wall_run(root, edge[i], edge[(i + 1) % n], curb_mat, gaps, root.walls)


## The two edge polylines of a centre line, mitred at the corners (an open line ends square).
static func _edges(wp: Array[Vector3], off: float, closed: bool) -> Array:
	var n := wp.size()
	var edges: Array = [[], []]
	for i in n:
		var next_dir := (wp[(i + 1) % n] - wp[i]).normalized()
		var prev_dir := (wp[i] - wp[(i - 1 + n) % n]).normalized()
		if not closed and i == 0:
			prev_dir = next_dir
		if not closed and i == n - 1:
			next_dir = prev_dir
		var n_prev := prev_dir.cross(Vector3.UP).normalized()
		var n_next := next_dir.cross(Vector3.UP).normalized()
		var miter := (n_prev + n_next).normalized()
		var d := off / maxf(miter.dot(n_next), 0.35)
		edges[0].append(wp[i] + miter * d)
		edges[1].append(wp[i] - miter * d)
	return edges


## One wall run a->b minus the stretches inside a gap; each remaining piece is recorded in `record`.
static func _wall_run(root: TrackRoot, a: Vector3, b: Vector3, curb_mat: Material, gaps: Array, record: Array) -> void:
	var samples := maxi(int(ceil(a.distance_to(b) / 0.5)), 1)
	var piece_start := -1
	for k in range(samples + 1):
		var open := not _in_gap(a.lerp(b, float(k) / float(samples)), gaps)
		if open and piece_start < 0:
			piece_start = k
		if piece_start >= 0 and (not open or k == samples):
			var last := k if open else k - 1
			if last > piece_start:
				_wall_piece(root, a.lerp(b, float(piece_start) / float(samples)),
						a.lerp(b, float(last) / float(samples)), curb_mat, record)
			piece_start = -1


## A gap is {center, dir, side, radius}: the part of the disc on `side` (+1/-1, 0 = both) of the line
## through `center` along `dir`.
static func _in_gap(p: Vector3, gaps: Array) -> bool:
	for g in gaps:
		var c: Vector3 = g["center"]
		if Vector2(p.x - c.x, p.z - c.z).length() > float(g["radius"]):
			continue
		var d: Vector3 = g["dir"]
		var side := d.x * (p.z - c.z) - d.z * (p.x - c.x)
		if float(g["side"]) == 0.0 or side * float(g["side"]) >= 0.0:
			return true
	return false


static func _wall_piece(root: TrackRoot, a: Vector3, b: Vector3, curb_mat: Material, record: Array) -> void:
	var dir := (b - a).normalized()
	var length := a.distance_to(b) + 0.05
	var basis := Basis.looking_at(-dir, Vector3.UP)
	var mid := (a + b) * 0.5
	record.append([a, b])
	_box(root, Transform3D(basis, mid + Vector3.UP * CURB_H * 0.5), Vector3(0.5, CURB_H, length), curb_mat, false)
	_box(root, Transform3D(basis, mid + Vector3.UP * WALL_H * 0.5), Vector3(0.5, WALL_H, length), null, true)


const JUNCTION_RADIUS := 11.0


## Openings in the main walls where each shortcut leaves and rejoins, on the side the shortcut is on.
static func _junction_gaps(root: TrackRoot) -> Array:
	var gaps: Array = []
	var wp := root.waypoints
	for b in root.branches:
		var pts: Array = b["points"]
		var from := int(b["from"])
		var to := int(b["to"])
		gaps.append(_gap(wp[from], (wp[(from + 1) % wp.size()] - wp[from]).normalized(), pts[1]))
		gaps.append(_gap(wp[to], (wp[(to + 1) % wp.size()] - wp[to]).normalized(), pts[pts.size() - 2]))
	return gaps


static func _gap(center: Vector3, dir: Vector3, toward: Vector3) -> Dictionary:
	var side := signf(dir.x * (toward.z - center.z) - dir.z * (toward.x - center.x))
	return {"center": center, "dir": dir, "side": side if side != 0.0 else 1.0, "radius": JUNCTION_RADIUS}


## A shortcut road with its own walls and the checkpoints that stand in for the bypassed ones.
static func _branch(root: TrackRoot, b: Dictionary, road_mat: Material) -> void:
	var pts: Array = b["points"]
	var w: float = b["width"]
	var recorded := b.duplicate()
	recorded["to"] = int(b["from"]) + (b["cp_at"] as Array).size() + 1
	root.branches.append(recorded)
	for i in pts.size() - 1:
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[i + 1]
		root.branch_segments.append([p, q])
		var basis := Basis.looking_at(-(q - p).normalized(), Vector3.UP)
		_box(root, Transform3D(basis, (p + q) * 0.5 - Vector3.UP * ROAD_THICK * 0.5),
				Vector3(w, ROAD_THICK, p.distance_to(q) + w * 0.3), road_mat, true)
	var cp_at: Array = b["cp_at"]
	for k in cp_at.size():
		var i: int = cp_at[k]
		var dir := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		_checkpoint(root, int(b["from"]) + 1 + k, pts[i], Basis.looking_at(-dir, Vector3.UP), w, true)


## Walls along both sides of a shortcut, left open where it meets the main road.
static func _branch_walls(root: TrackRoot, b: Dictionary, curb_mat: Material) -> void:
	var pts: Array[Vector3] = []
	pts.assign(b["points"])
	var gaps: Array = []
	for end in [pts[0], pts[pts.size() - 1]]:
		gaps.append({"center": end, "dir": Vector3.RIGHT, "side": 0.0, "radius": JUNCTION_RADIUS})
	var unused: Array = []
	for edge in _edges(pts, float(b["width"]) * 0.5 + 0.25, false):
		for i in pts.size() - 1:
			_wall_run(root, edge[i], edge[i + 1], curb_mat, gaps, unused)


const RAMP_LENGTH := 6.0
const RAMP_ANGLE := 18.0   # degrees; the top rises about 1.9 m


## A wedge across the road: its top surface starts flush with the road and climbs along the segment.
static func _ramp(root: TrackRoot, seg_index: int, t: float) -> void:
	var seg: Array = root.segments[seg_index]
	var a: Vector3 = seg[0]
	var b: Vector3 = seg[1]
	var dir := (b - a).normalized()
	var start := a.lerp(b, t)
	var th := deg_to_rad(RAMP_ANGLE)
	var slope := dir * cos(th) + Vector3.UP * sin(th)
	var up := Vector3.UP * cos(th) - dir * sin(th)
	var thick := 0.6
	var center := start + slope * RAMP_LENGTH * 0.5 - up * thick * 0.5
	_box(root, Transform3D(Basis.looking_at(-slope, up), center), Vector3(root.width, thick, RAMP_LENGTH),
			_mat(Color(0.95, 0.75, 0.2)), true)
	root.ramps.append({"start": start, "dir": dir, "length": RAMP_LENGTH})


## Three boxes side by side across the road at the middle of every segment.
static func _weapon_spots(root: TrackRoot, skip_segments: Array[int]) -> void:
	for si in root.segments.size():
		if skip_segments.has(si):
			continue
		var seg: Array = root.segments[si]
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var dir := (b - a).normalized()
		var right := dir.cross(Vector3.UP).normalized()
		var mid := (a + b) * 0.5
		for k in [-1.0, 0.0, 1.0]:
			root.weapon_spots.append(mid + right * k * root.width * 0.28)


static func checkpoint_count(root: TrackRoot) -> int:
	return root.checkpoint_count


## Where a car is put back for checkpoint `index`. Shortcut checkpoints share their index with a main-road
## one; `near` (where the car was) picks the road it was on, so a shortcut car is not sent round the detour.
static func nearest_checkpoint_transform(root: TrackRoot, index: int, near: Vector3 = Vector3.INF) -> Transform3D:
	var spot := _branch_checkpoint(root, index)
	if not spot.is_empty() and near != Vector3.INF and _road_distance(root.branch_segments, near) < _road_distance(root.segments, near):
		var pts: Array = spot["points"]
		var i: int = spot["at"]
		var dir := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		return Transform3D(Basis.looking_at(-dir, Vector3.UP), (pts[i] as Vector3) + Vector3.UP * 1.0)
	var seg: Array = root.segments[index % root.segments.size()]
	var dir: Vector3 = ((seg[1] as Vector3) - (seg[0] as Vector3)).normalized()
	return Transform3D(Basis.looking_at(-dir, Vector3.UP), (seg[0] as Vector3) + Vector3.UP * 1.0)


## Where a manual reset puts a car: on the centre line of the road nearest to `near` (shortcut roads
## included), facing the way that road runs, a little above the surface.
static func nearest_road_transform(root: TrackRoot, near: Vector3) -> Transform3D:
	var best := INF
	var best_pt := near
	var best_dir := Vector3.FORWARD
	for seg in root.segments + root.branch_segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var len2 := ab.length_squared()
		if len2 < 0.0001:
			continue
		var k := clampf(Vector3(near.x - a.x, 0.0, near.z - a.z).dot(ab) / len2, 0.0, 1.0)
		var pt := a.lerp(b, k)
		var d := Vector2(near.x - pt.x, near.z - pt.z).length()
		if d < best:
			best = d
			best_pt = pt
			best_dir = ab.normalized()
	return Transform3D(Basis.looking_at(-best_dir, Vector3.UP), best_pt + Vector3.UP * 1.0)


## {points, at}: the shortcut centre line and the index in it where checkpoint `index` sits; empty if none.
static func _branch_checkpoint(root: TrackRoot, index: int) -> Dictionary:
	for b in root.branches:
		var k := index - int(b["from"]) - 1
		if k >= 0 and k < (b["cp_at"] as Array).size():
			return {"points": b["points"], "at": int((b["cp_at"] as Array)[k])}
	return {}


static func _road_distance(segs: Array, p: Vector3) -> float:
	var flat := Vector3(p.x, 0.0, p.z)
	var best := INF
	for seg in segs:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		best = minf(best, flat.distance_to(Geometry3D.get_closest_point_to_segment(flat, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))))
	return best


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


static func _checkpoint(root: TrackRoot, index: int, pos: Vector3, basis: Basis, width: float, on_branch := false) -> void:
	var area := Area3D.new()
	area.set_meta("index", index)
	if on_branch:
		area.set_meta("branch", true)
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
