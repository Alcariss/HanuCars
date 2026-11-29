class_name Standings
extends RefCounted
## Live race order. Finished cars rank by finishing place; everyone else by progress along the track.


## Player indices, best first. `finish_place` is 0 for cars still racing. Ties keep player order.
static func rank(progress: Array[float], finish_place: Array[int]) -> Array[int]:
	var order: Array[int] = []
	for i in progress.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var fa := finish_place[a]
		var fb := finish_place[b]
		if fa > 0 or fb > 0:
			return fb == 0 or (fa > 0 and fa < fb)
		if not is_equal_approx(progress[a], progress[b]):
			return progress[a] > progress[b]
		return a < b)
	return order


## Checkpoints passed plus the fraction (0..1) covered of the segment that follows the last one.
static func progress(track: TrackRoot, checkpoints_passed: int, position: Vector3) -> float:
	var seg: Array = track.segments[checkpoints_passed % track.segments.size()]
	var a: Vector3 = seg[0]
	var b: Vector3 = seg[1]
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(position.x - a.x, 0.0, position.z - a.z)
	return float(checkpoints_passed) + clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
