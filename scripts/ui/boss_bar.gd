extends Control
## Nome e vida do boss em combate, embaixo da tela. Some quando não há boss ativo.

@export var bar_width: float = 160.0
@export var bar_height: float = 5.0
@export var bottom_margin: float = 8.0
@export var fill_color: Color = Color(0.95, 0.3, 0.35)
@export var enraged_color: Color = Color(1.0, 0.65, 0.2)
@export var empty_color: Color = Color(0.1, 0.1, 0.2, 0.75)
@export var outline_color: Color = Color(1.0, 1.0, 1.0, 0.8)
@export var text_color: Color = Color.WHITE

var _boss: Boss


func _process(_delta: float) -> void:
	_boss = null
	for node in get_tree().get_nodes_in_group("bosses"):
		var boss := node as Boss
		if boss.is_active():
			_boss = boss
			break
	queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var origin := Vector2((size.x - bar_width) * 0.5, size.y - bottom_margin - bar_height)
	var rect := Rect2(origin, Vector2(bar_width, bar_height))
	draw_rect(rect, empty_color)
	var fill := float(_boss.health) / float(maxi(_boss.max_health, 1))
	draw_rect(Rect2(origin, Vector2(bar_width * fill, bar_height)),
			enraged_color if _boss.is_enraged() else fill_color)
	for mark in _boss.phase_marks:
		var x := origin.x + bar_width * mark
		draw_line(Vector2(x, origin.y), Vector2(x, origin.y + bar_height), outline_color, 1.0)
	draw_rect(rect, outline_color, false, 1.0)
	draw_string(get_theme_default_font(), origin + Vector2(0, -2), _boss.boss_name,
			HORIZONTAL_ALIGNMENT_CENTER, bar_width, 8, text_color)
