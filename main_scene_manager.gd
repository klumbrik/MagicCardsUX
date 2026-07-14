extends Node2D

signal slot_changed(card: Card, from_slot: String, to_slot: String)
signal predict_slots_changed(cards: Array)
signal card_played(card: Card)
signal card_discarded(card: Card)
signal card_reserved(card: Card, to_slot: String)
signal reserve_full(card: Card)
signal discard_animation_finished
signal play_animation_finished
signal swap_reserve_mode(active: bool)

# теперь сигналы для резерва принимают аргументы
signal reserve_card_played(card: Card, index: int)
signal reserve_card_discarded(card: Card, index: int)
signal reserve_slots_cleared

@onready var deck = Deck.new()

var active_slot: Card = null
var reserve_slots: Array = []
var swap_locked: bool = false
var reserve_mode: bool = false

func _ready():
	active_slot = null
	call_deferred("_draw_to_active")
	discard_animation_finished.connect(_on_discard_animation_finished)
	play_animation_finished.connect(_on_play_animation_finished)


func _draw_to_active():
	if active_slot != null or deck.deck.size() == 0 or reserve_mode:
		return

	var new_card = deck.draw_card()
	new_card.state = Card.CardState.MOVING
	if not reserve_mode:
		emit_signal("slot_changed", new_card, "predict2", "active")

	var predict1_card = deck.predict_slots["predict1"]
	if predict1_card != null:
		predict1_card.state = Card.CardState.MOVING
		if not reserve_mode:
			emit_signal("slot_changed", predict1_card, "predict1", "predict2")

	var invisible_predict_card = deck.predict_slots["invisible_predict"]
	if invisible_predict_card != null:
		invisible_predict_card.state = Card.CardState.MOVING
		if not reserve_mode:
			emit_signal("slot_changed", invisible_predict_card, "invisible_predict", "predict1")

	active_slot = new_card

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("discard"):
		discard_active_card()
	if Input.is_action_just_pressed("play"):
		play_active_card()
	if Input.is_action_just_pressed("reserve"):
		move_to_reserve()
	if Input.is_action_just_pressed("swap_reserve"):
		swap_reserve()

func play_active_card():
	if reserve_mode:
		emit_signal("reserve_card_played", null, -1)
		return
	if active_slot and active_slot.state == Card.CardState.IDLE:
		var old_card = active_slot
		old_card.state = Card.CardState.PLAYING
		emit_signal("card_played", old_card)
		deck.discard_card(old_card)
		active_slot = null

		# если колода пуста — перемешиваем
		if deck.deck.size() == 0:
			deck.reshuffle()
			_draw_to_active()

func discard_active_card():
	if reserve_mode:
		emit_signal("reserve_card_discarded", null, -1)
		return
	if active_slot and active_slot.state == Card.CardState.IDLE:
		var old_card = active_slot
		old_card.state = Card.CardState.DISCARDING
		emit_signal("card_discarded", old_card)
		deck.discard_card(old_card)
		active_slot = null

		# если колода пуста — перемешиваем
		if deck.deck.size() == 0:
			deck.reshuffle()
			_draw_to_active()


func move_to_reserve():
	if reserve_mode:
		return
	if active_slot and active_slot.state == Card.CardState.IDLE:
		if reserve_slots.size() < 3:
			var old_card = active_slot
			old_card.state = Card.CardState.IN_RESERVE
			reserve_slots.append(old_card)
			var slot_name = "reserve%d" % reserve_slots.size()
			emit_signal("card_reserved", old_card, slot_name)
			active_slot = null
			_draw_to_active()
		else:
			emit_signal("reserve_full", active_slot)

func swap_reserve():
	reserve_mode = !reserve_mode
	emit_signal("swap_reserve_mode", reserve_mode)

	# если выходим из режима резерва — очищаем все слоты
	if not reserve_mode:
		_clear_reserve_slots()

func _clear_reserve_slots():
	# очищаем массив ресурсов
	reserve_slots.clear()
	# уведомляем UI, что нужно очистить визуальные контейнеры
	emit_signal("reserve_slots_cleared")



func _on_discard_animation_finished():
	if not reserve_mode:
		_draw_to_active()

func _on_play_animation_finished():
	if not reserve_mode:
		_draw_to_active()

# --- Методы для резервного режима ---
func reserve_play_card(index: int):
	if not reserve_mode:
		return
	if index < reserve_slots.size():
		var card = reserve_slots[index]
		card.state = Card.CardState.PLAYING
		emit_signal("reserve_card_played", card, index)
		reserve_slots.remove_at(index)

func reserve_discard_card(index: int):
	if not reserve_mode:
		return
	if index < reserve_slots.size():
		var card = reserve_slots[index]
		card.state = Card.CardState.DISCARDING
		emit_signal("reserve_card_discarded", card, index)
		reserve_slots.remove_at(index)
