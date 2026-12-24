class_name Dialogue
extends RefCounted
## Dialogue content: scenes are lists of steps in content/dialogue/*.json.
##
## Step types:
##   {"speaker": "reno", "text": "..."}            a line
##   {"choice": [{"text": "...", "then": [steps]}]} up to three flavour choices
##   {"set_flag": "x"} {"key_item": "id"} {"take_key_item": "id"} {"join": "lumi"}
##   {"item": "id", "count": n} {"quest": "PRO-002", "state": "active"}
##   {"toggle_flag": "x"} flips a flag (levers); {"goto": "scene"} continues with another scene
##   {"event": "name"} story events the field handles (travel, shop, coin_jar, autosave, reset_map)
## Any step can carry "if_flags" / "if_not_flags" to only run sometimes.

const DIR := "res://content/dialogue/"

static var _scenes: Dictionary = {}
static var _speakers: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _scenes.is_empty():
		return
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"):
			continue
		var d := JsonUtil.load_dict(DIR + f)
		_scenes.merge(d.get("scenes", {}))
		_speakers.merge(d.get("speakers", {}))


static func has_scene(id: String) -> bool:
	_ensure_loaded()
	return _scenes.has(id)


static func scene(id: String) -> Array:
	_ensure_loaded()
	return _scenes.get(id, [])


static func speaker(id: String) -> Dictionary:
	_ensure_loaded()
	return _speakers.get(id, {"name": id.capitalize()})


static func scene_ids() -> Array:
	_ensure_loaded()
	return _scenes.keys()


## True if playing this scene now would set a new flag, hand something over or
## start a quest: the person saying it has news (the "!" bubble).
static func moves_story(id: String) -> bool:
	return _steps_move(scene(id), 0)


static func _steps_move(steps: Array, depth: int) -> bool:
	for step: Dictionary in steps:
		if not GameState.conditions_met(step):
			continue
		if step.has("set_flag") and not GameState.get_flag(step["set_flag"]):
			return true
		if step.has("join") or step.has("item"):
			return true
		if step.has("key_item") and not GameState.has_key_item(step["key_item"]):
			return true
		if step.has("quest") and GameState.quest_state(step["quest"]) == "locked":
			return true
		if step.has("choice"):
			for o: Dictionary in step["choice"]:
				if _steps_move(o.get("then", []), depth):
					return true
		if step.has("goto") and depth < 4 and _steps_move(scene(step["goto"]), depth + 1):
			return true
	return false


## Checks every scene's steps. Returns readable problems.
static func validate() -> Array[String]:
	_ensure_loaded()
	var e: Array[String] = []
	for id: String in _scenes:
		_validate_steps(id, _scenes[id], e)
	return e


static func _validate_steps(id: String, steps: Array, e: Array[String]) -> void:
	for step: Dictionary in steps:
		if step.has("text"):
			if not _speakers.has(step.get("speaker", "")):
				e.append("scene %s: unknown speaker '%s'" % [id, step.get("speaker", "")])
		elif step.has("choice"):
			var opts: Array = step["choice"]
			if opts.is_empty() or opts.size() > 3:
				e.append("scene %s: a choice needs 1 to 3 options" % id)
			for o: Dictionary in opts:
				_validate_steps(id, o.get("then", []), e)
		elif step.has("key_item") or step.has("item") or step.has("take_key_item"):
			var item: String = step.get("key_item", step.get("item", step.get("take_key_item", "")))
			if not JsonUtil.load_dict("res://content/items.json").get("items", {}).has(item):
				e.append("scene %s: unknown item '%s'" % [id, item])
		elif step.has("goto"):
			if not _scenes.has(step["goto"]):
				e.append("scene %s: goto missing scene '%s'" % [id, step["goto"]])
		elif not (step.has("set_flag") or step.has("toggle_flag") or step.has("join") or step.has("quest") or step.has("event")):
			e.append("scene %s: step has no known type: %s" % [id, str(step)])
