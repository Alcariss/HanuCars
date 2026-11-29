class_name MovingObstacle
extends Area3D
## A toy ball that rolls back and forth along `axis`. It is not solid: a car that touches it is
## thrown away from it (RcCar.knock_back), so it can never wedge a car against a wall.

const RADIUS := 1.2
const HIT_RADIUS := 1.6

var knock_speed := 6.0
var skin := ""                   # BallSkins kind painted on the ball

var _origin := Vector3.ZERO
var _axis := Vector3.RIGHT
var _amplitude := 0.0
var _period := 1.0
var _clock := 0.0
var _visual: MeshInstance3D


func _init() -> void:
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = HIT_RADIUS
	cs.shape = shape
	add_child(cs)
	_visual = MeshInstance3D.new()
	_visual.name = "Visual"
	var sm := SphereMesh.new()
	sm.radius = RADIUS
	sm.height = RADIUS * 2.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.25, 0.2)
	sm.material = m
	_visual.mesh = sm
	add_child(_visual)
	body_entered.connect(_on_body_entered)


## Paints one of the BallSkins on the ball.
func set_skin(kind: String) -> void:
	skin = kind
	var m := ((_visual.mesh as SphereMesh).material as StandardMaterial3D)
	m.albedo_color = Color.WHITE
	m.albedo_texture = BallSkins.texture(kind)
	m.roughness = 0.35 if kind == "bowling" else 0.8


## The ball swings `amplitude` metres either side of `origin` along `axis`, one full cycle per `period` seconds.
func setup(origin: Vector3, axis: Vector3, amplitude: float, period: float, phase: float) -> void:
	_origin = origin
	_axis = axis.normalized()
	_amplitude = amplitude
	_period = period
	_clock = phase * period
	position = _position_at(_clock)


func _position_at(time: float) -> Vector3:
	return _origin + _axis * _amplitude * sin(TAU * time / _period)


func _physics_process(delta: float) -> void:
	_clock += delta
	position = _position_at(_clock)
	var roll_axis := _axis.cross(Vector3.UP)
	_visual.rotate(roll_axis.normalized(), -_amplitude * TAU / _period * cos(TAU * _clock / _period) * delta / RADIUS)


func _on_body_entered(body: Node3D) -> void:
	if body is RcCar:
		(body as RcCar).knock_back(global_position, knock_speed, 0)
