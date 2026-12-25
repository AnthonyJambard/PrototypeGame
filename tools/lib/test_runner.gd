extends SceneTree
## Runs every `test_*` method of one test script. Used by run_tests.sh.
##
## A test fails on a failed `assert()`, a script error or `push_error()`.
## Optional methods: `before_each()` and `after_each()`. Tests can use `await`.


class ErrorCounter extends Logger:
	var _mutex := Mutex.new()
	var _count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_count += 1
		_mutex.unlock()

	func count() -> int:
		_mutex.lock()
		var value := _count
		_mutex.unlock()
		return value


var _errors := ErrorCounter.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.add_logger(_errors)
	var path := OS.get_cmdline_user_args()[0]
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_finish(1, "Cannot load %s" % path)
		return

	var names: Array[String] = []
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method.name
		if method_name.begins_with("test_") and not names.has(method_name):
			names.append(method_name)
	if names.is_empty():
		_finish(1, "No test_* methods in %s" % path)
		return

	var failed := 0
	for method_name in names:
		if not await _run_test(script, method_name):
			failed += 1
	if failed > 0:
		_finish(1, "%d of %d tests failed" % [failed, names.size()])
	else:
		_finish(0, "TESTS_OK %d" % names.size())


## Each test gets a new instance. A Node test is added to the scene tree.
func _run_test(script: GDScript, method_name: String) -> bool:
	var errors_before := _errors.count()
	var instance: Object = script.new()
	if instance is Node:
		root.add_child(instance)
	if instance.has_method(&"before_each"):
		await instance.call(&"before_each")
	await instance.call(method_name)
	if instance.has_method(&"after_each"):
		await instance.call(&"after_each")
	if instance is Node:
		instance.queue_free()
		await process_frame
	elif not instance is RefCounted:
		instance.free()
	var passed := _errors.count() == errors_before
	print("  %s %s" % ["ok  " if passed else "FAIL", method_name])
	return passed


func _finish(code: int, message: String) -> void:
	print(message)
	OS.remove_logger(_errors)
	quit(code)
