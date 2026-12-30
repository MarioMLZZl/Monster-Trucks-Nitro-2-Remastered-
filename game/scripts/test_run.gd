class_name TestRun
extends Node
## Automatic check of the whole game. Drives with TestDriver, never saves.
##   godot --path . -- --test [folder for pictures]

var main: Node
var ui: Ui
var sprint := 1
var driving := false
var _style := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.read_only = true
	run.call_deferred()


func steer() -> Vector2:
	var s: Array = TestDriver.STYLES[_style]
	return TestDriver.steer(main.race.truck, main.race.rival, s[0], s[2], s[3])


func run() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--test")
	var folder: String = a[i + 1] if i + 1 < a.size() and a[i + 1] != "-" else ""
	# An exported game has no tools folder: the plan can come from outside.
	var plan := load(a[i + 2] if i + 2 < a.size() else "res://tools/full_test.gd") as GDScript
	if plan:
		await plan.new().run(self, folder)
	get_tree().quit()
