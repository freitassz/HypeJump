@tool
class_name ExitHole
extends Node2D
## Fim de fase. O player entra, é puxado para o centro e some (cai no buraco, passa
## pelo portão ou senta no trono). Depois fecha a fase: com `LevelStats`, mostra a
## tela de resultado; sem, segue direto para o próximo passo da história.

enum Look { HOLE, GATE, THRONE }

@export var look: Look = Look.HOLE:
	set(value):
		look = value
		queue_redraw()
@export var size: Vector2 = Vector2(48.0, 48.0):
	set(value):
		size = value
		queue_redraw()
## Diálogo antes de sair (vazio = nenhum).
@export var dialogue_id: String = ""
@export var pull_time: float = 0.7
@export var dark_color: Color = Color("0c0506")
@export var glow_color: Color = Color("ff5a1f")
@export var stone_color: Color = Color("5a2a2a")
@export var bone_color: Color = Color("e8d8c0")

var _used: bool = false
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _used:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.state == Player.State.FALL:
		return
	if Rect2(-size / 2.0, size).has_point(to_local(player.global_position)):
		_used = true
		_exit(player)


func _exit(player: Player) -> void:
	if not dialogue_id.is_empty():
		await DialogueBox.play(self, dialogue_id).finished
	player.freeze()
	var visual := player.get_node("Visual") as Node2D
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(player, "global_position", global_position, pull_time * 0.4)
	if look == Look.HOLE:
		tween.tween_property(visual, "scale", Vector2(0.1, 0.1), pull_time * 0.6)
		tween.parallel().tween_property(visual, "rotation", TAU * 1.5, pull_time * 0.6)
	tween.parallel().tween_property(visual, "modulate:a", 0.0, pull_time * 0.6)
	await tween.finished
	Effects.burst(get_parent(), global_position, glow_color, 24, 90.0)
	await get_tree().create_timer(0.4).timeout
	var stats := get_tree().get_first_node_in_group("level_stats") as LevelStats
	if stats:
		stats.finish()
	else:
		GameState.advance(get_tree())


func _draw() -> void:
	match look:
		Look.HOLE:
			_draw_hole()
		Look.GATE:
			_draw_gate()
		Look.THRONE:
			_draw_throne()


func _draw_hole() -> void:
	var radius := size * 0.5
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	draw_colored_polygon(_ellipse(radius * 1.15), Color(glow_color, 0.25 + 0.2 * pulse))
	draw_colored_polygon(_ellipse(radius), dark_color)
	draw_colored_polygon(_ellipse(radius * 0.55), Color(glow_color, 0.35 + 0.25 * pulse))
	draw_colored_polygon(_ellipse(radius * 0.25), Color(glow_color.lightened(0.4), 0.8))


func _draw_gate() -> void:
	var half := size * 0.5
	var pulse := 0.5 + 0.5 * sin(_time * 2.0)
	draw_rect(Rect2(-half, size), Color(glow_color, 0.3 + 0.2 * pulse))
	draw_rect(Rect2(-half + Vector2(6, 6), size - Vector2(12, 6)), dark_color)
	for side: float in [-1.0, 1.0]:
		var x := side * half.x - (8.0 if side > 0.0 else 0.0)
		draw_rect(Rect2(x, -half.y - 8.0, 8.0, size.y + 8.0), stone_color)
		draw_colored_polygon(PackedVector2Array([Vector2(x, -half.y - 8.0), Vector2(x + 4.0 - side * 4.0, -half.y - 18.0),
				Vector2(x + 8.0, -half.y - 8.0)]), bone_color)
	draw_rect(Rect2(-half.x, -half.y - 10.0, size.x, 6.0), stone_color.darkened(0.2))


func _draw_throne() -> void:
	var half := size * 0.5
	draw_rect(Rect2(-half.x, -half.y, size.x, size.y), stone_color.darkened(0.3))
	draw_rect(Rect2(-half.x + 6.0, -half.y + 6.0, size.x - 12.0, size.y * 0.6), Color("8a1a1c"))
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(side * half.x, -half.y), Vector2(side * (half.x + 8.0), -half.y - 16.0),
				Vector2(side * (half.x - 8.0), -half.y)]), bone_color)
	draw_circle(Vector2(0, -half.y - 4.0), 4.0 + sin(_time * 3.0), glow_color)


func _ellipse(radius: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 20:
		var angle := TAU * i / 20.0
		out.append(Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return out
