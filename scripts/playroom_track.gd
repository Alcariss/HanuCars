class_name PlayroomTrack
extends LivingRoomTrack
## The playroom: the living-room loop with a detour around the toy box, three jump ramps, a shortcut
## across the rug (narrow, with a rolling ball on it) and rolling balls on the main road.

const SHORTCUT_WIDTH := 6.0
const BYPASS_FROM := 3             # the shortcut leaves waypoint 3 and rejoins at waypoint 6
const RAMPS := [{"seg": 1, "t": 0.2}, {"seg": 5, "t": 0.2}, {"seg": 10, "t": 0.2}]
const BALL_SEGMENTS := [7, 13, 14] # main-road segments with a rolling ball at 30 % of their length

var obstacles: Array[MovingObstacle] = []


static func waypoints() -> Array[Vector3]:
	var pts := LivingRoomTrack.waypoints()
	pts[4].z += 22.0      # the detour: waypoints 4 and 5 swing out around the toy box
	pts[5].z += 22.0
	return pts


## Centre line of the shortcut from waypoint 3 to waypoint 6, with the points that carry checkpoints 4 and 5.
static func shortcut_points() -> Array[Vector3]:
	var wp := waypoints()
	var pts: Array[Vector3] = [wp[BYPASS_FROM]]
	pts.append(wp[BYPASS_FROM].lerp(wp[BYPASS_FROM + 3], 0.33))
	pts.append(wp[BYPASS_FROM].lerp(wp[BYPASS_FROM + 3], 0.67))
	pts.append(wp[BYPASS_FROM + 3])
	return pts


func _ready() -> void:
	var branch := {"from": BYPASS_FROM, "points": shortcut_points(), "cp_at": [1, 2], "width": SHORTCUT_WIDTH}
	track = TrackBuilder.build(waypoints(), ROAD_WIDTH, {"ramps": RAMPS, "branches": [branch]})
	add_child(track)
	WeaponBox.spawn_all(track)
	_add_floor()
	_add_furniture()
	_add_toys()
	_add_balls()
	_add_light()
	PlayroomScenery.dress(self)


func _add_balls() -> void:
	for si in BALL_SEGMENTS:
		var seg: Array = track.segments[si]
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var side := (b - a).normalized().cross(Vector3.UP)
		_add_ball(a.lerp(b, 0.3) + Vector3.UP * MovingObstacle.RADIUS, side, 2.5, 3.0, float(si) * 0.37)
	var sp := shortcut_points()
	var mid := sp[1].lerp(sp[2], 0.5) + Vector3.UP * MovingObstacle.RADIUS
	_add_ball(mid, (sp[2] - sp[1]).normalized().cross(Vector3.UP), 1.4, 2.4, 0.0)


func _add_ball(at: Vector3, axis: Vector3, amplitude: float, period: float, phase: float) -> void:
	var ball := MovingObstacle.new()
	add_child(ball)
	ball.setup(at, axis, amplitude, period, phase)
	ball.set_skin(BallSkins.KINDS[obstacles.size() % BallSkins.KINDS.size()])
	obstacles.append(ball)


## Scattered building blocks around and inside the loop so the room looks lived in.
func _add_toys() -> void:
	var toys := [
		[Vector3(35, 3, -8), Vector3(6, 6, 6), Color(0.9, 0.3, 0.3)],
		[Vector3(-38, 3, 12), Vector3(7, 6, 7), Color(0.3, 0.7, 0.9)],
		[Vector3(-20, 2, -14), Vector3(4, 4, 4), Color(0.95, 0.85, 0.2)],
		[Vector3(-95, 3, -30), Vector3(8, 6, 8), Color(0.3, 0.8, 0.4)],
		[Vector3(95, 3, 30), Vector3(8, 6, 8), Color(0.9, 0.5, 0.2)],
		[Vector3(80, 2, -75), Vector3(6, 4, 6), Color(0.6, 0.4, 0.9)],
		[Vector3(-80, 2, 90), Vector3(6, 4, 6), Color(0.9, 0.3, 0.6)],
		[Vector3(20, 4, 115), Vector3(10, 8, 10), Color(0.3, 0.5, 0.9)],
		[Vector3(-30, 3, 112), Vector3(7, 6, 7), Color(0.95, 0.85, 0.2)],
	]
	for it in toys:
		_add_block(it[0], it[1], it[2])
