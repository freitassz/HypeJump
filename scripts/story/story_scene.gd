extends Control
## Cutscenes da história, só com formas: o bombeiro caindo por um poço de pedra e brasas.
## O que acontece depende do passo atual (`GameState.current_story_id()`):
## - "intro": diálogo no escuro, queda e o diálogo "queda".
## - "descida_N": queda curta com o nome do próximo círculo.
## - "final": o trono e o diálogo "final".
## Esc pula a cutscene inteira.

## Id usado ao abrir a cena direto (F6), sem passar pelo menu.
@export var preview_id: String = "intro"
@export var fall_time: float = 2.6
@export var rock_color: Color = Color("2a1216")
@export var rock_edge: Color = Color("4a2226")
@export var ember_color: Color = Color("ff8a3a")
@export var glow_color: Color = Color("ff5a1f")
@export var coat_color: Color = Color("d23a2a")
@export var helmet_color: Color = Color("ffd23a")
@export var skin_color: Color = Color("ffd9c0")

var _id: String = ""
var _time: float = 0.0
## 0 = escuro, 1 = poço todo visível.
var _light: float = 0.0
var _falling: bool = false
var _hero_y: float = -40.0
var _title: Label
var _done: bool = false
var _rocks: Array[Dictionary] = []
var _embers: Array[Dictionary] = []


func _ready() -> void:
	# Continua animando enquanto o diálogo pausa o jogo.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	RenderingServer.set_default_clear_color(Color.BLACK)
	_id = GameState.current_story_id()
	if _id.is_empty():
		_id = preview_id
	_title = MenuWidgets.label("", 14, helmet_color)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position = Vector2(-160, 30)
	_title.size = Vector2(320, 20)
	_title.modulate.a = 0.0
	add_child(_title)
	for i in 14:
		_rocks.append({"y": randf() * 220.0, "side": -1.0 if i % 2 == 0 else 1.0,
				"w": randf_range(20.0, 60.0), "h": randf_range(16.0, 40.0)})
	for i in 40:
		_embers.append({"x": randf() * 320.0, "y": randf() * 180.0, "s": randf_range(0.6, 1.6)})
	_run()


func _run() -> void:
	match _id:
		"intro":
			await _dialogue("intro")
			await _fall(fall_time)
			await _dialogue("queda")
			await _fade_out()
		"final":
			_light = 1.0
			_hero_y = 100.0
			await _dialogue("final")
			_title.text = "FIM"
			await _tween_title(1.0, 0.6)
			await get_tree().create_timer(2.0).timeout
		_:
			var lines := StoryText.get_lines(_id)
			_title.text = lines[0][1] if not lines.is_empty() else ""
			_tween_title(1.0, 0.5)
			await _fall(fall_time)
			await _fade_out()
	_finish()


func _dialogue(id: String) -> void:
	if _done:
		return
	await DialogueBox.play(self, id).finished


func _fall(duration: float) -> void:
	if _done:
		return
	_falling = true
	var tween := create_tween()
	tween.tween_property(self, "_light", 1.0, 0.8)
	tween.parallel().tween_property(self, "_hero_y", 90.0, 0.8).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(duration).timeout


func _fade_out() -> void:
	if _done:
		return
	var tween := create_tween()
	tween.tween_property(self, "_hero_y", 240.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_title, "modulate:a", 0.0, 0.5)
	await tween.finished


func _tween_title(alpha: float, time: float) -> void:
	var tween := create_tween()
	tween.tween_property(_title, "modulate:a", alpha, time)
	await tween.finished


func _finish() -> void:
	if _done:
		return
	_done = true
	GameState.advance(get_tree())


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_finish()


func _process(delta: float) -> void:
	_time += delta
	var speed := 260.0 if _falling else 0.0
	for rock in _rocks:
		rock.y -= speed * delta
		if rock.y < -50.0:
			rock.y += 280.0
			rock.w = randf_range(20.0, 60.0)
	for ember in _embers:
		ember.y -= (speed * 0.6 + 20.0) * ember.s * delta
		if ember.y < -4.0:
			ember.y += 188.0
			ember.x = randf() * 320.0
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	var center := view.x * 0.5
	# Brilho de lava vindo de baixo.
	for i in 6:
		var band := view.y - i * 18.0
		draw_rect(Rect2(0, band - 18.0, view.x, 18.0), Color(glow_color, 0.05 * (6 - i) * _light))
	# Paredes do poço.
	for rock in _rocks:
		var x: float = -40.0 if rock.side < 0.0 else view.x - rock.w
		var rect := Rect2(x, rock.y, rock.w + 40.0, rock.h)
		draw_rect(rect, Color(rock_color, _light))
		draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 3), Vector2(rect.size.x, 3)), Color(rock_edge, _light))
	for ember in _embers:
		draw_rect(Rect2(ember.x, ember.y, ember.s * 1.5, ember.s * 1.5), Color(ember_color, 0.8 * _light))
	if _id == "final":
		_draw_throne(Vector2(center, 80))
	_draw_hero(Vector2(center + sin(_time * 3.0) * 6.0, _hero_y))


func _draw_throne(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-26, -40), Vector2(52, 60)), Color("3a1a1c"))
	draw_rect(Rect2(at + Vector2(-20, -34), Vector2(40, 40)), Color("6a1a1c"))
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([at + Vector2(side * 26, -40), at + Vector2(side * 34, -58),
				at + Vector2(side * 18, -40)]), Color("e8d8c0"))


## Bombeiro de cabeça para baixo, braços para cima, girando de leve.
func _draw_hero(at: Vector2) -> void:
	var tilt := sin(_time * 2.0) * 0.25 if _falling else 0.0
	draw_set_transform(at, tilt, Vector2.ONE)
	for side: float in [-1.0, 1.0]:
		var wave := sin(_time * 12.0 + side) * 2.0
		draw_line(Vector2(side * 5, -3), Vector2(side * 11, -12 + wave), coat_color, 3.0)
		draw_rect(Rect2(side * 3 - 2, 6, 4, 6), Color("2a1a1a"))
	draw_rect(Rect2(-6, -6, 12, 13), coat_color)
	draw_rect(Rect2(-6, 1, 12, 2), helmet_color)
	draw_circle(Vector2(0, -14), 5.0, helmet_color)
	draw_circle(Vector2(0, -7), 4.0, skin_color)
	draw_rect(Rect2(-8, -12, 16, 2.5), helmet_color)
	draw_rect(Rect2(-2.5, -8, 1.5, 1.5), Color.BLACK)
	draw_rect(Rect2(1, -8, 1.5, 1.5), Color.BLACK)
	draw_set_transform(Vector2.ZERO)
