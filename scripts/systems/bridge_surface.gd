class_name BridgeSurface
extends Node2D
## Chão procedural das ilhas da ponte: um ColorRect por ilha com o shader
## `bridge_surface.gdshader`. Os tiles da BridgeFloor continuam dizendo onde há chão;
## só o desenho deles é trocado por este. Criado pelo `LevelTheme`.
## Ajuste o visual em `bridge_surface_material.tres` (cada ilha usa uma cópia dele).

const MATERIAL := preload("res://resources/bridge_surface_material.tres")

## Retângulos das ilhas (coordenadas da fase).
var rects: Array[Rect2] = []


func _ready() -> void:
	var index := 0
	for rect in rects:
		var area := ColorRect.new()
		area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		area.position = rect.position
		area.size = rect.size
		var mat := MATERIAL.duplicate() as ShaderMaterial
		mat.set_shader_parameter("rect_origin", rect.position)
		mat.set_shader_parameter("rect_size", rect.size)
		mat.set_shader_parameter("seed", float(index) * 3.7)
		area.material = mat
		add_child(area)
		index += 1
