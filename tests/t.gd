class_name T
extends RefCounted
## Minimal assertion helper handed to every test method.

var failures: Array[String] = []
var tree: SceneTree


func eq(actual, expected, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [msg, str(expected), str(actual)])


func ok(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("%s: condition was false" % msg)


func near(actual: float, expected: float, tol: float, msg: String = "") -> void:
	if absf(actual - expected) > tol:
		failures.append("%s: expected %f ± %f, got %f" % [msg, expected, tol, actual])
