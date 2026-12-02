class_name DropIn
extends Node
## Começo de fase: o player cai do alto até o ponto de partida, com impacto no chão.
## Opcional: um diálogo logo depois da queda.

@export var drop_height: float = 160.0
@export var drop_time: float = 0.55
@export var dialogue_id: String = ""
@export var dust_color: Color = Color("ff8a3a")


func _ready() -> void:
	_drop.call_deferred()


func _drop() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	player.freeze()
	var visual := player.get_node("Visual") as Node2D
	visual.position.y = -drop_height
	var tween := create_tween()
	tween.tween_property(visual, "position:y", 0.0, drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	Effects.burst(player.get_parent(), player.global_position, dust_color, 20, 110.0)
	var camera := player.get_node_or_null("Camera2D") as GameCamera
	if camera:
		camera.shake(0.7)
	player.unfreeze()
	if not dialogue_id.is_empty():
		DialogueBox.play(self, dialogue_id)
