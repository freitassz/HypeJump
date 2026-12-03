extends Control
## Cutscenes da história: o bombeiro (pixel art) caindo por um poço de pedras redondas e brasas.
## Fundo = shader flamejante; pedras = vetor pixelizado por shader.
## O que acontece depende do passo atual (`GameState.current_story_id()`):
## - "intro": diálogo no escuro, queda e o diálogo "queda".
## - "descida_N": queda curta com o nome do próximo círculo.
## - "final": o trono e o diálogo "final".
## Esc pula a cutscene inteira.

## Id usado ao abrir a cena direto (F6), sem passar pelo menu.
@export var preview_id: String = "intro"
@export var fall_time: float = 2.6
@export var glow_color: Color = Color("ff5a1f")
@export var helmet_color: Color = Color("ffd23a")
## Tamanho do bombeiro (a folha do player tem células de 12x12).
@export var hero_scale: float = 3.0
## Lado do bloco do pixel nas pedras e no fundo, em pixels do jogo.
@export var pixel_size: float = 2.0

const BG_SHADER := preload("res://resources/inferno_bg.gdshader")
const ROCK_SHADER := preload("res://resources/rock_pixel.gdshader")
const PLAYER_SHEET := preload("res://assets/sprites/player.png")

var _id: String = ""
var _time: float = 0.0
## 0 = escuro, 1 = poço todo visível.
var _light: float = 0.0
var _falling: bool = false
var _hero_y: float = -40.0
var _title: Label
var _done: bool = false
var _rocks: Array[Dictionary] = []
var _rock_loop: float = 280.0
## Distância caída em pixels: faz fundo, pedras e brasas passarem para cima.
var _scroll: float = 0.0
var _bg_mat: ShaderMaterial
var _rock_mat: ShaderMaterial
var _rock_view: SubViewport
var _rock_canvas: Control


func _ready() -> void:
	# Continua animando enquanto o diálogo pausa o jogo.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	RenderingServer.set_default_clear_color(Color.BLACK)
	_id = GameState.current_story_id()
	if _id.is_empty():
		_id = preview_id
	# Pixel art do bombeiro e das pedras: sem suavização.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_background()
	_build_rocks()
	_title = MenuWidgets.label("", 14, helmet_color)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position = Vector2(-160, 30)
	_title.size = Vector2(320, 20)
	_title.modulate.a = 0.0
	add_child(_title)
	# Adiado: o diálogo adiciona uma caixa na raiz, que ainda está montando esta cena.
	_run.call_deferred()


## Fundo flamejante: um ColorRect com shader, desenhado atrás de tudo da cena.
func _build_background() -> void:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.show_behind_parent = true
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BG_SHADER
	_bg_mat.set_shader_parameter("pixel_size", pixel_size)
	rect.material = _bg_mat
	add_child(rect)


## Pedras: círculos em vetor desenhados num SubViewport (2x) e pixelizados pelo shader.
func _build_rocks() -> void:
	var view := get_viewport_rect().size
	_rock_view = SubViewport.new()
	_rock_view.transparent_bg = true
	_rock_view.disable_3d = true
	_rock_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_rock_view.size = Vector2i(view * 2.0)
	_rock_view.size_2d_override = Vector2i(view)
	_rock_view.size_2d_override_stretch = true
	add_child(_rock_view)
	_rock_canvas = Control.new()
	_rock_canvas.size = view
	_rock_canvas.draw.connect(_draw_rocks)
	_rock_view.add_child(_rock_canvas)

	var picture := TextureRect.new()
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.show_behind_parent = true
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture = _rock_view.get_texture()
	_rock_mat = ShaderMaterial.new()
	_rock_mat.shader = ROCK_SHADER
	_rock_mat.set_shader_parameter("pixel_size", pixel_size)
	picture.material = _rock_mat
	add_child(picture)

	# Duas camadas: as de trás são menores, mais escuras e mais lentas.
	_rock_loop = view.y + 100.0
	for depth: float in [0.55, 1.0]:
		var count := 6 if depth < 1.0 else 8
		for side: float in [-1.0, 1.0]:
			for i in count:
				var radius := randf_range(11.0, 30.0) * lerpf(0.6, 1.0, depth)
				var inset := randf_range(-6.0, 26.0) + (24.0 if depth < 1.0 else 0.0)
				var lumps: Array[Vector3] = [Vector3(0.0, 0.0, radius)]
				for k in 2:
					var angle := randf() * TAU
					lumps.append(Vector3(cos(angle) * radius * 0.6, sin(angle) * radius * 0.5,
							radius * randf_range(0.5, 0.7)))
				_rocks.append({
					"x": inset if side < 0.0 else view.x - inset,
					"y": (float(i) + randf()) * _rock_loop / float(count),
					"r": radius, "depth": depth, "lumps": lumps,
					"crater": Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.2)) * radius,
				})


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
	_scroll += speed * delta
	for rock in _rocks:
		rock.y -= speed * rock.depth * delta
		if rock.y < -rock.r * 2.0:
			rock.y += _rock_loop
	var view := get_viewport_rect().size
	for mat in [_bg_mat, _rock_mat]:
		mat.set_shader_parameter("view_size", view)
		mat.set_shader_parameter("light", _light)
	_bg_mat.set_shader_parameter("scroll", _scroll)
	_rock_canvas.queue_redraw()
	queue_redraw()


## Pedras em vetor: só o brilho importa (o shader troca por paleta). A luz vem de baixo,
## então cada pedra tem uma meia-lua clara embaixo, o miolo médio e o resto escuro.
func _draw_rocks() -> void:
	for rock in _rocks:
		var dim: float = lerpf(0.7, 1.0, rock.depth)
		var center := Vector2(rock.x, rock.y)
		for lump: Vector3 in rock.lumps:
			_rock_canvas.draw_circle(center + Vector2(lump.x, lump.y), lump.z, Color(0.85, 0.85, 0.85) * dim)
		for lump: Vector3 in rock.lumps:
			_rock_canvas.draw_circle(center + Vector2(lump.x, lump.y - lump.z * 0.1), lump.z * 0.92, Color(0.2, 0.2, 0.2) * dim)
		for lump: Vector3 in rock.lumps:
			_rock_canvas.draw_circle(center + Vector2(lump.x, lump.y + lump.z * 0.14), lump.z * 0.62, Color(0.45, 0.45, 0.45) * dim)
		_rock_canvas.draw_circle(center + rock.crater, rock.r * 0.16, Color(0.05, 0.05, 0.05))


func _draw() -> void:
	var view := get_viewport_rect().size
	var center := view.x * 0.5
	if _id == "final":
		_draw_throne(Vector2(center, 80))
	_draw_hero(Vector2(center + sin(_time * 3.0) * 6.0, _hero_y))


func _draw_throne(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-26, -40), Vector2(52, 60)), Color("3a1a1c"))
	draw_rect(Rect2(at + Vector2(-20, -34), Vector2(40, 40)), Color("6a1a1c"))
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([at + Vector2(side * 26, -40), at + Vector2(side * 34, -58),
				at + Vector2(side * 18, -40)]), Color("e8d8c0"))


## O bombeiro em pixel art: o quadro de queda da folha do player, balançando de leve.
## A luz da lava, de baixo, esquenta a cor dele conforme a cena clareia.
func _draw_hero(at: Vector2) -> void:
	var tilt := sin(_time * 2.0) * 0.25 if _falling else 0.0
	var hero_px := Vector2.ONE * 12.0 * hero_scale
	var warm := Color.WHITE.lerp(Color(1.0, 0.82, 0.7), _light)
	draw_set_transform(at, tilt, Vector2.ONE)
	draw_texture_rect_region(PLAYER_SHEET, Rect2(-hero_px * 0.5, hero_px), Rect2(0, 0, 12, 12), warm)
	draw_set_transform(Vector2.ZERO)
