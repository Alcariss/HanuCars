class_name DriveModel
extends RefCounted
## Pure arcade driving rules. `speed` is signed forward speed in m/s (game-world units).

const MAX_SPEED := 14.0
const MAX_STEER := 0.6          # radians at standstill
const ACCEL := 30.0             # N per kg-ish, tuned by feel in RcCar
const BRAKE := 45.0
const REVERSE_MAX_SPEED := 5.0
const STOPPED := 0.5            # below this forward speed negative throttle means reverse


static func engine_force(throttle: float, speed: float, max_speed: float = MAX_SPEED) -> float:
	throttle = clampf(throttle, -1.0, 1.0)
	if throttle >= 0.0:
		var headroom := clampf(1.0 - maxf(speed, 0.0) / max_speed, 0.0, 1.0)
		return throttle * ACCEL * headroom
	if speed > STOPPED:
		return throttle * BRAKE
	var reverse_headroom := clampf(1.0 - absf(minf(speed, 0.0)) / REVERSE_MAX_SPEED, 0.0, 1.0)
	return throttle * ACCEL * 0.5 * reverse_headroom


static func steer_angle(steer_input: float, speed: float) -> float:
	var s := clampf(steer_input, -1.0, 1.0)
	var factor := 1.0 - 0.7 * clampf(absf(speed) / MAX_SPEED, 0.0, 1.0)
	return s * MAX_STEER * factor


static func lateral_grip(speed: float, handbrake: bool) -> float:
	var base := 0.9
	if handbrake:
		return 0.25
	return base
