extends Node2D

signal slot_changed(card: Card, from_slot: String, to_slot: String)
signal predict_slots_changed(cards: Array)
signal card_played(card: Card)
signal card_discarded(card: Card)
signal card_reserved(card: Card, to_slot: String)   # новый сигнал
signal reserve_full(card: Card)                     # сигнал для анимации тряски
signal discard_animation_finished
signal play_animation_finished

@onready var deck = Deck.new()

var active_slot: Card = null
var reserve_slots: Array = []   # массив для хранения до 3 резервных карт
var swap_locked: bool = false

func _ready():
	active_slot = null
	call_deferred("_draw_to_active")
	discard_animation_finished.connect(_on_discard_animation_finished)
	play_animation_finished.connect(_on_play_animation_finished)

func _draw_to_active():
	if active_slot != null or deck.deck.size() == 0:
		return

	var new_card = deck.draw_card()
	new_card.state = Card.CardState.MOVING
	emit_signal("slot_changed", new_card, "predict2", "active")

	var predict1_card = deck.predict_slots["predict1"]
	if predict1_card != null:
		predict1_card.state = Card.CardState.MOVING
		emit_signal("slot_changed", predict1_card, "predict1", "predict2")

	var invisible_predict_card = deck.predict_slots["invisible_predict"]
	if invisible_predict_card != null:
		invisible_predict_card.state = Card.CardState.MOVING
		emit_signal("slot_changed", invisible_predict_card, "invisible_predict", "predict1")

	active_slot = new_card

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("discard"):
		discard_active_card()
	if Input.is_action_just_pressed("play"):
		play_active_card()
	if Input.is_action_just_pressed("reserve"):
		move_to_reserve()

func play_active_card():
	if active_slot and active_slot.state == Card.CardState.IDLE:
		var old_card = active_slot
		old_card.state = Card.CardState.PLAYING
		emit_signal("card_played", old_card)
		deck.discard_card(old_card)
		active_slot = null
		# добор новой карты после анимации

func discard_active_card():
	if active_slot and active_slot.state == Card.CardState.IDLE:
		var old_card = active_slot
		old_card.state = Card.CardState.DISCARDING
		emit_signal("card_discarded", old_card)
		deck.discard_card(old_card)
		active_slot = null
		# добор новой карты после анимации

func move_to_reserve():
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
			# резерв заполнен — сигнализируем UI для анимации тряски
			emit_signal("reserve_full", active_slot)

func _on_discard_animation_finished():
	_draw_to_active()

func _on_play_animation_finished():
	_draw_to_active()
