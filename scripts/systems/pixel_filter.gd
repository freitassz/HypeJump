class_name PixelFilter
extends CanvasLayer
## Filtro de pixel sobre o mundo (a interface fica por cima, nítida).
## Desligado por padrão (em movimento ficou tremido). F1 diminui, F2 aumenta; também
## há um botão na pausa. A escolha é salva.

const SHADER := preload("res://resources/pixelate.gdshader")
# Chave nova: ignora valores salvos de quando o filtro vinha ligado.
const SETTING := "pixel_block"
## Tamanhos do bloco em pixels do jogo; 0 desliga. 1 equivale a desenhar em 320x180.
const SIZES: Array[float] = [0.0, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 2.5, 3.0, 4.0]

@export var default_size: float = 0.0
## Tempo em que o aviso do valor fica na tela.
@export var notice_time: float = 1.2

var pixel_size: float = 0.0

var _rect: ColorRect
var _material: ShaderMaterial
var _notice: Label
var _notice_left: float = 0.0


func _ready() -> void:
	add_to_group("pixel_filter")
	# Continua ajustável com o jogo pausado.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 1
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_make_notice()
	set_pixel_size(GameState.get_setting(SETTING, default_size), false)


static func describe(size: float) -> String:
	return "Pixel: desligado" if size <= 0.0 else "Pixel: %s" % String.num(size, 2)


func set_pixel_size(size: float, save: bool = true) -> void:
	pixel_size = maxf(size, 0.0)
	_rect.visible = pixel_size > 0.0
	if save:
		GameState.set_setting(SETTING, pixel_size)
		_notice.text = describe(pixel_size)
		_notice_left = notice_time


## Passa para o próximo tamanho da lista (-1 volta). `wrap` dá a volta no fim.
func step(direction: int, wrap: bool = false) -> void:
	var index := 0
	for i in SIZES.size():
		if absf(SIZES[i] - pixel_size) < absf(SIZES[index] - pixel_size):
			index = i
	index += direction
	index = posmod(index, SIZES.size()) if wrap else clampi(index, 0, SIZES.size() - 1)
	set_pixel_size(SIZES[index])


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F1:
		step(-1)
	elif key.physical_keycode == KEY_F2:
		step(1)


func _process(delta: float) -> void:
	if _notice_left > 0.0:
		_notice_left -= delta / maxf(Engine.time_scale, 0.01)
	_notice.visible = _notice_left > 0.0
	if not _rect.visible:
		return
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else Vector2.ZERO
	var block := maxf(pixel_size, 0.05)
	_material.set_shader_parameter("block_size", block)
	_material.set_shader_parameter("view_size", get_viewport().get_visible_rect().size)
	_material.set_shader_parameter("anchor", center.posmod(block))


## Aviso numa camada acima da interface, sem passar pelo filtro.
func _make_notice() -> void:
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	_notice = MenuWidgets.label("", 9)
	_notice.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.2))
	_notice.add_theme_constant_override("outline_size", 3)
	_notice.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_notice.offset_top = 30.0
	_notice.offset_bottom = 42.0
	_notice.visible = false
	top.add_child(_notice)
