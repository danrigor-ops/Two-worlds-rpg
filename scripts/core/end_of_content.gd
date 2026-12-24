extends Control
## Shown between chapters (and after the last built one), so the game never
## ends on a blank screen. The save made just before is kept. A carries on into
## the next chapter if it's built, or returns to the title.

## [completion flag, heading, title, next heading, next title, next is built]
const STAGES := [
	["epilogue_completed", "THE END", "The First Train of Tomorrow", "Thank you for playing", "Reno and Lumi will be back.", false],
	["chapter_10_completed", "CHAPTER 10 COMPLETE", "Where Two Worlds Meet", "Next: Epilogue", "The First Train of Tomorrow", true],
	["chapter_09_completed", "CHAPTER 9 COMPLETE", "The Keeper of Forgotten Years", "Next: Chapter 10", "Where Two Worlds Meet", true],
	["chapter_08_completed", "CHAPTER 8 COMPLETE", "The Night the Worlds Touched", "Next: Chapter 9", "The Keeper of Forgotten Years", true],
	["chapter_07_completed", "CHAPTER 7 COMPLETE", "The Guardian of the Eastern Mountains", "Next: Chapter 8", "The Night the Worlds Touched", true],
	["chapter_06_completed", "CHAPTER 6 COMPLETE", "The Midnight Carnival", "Next: Chapter 7", "The Guardian of the Eastern Mountains", true],
	["chapter_05_completed", "CHAPTER 5 COMPLETE", "A Thousand Flowers, One Promise", "Next: Chapter 6", "The Midnight Carnival", true],
	["chapter_04_completed", "CHAPTER 4 COMPLETE", "The Rubber Grove at Midnight", "Next: Chapter 5", "A Thousand Flowers, One Promise", true],
	["chapter_03_completed", "CHAPTER 3 COMPLETE", "The Town That Forgot Its Name", "Next: Chapter 4", "The Rubber Grove at Midnight", true],
	["chapter_02_completed", "CHAPTER 2 COMPLETE", "Whispers Along the River", "Next: Chapter 3", "The Town That Forgot Its Name", true],
	["chapter_01_completed", "CHAPTER 1 COMPLETE", "The Last Train to Bandar Senja", "Next: Chapter 2", "The river remembers.", true],
	["", "PROLOGUE COMPLETE", "The Great Escape", "Next: Chapter 1", "The Last Train to Bandar Senja", true],
]

## Chapters whose content exists in this build: the next one past these goes to the title.
const BUILT_UP_TO := 11

var _continue := true


static func stage() -> Array:
	for s: Array in STAGES:
		if s[0] == "" or GameState.get_flag(s[0]):
			return s
	return STAGES[-1]


static func chapter_number(s: Array) -> int:
	if s[0] == "":
		return 0
	if s[0] == "epilogue_completed":
		return 11
	return int(s[0].substr(8, 2))


func _ready() -> void:
	InputManager.set_base_mode(InputManager.Mode.CUTSCENE)
	Audio.play_screen("chapter_end")
	var s := stage()
	var next := chapter_number(s) + 1
	_continue = s[5] and next <= BUILT_UP_TO
	var next_label := "Epilogue" if next == 11 else "Chapter %d" % next
	# The next chapter's picture if there is one, else the map with a dark veil.
	var art := Assets.find_art("scenes", "epilogue" if next >= 11 else "chapter_%02d" % next)
	add_child(UI.backdrop(art if art else Assets.find_art("scenes", "world_map"), 0.35 if art else 0.6))
	add_child(UI.panel("panel_menu", Rect2(80, 40, 320, 186)))
	var lines := [
		[s[1], Assets.UI_GOLD, 52, 2],
		[s[2], Assets.UI_TEXT, 92, 1],
		[s[3], Assets.UI_SOFT, 126, 1],
		[s[4], Assets.UI_TEXT, 144, 1],
		["Your game is saved." if _continue or not s[5] else "%s isn't built yet. Saved." % next_label, Assets.UI_SOFT, 172, 1],
		["Press A to begin " + next_label if _continue else "Press A to return to the title", Assets.UI_GOLD, 194, 1],
	]
	for l: Array in lines:
		var label := UI.label(Rect2(80, l[2], 320, 20 * l[3]), l[0], l[1], HORIZONTAL_ALIGNMENT_CENTER)
		label.add_theme_font_size_override("font_size", Assets.FONT_SIZE * l[3])
		add_child(label)


func _process(_delta: float) -> void:
	if InputManager.just_pressed("confirm", InputManager.Mode.CUTSCENE):
		Audio.sfx("ui_confirm")
		get_tree().change_scene_to_file("res://scenes/exploration.tscn" if _continue else "res://scenes/title.tscn")
