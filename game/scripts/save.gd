extends Node
## Progress and settings, kept in user://save.cfg.

const PATH := "user://save.cfg"

var money := 0
var trophies := {} # scene -> 0..3 sprints won
var awards: Array = [] # numbers of the awards won
var best := {} # scene -> up to three best times
var sound := true
var tilt_steering := true
var tilt_strength := 1.0
var flip_buttons := true
var shadows := true
## Every track open and free, to try them all. Progress is still recorded.
var open_all := false
## Whether the bonus FORMULA truck has been purchased.
var formula_unlocked := false
## Tests set this so that they never touch the player's progress.
var read_only := false


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	money = c.get_value("progress", "money", 0)
	trophies = c.get_value("progress", "trophies", {})
	best = c.get_value("progress", "best", {})
	awards = c.get_value("progress", "awards", [])
	sound = c.get_value("settings", "sound", true)
	tilt_steering = c.get_value("settings", "tilt_steering", true)
	tilt_strength = c.get_value("settings", "tilt_strength", 1.0)
	flip_buttons = c.get_value("settings", "flip_buttons", true)
	shadows = c.get_value("settings", "shadows", true)
	open_all = c.get_value("settings", "open_all", false)
	formula_unlocked = c.get_value("progress", "formula_unlocked", false)


func store() -> void:
	if read_only:
		return
	var c := ConfigFile.new()
	c.set_value("progress", "money", money)
	c.set_value("progress", "trophies", trophies)
	c.set_value("progress", "best", best)
	c.set_value("progress", "awards", awards)
	c.set_value("settings", "sound", sound)
	c.set_value("settings", "tilt_steering", tilt_steering)
	c.set_value("settings", "tilt_strength", tilt_strength)
	c.set_value("settings", "flip_buttons", flip_buttons)
	c.set_value("settings", "shadows", shadows)
	c.set_value("settings", "open_all", open_all)
	c.set_value("progress", "formula_unlocked", formula_unlocked)
	c.save(PATH)


func trophy(scene: String) -> int:
	return clampi(trophies.get(scene, 0), 0, 3)


## Next sprint to race, 1..3.
func next_sprint(scene: String) -> int:
	return mini(3, trophy(scene) + 1)


func best_times(scene: String) -> Array:
	return best.get(scene, [])


## Adds a time to the best three. Returns true when it is the new record.
func add_time(scene: String, time: float) -> bool:
	var list: Array = best_times(scene).duplicate()
	list.append(time)
	list.sort()
	best[scene] = list.slice(0, 3)
	return is_equal_approx(list[0], time)
