extends StoryGraphLoader
class_name ChapterOneStoryLoader

const REQUIRED_NODE_IDS: PackedStringArray = [
	"C01_FOREST_LANDING",
	"C01_AME_GESTURE",
	"C01_BATTLE_READY",
	"C01_AFTER_BATTLE",
	"C01_NAME_FRAME",
	"C01_CAMPFIRE",
	"C01_COMPLETE",
]


func _init() -> void:
	super(
		"res://content/novel/data/c01_story.json",
		&"C01",
		REQUIRED_NODE_IDS,
		"C01"
	)
