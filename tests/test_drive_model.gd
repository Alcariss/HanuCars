extends RefCounted


func test_engine_force_zero_at_max_speed(t: T) -> void:
	t.eq(DriveModel.engine_force(1.0, DriveModel.MAX_SPEED), 0.0, "force at max speed")


func test_engine_force_positive_when_slow(t: T) -> void:
	t.ok(DriveModel.engine_force(1.0, 1.0) > 0.0, "positive force at 1 m/s")


func test_engine_force_falls_with_speed(t: T) -> void:
	t.ok(DriveModel.engine_force(1.0, 2.0) > DriveModel.engine_force(1.0, 10.0), "force decreases with speed")


func test_reverse_when_negative_throttle_and_stopped(t: T) -> void:
	t.ok(DriveModel.engine_force(-1.0, 0.0) < 0.0, "reverse force when stopped")


func test_brake_when_negative_throttle_while_moving_forward(t: T) -> void:
	t.ok(DriveModel.engine_force(-1.0, 8.0) < 0.0, "braking force while moving forward")


func test_steer_decreases_with_speed(t: T) -> void:
	t.ok(absf(DriveModel.steer_angle(1.0, 0.0)) > absf(DriveModel.steer_angle(1.0, DriveModel.MAX_SPEED)), "steer shrinks at speed")


func test_steer_max_at_standstill(t: T) -> void:
	t.near(DriveModel.steer_angle(1.0, 0.0), 0.6, 0.0001, "max steer")


func test_steer_is_symmetric(t: T) -> void:
	t.eq(DriveModel.steer_angle(-1.0, 7.0), -DriveModel.steer_angle(1.0, 7.0), "symmetry")


func test_drift_builds_with_handbrake_at_speed_and_recovers_slowly(t: T) -> void:
	var d := 0.0
	for i in 12:
		d = DriveModel.next_drift(d, 8.0, true, 1.0 / 60.0)
	t.eq(d, 1.0, "drift saturates")
	for i in 30:
		d = DriveModel.next_drift(d, 8.0, false, 1.0 / 60.0)
	t.ok(d > 0.5 and d < 1.0, "half a second after release drift is only partly gone: %f" % d)
	t.eq(DriveModel.next_drift(0.0, 2.0, true, 1.0), 0.0, "no drift when slow")


func test_drift_lowers_grip(t: T) -> void:
	t.ok(DriveModel.lateral_grip_rate(1.0) < 0.2 * DriveModel.lateral_grip_rate(0.0), "sliding grip well below full grip")
	t.ok(DriveModel.lateral_grip_rate(0.5) < DriveModel.lateral_grip_rate(0.0), "monotonic")
