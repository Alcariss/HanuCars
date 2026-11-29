class_name RcCar
extends RigidBody3D
## Arcade RC car: a non-rotating sphere provides the physics, the Duplo model follows it,
## yaws with `heading` and tilts to the ground normal. Steering: input_steer > 0 turns right.

signal flipped
signal weapon_changed(weapon: Weapon)    # null when the hand became empty
signal shield_changed(on: bool)

const RADIUS := 0.4
const WHEELBASE := 1.0
const WHEEL_VISUAL_RADIUS := 0.0145 * GameConfig.GAME_SCALE
const FLIP_NORMAL_Y := 0.35        # ground normal.y below this counts as "not on its wheels"
const FLIP_TIME := 0.4             # seconds of that before `flipped` fires
const KNOCK_SPEED := 9.0           # m/s added by an explosion, away from it
const KNOCK_LIFT := 10.0           # m/s added upwards
const BRICKS_PER_BLAST := 2         # bricks a landed bomb / rocket shoots off
const SHIELD_MASS_FACTOR := 8.0    # a shielded car is this much heavier: rammers bounce off, it barely moves
const LOCKED_BRAKE_RATE := 6.0     # 1/s: a locked car (finished, or on the grid) sheds its horizontal speed this fast
const BUBBLE_RADIUS := 1.1        # visible shield sphere around the car
const LEAN_ROLL := 0.025           # rad of body roll per m/s^2 of sideways acceleration
const LEAN_PITCH := 0.012          # rad of body pitch per m/s^2 of forward acceleration
const LEAN_MAX := 0.35
const GROUND_MIN_NORMAL_Y := 0.1   # contacts steeper than this are walls, not ground

var car_id := ""
var input_throttle := 0.0
var input_steer := 0.0
var input_handbrake := false
var heading := 0.0                 # yaw (rad) around +Y; forward = (sin h, 0, cos h)
var locked := false
var drift := 0.0                   # 0 = full grip, 1 = fully sliding
var grounded := false
var ground_normal := Vector3.UP
var held_weapon: Weapon = null     # at most one
var place_fraction := 0.5          # 0 = leading, 1 = last; kept up to date by the RaceController (weapon boxes read it)
var _base_mass := 1.0              # the car's own weight class (CarCatalog), restored when a shield ends
var _boost_left := 0.0
var _shield_left := 0.0
var _shield_up := false            # last state announced through shield_changed
var _boost_speed := 1.0
var _boost_accel := 1.0

var _visual: Node3D
var _bricks: Array[MeshInstance3D] = []   # bricks that can still be shot off (the core stays)
var _bubble: MeshInstance3D
var _boost_fire: CPUParticles3D
var _engine_sound: AudioStreamPlayer3D
var _engine_pitch := 0.8
var _lean := Vector2.ZERO          # smoothed (roll, pitch) of the body, radians
var _prev_vel := Vector3.ZERO
var _wheels := {}                  # node name -> {node, rest}
var _spin := 0.0
var _bad_time := 0.0
var _flip_sent := false
var _pending_reset := false
var _reset_to := Transform3D.IDENTITY


func _init() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)
	_make_bubble()
	_boost_fire = ToyModels.fire_trail()
	add_child(_boost_fire)
	_engine_sound = AudioStreamPlayer3D.new()
	_engine_sound.name = "EngineSound"
	_engine_sound.stream = ChipSound.stream("engine")
	_engine_sound.volume_db = -16.0
	_engine_sound.unit_size = 5.0
	_engine_sound.max_distance = 45.0
	_engine_sound.pitch_scale = _engine_pitch
	add_child(_engine_sound)
	var mat := PhysicsMaterial.new()
	# Zero contact friction: the ground would otherwise eat every impulse (collisions, slides) within
	# ~0.2 s. Traction comes from DriveModel.lateral_grip_rate instead.
	mat.friction = 0.0
	mat.bounce = 0.2
	physics_material_override = mat
	mass = 1.0
	gravity_scale = 2.0
	linear_damp = 0.15
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	contact_monitor = true
	max_contacts_reported = 6
	custom_integrator = false
	can_sleep = false


func _make_bubble() -> void:
	_bubble = MeshInstance3D.new()
	_bubble.name = "ShieldBubble"
	var sm := SphereMesh.new()
	sm.radius = BUBBLE_RADIUS
	sm.height = BUBBLE_RADIUS * 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.3, 0.7, 1.0, 0.3)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.material = m
	_bubble.mesh = sm
	_bubble.visible = false
	add_child(_bubble)


func setup(id: String) -> void:
	car_id = id
	_base_mass = CarCatalog.mass_of(id)
	mass = _base_mass
	var model := CarCatalog.instantiate(id)
	if model == null:
		push_error("RcCar.setup: cannot build car '%s': %s" % [id, CarCatalog.last_error])
		return
	_visual = Node3D.new()
	_visual.top_level = true
	_visual.add_child(model)
	add_child(_visual)
	_collect_bricks(model)
	for w in CarCatalog.WHEEL_NAMES:
		for part in ["_tyre", "_hub"]:
			var node_name: String = w + part
			var n := model.find_child(node_name, true, false) as Node3D
			_wheels[node_name] = {"node": n, "rest": n.transform.basis}


func _collect_bricks(model: Node3D) -> void:
	_bricks.clear()
	var core: MeshInstance3D = null
	var core_vol := -1.0
	for c in model.get_children():
		if c is MeshInstance3D and c.name.begins_with("brick_"):
			_bricks.append(c)
			var sz: Vector3 = (c as MeshInstance3D).mesh.get_aabb().size
			if sz.x * sz.y * sz.z > core_vol:
				core_vol = sz.x * sz.y * sz.z
				core = c
	_bricks.erase(core)    # the biggest piece is the chassis: it never comes off


## How many bricks can still be shot off this car.
func bricks_left() -> int:
	return _bricks.size()


## World height of the top of the car's highest remaining body piece.
func highest_brick_y() -> float:
	var top := -INF
	for c in _visual.get_child(0).get_children():
		if c is MeshInstance3D and c.name.begins_with("brick_"):
			top = maxf(top, (c.global_transform * (c as MeshInstance3D).mesh.get_aabb()).end.y)
	return top


## Shoots the `count` highest remaining bricks off the car; they become BrickDebris in the car's world.
func shed_bricks(count: int, origin: Vector3) -> void:
	var world := get_parent()
	if world == null:
		return
	for i in count:
		if _bricks.is_empty():
			return
		var best := 0
		for k in _bricks.size():
			if _top_of(_bricks[k]) > _top_of(_bricks[best]):
				best = k
		var brick: MeshInstance3D = _bricks[best]
		_bricks.remove_at(best)
		BrickDebris.shoot_off(brick, world, origin, GameConfig.GAME_SCALE, self)


func _top_of(b: MeshInstance3D) -> float:
	return (b.global_transform * b.mesh.get_aabb()).end.y


func set_input(throttle: float, steer: float, handbrake: bool) -> void:
	input_throttle = clampf(throttle, -1.0, 1.0)
	input_steer = clampf(steer, -1.0, 1.0)
	input_handbrake = handbrake


## Gives the car a weapon if its hand is empty. Returns whether it was taken.
func give_weapon(w: Weapon) -> bool:
	if held_weapon != null:
		return false
	held_weapon = w
	weapon_changed.emit(w)
	return true


## Uses and drops the held weapon (no-op when empty).
func use_weapon() -> void:
	if held_weapon == null:
		return
	var w := held_weapon
	held_weapon = null
	weapon_changed.emit(null)
	w.use(self)


## The hit effect of explosive weapons (rocket, bomb): throws the car away from `origin`.
## Goes through apply_hit, so a shield absorbs it. Returns true if the shield absorbed it.
func knock_back(origin: Vector3, speed_change: float = KNOCK_SPEED, bricks: int = BRICKS_PER_BLAST) -> bool:
	var away := global_position - origin
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	var absorbed := apply_hit((away * speed_change + Vector3.UP * KNOCK_LIFT) * mass)
	if not absorbed:
		shed_bricks(bricks, origin)
	return absorbed


## Shield API for weapons (bomb, rocket):
##   is_shielded()        -> whether a shield is up right now
##   apply_hit(impulse)   -> true if the shield absorbed the hit (shield pops, nothing else happens);
##                           false if the hit landed (impulse applied to the car). Weapons call this
##                           instead of touching the car's velocity directly.
func is_shielded() -> bool:
	return _shield_left > 0.0


func apply_hit(impulse: Vector3) -> bool:
	if is_shielded():
		_set_shield(0.0)
		return true
	apply_central_impulse(impulse)
	return false


## Raises (or renews) the shield for `seconds`.
func activate_shield(seconds: float) -> void:
	_set_shield(seconds)


func _set_shield(seconds: float) -> void:
	_shield_left = seconds
	mass = SHIELD_MASS_FACTOR if seconds > 0.0 else _base_mass
	if _shield_up != is_shielded():
		_shield_up = is_shielded()
		_bubble.visible = _shield_up
		shield_changed.emit(_shield_up)


## Temporarily multiplies the speed cap and acceleration.
func boost(seconds: float, speed_factor: float, accel_factor: float) -> void:
	_boost_left = seconds
	_boost_speed = speed_factor
	_boost_accel = accel_factor


func lock() -> void:
	locked = true


func unlock() -> void:
	locked = false


func model_root() -> Node3D:
	return _visual


func forward() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


func speed() -> float:
	return linear_velocity.dot(forward())


func is_upright() -> bool:
	return not grounded or ground_normal.y > FLIP_NORMAL_Y


func reset_to(t: Transform3D) -> void:
	_reset_to = t
	_pending_reset = true


func wheel_basis(node_name: String) -> Basis:
	return (_wheels[node_name]["node"] as Node3D).transform.basis


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _pending_reset:
		_pending_reset = false
		state.transform = Transform3D(Basis.IDENTITY, _reset_to.origin)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		var f := _reset_to.basis.z
		heading = atan2(f.x, f.z)
		_bad_time = 0.0
		_flip_sent = false
		drift = 0.0
		grounded = false
		ground_normal = Vector3.UP
		return
	var step := state.step
	# ground normal from sphere contacts
	var n := Vector3.ZERO
	for i in state.get_contact_count():
		var cn := state.get_contact_local_normal(i)
		if cn.y > GROUND_MIN_NORMAL_Y:
			n += cn
	grounded = n.length() > 0.001
	ground_normal = n.normalized() if grounded else Vector3.UP
	var fwd := forward()
	if grounded:
		fwd = (fwd - ground_normal * fwd.dot(ground_normal)).normalized()
	var v := state.linear_velocity
	var fwd_speed := v.dot(fwd)
	var max_speed := DriveModel.MAX_SPEED
	var accel_factor := 1.0
	if _shield_left > 0.0:
		_shield_left -= step
		if _shield_left <= 0.0:
			_set_shield(0.0)
	if _boost_left > 0.0:
		_boost_left -= step
		max_speed *= _boost_speed
		accel_factor = _boost_accel
	if locked:
		var keep := exp(-LOCKED_BRAKE_RATE * step)
		state.linear_velocity.x *= keep
		state.linear_velocity.z *= keep
	if grounded and not locked:
		var f := DriveModel.engine_force(input_throttle, fwd_speed, max_speed)
		state.apply_central_force(fwd * f * accel_factor * mass)
		var right := fwd.cross(ground_normal).normalized()
		var lat := v.dot(right)
		drift = DriveModel.next_drift(drift, fwd_speed, input_handbrake, step)
		var grip := DriveModel.lateral_grip_rate(drift)
		state.linear_velocity -= right * lat * clampf(grip * step, 0.0, 1.0)
		var angle := DriveModel.steer_angle(input_steer, fwd_speed)
		heading -= tan(angle) * fwd_speed / WHEELBASE * step * (1.0 + DriveModel.DRIFT_YAW_BOOST * drift)
	# hard speed cap along the heading
	var s := state.linear_velocity.dot(fwd)
	if s > max_speed:
		state.linear_velocity -= fwd * (s - max_speed)
	# flip detection
	if grounded and ground_normal.y <= FLIP_NORMAL_Y:
		_bad_time += step
		if _bad_time >= FLIP_TIME and not _flip_sent:
			_flip_sent = true
			flipped.emit()
	else:
		_bad_time = 0.0
		if grounded:
			_flip_sent = false


func _ready() -> void:
	_engine_sound.play()


func _process(delta: float) -> void:
	var revs := clampf(absf(speed()) / DriveModel.MAX_SPEED, 0.0, 1.4) + 0.15 * absf(input_throttle)
	_engine_pitch = lerpf(_engine_pitch, 0.8 + 1.6 * revs, clampf(delta * 8.0, 0.0, 1.0))
	_engine_sound.pitch_scale = _engine_pitch
	_boost_fire.emitting = _boost_left > 0.0
	_boost_fire.position = -forward() * 0.7 + Vector3(0, -0.15, 0)
	if _visual == null:
		return
	var up := ground_normal if grounded else Vector3.UP
	var fwd := forward()
	var target := Basis.looking_at(-fwd, up)
	var right := fwd.cross(up).normalized()
	var acc := (linear_velocity - _prev_vel) / maxf(delta, 0.0001)
	_prev_vel = linear_velocity
	var want := Vector2(-acc.dot(right) * LEAN_ROLL, acc.dot(fwd) * LEAN_PITCH)
	want = want.clampf(-LEAN_MAX, LEAN_MAX)
	_lean = _lean.lerp(want, clampf(delta * 8.0, 0.0, 1.0))
	target = Basis(fwd, _lean.x) * Basis(right, _lean.y) * target
	var cur := _visual.global_transform.basis.get_rotation_quaternion()
	var q := cur.slerp(target.get_rotation_quaternion(), clampf(delta * 12.0, 0.0, 1.0))
	_visual.global_transform = Transform3D(Basis(q), global_position - up * RADIUS)
	_spin += speed() * delta / WHEEL_VISUAL_RADIUS
	var steer := -DriveModel.steer_angle(input_steer, speed())
	for node_name in _wheels:
		var entry: Dictionary = _wheels[node_name]
		var is_front: bool = node_name.begins_with("wheel_F")
		var b := Basis(Vector3.RIGHT, _spin)
		if is_front:
			b = Basis(Vector3.UP, steer) * b
		(entry["node"] as Node3D).transform.basis = b * (entry["rest"] as Basis)
