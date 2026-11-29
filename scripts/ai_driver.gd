class_name AiDriver
extends RefCounted
## Computer driver for one RcCar: steers toward the next waypoint (looking ahead once close)
## and notices when the car has stopped making progress. Pure input producer; the RaceController
## decides what to do about a stuck car.

const THROTTLE := 0.7
const LOOKAHEAD := 14.0          # metres from the target waypoint at which we aim at the one after it
const STEER_GAIN := 2.5
const STUCK_SPEED := 0.6         # m/s below which the car counts as not moving

var stuck_time := 0.0


## Throttle/steer for a car at `position` heading `heading`, aiming at waypoint `next`.
static func command(position: Vector3, heading: float, waypoints: Array[Vector3], next: int) -> Vector2:
	var n := waypoints.size()
	var aim := waypoints[next % n]
	if Vector2(position.x, position.z).distance_to(Vector2(aim.x, aim.z)) < LOOKAHEAD:
		aim = waypoints[(next + 1) % n]
	var to := aim - position
	var diff := wrapf(atan2(to.x, to.z) - heading, -PI, PI)
	return Vector2(THROTTLE, clampf(-diff * STEER_GAIN, -1.0, 1.0))


func drive(car: RcCar, waypoints: Array[Vector3], next: int, delta: float, others: Array[RcCar] = []) -> void:
	var c := command(car.global_position, car.heading, waypoints, next)
	car.set_input(c.x, c.y, false)
	if car.held_weapon != null:
		var s := AiWeaponRules.situation(car, others, absf(c.y) < AiWeaponRules.STRAIGHT_STEER)
		if AiWeaponRules.wants_to_use(car.held_weapon.id, s):
			car.use_weapon()
	stuck_time = stuck_time + delta if car.speed() < STUCK_SPEED else 0.0


func clear_stuck() -> void:
	stuck_time = 0.0
