extends StoryGraphLoader
class_name PrologueStoryLoader

const REQUIRED_NODE_IDS: PackedStringArray = [
	"P00_MIRROR",
	"P00_CLASSROOM_READING",
	"P00_WAIT_SIGNAL",
	"P00_LIBRARY_CLUES",
	"P00_WHITE_BOOK_QUESTION",
	"P00_ENTER_WORD_WORLD",
]


func _init() -> void:
	super(
		"res://content/novel/data/p00_story.json",
		&"P00",
		REQUIRED_NODE_IDS,
		"P00"
	)
