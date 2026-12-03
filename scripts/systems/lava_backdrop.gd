class_name LavaBackdrop
extends Node
## Fundo da fase: um lago de lava lá embaixo, com paralaxe, e brasas subindo.
## A plataforma "flutua" bem acima dele: quanto MENOR o `parallax`, mais longe a lava parece.
## Cria dois CanvasLayers atrás da fase (lava e brasas). Ajuste as cores e a forma nos
## materiais `lava_floor_material.tres` e `lava_embers_material.tres`.

## Quanto da câmera a lava acompanha (0 = parada, 1 = cola no chão da fase).
@export_range(0.0, 1.0, 0.01) var parallax: float = 0.15
## Lado do bloco do pixel, em pixels do jogo.
@export_range(1.0, 8.0, 1.0) var pixel_size: float = 2.0
@export var show_embers: bool = true
@export var floor_material: ShaderMaterial = preload("res://resources/lava_floor_material.tres")
@export var ember_material: ShaderMaterial = preload("res://resources/lava_embers_material.tres")

var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	_add_layer(-20, floor_material)
	if show_embers:
		_add_layer(-10, ember_material)


func _add_layer(index: int, material: ShaderMaterial) -> void:
	if material == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = index
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material
	layer.add_child(rect)
	add_child(layer)
	_materials.append(material)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else Vector2.ZERO
	var zoom := camera.zoom.x if camera else 1.0
	var view := get_viewport().get_visible_rect().size
	for material in _materials:
		material.set_shader_parameter("camera", center)
		material.set_shader_parameter("zoom", zoom)
		material.set_shader_parameter("view_size", view)
		material.set_shader_parameter("pixel_size", pixel_size)
	floor_material.set_shader_parameter("parallax", parallax)
