class_name LevelData
extends RefCounted

var level_number: int = 1
var width: int = 5
var height: int = 5
var hearts: int = GameConfig.DEFAULT_HEARTS
var arrows: Array[ArrowData] = []


func _init(
	p_level_number: int,
	p_width: int,
	p_height: int,
	p_hearts: int,
	p_arrows: Array[ArrowData]
) -> void:
	level_number = p_level_number
	width = p_width
	height = p_height
	hearts = p_hearts
	arrows.assign(p_arrows)
