extends Node
class_name Deck

var deck: Array = []
var discard: Array = []

func _init():
	for i in range(10):
		# создаём новый экземпляр карты
		var c = Card.new(i, Color(randf(), randf(), randf()))
		deck.append(c)

func draw_card() -> Card:
	if deck.size() == 0:
		reshuffle()
	# возвращаем новый экземпляр, чтобы таймер был независимым
	var original = deck.pop_front()
	var new_card = Card.new(original.id, original.color)
	return new_card

func reshuffle():
	deck = discard
	discard = []
	deck.shuffle()

func discard_card(card: Card):
	discard.append(card)
