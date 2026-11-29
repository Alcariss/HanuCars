class_name LivingRoomTrack
extends Node3D
## First track: a giant living room. Road loop with furniture-sized obstacles outside it.

const ROAD_WIDTH := 9.0

var track: TrackRoot
var floor_material: StandardMaterial3D


static func waypoints() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var n := 16
	for i in n:
		var a := TAU * float(i) / float(n)
		var r := 1.0 + 0.10 * sin(2.0 * a + 1.0) + 0.05 * cos(3.0 * a)
		pts.append(Vector3(64.0 * r * cos(a), 0.0, 50.0 * r * sin(a)))
	return pts


func _ready() -> void:
	track = TrackBuilder.build(waypoints(), ROAD_WIDTH)
	add_child(track)
	WeaponBox.spawn_all(track)
	_add_floor()
	_add_furniture()
	_add_light()


func _add_floor() -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(400, 1, 300)
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = shape.size
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.45, 0.30)
	floor_material = m
	bm.material = m
	mi.mesh = bm
	body.add_child(mi)
	body.position = Vector3(0, -0.8, 0)
	add_child(body)


func _add_furniture() -> void:
	var items := [
		[Vector3(0, 4, 0), Vector3(30, 8, 12), Color(0.35, 0.55, 0.75)],     # sofa in the middle
		[Vector3(-100, 6, 40), Vector3(24, 12, 18), Color(0.8, 0.7, 0.5)],
		[Vector3(100, 5, -50), Vector3(18, 10, 22), Color(0.5, 0.7, 0.5)],
		[Vector3(0, 8, -85), Vector3(60, 16, 10), Color(0.7, 0.5, 0.5)],
	]
	for it in items:
		_add_block(it[0], it[1], it[2])


func _add_block(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	bm.material = m
	mi.mesh = bm
	body.add_child(mi)
	body.position = at
	add_child(body)


func _add_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = false
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.78, 0.86, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment = e
	add_child(env)
