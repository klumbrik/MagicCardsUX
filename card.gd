extends Resource
class_name Card

enum CardState { IDLE, DISCARDING, PLAYING, MOVING, IN_RESERVE }

var id: int
var color: Color
var timestamp_in_reserve: float = -1
var prev_card: Card = null
var next_card: Card = null
var timer_started: bool = false
var state: int = CardState.IDLE   # начальное состояние

func _init(_id: int, _color: Color):
	id = _id
	color = _color

func can_discard() -> bool:
	return state == CardState.IDLE

func start_discard():
	state = CardState.DISCARDING

func finish_discard():
	state = CardState.PLAYING

func state_as_string() -> String:
	match state:
		CardState.IDLE:
			return "Idle"
		CardState.DISCARDING:
			return "Discarding"
		CardState.PLAYING:
			return "Playing"
		CardState.MOVING:
			return "Moving"
		CardState.IN_RESERVE:
			return "In Reserve"
		_:
			return "Unknown"
