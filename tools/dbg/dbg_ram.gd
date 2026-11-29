extends SceneTree
# Debug helper (not a test). godot --headless --path . -s tools/dbg/dbg_ram.gd -- <friction> <lateral_rate_scale>

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var fric := float(args[0]) if args.size() > 0 else -1.0
	var world := Node3D.new()
	var fb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new(); bx.size = Vector3(400, 1, 400); cs.shape = bx
	fb.add_child(cs); fb.position = Vector3(0, -0.5, 0)
	world.add_child(fb)
	var a := RcCar.new(); var b := RcCar.new()
	world.add_child(a); world.add_child(b)
	root.add_child(world)
	a.setup("car9"); b.setup("car2")
	if fric >= 0.0:
		a.physics_material_override.friction = fric
		b.physics_material_override.friction = fric
	a.global_position = Vector3(0, 0.5, -20); b.global_position = Vector3(0, 0.5, 6)
	Engine.time_scale = 4.0
	a.set_input(1.0, 0.0, false)
	var hit := false
	var t0 := -1
	for f in 120 * 6:
		await physics_frame
		if not hit and a.global_position.distance_to(b.global_position) < 1.3:
			hit = true; t0 = f
			print("IMPACT  a.speed=%.2f  b.speed=%.2f" % [a.speed(), b.speed()])
			a.set_input(0.0, 0.0, false)   # driver lifts off at impact
		if hit and (f - t0) % 12 == 0 and (f - t0) <= 144:
			print("t+%.2fs  a.v=%.2f  b.v=%.2f  gap=%.2f" % [(f - t0) / 120.0, a.linear_velocity.z, b.linear_velocity.z, b.global_position.z - a.global_position.z])
	Engine.time_scale = 1.0
	quit()
