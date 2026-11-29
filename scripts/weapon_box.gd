class_name WeaponBox
extends Area3D
## A pickup box on the track. A car without a weapon that drives into it receives one and the box
## vanishes until `respawn_seconds` have passed. A car that already holds a weapon leaves it alone.

var respawn_seconds := 8.0

var _active := true
var _respawn_left := 0.0
var _visual: MeshInstance3D


## Picks the weapon a box hands out: uniform over the pool. Later tickets add weapons here
## (and ticket 08 weights the choice by race position).
static func roll_weapon() -> Weapon:
	var pool: Array[Weapon] = [TurboWeapon.new(), RocketWeapon.new(), ShieldWeapon.new(), BombWeapon.new()]
	return pool.pick_random()


## Adds one box per spot in the track data.
static func spawn_all(track: TrackRoot) -> void:
	for p in track.weapon_spots:
		var b := WeaponBox.new()
		track.add_child(b)
		b.position = p + Vector3.UP * 0.6


func is_active() -> bool:
	return _active


func _init() -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 1.6, 1.6)
	cs.shape = shape
	add_child(cs)
	_visual = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 1.2, 1.2)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.8, 0.1)
	m.emission_enabled = true
	m.emission = Color(0.6, 0.4, 0.0)
	bm.material = m
	_visual.mesh = bm
	add_child(_visual)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _active:
		_visual.rotate_y(delta * 1.5)
		return
	_respawn_left -= delta
	if _respawn_left <= 0.0:
		_set_active(true)


func _on_body_entered(body: Node3D) -> void:
	if not _active or not (body is RcCar):
		return
	var weapon: Weapon = roll_weapon()
	if (body as RcCar).give_weapon(weapon):
		_respawn_left = respawn_seconds
		_set_active(false)


func _set_active(on: bool) -> void:
	_active = on
	_visual.visible = on
	# a respawned box must also notice a car that is already inside it
	set_deferred("monitoring", on)
