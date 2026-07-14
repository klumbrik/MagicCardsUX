extends Node
class_name Deck

var deck: Array = []
var discard: Array = []

# словарь для предиктов
var predict_slots := {
	"predict1": null,
	"predict2": null,
	"invisible_predict": null
}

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

	# обновляем словарь предиктов
	_update_predict_slots()

	return new_card

func reshuffle():
	deck = discard
	discard = []
	deck.shuffle()
	_update_predict_slots()

func discard_card(card: Card):
	discard.append(card)
	_update_predict_slots()

# --- обновление словаря предиктов ---
func _update_predict_slots():
	# predict2 — первая карта в очереди
	if deck.size() >= 1:
		predict_slots["predict2"] = deck[0]
	else:
		predict_slots["predict2"] = null

	# predict1 — следующая за predict2
	if deck.size() >= 2:
		predict_slots["predict1"] = deck[1]
	else:
		predict_slots["predict1"] = null

	# invisible_predict — следующая за predict1
	if deck.size() >= 3:
		predict_slots["invisible_predict"] = deck[2]
	else:
		predict_slots["invisible_predict"] = null
