class_name Rocket
extends Node3D
## A flying rocket. Locks on to the nearest car ahead of its owner when launched and homes in on it;
## with no such car it flies straight until MAX_RANGE is used up. Never hits its owner.

const SPEED := 30.0          # m/s
const MAX_RANGE := 80.0      # metres flown before it disappears
const HIT_RADIUS := 1.2      # centre distance that counts as a hit
const MUZZLE_OFFSET := 1.5   # spawn distance in front of the owner

var _owner_car: RcCar
var _target: RcCar
var _direction := Vector3.FORWARD
var _travelled := 0.0
var _launched := false


func _init() -> void:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.8
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.2, 0.1)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.4, 0.0)
	mesh.material = m
	mi.mesh = mesh
	mi.rotation.x = PI * 0.5   # capsule points along local z
	add_child(mi)


func launch(owner_car: RcCar) -> void:
	_owner_car = owner_car
	_direction = owner_car.forward()
	_target = _nearest_car_ahead()
	_launched = true


func _nearest_car_ahead() -> RcCar:
	var best: RcCar = null
	var best_d := MAX_RANGE
	if get_parent() == null:
		return null
	for c in get_parent().get_children():
		if not (c is RcCar) or c == _owner_car:
			continue
		var offset: Vector3 = c.global_position - _owner_car.global_position
		offset.y = 0.0
		if offset.dot(_direction) <= 0.0:
			continue
		if offset.length() < best_d:
			best_d = offset.length()
			best = c
	return best


func _physics_process(delta: float) -> void:
	if not _launched:
		return
	if _target != null and is_instance_valid(_target):
		_direction = (_target.global_position - global_position).normalized()
	var step := SPEED * delta
	global_position += _direction * step
	_travelled += step
	if _direction.length() > 0.0:
		look_at(global_position + _direction, Vector3.UP)
	var victim := _first_car_in_reach()
	if victim != null:
		victim.knock_back(global_position)
		Explosion.spawn(get_parent(), global_position)
		queue_free()
	elif _travelled >= MAX_RANGE:
		queue_free()


func _first_car_in_reach() -> RcCar:
	for c in get_parent().get_children():
		if c is RcCar and c != _owner_car and c.global_position.distance_to(global_position) < HIT_RADIUS:
			return c
	return null
