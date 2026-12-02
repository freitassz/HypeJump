@tool
class_name RisingLava
extends Node2D
## Lava que sobe (a fase anda para cima, de y maior para y menor).
## Começa quando o player passa de `start_y` e para em `stop_y`. Encostar mata
## (volta ao checkpoint). Ao voltar, a lava recua para `reset_gap` abaixo do player.
## A posição do nó é ignorada no jogo; vale `start_y`, `stop_y` e `width`.

## O topo da lava começa aqui (y global).
@export var begin_y: float = 0.0:
	set(value):
		begin_y = value
		queue_redraw()
## A lava acorda quando o player sobe acima desta linha.
@export var start_y: float = -40.0
## A lava nunca passa desta linha.
@export var stop_y: float = -1000.0
## Velocidade de subida (px/s).
@export var speed: float = 34.0
## Distância da lava para o player quando ele reaparece.
@export var reset_gap: float = 110.0
## Tempo parada depois que o player reaparece.
@export var reset_pause: float = 1.0
## Invisível até começar (para lava que nasce abaixo da tela, depois de uma sala).
@export var hidden_until_start: bool = false
## Faixa coberta, em x global.
@export var left_x: float = -200.0
@export var right_x: float = 200.0
@export var color: Color = Color("ff5a1f")
@export var hot_color: Color = Color("ffd23a")
@export var deep_color: Color = Color("a8200e")

var top_y: float = 0.0
var _running: bool = false
var _pause_left: float = 0.0
var _time: float = 0.0
var _player: Player


func _ready() -> void:
	top_y = begin_y
	z_index = 1
	if Engine.is_editor_hint():
		return
	add_to_group("rising_lava")
	visible = not hidden_until_start


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if Engine.is_editor_hint():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
		_player.respawned.connect(_on_respawned)
	if not _running:
		if _player.global_position.y < start_y:
			_running = true
			visible = true
		return
	if _pause_left > 0.0:
		_pause_left -= delta
	else:
		top_y = maxf(top_y - speed * delta, stop_y)
	var x := _player.global_position.x
	if x > left_x and x < right_x and _player.global_position.y > top_y + 4.0 \
			and _player.state != Player.State.SUPER:
		_player.kill()


func _on_respawned() -> void:
	if not _running:
		return
	top_y = maxf(top_y, _player.global_position.y + reset_gap)
	top_y = minf(top_y, begin_y)
	_pause_left = reset_pause


func _draw() -> void:
	var origin := global_position
	var top := (begin_y if Engine.is_editor_hint() else top_y) - origin.y
	var left := left_x - origin.x
	var width := right_x - left_x
	var depth := 600.0
	var wave := PackedVector2Array()
	var steps := int(width / 8.0)
	for i in steps + 1:
		var x := left + width * i / steps
		wave.append(Vector2(x, top + sin(_time * 3.0 + x * 0.08) * 2.5))
	wave.append(Vector2(left + width, top + depth))
	wave.append(Vector2(left, top + depth))
	draw_colored_polygon(wave, color)
	draw_rect(Rect2(left, top + 14.0, width, depth), deep_color)
	for i in steps:
		var x := left + width * (i + 0.5) / steps
		var bubble := fmod(_time * 1.3 + i * 0.37, 1.0)
		if bubble < 0.5:
			draw_circle(Vector2(x, top + 6.0), 1.0 + bubble * 3.0, hot_color)
	if Engine.is_editor_hint():
		draw_line(Vector2(left, start_y - origin.y), Vector2(left + width, start_y - origin.y), Color.YELLOW, 1.0)
		draw_line(Vector2(left, stop_y - origin.y), Vector2(left + width, stop_y - origin.y), Color.RED, 1.0)
