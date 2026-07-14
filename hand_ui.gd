extends Control

@onready var slot_nodes := {
	"active": $ActiveSlot,
	"predict1": $PredictSlot1,
	"predict2": $PredictSlot2,
	"reserve1": $Reserves/ReserveSlot1,
	"reserve2": $Reserves/ReserveSlot2,
	"reserve3": $Reserves/ReserveSlot3,
}

func _ready() -> void:
	MainSceneManager.slot_changed.connect(_on_slot_changed)
	MainSceneManager.card_discarded.connect(_on_card_discarded)

func _on_slot_changed(card: Card, from_slot: String, to_slot: String) -> void:
	var card_scene: CardScene

	match [from_slot, to_slot]:
		["predict2", "active"]:
			card_scene = _get_or_create_card_scene(slot_nodes["predict2"], card, 0.5)
			_move_card(card_scene, slot_nodes["predict2"], slot_nodes["active"], card, 1.0)

		["predict1", "predict2"]:
			card_scene = _get_or_create_card_scene(slot_nodes["predict1"], card, 0.5)
			_move_card(card_scene, slot_nodes["predict1"], slot_nodes["predict2"], card, 0.5)

		["invisible_predict", "predict1"]:
			card_scene = preload("res://card_scene.tscn").instantiate()
			card_scene.set_card(card)
			card_scene.modulate.a = 0.0
			card_scene.global_position = slot_nodes["predict1"].get_global_position() + Vector2(-200, 0)
			add_child(card_scene)
			_move_card(card_scene, null, slot_nodes["predict1"], card, 0.5, true)

func _get_or_create_card_scene(slot: Control, card: Card, initial_alpha: float) -> CardScene:
	var children = slot.get_children()
	var card_scene: CardScene
	if children.size() == 0:
		card_scene = preload("res://card_scene.tscn").instantiate()
		card_scene.set_card(card)
		card_scene.modulate.a = initial_alpha
		slot.add_child(card_scene)
	else:
		card_scene = children.front()
	slot.remove_child(card_scene)
	add_child(card_scene)
	return card_scene

func _move_card(card_scene: CardScene, from_slot: Control, to_slot: Control, card: Card, target_alpha: float, invisible: bool=false):
	if from_slot:
		card_scene.global_position = from_slot.get_global_position()

	# синхронизируем состояние
	card.state = Card.CardState.MOVING
	card_scene.set_state(CardScene.CardState.MOVING)
	card_scene.update_ui()

	var target_pos = to_slot.get_global_position()
	var target_size = to_slot.size
	var card_size = card_scene.size
	var scale_factor = Vector2(target_size.x / card_size.x, target_size.y / card_size.y)

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", target_pos, 0.4)
	tween.parallel().tween_property(card_scene, "scale", scale_factor, 0.4)
	tween.parallel().tween_property(card_scene, "modulate:a", target_alpha, 0.4)
	tween.tween_callback(Callable(self, "_finalize_move").bind(card_scene, to_slot, card))

func _finalize_move(card_scene: CardScene, to_slot: Control, card: Card):
	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	to_slot.add_child(card_scene)
	card_scene.position = Vector2.ZERO
	card_scene.scale = Vector2.ONE

	# переводим карту в состояние IDLE
	card.state = Card.CardState.IDLE
	card_scene.set_state(CardScene.CardState.IDLE)
	card_scene.update_ui()

func _on_card_discarded(card: Card) -> void:
	if slot_nodes["active"].get_child_count() == 0:
		return

	var card_scene = slot_nodes["active"].get_child(0)
	slot_nodes["active"].remove_child(card_scene)
	add_child(card_scene)

	card_scene.global_position = slot_nodes["active"].get_global_position()

	# синхронизируем состояние
	card.state = Card.CardState.DISCARDING
	card_scene.set_state(CardScene.CardState.DISCARDING)
	card_scene.update_ui()

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", card_scene.global_position + Vector2(0, 150), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(Callable(self, "_on_discard_finished").bind(card_scene, card))

func _on_discard_finished(card_scene: CardScene, card: Card) -> void:
	if card_scene and card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	card_scene.queue_free()

	# финальное состояние
	card.state = Card.CardState.PLAYING
	card_scene.set_state(CardScene.CardState.PLAYING)
	card_scene.update_ui()

	MainSceneManager.emit_signal("discard_animation_finished")
