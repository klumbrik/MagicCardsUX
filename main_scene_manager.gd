extends Node2D

# Универсальные сигналы
signal slot_changed(card: Card, from_slot: String, to_slot: String)
signal predict_slots_changed(cards: Array)
signal timer_updated(card: Card, remaining: int)
signal card_played(card: Card)   # новый сигнал

@onready var deck = Deck.new()
var active_slot: Card = null
var reserve_slot: Card = null
@export var TIMER_DURATION_MS: int = 5000  # 5 секунд

# глобальный таймер
var timer_card: Card = null
var timer_start: int = -1

# флаг блокировки свапа
var swap_locked: bool = false

func _ready():
	active_slot = deck.draw_card()
	call_deferred("emit_signal", "slot_changed", active_slot, "predict", "active")
	call_deferred("update_predict_slots")
	call_deferred("_connect_ui_signals")

func _connect_ui_signals():
	var ui = get_tree().root.get_node("Main_Scene_Root/CanvasLayer/Control")
	if ui:
		ui.swap_started.connect(_on_swap_started)
		ui.swap_finished.connect(_on_swap_finished)

func _input(event):
	if event.is_action_pressed("reserve"):
		if not swap_locked:
			toggle_reserve()
	elif event.is_action_pressed("scroll"):
		scroll_active_card()
	elif event.is_action_pressed("play"):
		play_active_card()

func _process(delta: float) -> void:
	update_cards()
	update_timer_label()

func update_timer_label():
	if timer_card:
		var elapsed = Time.get_ticks_msec() - timer_start
		var remaining = max(0, TIMER_DURATION_MS - elapsed)
		emit_signal("timer_updated", timer_card, int(round(remaining / 1000.0)))

func update_cards():
	if timer_card and Time.get_ticks_msec() - timer_start > TIMER_DURATION_MS:
		if active_slot == timer_card:
			deck.discard_card(active_slot)
			active_slot = deck.draw_card()
			emit_signal("slot_changed", active_slot, "predict", "active")
			update_predict_slots()
		elif reserve_slot == timer_card:
			deck.discard_card(reserve_slot)
			reserve_slot = null
			emit_signal("slot_changed", null, "reserve", "empty")

		if reserve_slot:
			timer_card = reserve_slot
			timer_start = Time.get_ticks_msec()
		else:
			timer_card = null
			timer_start = -1

func move_to_reserve():
	if active_slot:
		reserve_slot = active_slot
		emit_signal("slot_changed", reserve_slot, "active", "reserve")

		active_slot = deck.draw_card()
		emit_signal("slot_changed", active_slot, "predict", "active")

		if timer_card == null:
			timer_card = reserve_slot
			timer_start = Time.get_ticks_msec()

func move_back_to_active():
	if reserve_slot:
		var temp = active_slot
		active_slot = reserve_slot
		emit_signal("slot_changed", active_slot, "reserve", "active")

		reserve_slot = temp
		if reserve_slot:
			emit_signal("slot_changed", reserve_slot, "active", "reserve")
		else:
			emit_signal("slot_changed", null, "reserve", "empty")

		if timer_card == null and reserve_slot:
			timer_card = reserve_slot
			timer_start = Time.get_ticks_msec()

func update_predict_slots():
	var cards = []
	for i in range(min(2, deck.deck.size())):
		cards.append(deck.deck[i])
	emit_signal("predict_slots_changed", cards)

func toggle_reserve():
	if reserve_slot == null:
		move_to_reserve()
	else:
		move_back_to_active()

func update_reserve():
	if reserve_slot and Time.get_ticks_msec() - reserve_slot.timestamp_in_reserve > TIMER_DURATION_MS:
		deck.discard_card(reserve_slot)
		reserve_slot = null
		emit_signal("slot_changed", null, "reserve", "empty")

func scroll_active_card():
	if active_slot:
		var old_card = active_slot
		var size = deck.deck.size()
		var pos = 0
		if size > 0:
			pos = randi() % (size + 1)  # допустимые индексы от 0 до size
		deck.deck.insert(pos, old_card)


		active_slot = deck.draw_card()
		emit_signal("slot_changed", active_slot, "predict", "active")
		update_predict_slots()

		if timer_card == old_card:
			if reserve_slot:
				timer_card = reserve_slot
				timer_start = Time.get_ticks_msec()
			else:
				timer_card = null
				timer_start = -1

func play_active_card():
	if active_slot:
		var old_card = active_slot
		emit_signal("card_played", old_card)   # уведомляем UI для анимации
		deck.discard_card(old_card)

		active_slot = deck.draw_card()
		emit_signal("slot_changed", active_slot, "predict", "active")
		update_predict_slots()

		if timer_card == old_card:
			if reserve_slot:
				timer_card = reserve_slot
				timer_start = Time.get_ticks_msec()
			else:
				timer_card = null
				timer_start = -1

# обработчики сигналов от UI
func _on_swap_started():
	swap_locked = true

func _on_swap_finished():
	swap_locked = false
