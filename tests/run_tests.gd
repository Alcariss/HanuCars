extends SceneTree
## Run: godot --headless --path . -s tests/run_tests.gd [-- filter]
## Discovers tests/test_*.gd, awaits every method named test_*(t: T), exits 1 on any failure.


func _initialize() -> void:
	# Watchdog: a hung test must not hang the whole run.
	create_timer(280.0, true, false, true).timeout.connect(func():
		print("FAIL  watchdog: tests did not finish in 280 s")
		quit(1))
	_run.call_deferred()


func _run() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	var total := 0
	var failed := 0
	var dir := DirAccess.open("res://tests")
	var files: Array[String] = []
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd") and (filter == "" or filter in f):
			files.append(f)
	files.sort()
	for f in files:
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			print("FAIL  %s  could not be loaded (script error)" % f)
			failed += 1
			total += 1
			continue
		var suite = script.new()
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			var t := T.new()
			t.tree = self
			total += 1
			await suite.call(name, t)
			if t.failures.is_empty():
				print("PASS  %s::%s" % [f, name])
			else:
				failed += 1
				for msg in t.failures:
					print("FAIL  %s::%s  %s" % [f, name, msg])
	print("---- %d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 else 0)
