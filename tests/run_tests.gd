extends SceneTree
## Ejecuta las pruebas automáticas sin interfaz:
##   godot --headless --path . --script res://tests/run_tests.gd
## Termina con código 0 si todo pasa y 1 si algo falla.

const SUITES := [
	"res://tests/test_validators.gd",
	"res://tests/test_data.gd",
	"res://tests/test_session.gd",
	"res://tests/test_letters.gd",
	"res://tests/test_art.gd",
]


func _init() -> void:
	var total_checks := 0
	var total_failures := 0
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			print("ERROR  %s: no se pudo cargar" % path)
			total_failures += 1
			continue
		var suite: RefCounted = script.new()
		suite.run()
		total_checks += suite.checks
		total_failures += suite.failures.size()
		print("%s  %s: %d comprobaciones, %d fallos" % ["OK   " if suite.failures.is_empty() else "FALLA", path.get_file(), suite.checks, suite.failures.size()])
		for failure in suite.failures:
			print("    - %s" % failure)
	print("Total: %d comprobaciones, %d fallos" % [total_checks, total_failures])
	quit(1 if total_failures > 0 else 0)
