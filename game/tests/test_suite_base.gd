class_name TestSuiteBase
extends RefCounted

var passed: int = 0
var failed: int = 0
var failures: Array[String] = []


func assert_true(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append("FAIL: " + msg)
		printerr("  [FAIL] " + msg)


func assert_false(cond: bool, msg: String) -> void:
	assert_true(not cond, msg)


func assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		var detail := "%s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)]
		failures.append("FAIL: " + detail)
		printerr("  [FAIL] " + detail)


func assert_approx(actual: float, expected: float, eps: float, msg: String) -> void:
	if absf(actual - expected) <= eps:
		passed += 1
	else:
		failed += 1
		var detail := "%s (expected=%.4f +/- %.4f, actual=%.4f)" % [msg, expected, eps, actual]
		failures.append("FAIL: " + detail)
		printerr("  [FAIL] " + detail)
