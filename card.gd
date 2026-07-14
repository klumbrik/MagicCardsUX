extends Resource

class_name Card

var id: int
var color: Color
var timestamp_in_reserve: float = -1
var prev_card: Card = null
var next_card: Card = null
var timer_started: bool = false

func _init(_id: int, _color: Color):
	id = _id
	color = _color
