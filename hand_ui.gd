extends Control

signal swap_started
signal swap_finished

func _ready() -> void:
	MainSceneManager.slot_changed.connect(_on_slot_changed)
	MainSceneManager.predict_slots_changed.connect(_on_predict_slots_changed)
	MainSceneManager.timer_updated.connect(_on_timer_updated)
	MainSceneManager.card_played.connect(_on_card_played)

func _on_timer_updated(card: Card, remaining: int) -> void:
	for child in $ActiveSlot.get_children():
		if child.card == card:
			child.set_timer_remaining(remaining)
	for child in $ReserveSlot.get_children():
		if child.card == card:
			child.set_timer_remaining(remaining)

func _on_predict_slots_changed(cards: Array) -> void:
	_clear_slot($PredictSlot1)
	_clear_slot($PredictSlot2)

	if cards.size() > 0:
		var card_scene1 = preload("res://card_scene.tscn").instantiate()
		card_scene1.set_card(cards[0])
		card_scene1.modulate.a = 0.3
		_clear_slot($PredictSlot1)
		$PredictSlot1.add_child(card_scene1)

	if cards.size() > 1:
		var card_scene2 = preload("res://card_scene.tscn").instantiate()
		card_scene2.set_card(cards[1])
		card_scene2.modulate.a = 0.3
		_clear_slot($PredictSlot2)
		$PredictSlot2.add_child(card_scene2)

func _on_slot_changed(card: Card, from_slot: String, to_slot: String) -> void:
	var target_node = _get_slot_node(to_slot)

	if to_slot == "empty":
		_clear_slot($ReserveSlot)
		return

	if not target_node:
		return

	_clear_slot(target_node)

	if card:
		var card_scene = preload("res://card_scene.tscn").instantiate()
		card_scene.set_card(card)

		if card == MainSceneManager.timer_card:
			var elapsed = Time.get_ticks_msec() - MainSceneManager.timer_start
			var remaining = max(0, MainSceneManager.TIMER_DURATION_MS - elapsed)
			card_scene.set_timer_remaining(int(round(remaining / 1000.0)))

		var start_node = _get_slot_node(from_slot)
		if start_node:
			animate_card_move(card_scene, target_node, start_node)
		else:
			_clear_slot(target_node)
			target_node.add_child(card_scene)

		if from_slot == "predict" and to_slot == "active":
			animate_predict2_to_predict1()

# --- Новое: анимация "сыграть карту" ---
func _on_card_played(card: Card) -> void:
	animate_play_card()

func animate_play_card():
	if $ActiveSlot.get_child_count() == 0:
		return

	var card_scene = $ActiveSlot.get_child(0)
	$ActiveSlot.remove_child(card_scene)
	add_child(card_scene)

	card_scene.global_position = $ActiveSlot.get_global_position()

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", card_scene.global_position + Vector2(0, -150), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.connect("finished", Callable(self, "_on_play_card_finished").bind(card_scene))

func _on_play_card_finished(card_scene: Control):
	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	card_scene.queue_free()

# --- Predict2 → Predict1 ---
func animate_predict2_to_predict1():
	if $PredictSlot2.get_child_count() == 0:
		return

	var card_scene = $PredictSlot2.get_child(0)
	$PredictSlot2.remove_child(card_scene)
	add_child(card_scene)

	_clear_slot($PredictSlot1)

	var start_pos = $PredictSlot2.get_global_position()
	var target_pos = $PredictSlot1.get_global_position()

	card_scene.global_position = start_pos

	var target_size = $PredictSlot1.size
	var card_size = card_scene.size
	var scale_factor = Vector2(
		target_size.x / card_size.x,
		target_size.y / card_size.y
	)

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", target_pos, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card_scene, "scale", scale_factor, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.connect("finished", Callable(self, "_on_predict2_move_finished").bind(card_scene))

func _on_predict2_move_finished(card_scene: Control):
	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	_clear_slot($PredictSlot1)
	$PredictSlot1.add_child(card_scene)
	card_scene.position = Vector2.ZERO
	card_scene.scale = Vector2.ONE

# --- Вспомогательные ---
func _get_slot_node(slot_name: String) -> Control:
	match slot_name:
		"active": return $ActiveSlot
		"reserve": return $ReserveSlot
		"predict": return $PredictSlot1
		"empty": return null
		_: return null

func _clear_slot(slot: Control) -> void:
	for child in slot.get_children():
		child.queue_free()

func animate_card_move(card_scene: Control, target_slot: Control, start_slot: Control):
	if card_scene.has_meta("animating") and card_scene.get_meta("animating"):
		return
	card_scene.set_meta("animating", true)

	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	add_child(card_scene)

	card_scene.global_position = start_slot.get_global_position()
	var target_pos = target_slot.get_global_position()

	var target_size = target_slot.size
	var card_size = card_scene.size
	var scale_factor = Vector2(
		target_size.x / card_size.x,
		target_size.y / card_size.y
	)

	emit_signal("swap_started")

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", target_pos, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card_scene, "scale", scale_factor, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.connect("finished", Callable(self, "_on_card_move_finished").bind(card_scene, target_slot))

func _on_card_move_finished(card_scene: Control, target_slot: Control):
	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	_clear_slot(target_slot)
	target_slot.add_child(card_scene)
	card_scene.position = Vector2.ZERO
	card_scene.scale = Vector2.ONE
	card_scene.set_meta("animating", false)
	emit_signal("swap_finished")
