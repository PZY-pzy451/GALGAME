extends RefCounted
class_name ChapterSelectViewModel

const DEFAULT_CHAPTERS: Array[Dictionary] = [
	{
		"id": &"P00",
		"index_label": "00",
		"title": "序章 · 声音抵达以前",
		"status": &"in_progress",
		"status_text": "进行中",
		"progress": 34,
		"description": "澪尝试以自己的声音朗读；小遥学习不替她表达；纯白书召唤澪进入言界。",
		"objective": "理解等待不是代替，并完成基础操作教学",
		"scope": "播放 · 等待 · 文字输入 · 确认 · 返回",
		"region": "REAL WORLD · 现实教室 / 旧图书馆",
		"glyphs": "声  ·  音  ·  抵  ·  达\n\nまって　ここ　なまえ",
		"reward": "众声笔记原型 · 两下敲击暗号",
		"unlocked": true,
		"lock_reason": "",
	},
	{
		"id": &"rain_steps",
		"index_label": "01",
		"title": "第一章 · 雨中的足音",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "雨幕之下，浊音像脚步一样接近。",
		"objective": "分辨清音与浊音",
		"scope": "か行 · 浊音 · 场景短句",
		"region": "RAIN PATH · 雨巷",
		"glyphs": "雨  ·  足  ·  音\n\nか　が　き　ぎ",
		"reward": "新声纹 · 雨巷词条",
		"unlocked": false,
		"lock_reason": "完成序章并找回风铃塔的「あ」后开放。",
	},
	{
		"id": &"moon_corridor",
		"index_label": "02",
		"title": "第二章 · 月下回廊",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "长音与促音在月光回廊里改变时间的长度。",
		"objective": "听辨长音与促音",
		"scope": "さ行 · 长音 · 促音",
		"region": "MOON GALLERY · 月廊",
		"glyphs": "月  ·  時  ·  音\n\nさ　っ　し　ー",
		"reward": "月光词条 · 回声碎片",
		"unlocked": false,
		"lock_reason": "完成第一章的雨巷回声后开放。",
	},
	{
		"id": &"sea_gate",
		"index_label": "03",
		"title": "第三章 · 海鸣之门",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "片假名化为潮汐，通向世界的另一侧。",
		"objective": "认识片假名的声音轮廓",
		"scope": "片假名入门 · 外来语",
		"region": "TIDAL GATE · 海门",
		"glyphs": "海  ·  門  ·  音\n\nア　イ　ウ　エ　オ",
		"reward": "海鸣词条 · 新区域",
		"unlocked": false,
		"lock_reason": "完成第二章的月下试炼后开放。",
	},
	{
		"id": &"forest_whisper",
		"index_label": "04",
		"title": "第四章 · 森之低语",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "树叶把拗音藏进交错的风里。",
		"objective": "辨认拗音组合",
		"scope": "や行 · 拗音 · 自然词汇",
		"region": "WHISPER FOREST · 低语森",
		"glyphs": "森  ·  葉  ·  音\n\nきゃ　しゅ　ちょ",
		"reward": "森林词条 · 伙伴回声",
		"unlocked": false,
		"lock_reason": "穿过海鸣之门后开放。",
	},
	{
		"id": &"snow_letter",
		"index_label": "05",
		"title": "第五章 · 雪中的信",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "雪花落下时，每一拍都留下不同的长度。",
		"objective": "在短句中保持节拍",
		"scope": "拍与节奏 · 日常短句",
		"region": "SNOW LETTER · 雪原",
		"glyphs": "雪  ·  文  ·  音\n\nて　が　み",
		"reward": "雪原词条 · 故事信件",
		"unlocked": false,
		"lock_reason": "找回森林的低语后开放。",
	},
	{
		"id": &"star_observatory",
		"index_label": "06",
		"title": "第六章 · 星见台",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "星光把熟悉的声音连成新的句子。",
		"objective": "组合词汇并理解短句",
		"scope": "综合复习 · 句子理解",
		"region": "STAR DECK · 星见台",
		"glyphs": "星  ·  空  ·  音\n\nほ　し　ぞ　ら",
		"reward": "星空词条 · 记忆片段",
		"unlocked": false,
		"lock_reason": "读完雪中的信后开放。",
	},
	{
		"id": &"name_echo",
		"index_label": "07",
		"title": "终章 · 名字的回声",
		"status": &"locked",
		"status_text": "未解锁",
		"progress": 0,
		"description": "所有被找回的声音，终于准备呼唤那个名字。",
		"objective": "完成旅途中的综合聆听",
		"scope": "综合挑战 · 剧情终章",
		"region": "ECHO ORIGIN · 回声之源",
		"glyphs": "名  ·  前  ·  音\n\nな　ま　え",
		"reward": "完整名字 · 旅途回响",
		"unlocked": false,
		"lock_reason": "完成前六章并收集全部关键回声后开放。",
	},
]

var chapters: Array[Dictionary]
var selected_index: int
var selected_chapter: Dictionary
var locked: bool


func _init(
	selected_index_value: int = 0,
	save_progress: int = 34,
	locked_value: bool = false
) -> void:
	chapters = _duplicate_chapters(DEFAULT_CHAPTERS)
	chapters[0]["progress"] = clampi(save_progress, 0, 100)
	selected_index = clampi(
		selected_index_value,
		0,
		chapters.size() - 1
	)
	selected_chapter = chapters[selected_index].duplicate(true)
	locked = locked_value


func _duplicate_chapters(
	source: Array[Dictionary]
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for chapter: Dictionary in source:
		result.append(chapter.duplicate(true))
	return result
