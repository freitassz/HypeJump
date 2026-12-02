@tool
class_name DialogueTrigger
extends Node2D
## Área invisível: quando o player entra, mostra o diálogo `dialogue_id` (de `StoryText`) uma vez.

@export var dialogue_id: String = ""
@export var size: Vector2 = Vector2(240.0, 32.0):
	set(value):
		size = value
		queue_redraw()
## Só dispara jogando a história (no modo fase avulsa fica quieto).
@export var story_only: bool = false

var _used: bool = false


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _used:
		return
	if story_only and not GameState.in_story:
		_used = true
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.state == Player.State.FALL:
		return
	if Rect2(-size / 2.0, size).has_point(to_local(player.global_position)):
		_used = true
		DialogueBox.play(self, dialogue_id)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size / 2.0, size), Color(1.0, 0.6, 0.2, 0.25))
		draw_string(ThemeDB.fallback_font, -size / 2.0 + Vector2(2, 10), dialogue_id,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
