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


func test_handbrake_reduces_grip(t: T) -> void:
	t.ok(DriveModel.lateral_grip(8.0, true) <= 0.3, "handbrake grip <= 0.3")
	t.ok(DriveModel.lateral_grip(8.0, false) > DriveModel.lateral_grip(8.0, true), "grip higher without handbrake")
