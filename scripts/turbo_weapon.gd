class_name TurboWeapon
extends Weapon
## Briefly lifts the car's speed cap and boosts acceleration.

const DURATION := 2.0
const SPEED_FACTOR := 1.6     # speed cap multiplier while boosting
const ACCEL_FACTOR := 2.0


func _init() -> void:
	id = "turbo"
	display_name = "TURBO"


func use(car: RcCar) -> void:
	car.boost(DURATION, SPEED_FACTOR, ACCEL_FACTOR)
