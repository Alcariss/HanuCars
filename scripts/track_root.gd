class_name TrackRoot
extends Node3D
## A built track: geometry plus the data other systems need (waypoints, checkpoints).

signal checkpoint_passed(index: int, body: Node3D)

var waypoints: Array[Vector3] = []
var width := 8.0
var walls: Array = []      # [[a: Vector3, b: Vector3], ...] edge polylines (both sides)
var segments: Array = []   # [[from: Vector3, to: Vector3], ...], closed loop
var checkpoint_count := 0
var weapon_spots: Array[Vector3] = []   # where weapon boxes go (on the road surface)
var ramps: Array = []      # [{start: Vector3, dir: Vector3, length: float}]: jump ramps on the main road
var branches: Array = []   # shortcuts, see TrackBuilder.build
var branch_segments: Array = []   # [[a, b], ...] centre lines of all shortcut roads


## The path a computer car follows for one lap: {points, cp_index}. `cp_index[i]` is where checkpoint i
## sits in `points`. With `shortcut`, a branch replaces the main-road waypoints it bypasses
## (their checkpoints sit on the branch instead).
func ai_route(shortcut: bool) -> Dictionary:
	var pts: Array[Vector3] = []
	var cp_index: Array[int] = []
	cp_index.resize(waypoints.size())
	var i := 0
	while i < waypoints.size():
		pts.append(waypoints[i])
		cp_index[i] = pts.size() - 1
		var branch := _branch_from(i) if shortcut else {}
		if branch.is_empty():
			i += 1
			continue
		var base := pts.size() - 1
		var bp: Array = branch["points"]
		for k in range(1, bp.size() - 1):
			pts.append(bp[k])
		var cp_at: Array = branch["cp_at"]
		for j in cp_at.size():
			cp_index[int(branch["from"]) + 1 + j] = base + int(cp_at[j])
		i = int(branch["to"])
	return {"points": pts, "cp_index": cp_index}


func _branch_from(index: int) -> Dictionary:
	for b in branches:
		if int(b["from"]) == index:
			return b
	return {}
