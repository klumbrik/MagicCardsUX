extends Control

@onready var slot_nodes := {
	"active": $ActiveSlot,
	"predict1": $PredictSlot1,
	"predict2": $PredictSlot2,
	"reserve1": $Reserves/ReserveSlot1,
	"reserve2": $Reserves/ReserveSlot2,
	"reserve3": $Reserves/ReserveSlot3,
}

const ANIM_DURATION := 0.2   # длительность анимаций
var original_reserve_pos: Vector2   # запоминаем исходную позицию контейнера

func _ready() -> void:
	MainSceneManager.slot_changed.connect(_on_slot_changed)
	MainSceneManager.card_discarded.connect(_on_card_discarded)
	MainSceneManager.card_played.connect(_on_card_played)
	MainSceneManager.card_reserved.connect(_on_card_reserved)
	MainSceneManager.reserve_full.connect(_on_reserve_full)
	MainSceneManager.swap_reserve_mode.connect(_on_swap_reserve_mode)

	# сохраняем исходную позицию контейнера резерва
	original_reserve_pos = $Reserves.global_position



# --- перемещения ---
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

	card.state = Card.CardState.MOVING
	card_scene.set_state(CardScene.CardState.MOVING)
	card_scene.update_ui()

	var target_pos = to_slot.get_global_position()
	var target_size = to_slot.size
	var card_size = card_scene.size
	var scale_factor = Vector2(target_size.x / card_size.x, target_size.y / card_size.y)

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", target_pos, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "scale", scale_factor, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", target_alpha, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(Callable(self, "_finalize_move").bind(card_scene, to_slot, card))

func _finalize_move(card_scene: CardScene, to_slot: Control, card: Card):
	if card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	to_slot.add_child(card_scene)
	card_scene.position = Vector2.ZERO
	card_scene.scale = Vector2.ONE

	card.state = Card.CardState.IDLE
	card_scene.set_state(CardScene.CardState.IDLE)
	card_scene.update_ui()

# --- discard ---
func _on_card_discarded(card: Card) -> void:
	if slot_nodes["active"].get_child_count() == 0:
		return

	var card_scene = slot_nodes["active"].get_child(0)
	slot_nodes["active"].remove_child(card_scene)
	add_child(card_scene)

	card_scene.global_position = slot_nodes["active"].get_global_position()

	card.state = Card.CardState.DISCARDING
	card_scene.set_state(CardScene.CardState.DISCARDING)
	card_scene.update_ui()

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", card_scene.global_position + Vector2(0, 150), ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", 0.0, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(Callable(self, "_on_discard_finished").bind(card_scene, card))

func _on_discard_finished(card_scene: CardScene, card: Card) -> void:
	if card_scene and card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	card_scene.queue_free()

	card.state = Card.CardState.PLAYING
	card_scene.set_state(CardScene.CardState.PLAYING)
	card_scene.update_ui()

	MainSceneManager.emit_signal("discard_animation_finished")

# --- play ---
func _on_card_played(card: Card) -> void:
	if slot_nodes["active"].get_child_count() == 0:
		return

	var card_scene = slot_nodes["active"].get_child(0)
	slot_nodes["active"].remove_child(card_scene)
	add_child(card_scene)

	card_scene.global_position = slot_nodes["active"].get_global_position()

	card.state = Card.CardState.PLAYING
	card_scene.set_state(CardScene.CardState.PLAYING)
	card_scene.update_ui()

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", card_scene.global_position + Vector2(0, -150), ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "modulate:a", 0.0, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(Callable(self, "_on_play_finished").bind(card_scene, card))

func _on_play_finished(card_scene: CardScene, card: Card) -> void:
	if card_scene and card_scene.get_parent():
		card_scene.get_parent().remove_child(card_scene)
	card_scene.queue_free()

	card.state = Card.CardState.PLAYING
	card_scene.set_state(CardScene.CardState.PLAYING)
	card_scene.update_ui()

	MainSceneManager.emit_signal("play_animation_finished")

# --- reserve ---
func _on_card_reserved(card: Card, to_slot: String) -> void:
	if slot_nodes["active"].get_child_count() == 0:
		return

	var card_scene = slot_nodes["active"].get_child(0)
	slot_nodes["active"].remove_child(card_scene)
	add_child(card_scene)

	card_scene.global_position = slot_nodes["active"].get_global_position()

	card.state = Card.CardState.IN_RESERVE
	card_scene.set_state(CardScene.CardState.IN_RESERVE)
	card_scene.update_ui()

	var target_pos = slot_nodes[to_slot].get_global_position()
	var target_size = slot_nodes[to_slot].size
	var card_size = card_scene.size
	var scale_factor = Vector2(target_size.x / card_size.x, target_size.y / card_size.y)

	var tween = create_tween()
	tween.parallel().tween_property(card_scene, "global_position", target_pos, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card_scene, "scale", scale_factor, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(Callable(self, "_finalize_move").bind(card_scene, slot_nodes[to_slot], card))



# --- swap reserve ---
func _on_swap_reserve_mode(active: bool) -> void:
	var tween = create_tween()
	var reserve_container = $Reserves

	if active:
		# затухаем все слоты кроме резерва
		for key in ["active", "predict1", "predict2"]:
			tween.parallel().tween_property(slot_nodes[key], "modulate:a", 0.0, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		# перемещаем контейнер резерва в центр активного
		var target_pos = slot_nodes["active"].get_global_position()
		tween.parallel().tween_property(reserve_container, "global_position", target_pos, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		# возвращаем слоты обратно
		for key in ["active", "predict1", "predict2"]:
			tween.parallel().tween_property(slot_nodes[key], "modulate:a", 1.0, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		# возвращаем контейнер резерва в исходную точку
		tween.parallel().tween_property(reserve_container, "global_position", original_reserve_pos, ANIM_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_reserve_full(card: Card) -> void:
	if slot_nodes["active"].get_child_count() == 0:
		return

	var card_scene = slot_nodes["active"].get_child(0)
	var base_pos = card_scene.global_position

	var tween = create_tween()
	tween.tween_property(card_scene, "global_position", base_pos + Vector2(-20, 0), ANIM_DURATION * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(card_scene, "global_position", base_pos + Vector2(20, 0), ANIM_DURATION * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(card_scene, "global_position", base_pos, ANIM_DURATION * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
