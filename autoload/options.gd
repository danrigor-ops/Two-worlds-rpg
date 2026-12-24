extends Node
## Player options, kept per device in user://options.json (not in save files),
## so they apply on the title screen and to every save slot.
## The Options screen (scripts/ui/options_menu.gd) is built from DEFS.

signal changed(key: String)

const DEFS := [
	{"key": "music_volume", "name": "Music", "values": [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0],
		"labels": ["Off", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"], "default": 0.8,
		"help": "How loud the music plays."},
	{"key": "sound_volume", "name": "Sound effects", "values": [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0],
		"labels": ["Off", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"], "default": 0.8,
		"help": "How loud footsteps, menus and battles are."},
	{"key": "text_speed", "name": "Text speed", "values": [0.6, 1.0, 1.8, 0.0], "labels": ["Slow", "Normal", "Fast", "Instant"], "default": 1.0,
		"help": "How quickly dialogue types out."},
	{"key": "battle_speed", "name": "Battle speed", "values": [1.0, 1.5, 2.0], "labels": ["Normal", "Fast", "Fastest"], "default": 1.0,
		"help": "Speeds up messages and moves. Timing rings keep the same pace."},
	{"key": "timing_window_scale", "name": "Timing windows", "values": [1.0, 1.5, 2.0], "labels": ["Normal", "Relaxed", "Very relaxed"], "default": 1.0,
		"help": "Wider windows make timed hits and dodges easier."},
	{"key": "auto_timing", "name": "Automatic timing", "values": [false, true], "labels": ["Off", "On"], "default": false,
		"help": "On: every timed hit and dodge counts as Good, with no button press."},
	{"key": "screen_shake", "name": "Screen shake", "values": [0.0, 0.5, 1.0], "labels": ["Off", "Gentle", "Full"], "default": 1.0,
		"help": "Shakes the battlefield on heavy hits."},
	{"key": "flashes", "name": "Flashes", "values": [false, true], "labels": ["Reduced", "Full"], "default": true,
		"help": "Reduced removes bright white flashes from battles."},
	{"key": "rumble", "name": "Controller rumble", "values": [false, true], "labels": ["Off", "On"], "default": true,
		"help": "Vibrates a connected controller on hits."},
	{"key": "minimap", "name": "Minimap", "values": [false, true], "labels": ["Off", "On"], "default": true,
		"help": "Shows a small map in the corner while exploring."},
	{"key": "always_run", "name": "Always run", "values": [false, true], "labels": ["Off", "On"], "default": false,
		"help": "On: you run, and holding the run button walks instead."},
	{"key": "diagonal_movement", "name": "Diagonal moves", "values": [false, true], "labels": ["Off", "On"], "default": true,
		"help": "Off keeps movement to four directions."},
	{"key": "fullscreen", "name": "Fullscreen", "values": [false, true], "labels": ["Off", "On"], "default": false, "desktop": true,
		"help": "Fills the whole screen."},
	{"key": "window_scale", "name": "Window size", "values": [2, 3, 4], "labels": ["960 x 540", "1440 x 810", "1920 x 1080"], "default": 2, "desktop": true,
		"help": "The size of the game window when it isn't fullscreen."},
]

var path := "user://options.json"
var _values := {}


func _ready() -> void:
	_read()
	apply_display()


static func def(key: String) -> Dictionary:
	for d: Dictionary in DEFS:
		if d["key"] == key:
			return d
	return {}


## The options this device can use (window options are for desktops only).
func available() -> Array:
	var desktop := OS.has_feature("pc")
	return DEFS.filter(func(d: Dictionary) -> bool: return desktop or not d.get("desktop", false))


func value(key: String) -> Variant:
	return _values.get(key, def(key).get("default"))


func label(key: String) -> String:
	var d := def(key)
	return d["labels"][_index(d, value(key))]


## Returns false for an unknown option or a value it doesn't offer.
func set_value(key: String, v: Variant) -> bool:
	var d := def(key)
	if d.is_empty() or _index(d, v) < 0:
		return false
	_values[key] = d["values"][_index(d, v)]
	_write()
	if key in ["fullscreen", "window_scale"]:
		apply_display()
	changed.emit(key)
	return true


## Moves an option to its next (1) or previous (-1) value, wrapping around.
func step(key: String, dir: int) -> void:
	var d := def(key)
	set_value(key, d["values"][posmod(_index(d, value(key)) + dir, d["values"].size())])


func reset() -> void:
	_values.clear()
	_write()
	apply_display()
	for d: Dictionary in DEFS:
		changed.emit(d["key"])


## Saves made before this file existed carried three settings of their own.
## Use them once, if the player hasn't chosen options on this device yet.
func adopt_legacy(old: Dictionary) -> void:
	if old.is_empty() or not _values.is_empty():
		return
	if old.get("instant_text", false):
		set_value("text_speed", 0.0)
	for key: String in ["timing_window_scale", "diagonal_movement"]:
		if old.has(key) and old[key] != def(key)["default"]:
			set_value(key, old[key])


func apply_display() -> void:
	if DisplayServer.get_name() == "headless" or not OS.has_feature("pc"):
		return
	var full: bool = value("fullscreen")
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	if not full and _values.has("window_scale"):
		DisplayServer.window_set_size(Vector2i(480, 270) * int(value("window_scale")))


## JSON gives floats back for whole numbers, so compare numbers by value.
static func _index(d: Dictionary, v: Variant) -> int:
	var list: Array = d["values"]
	for i in list.size():
		var a: Variant = list[i]
		if typeof(a) == TYPE_BOOL or typeof(v) == TYPE_BOOL:
			if typeof(a) == typeof(v) and a == v:
				return i
		elif (v is int or v is float) and is_equal_approx(float(a), float(v)):
			return i
	return -1


func _read() -> void:
	_values.clear()
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for d: Dictionary in DEFS:
			if parsed.has(d["key"]) and _index(d, parsed[d["key"]]) >= 0:
				_values[d["key"]] = d["values"][_index(d, parsed[d["key"]])]


func _write() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_values, "  "))
