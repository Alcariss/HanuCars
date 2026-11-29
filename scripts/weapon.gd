class_name Weapon
extends RefCounted
## A held item. One per car. Subclasses implement use(); the car drops the weapon right after.
## Later weapons (shield, bomb, rocket) extend this and are listed in WeaponBox.POOL.

var id := ""
var display_name := ""


## What happens when the holder presses the weapon button.
func use(_car: RcCar) -> void:
	pass
