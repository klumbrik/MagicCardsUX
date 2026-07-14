extends Control

class_name CardScene

var card: Card

func set_card(new_card: Card) -> void:
	card = new_card
	update_ui()

func update_ui() -> void:
	if card:
		$MarginContainer/CardRect.color = card.color
		$MarginContainer/Label.text = "ID: %d" % card.id
	
		
func set_timer_remaining(seconds: int) -> void:
	if seconds > 0:
		$MarginContainer/TimeLabel.text = str(seconds) + "s"
	else:
		$MarginContainer/TimeLabel.text = ""
