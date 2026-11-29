class_name RocketWeapon
extends Weapon
## Fires a Rocket from the holder's nose towards the nearest car ahead.


func _init() -> void:
	id = "rocket"
	display_name = "ROCKET"


func use(car: RcCar) -> void:
	var parent := car.get_parent()
	if parent == null:
		return
	var rocket := Rocket.new()
	parent.add_child(rocket)
	rocket.global_position = car.global_position + car.forward() * Rocket.MUZZLE_OFFSET
	rocket.launch(car)
