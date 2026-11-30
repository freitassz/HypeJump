extends Control
## Barra de Hype em segmentos (um por nível). Cheia, pisca para avisar do super.

## Se vazio, procura o player pelo grupo "player" e usa o nó `Hype` dele.
@export var player: Player
@export var segment_width: float = 14.0
@export var segment_height: float = 4.0
@export var gap: float = 2.0
@export var fill_color: Color = Color(0.4, 0.95, 1.0)
## Cor de um nível completo (pode gastar no poder base).
@export var level_color: Color = Color(0.55, 1.0, 0.75)
@export var full_color: Color = Color(1.0, 0.9, 0.35)
@export var empty_color: Color = Color(0.1, 0.1, 0.2, 0.6)
@export var outline_color: Color = Color(1.0, 1.0, 1.0, 0.8)
## Velocidade da piscada com a barra cheia.
@export var full_blink_speed: float = 8.0

var _hype: Hype
var _time: float = 0.0


func _ready() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
	if player:
		_hype = player.get_node_or_null("Hype") as Hype
	if _hype:
		_hype.changed.connect(func(_value: float) -> void: queue_redraw())


func _process(delta: float) -> void:
	if _hype and _hype.is_full():
		# Tempo real, para piscar mesmo durante a pausa do acerto.
		_time += delta / maxf(Engine.time_scale, 0.01)
		queue_redraw()


func _draw() -> void:
	if _hype == null:
		return
	var size_per_level := _hype.level_size()
	var full := _hype.is_full()
	for i in _hype.levels:
		var rect := Rect2(i * (segment_width + gap), 0.0, segment_width, segment_height)
		draw_rect(rect, empty_color)
		var fill := clampf((_hype.value - i * size_per_level) / size_per_level, 0.0, 1.0)
		if fill > 0.0:
			var color := fill_color if fill < 1.0 else level_color
			if full:
				color = full_color.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * full_blink_speed))
			draw_rect(Rect2(rect.position, Vector2(rect.size.x * fill, rect.size.y)), color)
		draw_rect(rect, outline_color, false, 1.0)
