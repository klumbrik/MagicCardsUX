extends Control
class_name CardScene

enum CardState { IDLE, MOVING, PLAYING, DISCARDING, IN_RESERVE }

var card: Card
var state: int = CardState.IDLE

func set_card(new_card: Card) -> void:
	card = new_card
	state = CardState.IDLE
	update_ui()

func update_ui() -> void:
	if card:
		$MarginContainer/CardRect.color = card.color
		$MarginContainer/Label.text = "ID: %d" % card.id
		_update_state_label()

func set_state(new_state: int) -> void:
	state = new_state
	_update_state_label()

func _update_state_label() -> void:
	match state:
		CardState.IDLE:
			$MarginContainer/TimeLabel.text = "Idle"
		CardState.MOVING:
			$MarginContainer/TimeLabel.text = "Moving"
		CardState.PLAYING:
			$MarginContainer/TimeLabel.text = "Playing"
		CardState.DISCARDING:
			$MarginContainer/TimeLabel.text = "Discarding"
		CardState.IN_RESERVE:
			$MarginContainer/TimeLabel.text = "In Reserve"
		_:
			$MarginContainer/TimeLabel.text = ""
