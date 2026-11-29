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


## Drift: handbrake at DRIFT_MIN_SPEED or more drives `drift` (0..1) up quickly; it falls back slowly
## after release so the slide lingers and grip returns gradually.
const DRIFT_MIN_SPEED := 6.0
const DRIFT_ENTER_RATE := 10.0    # drift per second while the handbrake holds
const DRIFT_RECOVERY_RATE := 0.4  # drift per second after release (full recovery in 2.5 s)
const DRIFT_YAW_BOOST := 0.6      # extra turn rate when fully drifting (the tail steps out)
const GRIP_RATE := 14.0           # 1/s: how fast sideways velocity is removed with full grip
const SLIDE_GRIP_RATE := 2.0      # same, fully drifting


static func next_drift(drift: float, speed: float, handbrake: bool, step: float) -> float:
	if handbrake and speed >= DRIFT_MIN_SPEED:
		return minf(drift + DRIFT_ENTER_RATE * step, 1.0)
	return maxf(drift - DRIFT_RECOVERY_RATE * step, 0.0)


## Rate (1/s) at which sideways velocity is removed. Quadratic in the recovered fraction so grip
## stays low for a noticeable while after the handbrake is released.
static func lateral_grip_rate(drift: float) -> float:
	var recovered := 1.0 - clampf(drift, 0.0, 1.0)
	return lerpf(SLIDE_GRIP_RATE, GRIP_RATE, recovered * recovered)
