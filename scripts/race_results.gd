class_name RaceResults
extends RefCounted
## The outcome of a race as plain data: one row per car, best first. No nodes, no screen.


## `order` lists car indices best first; `finish_time` and `best_lap` are indexed by car and
## negative when the car did not finish / completed no lap. Rows: place, car, total, best_lap, fastest.
static func build(order: Array[int], finish_time: Array[float], best_lap: Array[float]) -> Array[Dictionary]:
	var fastest := INF
	for car in order:
		if best_lap[car] > 0.0:
			fastest = minf(fastest, best_lap[car])
	var rows: Array[Dictionary] = []
	for i in order.size():
		var car := order[i]
		rows.append({
			"place": i + 1,
			"car": car,
			"total": finish_time[car],
			"best_lap": best_lap[car],
			"fastest": best_lap[car] > 0.0 and is_equal_approx(best_lap[car], fastest),
		})
	return rows
