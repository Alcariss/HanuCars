class_name WeaponBox
extends Area3D
## A pickup box on the track. A car without a weapon that drives into it receives one and the box
## vanishes until `respawn_seconds` have passed. A car that already holds a weapon leaves it alone.

var respawn_seconds := 8.0

var _active := true
var _respawn_left := 0.0
var _visual: MeshInstance3D


## The weapon pool as data: id -> constructor and drop weight for the leader / for the last car
## (weights are interpolated by place_fraction). A new weapon is one row here.
static func pool() -> Dictionary:
	return {
		"turbo": {"make": TurboWeapon, "leader": 3.0, "last": 2.0},
		"rocket": {"make": RocketWeapon, "leader": 1.0, "last": 4.0},
		"shield": {"make": ShieldWeapon, "leader": 3.0, "last": 1.0},
		"bomb": {"make": BombWeapon, "leader": 3.0, "last": 1.0},
	}


## id -> drop weight for a car at `place_fraction` (0 = leading, 1 = last).
static func weights_for(place_fraction: float) -> Dictionary:
	var f := clampf(place_fraction, 0.0, 1.0)
	var w := {}
	var p := pool()
	for id in p:
		w[id] = lerpf(p[id]["leader"], p[id]["last"], f)
	return w


## Weapon id for a dice value in [0, 1).
static func pick_id(place_fraction: float, dice: float) -> String:
	var w := weights_for(place_fraction)
	var total := 0.0
	for id in w:
		total += w[id]
	var at := dice * total
	var last := ""
	for id in w:
		last = id
		at -= w[id]
		if at < 0.0:
			return id
	return last


static func make_weapon(id: String) -> Weapon:
	return pool()[id]["make"].new()


## Picks the weapon a box hands out; cars further back get the stronger weapons more often.
static func roll_weapon(place_fraction: float = 0.5) -> Weapon:
	return make_weapon(pick_id(place_fraction, randf()))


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
	var weapon: Weapon = roll_weapon((body as RcCar).place_fraction)
	if (body as RcCar).give_weapon(weapon):
		_respawn_left = respawn_seconds
		_set_active(false)


func _set_active(on: bool) -> void:
	_active = on
	_visual.visible = on
	# a respawned box must also notice a car that is already inside it
	set_deferred("monitoring", on)
