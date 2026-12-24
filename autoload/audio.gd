extends Node
## Music and sound effects. Finished files are picked up by name from
## assets/music and assets/sfx, like the art, so any of them can be swapped by
## dropping in another file (see "Adding music and sounds" in the README).
## A missing file is simply silent. content/audio.json says what plays where.
##
## Three things can ask for music. A battle wins over a story scene, which wins
## over the place the party is in. When one ends, the tune below carries on
## from where it stopped.

signal played(sound: String)

const CONTENT := "res://content/audio.json"
const EXTENSIONS := ["wav", "mp3", "ogg"]   # a dropped-in wav or mp3 beats the built-in ogg
const FADE := 0.8
const QUICK := 0.15          # battles cut in fast
const SILENT_DB := -60.0
const VOICES := 12           # sounds that can overlap
const REPEAT_MS := 40        # the same sound twice at once is only louder, so skip it

var sound_root := "res://assets/"
var content := {}
var track := ""              # the tune playing now

var _layers := {"place": "", "scene": "", "battle": ""}
var _music: Array[AudioStreamPlayer] = []
var _front := 0
var _tweens: Array = [null, null]
var _resume := {}            # tune -> seconds, for tunes that were interrupted
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _found := {}
var _last_ms := {}
var _step_kind := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	content = JsonUtil.load_dict(CONTENT)
	for kind: String in content.get("steps", {}):
		for tile: String in content["steps"][kind]:
			_step_kind[tile] = "step_" + kind
	for bus: String in ["Music", "Sounds"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 2:
		_music.append(_player("Music"))
	for i in VOICES:
		_voices.append(_player("Sounds"))
	Options.changed.connect(_on_option)
	_on_option("music_volume")
	_on_option("sound_volume")


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _music + _voices:
		p.stop()
		p.stream = null
	_found.clear()


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _on_option(key: String) -> void:
	if key in ["music_volume", "sound_volume"]:
		var v: float = Options.value(key)
		var bus := AudioServer.get_bus_index("Music" if key == "music_volume" else "Sounds")
		AudioServer.set_bus_mute(bus, v <= 0.0)
		# Squared, so each step sounds like an equal change.
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v * v, 0.0001)))


# --- Music -------------------------------------------------------------------

## The tune for a map: its own, else its region's.
func place_track(map_id: String) -> String:
	var switch: Dictionary = content.get("map_flags", {}).get(map_id, {})
	if not switch.is_empty() and GameState.get_flag(switch["flag"]):
		return switch["music"]
	return content.get("maps", {}).get(map_id, content.get("regions", {}).get(map_id.get_slice("-", 0), ""))


func enter_place(map_id: String) -> void:
	_set_layer("place", place_track(map_id))


## A tune named directly, for screens outside the world (title, chapter end).
func play_screen(key: String) -> void:
	_layers["scene"] = ""
	_layers["battle"] = ""
	_resume.clear()
	_set_layer("place", content.get(key, ""))


func start_battle(encounter_id: String, boss: bool) -> void:
	sfx("encounter")
	_set_layer("battle", content.get("encounters", {}).get(encounter_id, content.get("boss" if boss else "battle", "")), QUICK)


## "victory" or "defeat", which play once.
func battle_result(key: String) -> void:
	_set_layer("battle", content.get(key, ""), QUICK)


func end_battle() -> void:
	_set_layer("battle", "")


## Story scenes can have a sound to open with and music of their own.
func start_scene(scene_id: String) -> void:
	sfx(content.get("scene_sfx", {}).get(scene_id, ""))
	var tune: String = content.get("scene_music", {}).get(scene_id, "")
	if tune != "":
		_set_layer("scene", tune)


func end_scene() -> void:
	_set_layer("scene", "")


func _set_layer(layer: String, tune: String, fade := FADE) -> void:
	_layers[layer] = tune
	for l: String in ["battle", "scene", "place"]:
		if _layers[l] != "":
			_play(_layers[l], fade)
			return
	_play("", fade)


func _play(tune: String, fade: float) -> void:
	if tune == track:
		return
	var old := _music[_front]
	if track != "" and old.playing and not _once(track):
		_resume[track] = old.get_playback_position()
	_fade_to(_front, SILENT_DB, fade, true)
	track = tune
	var stream := find_sound("music", tune)
	if stream == null:
		return
	_front = 1 - _front
	var p := _music[_front]
	_set_loop(stream, not _once(tune))
	p.stream = stream
	var from: float = _resume.get(tune, 0.0)
	p.volume_db = SILENT_DB if from > 0.0 else 0.0
	p.play(from)
	_fade_to(_front, 0.0, fade if from > 0.0 else 0.0, false)


func _fade_to(i: int, db: float, time: float, stop: bool) -> void:
	if _tweens[i]:
		_tweens[i].kill()
	var p := _music[i]
	if time <= 0.0:
		p.volume_db = db
		return
	var t := create_tween()
	_tweens[i] = t
	t.tween_method(func(v: float) -> void: p.volume_db = maxf(SILENT_DB, linear_to_db(v)),
		db_to_linear(p.volume_db), db_to_linear(db), time)
	if stop:
		t.tween_callback(p.stop)


func _once(tune: String) -> bool:
	return tune in content.get("once", [])


static func _set_loop(stream: AudioStream, on: bool) -> void:
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = on
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if on else AudioStreamWAV.LOOP_DISABLED
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)


# --- Sounds ------------------------------------------------------------------

## Plays a sound effect. vary shifts the pitch a little at random, so sounds
## that repeat don't grate. pitch 1.0 is as recorded.
func sfx(sound: String, vary := 0.0, pitch := 1.0) -> void:
	if sound == "":
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(sound, -1000)) < REPEAT_MS:
		return
	_last_ms[sound] = now
	played.emit(sound)
	var stream := find_sound("sfx", sound)
	if stream == null:
		return
	var p := _voices[_next_voice]
	for i in VOICES:   # prefer one that isn't busy
		if not _voices[(_next_voice + i) % VOICES].playing:
			p = _voices[(_next_voice + i) % VOICES]
			break
	_next_voice = (_next_voice + 1) % VOICES
	p.stream = stream
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()


## A story step is about to set this flag: the right photo caption, a calmed tree.
func flag_set(flag: String) -> void:
	if not GameState.get_flag(flag):
		sfx(content.get("flag_sfx", {}).get(flag, ""))


## Leaving by bus, barge or train.
func set_off(map_id: String, spawn: String) -> void:
	sfx(content.get("travel_sfx", {}).get(map_id + ":" + spawn, ""))


func step(tile: String) -> void:
	sfx(_step_kind.get(tile, "step_grass"), 0.12)


## The file for a tune or sound, or null if there isn't one.
func find_sound(folder: String, id: String) -> AudioStream:
	if id == "":
		return null
	var key := "%s%s/%s." % [sound_root, folder, id]
	if not _found.has(key):
		_found[key] = _load(key)
	return _found[key]


static func _load(stem: String) -> AudioStream:
	for ext: String in EXTENSIONS:
		var path := stem + ext
		if ResourceLoader.exists(path):
			return load(path)
		if FileAccess.file_exists(path):   # dropped in, but not imported by the editor yet
			match ext:
				"wav":
					return AudioStreamWAV.load_from_file(path)
				"mp3":
					return AudioStreamMP3.load_from_file(path)
				_:
					return AudioStreamOggVorbis.load_from_file(path)
	return null


## Every tune and sound content/audio.json names, for the tests.
func named_files() -> Array:
	var out: Array = []
	for key: String in ["title", "battle", "boss", "victory", "defeat", "chapter_end"]:
		out.append(["music", content[key]])
	for table: String in ["regions", "maps", "encounters", "scene_music"]:
		for v: String in content[table].values():
			out.append(["music", v])
	for v: Dictionary in content["map_flags"].values():
		out.append(["music", v["music"]])
	for table: String in ["scene_sfx", "flag_sfx", "travel_sfx"]:
		for v: String in content[table].values():
			out.append(["sfx", v])
	for kind: String in content["steps"]:
		out.append(["sfx", "step_" + kind])
	return out
