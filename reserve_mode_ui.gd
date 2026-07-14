extends HBoxContainer

const ANIM_DURATION := 0.2

func _ready() -> void:
	MainSceneManager.reserve_card_played.connect(_on_reserve_card_played)
	MainSceneManager.reserve_card_discarded.connect(_on_reserve_card_discarded)
	MainSceneManager.reserve_slots_cleared.connect(_on_reserve_slots_cleared)

func _on_reserve_slots_cleared() -> void:
	var slots = [$ReserveSlot1, $ReserveSlot2, $ReserveSlot3]
	for slot in slots:
		if slot != null:
			for child in slot.get_children():
				child.queue_free()


# --- обработка play в резерве ---
func _on_reserve_card_played(card: Card, index: int) -> void:
	var slots = [$ReserveSlot1, $ReserveSlot2, $ReserveSlot3]

	var first_index := -1
	for i in range(slots.size()):
		if slots[i].get_child_count() > 0:
			first_index = i
			break
	if first_index == -1:
		return

	var card_scene = slots[first_index].get_child(0)
	var start_pos = card_scene.global_position

	card_scene.set_state(CardScene.CardState.PLAYING)
	card_scene.update_ui()

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", start_pos + Vector2(0, -150), ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", 0.0, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(Callable(self, "_on_reserve_play_finished").bind(card_scene))

	# сдвигаем остальные карты вперёд
	_shift_reserve_cards(slots, first_index)

func _on_reserve_play_finished(card_scene: CardScene) -> void:
	if card_scene and card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	card_scene.queue_free()

# --- обработка discard в резерве ---
func _on_reserve_card_discarded(card: Card, index: int) -> void:
	var slots = [$ReserveSlot1, $ReserveSlot2, $ReserveSlot3]

	var first_index := -1
	for i in range(slots.size()):
		if slots[i].get_child_count() > 0:
			first_index = i
			break
	if first_index == -1:
		return

	var card_scene = slots[first_index].get_child(0)
	var start_pos = card_scene.global_position

	card_scene.set_state(CardScene.CardState.DISCARDING)
	card_scene.update_ui()

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", start_pos + Vector2(0, 150), ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", 0.0, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(Callable(self, "_on_reserve_discard_finished").bind(card_scene))

	# сдвигаем остальные карты вперёд
	_shift_reserve_cards(slots, first_index)

func _on_reserve_discard_finished(card_scene: CardScene) -> void:
	if card_scene and card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	card_scene.queue_free()

# --- общий метод для сдвига ---
func _shift_reserve_cards(slots: Array, from_index: int) -> void:
	for i in range(from_index + 1, slots.size()):
		if slots[i].get_child_count() > 0:
			var next_card = slots[i].get_child(0)
			var target_slot = slots[i - 1]

			var move_tween = create_tween()
			move_tween.parallel().tween_property(next_card, "global_position", target_slot.global_position, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			move_tween.tween_callback(Callable(self, "_finalize_shift").bind(next_card, target_slot))

func _finalize_shift(card_scene: CardScene, target_slot: Control) -> void:
	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	target_slot.add_child(card_scene)
	card_scene.position = Vector2.ZERO
	card_scene.scale = Vector2.ONE
	card_scene.set_state(CardScene.CardState.IDLE)
	card_scene.update_ui()
