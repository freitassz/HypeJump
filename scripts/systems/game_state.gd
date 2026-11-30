class_name GameState
extends RefCounted
## Dados que atravessam as cenas: lista de fases, recordes (salvos em disco) e troca de cena.
## Tudo estático; não precisa de autoload.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const SAVE_PATH := "user://save.cfg"
const BACKGROUND := Color(0.07, 0.1, 0.22)

const STAGES: Array[Dictionary] = [
	{
		"name": "Planície",
		"scene": "res://scenes/levels/level_1.tscn",
		"description": "Chefe: Carneiro",
		"color": Color(0.84, 0.52, 0.6),
	},
	{
		"name": "Abismo",
		"scene": "res://scenes/levels/level_2.tscn",
		"description": "Muitos buracos",
		"color": Color(0.18, 0.36, 0.42),
	},
	{
		"name": "Espinheiro",
		"scene": "res://scenes/levels/level_3.tscn",
		"description": "Espinhos e combate",
		"color": Color(0.36, 0.22, 0.42),
	},
]

## O menu abre direto na seleção de fases (voltando de uma fase).
static var open_stage_select: bool = false
## Letras da pior para a melhor.
const GRADES: Array[String] = ["C", "B", "A", "S"]

## Última fase escolhida, para o foco voltar nela.
static var last_stage: int = 0


## Melhor pontuação da fase; -1 se nunca foi concluída.
static func best_score(scene_path: String) -> int:
	return _load().get_value("best", scene_path, -1)


## Guarda o resultado; devolve true se for recorde.
static func record_score(scene_path: String, score: int) -> bool:
	if scene_path.is_empty() or score <= best_score(scene_path):
		return false
	var file := _load()
	file.set_value("best", scene_path, score)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar o recorde (erro %d)." % error)
	return true


## Melhor nota da fase; vazio se nunca foi concluída.
static func best_grade(scene_path: String) -> String:
	return _load().get_value("grade", scene_path, "")


## Guarda a nota; devolve true se for a melhor até agora.
static func record_grade(scene_path: String, grade: String) -> bool:
	# `find` dá -1 para vazio, então qualquer nota supera "nunca concluída".
	if scene_path.is_empty() or GRADES.find(grade) <= GRADES.find(best_grade(scene_path)):
		return false
	var file := _load()
	file.set_value("grade", scene_path, grade)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar a nota (erro %d)." % error)
	return true


## Opção do jogador salva em disco.
static func get_setting(key: String, fallback: Variant) -> Variant:
	return _load().get_value("settings", key, fallback)


static func set_setting(key: String, value: Variant) -> void:
	var file := _load()
	file.set_value("settings", key, value)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar a opção (erro %d)." % error)


static func play_stage(tree: SceneTree, index: int) -> void:
	last_stage = index
	_change(tree, STAGES[index].scene)


static func restart(tree: SceneTree) -> void:
	_reset_time(tree)
	tree.reload_current_scene()


static func back_to_stage_select(tree: SceneTree) -> void:
	open_stage_select = true
	_change(tree, MENU_SCENE)


static func _change(tree: SceneTree, scene_path: String) -> void:
	_reset_time(tree)
	tree.change_scene_to_file(scene_path)


static func _reset_time(tree: SceneTree) -> void:
	tree.paused = false
	Engine.time_scale = 1.0


static func _load() -> ConfigFile:
	var file := ConfigFile.new()
	# Sem arquivo ainda: fica vazio.
	file.load(SAVE_PATH)
	return file
