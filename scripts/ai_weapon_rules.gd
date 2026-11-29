class_name AiWeaponRules
extends RefCounted
## When a computer car presses its weapon button: one small decision per weapon kind, over a
## `situation` (see situation()). To support a new weapon, add one rule function and one RULES row.

const STRAIGHT_STEER := 0.25      # |steer| below this counts as driving straight
const FRONT_CONE := 0.7           # cos of the half-angle in which a car counts as "ahead"
const TURBO_CLEAR := 12.0         # metres of free road ahead needed for a turbo
const ROCKET_MIN := 5.0           # closer than this the rocket spawns inside the target
const ROCKET_RANGE := 45.0        # a target further away than this is left alone (Rocket.MAX_RANGE is 80)
const SHIELD_CLOSE := 10.0        # an opponent this close behind makes the shield worthwhile
const BOMB_RANGE := 14.0          # an opponent this close behind steps on a bomb dropped now
const THREAT_RANGE := 40.0        # an opponent holding rocket/bomb this close behind makes it worthwhile


## rule per weapon id: Callable(situation) -> bool
static func _rules() -> Dictionary:
	return {
		"turbo": func(s: Dictionary) -> bool: return s["straight"] and s["ahead"] > TURBO_CLEAR,
		"rocket": func(s: Dictionary) -> bool: return s["ahead"] >= ROCKET_MIN and s["ahead"] <= ROCKET_RANGE,
		"bomb": func(s: Dictionary) -> bool: return s["behind"] < BOMB_RANGE,
		"shield": func(s: Dictionary) -> bool: return s["behind"] < SHIELD_CLOSE or (s["armed_behind"] and s["behind"] < THREAT_RANGE),
	}


static func wants_to_use(weapon_id: String, s: Dictionary) -> bool:
	var rules := _rules()
	return rules.has(weapon_id) and rules[weapon_id].call(s)


## What the car can see: distance to the nearest car in front (cone) and behind (opposite cone),
## whether it is driving straight, and whether the nearest car behind holds a rocket/bomb.
static func situation(car: RcCar, others: Array[RcCar], straight: bool) -> Dictionary:
	var ahead := INF
	var behind := INF
	var armed_behind := false
	var fwd := car.forward()
	for o in others:
		if o == car:
			continue
		var offset := o.global_position - car.global_position
		offset.y = 0.0
		var d := offset.length()
		if d < 0.01:
			continue
		var c := offset.dot(fwd) / d
		if c >= FRONT_CONE:
			ahead = minf(ahead, d)
		elif c <= -FRONT_CONE and d < behind:
			behind = d
			armed_behind = o.held_weapon != null and o.held_weapon.id in ["rocket", "bomb"]
	return {"ahead": ahead, "behind": behind, "straight": straight, "armed_behind": armed_behind}
