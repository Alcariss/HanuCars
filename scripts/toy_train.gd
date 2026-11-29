class_name ToyTrain
extends Node3D
## A toy train that circles the room on an elliptical rail loop (scenery only, no collision).

const RATE := 0.07          # radians of the loop per second
const WAGON_GAP := 0.075    # radians between coaches

var radius_x := 160.0
var radius_z := 125.0
var _phase := 0.0
var _coaches: Array[Node3D] = []


func _ready() -> void:
	var colors := [Color(0.85, 0.2, 0.2), Color(0.95, 0.8, 0.2), Color(0.25, 0.6, 0.85), Color(0.3, 0.75, 0.4)]
	for i in colors.size():
		var coach := Node3D.new()
		_box(coach, Vector3(0, 1.6, 0), Vector3(3.0, 2.2, 6.0 if i > 0 else 7.0), colors[i])
		_box(coach, Vector3(0, 0.5, 0), Vector3(3.4, 0.5, 6.4), Color(0.25, 0.25, 0.28))
		if i == 0:
			var chimney := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.6
			cm.bottom_radius = 0.7
			cm.height = 2.0
			cm.material = _mat(Color(0.15, 0.15, 0.18))
			chimney.mesh = cm
			chimney.position = Vector3(0, 3.6, -2.0)
			coach.add_child(chimney)
		add_child(coach)
		_coaches.append(coach)
	_place()


func _process(delta: float) -> void:
	_phase += RATE * delta
	_place()


func engine_position() -> Vector3:
	return _coaches[0].global_position if not _coaches.is_empty() else global_position


func _point(a: float) -> Vector3:
	return Vector3(radius_x * cos(a), 0.0, radius_z * sin(a))


func _place() -> void:
	for i in _coaches.size():
		var a := _phase - WAGON_GAP * i
		var p := _point(a)
		var tangent := (_point(a + 0.01) - p).normalized()
		_coaches[i].transform = Transform3D(Basis.looking_at(tangent, Vector3.UP), p)


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(color)
	mi.mesh = bm
	mi.position = at
	parent.add_child(mi)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m
